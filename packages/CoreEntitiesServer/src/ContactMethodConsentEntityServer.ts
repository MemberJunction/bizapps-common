/**
 * Server-side `ContactMethodConsent` entity subclass ensuring direct staff saves (the contact
 * method form, GraphQL mutations, or direct in-process `entity.Save()`) enforce the exact same
 * consent reconciliation invariants as `ContactPreferenceEngine.SetConsent`:
 *
 * 1. **Wide `'Opted Out'` (`ConsentPurposeID == null` and/or `RequestingOrganizationID == null`):**
 *    cascades every strictly narrower row whose status is not already `'Opted Out'` and whose
 *    latest history is not strictly newer than the effective timestamp via
 *    `ReconcileWideOptOutCascade`. Runs on status changes, older-dated wide opt-out history rows,
 *    and scope/method widening edits on an existing `'Opted Out'` row.
 * 2. **Narrow non-`'Opted Out'` (`ConsentPurposeID != null` or `RequestingOrganizationID != null`):**
 *    independent of wide scope — `(purpose, null)` and `(null, org)` are both wide over
 *    `(purpose, org)` and narrow under `(null, null)`. Checks strictly wider rows (including
 *    `'Opted Out'` history entries on rows that later moved back, ties `t2 >= t1`, and undated
 *    opt-outs via `__mj_UpdatedAt`) via `FindWiderOptOutAtOrAfter`; keeps effective status
 *    `'Opted Out'` while preserving full history whenever a wider opt-out at or after the incoming
 *    timestamp exists.
 * 3. **Older-dated history rows & multiple queued rows:** selects the newest unsaved history row
 *    (refusing if a status change disagrees with the newest queued history row) and keeps the
 *    persisted `ConsentStatus` when a direct save supplies a strictly older history entry.
 * 4. **Monotonic server timestamps for interactive edits:** when no explicit `ConsentStatusAt` is
 *    queued, assigns strictly increasing server-clock timestamps so sequential saves inside one
 *    graph submission (e.g. General then Marketing) never collide on the same millisecond and are
 *    immune to browser clock skew.
 * 5. **Transaction & provider isolation:**
 *    - Path A (isolated/per-request provider, non-database provider, or `Metadata.Provider` inside
 *      an existing ambient transaction via `IsInAmbientTransaction`): locks the parent
 *      `ContactMethod` row, cascades narrower rows FIRST, and calls `super.Save(options)` LAST in
 *      ONE transaction. If cascading throws, `this` was never saved and stays completely dirty for
 *      retry. If `super.Save(options)` returns `false`, rolls back the transaction/savepoint so
 *      cascades are undone, preserves `LatestResult` verbatim, and returns `false`.
 *    - Path B (direct in-process `Save()` on `Metadata.Provider` outside any ambient transaction):
 *      never opens a transaction on `Metadata.Provider`; runs `super.Save(options)`, then runs
 *      locked reconciliation on an independent provider instance (`WithIsolatedConsentWriteProvider`).
 *      If post-save reconciliation fails, retains a pending-reconcile marker so retrying `Save()`
 *      completes reconciliation.
 */
import {
    BaseEntity,
    EntitySaveOptions,
    LogError,
    Metadata,
    RunInEntityTransaction,
    type IEntityDataProvider,
    type IMetadataProvider,
} from '@memberjunction/core';
import { RegisterClass } from '@memberjunction/global';
import {
    AcquireContactMethodRowLock,
    ClearSkipConsentReconcile,
    ContactMethodConsentEntity,
    FindWiderOptOutAtOrAfter,
    IsDatabaseProvider,
    IsInAmbientTransaction,
    LoadLatestHistorySummariesByConsentID,
    MarkSkipConsentReconcile,
    ReconcileWideOptOutCascade,
    ShouldSkipConsentReconcile,
    WithIsolatedConsentWriteProvider,
    type ContactConsentSource,
    type ContactConsentStatus,
    type mjBizAppsCommonContactMethodConsentHistoryEntity,
} from '@mj-biz-apps/common-entities';
import { MetadataOf, RefuseSave } from './entity-guards.js';

let lastServerConsentTimestampMs = 0;

/**
 * Assigns a strictly increasing server-clock timestamp for interactive consent saves that did not
 * carry an explicit historical date, preventing same-millisecond collisions across rows in one
 * graph submission.
 */
function nextServerConsentTimestamp(): Date {
    const now = Date.now();
    if (now > lastServerConsentTimestampMs || lastServerConsentTimestampMs - now >= 1000) {
        lastServerConsentTimestampMs = now;
    } else {
        lastServerConsentTimestampMs += 1;
    }
    return new Date(lastServerConsentTimestampMs);
}

class SaveReturnedFalseSentinel extends Error {
    public constructor() {
        super('super.Save returned false');
        this.name = 'SaveReturnedFalseSentinel';
    }
}

function asTransactionalProvider(
    provider: IMetadataProvider | IEntityDataProvider | null | undefined,
): Pick<IEntityDataProvider, 'SupportsEntityTransactions' | 'BeginEntityTransaction'> | undefined {
    if (IsDatabaseProvider(provider)) {
        return provider;
    }
    return undefined;
}

function pickNewestHistoryRow(
    rows: ReadonlyArray<mjBizAppsCommonContactMethodConsentHistoryEntity>,
): mjBizAppsCommonContactMethodConsentHistoryEntity | undefined {
    let newest: mjBizAppsCommonContactMethodConsentHistoryEntity | undefined;
    let newestMs = -Infinity;
    for (const row of rows) {
        const ms = row.ConsentStatusAt instanceof Date && !Number.isNaN(row.ConsentStatusAt.getTime())
            ? row.ConsentStatusAt.getTime()
            : -Infinity;
        if (!newest || ms >= newestMs) {
            newest = row;
            newestMs = ms;
        }
    }
    return newest;
}

interface PendingPostSaveReconcile {
    contactMethodID: string;
    purposeID: string | null;
    requestingOrgID: string | null;
    shouldCascadeWideOptOut: boolean;
    cascadeAt: Date;
    cascadeSource: ContactConsentSource | null;
    cascadeDetails: string | null;
    cascadeRecordedBy: string | null;
    shouldCheckNarrowWiderOptOut: boolean;
    effectiveAt: Date;
}

@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Method Consents')
export class ContactMethodConsentEntityServer extends ContactMethodConsentEntity {
    private pendingPostSaveReconcile: PendingPostSaveReconcile | null = null;
    private activeServerSaveAt: Date | null = null;

    protected override resolveAutoHistoryTimestamp(): Date {
        return this.activeServerSaveAt ?? nextServerConsentTimestamp();
    }

    public override async Save(options?: EntitySaveOptions): Promise<boolean> {
        if (ShouldSkipConsentReconcile(this)) {
            return super.Save(options);
        }

        const provider = MetadataOf(this);
        if (!provider) {
            return super.Save(options);
        }

        const statusChanged = this.ConsentStatusChanged;
        const pendingHistoryRows = this.History.Items.filter((row) => !row.IsSaved);
        const latestPendingHistory = pickNewestHistoryRow(pendingHistoryRows);
        const fieldDirty = (name: string): boolean => Boolean(this.GetFieldByName(name)?.Dirty);
        const scopeOrMethodChanged =
            this.IsSaved &&
            (fieldDirty('ConsentPurposeID') ||
                fieldDirty('RequestingOrganizationID') ||
                fieldDirty('ContactMethodID'));
        const isNewRecord = !this.IsSaved;

        // Retry after a Path B post-save reconciliation failure when no new edits were made.
        if (!statusChanged && !latestPendingHistory && !scopeOrMethodChanged && !isNewRecord) {
            if (this.pendingPostSaveReconcile) {
                return this.runIsolatedPostSaveReconcile(provider, this.pendingPostSaveReconcile);
            }
            return super.Save(options);
        }

        // Refuse if the caller mutated ConsentStatus to a value that disagrees with the newest
        // queued history row (instead of silently reconciling against a stale first-queued row).
        if (statusChanged && latestPendingHistory && latestPendingHistory.NewConsentStatus !== this.ConsentStatus) {
            return RefuseSave(
                this,
                `Queued consent history status ('${latestPendingHistory.NewConsentStatus}') disagrees with ConsentStatus ('${this.ConsentStatus}').`,
            );
        }

        const incomingStatus: ContactConsentStatus = latestPendingHistory
            ? latestPendingHistory.NewConsentStatus
            : this.ConsentStatus;
        const purposeID = this.ConsentPurposeID ?? null;
        const requestingOrgID = this.RequestingOrganizationID ?? null;
        const contactMethodID = this.ContactMethodID;
        // Wide and narrow are independent: (purpose, null) and (null, org) are BOTH wide over
        // (purpose, org) AND narrow under (null, null).
        const isWideScope = purposeID === null || requestingOrgID === null;
        const isNarrowScope = purposeID !== null || requestingOrgID !== null;

        const pendingWideOptOut = isWideScope
            ? pickNewestHistoryRow(pendingHistoryRows.filter((row) => row.NewConsentStatus === 'Opted Out'))
            : undefined;

        const shouldCascadeWideOptOut =
            isWideScope &&
            Boolean(contactMethodID) &&
            (incomingStatus === 'Opted Out' ||
                Boolean(pendingWideOptOut) ||
                (scopeOrMethodChanged && this.ConsentStatus === 'Opted Out'));
        const shouldCheckNarrowWiderOptOut =
            isNarrowScope &&
            Boolean(contactMethodID) &&
            (incomingStatus !== 'Opted Out' || (scopeOrMethodChanged && this.ConsentStatus !== 'Opted Out'));
        const hasOlderHistoryCheck =
            this.IsSaved &&
            Boolean(
                latestPendingHistory?.ConsentStatusAt instanceof Date &&
                    !Number.isNaN(latestPendingHistory.ConsentStatusAt.getTime()),
            );

        if (!shouldCascadeWideOptOut && !shouldCheckNarrowWiderOptOut && !hasOlderHistoryCheck) {
            this.pendingPostSaveReconcile = null;
            this.activeServerSaveAt = latestPendingHistory ? null : nextServerConsentTimestamp();
            try {
                return await super.Save(options);
            } finally {
                this.activeServerSaveAt = null;
            }
        }

        const explicitPendingAt =
            latestPendingHistory?.ConsentStatusAt instanceof Date &&
            !Number.isNaN(latestPendingHistory.ConsentStatusAt.getTime())
                ? latestPendingHistory.ConsentStatusAt
                : null;
        const effectiveSource: ContactConsentSource | null =
            (latestPendingHistory?.ConsentSource as ContactConsentSource | null | undefined) ??
            this.PendingConsentSource ??
            null;
        const effectiveDetails =
            latestPendingHistory?.ConsentDetails ?? this.PendingConsentDetails ?? null;
        const effectiveRecordedBy =
            latestPendingHistory !== undefined
                ? latestPendingHistory.RecordedByUserID
                : (this.ActiveUser?.ID ?? null);

        const resolveEffectiveAt = async (readProvider: IMetadataProvider): Promise<Date> => {
            if (explicitPendingAt) {
                return explicitPendingAt;
            }
            if (scopeOrMethodChanged && !statusChanged && this.IsSaved && this.ID) {
                const latestMap = await LoadLatestHistorySummariesByConsentID(
                    readProvider,
                    [this.ID],
                    this.ActiveUser ?? undefined,
                );
                const latest = latestMap.get(this.ID.toLowerCase());
                if (latest) {
                    return latest.At;
                }
                const updatedAt = this.__mj_UpdatedAt;
                if (updatedAt instanceof Date && !Number.isNaN(updatedAt.getTime())) {
                    return updatedAt;
                }
            }
            return nextServerConsentTimestamp();
        };

        const resolveCascadeParams = (effectiveAt: Date) => {
            if (pendingWideOptOut && pendingWideOptOut.ConsentStatusAt instanceof Date) {
                return {
                    at: pendingWideOptOut.ConsentStatusAt,
                    source:
                        (pendingWideOptOut.ConsentSource as ContactConsentSource | null | undefined) ??
                        effectiveSource,
                    details: pendingWideOptOut.ConsentDetails ?? effectiveDetails,
                    recordedBy: pendingWideOptOut.RecordedByUserID ?? effectiveRecordedBy,
                };
            }
            return {
                at: effectiveAt,
                source: effectiveSource,
                details: effectiveDetails,
                recordedBy: effectiveRecordedBy,
            };
        };

        // Enforce both the older-dated history rule (same as SetConsent) and the narrow-vs-wider
        // opt-out rule BEFORE super.Save writes this row.
        const applyPreSaveRules = async (readProvider: IMetadataProvider, effectiveAt: Date): Promise<void> => {
            let latestPersistedAt: Date | null = null;
            if (this.IsSaved && this.ID && (explicitPendingAt || shouldCheckNarrowWiderOptOut)) {
                const latestMap = await LoadLatestHistorySummariesByConsentID(
                    readProvider,
                    [this.ID],
                    this.ActiveUser ?? undefined,
                );
                latestPersistedAt = latestMap.get(this.ID.toLowerCase())?.At ?? null;
            }

            // Keep persisted ConsentStatus when a direct save supplies a strictly older history entry.
            if (explicitPendingAt && latestPersistedAt && latestPersistedAt.getTime() > explicitPendingAt.getTime()) {
                const statusField = this.GetFieldByName('ConsentStatus');
                if (statusField?.Dirty && typeof statusField.OldValue === 'string') {
                    this.ConsentStatus = statusField.OldValue as ContactConsentStatus;
                }
            }

            if (!shouldCheckNarrowWiderOptOut || !contactMethodID) {
                return;
            }
            const widerOptOut = await FindWiderOptOutAtOrAfter(
                readProvider,
                contactMethodID,
                purposeID,
                requestingOrgID,
                effectiveAt,
                this.ActiveUser ?? undefined,
            );
            if (!widerOptOut) {
                return;
            }

            // Preserve the incoming change in history before appending the wider opt-out cascade.
            if (!latestPendingHistory && (statusChanged || isNewRecord)) {
                const incomingHist = await this.RecordConsentChange(
                    effectiveSource,
                    effectiveAt,
                    effectiveDetails,
                );
                incomingHist.NewConsentStatus = incomingStatus;
                incomingHist.RecordedByUserID = effectiveRecordedBy;
            }
            if (!latestPersistedAt || widerOptOut.At.getTime() >= latestPersistedAt.getTime()) {
                this.ConsentStatus = 'Opted Out';
                const cascadeHist = await this.RecordConsentChange(
                    widerOptOut.Source,
                    widerOptOut.At,
                    widerOptOut.Details,
                );
                cascadeHist.NewConsentStatus = 'Opted Out';
                cascadeHist.RecordedByUserID = widerOptOut.RecordedByUserID;
            }
        };

        // Join an already-open ambient transaction on Metadata.Provider (Path A) so a second
        // connection never deadlocks against the caller's own locks.
        const isSharedOutsideAmbientTx =
            IsDatabaseProvider(provider) &&
            provider === Metadata.Provider &&
            !IsInAmbientTransaction(provider);

        // Path A: isolated/per-request provider, non-database provider, or Metadata.Provider inside
        // an existing ambient transaction — lock, cascade narrower rows FIRST, and call super.Save
        // LAST in ONE transaction. Because super.Save runs last, any cascade failure leaves `this`
        // unsaved and dirty for retry without field/history restoration, and if super.Save returns
        // false we roll back the transaction/savepoint so cascades are undone while preserving
        // super.Save's LatestResult verbatim.
        if (!isSharedOutsideAmbientTx) {
            const prevStatus = this.ConsentStatus;
            const preAttemptUnsavedHistory = new Set(this.History.Items.filter((row) => !row.IsSaved));
            let savedSucceeded = false;

            try {
                const ok = await RunInEntityTransaction(asTransactionalProvider(provider), async () => {
                    if (contactMethodID && (shouldCascadeWideOptOut || shouldCheckNarrowWiderOptOut)) {
                        await AcquireContactMethodRowLock(
                            provider,
                            contactMethodID,
                            this.ActiveUser ?? undefined,
                        );
                    }
                    const effectiveAt = await resolveEffectiveAt(provider);
                    await applyPreSaveRules(provider, effectiveAt);

                    if (shouldCascadeWideOptOut && contactMethodID) {
                        const cascade = resolveCascadeParams(effectiveAt);
                        await ReconcileWideOptOutCascade(provider, {
                            ContactMethodID: contactMethodID,
                            PurposeID: purposeID,
                            RequestingOrganizationID: requestingOrgID,
                            At: cascade.at,
                            Source: cascade.source,
                            Details: cascade.details,
                            RecordedByUserID: cascade.recordedBy,
                            ContextUser: this.ActiveUser ?? undefined,
                        });
                    }

                    this.activeServerSaveAt = explicitPendingAt ? null : effectiveAt;
                    let saved = false;
                    try {
                        saved = await super.Save(options);
                    } finally {
                        this.activeServerSaveAt = null;
                    }
                    if (!saved) {
                        throw new SaveReturnedFalseSentinel();
                    }
                    savedSucceeded = true;
                    return true;
                });
                if (ok) {
                    this.pendingPostSaveReconcile = null;
                }
                return ok;
            } catch (err) {
                if (!savedSucceeded) {
                    this.undoUnsavedPreSaveMutations(prevStatus, preAttemptUnsavedHistory);
                }
                if (err instanceof SaveReturnedFalseSentinel) {
                    return false;
                }
                const message = err instanceof Error ? err.message : String(err);
                LogError(
                    `ContactMethodConsentEntityServer.Save: reconciliation failed on contactMethod=${contactMethodID}: ${message}`,
                );
                return RefuseSave(this, `Consent reconciliation failed: ${message}`);
            }
        }

        // Path B: direct in-process Save() on shared Metadata.Provider outside any ambient
        // transaction. Never open a transaction on Metadata.Provider: apply pre-save rules, save
        // via super.Save, then run locked reconciliation on an independent provider instance.
        const prevStatus = this.ConsentStatus;
        const preAttemptUnsavedHistory = new Set(this.History.Items.filter((row) => !row.IsSaved));
        let effectiveAt: Date;
        try {
            effectiveAt = await resolveEffectiveAt(provider);
            await applyPreSaveRules(provider, effectiveAt);
        } catch (err) {
            this.undoUnsavedPreSaveMutations(prevStatus, preAttemptUnsavedHistory);
            const message = err instanceof Error ? err.message : String(err);
            LogError(
                `ContactMethodConsentEntityServer.Save: pre-save reconciliation check failed on contactMethod=${contactMethodID}: ${message}`,
            );
            return RefuseSave(this, `Consent reconciliation failed: ${message}`);
        }

        this.activeServerSaveAt = explicitPendingAt ? null : effectiveAt;
        let saved = false;
        try {
            saved = await super.Save(options);
        } finally {
            this.activeServerSaveAt = null;
        }
        if (!saved) {
            this.undoUnsavedPreSaveMutations(prevStatus, preAttemptUnsavedHistory);
            return false;
        }
        if (!contactMethodID || (!shouldCascadeWideOptOut && !shouldCheckNarrowWiderOptOut)) {
            this.pendingPostSaveReconcile = null;
            return true;
        }

        const cascade = resolveCascadeParams(effectiveAt);
        const reconcileTask: PendingPostSaveReconcile = {
            contactMethodID,
            purposeID,
            requestingOrgID,
            shouldCascadeWideOptOut,
            cascadeAt: cascade.at,
            cascadeSource: cascade.source,
            cascadeDetails: cascade.details,
            cascadeRecordedBy: cascade.recordedBy,
            shouldCheckNarrowWiderOptOut,
            effectiveAt,
        };
        return this.runIsolatedPostSaveReconcile(provider, reconcileTask);
    }

    /**
     * Runs Path B post-save reconciliation under an independent provider instance + parent
     * `ContactMethod` row lock. On failure, retains `pendingPostSaveReconcile` so retrying
     * `Save()` finishes reconciliation instead of silently returning `true`.
     */
    private async runIsolatedPostSaveReconcile(
        provider: IMetadataProvider,
        task: PendingPostSaveReconcile,
    ): Promise<boolean> {
        try {
            await WithIsolatedConsentWriteProvider(provider, async (isolated) => {
                await RunInEntityTransaction(asTransactionalProvider(isolated), async () => {
                    await AcquireContactMethodRowLock(
                        isolated,
                        task.contactMethodID,
                        this.ActiveUser ?? undefined,
                    );
                    if (task.shouldCascadeWideOptOut) {
                        await ReconcileWideOptOutCascade(isolated, {
                            ContactMethodID: task.contactMethodID,
                            PurposeID: task.purposeID,
                            RequestingOrganizationID: task.requestingOrgID,
                            At: task.cascadeAt,
                            Source: task.cascadeSource,
                            Details: task.cascadeDetails,
                            RecordedByUserID: task.cascadeRecordedBy,
                            ContextUser: this.ActiveUser ?? undefined,
                        });
                    }
                    if (task.shouldCheckNarrowWiderOptOut && this.ID) {
                        const widerOptOut = await FindWiderOptOutAtOrAfter(
                            isolated,
                            task.contactMethodID,
                            task.purposeID,
                            task.requestingOrgID,
                            task.effectiveAt,
                            this.ActiveUser ?? undefined,
                        );
                        if (widerOptOut) {
                            const reloaded = await isolated.GetEntityObject<ContactMethodConsentEntity>(
                                'MJ_BizApps_Common: Contact Method Consents',
                                this.ActiveUser ?? undefined,
                            );
                            if ((await reloaded.Load(this.ID)) && reloaded.ConsentStatus !== 'Opted Out') {
                                const latestMap = await LoadLatestHistorySummariesByConsentID(
                                    isolated,
                                    [reloaded.ID],
                                    this.ActiveUser ?? undefined,
                                );
                                const latest = latestMap.get(reloaded.ID.toLowerCase());
                                if (!latest || widerOptOut.At.getTime() >= latest.At.getTime()) {
                                    reloaded.ConsentStatus = 'Opted Out';
                                    const cascadeHist = await reloaded.RecordConsentChange(
                                        widerOptOut.Source,
                                        widerOptOut.At,
                                        widerOptOut.Details,
                                    );
                                    cascadeHist.NewConsentStatus = 'Opted Out';
                                    cascadeHist.RecordedByUserID = widerOptOut.RecordedByUserID;
                                    MarkSkipConsentReconcile(reloaded);
                                    let reconciledSaved = false;
                                    try {
                                        reconciledSaved = await reloaded.Save();
                                    } finally {
                                        ClearSkipConsentReconcile(reloaded);
                                    }
                                    if (!reconciledSaved) {
                                        throw new Error(
                                            reloaded.LatestResult?.CompleteMessage ??
                                                'failed updating narrow consent after wider opt-out',
                                        );
                                    }
                                    this.ConsentStatus = 'Opted Out';
                                    this.GetFieldByName('ConsentStatus')?.ResetOldValue();
                                }
                            }
                        }
                    }
                });
            });
            this.pendingPostSaveReconcile = null;
            return true;
        } catch (err) {
            this.pendingPostSaveReconcile = task;
            const message = err instanceof Error ? err.message : String(err);
            LogError(
                `ContactMethodConsentEntityServer.Save: post-save reconciliation on independent instance failed for contactMethod=${task.contactMethodID}: ${message}`,
            );
            return RefuseSave(this, `Consent reconciliation failed after save: ${message}`);
        }
    }

    /**
     * Reverts only in-memory mutations added during a failed pre-save / save attempt: restores
     * `ConsentStatus` if `applyPreSaveRules` flipped it and removes ONLY unsaved history rows
     * appended during this attempt (never touching saved history rows, so no DELETE is ever queued).
     */
    private undoUnsavedPreSaveMutations(
        prevStatus: ContactConsentStatus,
        preAttemptUnsavedHistory: ReadonlySet<mjBizAppsCommonContactMethodConsentHistoryEntity>,
    ): void {
        if (this.ConsentStatus !== prevStatus) {
            this.ConsentStatus = prevStatus;
        }
        const items = this.History?.Items;
        if (!Array.isArray(items)) {
            return;
        }
        const toRemove = items.filter((row) => !row.IsSaved && !preAttemptUnsavedHistory.has(row));
        for (const row of toRemove) {
            if (typeof this.History.Remove === 'function') {
                this.History.Remove(row);
            }
        }
    }
}

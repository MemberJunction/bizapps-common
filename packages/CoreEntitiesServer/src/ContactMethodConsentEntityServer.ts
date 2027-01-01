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
 *    checks strictly wider rows (including `'Opted Out'` history entries on rows that later moved
 *    back, ties `t2 >= t1`, and undated opt-outs via `__mj_UpdatedAt`) via
 *    `FindWiderOptOutAtOrAfter`; keeps effective status `'Opted Out'` while preserving full
 *    history whenever a wider opt-out at or after the incoming timestamp exists.
 * 3. **Older-dated history rows on saved records:** when a direct save queues a history entry
 *    strictly older than the row's latest persisted history, keeps the row's persisted
 *    `ConsentStatus` while still recording the historical entry (matching
 *    `ContactPreferenceEngine.SetConsent`).
 * 4. **Transaction & provider isolation:**
 *    - On a per-request/isolated provider (`!== Metadata.Provider`), a non-database provider, or
 *      when the caller already holds an active ambient transaction on `Metadata.Provider`
 *      (`IsInAmbientTransaction(provider)`), locks the parent `ContactMethod` row, saves, and
 *      reconciles in ONE transaction (Path A). If reconciliation fails and rolls back, restores
 *      dirty field state and pending history so retrying `Save()` persists cleanly.
 *    - On a direct in-process `Save()` on `Metadata.Provider` outside any ambient transaction
 *      (Path B), never opens a transaction on `Metadata.Provider`: runs `super.Save(options)`, then
 *      runs reconciliation (both wide opt-out cascade and locked narrow re-check) on an independent
 *      provider instance (`WithIsolatedConsentWriteProvider`). If post-save reconciliation fails,
 *      keeps a pending-reconcile marker on the instance and refuses the save so retrying `Save()`
 *      completes reconciliation.
 */
import {
    BaseEntity,
    EntitySaveOptions,
    LogError,
    Metadata,
    RunInEntityTransaction,
    type EntityField,
    type EntityFieldState,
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
} from '@mj-biz-apps/common-entities';
import { MetadataOf, RefuseSave } from './entity-guards.js';

function asTransactionalProvider(
    provider: IMetadataProvider | IEntityDataProvider | null | undefined,
): Pick<IEntityDataProvider, 'SupportsEntityTransactions' | 'BeginEntityTransaction'> | undefined {
    if (IsDatabaseProvider(provider)) {
        return provider;
    }
    return undefined;
}

interface PendingPostSaveReconcile {
    contactMethodID: string;
    purposeID: string | null;
    requestingOrgID: string | null;
    shouldCascadeWideOptOut: boolean;
    shouldCheckNarrowWiderOptOut: boolean;
    effectiveAt: Date;
    effectiveSource: ContactConsentSource | null;
    effectiveDetails: string | null;
    effectiveRecordedBy: string | null;
}

interface QueuedHistorySnapshot {
    NewConsentStatus: ContactConsentStatus;
    ConsentStatusAt: Date;
    ConsentSource: ContactConsentSource | null;
    ConsentDetails: string | null;
    RecordedByUserID: string | null;
}

@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Method Consents')
export class ContactMethodConsentEntityServer extends ContactMethodConsentEntity {
    private pendingPostSaveReconcile: PendingPostSaveReconcile | null = null;

    public override async Save(options?: EntitySaveOptions): Promise<boolean> {
        if (ShouldSkipConsentReconcile(this)) {
            return super.Save(options);
        }

        const provider = MetadataOf(this);
        if (!provider) {
            return super.Save(options);
        }

        const statusChanged = this.ConsentStatusChanged;
        const pendingHistory = this.History.Items.find((row) => !row.IsSaved);
        const fieldDirty = (name: string): boolean => Boolean(this.GetFieldByName(name)?.Dirty);
        const scopeOrMethodChanged =
            this.IsSaved &&
            (fieldDirty('ConsentPurposeID') ||
                fieldDirty('RequestingOrganizationID') ||
                fieldDirty('ContactMethodID'));

        // Retry after a Path B post-save reconciliation failure when no new edits were made.
        if (!statusChanged && !pendingHistory && !scopeOrMethodChanged) {
            if (this.pendingPostSaveReconcile) {
                return this.runIsolatedPostSaveReconcile(provider, this.pendingPostSaveReconcile);
            }
            return super.Save(options);
        }

        const incomingStatus: ContactConsentStatus = pendingHistory
            ? pendingHistory.NewConsentStatus
            : this.ConsentStatus;
        const purposeID = this.ConsentPurposeID ?? null;
        const requestingOrgID = this.RequestingOrganizationID ?? null;
        const contactMethodID = this.ContactMethodID;
        const isWideScope = purposeID === null || requestingOrgID === null;
        const isNarrowScope = !isWideScope;

        const shouldCascadeWideOptOut =
            isWideScope &&
            Boolean(contactMethodID) &&
            (incomingStatus === 'Opted Out' || (scopeOrMethodChanged && this.ConsentStatus === 'Opted Out'));
        const shouldCheckNarrowWiderOptOut =
            isNarrowScope &&
            Boolean(contactMethodID) &&
            (incomingStatus !== 'Opted Out' || (scopeOrMethodChanged && this.ConsentStatus !== 'Opted Out'));
        const hasOlderHistoryCheck = this.IsSaved && Boolean(pendingHistory?.ConsentStatusAt instanceof Date);

        if (!shouldCascadeWideOptOut && !shouldCheckNarrowWiderOptOut && !hasOlderHistoryCheck) {
            this.pendingPostSaveReconcile = null;
            return super.Save(options);
        }

        const explicitPendingAt =
            pendingHistory?.ConsentStatusAt instanceof Date ? pendingHistory.ConsentStatusAt : null;
        const effectiveSource: ContactConsentSource | null =
            (pendingHistory?.ConsentSource as ContactConsentSource | null | undefined) ??
            this.PendingConsentSource ??
            null;
        const effectiveDetails =
            pendingHistory?.ConsentDetails ?? this.PendingConsentDetails ?? null;
        const effectiveRecordedBy =
            pendingHistory !== undefined
                ? pendingHistory.RecordedByUserID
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
            return new Date();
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
            if (!pendingHistory && statusChanged) {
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
        // an existing ambient transaction — lock, save, and reconcile atomically in ONE transaction.
        if (!isSharedOutsideAmbientTx) {
            const wasSavedBefore = this.IsSaved;
            const fieldSnapshots: Array<{ field: EntityField; state: EntityFieldState }> =
                (this.Fields ?? []).map((f) => ({ field: f, state: f.GetState() }));
            const queuedHistorySnapshots: QueuedHistorySnapshot[] = this.History.Items
                .filter((row) => !row.IsSaved)
                .map((row) => ({
                    NewConsentStatus: row.NewConsentStatus,
                    ConsentStatusAt: row.ConsentStatusAt instanceof Date ? new Date(row.ConsentStatusAt.getTime()) : new Date(),
                    ConsentSource: (row.ConsentSource as ContactConsentSource | null | undefined) ?? null,
                    ConsentDetails: row.ConsentDetails ?? null,
                    RecordedByUserID: row.RecordedByUserID ?? null,
                }));
            const initialHistoryCount = this.History.Items.length;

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
                    const saved = await super.Save(options);
                    if (!saved) {
                        return false;
                    }
                    if (shouldCascadeWideOptOut && contactMethodID) {
                        await ReconcileWideOptOutCascade(provider, {
                            ContactMethodID: contactMethodID,
                            PurposeID: purposeID,
                            RequestingOrganizationID: requestingOrgID,
                            At: effectiveAt,
                            Source: effectiveSource,
                            Details: effectiveDetails,
                            RecordedByUserID: effectiveRecordedBy,
                            ContextUser: this.ActiveUser ?? undefined,
                        });
                    }
                    return true;
                });
                if (ok) {
                    this.pendingPostSaveReconcile = null;
                }
                return ok;
            } catch (err) {
                await this.restoreStateAfterRollback(
                    wasSavedBefore,
                    fieldSnapshots,
                    queuedHistorySnapshots,
                    initialHistoryCount,
                );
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
        let effectiveAt: Date;
        try {
            effectiveAt = await resolveEffectiveAt(provider);
            await applyPreSaveRules(provider, effectiveAt);
        } catch (err) {
            const message = err instanceof Error ? err.message : String(err);
            LogError(
                `ContactMethodConsentEntityServer.Save: pre-save reconciliation check failed on contactMethod=${contactMethodID}: ${message}`,
            );
            return RefuseSave(this, `Consent reconciliation failed: ${message}`);
        }

        const saved = await super.Save(options);
        if (!saved) {
            return false;
        }
        if (!contactMethodID || (!shouldCascadeWideOptOut && !shouldCheckNarrowWiderOptOut)) {
            this.pendingPostSaveReconcile = null;
            return true;
        }

        const reconcileTask: PendingPostSaveReconcile = {
            contactMethodID,
            purposeID,
            requestingOrgID,
            shouldCascadeWideOptOut,
            shouldCheckNarrowWiderOptOut,
            effectiveAt,
            effectiveSource,
            effectiveDetails,
            effectiveRecordedBy,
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
                            At: task.effectiveAt,
                            Source: task.effectiveSource,
                            Details: task.effectiveDetails,
                            RecordedByUserID: task.effectiveRecordedBy,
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
                            if (await reloaded.Load(this.ID) && reloaded.ConsentStatus !== 'Opted Out') {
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
     * Restores dirty field state, saved flag, and queued history entries after a Path A transaction
     * rolls back so a caller retrying `Save()` persists the record and reconciles instead of
     * seeing a clean entity and returning `true`.
     */
    private async restoreStateAfterRollback(
        wasSavedBefore: boolean,
        fieldSnapshots: ReadonlyArray<{ field: EntityField; state: EntityFieldState }>,
        queuedHistorySnapshots: ReadonlyArray<QueuedHistorySnapshot>,
        initialHistoryCount: number,
    ): Promise<void> {
        if (!wasSavedBefore && this.IsSaved) {
            this.NewRecord();
        }
        for (const { field, state } of fieldSnapshots) {
            if (typeof field.RestoreState === 'function') {
                field.RestoreState(state);
            }
        }
        // Remove any extra history rows added during the rolled-back attempt and re-queue any
        // caller-supplied history rows that were finalized before rollback.
        const currentItems = this.History?.Items;
        if (Array.isArray(currentItems)) {
            if (currentItems.length > initialHistoryCount) {
                const extras = currentItems.slice(initialHistoryCount);
                for (const extra of extras) {
                    if (typeof this.History.Remove === 'function') {
                        this.History.Remove(extra);
                    }
                }
            }
            const hasUnsaved = this.History.Items.some((row) => !row.IsSaved);
            if (!hasUnsaved && queuedHistorySnapshots.length > 0) {
                for (const snap of queuedHistorySnapshots) {
                    const reQueued = await this.RecordConsentChange(
                        snap.ConsentSource,
                        snap.ConsentStatusAt,
                        snap.ConsentDetails,
                    );
                    reQueued.NewConsentStatus = snap.NewConsentStatus;
                    reQueued.RecordedByUserID = snap.RecordedByUserID;
                }
            }
        }
    }
}

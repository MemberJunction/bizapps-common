/**
 * Server-side `ContactMethodConsent` entity subclass ensuring direct staff saves (the contact
 * method form, GraphQL mutations, or direct in-process `entity.Save()`) enforce the exact same
 * consent reconciliation invariants as `ContactPreferenceEngine.SetConsent`:
 *
 * 1. **Wide `'Opted Out'` (`ConsentPurposeID == null` and/or `RequestingOrganizationID == null`):**
 *    cascades strictly narrower `'Opted In'` rows on the same contact method whose latest history
 *    is not newer than the save timestamp via the shared `ReconcileWideOptOutCascade` helper.
 * 2. **Narrow `'Opted In'` (`ConsentPurposeID != null` or `RequestingOrganizationID != null`):**
 *    checks strictly wider `'Opted Out'` rows via `FindNewerWiderOptOut`; if a strictly newer
 *    wider `'Opted Out'` exists (`t2 > t1`), keeps effective status `'Opted Out'` while preserving
 *    full history (`t1` opt-in + `t2` cascaded opt-out when needed).
 *
 * **Transaction & provider isolation:**
 * - On an `MJServer` per-request provider (or any isolated provider `!== Metadata.Provider`),
 *   wraps the parent `ContactMethod` row lock, `super.Save(options)`, and reconciliation in one
 *   `RunInEntityTransaction`.
 * - On a direct in-process `Save()` on the shared process-global `Metadata.Provider`, never opens
 *   a transaction on `Metadata.Provider`: runs `super.Save(options)` as today, then runs wide
 *   opt-out reconciliation on an independent instance (`WithIsolatedConsentWriteProvider`). If
 *   that reconciliation fails, logs via `LogError` and calls `RefuseSave(this, ...)` so `Save()`
 *   returns `false` with `LatestResult.CompleteMessage` populated rather than silently reporting
 *   success.
 * - Cascaded child saves and saves already handled by `ContactPreferenceEngine.SetConsent` carry
 *   the `SKIP_CONSENT_RECONCILE` re-entrancy guard and bypass reconciliation.
 *
 * Under Option R (`ResolveConsentForScope` read-time rule), no `(Purpose, Org)` row materialization
 * is performed here.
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
    ContactMethodConsentEntity,
    FindNewerWiderOptOut,
    IsDatabaseProvider,
    ReconcileWideOptOutCascade,
    ShouldSkipConsentReconcile,
    WithIsolatedConsentWriteProvider,
    type ContactConsentSource,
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

@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Method Consents')
export class ContactMethodConsentEntityServer extends ContactMethodConsentEntity {
    public override async Save(options?: EntitySaveOptions): Promise<boolean> {
        if (ShouldSkipConsentReconcile(this)) {
            return super.Save(options);
        }

        const provider = MetadataOf(this);
        if (!provider) {
            return super.Save(options);
        }

        // Capture pending change details BEFORE super.Save clears Dirty / saves queued History items.
        const statusChanged = this.ConsentStatusChanged;
        const pendingHistory = this.History.Items.find(
            (row) => !row.IsSaved && row.NewConsentStatus === this.ConsentStatus,
        );
        if (!statusChanged && !pendingHistory) {
            return super.Save(options);
        }

        const effectiveStatus = this.ConsentStatus;
        const purposeID = this.ConsentPurposeID ?? null;
        const requestingOrgID = this.RequestingOrganizationID ?? null;
        const contactMethodID = this.ContactMethodID;
        const isWideOptOut =
            effectiveStatus === 'Opted Out' && (purposeID === null || requestingOrgID === null);
        const isNarrowOptIn =
            effectiveStatus === 'Opted In' && (purposeID !== null || requestingOrgID !== null);

        if (!isWideOptOut && !isNarrowOptIn) {
            return super.Save(options);
        }

        const effectiveAt =
            pendingHistory?.ConsentStatusAt instanceof Date
                ? pendingHistory.ConsentStatusAt
                : new Date();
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

        // Helper: if this is an older narrow Opted In behind a strictly newer wider Opted Out,
        // ensure effective status remains 'Opted Out' and both history rows are queued before save.
        const applyOlderNarrowOptInRule = async (readProvider: IMetadataProvider): Promise<void> => {
            if (!isNarrowOptIn || !contactMethodID) {
                return;
            }
            const newerWider = await FindNewerWiderOptOut(
                readProvider,
                contactMethodID,
                purposeID,
                requestingOrgID,
                effectiveAt,
                this.ActiveUser ?? undefined,
            );
            if (!newerWider) {
                return;
            }
            if (!pendingHistory) {
                const optInHist = await this.RecordConsentChange(
                    effectiveSource,
                    effectiveAt,
                    effectiveDetails,
                );
                optInHist.NewConsentStatus = 'Opted In';
                optInHist.RecordedByUserID = effectiveRecordedBy;
            }
            this.ConsentStatus = 'Opted Out';
            const cascadeHist = await this.RecordConsentChange(
                newerWider.Source,
                newerWider.At,
                newerWider.Details,
            );
            cascadeHist.NewConsentStatus = 'Opted Out';
            cascadeHist.RecordedByUserID = newerWider.RecordedByUserID;
        };

        const isSharedMetadataProvider =
            IsDatabaseProvider(provider) && provider === Metadata.Provider;

        // Path A: isolated / per-request provider (or non-database provider) — lock, save, and
        // reconcile atomically in ONE transaction on this entity's own provider.
        if (!isSharedMetadataProvider) {
            try {
                return await RunInEntityTransaction(asTransactionalProvider(provider), async () => {
                    if (contactMethodID) {
                        await AcquireContactMethodRowLock(
                            provider,
                            contactMethodID,
                            this.ActiveUser ?? undefined,
                        );
                    }
                    await applyOlderNarrowOptInRule(provider);
                    const saved = await super.Save(options);
                    if (!saved) {
                        return false;
                    }
                    if (isWideOptOut && contactMethodID) {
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
            } catch (err) {
                const message = err instanceof Error ? err.message : String(err);
                LogError(
                    `ContactMethodConsentEntityServer.Save: reconciliation failed on contactMethod=${contactMethodID}: ${message}`,
                );
                return RefuseSave(this, `Consent reconciliation failed: ${message}`);
            }
        }

        // Path B: direct in-process Save() on shared Metadata.Provider.
        // Never open a transaction on Metadata.Provider: check narrow opt-in pre-save, run
        // super.Save as today, then reconcile wide opt-out on an independent provider instance.
        try {
            await applyOlderNarrowOptInRule(provider);
        } catch (err) {
            const message = err instanceof Error ? err.message : String(err);
            LogError(
                `ContactMethodConsentEntityServer.Save: pre-save wider opt-out check failed on contactMethod=${contactMethodID}: ${message}`,
            );
            return RefuseSave(this, `Consent reconciliation failed: ${message}`);
        }

        const saved = await super.Save(options);
        if (!saved || !isWideOptOut || !contactMethodID) {
            return saved;
        }

        try {
            await WithIsolatedConsentWriteProvider(provider, async (isolated) => {
                await RunInEntityTransaction(asTransactionalProvider(isolated), async () => {
                    await AcquireContactMethodRowLock(
                        isolated,
                        contactMethodID,
                        this.ActiveUser ?? undefined,
                    );
                    await ReconcileWideOptOutCascade(isolated, {
                        ContactMethodID: contactMethodID,
                        PurposeID: purposeID,
                        RequestingOrganizationID: requestingOrgID,
                        At: effectiveAt,
                        Source: effectiveSource,
                        Details: effectiveDetails,
                        RecordedByUserID: effectiveRecordedBy,
                        ContextUser: this.ActiveUser ?? undefined,
                    });
                });
            });
            return true;
        } catch (err) {
            const message = err instanceof Error ? err.message : String(err);
            LogError(
                `ContactMethodConsentEntityServer.Save: post-save wide opt-out reconciliation on independent instance failed for contactMethod=${contactMethodID}: ${message}`,
            );
            return RefuseSave(this, `Consent reconciliation failed after save: ${message}`);
        }
    }
}

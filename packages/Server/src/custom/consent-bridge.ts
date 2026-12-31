/**
 * Communication consent bridge connecting BizApps Common's `ContactPreferenceEngine`
 * (`ContactMethodConsent` / `ContactMethodConsentHistory`) to MemberJunction's pluggable
 * `BaseCommunicationConsentBridge` seam (`@memberjunction/communication-types`).
 *
 * ## Multi-Method Roll-Up Policy (Intentional Divergence from `ContactPreferenceEngine.DecideContact`)
 *
 * `ContactPreferenceEngine.CanContact` / `DecideContact` asks whether *any* usable address exists
 * for a subject ("an opt-in anywhere wins"). By contrast, MJ Core calls
 * `EvaluateExternalConsent` **before** endpoint selection, without supplying the destination
 * address. Because this bridge does not know which address Core will mail, it fails closed across
 * a principal's contact methods on the channel:
 *
 * - **Any** contact method on the channel resolves to `'Opted Out'` -> returns `'Opted Out'`
 *   with `ConsentAt = max(ConsentStatusAt)` across opted-out methods.
 * - Else **every** contact method on the channel (at least one) resolves to `'Opted In'` ->
 *   returns `'Opted In'` with `ConsentAt = min(ConsentStatusAt)` (strictly conservative for both
 *   recency comparison and `ConsentExpiry`).
 * - Else (zero methods, mix of `'Opted In'` and `'Not Specified'`, or all `'Not Specified'`) ->
 *   returns `{ State: 'Unknown' }`.
 *
 * ## Execution User & RLS Limit Note
 *
 * - **`EvaluateExternalConsent` (read path)** executes all reads as the caller's `contextUser`
 *   using `ctx.Provider` when supplied. On a host that adds custom Row-Level Security (RLS) to
 *   `MJ_BizApps_Common: Contact Methods` or `MJ_BizApps_Common: Contact Method Consents`:
 *   - a caller who cannot read a principal's contact methods receives `{ State: 'Unknown' }`; and
 *   - a row filter hiding a purpose-specific `'Opted Out'` row can leave a visible general
 *     `'Opted In'` row, causing this bridge to answer `'Opted In'`.
 * - **`OnConsentChanged` (inbound sync)** splits reads and writes by least privilege:
 *   1. Reference catalog, preference, and sender-to-organization reads (`Contact Types`,
 *      `Consent Purposes`, `MJ: Communication Preferences`, `MJ: Communication Senders`,
 *      `MJ: Communication Sender Types`, and mirrored `Organizations`) run as the caller's
 *      `contextUser`. If the caller cannot read a catalog, the read fails, this bridge throws,
 *      and Core records a bridge error.
 *   2. Reading `MJ: Communication Logs` (`RecipientAddress`) uses `resolveCommunicationLogReadUser`
 *      (`WellKnownUserSource.Instance.GetSystemUserOr`), matching MJ Core's `ResolveErasureLogUser`
 *      in `CommsActivityWorker`, because the `UI: Own Communication Logs` policy hides send logs
 *      from users who did not own the originating run.
 *   3. Common consent writes (`OptOutByValue` / `SetConsent`, including their contact-method and
 *      existing-consent/history upsert reads) run as `WellKnownUserSource.Instance.GetSystemUserOr`
 *      because `UI` holds read-only permissions on `Contact Method Consents` and
 *      `Contact Method Consent Histories` (Common ships no row filter on `Contact Methods`; using
 *      the write user also ensures host-added filters or non-read callers do not silently drop an
 *      unsubscribe). Every written history row records the acting `contextUser.ID` in
 *      `RecordedByUserID` as well as in `ConsentDetails` JSON.
 *
 * ## Address Case-Sensitivity on PostgreSQL
 *
 * On `Opted Out`, this bridge passes the trimmed original `RecipientAddress` (never lowercased)
 * to `ContactPreferenceEngine.OptOutByValue`, which filters `Value = '<input>'`. Because Common
 * does not normalize stored `ContactMethod.Value` strings (`ActivitySync/src/identity.ts:96-99`),
 * exact-case matches succeed on both SQL Server and PostgreSQL; case-differing duplicates across
 * records match on SQL Server (default CI collation) but do not match on PostgreSQL (case-sensitive
 * equality — known engine limit). The `Opted In` path filters the principal's methods in JavaScript
 * using case-insensitive comparison.
 *
 * @module @mj-biz-apps/common-server
 */
import {
    LogError,
    LogStatus,
    Metadata,
    RunView,
    WellKnownUserSource,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import type {
    MJCommunicationLogEntity,
    MJCommunicationPreferenceEntity,
    MJCommunicationSenderEntity,
    MJCommunicationSenderTypeEntity,
} from '@memberjunction/core-entities';
import {
    BaseCommunicationConsentBridge,
    type ConsentChangeEvent,
    type ExternalConsentDecision,
    type ExternalConsentEvalContext,
    type MessageClass,
} from '@memberjunction/communication-types';
import { EscapeSQLString, IsValidUUID, RegisterClass, UUIDsEqual } from '@memberjunction/global';
import {
    ContactPreferenceEngine,
    type ConsentPurposeRow,
    type ContactConsentSource,
    type ContactTypeChannelRow,
    type mjBizAppsCommonContactMethodConsentEntity,
    type mjBizAppsCommonContactMethodConsentHistoryEntity,
    type mjBizAppsCommonContactMethodEntity,
    type mjBizAppsCommonOrganizationEntity,
} from '@mj-biz-apps/common-entities';

/** Stable unique bridge key registered with MJ's ClassFactory and used for OriginBridgeKey loop prevention. */
export const BIZAPPS_COMMON_BRIDGE_KEY = 'bizapps-common';

const PEOPLE_ENTITY = 'MJ_BizApps_Common: People';
const ORGANIZATIONS_ENTITY = 'MJ_BizApps_Common: Organizations';
const COMPANIES_ENTITY = 'MJ: Companies';
const CONTACT_TYPES_ENTITY = 'MJ_BizApps_Common: Contact Types';
const CONSENT_PURPOSES_ENTITY = 'MJ_BizApps_Common: Consent Purposes';
const CONTACT_METHODS_ENTITY = 'MJ_BizApps_Common: Contact Methods';
const CONSENTS_ENTITY = 'MJ_BizApps_Common: Contact Method Consents';
const CONSENT_HISTORIES_ENTITY = 'MJ_BizApps_Common: Contact Method Consent Histories';
const SENDERS_ENTITY = 'MJ: Communication Senders';
const SENDER_TYPES_ENTITY = 'MJ: Communication Sender Types';
const PREFERENCES_ENTITY = 'MJ: Communication Preferences';
const COMMUNICATION_LOGS_ENTITY = 'MJ: Communication Logs';
const BRIDGE_SOURCE_LABEL = 'BizApps Common';

type ContactMethodRow = Pick<mjBizAppsCommonContactMethodEntity, 'ID' | 'Value' | 'ContactTypeID'>;
type ConsentDetailRow = Pick<
    mjBizAppsCommonContactMethodConsentEntity,
    'ID' | 'ContactMethodID' | 'ConsentPurposeID' | 'RequestingOrganizationID' | 'ConsentStatus'
>;
type ConsentHistoryTimestampRow = Pick<
    mjBizAppsCommonContactMethodConsentHistoryEntity,
    'ContactMethodConsentID' | 'ConsentStatusAt'
>;
type SenderRow = Pick<MJCommunicationSenderEntity, 'ID' | 'CommunicationSenderTypeID' | 'RecordID'>;
type SenderTypeRow = Pick<MJCommunicationSenderTypeEntity, 'ID' | 'EntityID'>;
type MirroredOrgRow = Pick<mjBizAppsCommonOrganizationEntity, 'ID'>;
type PreferenceRow = Pick<MJCommunicationPreferenceEntity, 'ID' | 'MessageClass'>;
type CommunicationLogRow = Pick<MJCommunicationLogEntity, 'ID' | 'RecipientAddress'>;

interface ReferenceCacheEntry {
    contactTypes: ContactTypeChannelRow[];
    purposes: ConsentPurposeRow[];
    senderOrgMap: Map<string, string | null>;
}

/**
 * Maps an MJ Core `ConsentChangeEvent.Source` to BizApps Common's
 * `CK_ContactMethodConsentHistory_ConsentSource` vocabulary.
 */
export function MapCoreConsentSource(
    source: ConsentChangeEvent['Source'],
    state: 'Opted In' | 'Opted Out',
): ContactConsentSource {
    switch (source) {
        case 'One-Click Header':
        case 'Provider Webhook':
            return state === 'Opted Out' ? 'Unsubscribe Link' : 'Other';
        case 'Preference Center':
        case 'Signup Form':
            return 'Web Form';
        case 'Import':
            return 'Import';
        case 'Admin':
            return 'Staff';
        default:
            return 'Other';
    }
}

function toValidDate(value: Date | string | null | undefined): Date | undefined {
    if (!value) return undefined;
    const d = value instanceof Date ? value : new Date(value);
    return Number.isNaN(d.getTime()) ? undefined : d;
}

@RegisterClass(BaseCommunicationConsentBridge, BIZAPPS_COMMON_BRIDGE_KEY)
export class BizAppsCommonConsentBridge extends BaseCommunicationConsentBridge {
    /**
     * Per-send instance cache of reference lookups (ContactTypes, ConsentPurposes, Sender -> Organization).
     * Core constructs a fresh bridge instance per send (`ConsentBridgeDiscoveryCache.InstantiateBridges` /
     * `EvaluateConsentBridgesBatch`), so this cache lives only for the duration of a single send evaluation batch.
     */
    private readonly _cacheByProvider = new WeakMap<IMetadataProvider, ReferenceCacheEntry>();

    public get BridgeKey(): string {
        return BIZAPPS_COMMON_BRIDGE_KEY;
    }

    public AppliesToEntity(entityID: string, entityName?: string): boolean {
        const resolvedName = this.resolveEntityName(entityID, entityName, Metadata.Provider);
        return resolvedName === PEOPLE_ENTITY || resolvedName === ORGANIZATIONS_ENTITY;
    }

    public async EvaluateExternalConsent(
        ctx: ExternalConsentEvalContext,
        contextUser: UserInfo,
    ): Promise<ExternalConsentDecision> {
        const provider = ctx.Provider ?? Metadata.Provider;
        if (!provider) {
            return { State: 'Unknown' };
        }

        const entityName = this.resolveEntityName(ctx.Principal.EntityID, ctx.EntityName, provider);
        if (entityName !== PEOPLE_ENTITY && entityName !== ORGANIZATIONS_ENTITY) {
            return { State: 'Unknown' };
        }

        if (!ctx.ChannelID || !IsValidUUID(ctx.ChannelID) || !ctx.Principal.RecordID || !IsValidUUID(ctx.Principal.RecordID)) {
            return { State: 'Unknown' };
        }

        const rv = RunView.FromMetadataProvider(provider);
        const refData = await this.getReferenceData(provider, rv, contextUser);

        // 1. Channel mapping: active ContactType rows whose CommunicationBaseMessageTypeID matches ctx.ChannelID.
        const matchingTypeIDs = refData.contactTypes
            .filter((t) => t.IsActive && UUIDsEqual(t.CommunicationBaseMessageTypeID, ctx.ChannelID!))
            .map((t) => t.ID);
        if (matchingTypeIDs.length === 0) {
            return { State: 'Unknown' };
        }

        // 2. Purpose mapping per MessageClass.
        const purposeResolution = this.resolvePurposeForMessageClass(ctx.MessageClass, refData.purposes, Boolean(ctx.PreferenceID), ctx.Now);
        if (purposeResolution.shortCircuit) {
            return purposeResolution.shortCircuit;
        }
        const purposeID = purposeResolution.purposeID;

        // 3. Sender -> RequestingOrganizationID resolution.
        const requestingOrgID = ctx.SenderID
            ? await this.resolveSenderOrganizationID(ctx.SenderID, provider, rv, refData, contextUser)
            : null;

        // 4. Load the principal's contact methods on the channel (as contextUser — honors host RLS).
        const subjectCol = entityName === PEOPLE_ENTITY ? 'PersonID' : 'OrganizationID';
        const typeList = matchingTypeIDs.map((id) => `'${EscapeSQLString(id)}'`).join(',');
        const methodsRes = await rv.RunView<ContactMethodRow>(
            {
                EntityName: CONTACT_METHODS_ENTITY,
                ExtraFilter: `${subjectCol} = '${EscapeSQLString(ctx.Principal.RecordID)}' AND ContactTypeID IN (${typeList})`,
                Fields: ['ID', 'Value', 'ContactTypeID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!methodsRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading contact methods: ${methodsRes.ErrorMessage}`);
        }
        const methods = methodsRes.Results ?? [];
        if (methods.length === 0) {
            return { State: 'Unknown' };
        }

        // 5. Load matching consent rows for those contact methods.
        const methodIdList = methods.map((m) => `'${EscapeSQLString(m.ID)}'`).join(',');
        const purposeFilter = purposeID
            ? `(ConsentPurposeID = '${EscapeSQLString(purposeID)}' OR ConsentPurposeID IS NULL)`
            : 'ConsentPurposeID IS NULL';
        const consentsRes = await rv.RunView<ConsentDetailRow>(
            {
                EntityName: CONSENTS_ENTITY,
                ExtraFilter: `${purposeFilter} AND ContactMethodID IN (${methodIdList})`,
                Fields: ['ID', 'ContactMethodID', 'ConsentPurposeID', 'RequestingOrganizationID', 'ConsentStatus'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!consentsRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading contact method consents: ${consentsRes.ErrorMessage}`);
        }
        const consentRows = consentsRes.Results ?? [];
        if (consentRows.length === 0) {
            return { State: 'Unknown' };
        }

        // 6. Resolve each method's governing consent row(s).
        //    - Mapped sender (requestingOrgID !== null): standard 4-rung scope ladder via ResolveConsentForScope.
        //    - Unmapped / null sender (requestingOrgID === null): fail closed across organizations — ANY
        //      'Opted Out' row on the method for (purposeID or NULL) at ANY RequestingOrganizationID blocks;
        //      otherwise fall back to general (RequestingOrganizationID IS NULL) scope resolution for Opted In.
        const optedOutConsents: ConsentDetailRow[] = [];
        const optedInConsents: ConsentDetailRow[] = [];
        let hasUnspecifiedMethod = false;

        for (const method of methods) {
            const mine = consentRows.filter((c) => UUIDsEqual(c.ContactMethodID, method.ID));
            if (requestingOrgID === null) {
                const anyOptOut = mine.filter((c) => c.ConsentStatus === 'Opted Out');
                if (anyOptOut.length > 0) {
                    optedOutConsents.push(...anyOptOut);
                    continue;
                }
                const resolved = ContactPreferenceEngine.ResolveConsentForScope(mine, {
                    PurposeID: purposeID,
                    RequestingOrganizationID: null,
                });
                if (resolved?.ConsentStatus === 'Opted In') {
                    optedInConsents.push(resolved);
                } else {
                    hasUnspecifiedMethod = true;
                }
            } else {
                const resolved = ContactPreferenceEngine.ResolveConsentForScope(mine, {
                    PurposeID: purposeID,
                    RequestingOrganizationID: requestingOrgID,
                });
                if (resolved?.ConsentStatus === 'Opted Out') {
                    optedOutConsents.push(resolved);
                } else if (resolved?.ConsentStatus === 'Opted In') {
                    optedInConsents.push(resolved);
                } else {
                    hasUnspecifiedMethod = true;
                }
            }
        }

        // 7. Fail-closed roll-up across channel methods: any Opted Out blocks; Opted In only if ALL methods are Opted In.
        if (optedOutConsents.length > 0) {
            const latestByConsent = await this.loadLatestHistoryTimestamps(
                optedOutConsents.map((c) => c.ID),
                rv,
                contextUser,
            );
            // Strictly fail-closed: if ANY opted-out row lacks history, omit ConsentAt so
            // ComplianceGate treats the opt-out as authoritative rather than letting a newer
            // local opt-in outrank an opt-out whose timestamp could not be read.
            let maxAt: Date | undefined;
            let allHaveHistory = true;
            for (const c of optedOutConsents) {
                const ts = latestByConsent.get(c.ID.toLowerCase());
                if (!ts) {
                    allHaveHistory = false;
                    break;
                }
                if (!maxAt || ts.getTime() > maxAt.getTime()) {
                    maxAt = ts;
                }
            }
            return {
                State: 'Opted Out',
                ...(allHaveHistory && maxAt ? { ConsentAt: maxAt } : {}),
                Reason: requestingOrgID
                    ? 'Contact method is opted out in BizApps Common.'
                    : 'Contact method is opted out in BizApps Common (fail-closed across organizations for unmapped sender).',
                Source: BRIDGE_SOURCE_LABEL,
            };
        }

        if (!hasUnspecifiedMethod && optedInConsents.length === methods.length) {
            const latestByConsent = await this.loadLatestHistoryTimestamps(
                optedInConsents.map((c) => c.ID),
                rv,
                contextUser,
            );
            // Strictly conservative: if ANY opted-in method lacks history, omit ConsentAt so ComplianceGate fails closed.
            let minAt: Date | undefined;
            let allHaveHistory = true;
            for (const c of optedInConsents) {
                const ts = latestByConsent.get(c.ID.toLowerCase());
                if (!ts) {
                    allHaveHistory = false;
                    break;
                }
                if (!minAt || ts.getTime() < minAt.getTime()) {
                    minAt = ts;
                }
            }
            return {
                State: 'Opted In',
                ...(allHaveHistory && minAt ? { ConsentAt: minAt } : {}),
                Source: BRIDGE_SOURCE_LABEL,
            };
        }

        return { State: 'Unknown' };
    }

    public async OnConsentChanged(event: ConsentChangeEvent, contextUser: UserInfo): Promise<void> {
        // Core already skips bridges matching OriginBridgeKey, but guard defensively here as well.
        if (event.OriginBridgeKey === BIZAPPS_COMMON_BRIDGE_KEY) {
            return;
        }
        // Common has no 'Pending' consent state.
        if (event.State === 'Pending') {
            return;
        }

        const provider = Metadata.Provider;
        if (!provider) {
            throw new Error('BizAppsCommonConsentBridge.OnConsentChanged: no active Metadata.Provider');
        }

        const entityName = this.resolveEntityName(event.Principal.EntityID, event.EntityName, provider);
        if (entityName !== PEOPLE_ENTITY && entityName !== ORGANIZATIONS_ENTITY) {
            return;
        }
        if (!event.Principal.RecordID || !IsValidUUID(event.Principal.RecordID)) {
            return;
        }

        const writeUser = await this.resolveSystemWriteUser(provider, contextUser);
        const rv = RunView.FromMetadataProvider(provider);
        // Rows 1-3 (catalogs, preference lookup, sender-to-organization mapping) run as the caller.
        const refData = await this.getReferenceData(provider, rv, contextUser);

        // Configure ContactPreferenceEngine with writeUser + active provider so writes run cleanly under System user.
        const engine = ContactPreferenceEngine.Instance;
        await engine.Config(false, writeUser, provider);

        // Resolve Purpose from event.PreferenceID -> MessageClass (as caller).
        const { purposeName, unmapped: purposeUnmapped } = await this.resolvePurposeNameForEvent(
            event.PreferenceID ?? null,
            refData.purposes,
            rv,
            contextUser,
        );
        // Never widen an unmapped or missing PreferenceID opt-in to general scope (Purpose = null).
        if (event.State === 'Opted In' && purposeUnmapped) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} because PreferenceID ${event.PreferenceID} did not resolve to a configured Common consent purpose.`,
            );
            return;
        }

        // Resolve RequestingOrganizationID from event.SenderID (as caller; null when unmapped -> general scope, fail-closed).
        const requestingOrgID = event.SenderID
            ? await this.resolveSenderOrganizationID(event.SenderID, provider, rv, refData, contextUser)
            : null;

        const consentSource = MapCoreConsentSource(event.Source, event.State);
        const consentDetails = JSON.stringify({
            CoreSource: event.Source,
            PreferenceID: event.PreferenceID ?? null,
            SenderID: event.SenderID ?? null,
            ChannelID: event.ChannelID ?? null,
            CommunicationLogID: event.CommunicationLogID ?? null,
            OriginBridgeKey: event.OriginBridgeKey ?? null,
            ActingUserID: contextUser.ID,
        });

        const logReadUser = await this.resolveCommunicationLogReadUser(provider, contextUser);
        const recipientAddress = event.CommunicationLogID
            ? await this.loadCommunicationLogRecipientAddress(event.CommunicationLogID, rv, logReadUser)
            : null;

        const errors: string[] = [];

        if (event.State === 'Opted Out') {
            let addressedSucceeded = false;
            if (recipientAddress) {
                // Pass trimmed original casing to OptOutByValue (Common does not normalize stored
                // ContactMethod.Value; lowercasing would break mixed-case exact matches on PostgreSQL).
                const out = await engine.OptOutByValue(
                    recipientAddress.trim(),
                    { Purpose: purposeName, RequestingOrganizationID: requestingOrgID },
                    consentSource,
                    event.ConsentAt,
                    consentDetails,
                    writeUser,
                    contextUser.ID,
                );
                if (out.Errors.length > 0) {
                    for (const err of out.Errors) {
                        errors.push(`OptOutByValue(${err})`);
                    }
                    LogError(`BizAppsCommonConsentBridge: OptOutByValue reported ${out.Errors.length} error(s) for ${entityName} ${event.Principal.RecordID}`);
                }
                const succeededCount = out.Matched - out.Errors.length;
                addressedSucceeded = succeededCount > 0;
            }

            if (!addressedSucceeded) {
                // Fallback: opt out all active principal methods on the channel when address lookup
                // was absent, matched 0 rows, or failed every matched write.
                const targetMethods = await this.loadPrincipalMethodsForEvent(
                    entityName,
                    event.Principal.RecordID,
                    event.ChannelID ?? null,
                    refData.contactTypes,
                    rv,
                    writeUser,
                );
                if (targetMethods.length === 0) {
                    LogStatus(
                        `BizAppsCommonConsentBridge: no contact methods found for ${entityName} ${event.Principal.RecordID} during Opted Out fallback.`,
                    );
                }
                for (const method of targetMethods) {
                    const res = await engine.SetConsent(
                        {
                            ContactMethodID: method.ID,
                            Purpose: purposeName,
                            RequestingOrganizationID: requestingOrgID,
                            Status: 'Opted Out',
                            Source: consentSource,
                            Details: consentDetails,
                            At: event.ConsentAt,
                            RecordedByUserID: contextUser.ID,
                        },
                        writeUser,
                    );
                    if (!res.Success) {
                        const errText = `contactMethod=${method.ID}: ${res.ErrorMessage ?? 'unknown error'}`;
                        errors.push(errText);
                        LogError(`BizAppsCommonConsentBridge: failed opting out ${errText}`);
                    }
                }
            }

            if (errors.length > 0) {
                throw new Error(
                    `BizAppsCommonConsentBridge.OnConsentChanged failed for ${entityName} ${event.Principal.RecordID}: ${errors.join('; ')}`,
                );
            }
            return;
        }

        // event.State === 'Opted In': strictly address-matched — NEVER spreads across unconfirmed addresses.
        if (!recipientAddress) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} because no CommunicationLog RecipientAddress was resolved.`,
            );
            return;
        }

        const principalMethods = await this.loadPrincipalMethodsForEvent(
            entityName,
            event.Principal.RecordID,
            event.ChannelID ?? null,
            refData.contactTypes,
            rv,
            writeUser,
        );
        const normalizedTarget = recipientAddress.trim().toLowerCase();
        const matchedMethods = principalMethods.filter((m) => (m.Value ?? '').trim().toLowerCase() === normalizedTarget);
        if (matchedMethods.length === 0) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} — no contact method matched the resolved recipient address.`,
            );
            return;
        }

        for (const method of matchedMethods) {
            const res = await engine.SetConsent(
                {
                    ContactMethodID: method.ID,
                    Purpose: purposeName,
                    RequestingOrganizationID: requestingOrgID,
                    Status: 'Opted In',
                    Source: consentSource,
                    Details: consentDetails,
                    At: event.ConsentAt,
                    RecordedByUserID: contextUser.ID,
                },
                writeUser,
            );
            if (!res.Success) {
                const errText = `contactMethod=${method.ID}: ${res.ErrorMessage ?? 'unknown error'}`;
                errors.push(errText);
                LogError(`BizAppsCommonConsentBridge: failed opting in ${errText}`);
            }
        }

        if (errors.length > 0) {
            throw new Error(
                `BizAppsCommonConsentBridge.OnConsentChanged failed for ${entityName} ${event.Principal.RecordID}: ${errors.join('; ')}`,
            );
        }
    }

    /**
     * Resolves the System user for mirroring Core consent writes into Common's consent tables
     * (where `UI` is read-only), falling back to `fallbackUser` when no System user is seeded.
     */
    private async resolveSystemWriteUser(provider: IMetadataProvider, fallbackUser: UserInfo): Promise<UserInfo> {
        return WellKnownUserSource.Instance.GetSystemUserOr(provider, fallbackUser);
    }

    /**
     * Resolves the user for reading `MJ: Communication Logs.RecipientAddress` during inbound
     * consent sync. MJ's sensitive policy `UI: Own Communication Logs` restricts `UI` readers to
     * logs of communication runs they own, whereas the person recording an unsubscribe is normally
     * not the owner of the run that sent the message. Mirrors MJ Core's `ResolveErasureLogUser` in
     * `CommsActivityWorker` by reading through `WellKnownUserSource.Instance.GetSystemUserOr`.
     */
    private async resolveCommunicationLogReadUser(provider: IMetadataProvider, fallbackUser: UserInfo): Promise<UserInfo> {
        return WellKnownUserSource.Instance.GetSystemUserOr(provider, fallbackUser);
    }

    private resolveEntityName(entityID: string, entityName: string | undefined, provider: IMetadataProvider | null | undefined): string | null {
        if (entityName && entityName.trim().length > 0) {
            return entityName.trim();
        }
        if (!entityID || !provider?.Entities) {
            return null;
        }
        const found = provider.Entities.find((e) => UUIDsEqual(e.ID, entityID));
        return found?.Name ?? null;
    }

    private resolvePurposeForMessageClass(
        messageClass: MessageClass,
        purposes: ReadonlyArray<ConsentPurposeRow>,
        hasPreference: boolean,
        now: Date,
    ): { purposeID: string | null; shortCircuit?: ExternalConsentDecision } {
        const findByName = (name: string): string | null => {
            const lower = name.toLowerCase();
            return purposes.find((p) => p.Name.trim().toLowerCase() === lower)?.ID ?? null;
        };

        if (messageClass === 'Marketing') {
            const id = findByName('Marketing');
            if (!id) {
                return {
                    purposeID: null,
                    shortCircuit: {
                        State: 'Opted Out',
                        ConsentAt: now,
                        Reason: "Common consent purpose 'Marketing' is not configured.",
                        Source: BRIDGE_SOURCE_LABEL,
                    },
                };
            }
            return { purposeID: id };
        }

        if (messageClass === 'Transactional') {
            const id = findByName('Transactional');
            if (!id) {
                if (hasPreference) {
                    return {
                        purposeID: null,
                        shortCircuit: {
                            State: 'Opted Out',
                            ConsentAt: now,
                            Reason: "Common consent purpose 'Transactional' is not configured.",
                            Source: BRIDGE_SOURCE_LABEL,
                        },
                    };
                }
                return { purposeID: null, shortCircuit: { State: 'Unknown' } };
            }
            return { purposeID: id };
        }

        // 'Operational': falls back to general row (ConsentPurposeID IS NULL) when not seeded.
        return { purposeID: findByName('Operational') };
    }

    private async resolvePurposeNameForEvent(
        preferenceID: string | null,
        purposes: ReadonlyArray<ConsentPurposeRow>,
        rv: RunView,
        user: UserInfo,
    ): Promise<{ purposeName: string | null; unmapped: boolean }> {
        if (!preferenceID) {
            return { purposeName: null, unmapped: false };
        }
        if (!IsValidUUID(preferenceID)) {
            return { purposeName: null, unmapped: true };
        }
        const prefRes = await rv.RunView<PreferenceRow>(
            {
                EntityName: PREFERENCES_ENTITY,
                ExtraFilter: `ID = '${EscapeSQLString(preferenceID)}'`,
                Fields: ['ID', 'MessageClass'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!prefRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading preference ${preferenceID}: ${prefRes.ErrorMessage}`);
        }
        const messageClass = prefRes.Results?.[0]?.MessageClass;
        if (!messageClass) {
            return { purposeName: null, unmapped: true };
        }
        const match = purposes.find((p) => p.Name.trim().toLowerCase() === messageClass.toLowerCase());
        return match ? { purposeName: match.Name, unmapped: false } : { purposeName: null, unmapped: true };
    }

    private async getReferenceData(
        provider: IMetadataProvider,
        rv: RunView,
        user: UserInfo,
    ): Promise<ReferenceCacheEntry> {
        const cached = this._cacheByProvider.get(provider);
        if (cached) {
            return cached;
        }

        const [typesRes, purposesRes] = await rv.RunViews(
            [
                {
                    EntityName: CONTACT_TYPES_ENTITY,
                    Fields: ['ID', 'Name', 'IsActive', 'CommunicationBaseMessageTypeID'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                {
                    EntityName: CONSENT_PURPOSES_ENTITY,
                    Fields: ['ID', 'Name', 'IsActive', 'Sequence'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
            ],
            user,
        );

        if (!typesRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed loading contact types: ${typesRes.ErrorMessage}`);
        }
        if (!purposesRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed loading consent purposes: ${purposesRes.ErrorMessage}`);
        }

        const entry: ReferenceCacheEntry = {
            contactTypes: (typesRes.Results ?? []) as ContactTypeChannelRow[],
            purposes: (purposesRes.Results ?? []) as ConsentPurposeRow[],
            senderOrgMap: new Map<string, string | null>(),
        };
        this._cacheByProvider.set(provider, entry);
        return entry;
    }

    private async resolveSenderOrganizationID(
        senderID: string,
        provider: IMetadataProvider,
        rv: RunView,
        refData: ReferenceCacheEntry,
        user: UserInfo,
    ): Promise<string | null> {
        if (!IsValidUUID(senderID)) {
            return null;
        }
        const cacheKey = senderID.toLowerCase();
        if (refData.senderOrgMap.has(cacheKey)) {
            return refData.senderOrgMap.get(cacheKey) ?? null;
        }

        const senderRes = await rv.RunView<SenderRow>(
            {
                EntityName: SENDERS_ENTITY,
                ExtraFilter: `ID = '${EscapeSQLString(senderID)}'`,
                Fields: ['ID', 'CommunicationSenderTypeID', 'RecordID'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!senderRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed loading sender ${senderID}: ${senderRes.ErrorMessage}`);
        }
        const sender = senderRes.Results?.[0];
        if (!sender || !sender.CommunicationSenderTypeID || !sender.RecordID || !IsValidUUID(sender.RecordID)) {
            refData.senderOrgMap.set(cacheKey, null);
            return null;
        }

        const typeRes = await rv.RunView<SenderTypeRow>(
            {
                EntityName: SENDER_TYPES_ENTITY,
                ExtraFilter: `ID = '${EscapeSQLString(sender.CommunicationSenderTypeID)}'`,
                Fields: ['ID', 'EntityID'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!typeRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed loading sender type ${sender.CommunicationSenderTypeID}: ${typeRes.ErrorMessage}`);
        }
        const senderType = typeRes.Results?.[0];
        if (!senderType?.EntityID) {
            refData.senderOrgMap.set(cacheKey, null);
            return null;
        }

        const targetEntityName = this.resolveEntityName(senderType.EntityID, undefined, provider);
        if (targetEntityName === ORGANIZATIONS_ENTITY) {
            refData.senderOrgMap.set(cacheKey, sender.RecordID);
            return sender.RecordID;
        }

        if (targetEntityName === COMPANIES_ENTITY) {
            const orgRes = await rv.RunView<MirroredOrgRow>(
                {
                    EntityName: ORGANIZATIONS_ENTITY,
                    ExtraFilter: `LinkedCompanyID = '${EscapeSQLString(sender.RecordID)}'`,
                    Fields: ['ID'],
                    MaxRows: 1,
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                user,
            );
            if (!orgRes.Success) {
                throw new Error(`BizAppsCommonConsentBridge: failed resolving mirrored organization for company ${sender.RecordID}: ${orgRes.ErrorMessage}`);
            }
            const orgID = orgRes.Results?.[0]?.ID ?? null;
            refData.senderOrgMap.set(cacheKey, orgID);
            return orgID;
        }

        refData.senderOrgMap.set(cacheKey, null);
        return null;
    }

    private async loadLatestHistoryTimestamps(
        consentIDs: ReadonlyArray<string>,
        rv: RunView,
        user: UserInfo,
    ): Promise<Map<string, Date>> {
        const result = new Map<string, Date>();
        const uniqueIDs = Array.from(new Set(consentIDs.filter((id) => IsValidUUID(id))));
        if (uniqueIDs.length === 0) {
            return result;
        }

        const idList = uniqueIDs.map((id) => `'${EscapeSQLString(id)}'`).join(',');
        const histRes = await rv.RunView<ConsentHistoryTimestampRow>(
            {
                EntityName: CONSENT_HISTORIES_ENTITY,
                ExtraFilter: `ContactMethodConsentID IN (${idList})`,
                Fields: ['ContactMethodConsentID', 'ConsentStatusAt'],
                OrderBy: 'ConsentStatusAt DESC',
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!histRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading consent history timestamps: ${histRes.ErrorMessage}`);
        }
        for (const row of histRes.Results ?? []) {
            const key = row.ContactMethodConsentID.toLowerCase();
            const parsed = toValidDate(row.ConsentStatusAt);
            if (!parsed) continue;
            const prev = result.get(key);
            if (!prev || parsed.getTime() > prev.getTime()) {
                result.set(key, parsed);
            }
        }
        return result;
    }

    private async loadCommunicationLogRecipientAddress(
        communicationLogID: string,
        rv: RunView,
        user: UserInfo,
    ): Promise<string | null> {
        if (!IsValidUUID(communicationLogID)) {
            return null;
        }
        const logRes = await rv.RunView<CommunicationLogRow>(
            {
                EntityName: COMMUNICATION_LOGS_ENTITY,
                ExtraFilter: `ID = '${EscapeSQLString(communicationLogID)}'`,
                Fields: ['ID', 'RecipientAddress'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!logRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading communication log ${communicationLogID}: ${logRes.ErrorMessage}`);
        }
        const addr = logRes.Results?.[0]?.RecipientAddress?.trim() ?? '';
        return addr.length > 0 ? addr : null;
    }

    private async loadPrincipalMethodsForEvent(
        entityName: string,
        recordID: string,
        channelID: string | null,
        contactTypes: ReadonlyArray<ContactTypeChannelRow>,
        rv: RunView,
        user: UserInfo,
    ): Promise<ContactMethodRow[]> {
        const subjectCol = entityName === PEOPLE_ENTITY ? 'PersonID' : 'OrganizationID';
        const matchingTypeIDs = channelID && IsValidUUID(channelID)
            ? contactTypes
                .filter((t) => t.IsActive && UUIDsEqual(t.CommunicationBaseMessageTypeID, channelID))
                .map((t) => t.ID)
            : contactTypes
                .filter((t) => t.IsActive && t.CommunicationBaseMessageTypeID !== null)
                .map((t) => t.ID);
        if (matchingTypeIDs.length === 0) {
            return [];
        }
        const typeList = matchingTypeIDs.map((id) => `'${EscapeSQLString(id)}'`).join(',');
        const methodsRes = await rv.RunView<ContactMethodRow>(
            {
                EntityName: CONTACT_METHODS_ENTITY,
                ExtraFilter: `${subjectCol} = '${EscapeSQLString(recordID)}' AND ContactTypeID IN (${typeList})`,
                Fields: ['ID', 'Value', 'ContactTypeID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!methodsRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed loading principal contact methods: ${methodsRes.ErrorMessage}`);
        }
        return methodsRes.Results ?? [];
    }
}

/**
 * Registers `BizAppsCommonConsentBridge` with MJ's ClassFactory.
 * Called from `LoadBizAppsCommonServer()` at MJAPI startup.
 */
export function LoadBizAppsCommonConsentBridge(): void {
    void BizAppsCommonConsentBridge;
}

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
 *   with `ConsentAt = max(ConsentStatusAt)` across opted-out methods (applies to both class-level
 *   and topic-named `PreferenceID != null` checks so Common opt-outs block Marketing sends).
 * - Else when `PreferenceID != null` (topic-named query) -> returns `{ State: 'Unknown' }`
 *   (Common never grants topic-specific `'Opted In'`; MJ Core's `CommunicationPrincipalPreference`
 *   remains the sole authority for topic opt-ins).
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
 *      unsubscribe). Every written history row records `RecordedByUserID = null` when the event
 *      arrived from a public/recipient/webhook route under the System user (no authenticated human
 *      actor) and `contextUser.ID` when an authenticated caller recorded it, while always recording
 *      `ActingUserID`, `CoreSource`, `OptInMethod`, and `ExpiresAt` in `ConsentDetails` JSON.
 *
 * ## Address Normalization & Remaining Cross-Record Limit
 *
 * MJ Core writes `CommunicationLog.RecipientAddress = target.Endpoint.NormalizedValue`
 * (`CommunicationSendService.ts:3034`), which lowercases emails and strips phone punctuation via
 * `NormalizeEndpointAddress`. On `Opted Out`, this bridge:
 * 1. calls `ContactPreferenceEngine.OptOutByValue` with the trimmed `RecipientAddress` to opt out
 *    cross-record exact matches; and
 * 2. always loads the principal's own channel contact methods and matches them with MJ's
 *    `NormalizeEndpointAddress(value, channelType)?.NormalizedValue`, opting out every matched
 *    method on the principal's record (guaranteeing mixed-case emails on PostgreSQL and formatted
 *    phone numbers on both SQL Server and PostgreSQL are always opted out for the principal).
 *
 * The `Opted In` path uses the same `NormalizeEndpointAddress` matching. The only remaining
 * case/format limit applies to *other* principals sharing an address with different casing on
 * PostgreSQL or different phone punctuation on either engine during `OptOutByValue`.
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
    MJCommunicationEndpointEntity,
    MJCommunicationLogEntity,
    MJCommunicationProviderMessageTypeEntity,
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
import { NormalizeEndpointAddress } from '@memberjunction/communication-engine';
import { EscapeSQLString, IsValidUUID, RegisterClass, UUIDSet, UUIDsEqual } from '@memberjunction/global';
import {
    ContactPreferenceEngine,
    WithIsolatedConsentWriteProvider,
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
const COMMUNICATION_LOGS_ENTITY = 'MJ: Communication Logs';
const PROVIDER_MESSAGE_TYPES_ENTITY = 'MJ: Communication Provider Message Types';
const COMMUNICATION_ENDPOINTS_ENTITY = 'MJ: Communication Endpoints';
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
type CommunicationLogRow = Pick<
    MJCommunicationLogEntity,
    'ID' | 'RecipientAddress' | 'CommunicationProviderMessageTypeID' | 'CommunicationEndpointID'
>;
type ProviderMessageTypeRow = Pick<MJCommunicationProviderMessageTypeEntity, 'ID' | 'CommunicationBaseMessageTypeID'>;
type EndpointChannelRow = Pick<MJCommunicationEndpointEntity, 'ID' | 'BaseMessageTypeID'>;

interface ReferenceCacheEntry {
    contactTypes: ContactTypeChannelRow[];
    purposes: ConsentPurposeRow[];
    senderOrgPromises: Map<string, Promise<string | null>>;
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

/**
 * Exhaustive classification of MJ Core's `ConsentSource` union into public/recipient/webhook
 * sources (which arrive unauthenticated under the System user) vs authenticated staff/API/import
 * sources. The `never` default ensures any future `ConsentSource` added by MJ Core fails Common's
 * TypeScript build instead of being silently misclassified.
 */
export function IsPublicConsentSource(source: ConsentChangeEvent['Source']): boolean {
    switch (source) {
        case 'One-Click Header':
        case 'Provider Webhook':
        case 'Preference Center':
        case 'Signup Form':
        case 'Policy':
        case 'System':
            return true;
        case 'Admin':
        case 'API':
        case 'Import':
            return false;
        default: {
            const exhaustive: never = source;
            throw new Error(`IsPublicConsentSource: unknown ConsentChangeEvent source '${String(exhaustive)}'`);
        }
    }
}

function normalizeAddressForChannel(raw: string, channelType?: string): string | null {
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
        return null;
    }
    const normalized = NormalizeEndpointAddress(trimmed, channelType)?.NormalizedValue;
    return normalized ?? trimmed.toLowerCase();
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
    private readonly _cacheByProvider = new WeakMap<IMetadataProvider, Promise<ReferenceCacheEntry>>();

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

        // Topic-named queries (PreferenceID != null): a Common 'Opted Out' still blocks the send
        // (fail-closed), while 'Opted In' is never returned so MJ Core's CommunicationPrincipalPreference
        // remains the sole authority for topic-specific opt-in.
        const hasPreference = ctx.PreferenceID != null && ctx.PreferenceID.trim().length > 0;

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
        const purposeResolution = this.resolvePurposeForMessageClass(ctx.MessageClass, refData.purposes, ctx.Now);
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
                    // Timestamp tie-break across matching scopes: when no decided exact (Purpose, Org) row
                    // exists (absent or 'Not Specified') and both (Purpose, null) and (null, Org) are
                    // 'Opted Out', include both so max(ConsentStatusAt) takes the later timestamp.
                    if (purposeID !== null) {
                        const exact = mine.find(
                            (c) =>
                                UUIDsEqual(c.ConsentPurposeID, purposeID) &&
                                UUIDsEqual(c.RequestingOrganizationID, requestingOrgID),
                        );
                        if (!exact || exact.ConsentStatus === 'Not Specified') {
                            const rung3 = mine.find(
                                (c) =>
                                    c.ConsentPurposeID === null &&
                                    UUIDsEqual(c.RequestingOrganizationID, requestingOrgID),
                            );
                            if (rung3 && rung3.ConsentStatus === 'Opted Out' && !UUIDsEqual(rung3.ID, resolved.ID)) {
                                optedOutConsents.push(rung3);
                            }
                        }
                    }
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

        // Topic-named queries never return 'Opted In' from Common; MJ Core's
        // CommunicationPrincipalPreference remains the sole authority for topic opt-in.
        if (hasPreference) {
            return { State: 'Unknown' };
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
        // Topic-level consent events (PreferenceID != null) are not written to Common;
        // MJ Core's CommunicationPrincipalPreference table remains the sole authority for topics.
        if (event.PreferenceID != null && event.PreferenceID.trim().length > 0) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping topic-level consent event (PreferenceID=${event.PreferenceID}) for principal ${event.Principal.RecordID}; Common records only unsubscribe-all and class-level consent.`,
            );
            return;
        }

        // `ConsentChangeEvent` carries no `Provider` property today, so inbound sync reads the
        // process's active `Metadata.Provider` for catalog reads and acquires an isolated provider
        // via WithIsolatedConsentWriteProvider for transactional writes.
        const provider = Metadata.Provider;
        if (!provider) {
            throw new Error('BizAppsCommonConsentBridge.OnConsentChanged: no active Metadata.Provider');
        }

        const entityName = this.resolveEntityName(event.Principal.EntityID, event.EntityName, provider);
        if (entityName !== PEOPLE_ENTITY && entityName !== ORGANIZATIONS_ENTITY) {
            return;
        }
        if (!event.Principal.RecordID || !IsValidUUID(event.Principal.RecordID)) {
            const msg = `BizAppsCommonConsentBridge.OnConsentChanged: invalid or missing RecordID for ${entityName} (EntityID=${event.Principal.EntityID})`;
            LogError(msg);
            throw new Error(msg);
        }

        const systemUser = await WellKnownUserSource.Instance.GetSystemUser(provider);
        const writeUser = systemUser ?? contextUser;
        const rv = RunView.FromMetadataProvider(provider);
        // Reference catalogs and sender-to-organization mapping run as the caller. Retry once on
        // transient read failure, then throw rather than continuing with a null organization.
        const refData = await this.retryOnce(
            () => this.getReferenceData(provider, rv, contextUser),
            'loading consent reference catalogs',
        );

        // Configure ContactPreferenceEngine as the caller (catalog reads), retrying once on
        // transient read failure; individual write calls below run on an isolated write provider
        // under System privileges.
        const engine = ContactPreferenceEngine.Instance;
        await this.retryOnce(
            () => engine.Config(false, contextUser, provider),
            'configuring ContactPreferenceEngine catalogs',
        );

        // Event has PreferenceID == null (unsubscribe-all / global scope -> Purpose = null).
        const purposeName: string | null = null;

        // Resolve RequestingOrganizationID from event.SenderID (as caller), retrying once on
        // transient failure and throwing if it still fails (never widening to null org).
        const requestingOrgID = event.SenderID
            ? await this.retryOnce(
                  () => this.resolveSenderOrganizationID(event.SenderID!, provider, rv, refData, contextUser),
                  `resolving sender organization for SenderID=${event.SenderID}`,
              )
            : null;
        const senderUnmapped = Boolean(event.SenderID) && requestingOrgID === null;
        // Never widen an unmapped SenderID opt-in to all organizations (RequestingOrganizationID = null).
        if (event.State === 'Opted In' && senderUnmapped) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} because SenderID ${event.SenderID} did not resolve to a Common Organization.`,
            );
            return;
        }

        // Common's ContactMethodConsent table has no ExpiresAt column: skip writing time-limited
        // Opted In rows so Common never displays a permanent opt-in past expiry (Core remains sole
        // authority for time-limited opt-ins).
        if (event.State === 'Opted In' && event.ExpiresAt != null) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping time-limited Opted In sync for ${entityName} ${event.Principal.RecordID} (ExpiresAt=${event.ExpiresAt.toISOString()}).`,
            );
            return;
        }

        const logReadUser = await this.resolveCommunicationLogReadUser(provider, contextUser);
        let logDetails: {
            recipientAddress: string | null;
            providerMessageTypeID: string | null;
            endpointID: string | null;
        } | null = null;
        if (event.CommunicationLogID) {
            if (event.State === 'Opted Out') {
                // On Opted Out, a failed CommunicationLog lookup must not lose the opt-out in
                // Common: log the error and continue without an address/channel filter.
                try {
                    logDetails = await this.loadCommunicationLogDetails(event.CommunicationLogID, rv, logReadUser);
                } catch (err) {
                    const msg = err instanceof Error ? err.message : String(err);
                    LogError(`BizAppsCommonConsentBridge: continuing Opted Out sync after log lookup failure: ${msg}`);
                    logDetails = null;
                }
            } else {
                logDetails = await this.loadCommunicationLogDetails(event.CommunicationLogID, rv, logReadUser);
            }
        }
        const recipientAddress = logDetails?.recipientAddress ?? null;

        // Resolve channel ID: prefer event.ChannelID; if missing (e.g. double-opt-in confirm),
        // derive from CommunicationLog (ProviderMessageType -> BaseMessageType, or Endpoint -> BaseMessageType).
        let effectiveChannelID: string | null = null;
        if (event.State === 'Opted Out') {
            try {
                effectiveChannelID = await this.resolveEventChannelID(
                    event.ChannelID ?? null,
                    logDetails,
                    rv,
                    logReadUser,
                );
            } catch (err) {
                const msg = err instanceof Error ? err.message : String(err);
                LogError(`BizAppsCommonConsentBridge: continuing Opted Out sync after channel lookup failure: ${msg}`);
                effectiveChannelID = null;
            }
        } else {
            effectiveChannelID = await this.resolveEventChannelID(
                event.ChannelID ?? null,
                logDetails,
                rv,
                logReadUser,
            );
        }

        // An Opted In event MUST NOT widen across channels when no channel can be resolved.
        if (event.State === 'Opted In' && !effectiveChannelID) {
            LogStatus(
                `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} because ChannelID could not be resolved from event or CommunicationLog.`,
            );
            return;
        }

        const consentSource = MapCoreConsentSource(event.Source, event.State);
        // Record RecordedByUserID = null ONLY on public/recipient/webhook routes executed under
        // the real System user (never when GetSystemUser returned null and fell back to contextUser).
        const recordedByUserID =
            IsPublicConsentSource(event.Source) && systemUser !== null && UUIDsEqual(contextUser.ID, systemUser.ID)
                ? null
                : contextUser.ID;
        const consentDetails = JSON.stringify({
            CoreSource: event.Source,
            PreferenceID: null,
            SenderID: event.SenderID ?? null,
            ChannelID: effectiveChannelID ?? null,
            CommunicationLogID: event.CommunicationLogID ?? null,
            OriginBridgeKey: event.OriginBridgeKey ?? null,
            OptInMethod: event.OptInMethod ?? null,
            ExpiresAt: event.ExpiresAt ? event.ExpiresAt.toISOString() : null,
            ActingUserID: contextUser.ID,
        });

        const channelType = effectiveChannelID
            ? engine.MessageTypes.find((m) => UUIDsEqual(m.ID, effectiveChannelID))?.Type
            : undefined;

        const errors: string[] = [];

        // Acquire ONE isolated database provider instance for all consent writes in this event
        // (never opening a transaction on process-global Metadata.Provider).
        await WithIsolatedConsentWriteProvider(provider, async (writeProvider) => {
            const writeRv = RunView.FromMetadataProvider(writeProvider);

            if (event.State === 'Opted Out') {
                const optedOutMethodIDs = new UUIDSet();
                if (recipientAddress) {
                    const out = await engine.OptOutByValue(
                        recipientAddress.trim(),
                        { Purpose: purposeName, RequestingOrganizationID: requestingOrgID },
                        consentSource,
                        event.ConsentAt,
                        consentDetails,
                        writeUser,
                        recordedByUserID,
                        writeProvider,
                    );
                    const failedPrefixIDs = new UUIDSet();
                    for (const err of out.Errors) {
                        errors.push(`OptOutByValue(${err})`);
                        const sep = err.indexOf(':');
                        if (sep > 0) {
                            failedPrefixIDs.Add(err.slice(0, sep).trim());
                        }
                    }
                    if (out.Errors.length > 0) {
                        LogError(`BizAppsCommonConsentBridge: OptOutByValue reported ${out.Errors.length} error(s) for ${entityName} ${event.Principal.RecordID}`);
                    }
                    for (const matchedID of out.MatchedIDs ?? []) {
                        if (!failedPrefixIDs.Has(matchedID)) {
                            optedOutMethodIDs.Add(matchedID);
                        }
                    }
                }

                // Always check the principal's own channel contact methods using MJ's
                // NormalizeEndpointAddress so mixed-case emails on PostgreSQL and formatted phone
                // numbers on both engines are always opted out on the principal's record (even if
                // OptOutByValue matched a different record's exact-case address).
                const principalMethods = await this.loadPrincipalMethodsForEvent(
                    entityName,
                    event.Principal.RecordID,
                    effectiveChannelID,
                    refData.contactTypes,
                    writeRv,
                    writeUser,
                );
                const normalizedTarget = recipientAddress
                    ? normalizeAddressForChannel(recipientAddress, channelType)
                    : null;
                const matchedPrincipalMethods = normalizedTarget
                    ? principalMethods.filter(
                          (m) => normalizeAddressForChannel(m.Value ?? '', channelType) === normalizedTarget,
                      )
                    : [];

                // Opt out every normalized match on the principal not already handled by OptOutByValue;
                // retry a transient matched-method write once before widening, and fall back to all
                // principal channel methods only when recipientAddress was absent or zero principal
                // methods matched under NormalizeEndpointAddress (or every matched write still failed).
                let principalOptedOutCount = matchedPrincipalMethods.filter((m) => optedOutMethodIDs.Has(m.ID)).length;
                const pendingNormalizedMatches = matchedPrincipalMethods.filter((m) => !optedOutMethodIDs.Has(m.ID));
                const exhaustedMatchedMethodIDs = new UUIDSet();

                for (const method of pendingNormalizedMatches) {
                    const setArgs = {
                        ContactMethodID: method.ID,
                        Purpose: purposeName,
                        RequestingOrganizationID: requestingOrgID,
                        Status: 'Opted Out' as const,
                        Source: consentSource,
                        Details: consentDetails,
                        At: event.ConsentAt,
                        RecordedByUserID: recordedByUserID,
                        Provider: writeProvider,
                    };
                    let res = await engine.SetConsent(setArgs, writeUser);
                    if (!res.Success) {
                        res = await engine.SetConsent(setArgs, writeUser);
                    }
                    if (!res.Success) {
                        exhaustedMatchedMethodIDs.Add(method.ID);
                        const errText = `contactMethod=${method.ID}: ${res.ErrorMessage ?? 'unknown error'}`;
                        errors.push(errText);
                        LogError(`BizAppsCommonConsentBridge: failed opting out ${errText}`);
                    } else {
                        optedOutMethodIDs.Add(method.ID);
                        principalOptedOutCount++;
                        // If this method had previously failed in OptOutByValue and succeeded on retry,
                        // clear its stale OptOutByValue error so a recovered write does not throw.
                        const lowerMethodID = method.ID.toLowerCase();
                        for (let idx = errors.length - 1; idx >= 0; idx--) {
                            if (errors[idx].toLowerCase().startsWith(`optoutbyvalue(${lowerMethodID}:`)) {
                                errors.splice(idx, 1);
                            }
                        }
                    }
                }

                if (principalOptedOutCount === 0) {
                    if (principalMethods.length === 0) {
                        LogStatus(
                            `BizAppsCommonConsentBridge: no contact methods found for ${entityName} ${event.Principal.RecordID} during Opted Out fallback.`,
                        );
                    }
                    for (const method of principalMethods) {
                        if (optedOutMethodIDs.Has(method.ID) || exhaustedMatchedMethodIDs.Has(method.ID)) {
                            continue;
                        }
                        const res = await engine.SetConsent(
                            {
                                ContactMethodID: method.ID,
                                Purpose: purposeName,
                                RequestingOrganizationID: requestingOrgID,
                                Status: 'Opted Out',
                                Source: consentSource,
                                Details: consentDetails,
                                At: event.ConsentAt,
                                RecordedByUserID: recordedByUserID,
                                Provider: writeProvider,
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

            // event.State === 'Opted In': strictly address- and channel-matched — NEVER widens.
            if (!recipientAddress) {
                LogStatus(
                    `BizAppsCommonConsentBridge: skipping Opted In sync for ${entityName} ${event.Principal.RecordID} because no CommunicationLog RecipientAddress was resolved.`,
                );
                return;
            }

            const principalMethods = await this.loadPrincipalMethodsForEvent(
                entityName,
                event.Principal.RecordID,
                effectiveChannelID,
                refData.contactTypes,
                writeRv,
                writeUser,
            );
            const normalizedTarget = normalizeAddressForChannel(recipientAddress, channelType);
            const matchedMethods = normalizedTarget
                ? principalMethods.filter(
                      (m) => normalizeAddressForChannel(m.Value ?? '', channelType) === normalizedTarget,
                  )
                : [];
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
                        RecordedByUserID: recordedByUserID,
                        Provider: writeProvider,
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
        });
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

    private async retryOnce<T>(fn: () => Promise<T>, label: string): Promise<T> {
        try {
            return await fn();
        } catch (firstErr) {
            const msg = firstErr instanceof Error ? firstErr.message : String(firstErr);
            LogError(`BizAppsCommonConsentBridge: ${label} failed on first attempt (${msg}); retrying once.`);
            return await fn();
        }
    }

    private resolvePurposeForMessageClass(
        messageClass: MessageClass,
        purposes: ReadonlyArray<ConsentPurposeRow>,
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
                return { purposeID: null, shortCircuit: { State: 'Unknown' } };
            }
            return { purposeID: id };
        }

        // 'Operational': falls back to general row (ConsentPurposeID IS NULL) when not seeded.
        return { purposeID: findByName('Operational') };
    }

    private getReferenceData(
        provider: IMetadataProvider,
        rv: RunView,
        user: UserInfo,
    ): Promise<ReferenceCacheEntry> {
        const cached = this._cacheByProvider.get(provider);
        if (cached) {
            return cached;
        }

        const loadPromise = (async (): Promise<ReferenceCacheEntry> => {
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

            return {
                contactTypes: (typesRes.Results ?? []) as ContactTypeChannelRow[],
                purposes: (purposesRes.Results ?? []) as ConsentPurposeRow[],
                senderOrgPromises: new Map<string, Promise<string | null>>(),
            };
        })().catch((err) => {
            // Evict failed promise so a transient error does not poison subsequent callers.
            if (this._cacheByProvider.get(provider) === loadPromise) {
                this._cacheByProvider.delete(provider);
            }
            throw err;
        });

        this._cacheByProvider.set(provider, loadPromise);
        return loadPromise;
    }

    private resolveSenderOrganizationID(
        senderID: string,
        provider: IMetadataProvider,
        rv: RunView,
        refData: ReferenceCacheEntry,
        user: UserInfo,
    ): Promise<string | null> {
        if (!IsValidUUID(senderID)) {
            return Promise.resolve(null);
        }
        const cacheKey = senderID.toLowerCase();
        const existing = refData.senderOrgPromises.get(cacheKey);
        if (existing) {
            return existing;
        }

        const lookupPromise = (async (): Promise<string | null> => {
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
                return null;
            }

            const targetEntityName = this.resolveEntityName(senderType.EntityID, undefined, provider);
            if (targetEntityName === ORGANIZATIONS_ENTITY) {
                const orgExistsRes = await rv.RunView<MirroredOrgRow>(
                    {
                        EntityName: ORGANIZATIONS_ENTITY,
                        ExtraFilter: `ID = '${EscapeSQLString(sender.RecordID)}'`,
                        Fields: ['ID'],
                        MaxRows: 1,
                        ResultType: 'simple',
                        CacheLocal: false,
                    },
                    user,
                );
                if (!orgExistsRes.Success) {
                    throw new Error(`BizAppsCommonConsentBridge: failed verifying organization ${sender.RecordID}: ${orgExistsRes.ErrorMessage}`);
                }
                return orgExistsRes.Results?.[0]?.ID ?? null;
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
                return orgRes.Results?.[0]?.ID ?? null;
            }

            return null;
        })().catch((err) => {
            if (refData.senderOrgPromises.get(cacheKey) === lookupPromise) {
                refData.senderOrgPromises.delete(cacheKey);
            }
            throw err;
        });

        refData.senderOrgPromises.set(cacheKey, lookupPromise);
        return lookupPromise;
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

    private async loadCommunicationLogDetails(
        communicationLogID: string,
        rv: RunView,
        user: UserInfo,
    ): Promise<{
        recipientAddress: string | null;
        providerMessageTypeID: string | null;
        endpointID: string | null;
    } | null> {
        if (!IsValidUUID(communicationLogID)) {
            return null;
        }
        const logRes = await rv.RunView<CommunicationLogRow>(
            {
                EntityName: COMMUNICATION_LOGS_ENTITY,
                ExtraFilter: `ID = '${EscapeSQLString(communicationLogID)}'`,
                Fields: ['ID', 'RecipientAddress', 'CommunicationProviderMessageTypeID', 'CommunicationEndpointID'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!logRes.Success) {
            throw new Error(`BizAppsCommonConsentBridge: failed reading communication log ${communicationLogID}: ${logRes.ErrorMessage}`);
        }
        const row = logRes.Results?.[0];
        if (!row) {
            return null;
        }
        const addr = row.RecipientAddress?.trim() ?? '';
        return {
            recipientAddress: addr.length > 0 ? addr : null,
            providerMessageTypeID: row.CommunicationProviderMessageTypeID?.trim() || null,
            endpointID: row.CommunicationEndpointID?.trim() || null,
        };
    }

    /**
     * Resolves the `MJ: Communication Base Message Types` ID for an inbound consent event:
     * 1. `event.ChannelID` when supplied as a valid UUID;
     * 2. else `CommunicationLog.CommunicationProviderMessageTypeID` -> `MJ: Communication Provider Message Types.CommunicationBaseMessageTypeID`;
     * 3. else `CommunicationLog.CommunicationEndpointID` -> `MJ: Communication Endpoints.CommunicationBaseMessageTypeID`.
     */
    private async resolveEventChannelID(
        eventChannelID: string | null,
        logDetails: { providerMessageTypeID: string | null; endpointID: string | null } | null,
        rv: RunView,
        user: UserInfo,
    ): Promise<string | null> {
        if (eventChannelID && IsValidUUID(eventChannelID)) {
            return eventChannelID;
        }
        if (logDetails?.providerMessageTypeID && IsValidUUID(logDetails.providerMessageTypeID)) {
            const pmtRes = await rv.RunView<ProviderMessageTypeRow>(
                {
                    EntityName: PROVIDER_MESSAGE_TYPES_ENTITY,
                    ExtraFilter: `ID = '${EscapeSQLString(logDetails.providerMessageTypeID)}'`,
                    Fields: ['ID', 'CommunicationBaseMessageTypeID'],
                    MaxRows: 1,
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                user,
            );
            if (!pmtRes.Success) {
                throw new Error(
                    `BizAppsCommonConsentBridge: failed reading provider message type ${logDetails.providerMessageTypeID}: ${pmtRes.ErrorMessage}`,
                );
            }
            const baseID = pmtRes.Results?.[0]?.CommunicationBaseMessageTypeID?.trim() ?? '';
            if (baseID && IsValidUUID(baseID)) {
                return baseID;
            }
        }
        if (logDetails?.endpointID && IsValidUUID(logDetails.endpointID)) {
            const epRes = await rv.RunView<EndpointChannelRow>(
                {
                    EntityName: COMMUNICATION_ENDPOINTS_ENTITY,
                    ExtraFilter: `ID = '${EscapeSQLString(logDetails.endpointID)}'`,
                    Fields: ['ID', 'BaseMessageTypeID'],
                    MaxRows: 1,
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                user,
            );
            if (!epRes.Success) {
                throw new Error(
                    `BizAppsCommonConsentBridge: failed reading communication endpoint ${logDetails.endpointID}: ${epRes.ErrorMessage}`,
                );
            }
            const baseID = epRes.Results?.[0]?.BaseMessageTypeID?.trim() ?? '';
            if (baseID && IsValidUUID(baseID)) {
                return baseID;
            }
        }
        return null;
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

/**
 * Contact preferences: the one place to read and set consent on contact methods.
 *
 * `CanContact` is what Comms' send-time hook calls: for a person or organization, a channel (Email,
 * Phone, SMS), optionally a purpose (Marketing, Transactional, ...) and optionally the organization
 * asking, it rolls the consent of every contact method on that channel into one decision with a
 * reason. Each method answers with its most specific consent, down to its general row.
 * `SetConsent` and `OptOutByValue` write a history row and the current status together, through
 * the consent's `History` collection, so the two can never disagree. A change that arrives with an
 * older date than the latest change is kept in history and leaves the current status alone.
 *
 * The engine caches Contact Types (which carry the link from a type to its channel), MJ core's
 * message types (the channels themselves) and Consent Purposes, so a decision costs one batched
 * read. Call `await ContactPreferenceEngine.Instance.Config(false, user, provider)` where the other
 * engines are configured; the read methods configure lazily if nobody did.
 */
import {
    BaseEngine,
    BaseEnginePropertyConfig,
    IEntityDataProvider,
    IMetadataProvider,
    IRunViewProvider,
    RunInEntityTransaction,
    RunView,
    UserInfo,
} from '@memberjunction/core';
import { EscapeSQLString, UUIDsEqual } from '@memberjunction/global';
import {
    mjBizAppsCommonConsentPurposeEntity,
    mjBizAppsCommonContactMethodConsentEntity,
    mjBizAppsCommonContactMethodEntity,
    mjBizAppsCommonContactTypeEntity,
} from './generated/entity_subclasses';
import { ContactConsentSource, ContactConsentStatus, ContactMethodConsentEntity } from './contact-method-consent-entity.js';
import {
    AcquireContactMethodRowLock,
    ClearSkipConsentReconcile,
    FindWiderOptOutAtOrAfter,
    MarkSkipConsentReconcile,
    ReconcileWideOptOutCascade,
} from './consent-reconciliation.js';
import { WithIsolatedConsentWriteProvider } from './provider-utils.js';
import { IsUniqueConstraintError } from './sql-error-utils.js';

const MAX_CONSENT_UNIQUE_RETRIES = 3;
const CONSENT_UNIQUE_CONSTRAINTS = ['uq_contactmethodconsent_method_purpose_organization'] as const;

/**
 * Returns `provider` as a transaction-capable provider when it implements `BeginEntityTransaction`
 * (every server database provider does). On non-transactional or in-memory providers, returns
 * `undefined` so `RunInEntityTransaction` executes the work sequentially without a transaction
 * (matching MJ Core's `asTransactionalProvider` in `CommsWebhookHandler.ts:1134-1145`).
 */
function asTransactionalProvider(
    provider: IMetadataProvider | null | undefined,
): Pick<IEntityDataProvider, 'SupportsEntityTransactions' | 'BeginEntityTransaction'> | undefined {
    if (
        provider &&
        typeof provider === 'object' &&
        'BeginEntityTransaction' in provider &&
        typeof provider.BeginEntityTransaction === 'function'
    ) {
        return provider as Pick<IEntityDataProvider, 'SupportsEntityTransactions' | 'BeginEntityTransaction'>;
    }
    return undefined;
}

/** A channel Comms can ask about. Each is the `Type` key of a row MJ core seeds in `MJ: Communication Base Message Types`. */
export type ContactChannel = (typeof ContactPreferenceEngine.Channels)[number];

/** The columns of a Contact Types row the engine reads, typed from the generated entity. */
export type ContactTypeChannelRow = Pick<mjBizAppsCommonContactTypeEntity, 'ID' | 'Name' | 'IsActive' | 'CommunicationBaseMessageTypeID'>;

/** The columns of a Consent Purposes row the engine reads. */
export type ConsentPurposeRow = Pick<mjBizAppsCommonConsentPurposeEntity, 'ID' | 'Name' | 'IsActive' | 'Sequence'>;

/** The columns of a consent row that scoping and decisions need. */
export type ConsentRow = Pick<mjBizAppsCommonContactMethodConsentEntity, 'ContactMethodID' | 'ConsentPurposeID' | 'RequestingOrganizationID' | 'ConsentStatus'>;

/**
 * The two columns of an `MJ: Communication Base Message Types` row the engine reads. Declared here
 * because this package depends on `@memberjunction/core` only, not on the core entity classes.
 */
export interface MessageTypeRow {
    ID: string;
    Type: string;
}

/** Whose contact methods a decision is about. Exactly one of the two: the owner of the addresses. */
export interface ContactSubject {
    PersonID?: string;
    OrganizationID?: string;
}

/** What a consent is for and who is asking, by name. */
export interface ConsentScope {
    /** The Consent Purpose by name, for example "Marketing"; null / omitted means the general answer for the address. */
    Purpose?: string | null;
    /** The organization asking, or null / omitted for the installation-wide answer. */
    RequestingOrganizationID?: string | null;
}

/** The same question, resolved to IDs, as the scope ladder reads it. */
export interface ConsentScopeKey {
    /** The Consent Purpose ID, or null / omitted for the general answer ("anything"). */
    PurposeID?: string | null;
    /** The organization asking, or null / omitted for the installation-wide answer. */
    RequestingOrganizationID?: string | null;
}

export interface SetConsentArgs extends ConsentScope {
    ContactMethodID: string;
    Status: ContactConsentStatus;
    /** Where the change came from. Omitted means the column default, Staff. */
    Source?: ContactConsentSource;
    /** Specifics, such as which system an import came from, a form ID, or what Other was. */
    Details?: string | null;
    /** When it took effect in the real world. Defaults to now. */
    At?: Date;
    /**
     * Optional override for `ContactMethodConsentHistory.RecordedByUserID`, used when a server
     * bridge persists under a system write user while attributing the history row to the acting
     * caller. Omitted keeps `RecordConsentChange`'s default (`ActiveUser.ID`).
     */
    RecordedByUserID?: string | null;
    /**
     * Optional provider override for this write. When omitted, uses the engine's configured
     * provider. If the resolved provider is the process-global `Metadata.Provider` and supports
     * database transactions, `SetConsent` automatically acquires an isolated independent instance
     * via `CreateIndependentInstance()` / `ReleaseIndependentInstance()` rather than opening a
     * transaction on `Metadata.Provider`.
     */
    Provider?: IMetadataProvider;
}

/** Why a channel decision came out the way it did. */
export type ContactDecisionStatus =
    /** Opted In: a method on the channel is opted in. Opted Out: every method is. Not Specified: nothing opted in and something unrecorded. */
    | ContactConsentStatus
    /** The person or organization has no contact method on that channel at all. */
    | 'No Contact Method'
    /** The caller named a purpose the installation does not have. Refused rather than answered from the general consent. */
    | 'Unknown Purpose';

export interface ContactDecision {
    /** Whether a message may be sent on the channel. */
    Allowed: boolean;
    Status: ContactDecisionStatus;
    /** A short sentence for the send log, so a skipped recipient says why. */
    Reason: string;
}

export interface ContactDecisionPolicy {
    /**
     * When true, only an explicit opt-in allows contact; Not Specified is treated like an opt-out.
     * Off by default, because every contact method predating this feature has no consent recorded
     * and a strict default would silently stop all sends on upgrade.
     */
    RequireOptIn?: boolean;
}

export interface ConsentChangeResult {
    Success: boolean;
    /** False when the change was older than the latest one and so only went into history. */
    StatusChanged: boolean;
    ErrorMessage?: string;
}

export interface OptOutByValueResult {
    /** Contact methods whose value matched. */
    Matched: number;
    /** IDs of the contact methods whose value matched. */
    MatchedIDs: string[];
    /** Of those, how many had their current status moved to Opted Out. */
    Changed: number;
    Errors: string[];
}

export class ContactPreferenceEngine extends BaseEngine<ContactPreferenceEngine> {
    /**
     * The channels Comms can ask about. The engine resolves a channel to its core message type's ID
     * and matches contact types on that foreign key, never on a name.
     */
    public static readonly Channels = ['Email', 'Phone', 'SMS'] as const;

    private static readonly CONTACT_TYPES_ENTITY = 'MJ_BizApps_Common: Contact Types';
    private static readonly CONTACT_METHODS_ENTITY = 'MJ_BizApps_Common: Contact Methods';
    private static readonly CONSENTS_ENTITY = 'MJ_BizApps_Common: Contact Method Consents';
    private static readonly PURPOSES_ENTITY = 'MJ_BizApps_Common: Consent Purposes';
    /** MJ core's channel table. Its `Type` column is the key Comms routes on (Email, Phone, SMS). */
    private static readonly MESSAGE_TYPES_ENTITY = 'MJ: Communication Base Message Types';

    private _contactTypes: ContactTypeChannelRow[] = [];
    private _messageTypes: MessageTypeRow[] = [];
    private _purposes: ConsentPurposeRow[] = [];

    public static get Instance(): ContactPreferenceEngine {
        return super.getInstance<ContactPreferenceEngine>();
    }

    /**
     * Of one contact method's consent rows, the row that answers a question, most specific first.
     *
     * `'Not Specified'` never hides a wider decided status (`'Opted Out'` or `'Opted In'`): when a
     * narrower row is `'Not Specified'`, resolution looks past it to the next wider rung, falling
     * back to the narrowest `'Not Specified'` row only when no wider row has a decided status.
     *
     * 1. this purpose, this organization (if decided);
     * 2. peer intermediate scopes `(this purpose, any org)` and `(any purpose, this org)`:
     *    `'Opted Out'` wins over `'Opted In'` (so an org-wide unsubscribe is never shadowed by a
     *    general-org purpose opt-in), and ties return `(this purpose, any org)`;
     * 3. any purpose, any organization (the general row, if decided);
     * 4. narrowest matching `'Not Specified'` row if all matching rows are `'Not Specified'`;
     * 5. `null`, when no matching row exists.
     *
     * A question with no purpose checks `(null, org)` then `(null, null)`; one with no organization
     * checks `(purpose, null)` then `(null, null)`. General never means default: a general opt-in
     * loses to a Marketing opt-out for a Marketing send.
     */
    public static ResolveConsentForScope<T extends ConsentRow>(rows: ReadonlyArray<T>, scope: ConsentScopeKey): T | null {
        const purposeID = scope.PurposeID ?? null;
        const organizationID = scope.RequestingOrganizationID ?? null;
        const find = (p: string | null, o: string | null): T | null =>
            rows.find((r) => UUIDsEqual(r.ConsentPurposeID, p) && UUIDsEqual(r.RequestingOrganizationID, o)) ?? null;
        const isDecided = (r: T | null): r is T => r !== null && r.ConsentStatus !== 'Not Specified';

        if (purposeID && organizationID) {
            const exact = find(purposeID, organizationID);
            if (isDecided(exact)) return exact;
            const rung2 = find(purposeID, null);
            const rung3 = find(null, organizationID);
            if (rung2?.ConsentStatus === 'Opted Out') return rung2;
            if (rung3?.ConsentStatus === 'Opted Out') return rung3;
            if (rung2?.ConsentStatus === 'Opted In') return rung2;
            if (rung3?.ConsentStatus === 'Opted In') return rung3;
            const general = find(null, null);
            if (isDecided(general)) return general;
            return exact ?? rung2 ?? rung3 ?? general;
        }
        if (purposeID) {
            const specific = find(purposeID, null);
            if (isDecided(specific)) return specific;
            const general = find(null, null);
            if (isDecided(general)) return general;
            return specific ?? general;
        }
        if (organizationID) {
            const specific = find(null, organizationID);
            if (isDecided(specific)) return specific;
            const general = find(null, null);
            if (isDecided(general)) return general;
            return specific ?? general;
        }
        return find(null, null);
    }

    /**
     * Rolls the statuses of every contact method on one channel into one decision.
     *
     * An opt-in anywhere wins, because the person said yes on at least one address. With nothing
     * opted in, an unspecified status allows contact unless the policy requires an explicit opt-in.
     * Opt-outs only block when nothing else is available.
     */
    public static DecideContact(
        statuses: ReadonlyArray<ContactConsentStatus>,
        channel: ContactChannel,
        policy: ContactDecisionPolicy = {},
    ): ContactDecision {
        if (statuses.length === 0) {
            return { Allowed: false, Status: 'No Contact Method', Reason: `No ${channel} contact method on record.` };
        }
        if (statuses.includes('Opted In')) {
            return { Allowed: true, Status: 'Opted In', Reason: `Opted in on ${channel}.` };
        }
        if (statuses.includes('Not Specified')) {
            const allowed = policy.RequireOptIn !== true;
            return {
                Allowed: allowed,
                Status: 'Not Specified',
                Reason: allowed
                    ? `No consent recorded on ${channel}; allowed because an explicit opt-in is not required.`
                    : `No consent recorded on ${channel}; an explicit opt-in is required.`,
            };
        }
        return { Allowed: false, Status: 'Opted Out', Reason: `Opted out on ${channel}.` };
    }

    public async Config(forceRefresh?: boolean, contextUser?: UserInfo, provider?: IMetadataProvider): Promise<unknown> {
        const params: Array<Partial<BaseEnginePropertyConfig>> = [
            { PropertyName: '_contactTypes', EntityName: ContactPreferenceEngine.CONTACT_TYPES_ENTITY, ResultType: 'simple', AutoRefresh: true, CacheLocal: false },
            { PropertyName: '_messageTypes', EntityName: ContactPreferenceEngine.MESSAGE_TYPES_ENTITY, ResultType: 'simple', AutoRefresh: true, CacheLocal: false },
            { PropertyName: '_purposes', EntityName: ContactPreferenceEngine.PURPOSES_ENTITY, ResultType: 'simple', AutoRefresh: true, CacheLocal: false },
        ];
        return await this.Load(params, provider as IMetadataProvider, forceRefresh ?? false, contextUser);
    }

    /** The cached Contact Types, each with the ID of the channel it maps to (null for types like LinkedIn). */
    public get ContactTypes(): ContactTypeChannelRow[] {
        return this.GetConfigData<ContactTypeChannelRow>('_contactTypes');
    }

    /** The cached core message types; a channel name resolves to one of these rows' IDs. */
    public get MessageTypes(): MessageTypeRow[] {
        return this.GetConfigData<MessageTypeRow>('_messageTypes');
    }

    /** The cached Consent Purposes. */
    public get Purposes(): ConsentPurposeRow[] {
        return this.GetConfigData<ConsentPurposeRow>('_purposes');
    }

    /** The ID of the core message type whose `Type` key is the channel, or null when core has no such row. */
    public MessageTypeIDForChannel(channel: ContactChannel): string | null {
        return this.MessageTypes.find((m) => m.Type === channel)?.ID ?? null;
    }

    /** IDs of the active contact types linked to the channel's message type, matched on the foreign key. */
    public ContactTypeIDsForChannel(channel: ContactChannel): string[] {
        const messageTypeID = this.MessageTypeIDForChannel(channel);
        if (!messageTypeID) {
            return [];
        }
        return this.ContactTypes
            .filter((t) => t.IsActive && UUIDsEqual(t.CommunicationBaseMessageTypeID, messageTypeID))
            .map((t) => t.ID);
    }

    /** The ID of the purpose with this name, or null when the installation has no such purpose. */
    public PurposeIDByName(name: string): string | null {
        const wanted = name.trim().toLowerCase();
        return this.Purposes.find((p) => p.Name.trim().toLowerCase() === wanted)?.ID ?? null;
    }

    /**
     * Whether a person or organization may be contacted on a channel for a purpose, and why.
     *
     * A purpose name the installation does not have is refused with status Unknown Purpose, never
     * answered from the general consent, so a misspelt purpose cannot read a general opt-in as
     * permission. Otherwise one batched read: the subject's contact methods on that channel and
     * the consents that can answer; each method answers with {@link ResolveConsentForScope}, and the
     * roll-up across methods is {@link DecideContact}.
     */
    public async CanContact(
        subject: ContactSubject,
        channel: ContactChannel,
        scope: ConsentScope,
        policy: ContactDecisionPolicy = {},
        contextUser?: UserInfo,
    ): Promise<ContactDecision> {
        await this.EnsureLoaded(contextUser);
        if (this.isUnknownPurpose(scope)) {
            return { Allowed: false, Status: 'Unknown Purpose', Reason: `No consent purpose named '${scope.Purpose}'.` };
        }
        const typeIDs = this.ContactTypeIDsForChannel(channel);
        if (typeIDs.length === 0) {
            return ContactPreferenceEngine.DecideContact([], channel, policy);
        }
        const key: ConsentScopeKey = { PurposeID: this.resolvePurposeID(scope), RequestingOrganizationID: scope.RequestingOrganizationID ?? null };
        const statuses = await this.loadConsentStatuses(subject, typeIDs, key, contextUser);
        return ContactPreferenceEngine.DecideContact(statuses, channel, policy);
    }

    /**
     * Records a consent change for one contact method, purpose and (optional) organization: the
     * consent row is created if the method has none for that scope, a history row is always added,
     * and the current status moves when the change is the latest one. Saved together inside an
     * isolated entity transaction with a parent `ContactMethod` row lock.
     *
     * - **Wide opt-out rule:** When recording `'Opted Out'` at a wide scope (`Purpose == null`
     *   and/or `RequestingOrganizationID == null`), strictly narrower `'Opted In'` consent rows on
     *   the same contact method whose latest change is not newer than `At` are cascaded to
     *   `'Opted Out'` inside the same transaction using one batched history query.
     * - **Older narrow opt-in rule:** When recording `'Opted In'` at a narrow scope
     *   (`Purpose != null` or `RequestingOrganizationID != null`) and a strictly wider `'Opted Out'`
     *   exists with a strictly newer timestamp `t2 > At`, the narrow row keeps `'Opted Out'`
     *   effective status while preserving full history (`At` opt-in + `t2` cascaded opt-out when
     *   absent, or `At` history-only when already `'Opted Out'`).
     * - **Provider isolation:** If the target provider is the process-global `Metadata.Provider`
     *   and supports database transactions, acquires an independent instance via
     *   `CreateIndependentInstance()` / `ReleaseIndependentInstance()` rather than opening a
     *   transaction on `Metadata.Provider`.
     */
    public async SetConsent(args: SetConsentArgs, contextUser?: UserInfo): Promise<ConsentChangeResult> {
        await this.EnsureLoaded(contextUser);
        if (this.isUnknownPurpose(args)) {
            return { Success: false, StatusChanged: false, ErrorMessage: `No consent purpose named '${args.Purpose}'` };
        }
        const purposeID = this.resolvePurposeID(args);
        const requestingOrgID = args.RequestingOrganizationID ?? null;
        const at = args.At ?? new Date();
        const isWideOptOut = args.Status === 'Opted Out' && (purposeID === null || requestingOrgID === null);
        const requestedProvider = args.Provider ?? this.ProviderToUse;

        try {
            return await WithIsolatedConsentWriteProvider(requestedProvider, async (writeProvider) => {
                const execute = async (): Promise<ConsentChangeResult> => {
                    await AcquireContactMethodRowLock(writeProvider, args.ContactMethodID, contextUser);

                    const primary = await this.upsertSingleConsent(
                        writeProvider,
                        args.ContactMethodID,
                        purposeID,
                        requestingOrgID,
                        args.Status,
                        args.Source ?? null,
                        at,
                        args.Details ?? null,
                        args.RecordedByUserID,
                        contextUser,
                    );
                    if (!primary.Success || !isWideOptOut) {
                        return primary;
                    }

                    const cascade = await ReconcileWideOptOutCascade(writeProvider, {
                        ContactMethodID: args.ContactMethodID,
                        PurposeID: purposeID,
                        RequestingOrganizationID: requestingOrgID,
                        At: at,
                        Source: args.Source ?? null,
                        Details: args.Details ?? null,
                        RecordedByUserID: args.RecordedByUserID,
                        ContextUser: contextUser,
                    });
                    return {
                        Success: true,
                        StatusChanged: primary.StatusChanged || cascade.CascadedCount > 0,
                    };
                };

                return await RunInEntityTransaction(asTransactionalProvider(writeProvider), execute);
            });
        } catch (err) {
            return {
                Success: false,
                StatusChanged: false,
                ErrorMessage: err instanceof Error ? err.message : String(err),
            };
        }
    }

    /**
     * Opts out every contact method whose value is the given email or phone, for one purpose (or in
     * general) and (optional) organization, across people and organizations. This is what an
     * unsubscribe link or a bounce handler calls, since it knows the address and not the record.
     * The scope is explicit so an unsubscribe from one organization never opts a person out of another.
     */
    public async OptOutByValue(
        value: string,
        scope: ConsentScope,
        source: ContactConsentSource,
        at: Date = new Date(),
        details: string | null = null,
        contextUser?: UserInfo,
        recordedByUserID?: string | null,
        provider?: IMetadataProvider,
    ): Promise<OptOutByValueResult> {
        const lookupProvider = provider ?? this.ProviderToUse;
        const ids = await this.findContactMethodIDsByValue(value, contextUser, lookupProvider);
        const result: OptOutByValueResult = { Matched: ids.length, MatchedIDs: [...ids], Changed: 0, Errors: [] };
        for (const id of ids) {
            const change = await this.SetConsent(
                {
                    ...scope,
                    ContactMethodID: id,
                    Status: 'Opted Out',
                    Source: source,
                    Details: details,
                    At: at,
                    ...(recordedByUserID !== undefined ? { RecordedByUserID: recordedByUserID } : {}),
                    ...(provider ? { Provider: provider } : {}),
                },
                contextUser,
            );
            if (!change.Success) {
                result.Errors.push(`${id}: ${change.ErrorMessage ?? 'unknown error'}`);
            } else if (change.StatusChanged) {
                result.Changed++;
            }
        }
        return result;
    }

    /** True when a scope names a purpose the installation does not have. */
    private isUnknownPurpose(scope: ConsentScope): boolean {
        return !!scope.Purpose && !this.PurposeIDByName(scope.Purpose);
    }

    /** The purpose ID a scope names, or null for the general answer. Call {@link isUnknownPurpose} first. */
    private resolvePurposeID(scope: ConsentScope): string | null {
        return scope.Purpose ? this.PurposeIDByName(scope.Purpose) : null;
    }

    private async loadConsentStatuses(
        subject: ContactSubject,
        typeIDs: string[],
        key: ConsentScopeKey,
        contextUser?: UserInfo,
    ): Promise<ContactConsentStatus[]> {
        const rv = new RunView(this.RunViewProviderToUse);
        const typeList = typeIDs.map((id) => `'${EscapeSQLString(id)}'`).join(',');
        const methodFilter = `${this.subjectFilter(subject)} AND ContactTypeID IN (${typeList})`;
        // Two-step RLS-safe read: query Contact Methods via RunView first so any host RLS filter on
        // Contact Methods is honored, then fetch consents by explicit ContactMethodID IN (...).
        const methods = await rv.RunView<Pick<mjBizAppsCommonContactMethodEntity, 'ID'>>(
            {
                EntityName: ContactPreferenceEngine.CONTACT_METHODS_ENTITY,
                ExtraFilter: methodFilter,
                Fields: ['ID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!methods.Success) {
            throw new Error(`ContactPreferenceEngine: could not read contact methods: ${methods.ErrorMessage}`);
        }
        const methodRows = methods.Results ?? [];
        if (methodRows.length === 0) {
            return [];
        }
        const methodIdList = methodRows.map((m) => `'${EscapeSQLString(m.ID)}'`).join(',');
        const consents = await rv.RunView<ConsentRow>(
            {
                EntityName: ContactPreferenceEngine.CONSENTS_ENTITY,
                ExtraFilter: `${this.purposeFilter(key.PurposeID ?? null)} AND ContactMethodID IN (${methodIdList})`,
                Fields: ['ContactMethodID', 'ConsentPurposeID', 'RequestingOrganizationID', 'ConsentStatus'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!consents.Success) {
            throw new Error(`ContactPreferenceEngine: could not read consents: ${consents.ErrorMessage}`);
        }
        const consentRows = consents.Results ?? [];
        return methodRows.map((m) => {
            const mine = consentRows.filter((c) => UUIDsEqual(c.ContactMethodID, m.ID));
            return ContactPreferenceEngine.ResolveConsentForScope(mine, key)?.ConsentStatus ?? ContactMethodConsentEntity.UnspecifiedStatus;
        });
    }

    /** The rows that can answer for a purpose: that purpose's rows and the general (no purpose) rows. */
    private purposeFilter(purposeID: string | null): string {
        return purposeID ? `(ConsentPurposeID='${EscapeSQLString(purposeID)}' OR ConsentPurposeID IS NULL)` : 'ConsentPurposeID IS NULL';
    }

    private async upsertSingleConsent(
        writeProvider: IMetadataProvider,
        contactMethodID: string,
        purposeID: string | null,
        requestingOrganizationID: string | null,
        status: ContactConsentStatus,
        source: ContactConsentSource | null,
        at: Date,
        details: string | null,
        recordedByUserID: string | null | undefined,
        contextUser?: UserInfo,
    ): Promise<ConsentChangeResult> {
        const isNarrowNonOptOut = status !== 'Opted Out' && (purposeID !== null || requestingOrganizationID !== null);

        for (let attempt = 1; attempt <= MAX_CONSENT_UNIQUE_RETRIES; attempt++) {
            const consent = await this.findOrCreateConsent(
                writeProvider,
                contactMethodID,
                purposeID,
                requestingOrganizationID,
                contextUser,
            );

            let statusChanged = false;
            const widerOptOut = isNarrowNonOptOut
                ? await FindWiderOptOutAtOrAfter(
                      writeProvider,
                      contactMethodID,
                      purposeID,
                      requestingOrganizationID,
                      at,
                      contextUser,
                  )
                : null;

            if (widerOptOut) {
                // A narrow non-Opted Out write (Opted In or Not Specified) is at or before a
                // strictly wider Opted Out (t2 >= t1): preserve both the incoming history row and
                // the effective Opted Out state so arrival order never changes the outcome.
                const wasAlreadyOptedOut = consent.IsSaved && consent.ConsentStatus === 'Opted Out';
                if (!consent.IsSaved) {
                    consent.ConsentStatus = 'Opted Out';
                    const incomingHist = await consent.RecordConsentChange(source, at, details);
                    incomingHist.NewConsentStatus = status;
                    if (recordedByUserID !== undefined) {
                        incomingHist.RecordedByUserID = recordedByUserID;
                    }
                    const cascadeHist = await consent.RecordConsentChange(
                        widerOptOut.Source,
                        widerOptOut.At,
                        widerOptOut.Details,
                    );
                    cascadeHist.NewConsentStatus = 'Opted Out';
                    cascadeHist.RecordedByUserID = widerOptOut.RecordedByUserID;
                    statusChanged = false;
                } else if (wasAlreadyOptedOut) {
                    const incomingHist = await consent.RecordConsentChange(source, at, details);
                    incomingHist.NewConsentStatus = status;
                    if (recordedByUserID !== undefined) {
                        incomingHist.RecordedByUserID = recordedByUserID;
                    }
                    if (consent.IsLatestChange(at)) {
                        const cascadeHist = await consent.RecordConsentChange(
                            widerOptOut.Source,
                            widerOptOut.At,
                            widerOptOut.Details,
                        );
                        cascadeHist.NewConsentStatus = 'Opted Out';
                        cascadeHist.RecordedByUserID = widerOptOut.RecordedByUserID;
                    }
                    statusChanged = false;
                } else {
                    const incomingHist = await consent.RecordConsentChange(source, at, details);
                    incomingHist.NewConsentStatus = status;
                    if (recordedByUserID !== undefined) {
                        incomingHist.RecordedByUserID = recordedByUserID;
                    }
                    if (consent.IsLatestChange(widerOptOut.At)) {
                        consent.ConsentStatus = 'Opted Out';
                        const cascadeHist = await consent.RecordConsentChange(
                            widerOptOut.Source,
                            widerOptOut.At,
                            widerOptOut.Details,
                        );
                        cascadeHist.NewConsentStatus = 'Opted Out';
                        cascadeHist.RecordedByUserID = widerOptOut.RecordedByUserID;
                        statusChanged = true;
                    }
                }
            } else {
                const isLatest = consent.IsLatestChange(at);
                if (isLatest) {
                    consent.ConsentStatus = status;
                }
                const row = await consent.RecordConsentChange(source, at, details);
                row.NewConsentStatus = status;
                if (recordedByUserID !== undefined) {
                    row.RecordedByUserID = recordedByUserID;
                }
                statusChanged = isLatest;
            }

            MarkSkipConsentReconcile(consent);

            let saved = false;
            let errorMessage: string | undefined;
            try {
                saved = await consent.Save();
                if (!saved) {
                    errorMessage = consent.LatestResult?.CompleteMessage;
                }
            } catch (err) {
                saved = false;
                errorMessage = err instanceof Error ? err.message : String(err);
            } finally {
                ClearSkipConsentReconcile(consent);
            }
            if (saved) {
                return { Success: true, StatusChanged: statusChanged };
            }
            if (
                attempt < MAX_CONSENT_UNIQUE_RETRIES &&
                errorMessage &&
                IsUniqueConstraintError(errorMessage, CONSENT_UNIQUE_CONSTRAINTS)
            ) {
                continue;
            }
            return {
                Success: false,
                StatusChanged: false,
                ErrorMessage: errorMessage,
            };
        }
        return {
            Success: false,
            StatusChanged: false,
            ErrorMessage: 'ContactPreferenceEngine.SetConsent: exhausted unique-constraint retries',
        };
    }

    private async findOrCreateConsent(
        writeProvider: IMetadataProvider,
        contactMethodID: string,
        purposeID: string | null,
        requestingOrganizationID: string | null,
        contextUser?: UserInfo,
    ): Promise<ContactMethodConsentEntity> {
        const rv = new RunView(writeProvider as unknown as IRunViewProvider);
        const purposeFilter = purposeID ? `ConsentPurposeID='${EscapeSQLString(purposeID)}'` : 'ConsentPurposeID IS NULL';
        const orgFilter = requestingOrganizationID
            ? `RequestingOrganizationID='${EscapeSQLString(requestingOrganizationID)}'`
            : 'RequestingOrganizationID IS NULL';
        const existing = await rv.RunView<ContactMethodConsentEntity>(
            {
                EntityName: ContactPreferenceEngine.CONSENTS_ENTITY,
                ExtraFilter: `ContactMethodID='${EscapeSQLString(contactMethodID)}' AND ${purposeFilter} AND ${orgFilter}`,
                ResultType: 'entity_object',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!existing.Success) {
            throw new Error(`ContactPreferenceEngine: could not read consents: ${existing.ErrorMessage}`);
        }
        if (existing.Results.length > 0) {
            const consent = existing.Results[0];
            await consent.History.Load();
            return consent;
        }
        const consent = await writeProvider.GetEntityObject<ContactMethodConsentEntity>(ContactPreferenceEngine.CONSENTS_ENTITY, contextUser);
        consent.NewRecord();
        consent.ContactMethodID = contactMethodID;
        consent.ConsentPurposeID = purposeID;
        consent.RequestingOrganizationID = requestingOrganizationID;
        return consent;
    }

    private async findContactMethodIDsByValue(
        value: string,
        contextUser?: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<string[]> {
        const trimmed = value.trim();
        if (trimmed.length === 0) {
            return [];
        }
        const rvProvider = (provider ?? this.RunViewProviderToUse) as unknown as IRunViewProvider;
        const rv = new RunView(rvProvider);
        const result = await rv.RunView<Pick<mjBizAppsCommonContactMethodEntity, 'ID'>>(
            {
                EntityName: ContactPreferenceEngine.CONTACT_METHODS_ENTITY,
                ExtraFilter: `Value = '${EscapeSQLString(trimmed)}'`,
                Fields: ['ID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!result.Success) {
            throw new Error(`ContactPreferenceEngine: could not read contact methods: ${result.ErrorMessage}`);
        }
        return result.Results.map((row) => row.ID);
    }

    /** Filters contact methods by their owner: the person or organization the addresses belong to. */
    private subjectFilter(subject: ContactSubject): string {
        if (subject.PersonID) {
            return `PersonID = '${EscapeSQLString(subject.PersonID)}'`;
        }
        if (subject.OrganizationID) {
            return `OrganizationID = '${EscapeSQLString(subject.OrganizationID)}'`;
        }
        throw new Error('ContactPreferenceEngine: a PersonID or an OrganizationID is required');
    }
}

/**
 * ActivitySyncEngine — fetch, qualify, resolve, write.
 *
 * No model call inside a transaction. No model call before the deterministic filter.
 * Dry run never advances the watermark (CK_ActivitySyncRun_DryRunNoWatermark).
 * Synced activities take the connection's Settings.Visibility (default Private). Unmatched addresses stay unresolved links.
 */
import {
    LogError,
    RunView,
    type RunViewParams,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import { MJGlobal, NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type {
    mjBizAppsCommonActivityFileEntity,
    mjBizAppsCommonActivitySyncConnectionEntity,
    mjBizAppsCommonActivitySyncExtensionEntity,
    mjBizAppsCommonActivitySyncRunDetailEntity,
    mjBizAppsCommonActivitySyncRunEntity,
} from '@mj-biz-apps/common-entities';

import {
    AskConsentSources,
    BaseActivityConsentSource,
    StandingGrantDomains,
    type KeyedConsentSource,
    type StandingConsent,
} from './BaseActivityConsentSource.js';
import { BaseActivitySyncExtension } from './BaseActivitySyncExtension.js';
import { BaseActivitySyncProvider } from './BaseActivitySyncProvider.js';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import {
    ExtensionsExtraFilter,
    RunRegisteredExtensions,
    type ExtensionRegistration,
    type ExtensionStamp,
} from './extensions.js';
import { IdentityResolver } from './identity.js';
import { DomainOf, ParseInternalDomains, ParticipantScopeWarning } from './participants.js';
import {
    AttachmentPolicyFor,
    AttachmentSkipReport,
    HostActivityFileSink,
    SelectAttachments,
    type ActivityFileSink,
    type AttachmentPolicy,
} from './attachments.js';
import {
    DefaultDeterministicStages,
    type EngineQualificationContext,
    type ExclusionRow,
    type RuleRow,
} from './stages.js';
import { ConsentPolicyFromSettings, HasTag, MergeConsentSweptThrough, ResolveConsent, type ConsentPolicy, type StandingDomains } from './consent.js';
import { ConsentIntake } from './consent-intake.js';
import { DatabaseConsentStore } from './consent-store.js';
import { ConsentEligible, ConsentStages, type ConsentQualificationContext } from './consent-stages.js';
import { FixtureActivitySyncProvider } from './providers/FixtureActivitySyncProvider.js';
import { MSGraphActivitySyncProvider } from './providers/MSGraphActivitySyncProvider.js';
import { MSGraphCalendarSyncProvider } from './providers/MSGraphCalendarSyncProvider.js';
import {
    DefaultPolicyFromProviderType,
    RunQualificationCascade,
    type IQualificationStage,
    type QualificationPolicy,
} from './qualification.js';
import {
    AsDryRunDecision,
    IsConnectionActive,
    RunnableConnectionFilter,
    ResolveCapturePlan,
    ResolvePolicy,
    type SkippedContentPolicy,
    type SyncDecision,
    type SyncRunOptions,
} from './run.js';
import {
    ContentToCapture,
    HostActivityContentCipher,
    type ActivityContentCipher,
} from './content-capture.js';
import { KeyedItem } from './external-key.js';
import { InList, RequireUUID, UuidInList } from './sql.js';
import type { ActivitySourceKind, ActivitySourceQuery, NormalizedItem } from './types.js';
import {
    CalendarBackfillFromSettings,
    CalendarBackfillStart,
    CanAdvanceWatermark,
    MergeCalendarBackfillProgress,
    MergeCalendarWatermark,
    NextWatermark,
    SurfaceWatermark,
    type RunOutcome,
} from './watermark.js';
import { ExclusionsExtraFilter, FromRunView, RulesExtraFilter, type ViewLoad } from './load.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from './limits.config.js';
import { ActivityWriter, StoreBodyFromSettings, SyncVisibilityFromSettings } from './writer.js';
import {
    AcquireConnectionLock,
    ExtendConnectionLock,
    ReleaseConnectionLock,
    ShouldRenewConnectionLock,
    type ConnectionLockHandle,
} from './connection-lock.js';

export interface SyncEngineResult {
    Success: boolean;
    /** True when another worker held a live overlap lock on this connection (no failed run or health stamp written). */
    Locked?: boolean;
    /** True when a previously held overlap lock was lost during renewal (aborted without further writes or position stamps). */
    LockLost?: boolean;
    RunID: string | null;
    Fetched: number;
    Included: number;
    Excluded: number;
    Duplicates: number;
    Failed: number;
    ExtensionErrors: number;
    WatermarkAdvancedTo: Date | null;
    Issues: string[];
}

/** One item's decision in a run, before it is saved as an ActivitySyncRunDetail. */
interface RunDetailDraft {
    Item: NormalizedItem;
    Decision: SyncDecision;
    Stage: string;
    Reason: string;
    RuleID?: string;
    ExclusionID?: string;
    ActivityID?: string | null;
}

/**
 * The stages whose failure counts toward setting an item aside: only the write. A failed contact lookup
 * (`Resolve`) says nothing about the item, and a `Qualification` failure is a stage throwing, which a
 * host stage that calls an outside service does for every item it reaches while that service is down;
 * items decided by earlier stages still get written, so the write guard below would not catch it.
 */
const ITEM_FAILURE_STAGES = ['Write'] as const;

export interface FleetRunResult {
    Success: boolean;
    ConnectionsAttempted: number;
    /** Number of connections skipped because another active sync run held the overlap lock. */
    Locked: number;
    Results: Array<{ ConnectionID: string; Surface: string; Result: SyncEngineResult }>;
    Issues: string[];
}

/**
 * One issue per requested connection the fleet query did not return.
 *
 * Naming a connection and hearing nothing back reads as "it ran and found nothing", which is the
 * wrong conclusion to draw during a go-live review. A requested id is missing because it does not
 * exist, is Disabled, or is Paused on a live run.
 */
export function NotRunConnectionIssues(
    options: Pick<SyncRunOptions, 'DryRun' | 'ConnectionIDs'>,
    loaded: ReadonlyArray<{ ID: string }>,
): string[] {
    const missing = (options.ConnectionIDs ?? []).filter((id) => !loaded.some((row) => UUIDsEqual(row.ID, id)));
    const why = options.DryRun ? 'it does not exist or is Disabled' : 'it does not exist, is Disabled, or is Paused';
    return missing.map((id) => `Connection ${id} was not run: ${why}.`);
}

/** Hard cap on the fleet query. Unbounded RunView is how a tenant with a burst of mailboxes stalls the hourly job. */
export const MAX_RUNNABLE_CONNECTIONS = DEFAULT_ACTIVITY_SYNC_LIMITS.ResourceGuards.MaxRunnableConnections;

interface ConnectionRow {
    ID: string;
    Status: string;
    Provider: string | null;
    Mailbox: string | null;
    /** MJ Credentials engine KEY, never a secret. Read by `BaseActivitySyncProvider.Configure`. */
    CredentialsRef: string | null;
    StartAt: Date | string | null;
    EndAt: Date | string | null;
    LastSyncAt: Date | string | null;
    ActivitySyncProviderTypeID: string | null;
    /** Overrides the provider type's default. Null means "use the type's". */
    SkippedContentPolicy: string | null;
    /** Overrides the provider type's default key. Null means "use the type's". */
    EncryptionKeyID: string | null;
    /** Overrides the provider type's default storage provider for attachments (#313). */
    StorageProviderID?: string | null;
    /** Overrides the provider type's default max attachment size in bytes (#313). */
    MaxAttachmentBytes?: number | null;
    Settings: string | null;
    /** Whose mailbox this is. Standing consent is asked about this user; null means it cannot be asked. */
    OwnerUserID: string | null;
}

interface ProviderTypeRow {
    ID: string;
    Code: string;
    DriverClass: string;
    DefaultQualificationPolicy: QualificationPolicy;
    /** Companion calendar ClassFactory key. Null = this type has no second surface. */
    CalendarDriverClass: string | null;
    /**
     * The administrator's switch for the whole connector type. Every field here must also appear in
     * `loadProviderType`'s `Fields` list — declaring one without listing it yields `undefined` at
     * runtime and any check against it quietly never fires.
     */
    IsActive: boolean;
    /**
     * Audit retention for messages this connector declines to ingest, and the key that protects it.
     *
     * Both are the TYPE-level default; a connection overrides either. Neither had a reader before
     * this change, so "Overridable per connection" described a fallback chain that did not exist.
     */
    DefaultSkippedContentPolicy: string | null;
    DefaultEncryptionKeyID: string | null;
    DefaultStorageProviderID: string | null;
    DefaultMaxAttachmentBytes: number | null;
}

interface RunSurfaceOptions {
    /** Injected provider (tests). When omitted, resolved from the type row. */
    source?: BaseActivitySyncProvider;
    /**
     * Connection health is per-connection, not per-surface. RunConnections stamps once
     * from the combined outcome so a refused calendar pass cannot clear a message failure.
     */
    stampHealth: boolean;
    /** Skip the ID reload when the fleet already has the row. */
    connection?: ConnectionRow;
    /** Skip the type reload when the fleet already loaded it. */
    typeRow?: ProviderTypeRow | null;
    /** Overlap lock already acquired by `RunConnections` (held across primary and calendar surfaces). */
    lockHandle?: ConnectionLockHandle | null;
}

/**
 * LastError must name the failure, not whatever happened to be Issues[0].
 * Mapping warnings ("Event X had no usable start time") sort ahead of the actual miss.
 *
 * NOT TRUNCATED. This used to end `.slice(0, 4000)`, the same inherited habit removed from the run's
 * issue list: `ActivitySyncConnection.LastError` is NVARCHAR(MAX), and none of the columns this app
 * writes free text to is 4000 wide. It flattens the issues of EVERY failed surface, so it grows with
 * the number of failures — a run that fails broadly truncates its own diagnosis, which is the one
 * occasion the text is worth reading in full.
 */
export function healthErrorFromResults(results: readonly SyncEngineResult[]): string | null {
    const failed = results.filter((r) => !r.Success);
    if (failed.length === 0) return null;
    const issues = failed.flatMap((r) => r.Issues).filter((m) => m.trim().length > 0);
    return issues.join(' | ') || 'Activity sync run failed.';
}

/**
 * The connection row the fleet already loaded, when it is the one this run is for.
 *
 * SQL Server returns IDs upper-cased and PostgreSQL lower-cased, so the fleet's row and the caller's
 * `connectionID` can name the same connection in different casings. A raw `!==` reloaded the row
 * for no reason (#314).
 */
export function reusableConnection<T extends { ID: string }>(
    loaded: T | undefined,
    connectionID: string,
): T | undefined {
    return loaded && UUIDsEqual(loaded.ID, connectionID) ? loaded : undefined;
}

/**
 * The rule that decided an item, matched case-insensitively. A raw `===` missed it when the
 * verdict's ID and the loaded rule's ID came back in different casings, and the item lost that
 * rule's attachment policy without saying so (#314).
 */
export function decidingRuleFor<T extends { ID: string }>(
    rules: readonly T[],
    ruleID: string | null | undefined,
): T | null {
    return ruleID ? (rules.find((r) => UUIDsEqual(r.ID, ruleID)) ?? null) : null;
}

/**
 * One Load+Save per extension row after the batch — not N items × M extensions.
 *
 * An error is sticky within the batch on purpose: a later success on a different item must
 * not clear LastError for a Skip that already happened in this run. Only a later run that
 * is clean for that row writes null.
 */
export function collapseExtensionStamps(stamps: readonly ExtensionStamp[]): ExtensionStamp[] {
    // Keyed by the normalized ID so one row stamped in two casings is still one save.
    const byId = new Map<string, ExtensionStamp>();
    for (const stamp of stamps) {
        const key = NormalizeUUID(stamp.ID);
        const prev = byId.get(key);
        if (stamp.LastError) {
            byId.set(key, { ID: prev?.ID ?? stamp.ID, LastError: stamp.LastError });
        } else if (prev === undefined) {
            byId.set(key, { ID: stamp.ID, LastError: null });
        }
    }
    return [...byId.values()];
}

function failedSurfaceResult(issues: readonly string[]): SyncEngineResult {
    return {
        Success: false,
        RunID: null,
        Fetched: 0,
        Included: 0,
        Excluded: 0,
        Duplicates: 0,
        Failed: 1,
        ExtensionErrors: 0,
        WatermarkAdvancedTo: null,
        Issues: [...issues],
    };
}

function lockedSurfaceResult(): SyncEngineResult {
    return {
        Success: false,
        Locked: true,
        RunID: null,
        Fetched: 0,
        Included: 0,
        Excluded: 0,
        Duplicates: 0,
        Failed: 0,
        ExtensionErrors: 0,
        WatermarkAdvancedTo: null,
        Issues: ['Connection is locked by another active sync run.'],
    };
}


/**
 * The driver class of the SURFACE being run, which is not always the connection's.
 *
 * `RunConnections` drives a second, calendar surface from the same connection and the same type row,
 * passing the calendar plugin as `source`. Handing `typeRow.DriverClass` to both told a host factory
 * "Microsoft365" on the calendar pass too, so a factory serving both surfaces could not tell them
 * apart: it built a MAIL transport for the calendar, fed Graph message payloads to the event mapper,
 * and every one was dropped for having no start time. That reads as an empty calendar, not as a
 * wiring fault — which is why it survived until a calendar fixture ran end to end.
 *
 * Pure and exported so the mapping can be pinned without standing up a fleet run.
 */
export function SurfaceDriverClass(
    kind: ActivitySourceKind,
    typeRow: { DriverClass?: string | null; CalendarDriverClass?: string | null } | null | undefined,
    fallback: string,
): string {
    const declared = kind === 'Calendar' ? typeRow?.CalendarDriverClass : typeRow?.DriverClass;
    // A blank column is not a driver. Falling through to the plugin's own code keeps a
    // half-configured provider type working as it did rather than serving an empty string.
    return declared?.trim() ? declared.trim() : fallback;
}

export class ActivitySyncEngine {
    public constructor(
        private readonly resolver: IdentityResolver = new IdentityResolver(),
        private readonly writer: ActivityWriter = new ActivityWriter(),
        private readonly stages: IQualificationStage[] = DefaultDeterministicStages(),
        /**
         * Where attachment BYTES go, when a rule asks for them.
         *
         * Optional and injected rather than imported: storing a file needs MJ's FileStorageEngine and
         * a configured FileStorageAccount, and a host that syncs only metadata should not have to
         * have either. Absent, an item whose rule wants attachments is reported rather than quietly
         * filed without them — the distinction this package exists to keep.
         *
         * DEFAULTS TO THE HOST REGISTRY, because the only production construction of this class is
         * `new ActivitySyncEngine()` inside an Action, where nothing can pass one. Without that
         * default a host could implement the interface and still never be called.
         */
        private readonly fileSink: ActivityFileSink | null = HostActivityFileSink(),
        /**
         * How captured content is protected, when a policy says to keep any.
         *
         * Same shape and same reason as `fileSink`: this package implements no crypto, and the only
         * production construction of this class passes no arguments, so the default has to come from
         * the host registry or the seam is unreachable. `common-server` fills it at bootstrap.
         */
        private readonly cipher: ActivityContentCipher | null = HostActivityContentCipher(),
        private readonly consentIntake: ConsentIntake = new ConsentIntake(),
    ) {}

    public async Run(
        connectionID: string,
        options: SyncRunOptions,
        provider: IMetadataProvider,
        contextUser: UserInfo,
        source?: BaseActivitySyncProvider,
        surface?: RunSurfaceOptions,
    ): Promise<SyncEngineResult> {
        const stampHealth = surface?.stampHealth ?? true;
        const result: SyncEngineResult = {
            Success: false,
            RunID: null,
            Fetched: 0,
            Included: 0,
            Excluded: 0,
            Duplicates: 0,
            Failed: 0,
            ExtensionErrors: 0,
            WatermarkAdvancedTo: null,
            Issues: [],
        };

        let connection = reusableConnection(surface?.connection, connectionID);
        if (!connection) {
            const loadedConnection = await this.loadConnection(connectionID, contextUser, provider);
            if (loadedConnection.Failed) {
                result.Issues.push(loadedConnection.Issue);
                return result;
            }
            connection = loadedConnection.Rows[0];
        }
        if (!connection) {
            result.Issues.push(`No ActivitySyncConnection '${connectionID}'.`);
            return result;
        }
        const now = new Date();
        if (
            !IsConnectionActive(
                connection.Status as 'Active' | 'Paused' | 'Error' | 'Disabled',
                connection.StartAt ? new Date(connection.StartAt) : null,
                connection.EndAt ? new Date(connection.EndAt) : null,
                now,
                options.DryRun,
            )
        ) {
            result.Issues.push(`Connection ${connectionID} is not in its Active window.`);
            return result;
        }

        let typeRow: ProviderTypeRow | null = null;
        if (surface && Object.prototype.hasOwnProperty.call(surface, 'typeRow')) {
            typeRow = surface.typeRow ?? null;
        } else if (connection.ActivitySyncProviderTypeID) {
            const loadedType = await this.loadProviderType(connection.ActivitySyncProviderTypeID, contextUser, provider);
            if (loadedType.Failed) {
                result.Issues.push(loadedType.Issue);
                return result;
            }
            typeRow = loadedType.Rows[0] ?? null;
        }
        // Switched off by an administrator. Refusing loudly rather than skipping quietly: a connection
        // that stops syncing while still reporting success is the failure this whole subsystem exists
        // to make impossible. `=== false` so that a row loaded without the field — an injected test row,
        // or a Fields list someone trims later — keeps running rather than halting every sync silently.
        if (typeRow?.IsActive === false) {
            result.Issues.push(`Provider type '${typeRow.Code}' is not active.`);
            return result;
        }
        // CONSENT IS SETTLED BEFORE ANYTHING IS READ, for the reason retention is: a connection whose
        // consent block cannot be read must not touch the mailbox, least of all by falling back to the
        // broadest mode there is.
        const consentRead = ConsentPolicyFromSettings(connection.Settings);
        if (consentRead.Error !== undefined) {
            result.Issues.push(consentRead.Error);
            return result;
        }
        const consent: ConsentPolicy = consentRead.Policy;
        // Same rule for who may see the rows: a Visibility that cannot be read stops the run before the
        // mailbox is, so no row is written under a visibility nobody chose.
        const visibilityRead = SyncVisibilityFromSettings(connection.Settings);
        if (visibilityRead.Error !== undefined) {
            result.Issues.push(visibilityRead.Error);
            return result;
        }
        const visibility = visibilityRead.Visibility;
        const tagged = consent.Mode === 'Tagged' && consent.Tag ? { ...consent, Tag: consent.Tag } : null;
        // A SOURCE KEY NOBODY REGISTERED IS A BAD SETTING, and is treated as one: the run stops here,
        // before the mailbox is read. Carrying on tag-only would look like automatic capture that
        // happens to find nothing.
        const consentSources = this.resolveConsentSources(consent.Sources);
        if ('Issue' in consentSources) {
            result.Issues.push(consentSources.Issue);
            return result;
        }

        /**
         * AUDIT RETENTION IS SETTLED BEFORE ANYTHING IS READ, not at persist time.
         *
         * `ResolveCapturePlan` refuses a policy above `None` with no key, and refusing AFTER a
         * mailbox has been read is the wrong order: it costs a fetch, and the run then has content it
         * has been told it may not keep. Deciding here means a misconfigured connection stops before
         * it touches anyone's mail.
         *
         * Failing the run rather than reporting and carrying on is what the policy asks for. An
         * operator who set this asked for the record to exist; producing runs that look successful
         * while retaining nothing is the failure this subsystem is written against, and it is exactly
         * what happened before this was wired at all.
         */
        let capture: { Capture: 'None' | 'Subject' | 'Full'; EncryptionKeyID: string | null };
        try {
            capture = ResolveCapturePlan(
                ResolvePolicy<SkippedContentPolicy>(
                    (typeRow?.DefaultSkippedContentPolicy as SkippedContentPolicy | null) ?? 'None',
                    connection.SkippedContentPolicy as SkippedContentPolicy | null,
                ),
                connection.EncryptionKeyID ?? typeRow?.DefaultEncryptionKeyID ?? null,
            );
        } catch (err) {
            result.Issues.push(String(err instanceof Error ? err.message : err));
            return result;
        }
        if (tagged && capture.Capture !== 'None') {
            // A TAGGED CONNECTION RETAINS NOTHING IT WAS NOT GIVEN. Everything it excludes is excluded for
            // want of the owner's consent, so keeping its subject or body, encrypted or not, is the very
            // capture the mode exists to prevent. The policy is set aside and the run says so.
            result.Issues.push(
                'SkippedContentPolicy is ignored on a Tagged connection: content of items the owner did not ' +
                    'tag is never retained.',
            );
            capture = { Capture: 'None', EncryptionKeyID: null };
        }
        if (capture.Capture !== 'None' && !this.cipher) {
            // The ActivityFileSink lesson, applied. A host that asked for retention and cannot
            // encrypt must not quietly proceed: plaintext is forbidden outright, and writing nothing
            // would leave the operator believing an audit trail exists.
            result.Issues.push(
                `SkippedContentPolicy is "${capture.Capture === 'Subject' ? 'SubjectEncrypted' : 'FullEncrypted'}" ` +
                    'but this host registered no content cipher, so captured content could not be encrypted. ' +
                    'Call RegisterActivityContentCipher() at bootstrap, or set the policy to "None".',
            );
            return result;
        }

        // Missing type row: the cascade still needs a default, and that default is
        // Exclude — never `?? 'Include'`.
        const defaultPolicy = DefaultPolicyFromProviderType(typeRow?.DefaultQualificationPolicy);


        const plugin = (surface?.source ?? source) ?? (typeRow ? this.resolvePlugin(typeRow.DriverClass) : null);
        if (!plugin) {
            result.Issues.push(
                typeRow
                    ? `No BaseActivitySyncProvider registered for DriverClass '${typeRow.DriverClass}'.`
                    : 'Provider type is missing and no provider was injected.',
            );
            return result;
        }
        // Tell the plugin which connection this run is for BEFORE it fetches. This is the only
        // moment it can learn which credential the connection named: ClassFactory builds plugins
        // with no arguments, so nothing is injectable at construction.
        // THE DRIVER CLASS OF THE SURFACE BEING RUN, not of the connection.
        //
        // `RunConnections` drives a second, CALENDAR surface from the same connection and the same
        // type row, passing the calendar plugin as `source`. Handing `typeRow.DriverClass` to both
        // told a host factory "Microsoft365" for the calendar pass as well, so a factory serving both
        // surfaces could not tell them apart and built a MAIL transport for the calendar — which then
        // fed Graph message payloads to the event mapper, and every one was dropped for having no
        // start time. It read as an empty calendar rather than as a wiring fault.
        //
        // The plugin already knows which surface it is; that is what `Kind` is for.
        const surfaceDriver = SurfaceDriverClass(plugin.Kind, typeRow, plugin.ProviderTypeCode);
        plugin.Configure({
            CredentialsRef: connection.CredentialsRef ?? null,
            Mailbox: connection.Mailbox ?? null,
            DriverClass: surfaceDriver,
            ContextUser: contextUser,
        });

        const sourceSystem = typeRow?.Code ?? plugin.ProviderTypeCode;
        const since = SurfaceWatermark(plugin.Kind, connection.LastSyncAt, connection.Settings);
        // A CALENDAR setting, so only the calendar surface reads it, and refuses on it before the calendar
        // is read: running without a backfill someone asked for would look like a calendar with no past.
        const backfillRead = plugin.Kind === 'Calendar' ? CalendarBackfillFromSettings(connection.Settings, now, consent.Mode) : { Backfill: null };
        if (backfillRead.Error !== undefined) {
            result.Issues.push(backfillRead.Error);
            return result;
        }
        const backfill = backfillRead.Backfill;

        let lockHandle: ConnectionLockHandle | null = surface?.lockHandle ?? null;
        let ownsLock = false;
        if (!options.DryRun && !lockHandle) {
            const acquired = await AcquireConnectionLock(connection.ID, provider, contextUser, { Now: now });
            if (acquired.Status === 'locked') {
                return lockedSurfaceResult();
            }
            if (acquired.Status === 'error') {
                return this.failClosed(connection, options, result, since, provider, contextUser, acquired.Issue, stampHealth);
            }
            lockHandle = acquired.Handle;
            ownsLock = true;
        }

        const lockLostIssue = 'Connection sync lock was lost; aborting without further writes or position stamps.';
        const ensureLockHeld = async (force: boolean): Promise<boolean> => {
            if (!lockHandle) return true;
            if (!force && !ShouldRenewConnectionLock(lockHandle)) return true;
            const extended = await ExtendConnectionLock(lockHandle, provider, contextUser);
            if (!extended) {
                lockHandle = null;
                result.LockLost = true;
                return false;
            }
            return true;
        };

        try {
        const extensions = await this.loadExtensions(connection.ID, typeRow?.ID ?? null, contextUser, provider);
        if (extensions.Failed) {
            return this.failClosed(connection, options, result, since, provider, contextUser, extensions.Issue, stampHealth);
        }
        // STANDING CONSENT IS ASKED BEFORE THE MAILBOX IS READ. A source that cannot answer leaves the run
        // not knowing what the owner agreed to, so the run fails whole: no item is decided, no tag is
        // processed, the watermark stays, and the next run starts from the same place.
        let standingAsked: StandingConsent;
        try {
            standingAsked = await this.askStandingConsent(consentSources.Sources, connection, provider, contextUser);
        } catch (err) {
            return this.failClosed(connection, options, result, since, provider, contextUser, err instanceof Error ? err.message : String(err), stampHealth);
        }
        result.Issues.push(...standingAsked.Issues);
        // Only standing consent reads the Private mark; on MJ 6.2 learning it costs three requests a window,
        // or two when standing consent ignores the mark and only the message class is wanted. The same
        // query goes to every lookup below, so all of them read the mail the same way.
        const fetchQuery: ActivitySourceQuery = {
            Mailbox: connection.Mailbox ?? '',
            Since: since,
            Limit: options.Limit,
            ReadPrivateMarks: standingAsked.Domains.length > 0,
            StandingIgnoresSensitivity: tagged?.StandingIgnoresSensitivity === true,
            CalendarBackfillFrom: backfill ? CalendarBackfillStart(backfill) : undefined,
        };
        const batch = await plugin.Fetch(fetchQuery);
        if (!(await ensureLockHeld(true))) {
            return this.failClosed(connection, options, result, since, provider, contextUser, lockLostIssue, false);
        }
        result.Fetched = batch.Items.length;
        result.Issues.push(...batch.Issues);
        if (batch.Failed) {
            return this.failClosed(
                connection,
                options,
                result,
                since,
                provider,
                contextUser,
                batch.Issues.join(' | ') || 'Provider fetch failed.',
                stampHealth,
            );
        }

        const consentStore = new DatabaseConsentStore(provider, contextUser);
        const gathered = tagged
            ? await this.consentIntake.Gather(plugin, fetchQuery, batch.Items, tagged, connection.ID, consentStore)
            : null;
        if (tagged && !(await ensureLockHeld(true))) {
            return this.failClosed(connection, options, result, since, provider, contextUser, lockLostIssue, false);
        }
        if (gathered) {
            result.Issues.push(...gathered.Issues);
            if (gathered.Failure) {
                return this.failClosed(connection, options, result, since, provider, contextUser, gathered.Failure, stampHealth);
            }
            batch.Items = gathered.Items;
            result.Fetched = batch.Items.length;
        }
        // CUT TO THE COLUMN in every mode. The Tagged intake has already keyed each ExternalID (it compares
        // them with stored keys before this point), so this repeats it on purpose: a KnownContact connection
        // skips the intake, and an id or thread id over 400 characters would otherwise be refused on every save.
        batch.Items = batch.Items.map(KeyedItem);

        const bound = await this.loadBoundSetIds(connectionID, contextUser, provider);
        if (bound.Failed) {
            return this.failClosed(connection, options, result, since, provider, contextUser, bound.Issue, stampHealth);
        }
        const { exclusions, rules, internalDomains } = await this.loadRuleContext(connectionID, bound.Rows, contextUser, provider);
        if (exclusions.Failed) {
            return this.failClosed(connection, options, result, since, provider, contextUser, exclusions.Issue, stampHealth);
        }
        if (rules.Failed) {
            return this.failClosed(connection, options, result, since, provider, contextUser, rules.Issue, stampHealth);
        }
        if (internalDomains.Failed) {
            return this.failClosed(
                connection,
                options,
                result,
                since,
                provider,
                contextUser,
                internalDomains.Issue,
                stampHealth,
            );
        }
        // A rule that tests participants against NO domain list does not filter — it INVERTS.
        // `ClassifyParticipants` counts an address as Internal only when its domain is in the list,
        // so an empty list makes every participant External: `HasExternal` matches everything,
        // including the purely internal chatter it exists to keep out, and `AllInternal` matches
        // nothing. That reads as a working filter and is the opposite of one, so it is reported
        // rather than left to look like a quiet pass.
        const scopeWarning = ParticipantScopeWarning(rules.Rows, internalDomains.Rows);
        if (scopeWarning) {
            result.Issues.push(scopeWarning);
        }

        // The mailbox's own domain counts as ours even when no rule set lists it: a deployment that kept
        // itself as an account and configured no InternalDomains must still not capture its internal mail.
        const ownDomain = DomainOf(connection.Mailbox ?? '');
        const standingClean = StandingGrantDomains(standingAsked.Domains, ownDomain ? [...internalDomains.Rows, ownDomain] : internalDomains.Rows);
        result.Issues.push(...standingClean.Issues);
        const standing: StandingDomains = standingClean.Granting;

        const allParticipants = batch.Items.flatMap((i) => i.Participants);
        const extensionStamps: ExtensionStamp[] = [];
        const identities = await this.resolver.Resolve(allParticipants, contextUser, provider);
        if (identities.LookupFailed) {
            result.Failed += batch.Items.length;
            result.Issues.push('ContactMethod lookup failed — watermark will not advance.');
            await this.persistRun(connection, options, result, since, null, provider, contextUser, capture, []);
            if (!options.DryRun && stampHealth) {
                await this.stampConnectionHealth(
                    connection.ID,
                    false,
                    'ContactMethod lookup failed — watermark will not advance.',
                    contextUser,
                    provider,
                );
            }
            return result;
        }

        const details: RunDetailDraft[] = [];

        const base: EngineQualificationContext = {
            ConnectionID: connection.ID,
            ProviderTypeCode: sourceSystem,
            Exclusions: exclusions.Rows,
            Rules: rules.Rows,
            InternalDomains: internalDomains.Rows,
            KnownAddresses: identities.Known,
        };
        // Only items the cascade will not block or exclude may grant consent to others (see ConsentEligible).
        const grants =
            tagged && gathered
                ? ResolveConsent(
                      batch.Items,
                      gathered.Prior,
                      tagged.Tag,
                      plugin.Kind,
                      await ConsentEligible(batch.Items, { ...base, Consent: new Map(), Kind: plugin.Kind, Tag: tagged.Tag, SkipTag: tagged.SkipTag }),
                      standing,
                      tagged.StandingIgnoresSensitivity,
                  )
                : null;
        const stages = tagged ? ConsentStages() : this.stages;
        for (const item of batch.Items) {
            if (!(await ensureLockHeld(false))) {
                return this.failClosed(connection, options, result, since, provider, contextUser, lockLostIssue, false);
            }
            const ctx: EngineQualificationContext | ConsentQualificationContext =
                tagged && grants
                    ? { ...base, Consent: grants, Kind: plugin.Kind, Tag: tagged.Tag, SkipTag: tagged.SkipTag, StandingIgnoresSensitivity: tagged.StandingIgnoresSensitivity }
                    : base;
            let verdict;
            try {
                verdict = await RunQualificationCascade(
                    stages,
                    item,
                    ctx,
                    defaultPolicy,
                );
            } catch (err) {
                result.Failed++;
                result.Issues.push(String(err));
                details.push({
                    Item: item,
                    Decision: 'Failed',
                    Stage: 'Qualification',
                    Reason: String(err),
                });
                continue;
            }

            if (verdict.Decision === 'Exclude') {
                result.Excluded++;
                details.push({
                    Item: item,
                    Decision: options.DryRun ? 'WouldExclude' : 'Excluded',
                    Stage: verdict.StageName,
                    Reason: verdict.Reason,
                    RuleID: verdict.ActivitySyncRuleID,
                    ExclusionID: verdict.ActivitySyncExclusionID,
                });
                continue;
            }

            if (verdict.Decision !== 'Include') {
                result.Excluded++;
                details.push({
                    Item: item,
                    Decision: options.DryRun ? 'WouldExclude' : 'Excluded',
                    Stage: verdict.StageName,
                    Reason: verdict.Reason,
                });
                continue;
            }

            if (options.DryRun) {
                result.Included++;
                details.push({
                    Item: item,
                    Decision: 'WouldInclude',
                    Stage: verdict.StageName,
                    Reason: verdict.Reason,
                    RuleID: verdict.ActivitySyncRuleID,
                });
                continue;
            }

            const itemIdentities = await this.resolver.Resolve(item.Participants, contextUser, provider);
            if (itemIdentities.LookupFailed) {
                result.Failed++;
                details.push({
                    Item: item,
                    Decision: 'Failed',
                    Stage: 'Resolve',
                    Reason: 'ContactMethod lookup failed',
                });
                continue;
            }

            // ATTACHMENTS, decided from the rule that actually decided this item, with storage
            // provider and size-cap inheritance from provider type -> connection -> rule (#310, #313).
            const effectiveStorageProviderID = ResolvePolicy<string | null>(
                typeRow?.DefaultStorageProviderID ?? null,
                connection.StorageProviderID ?? null,
            );
            const effectiveDefaultMaxAttachmentBytes = ResolvePolicy<number | null>(
                typeRow?.DefaultMaxAttachmentBytes ?? null,
                connection.MaxAttachmentBytes ?? null,
            );
            const decidingRule = decidingRuleFor(rules.Rows, verdict.ActivitySyncRuleID);
            const attachmentPolicy = AttachmentPolicyFor(decidingRule, item, effectiveDefaultMaxAttachmentBytes);
            if (attachmentPolicy.Fetch && !this.fileSink) {
                result.Issues.push(
                    `Item ${item.ExternalID}: its rule asks for attachments, but no ActivityFile sink is ` +
                        'registered in this host, so none were stored. Register one at bootstrap, or turn ' +
                        'IncludeAttachments off so the rule stops claiming something that is not happening.',
                );
            }

            const sourceValue = plugin.IsLive ? 'Integration' : 'System';
            const written = await this.writer.Write(
                {
                    Item: item,
                    ConnectionID: connection.ID,
                    SourceSystem: sourceSystem,
                    Source: sourceValue,
                    Resolved: itemIdentities.Resolved,
                    Unresolved: itemIdentities.Unresolved,
                    StoreBody: StoreBodyFromSettings(connection.Settings),
                    Visibility: visibility,
                },
                provider,
                contextUser,
                {
                    ProviderTypeCode: sourceSystem,
                    OnWritten: async (writeCtx) => {
                        const ext = await RunRegisteredExtensions(
                            writeCtx,
                            extensions.Rows,
                            (driverClass) => this.resolveExtension(driverClass),
                        );
                        result.ExtensionErrors += ext.Errors;
                        extensionStamps.push(...ext.Stamps);
                        if (ext.Aborted) {
                            const last = ext.Stamps[ext.Stamps.length - 1];
                            throw new Error(last?.LastError ?? 'An ActivitySyncExtension aborted the write.');
                        }
                    },
                },
            );
            if (!written.Success) {
                const reason = written.Issues.join('; ') || 'write failed';
                result.Failed++;
                // Into the run's issues as well as its detail: the connection's LastError is made from the
                // issues, and without this it said only "Activity sync run failed."
                result.Issues.push(`Item ${item.ExternalID} was not written: ${reason}`);
                details.push({
                    Item: item,
                    Decision: 'Failed',
                    Stage: 'Write',
                    Reason: reason,
                });
                continue;
            }
            // A write that succeeded can still have left something out (a party with no link); say so.
            result.Issues.push(...written.Issues.map((issue) => `Item ${item.ExternalID}: ${issue}`));
            if (written.AlreadyPresent) {
                result.Duplicates++;
                details.push({
                    Item: item,
                    Decision: 'Duplicate',
                    // ON A TAGGED CONNECTION THE DUPLICATE IS STILL THIS MAILBOX'S CONSENT. One email in two
                    // ADs' mailboxes is one Activity; the second owner's tag is recorded here, on their own
                    // connection's run, or their consent would be invisible to proof and to withdrawal.
                    Stage: tagged ? verdict.StageName : 'Write',
                    Reason: tagged ? verdict.Reason : 'SourceSystem+ExternalID already present',
                    ActivityID: written.ActivityID,
                });
                continue;
            }
            result.Included++;
            if (attachmentPolicy.Fetch && this.fileSink && written.ActivityID) {
                await this.storeItemAttachments(
                    item,
                    written.ActivityID,
                    connection.Mailbox ?? '',
                    plugin,
                    attachmentPolicy,
                    effectiveStorageProviderID,
                    provider,
                    contextUser,
                    result.Issues,
                );
            }
            details.push({
                Item: item,
                Decision: 'Included',
                Stage: verdict.StageName,
                Reason: verdict.Reason,
                RuleID: verdict.ActivitySyncRuleID,
                ActivityID: written.ActivityID,
            });
        }

        if (!(await ensureLockHeld(true))) {
            return this.failClosed(connection, options, result, since, provider, contextUser, lockLostIssue, false);
        }

        // Failures that hold the sync position. An item set aside is still counted in `Failed` (the run
        // and the connection show it), but it no longer stops the backfill, the sweep or the watermark.
        const holding = result.Failed - (options.DryRun ? 0 : await this.setAsideStuckItems(connectionID, details, result, contextUser, provider));

        if (!options.DryRun) {
            await this.stampExtensions(collapseExtensionStamps(extensionStamps), provider, contextUser);
        }

        if (tagged) {
            const withdrawn = await this.consentIntake.Withdraw(
                plugin, fetchQuery, batch.Items, tagged, connection.ID, options.DryRun, consentStore, standing,
            );
            result.Issues.push(...withdrawn.Issues);
            // Record that THIS mailbox's consent ended, so it stops counting as consenting (see ConsentStore).
            for (const item of withdrawn.Revoked) {
                details.push({
                    Item: item,
                    Decision: options.DryRun ? 'WouldExclude' : 'Excluded',
                    Stage: 'Consent',
                    Reason:
                        tagged.SkipTag && HasTag(item.Raw, tagged.SkipTag)
                            ? `Consent withdrawn: the owner tagged it "${tagged.SkipTag}"`
                            : 'Consent withdrawn: the tag was removed',
                });
            }
            const sweptThrough = gathered?.SweptThrough ?? null;
            if (!options.DryRun && sweptThrough && holding === 0) {
                if (!(await this.stampConsentSweep(connectionID, sweptThrough, contextUser, provider))) {
                    result.Issues.push('Failed to persist the late-tag sweep position; the next run re-reads it.');
                }
            }
        }

        // AFTER THE SLICE WAS WRITTEN, and only when all of it was: a failed item means the next run must
        // read that slice again, so the mark stays where it was. Same rule as the late-tag sweep above.
        if (!options.DryRun && backfill && batch.BackfillThrough && holding === 0) {
            if (!(await this.stampCalendarBackfill(connectionID, backfill.From, batch.BackfillThrough, contextUser, provider))) {
                result.Issues.push('Failed to persist the calendar backfill position; the next run re-reads that slice.');
            }
        }

        const outcome: RunOutcome = {
            Settled: result.Included + result.Duplicates,
            Discarded: result.Excluded,
            Failed: holding,
        };
        const candidate = batch.HighWatermark;
        const next = options.DryRun ? since : NextWatermark(since, candidate, outcome);
        if (!options.DryRun && next && CanAdvanceWatermark(outcome) && candidate) {
            const stamped = await this.stampSurfaceWatermark(
                connectionID,
                next,
                plugin.Kind,
                contextUser,
                provider,
            );
            if (stamped) {
                result.WatermarkAdvancedTo = next;
            } else {
                result.Issues.push('Failed to persist the surface watermark — it will not advance.');
            }
        }

        await this.persistRun(
            connection,
            options,
            result,
            since,
            options.DryRun ? null : result.WatermarkAdvancedTo,
            provider,
            contextUser,
            capture,
            details,
        );
        result.Success = result.Failed === 0;
        if (!options.DryRun && stampHealth) {
            await this.stampConnectionHealth(
                connectionID,
                result.Success,
                healthErrorFromResults([result]),
                contextUser,
                provider,
            );
        }
        return result;
        } finally {
            if (ownsLock && lockHandle) {
                await ReleaseConnectionLock(lockHandle, provider, contextUser);
            }
        }
    }

    /**
     * Every Active-or-Error connection, once per surface. This is what a scheduled
     * Action calls. Downstream apps do not wrap this — they register an extension.
     *
     * A companion calendar pass is data: ActivitySyncProviderType.CalendarDriverClass.
     * The engine never keys on the deprecated Connection.Provider column. Calendar Graph
     * still refuses live fetch. Health is stamped once from the combined outcome so a
     * refused calendar pass cannot clear a message failure.
     */
    public async RunConnections(
        options: SyncRunOptions,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<FleetRunResult> {
        const MAX_RUNNABLE_CONNECTIONS = ResolveActivitySyncLimits().ResourceGuards.MaxRunnableConnections;
        const fleet: FleetRunResult = { Success: true, ConnectionsAttempted: 0, Locked: 0, Results: [], Issues: [] };
        const loaded = await this.loadRunnableConnections(options, contextUser, MAX_RUNNABLE_CONNECTIONS, provider);
        if (loaded.Failed) {
            fleet.Success = false;
            fleet.Issues.push(loaded.Issue);
            return fleet;
        }
        fleet.Issues.push(...NotRunConnectionIssues(options, loaded.Rows));
        if (loaded.Rows.length === 0) {
            return fleet;
        }
        let rows = loaded.Rows;
        if (rows.length > MAX_RUNNABLE_CONNECTIONS) {
            fleet.Success = false;
            fleet.Issues.push(
                `Runnable connection load exceeded MaxRows=${MAX_RUNNABLE_CONNECTIONS}; remaining connections were not attempted.`,
            );
            rows = rows.slice(0, MAX_RUNNABLE_CONNECTIONS);
        }
        const providerTypeCache = new Map<string, ViewLoad<ProviderTypeRow>>();
        for (const connection of rows) {
            fleet.ConnectionsAttempted++;
            let connLock: ConnectionLockHandle | null = null;
            if (!options.DryRun) {
                const acquired = await AcquireConnectionLock(connection.ID, provider, contextUser);
                if (acquired.Status === 'locked') {
                    const locked = lockedSurfaceResult();
                    fleet.Locked++;
                    fleet.Results.push({ ConnectionID: connection.ID, Surface: 'primary', Result: locked });
                    fleet.Issues.push(...locked.Issues);
                    continue;
                }
                if (acquired.Status === 'error') {
                    const failed = failedSurfaceResult([acquired.Issue]);
                    fleet.Results.push({ ConnectionID: connection.ID, Surface: 'primary', Result: failed });
                    fleet.Success = false;
                    fleet.Issues.push(...failed.Issues);
                    await this.stampConnectionHealth(
                        connection.ID,
                        false,
                        healthErrorFromResults([failed]),
                        contextUser,
                        provider,
                    );
                    continue;
                }
                connLock = acquired.Handle;
            }
            let anyLockLost = false;
            try {
            let typeRow: ProviderTypeRow | null = null;
            if (connection.ActivitySyncProviderTypeID) {
                const typeKey = NormalizeUUID(connection.ActivitySyncProviderTypeID);
                let loadedType = providerTypeCache.get(typeKey);
                if (!loadedType) {
                    loadedType = await this.loadProviderType(connection.ActivitySyncProviderTypeID, contextUser, provider);
                    providerTypeCache.set(typeKey, loadedType);
                }
                if (loadedType.Failed) {
                    const failed = failedSurfaceResult([loadedType.Issue]);
                    fleet.Results.push({ ConnectionID: connection.ID, Surface: 'primary', Result: failed });
                    fleet.Success = false;
                    fleet.Issues.push(...failed.Issues);
                    if (!options.DryRun) {
                        await this.stampConnectionHealth(
                            connection.ID,
                            false,
                            healthErrorFromResults([failed]),
                            contextUser,
                            provider,
                        );
                    }
                    continue;
                }
                typeRow = loadedType.Rows[0] ?? null;
            }
            const primary = await this.Run(connection.ID, options, provider, contextUser, undefined, {
                stampHealth: false,
                connection,
                typeRow,
                lockHandle: connLock,
            });
            fleet.Results.push({ ConnectionID: connection.ID, Surface: 'primary', Result: primary });
            // Issues travel whether or not the surface succeeded; only `Success` keys on failure. The
            // previous shape meant a caller inspecting `fleet.Issues` saw nothing from a run that
            // completed with warnings, which is most of what this engine has to say.
            fleet.Issues.push(...primary.Issues);
            if (!primary.Success) {
                fleet.Success = false;
            }
            const surfaces: SyncEngineResult[] = [primary];
            const calendarDriver = typeRow?.CalendarDriverClass?.trim();
            if (calendarDriver && !primary.LockLost) {
                const calendarPlugin = this.resolvePlugin(calendarDriver);
                if (!calendarPlugin) {
                    const missing = failedSurfaceResult([
                        `No BaseActivitySyncProvider registered for CalendarDriverClass '${calendarDriver}'.`,
                    ]);
                    fleet.Results.push({ ConnectionID: connection.ID, Surface: 'Calendar', Result: missing });
                    fleet.Success = false;
                    fleet.Issues.push(...missing.Issues);
                    surfaces.push(missing);
                } else {
                    const calendar = await this.Run(connection.ID, options, provider, contextUser, undefined, {
                        stampHealth: false,
                        connection,
                        typeRow,
                        source: calendarPlugin,
                        lockHandle: connLock,
                    });
                    fleet.Results.push({ ConnectionID: connection.ID, Surface: 'Calendar', Result: calendar });
                    // Same as the primary surface above: issues travel regardless of success.
                    fleet.Issues.push(...calendar.Issues);
                    if (!calendar.Success) {
                        fleet.Success = false;
                    }
                    surfaces.push(calendar);
                }
            }
            anyLockLost = surfaces.some((s) => s.LockLost === true);
            if (!options.DryRun && !anyLockLost) {
                const combinedSuccess = surfaces.every((s) => s.Success);
                await this.stampConnectionHealth(
                    connection.ID,
                    combinedSuccess,
                    healthErrorFromResults(surfaces),
                    contextUser,
                    provider,
                );
            }
            } finally {
                if (connLock && !anyLockLost) {
                    await ReleaseConnectionLock(connLock, provider, contextUser);
                }
            }
        }
        return fleet;
    }

    private resolvePlugin(driverClass: string): BaseActivitySyncProvider | null {
        try {
            const created = MJGlobal.Instance.ClassFactory.TryCreateInstance<BaseActivitySyncProvider>(
                BaseActivitySyncProvider,
                driverClass,
            );
            if (created.Resolved && created.Instance) return created.Instance;
            return null;
        } catch {
            if (driverClass === 'Generic') {
                return new FixtureActivitySyncProvider();
            }
            return null;
        }
    }

    private async failClosed(
        connection: ConnectionRow,
        options: SyncRunOptions,
        result: SyncEngineResult,
        since: Date | null,
        provider: IMetadataProvider,
        contextUser: UserInfo,
        issue: string,
        stampHealth: boolean,
    ): Promise<SyncEngineResult> {
        result.Issues.push(issue);
        result.Failed += result.Fetched;
        if (result.Failed < 1) result.Failed = 1;
        // No capture plan, and none needed: this path writes ZERO run details, so there is no row for
        // content to land on. Reaching for the connection's real policy here would be a decision
        // dressed up as caution — this method exists to record a run that never got as far as
        // deciding anything about a message.
        const noCapture = { Capture: 'None' as const, EncryptionKeyID: null };
        await this.persistRun(connection, options, result, since, null, provider, contextUser, noCapture, []);
        if (!options.DryRun && stampHealth) {
            await this.stampConnectionHealth(connection.ID, false, issue, contextUser, provider);
        }
        return result;
    }

    /** Every `Settings.Consent.Sources` key as a registered source, or the first key that is not one. */
    private resolveConsentSources(keys: readonly string[]): { Sources: KeyedConsentSource[] } | { Issue: string } {
        const sources: KeyedConsentSource[] = [];
        for (const key of keys) {
            const created = MJGlobal.Instance.ClassFactory.TryCreateInstance<BaseActivityConsentSource>(BaseActivityConsentSource, key);
            if (!created.Resolved || !created.Instance) {
                return {
                    Issue:
                        `Settings.Consent.Sources names "${key}", but no BaseActivityConsentSource is registered under that key ` +
                        'in this host. Fix the key or install the app that provides it; the mailbox was not read.',
                };
            }
            sources.push({ Key: key, Source: created.Instance });
        }
        return { Sources: sources };
    }

    /**
     * What the connection's sources grant its owner. Throws when a source does (see `AskConsentSources`).
     *
     * A connection with no owner is not an error: there is nobody to ask about, so nothing is granted,
     * the run says so, and the tag goes on working.
     */
    private async askStandingConsent(
        sources: readonly KeyedConsentSource[],
        connection: ConnectionRow,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<StandingConsent> {
        if (sources.length === 0) return { Domains: [], Issues: [] };
        if (!connection.OwnerUserID) {
            return {
                Domains: [],
                Issues: [`Connection ${connection.ID} has no OwnerUserID, so its consent sources were not asked; only tagged items are captured.`],
            };
        }
        return AskConsentSources(sources, {
            ConnectionID: connection.ID,
            OwnerUserID: connection.OwnerUserID,
            Mailbox: connection.Mailbox ?? '',
            ContextUser: contextUser,
            Provider: provider,
        });
    }

    private resolveExtension(driverClass: string): BaseActivitySyncExtension | null {
        try {
            const created = MJGlobal.Instance.ClassFactory.TryCreateInstance<BaseActivitySyncExtension>(
                BaseActivitySyncExtension,
                driverClass,
            );
            if (created.Resolved && created.Instance) return created.Instance;
            return null;
        } catch {
            return null;
        }
    }

    private createRunView(provider?: IMetadataProvider): RunView {
        if (provider && typeof RunView.FromMetadataProvider === 'function') {
            return RunView.FromMetadataProvider(provider);
        }
        return new RunView();
    }

    private async loadExtensions(
        connectionID: string,
        providerTypeID: string | null,
        user: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<ViewLoad<ExtensionRegistration>> {
        const rv = this.createRunView(provider);
        const res = await rv.RunView<ExtensionRegistration>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Extensions,
                ExtraFilter: ExtensionsExtraFilter(connectionID, providerTypeID),
                OrderBy: 'Sequence ASC',
                ResultType: 'simple',
            },
            user,
        );
        return FromRunView(res.Success, res.Results, 'ActivitySyncExtension');
    }

    private async stampExtensions(
        stamps: readonly ExtensionStamp[],
        provider: IMetadataProvider,
        user: UserInfo,
    ): Promise<void> {
        const now = new Date();
        for (const stamp of stamps) {
            try {
                const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncExtensionEntity>(
                    ACTIVITY_SYNC_ENTITIES.Extensions,
                    user,
                );
                if (!(await row.Load(stamp.ID))) continue;
                row.LastRunAt = now;
                row.LastError = stamp.LastError;
                if (!(await row.Save())) {
                    LogError(
                        `ActivitySyncEngine: the run stamp of extension ${stamp.ID} was not saved: ` +
                            `${row.LatestResult?.CompleteMessage ?? 'no message'}`,
                    );
                }
            } catch (err) {
                LogError(`ActivitySyncEngine.stampExtensions failed for ${stamp.ID}: ${err}`);
            }
        }
    }

    /**
     * SET ASIDE AN ITEM THAT FAILS ON EVERY RUN, so one item cannot stop a mailbox for good.
     *
     * Any failed item holds the backfill position, the sweep and the watermark where they are, and that is
     * right for a failure that will pass: the next run reads the item again. An item that fails the same
     * way every time (in production, a meeting whose id did not fit its column) held a calendar for weeks.
     * So an item that has failed in `MaxItemFailedRuns` runs on this connection, this one included, is set
     * aside: it stays `Failed`, its reason says it was set aside, and it no longer holds the position.
     *
     * Only when this run also WROTE another item. A database that refuses writes fails every new item in
     * every run, and setting those aside would move the position past all of them. A duplicate is no
     * proof: it needs only a read, and mail and the calendar window re-read an item they already hold on
     * almost every run (rkihm-BC, #554). One item written is the proof that the failure belongs to the
     * item. If the earlier failures cannot be read, nothing is set aside. Returns how many items were set
     * aside; their reasons are rewritten in `details`.
     */
    private async setAsideStuckItems(
        connectionID: string,
        details: RunDetailDraft[],
        result: SyncEngineResult,
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<number> {
        const failed = details.filter((d) => d.Decision === 'Failed' && (ITEM_FAILURE_STAGES as readonly string[]).includes(d.Stage));
        if (failed.length === 0 || result.Included === 0) return 0;

        const prior = await this.countPriorFailedRuns(connectionID, failed.map((d) => d.Item.ExternalID), user, provider);
        if (prior.Failed) {
            result.Issues.push(`Earlier failures could not be read for ${failed.length} failed item(s) (${prior.Issue}); none was set aside.`);
            return 0;
        }
        const maxRuns = ResolveActivitySyncLimits().ResourceGuards.MaxItemFailedRuns;
        let setAside = 0;
        for (const detail of failed) {
            const runs = (prior.Value.get(detail.Item.ExternalID) ?? 0) + 1; // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
            if (runs < maxRuns) continue;
            detail.Reason = `Set aside after ${runs} failed runs; the sync moved past it. ${detail.Reason}`;
            result.Issues.push(`Item ${detail.Item.ExternalID} failed in ${runs} runs and was set aside; its run detail keeps the reason.`);
            setAside++;
        }
        return setAside;
    }

    /**
     * For each external id, the number of earlier runs of this connection in which it failed at an item
     * stage. Two reads, as the consent store does (no raw view subquery): the failed details, then which
     * of their runs belong to this connection. A run is counted once however many rows it left.
     */
    private async countPriorFailedRuns(
        connectionID: string,
        externalIDs: readonly string[],
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<{ Failed: true; Issue: string } | { Failed: false; Value: Map<string, number> }> {
        const rv = this.createRunView(provider);
        const rows = await rv.RunView<{ ExternalID: string; ActivitySyncRunID: string }>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.RunDetails,
                ExtraFilter:
                    `Decision = 'Failed' AND DecidedByStage IN (${InList(ITEM_FAILURE_STAGES)}) ` +
                    `AND ExternalID IN (${InList([...new Set(externalIDs)])})`,
                Fields: ['ExternalID', 'ActivitySyncRunID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!rows.Success) return { Failed: true, Issue: `run detail lookup failed: ${rows.ErrorMessage}` };
        const found = rows.Results ?? [];
        if (found.length === 0) return { Failed: false, Value: new Map() };

        const runs = await rv.RunView<{ ID: string }>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Runs,
                ExtraFilter:
                    `ID IN (${UuidInList([...new Set(found.map((r) => r.ActivitySyncRunID))], 'ActivitySyncRunID')}) ` +
                    `AND ActivitySyncConnectionID = '${RequireUUID(connectionID, 'ActivitySyncConnectionID')}'`,
                Fields: ['ID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            user,
        );
        if (!runs.Success) return { Failed: true, Issue: `run lookup failed: ${runs.ErrorMessage}` };
        const mine = new Set((runs.Results ?? []).map((r) => NormalizeUUID(r.ID)));

        const runsPerItem = new Map<string, Set<string>>();
        for (const row of found) {
            const run = NormalizeUUID(row.ActivitySyncRunID);
            if (!mine.has(run)) continue;
            const seen = runsPerItem.get(row.ExternalID) ?? new Set<string>(); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
            seen.add(run);
            runsPerItem.set(row.ExternalID, seen); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        }
        return { Failed: false, Value: new Map([...runsPerItem].map(([id, seen]) => [id, seen.size])) };
    }

    private async stampConnectionHealth(
        connectionID: string,
        success: boolean,
        error: string | null,
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<void> {
        try {
            const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncConnectionEntity>(
                ACTIVITY_SYNC_ENTITIES.Connections,
                user,
            );
            if (!(await row.Load(connectionID))) {
                LogError(`ActivitySyncEngine: connection ${connectionID} could not be loaded to record its health.`);
                return;
            }
            if (success) {
                row.LastError = null;
                if (row.Status === 'Error') row.Status = 'Active';
            } else {
                // Only a run's own verdict moves Active to Error. Paused and Disabled are a person's
                // decision, read fresh here because they can change while the run is going; a failed run
                // that overwrote them would undo the pause, and the next hourly run would sync the mailbox.
                if (row.Status === 'Active') row.Status = 'Error';
                // Not truncated here either. Removing the cap from `healthErrorFromResults` and
                // leaving it on the only write site would have changed nothing an operator can
                // see — the column is NVARCHAR(MAX), and this is where the text lands.
                row.LastError = error ?? 'Activity sync run failed.';
            }
            if (!(await row.Save())) {
                LogError(
                    `ActivitySyncEngine: the health of connection ${connectionID} was not saved: ` +
                        `${row.LatestResult?.CompleteMessage ?? 'no message'}`,
                );
            }
        } catch (err) {
            LogError(`ActivitySyncEngine.stampConnectionHealth failed: ${err}`);
        }
    }

    private async storeItemAttachments(
        item: NormalizedItem,
        activityID: string,
        mailbox: string,
        plugin: BaseActivitySyncProvider,
        policy: AttachmentPolicy,
        storageProviderID: string | null,
        provider: IMetadataProvider,
        contextUser: UserInfo,
        issues: string[],
    ): Promise<void> {
        if (!this.fileSink) return;

        let candidates;
        try {
            candidates = await plugin.ListAttachments(item, mailbox);
        } catch (err) {
            issues.push(
                `Item ${item.ExternalID}: failed to list attachments — ${err instanceof Error ? err.message : String(err)}`,
            );
            return;
        }

        if (candidates.length === 0) {
            issues.push(
                `Item ${item.ExternalID}: its rule asks for attachments and a sink is registered, ` +
                    'but the provider returned no attachment candidates (provider ListAttachments is not ' +
                    'implemented yet or attachments were unavailable), so none were stored.',
            );
            return;
        }

        const selection = SelectAttachments(candidates, policy);
        const skipReport = AttachmentSkipReport(item.ExternalID, selection);
        if (skipReport) {
            issues.push(skipReport);
        }

        for (let i = 0; i < selection.Keep.length; i++) {
            const candidate = selection.Keep[i];
            let stored: { FileID: string } | null;
            try {
                stored = await this.fileSink.Store({
                    Attachment: candidate,
                    ActivityID: activityID,
                    ExternalID: item.ExternalID,
                    StorageProviderID: storageProviderID,
                });
            } catch (err) {
                issues.push(
                    `Item ${item.ExternalID}: failed to store attachment '${candidate.Filename}' — ` +
                        `${err instanceof Error ? err.message : String(err)}`,
                );
                continue;
            }
            if (!stored?.FileID) {
                issues.push(
                    `Item ${item.ExternalID}: attachment '${candidate.Filename}' could not be stored by the registered sink.`,
                );
                continue;
            }
            const fileLink = await provider.GetEntityObject<mjBizAppsCommonActivityFileEntity>(
                ACTIVITY_SYNC_ENTITIES.ActivityFiles,
                contextUser,
            );
            fileLink.NewRecord();
            fileLink.ActivityID = activityID;
            fileLink.FileID = stored.FileID;
            fileLink.Kind = 'Attachment';
            fileLink.Sequence = i;
            const saved = await fileLink.Save();
            if (!saved) {
                issues.push(
                    `Item ${item.ExternalID}: stored file ${stored.FileID} for '${candidate.Filename}', ` +
                        `but failed to save ActivityFile link: ${fileLink.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                );
            }
        }
    }

    private async loadConnection(
        id: string,
        user: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<ViewLoad<ConnectionRow>> {
        const rv = this.createRunView(provider);
        const res = await rv.RunView<ConnectionRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Connections,
                ExtraFilter: `ID = '${RequireUUID(id, 'ActivitySyncConnectionID')}'`,
                MaxRows: 1,
                ResultType: 'simple',
            },
            user,
        );
        return FromRunView(res.Success, res.Results, 'ActivitySyncConnection');
    }

    private async loadRunnableConnections(
        options: SyncRunOptions,
        user: UserInfo,
        MAX_RUNNABLE_CONNECTIONS: number = ResolveActivitySyncLimits().ResourceGuards.MaxRunnableConnections,
        provider?: IMetadataProvider,
    ): Promise<ViewLoad<ConnectionRow>> {
        const rv = this.createRunView(provider);
        const res = await rv.RunView<ConnectionRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Connections,
                ExtraFilter: RunnableConnectionFilter(options),
                MaxRows: MAX_RUNNABLE_CONNECTIONS + 1,
                ResultType: 'simple',
            },
            user,
        );
        return FromRunView(res.Success, res.Results, 'ActivitySyncConnection');
    }

    private async loadProviderType(
        id: string,
        user: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<ViewLoad<ProviderTypeRow>> {
        const rv = this.createRunView(provider);
        const res = await rv.RunView<ProviderTypeRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.ProviderTypes,
                ExtraFilter: `ID = '${RequireUUID(id, 'ActivitySyncProviderTypeID')}'`,
                // Every name here must match ProviderTypeRow exactly, both ways round. The docblock
                // there is not decoration: a field declared and not listed reads `undefined`, and a
                // capture policy that reads undefined silently means "None". A test pins the two
                // lists against each other, and it parses this array literally -- keep comments out
                // of it.
                Fields: [
                    'ID',
                    'Code',
                    'DriverClass',
                    'DefaultQualificationPolicy',
                    'CalendarDriverClass',
                    'IsActive',
                    'DefaultSkippedContentPolicy',
                    'DefaultEncryptionKeyID',
                    'DefaultStorageProviderID',
                    'DefaultMaxAttachmentBytes',
                ],
                MaxRows: 1,
                ResultType: 'simple',
            },
            user,
        );
        return FromRunView(res.Success, res.Results, 'ActivitySyncProviderType');
    }

    private async loadBoundSetIds(
        connectionID: string,
        user: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<ViewLoad<string>> {
        const rv = this.createRunView(provider);
        const bound = await rv.RunView<{ ActivitySyncRuleSetID: string }>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.ConnectionRuleSets,
                ExtraFilter: `ActivitySyncConnectionID = '${RequireUUID(connectionID, 'ActivitySyncConnectionID')}'`,
                Fields: ['ActivitySyncRuleSetID'],
                ResultType: 'simple',
            },
            user,
        );
        if (!bound.Success) {
            return { Failed: true, Issue: 'ActivitySyncConnectionRuleSet lookup failed.' };
        }
        return {
            Failed: false,
            Rows: (bound.Results ?? []).map((r) => r.ActivitySyncRuleSetID),
        };
    }

    /**
     * Loads exclusions, rules, and bound rule sets' internal domains in a single batched `RunViews`
     * round trip once the connection's bound rule set IDs are known.
     *
     * MALFORMED IS NOT EMPTY. A list that fails to parse fails the run rather than degrading to
     * `[]`, because `[]` silently inverts every participant rule. Parsing itself lives in
     * {@link ParseInternalDomains} so it is testable without standing up a RunView.
     */
    private async loadRuleContext(
        connectionID: string,
        setIds: readonly string[],
        user: UserInfo,
        provider?: IMetadataProvider,
    ): Promise<{
        exclusions: ViewLoad<ExclusionRow>;
        rules: ViewLoad<RuleRow>;
        internalDomains: ViewLoad<string>;
    }> {
        const rv = this.createRunView(provider);
        const requests: RunViewParams[] = [
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Exclusions,
                ExtraFilter: ExclusionsExtraFilter(setIds),
                ResultType: 'simple' as const,
            },
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Rules,
                ExtraFilter: RulesExtraFilter(setIds, connectionID),
                ResultType: 'simple' as const,
            },
            ...(setIds.length > 0
                ? [
                      {
                          EntityName: ACTIVITY_SYNC_ENTITIES.RuleSets,
                          ExtraFilter: `ID IN (${UuidInList(setIds, 'ActivitySyncRuleSetID')})`,
                          Fields: ['ID', 'Name', 'InternalDomains'],
                          ResultType: 'simple' as const,
                      },
                  ]
                : []),
        ];

        const results = typeof rv.RunViews === 'function'
            ? await rv.RunViews(requests, user)
            : await Promise.all(requests.map((req) => rv.RunView(req, user)));

        const exclusionsRes = results[0];
        const rulesRes = results[1];
        const exclusions = FromRunView<ExclusionRow>(
            Boolean(exclusionsRes?.Success),
            exclusionsRes?.Results as ExclusionRow[] | undefined,
            'ActivitySyncExclusion',
        );
        const rules = FromRunView<RuleRow>(
            Boolean(rulesRes?.Success),
            rulesRes?.Results as RuleRow[] | undefined,
            'ActivitySyncRule',
        );

        let internalDomains: ViewLoad<string>;
        if (setIds.length === 0) {
            internalDomains = { Failed: false, Rows: [] };
        } else {
            const domainsRes = results[2];
            if (!domainsRes?.Success) {
                internalDomains = { Failed: true, Issue: 'ActivitySyncRuleSet lookup failed.' };
            } else {
                const domains = new Set<string>();
                let parseFailure: string | null = null;
                for (const row of (domainsRes.Results ?? []) as Array<{ ID: string; Name: string; InternalDomains: string | null }>) {
                    const parsed = ParseInternalDomains(row.InternalDomains, row.Name);
                    if (!parsed.Ok) {
                        parseFailure = parsed.Issue;
                        break;
                    }
                    for (const d of parsed.Domains) domains.add(d);
                }
                internalDomains = parseFailure
                    ? { Failed: true, Issue: parseFailure }
                    : { Failed: false, Rows: [...domains] };
            }
        }

        return { exclusions, rules, internalDomains };
    }

    /** Record how far the late-tag sweep read, so the next sweep starts there. */
    private async stampConsentSweep(
        connectionID: string,
        at: Date,
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<boolean> {
        const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncConnectionEntity>(
            ACTIVITY_SYNC_ENTITIES.Connections,
            user,
        );
        if (!(await row.Load(connectionID))) return false;
        return this.saveMergedSettings(row, MergeConsentSweptThrough(row.Settings, at), 'the late-tag sweep position');
    }

    /** Record how far the calendar backfill for `from` has read, so the next run resumes there. */
    private async stampCalendarBackfill(
        connectionID: string,
        from: Date,
        through: Date,
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<boolean> {
        const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncConnectionEntity>(
            ACTIVITY_SYNC_ENTITIES.Connections,
            user,
        );
        if (!(await row.Load(connectionID))) return false;
        return this.saveMergedSettings(row, MergeCalendarBackfillProgress(row.Settings, from, through), 'the calendar backfill position');
    }

    /**
     * Save a position merged into Settings, or nothing at all. A merge returns null when the stored
     * Settings are not a JSON object (an operator saved a typo while the run read): writing then would
     * replace the whole column, consent block included, so the row is left as it is and the position
     * is recorded by a later run.
     */
    private async saveMergedSettings(row: mjBizAppsCommonActivitySyncConnectionEntity, merged: string | null, what: string): Promise<boolean> {
        if (merged === null) {
            LogError(`ActivitySync: connection ${row.ID} Settings are not a JSON object, so ${what} was not saved; the Settings were left as they are.`);
            return false;
        }
        row.Settings = merged;
        return row.Save();
    }

    private async stampSurfaceWatermark(
        connectionID: string,
        at: Date,
        kind: ActivitySourceKind,
        user: UserInfo,
        provider: IMetadataProvider,
    ): Promise<boolean> {
        const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncConnectionEntity>(
            ACTIVITY_SYNC_ENTITIES.Connections,
            user,
        );
        if (!(await row.Load(connectionID))) return false;
        if (kind === 'Calendar') return this.saveMergedSettings(row, MergeCalendarWatermark(row.Settings, at), 'the calendar watermark');
        row.LastSyncAt = at;
        return row.Save();
    }

    private async persistRun(
        connection: ConnectionRow,
        options: SyncRunOptions,
        result: SyncEngineResult,
        watermarkBefore: Date | null,
        watermarkAfter: Date | null,
        provider: IMetadataProvider,
        user: UserInfo,
        capture: { Capture: 'None' | 'Subject' | 'Full'; EncryptionKeyID: string | null },
        details: RunDetailDraft[],
    ): Promise<void> {
        try {
            const run = await provider.GetEntityObject<mjBizAppsCommonActivitySyncRunEntity>(
                ACTIVITY_SYNC_ENTITIES.Runs,
                user,
            );
            run.NewRecord();
            run.ActivitySyncConnectionID = connection.ID;
            run.TriggerType = options.TriggerType;
            run.IsDryRun = options.DryRun;
            run.Fetched = result.Fetched;
            run.Included = result.Included;
            run.Excluded = result.Excluded;
            run.Duplicates = result.Duplicates;
            run.Failed = result.Failed;
            run.ExtensionErrors = result.ExtensionErrors;
            run.WatermarkBefore = watermarkBefore;
            run.WatermarkAfter = options.DryRun ? null : watermarkAfter;
            run.StartedAt = new Date();
            run.EndedAt = new Date();
            run.Status = result.Failed > 0 ? 'Failed' : 'Completed';
            /**
             * EVERY ISSUE IS RECORDED, INCLUDING ON A RUN THAT SUCCEEDED.
             *
             * This row used to keep none of them. `healthErrorFromResults` filters to `!r.Success` and
             * the fleet collected issues only from failed surfaces, so a warning raised by a run that
             * completed existed in an in-memory array and nowhere else. That silently discarded the
             * ENTIRE delivery mechanism for several deliberate reports: the attachment gap a rule asked
             * for and no sink could fill, the participant-scope warning, the capped-read notice, and the
             * calendar's first-run lookback bound. Each was written to be seen, and none could be.
             *
             * The column is named ErrorMessage and these are not all errors. Recording them here is
             * still right: it is the run's only free-text column, it is NVARCHAR(MAX), and a warning
             * nobody can read is worth less than one filed under an imperfect name. Connection HEALTH
             * stays keyed on failure — a warned run must not make a working connection look broken.
             *
             * NOT TRUNCATED, and neither is anything else this engine writes any more. Three writes
             * capped free text against MAX columns — this one and `LastError` at 4000, the run detail's
             * `Reason` at 500 — an inherited habit rather than a constraint, since none of the columns is
             * that wide. It cost nothing while each held a single failure message. This one is the first
             * that GROWS WITH THE ITEM COUNT: the attachment gap is reported once per item at roughly
             * 250-320 characters, so a fifty-item run would lose most of its tail, in the field this
             * commit added so those warnings could be read at all. The other two came off with it, and
             * each has a mutant putting it back.
             */
            run.ErrorMessage = result.Issues.length > 0 ? result.Issues.join(' | ') : null;
            if (!(await run.Save())) {
                // Nothing else will hold this run's issues: they were going onto this row.
                const why = run.LatestResult?.CompleteMessage ?? 'ActivitySyncRun.Save failed.';
                LogError(`ActivitySyncEngine: the run of connection ${connection.ID} was not saved (${why}); its issues: ${result.Issues.join(' | ')}`);
                result.Issues.push(why);
                return;
            }
            result.RunID = run.ID;
            for (const detail of details) {
                const row = await provider.GetEntityObject<mjBizAppsCommonActivitySyncRunDetailEntity>(
                    ACTIVITY_SYNC_ENTITIES.RunDetails,
                    user,
                );
                row.NewRecord();
                row.ActivitySyncRunID = run.ID;
                row.ExternalID = detail.Item.ExternalID;
                row.ExternalThreadID = detail.Item.ExternalThreadID;
                row.OccurredAt = detail.Item.StartedAt;
                row.Decision = options.DryRun ? AsDryRunDecision(detail.Decision) : detail.Decision;
                row.DecidedByStage = detail.Stage;
                /**
                 * The third cap, and the same finding as the other two: `Reason` is NVARCHAR(MAX) and
                 * this sliced it at 500. It matters most for the decision this feature is about — a
                 * `Failed` detail's Reason is the writer's issues joined, and it sits beside
                 * `CapturedContent` as the explanation of why the message was not filed. Losing the tail
                 * of that leaves an audit row holding content and no usable account of the failure.
                 */
                row.Reason = detail.Reason;
                row.ActivitySyncRuleID = detail.RuleID ?? null;
                row.ActivitySyncExclusionID = detail.ExclusionID ?? null;
                row.ActivityID = detail.Decision === 'Included' ? (detail.ActivityID ?? null) : null;
                /**
                 * CAPTURED CONTENT, for messages this run declined to file.
                 *
                 * Only on a real skip. `Included` has an Activity carrying the content already, and a
                 * DRY RUN decided nothing — `WouldExclude` is a preview, and writing ciphertext for a
                 * message the engine has not actually declined would put real content behind a
                 * retention policy on the strength of a rehearsal.
                 *
                 * `Failed` is deliberately included: a message that could not be written is exactly
                 * the one an auditor asks about, and it is the case where nothing else holds a copy.
                 *
                 * ── `Duplicate` IS EXCLUDED, FOR THE SAME REASON AS `Included` ────────────────────
                 *
                 * A duplicate is filed. The writer reports `AlreadyPresent` and the detail carries
                 * `ActivityID`, so the content is already retrievable from the Activity holding it —
                 * which is precisely the argument that keeps `Included` out. Capturing it puts an
                 * encrypted second copy of ordinary filed mail in a column meant for messages that were
                 * NOT filed, and `row.ActivityID` is nulled for every non-`Included` decision, so that
                 * copy would not even link back to the Activity holding the same text.
                 *
                 * The cost is not theoretical. The calendar window ignores `Since` and is always
                 * `[now - 30d, now + 30d]`, so every run re-reads the whole window and every event
                 * already filed comes back a duplicate. A meeting sits in that window across roughly
                 * sixty daily runs: one files it, the rest would re-encrypt its subject and body onto a
                 * fresh run-detail row each time. Under `FullEncrypted` that is about sixty encrypted
                 * copies of every meeting.
                 *
                 * It was captured until golive#116's follow-up review asked whether that was deliberate.
                 * It was not.
                 *
                 * Ciphertext and key are written together or not at all, mirroring
                 * CK_ActivitySyncRunDetail_ContentKey. Encryption failing is reported and the row is
                 * still saved without content: losing the whole run record because one message could
                 * not be encrypted would be a worse trade than an audit gap that says so.
                 */
                const skipped = detail.Decision === 'Excluded' || detail.Decision === 'Failed';
                if (capture.Capture !== 'None' && skipped && !options.DryRun && this.cipher && capture.EncryptionKeyID) {
                    const plaintext = ContentToCapture(capture.Capture, detail.Item);
                    if (plaintext !== null) {
                        try {
                            row.CapturedContent = await this.cipher.Encrypt(
                                plaintext,
                                capture.EncryptionKeyID,
                                user,
                            );
                            row.EncryptionKeyID = capture.EncryptionKeyID;
                        } catch (err) {
                            result.Issues.push(
                                `Could not encrypt captured content for ${detail.Item.ExternalID}: ` +
                                    `${err instanceof Error ? err.message : String(err)}. The decision was recorded; ` +
                                    'the content was not.',
                            );
                        }
                    }
                }
                if (!(await row.Save())) {
                    const why = row.LatestResult?.CompleteMessage ?? 'ActivitySyncRunDetail.Save failed.';
                    LogError(
                        `ActivitySyncEngine: the ${detail.Decision} run detail of item ${detail.Item.ExternalID} ` +
                            `(run ${run.ID}) was not saved (${why}); its reason: ${detail.Reason}`,
                    );
                    result.Issues.push(`Run detail for ${detail.Item.ExternalID} was not saved: ${why}`);
                }
            }
        } catch (err) {
            LogError(`ActivitySyncEngine.persistRun failed: ${err}`);
            result.Issues.push(String(err));
        }
    }
}

export function LoadActivitySyncEngine(): void {
    void ActivitySyncEngine;
    void BaseActivitySyncExtension;
    void BaseActivityConsentSource;
    void FixtureActivitySyncProvider;
    void MSGraphActivitySyncProvider;
    void MSGraphCalendarSyncProvider;
}

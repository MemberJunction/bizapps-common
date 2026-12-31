/**
 * One Activity plus N ActivityLink rows, atomically.
 *
 * ONE writer, TWO entry points (plans/mj-entity-action-workflow-adoption.md §3.2):
 * - `Write` — the sync engine's path. Synced rows take the connection's `Settings.Visibility`
 *   (default 'Private', see `SyncVisibilityFromSettings`) and dispatch registered extensions inside the write transaction.
 * - `WriteManual` — the manual / declarative path (`Common.LogActivity`, UI logging). Visibility
 *   defaults to the column's own 'Internal', no connection is stamped, and sync extensions do NOT
 *   run — those fire on ingest, not on a record being logged (see §8 of the same plan).
 *
 * Both share the same transactional core, dedupe, link writing and type resolution, so the
 * declarative path and the ingest path cannot drift.
 *
 * Unmatched participants become unresolved links — never a new Person.
 */
import {
    LogError,
    RunView,
    type RunViewParams,
    type DatabaseProviderBase,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import { GetGlobalObjectStore, NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonActivityLinkEntity,
} from '@mj-biz-apps/common-entities';

import { AcquireActivityRowLock, AcquireICalUIDTransactionLock, WithActivityKeyLock } from './activity-lock.js';
import type { ResolvedParty, UnresolvedParty, ActivityWriteContext } from './BaseActivitySyncExtension.js';
import { ACTIVITY_LOCATION_MAX_LENGTH, FitToWidth, IDENTITY_VALUE_MAX_LENGTH } from './column-width.js';
import { WITHDRAWN_PREFIX } from './consent.js';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { ExternalKey, ICalUIDKey } from './external-key.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from './limits.config.js';
import { EscapeText, RequireUUID } from './sql.js';
import type { ActivityDirection, ActivityIdentityKind, ActivityLinkRole, NormalizedItem } from './types.js';

/**
 * Maximum start-time difference (in milliseconds) considered the same occurrence when matching
 * recurring calendar items by `ICalUID` across mailboxes.
 */
// Tuning: 60s window absorbs clock/timezone rounding while keeping distinct recurring occurrences separate.
export const ICAL_OCCURRENCE_TOLERANCE_MS = 60_000;

/**
 * Upper bound on candidate Activity rows loaded for an `ICalUID` / `(SourceSystem, ExternalID)`
 * pre-write dedupe check. A single meeting or recurring series only has a handful of rows.
 */
// ResourceGuard: bounds pre-write duplicate lookup when a recurring series shares one ICalUID.
const MAX_DEDUPE_CANDIDATE_ROWS = 50;

export interface ActivityDedupeKey {
    ActivityTypeID?: string | null;
    SourceSystem?: string | null;
    ExternalID?: string | null;
    ICalUID?: string | null;
    StartedAt?: Date | null;
    ExternalThreadID?: string | null;
    /** When true, skips lazy ICalUID backfill during pre-write dedupe so callers validate first (H6). */
    SkipICalBackfill?: boolean;
}

export interface ActivityDedupeCandidateRow {
    ID: string;
    ActivityTypeID?: string | null;
    SourceSystem?: string | null;
    ExternalID?: string | null;
    ExternalThreadID?: string | null;
    ICalUID?: string | null;
    StartedAt?: Date | string | null;
}

export interface ActivityDedupeMatch {
    ID: string;
    MatchedBy: 'ExternalID' | 'ICalUID';
    /** True when matched by exact ExternalID on a historical row whose `ICalUID` column is still null. */
    NeedsICalBackfill?: boolean;
}

function parseOptionalTimestamp(value: Date | string | null | undefined): number | null {
    if (value instanceof Date) {
        const ms = value.getTime();
        return Number.isNaN(ms) ? null : ms;
    }
    if (typeof value === 'string' && value.trim()) {
        const ms = Date.parse(value);
        return Number.isNaN(ms) ? null : ms;
    }
    return null;
}

/**
 * Pure duplicate-resolution rule shared by calendar sync and meeting timeline projection.
 *
 * 1. Ignores withdrawn rows (`ExternalID` prefixed with `withdrawn:`).
 * 2. Prefers an exact `(SourceSystem, ExternalID)` match when both are present.
 * 3. Falls back to `ICalUID` match across mailboxes / source systems:
 *    - For non-recurring events (`ExternalThreadID` absent on both sides), matches on `ICalUID` alone.
 *    - For recurring series occurrences (either side carries `ExternalThreadID`), requires `StartedAt`
 *      within {@link ICAL_OCCURRENCE_TOLERANCE_MS} so distinct weekly occurrences sharing an Exchange
 *      `iCalUId` are NOT collapsed into one Activity, while two internal mailboxes syncing the same
 *      occurrence ARE deduplicated cleanly.
 */
export function FindDuplicateActivityCandidate(
    candidates: readonly ActivityDedupeCandidateRow[],
    key: ActivityDedupeKey,
): ActivityDedupeMatch | null {
    const active = candidates.filter(
        (row) => !(typeof row.ExternalID === 'string' && row.ExternalID.startsWith(WITHDRAWN_PREFIX)),
    );
    if (active.length === 0) return null;

    const wantSource = key.SourceSystem?.trim() || null;
    const wantExt = key.ExternalID?.trim() || null;
    const wantICal = ICalUIDKey(key.ICalUID);

    // Exact (SourceSystem, ExternalID) match first
    if (wantSource && wantExt) {
        const wantStartMs = parseOptionalTimestamp(key.StartedAt);
        const keyIsRecurring = Boolean(key.ExternalThreadID?.trim());
        for (const row of active) {
            const hasExtFields =
                row.SourceSystem !== undefined || row.ExternalID !== undefined || row.ICalUID !== undefined;
            if (!hasExtFields) {
                // Minimal projection / test stub returned only `{ ID }` for an exact filter query.
                return { ID: row.ID, MatchedBy: 'ExternalID' };
            }
            if (row.SourceSystem === wantSource && row.ExternalID === wantExt) { // uuid-compare-ok: external string keys, not UUIDs
                // M2: Only split an exact (SourceSystem, ExternalID) match across distinct dates when
                // ExternalID is a legacy bare ICalUID shared across occurrences of a recurring series.
                // A rescheduled event with its own provider event ID or @<ISO> occurrence key MUST still
                // match as AlreadyPresent instead of failing on UQ_Activity_External.
                const isLegacySharedBareUid = wantICal !== null && wantExt.toLowerCase() === wantICal;
                const rowIsRecurring = Boolean(row.ExternalThreadID?.trim());
                const rowStartMs = parseOptionalTimestamp(row.StartedAt);
                if (
                    isLegacySharedBareUid &&
                    (keyIsRecurring || rowIsRecurring) &&
                    wantStartMs !== null &&
                    rowStartMs !== null &&
                    Math.abs(wantStartMs - rowStartMs) > ICAL_OCCURRENCE_TOLERANCE_MS
                ) {
                    continue;
                }
                const needsBackfill = Boolean(wantICal) && !ICalUIDKey(row.ICalUID);
                return {
                    ID: row.ID,
                    MatchedBy: 'ExternalID',
                    NeedsICalBackfill: needsBackfill,
                };
            }
        }
    }

        // Cross-mailbox / cross-source ICalUID match (Meeting activities ONLY, M2)
    if (wantICal) {
        const wantStartMs = parseOptionalTimestamp(key.StartedAt);
        const keyIsRecurring = Boolean(key.ExternalThreadID?.trim());

        for (const row of active) {
            if (key.ActivityTypeID && row.ActivityTypeID && !UUIDsEqual(row.ActivityTypeID, key.ActivityTypeID)) {
                continue;
            }
            const hasAnyMatchField =
                row.ICalUID !== undefined || row.ExternalID !== undefined || row.SourceSystem !== undefined;
            if (!hasAnyMatchField && !(wantSource && wantExt)) {
                return { ID: row.ID, MatchedBy: 'ICalUID' };
            }
            const rowICal = ICalUIDKey(row.ICalUID);
            if (!rowICal || rowICal !== wantICal) continue; // uuid-compare-ok: normalized lowercase iCalendar UID

            const rowIsRecurring = Boolean(row.ExternalThreadID?.trim());
            if (!keyIsRecurring && !rowIsRecurring) {
                return { ID: row.ID, MatchedBy: 'ICalUID' };
            }

            const rowStartMs = parseOptionalTimestamp(row.StartedAt);
            if (
                wantStartMs !== null &&
                rowStartMs !== null &&
                Math.abs(wantStartMs - rowStartMs) <= ICAL_OCCURRENCE_TOLERANCE_MS
            ) {
                return { ID: row.ID, MatchedBy: 'ICalUID' };
            }
        }
    }

    return null;
}

function isUniqueConstraintError(message: string): boolean {
    const lower = message.toLowerCase();
    return (
        lower.includes('uq_activity_icaluid_startedat') ||
        lower.includes('uq_activity_external') ||
        lower.includes('duplicate key') ||
        lower.includes('unique constraint') ||
        lower.includes('23505') ||
        lower.includes('2601') ||
        lower.includes('2627')
    );
}

function buildWriteLockKey(dedupeKey: ActivityDedupeKey | null): string | null {
    const iCal = ICalUIDKey(dedupeKey?.ICalUID);
    if (iCal) {
        // Lock on the full ICalUID (never a minute-rounded bucket that could split timestamps
        // within the ±60s occurrence tolerance, M1).
        return `ical:${iCal}`;
    }
    if (dedupeKey?.SourceSystem && dedupeKey?.ExternalID) {
        return `ext:${dedupeKey.SourceSystem.toLowerCase()}:${dedupeKey.ExternalID}`;
    }
    return null;
}

function readRawICalUID(raw: Record<string, unknown> | null | undefined): string | null {
    if (!raw) return null;
    const value = raw['iCalUId'] ?? raw['ICalUID'];
    return typeof value === 'string' && value.trim() ? value.trim() : null;
}

/**
 * True when the provider can open a transaction — i.e. it is a server-side database provider.
 * Duck-typed rather than `instanceof`: two installed copies of `@memberjunction/core` would make a
 * real provider fail an `instanceof DatabaseProviderBase` check.
 */
export function IsDatabaseProvider(provider: IMetadataProvider): provider is DatabaseProviderBase {
    return (
        'BeginEntityTransaction' in provider &&
        typeof (provider as DatabaseProviderBase).BeginEntityTransaction === 'function'
    );
}

const NOT_A_DATABASE_PROVIDER = 'This provider cannot open a transaction; ActivityWriter is server-only.';

/** A single-row lookup: found / not found, or the read itself failed. */
type LookupResult = { Success: true; ID: string | null } | { Success: false; Error: string };

export type ActivitySourceValue = 'Manual' | 'System' | 'Integration';

/** Mirrors `CK_Activity_Status`. */
export type ActivityStatusValue = 'Logged' | 'Scheduled' | 'Completed' | 'Cancelled' | 'Failed';

/** Mirrors `CK_Activity_Visibility`. */
export type ActivityVisibilityValue = 'Internal' | 'Private';

/** The key under `ActivitySyncConnection.Settings` that chooses who may see synced activities. */
export const SYNC_VISIBILITY_SETTING = 'Visibility';

export type SyncVisibilityResult = { Visibility: ActivityVisibilityValue; Error?: undefined } | { Visibility?: undefined; Error: string };

/**
 * Who may see the activities a connection syncs (`Settings.Visibility`). Absent: `Private`, which is
 * what every synced row was before the setting existed.
 *
 * FAILS CLOSED, unlike `StoreBody`: a value that is present and not exactly `Private` or `Internal`
 * is an error, never a quiet default. A mistyped "internal" falling back to Private would hide a whole
 * team's mail from the people it was meant for, and a fallback the other way would publish it. The
 * engine refuses the run on the error, before the mailbox is read, so no row is written either way.
 */
export function SyncVisibilityFromSettings(settings: string | null | undefined): SyncVisibilityResult {
    const text = (settings ?? '').trim();
    if (!text) return { Visibility: 'Private' };
    let parsed: unknown;
    try {
        parsed = JSON.parse(text);
    } catch (e) {
        if (!(e instanceof SyntaxError)) throw e;
        return { Error: `ActivitySyncConnection.Settings is not JSON (${e.message}), so its ${SYNC_VISIBILITY_SETTING} cannot be read.` };
    }
    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) {
        return { Error: `ActivitySyncConnection.Settings must be a JSON object, so its ${SYNC_VISIBILITY_SETTING} cannot be read.` };
    }
    if (!(SYNC_VISIBILITY_SETTING in parsed)) return { Visibility: 'Private' };
    const value = (parsed as Record<string, unknown>)[SYNC_VISIBILITY_SETTING];
    if (value === 'Private' || value === 'Internal') return { Visibility: value };
    return { Error: `Settings.${SYNC_VISIBILITY_SETTING} is ${JSON.stringify(value)}; use "Private" or "Internal".` };
}

/** How much of an included body to persist. Default Snippet — Full is a per-connection opt-in. */
export type StoreBodyPolicy = 'None' | 'Snippet' | 'Full';

export const BODY_SNIPPET_CHARS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.BodySnippetChars;

/** Read StoreBody from ActivitySyncConnection.Settings. Missing / invalid / unparseable → Snippet. */
export function StoreBodyFromSettings(settings: string | null | undefined): StoreBodyPolicy {
    if (!settings) return 'Snippet';
    try {
        const parsed: unknown = JSON.parse(settings);
        if (parsed !== null && typeof parsed === 'object' && 'StoreBody' in parsed) {
            const value = (parsed as { StoreBody: unknown }).StoreBody;
            if (value === 'None' || value === 'Full' || value === 'Snippet') return value;
        }
    } catch {
        // ignore
    }
    return 'Snippet';
}

export function BodyForStorage(
    body: string | null | undefined,
    policy: StoreBodyPolicy = 'Snippet',
): string | null {
    const text = body ?? '';
    if (policy === 'None') return null;
    if (policy === 'Full') return text.length > 0 ? text : null;
    if (!text) return null;
    const snippetChars = ResolveActivitySyncLimits().Tuning.BodySnippetChars;
    return text.length <= snippetChars ? text : text.slice(0, snippetChars);
}

/**
 * One link on an activity: either a resolved link to any entity's record (EntityName + RecordID)
 * or an unresolved identity (IdentityKind + IdentityValue). Exactly one of the two shapes.
 */
export interface ActivityLinkSpec {
    Role: ActivityLinkRole;
    EntityName?: string;
    RecordID?: string;
    IdentityKind?: ActivityIdentityKind;
    IdentityValue?: string;
}

export interface WriteActivityInput {
    Item: NormalizedItem;
    ConnectionID: string;
    SourceSystem: string;
    /** Integration for a live provider; System for a fixture — never Integration from a non-live source. */
    Source: ActivitySourceValue;
    /**
     * Who may see the row, from {@link SyncVisibilityFromSettings}. Required, so the writer never
     * decides it: a caller that forgot would otherwise get a default nobody chose for that connection.
     */
    Visibility: ActivityVisibilityValue;
    Resolved: ResolvedParty[];
    Unresolved: UnresolvedParty[];
    /** Default Snippet. Independent of SkippedContentPolicy. */
    StoreBody?: StoreBodyPolicy;
}

/**
 * A manually or declaratively logged activity — no sync connection, no ingest item.
 *
 * Defaults follow the column defaults for a manual log: Visibility 'Internal' (the sync path's
 * default 'Private' is for mail nobody chose to share), Status 'Logged', Direction 'Internal',
 * Source 'Manual'. 'Integration' is deliberately not accepted here — that word belongs to the
 * sync engine's entry point.
 */
export interface WriteManualActivityInput {
    /** `ActivityType.Code` — resolved by CODE so renaming a type never breaks callers. */
    TypeCode: string;
    Title: string;
    StartedAt: Date;
    EndedAt?: Date | null;
    Description?: string | null;
    Direction?: ActivityDirection;
    Status?: ActivityStatusValue;
    Visibility?: ActivityVisibilityValue;
    Source?: Exclude<ActivitySourceValue, 'Integration'>;
    Location?: string | null;
    /** JSON extras that are not query predicates. Stringified into `Activity.Details`. */
    Details?: Record<string, unknown> | null;
    /**
     * Optional idempotency pair. When BOTH are set, a second write with the same pair is a no-op
     * that reports `AlreadyPresent` — the same dedupe the sync path uses. SourceSystem is required
     * whenever ExternalID is set (the column contract).
     */
    SourceSystem?: string | null;
    ExternalID?: string | null;
    /** Optional recurring series or thread identifier stored in `Activity.ExternalThreadID`. */
    ExternalThreadID?: string | null;
    /** Optional RFC 5545 iCalendar UID stored in `Activity.ICalUID` and used for cross-mailbox dedupe. */
    ICalUID?: string | null;
    /**
     * When true, preserves distinct `Role` entries for the same entity/identity (e.g. a person
     * who is both Organizer and Attendee) matching DB uniqueness semantics. Defaults to false for
     * backward compatibility with manual activity logging.
     */
    AllowMultiRoleLinks?: boolean;
    /**
     * When true, suppresses automatic lazy `ICalUID` backfill on an already-present `ExternalID`
     * match so callers with stricter visibility/type validation (e.g. `ProjectMeetingToActivityTimeline`)
     * perform all mutations inside their own locked transaction (H6).
     */
    SkipICalBackfill?: boolean;
    Links?: ActivityLinkSpec[];
}

export interface WriteActivityResult {
    Success: boolean;
    ActivityID: string | null;
    AlreadyPresent: boolean;
    /** When `AlreadyPresent` is true, identifies whether dedupe matched by `ExternalID` or `ICalUID`. */
    DedupeMatch?: 'ExternalID' | 'ICalUID';
    Links: mjBizAppsCommonActivityLinkEntity[];
    Activity: mjBizAppsCommonActivityEntity | null;
    Issues: string[];
}

export interface WriteOptions {
    ProviderTypeCode: string;
    /**
     * Runs inside the open write transaction, after the activity and its party
     * links are saved and before commit. This is where registered extensions
     * add app-specific links. Throwing rolls the write back.
     */
    OnWritten?: (context: ActivityWriteContext) => Promise<void>;
}

/**
 * Guard-clause validation for the manual entry point. Returns problems rather than throwing so the
 * writer can report them on the result like every other failure.
 */
export function ValidateManualActivityInput(input: WriteManualActivityInput): string[] {
    const issues: string[] = [];
    if (!input.TypeCode?.trim()) issues.push('TypeCode is required.');
    if (!input.Title?.trim()) issues.push('Title is required.');
    if (!(input.StartedAt instanceof Date) || Number.isNaN(input.StartedAt.getTime())) {
        issues.push('StartedAt must be a valid date.');
    } else if (input.EndedAt instanceof Date && input.EndedAt.getTime() < input.StartedAt.getTime()) {
        issues.push('EndedAt must be on or after StartedAt.');
    }
    if (input.ExternalID && !input.SourceSystem) {
        issues.push('SourceSystem is required when ExternalID is set.');
    }
    for (const [index, link] of (input.Links ?? []).entries()) {
        const resolved = Boolean(link.EntityName && link.RecordID);
        const identity = Boolean(link.IdentityKind && link.IdentityValue);
        if (resolved === identity) {
            issues.push(`Link ${index + 1} must carry either EntityName + RecordID or IdentityKind + IdentityValue.`);
        }
    }
    return issues;
}

export class ActivityWriter {
    /** The sync engine's entry point: connection-stamped, the connection's Visibility, extensions dispatched. */
    public async Write(
        input: WriteActivityInput,
        provider: IMetadataProvider,
        contextUser: UserInfo,
        options?: WriteOptions,
    ): Promise<WriteActivityResult> {
        const result = this.emptyResult();

        if (!IsDatabaseProvider(provider)) {
            result.Issues.push(NOT_A_DATABASE_PROVIDER);
            return result;
        }

        const itemICalUID = input.Item.TypeCode.trim().toLowerCase() === 'meeting' ? ICalUIDKey(input.Item.ICalUID ?? readRawICalUID(input.Item.Raw)) : null;
        const dedupeKey: ActivityDedupeKey = {
            SourceSystem: input.SourceSystem,
            ExternalID: input.Item.ExternalID,
            ICalUID: itemICalUID,
            StartedAt: input.Item.StartedAt,
            ExternalThreadID: input.Item.ExternalThreadID,
        };
        const runWrite = async (): Promise<WriteActivityResult> => {
            const typeID = await this.runPreWriteReads(
                provider,
                input.Item.TypeCode,
                dedupeKey,
                contextUser,
                result,
            );
            if (!typeID) return result;

            const onWritten = options?.OnWritten;
            const afterLinks = onWritten
                ? async (
                      activity: mjBizAppsCommonActivityEntity,
                      links: mjBizAppsCommonActivityLinkEntity[],
                  ): Promise<mjBizAppsCommonActivityLinkEntity[]> => {
                      const writeContext = this.BuildWriteContext(
                          { ...result, Activity: activity, ActivityID: activity.ID, Success: true, Links: links },
                          input,
                          contextUser,
                          provider,
                          options.ProviderTypeCode,
                      );
                      if (!writeContext) return links;
                      await onWritten(writeContext);
                      return writeContext.Links;
                  }
                : undefined;

            const planned = this.planLinks(input);
            result.Issues.push(...planned.Skipped);
            return this.writeWithLinks(
                provider,
                contextUser,
                result,
                `item ${input.Item.ExternalID} (connection ${input.ConnectionID})`,
                (activity) => this.fillSyncFields(activity, input, typeID, contextUser),
                planned.Links,
                afterLinks,
                dedupeKey,
            );
        };
        const lockKey = buildWriteLockKey(dedupeKey);
        return lockKey ? WithActivityKeyLock(lockKey, runWrite) : runWrite();
    }

    /**
     * The manual / declarative entry point (`Common.LogActivity`, UI logging).
     *
     * Same transactional core, dedupe and link writing as `Write`; different defaults (Visibility
     * 'Internal', no connection) and NO extension dispatch — sync extensions enrich an item being
     * ingested, and a manually logged activity is not one.
     */
    public async WriteManual(
        input: WriteManualActivityInput,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<WriteActivityResult> {
        const result = this.emptyResult();

        const problems = ValidateManualActivityInput(input);
        if (problems.length > 0) {
            result.Issues.push(...problems);
            return result;
        }

        if (!IsDatabaseProvider(provider)) {
            result.Issues.push(NOT_A_DATABASE_PROVIDER);
            return result;
        }

        const unknownEntities = [
            ...new Set(
                (input.Links ?? [])
                    .map((link) => link.EntityName)
                    .filter((name): name is string => typeof name === 'string' && !provider.EntityByName(name)),
            ),
        ];
        if (unknownEntities.length > 0) {
            result.Issues.push(`Links reference unknown entity name(s): ${unknownEntities.join(', ')}.`);
            return result;
        }

        const keyedICalUID = input.TypeCode.trim().toLowerCase() === 'meeting' ? ICalUIDKey(input.ICalUID) : null;
        const keyedExternalID = input.ExternalID ? ExternalKey(input.ExternalID) : null;
        const keyedExternalThreadID = input.ExternalThreadID ? ExternalKey(input.ExternalThreadID) : null;
        const dedupeKey: ActivityDedupeKey | null =
            (input.SourceSystem && keyedExternalID) || keyedICalUID
                ? {
                      SourceSystem: input.SourceSystem ?? null,
                      ExternalID: keyedExternalID,
                      ICalUID: keyedICalUID,
                      StartedAt: input.StartedAt,
                      ExternalThreadID: keyedExternalThreadID,
                      SkipICalBackfill: input.SkipICalBackfill === true,
                  }
                : null;
        const runManual = async (): Promise<WriteActivityResult> => {
            const typeID = await this.runPreWriteReads(provider, input.TypeCode, dedupeKey, contextUser, result);
            if (!typeID) return result;

            return this.writeWithLinks(
                provider,
                contextUser,
                result,
                `a manual ${input.TypeCode} activity`,
                (activity) => this.fillManualFields(activity, input, typeID, contextUser),
                this.dedupeLinks(input.Links ?? [], input.AllowMultiRoleLinks === true),
                undefined,
                dedupeKey,
            );
        };
        const lockKey = buildWriteLockKey(dedupeKey);
        return lockKey ? WithActivityKeyLock(lockKey, runManual) : runManual();
    }

    public BuildWriteContext(
        result: WriteActivityResult,
        input: WriteActivityInput,
        contextUser: UserInfo,
        provider: IMetadataProvider,
        providerTypeCode: string,
    ): ActivityWriteContext | null {
        if (!result.Activity || !result.ActivityID) return null;
        return {
            Activity: result.Activity,
            Links: result.Links,
            Item: input.Item,
            ResolvedParties: input.Resolved,
            UnresolvedParties: input.Unresolved,
            ConnectionID: input.ConnectionID,
            ProviderTypeCode: providerTypeCode,
            ContextUser: contextUser,
            Provider: provider,
        };
    }

    /**
     * The shared transactional core: save the activity, write its links in sequence, run the
     * optional in-transaction callback, commit. Any failure rolls the whole write back.
     *
     * A refused save is logged as well as returned: the caller turns it into a run detail, but a run
     * detail can itself be refused, and the server log is then the only place the reason is kept.
     * `what` names the row for that log line.
     */
    private async writeWithLinks(
        provider: DatabaseProviderBase,
        contextUser: UserInfo,
        result: WriteActivityResult,
        what: string,
        fill: (activity: mjBizAppsCommonActivityEntity) => void,
        links: ActivityLinkSpec[],
        afterLinks?: (
            activity: mjBizAppsCommonActivityEntity,
            links: mjBizAppsCommonActivityLinkEntity[],
        ) => Promise<mjBizAppsCommonActivityLinkEntity[]>,
        dedupeKey?: ActivityDedupeKey | null,
    ): Promise<WriteActivityResult> {
        const scope = await provider.BeginEntityTransaction();
        try {
            // H4: Serialize cross-process writers on the canonical ICalUID at the database layer
            // (`pg_advisory_xact_lock` on PG / `sp_getapplock` on SQL Server) BEFORE rechecking,
            // closing the ±60s clock-skew cross-process duplicate insert window completely.
            const txICalKey = dedupeKey ? ICalUIDKey(dedupeKey.ICalUID) : null;
            if (dedupeKey && txICalKey) {
                await AcquireICalUIDTransactionLock(provider, txICalKey, contextUser);
                const recheck = await this.lookupExistingDuplicate(provider, dedupeKey, contextUser);
                if (recheck.Error) {
                    await scope.Rollback();
                    result.Issues.push(recheck.Error);
                    return result;
                }
                if (recheck.Match) {
                    await scope.Rollback();
                    result.Success = true;
                    result.ActivityID = recheck.Match.ID;
                    result.AlreadyPresent = true;
                    result.DedupeMatch = recheck.Match.MatchedBy;
                    return result;
                }
            }

            const activity = await provider.GetEntityObject<mjBizAppsCommonActivityEntity>(
                ACTIVITY_SYNC_ENTITIES.Activities,
                contextUser,
            );
            activity.NewRecord();
            fill(activity);

            if (!(await activity.Save())) {
                await scope.Rollback();
                const why = activity.LatestResult?.CompleteMessage ?? 'Activity.Save failed.';
                if (dedupeKey && isUniqueConstraintError(why)) {
                    const winner = await this.lookupExistingDuplicate(provider, dedupeKey, contextUser);
                    if (winner.Match) {
                        result.Success = true;
                        result.ActivityID = winner.Match.ID;
                        result.AlreadyPresent = true;
                        result.DedupeMatch = winner.Match.MatchedBy;
                        return result;
                    }
                }
                LogError(`ActivityWriter: the Activity for ${what} was refused: ${why}`);
                result.Issues.push(why);
                return result;
            }

            let sequence = 0;
            for (const link of links) {
                const written = await this.writeLink(link, activity.ID, ++sequence, provider, contextUser);
                if ('Issue' in written) {
                    await scope.Rollback();
                    const why = `Link could not be written (role ${link.Role}): ${written.Issue}`;
                    LogError(`ActivityWriter: a link of ${what} was refused: ${why}`);
                    result.Issues.push(why);
                    return result;
                }
                result.Links.push(written.Row);
            }

            if (afterLinks) {
                result.Links = await afterLinks(activity, result.Links);
            }

            await scope.Commit();
            result.Success = true;
            result.ActivityID = activity.ID;
            result.Activity = activity;
            return result;
        } catch (err) {
            const errText = err instanceof Error ? err.message : String(err);
            try {
                await scope.Rollback();
            } catch (rollbackErr) {
                LogError(`ActivityWriter.Write rollback failed after "${err}": ${rollbackErr}`);
            }
            if (dedupeKey && isUniqueConstraintError(errText)) {
                const winner = await this.lookupExistingDuplicate(provider, dedupeKey, contextUser);
                if (winner.Match) {
                    result.Success = true;
                    result.ActivityID = winner.Match.ID;
                    result.AlreadyPresent = true;
                    result.DedupeMatch = winner.Match.MatchedBy;
                    return result;
                }
            }
            LogError(`ActivityWriter.Write failed for ${what}: ${err}`);
            result.Issues.push(String(err));
            return result;
        }
    }

    private fillSyncFields(
        activity: mjBizAppsCommonActivityEntity,
        input: WriteActivityInput,
        typeID: string,
        contextUser: UserInfo,
    ): void {
        activity.ActivityTypeID = typeID;
        // ProtocolLimit: Activity.Title schema budget caps synced email subjects at 200 chars.
        activity.Title = (input.Item.Subject || '(no subject)').slice(0, 200);
        activity.StartedAt = input.Item.StartedAt;
        activity.EndedAt = input.Item.EndedAt;
        activity.Description = BodyForStorage(input.Item.Body, input.StoreBody ?? 'Snippet');
        activity.Direction = input.Item.Direction;
        activity.Status = input.Item.Cancelled ? 'Cancelled' : 'Logged';
        activity.Visibility = input.Visibility;
        activity.Source = input.Source;
        activity.Location = input.Item.Location === null ? null : FitToWidth(input.Item.Location, ACTIVITY_LOCATION_MAX_LENGTH);
        activity.Details = JSON.stringify(input.Item.Raw);
        activity.ExternalThreadID = input.Item.ExternalThreadID;
        activity.ActivitySyncConnectionID = input.ConnectionID;
        activity.SourceSystem = input.SourceSystem;
        activity.ExternalID = input.Item.ExternalID;
        activity.ICalUID = input.Item.TypeCode.trim().toLowerCase() === 'meeting' ? ICalUIDKey(input.Item.ICalUID ?? readRawICalUID(input.Item.Raw)) : null;
        activity.LoggedByUserID = contextUser.ID;
    }

    private fillManualFields(
        activity: mjBizAppsCommonActivityEntity,
        input: WriteManualActivityInput,
        typeID: string,
        contextUser: UserInfo,
    ): void {
        activity.ActivityTypeID = typeID;
        // ProtocolLimit: Activity.Title nvarchar(500) schema width caps manual activity titles at 500 chars.
        activity.Title = input.Title.slice(0, 500);
        activity.StartedAt = input.StartedAt;
        activity.EndedAt = input.EndedAt ?? null;
        activity.Description = input.Description ?? null;
        activity.Direction = input.Direction ?? 'Internal';
        activity.Status = input.Status ?? 'Logged';
        activity.Visibility = input.Visibility ?? 'Internal';
        activity.Source = input.Source ?? 'Manual';
        activity.Location = input.Location ? FitToWidth(input.Location, ACTIVITY_LOCATION_MAX_LENGTH) : null;
        const isMeetingManual = input.TypeCode.trim().toLowerCase() === 'meeting';
        const rawManualICal = isMeetingManual ? input.ICalUID?.trim() || null : null;
        const detailsForStorage =
            rawManualICal && (!input.Details || (typeof input.Details === 'object' && !Array.isArray(input.Details) && !('iCalUId' in input.Details)))
                ? { ...(input.Details ?? {}), iCalUId: rawManualICal }
                : input.Details;
        activity.Details = detailsForStorage ? JSON.stringify(detailsForStorage) : null;
        activity.SourceSystem = input.SourceSystem ?? null;
        activity.ExternalID = input.ExternalID ? ExternalKey(input.ExternalID) : null;
        activity.ExternalThreadID = input.ExternalThreadID ? ExternalKey(input.ExternalThreadID) : null;
        activity.ICalUID = isMeetingManual ? ICalUIDKey(input.ICalUID) : null;
        activity.LoggedByUserID = contextUser.ID;
    }

    /**
     * The links for a synced item, and a note for each party that gets none. An address longer than the
     * `IdentityValue` column is not a deliverable address (RFC 5321 stops at 254), and storing it cut
     * would record someone else; dropping that one link keeps the Activity and its other parties.
     */
    private planLinks(input: WriteActivityInput): { Links: ActivityLinkSpec[]; Skipped: string[] } {
        const links: ActivityLinkSpec[] = [];
        const skipped: string[] = [];
        for (const party of input.Resolved) {
            links.push({
                Role: party.Role,
                EntityName: party.Kind === 'Person' ? ACTIVITY_SYNC_ENTITIES.People : ACTIVITY_SYNC_ENTITIES.Organizations,
                RecordID: party.RecordID,
            });
        }
        for (const party of input.Unresolved) {
            if (party.Value.length > IDENTITY_VALUE_MAX_LENGTH) {
                skipped.push(
                    `an address (role ${party.Role}) is longer than ${IDENTITY_VALUE_MAX_LENGTH} characters (${party.Value.length}), so no link was written for it.`,
                );
                continue;
            }
            links.push({
                Role: party.Role,
                IdentityKind: party.Kind,
                IdentityValue: party.Value,
            });
        }
        return { Links: this.dedupeLinks(links), Skipped: skipped };
    }

    private dedupeLinks(links: ActivityLinkSpec[], includeRole = false): ActivityLinkSpec[] {
        const seen = new Set<string>();
        const out: ActivityLinkSpec[] = [];
        for (const link of links) {
            const rolePart = includeRole ? `${link.Role}:` : '';
            const key = link.RecordID
                ? `r:${rolePart}${link.EntityName}:${NormalizeUUID(link.RecordID)}`
                : `i:${rolePart}${link.IdentityKind}:${(link.IdentityValue ?? '').toLowerCase()}`;
            if (seen.has(key)) continue;
            seen.add(key);
            out.push(link);
        }
        return out;
    }

    private emptyResult(): WriteActivityResult {
        return {
            Success: false,
            ActivityID: null,
            AlreadyPresent: false,
            Links: [],
            Activity: null,
            Issues: [],
        };
    }

    private async writeLink(
        link: ActivityLinkSpec,
        activityID: string,
        sequence: number,
        provider: IMetadataProvider,
        contextUser: UserInfo,
    ): Promise<{ Row: mjBizAppsCommonActivityLinkEntity } | { Issue: string }> {
        // Every legitimate RecordID is an MJ record id (UNIQUEIDENTIFIER) — reject anything
        // else before it can be stored. Throws InvalidFilterInputError; the transactional
        // core rolls back and surfaces the message as an Issue.
        if (link.RecordID) {
            RequireUUID(link.RecordID, `ActivityLink.RecordID (role ${link.Role})`);
        }
        const entityID = link.EntityName
            ? (provider.EntityByName?.(link.EntityName)?.ID ?? provider.Entities.find((e) => e.Name === link.EntityName)?.ID)
            : undefined;
        if (link.EntityName && !entityID) return { Issue: `entity "${link.EntityName}" is not in metadata` };

        const row = await provider.GetEntityObject<mjBizAppsCommonActivityLinkEntity>(
            ACTIVITY_SYNC_ENTITIES.ActivityLinks,
            contextUser,
        );
        row.NewRecord();
        row.ActivityID = activityID;
        row.Role = link.Role;
        row.Sequence = sequence;
        if (link.RecordID && entityID) {
            row.EntityID = entityID;
            row.RecordID = link.RecordID;
        } else {
            row.IdentityKind = link.IdentityKind ?? 'Email';
            row.IdentityValue = link.IdentityValue ?? '';
        }
        if (!(await row.Save())) return { Issue: row.LatestResult?.CompleteMessage ?? 'ActivityLink.Save failed.' };
        return { Row: row };
    }

    /**
     * The reads both entry points make before opening the write transaction: the ActivityType id,
     * and — when a dedupe key is given — whether that SourceSystem/ExternalID was already written,
     * batched into a single `RunViews` round trip.
     *
     * Returns the type id to write with, or null when `result` is already final: an unseeded type,
     * a failed read, or an idempotent repeat (Success + AlreadyPresent). A failed read is reported as
     * a failure — never mistaken for "not seeded" or "not written yet", which would mislabel a
     * database error or write a duplicate.
     */
    private buildDedupeQueries(dedupeKey: ActivityDedupeKey, provider: IMetadataProvider): {
        extQuery: RunViewParams | null;
        iCalQuery: RunViewParams | null;
        keyedICalUID: string | null;
    } {
        const extQuery: RunViewParams | null =
            dedupeKey.SourceSystem && dedupeKey.ExternalID
                ? {
                      EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                      ExtraFilter: `SourceSystem = ${sqlLiteralForProvider(dedupeKey.SourceSystem, provider)} AND ExternalID = ${sqlLiteralForProvider(dedupeKey.ExternalID, provider)}`,
                      Fields: ['ID', 'ActivityTypeID', 'SourceSystem', 'ExternalID', 'ExternalThreadID', 'ICalUID', 'StartedAt'],
                      MaxRows: 1,
                      ResultType: 'simple',
                      CacheLocal: false,
                  }
                : null;

        const keyedICalUID = ICalUIDKey(dedupeKey.ICalUID);
        let iCalQuery: RunViewParams | null = null;
        if (keyedICalUID) {
            const startMs = parseOptionalTimestamp(dedupeKey.StartedAt);
            const isRecurring = Boolean(dedupeKey.ExternalThreadID?.trim());
            const minIso = startMs !== null ? new Date(startMs - ICAL_OCCURRENCE_TOLERANCE_MS).toISOString() : null;
            const maxIso = startMs !== null ? new Date(startMs + ICAL_OCCURRENCE_TOLERANCE_MS).toISOString() : null;
            // Symmetric time-window predicate (M3): when StartedAt is present, ALWAYS constrain
            // recurring rows (ExternalThreadID IS NOT NULL) to ±60s even if the incoming projection
            // omits ExternalThreadID, while still returning non-recurring rows (ExternalThreadID IS NULL).
            const timeWindowClause =
                minIso && maxIso
                    ? isRecurring
                        ? ` AND StartedAt >= '${minIso}' AND StartedAt <= '${maxIso}'`
                        : ` AND (ExternalThreadID IS NULL OR (StartedAt >= '${minIso}' AND StartedAt <= '${maxIso}'))`
                    : '';
            iCalQuery = {
                EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                ExtraFilter: `ICalUID = ${sqlLiteralForProvider(keyedICalUID, provider)}${timeWindowClause}`,
                Fields: ['ID', 'ActivityTypeID', 'SourceSystem', 'ExternalID', 'ExternalThreadID', 'ICalUID', 'StartedAt'],
                OrderBy: '__mj_CreatedAt ASC, ID ASC',
                MaxRows: MAX_DEDUPE_CANDIDATE_ROWS,
                ResultType: 'simple',
                CacheLocal: false,
            };
        }
        return { extQuery, iCalQuery, keyedICalUID };
    }

    private async lookupExistingDuplicate(
        provider: DatabaseProviderBase,
        dedupeKey: ActivityDedupeKey,
        contextUser: UserInfo,
    ): Promise<{ Match: ActivityDedupeMatch | null; Error?: string }> {
        const { extQuery, iCalQuery, keyedICalUID } = this.buildDedupeQueries(dedupeKey, provider);
        const requests: RunViewParams[] = [];
        if (extQuery) requests.push(extQuery);
        if (iCalQuery) requests.push(iCalQuery);
        if (requests.length === 0) return { Match: null };

        // M4: Always use RunView.FromMetadataProvider and batched RunViews.
        const rv = RunView.FromMetadataProvider(provider);
        const responses = await rv.RunViews(requests, contextUser);

        const candidates: ActivityDedupeCandidateRow[] = [];
        for (const res of responses) {
            if (!res?.Success) {
                return { Match: null, Error: res?.ErrorMessage || 'RunView failed during duplicate lookup.' };
            }
            candidates.push(...((res.Results as ActivityDedupeCandidateRow[] | undefined) ?? []));
        }
        const match = FindDuplicateActivityCandidate(candidates, { ...dedupeKey, ICalUID: keyedICalUID });
        return { Match: match };
    }

    /**
     * Transactional lazy backfill for historical calendar activities written before `Activity.ICalUID`
     * existed: acquires the verified database row lock (`AcquireActivityRowLock`) BEFORE loading so
     * concurrent withdrawal cannot race with backfill (H5), verifies the Activity matches the
     * expected ActivityType (H7), and populates `ICalUID` only on live non-withdrawn rows.
     */
    private async backfillHistoricalICalUID(
        activityID: string,
        keyedICalUID: string,
        expectedActivityTypeID: string,
        provider: DatabaseProviderBase,
        contextUser: UserInfo,
    ): Promise<void> {
        await WithActivityKeyLock(`activity:${NormalizeUUID(activityID)}`, async () => {
            const scope = await provider.BeginEntityTransaction();
            try {
                // H5 + M1: Acquire DB row-level lock BEFORE loading so cross-process Withdraw cannot interleave.
                const locked = await AcquireActivityRowLock(provider, activityID, contextUser);
                if (!locked) {
                    await scope.Rollback();
                    return;
                }
                const activity = await provider.GetEntityObject<mjBizAppsCommonActivityEntity>(
                    ACTIVITY_SYNC_ENTITIES.Activities,
                    contextUser,
                );
                if (!(await activity.Load(activityID))) {
                    await scope.Rollback();
                    return;
                }
                if (
                    (typeof activity.ExternalID === 'string' && activity.ExternalID.startsWith(WITHDRAWN_PREFIX)) ||
                    ICalUIDKey(activity.ICalUID) ||
                    (activity.ActivityTypeID && !UUIDsEqual(activity.ActivityTypeID, expectedActivityTypeID))
                ) {
                    await scope.Rollback();
                    return;
                }
                activity.ICalUID = keyedICalUID;
                if (await activity.Save()) {
                    await scope.Commit();
                } else {
                    await scope.Rollback();
                }
            } catch {
                try {
                    await scope.Rollback();
                } catch {
                    // Best-effort lazy repair; never fail an already-present replay.
                }
            }
        });
    }

    private async runPreWriteReads(
        provider: DatabaseProviderBase,
        typeCode: string,
        dedupeKey: ActivityDedupeKey | null,
        contextUser: UserInfo,
        result: WriteActivityResult,
    ): Promise<string | null> {
        // M3/M4: Prefer provider-certified CommonEngine cache for ActivityType taxonomy when loaded
        // for this exact provider (read via MJ BaseSingleton global store to avoid pulling generated
        // BaseEntity classes into lightweight harnesses), falling back to batched RunViews otherwise.
        const engineCandidate = getGlobalCommonEngine();
        const cachedTypeID =
            engineCandidate?.IsConfiguredFor(provider, contextUser)
                ? engineCandidate.GetActivityTypeByCode(typeCode)?.ID ?? null
                : null;

        const built = dedupeKey
            ? this.buildDedupeQueries(dedupeKey, provider)
            : { extQuery: null, iCalQuery: null, keyedICalUID: null };

        const requests: RunViewParams[] = [];
        const includeTypeQuery = !cachedTypeID;
        if (includeTypeQuery) {
            requests.push({
                EntityName: ACTIVITY_SYNC_ENTITIES.ActivityTypes,
                ExtraFilter: `Code = '${EscapeText(typeCode)}'`,
                Fields: ['ID'],
                MaxRows: 1,
                ResultType: 'simple',
                CacheLocal: false,
            });
        }
        if (built.extQuery) requests.push(built.extQuery);
        if (built.iCalQuery) requests.push(built.iCalQuery);

        if (requests.length === 0 && cachedTypeID) {
            return cachedTypeID;
        }

        const rv = RunView.FromMetadataProvider(provider);
        const responses = await rv.RunViews(requests, contextUser);

        let typeID: string | null = cachedTypeID;
        let dedupeResponseStart = 0;
        if (includeTypeQuery) {
            dedupeResponseStart = 1;
            const typeRes = responses[0];
            const type: LookupResult = typeRes?.Success
                ? { Success: true, ID: (typeRes.Results as Array<{ ID: string }> | undefined)?.[0]?.ID ?? null }
                : { Success: false, Error: typeRes?.ErrorMessage || 'RunView failed with no message.' };
            if (!type.Success) {
                result.Issues.push(`Could not look up ActivityType '${typeCode}': ${type.Error}`);
                return null;
            }
            if (!type.ID) {
                result.Issues.push(`No ActivityType with Code '${typeCode}' is seeded.`);
                return null;
            }
            typeID = type.ID;
        }

        if (!typeID) {
            result.Issues.push(`No ActivityType with Code '${typeCode}' is seeded.`);
            return null;
        }

        if (!dedupeKey || requests.length === dedupeResponseStart) return typeID;
        dedupeKey.ActivityTypeID = typeID;

        const candidates: ActivityDedupeCandidateRow[] = [];
        for (let i = dedupeResponseStart; i < responses.length; i++) {
            const existingRes = responses[i];
            if (!existingRes?.Success) {
                const label =
                    dedupeKey.SourceSystem && dedupeKey.ExternalID
                        ? `${dedupeKey.SourceSystem} / ${dedupeKey.ExternalID}`
                        : `ICalUID=${built.keyedICalUID ?? '(none)'}`;
                result.Issues.push(
                    `Could not check for an existing activity (${label}): ${existingRes?.ErrorMessage || 'RunView failed with no message.'}`,
                );
                return null;
            }
            candidates.push(...((existingRes.Results as ActivityDedupeCandidateRow[] | undefined) ?? []));
        }

        const matched = FindDuplicateActivityCandidate(candidates, { ...dedupeKey, ICalUID: built.keyedICalUID });
        if (matched) {
            // M1: Only backfill ICalUID onto Meeting activities (never Email/Call/etc.).
            if (
                matched.NeedsICalBackfill &&
                built.keyedICalUID &&
                !dedupeKey.SkipICalBackfill &&
                typeCode.trim().toLowerCase() === 'meeting'
            ) {
                await this.backfillHistoricalICalUID(matched.ID, built.keyedICalUID, typeID, provider, contextUser);
            }
            result.Success = true;
            result.ActivityID = matched.ID;
            result.AlreadyPresent = true;
            result.DedupeMatch = matched.MatchedBy;
            return null;
        }
        return typeID;
    }
}

/** Platform-aware SQL string literal: uses `N'...'` on SQL Server for supplementary Unicode parity (M5). */
function sqlLiteralForProvider(value: string, provider: IMetadataProvider): string {
    const escaped = EscapeText(value);
    const platform = (provider as { PlatformKey?: string }).PlatformKey?.toLowerCase();
    return platform === 'sqlserver' ? `N'${escaped}'` : `'${escaped}'`;
}

interface CommonEngineLookupContract {
    IsConfiguredFor(provider?: IMetadataProvider | null, contextUser?: UserInfo): boolean;
    GetActivityTypeByCode(code: string | null | undefined): { ID?: string } | undefined;
}

function getGlobalCommonEngine(): CommonEngineLookupContract | null {
    const store = GetGlobalObjectStore();
    if (!store) return null;
    const candidate = store['___SINGLETON__CommonEngine'];
    if (
        candidate &&
        typeof candidate === 'object' &&
        'IsConfiguredFor' in candidate &&
        typeof candidate.IsConfiguredFor === 'function' &&
        'GetActivityTypeByCode' in candidate &&
        typeof candidate.GetActivityTypeByCode === 'function'
    ) {
        return candidate as CommonEngineLookupContract;
    }
    return null;
}

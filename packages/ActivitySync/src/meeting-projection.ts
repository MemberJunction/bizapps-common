/**
 * Consumer-blind meeting-to-Activity timeline projection with `ICalUID` deduplication.
 *
 * Allows any downstream workspace to project a customer-facing meeting onto
 * `MJ_BizApps_Common: Activities` (`ActivityType = 'Meeting'`) without creating duplicate timeline
 * rows when the same meeting is also ingested from one or more synced calendars via
 * `ActivitySyncEngine`.
 *
 * Deduplication order:
 * 1. Exact `(SourceSystem, ExternalID)` match when `SourceRecordID` is supplied (normalized UUID).
 * 2. Cross-source `ICalUID` match (lowercase-normalized, respecting recurring occurrence start time).
 * 3. Fallback `ActivityLink` (`Regarding` link to `SourceEntityName` + `SourceRecordID`) lookup so
 *    a calendar-first Activity merged earlier can still be located if a later projection omits `ICalUID`.
 *
 * Concurrency & Withdrawal Safety:
 * - Coordinates with `DatabaseConsentStore.Withdraw` via `WithActivityKeyLock`.
 * - Revalidates `!IsWithdrawnActivity(activity.ExternalID)` inside the enrichment transaction so a
 *   withdrawn Activity NEVER regains `ICalUID`, `Description`, `Details`, `Location`, or links.
 * - Non-destructively merges `Details` without clobbering existing nested properties or non-object
 *   JSON, preserves existing non-empty `Description` unless `OverwriteDescription` is explicitly set,
 *   and includes `Role` in `ActivityLink` deduplication keys to match database uniqueness constraints.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import {
    LogError,
    RunView,
    type DatabaseProviderBase,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import {
    CommonEngine,
    type mjBizAppsCommonActivityEntity,
    type mjBizAppsCommonActivityLinkEntity,
} from '@mj-biz-apps/common-entities';

import { AcquireActivityRowLock, WithActivityKeyLock } from './activity-lock.js';
import { ACTIVITY_LOCATION_MAX_LENGTH, FitToWidth, IDENTITY_VALUE_MAX_LENGTH } from './column-width.js';
import { WITHDRAWN_PREFIX } from './consent.js';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { ExternalKey, ICalUIDKey } from './external-key.js';
import { EscapeText, RequireUUID, UuidInList } from './sql.js';
import type { ActivityDirection } from './types.js';
import { IsDatabaseProvider } from '@mj-biz-apps/common-entities/provider-utils';
import {
    ActivityWriter,
    ICAL_OCCURRENCE_TOLERANCE_MS,
    type ActivityLinkSpec,
    type ActivityStatusValue,
    type ActivityVisibilityValue,
} from './writer.js';

/** Default `SourceSystem` stamped when projecting a meeting with a `SourceRecordID`. */
export const DEFAULT_MEETING_PROJECTION_SOURCE_SYSTEM = 'MeetingProjection';

/** A participant on a projected meeting (resolved Person/Organization or email fallback). */
export interface MeetingTimelineParticipant {
    /** Optional resolved `MJ_BizApps_Common: People` record ID. */
    PersonID?: string | null;
    /** Optional resolved `MJ_BizApps_Common: Organizations` record ID. */
    OrganizationID?: string | null;
    /** Optional email address used as an unresolved `ActivityLink` when no `PersonID` is supplied. */
    Email?: string | null;
    /** Link role on the meeting (default `'Attendee'`). */
    Role?: 'Organizer' | 'Attendee' | 'Participant';
}

export interface ProjectMeetingToActivityInput {
    /** Meeting title (stored in `Activity.Title`). */
    Title: string;
    /** Scheduled or actual meeting start timestamp. */
    StartedAt: Date;
    /** Optional end timestamp (must be >= `StartedAt`). */
    EndedAt?: Date | null;
    /** Optional meeting summary, agenda highlight, or published notes excerpt. */
    Description?: string | null;
    /**
     * When true, allows `Description` to replace an existing non-empty `Activity.Description`
     * during enrichment. Defaults to `false` (fills only when empty so calendar/manual notes are
     * never silently overwritten).
     */
    OverwriteDescription?: boolean;
    /** Optional room, address, or conference join label. */
    Location?: string | null;
    /** Activity status (defaults to `'Completed'` when `EndedAt` is in the past, else `'Scheduled'`). */
    Status?: ActivityStatusValue;
    /** Activity direction (default `'Internal'`). */
    Direction?: ActivityDirection;
    /** Activity visibility (default `'Internal'`). */
    Visibility?: ActivityVisibilityValue;
    /** Source system identifier paired with `SourceRecordID` (default `'MeetingProjection'`). */
    SourceSystem?: string;
    /** Optional source record UUID; paired with `SourceSystem` as fallback idempotency key and link target. */
    SourceRecordID?: string | null;
    /** Optional entity name of the source meeting record to attach as a `'Regarding'` `ActivityLink`. */
    SourceEntityName?: string | null;
    /** RFC 5545 iCalendar UID used for cross-mailbox and cross-app deduplication. */
    ICalUID?: string | null;
    /** Optional recurring series identifier (stored in `Activity.ExternalThreadID`). */
    ExternalThreadID?: string | null;
    /** Participants to link on the timeline activity. */
    Participants?: MeetingTimelineParticipant[];
    /** Additional entity or identity links (e.g. related organizations, deals, spaces). */
    AdditionalLinks?: ActivityLinkSpec[];
    /** Optional structured JSON metadata merged non-destructively into `Activity.Details`. */
    Details?: Record<string, unknown> | null;
    /**
     * When true (default), enriches an existing Activity matched by `ICalUID`, `(SourceSystem, ExternalID)`,
     * or `SourceEntityName + SourceRecordID` link with any missing links and non-destructive updates.
     */
    EnrichExisting?: boolean;
}

export interface ProjectMeetingToActivityResult {
    Success: boolean;
    ActivityID: string | null;
    Action: 'Created' | 'Merged' | 'AlreadyPresent' | 'Failed';
    MatchedBy: 'ICalUID' | 'ExternalID' | 'SourceLink' | null;
    LinksAdded: number;
    Activity: mjBizAppsCommonActivityEntity | null;
    Issues: string[];
}

interface ExistingLinkRow {
    Role: string | null;
    EntityID: string | null;
    RecordID: string | null;
    IdentityKind: string | null;
    IdentityValue: string | null;
    Sequence: number | null;
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
    return value !== null && typeof value === 'object' && !Array.isArray(value);
}

function normalizeSourceRecordKey(sourceRecordID: string | null | undefined): string | null {
    const trimmed = sourceRecordID?.trim();
    if (!trimmed) return null;
    const uuidPattern = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
    return uuidPattern.test(trimmed) ? NormalizeUUID(trimmed) : trimmed;
}

function buildPlannedLinks(input: ProjectMeetingToActivityInput): { Links: ActivityLinkSpec[]; Skipped: string[] } {
    const rawLinks: ActivityLinkSpec[] = [];
    const skipped: string[] = [];

    if (input.SourceEntityName?.trim() && input.SourceRecordID?.trim()) {
        rawLinks.push({
            Role: 'Regarding',
            EntityName: input.SourceEntityName.trim(),
            RecordID: input.SourceRecordID.trim(),
        });
    }

    for (const participant of input.Participants ?? []) {
        const role = participant.Role ?? 'Attendee';
        const personID = participant.PersonID?.trim() || null;
        const orgID = participant.OrganizationID?.trim() || null;
        const email = participant.Email?.trim().toLowerCase() || null;

        if (personID) {
            rawLinks.push({
                Role: role,
                EntityName: ACTIVITY_SYNC_ENTITIES.People,
                RecordID: personID,
            });
        } else if (email) {
            if (email.length > IDENTITY_VALUE_MAX_LENGTH) {
                skipped.push(
                    `participant email (role ${role}) exceeds ${IDENTITY_VALUE_MAX_LENGTH} characters and was skipped.`,
                );
            } else {
                rawLinks.push({
                    Role: role,
                    IdentityKind: 'Email',
                    IdentityValue: email,
                });
            }
        }

        if (orgID) {
            rawLinks.push({
                Role: 'Regarding',
                EntityName: ACTIVITY_SYNC_ENTITIES.Organizations,
                RecordID: orgID,
            });
        }
    }

    for (const extra of input.AdditionalLinks ?? []) {
        rawLinks.push(extra);
    }

    // Include Role in deduplication key to match DB uniqueness semantics on ActivityLink.
    const seen = new Set<string>();
    const deduped: ActivityLinkSpec[] = [];
    for (const link of rawLinks) {
        const key = link.RecordID
            ? `r:${link.Role}:${link.EntityName}:${NormalizeUUID(link.RecordID)}`
            : `i:${link.Role}:${link.IdentityKind}:${(link.IdentityValue ?? '').toLowerCase()}`;
        if (seen.has(key)) continue;
        seen.add(key);
        deduped.push(link);
    }

    return { Links: deduped, Skipped: skipped };
}

/**
 * Non-destructive deep merge of JSON objects: fills missing keys recursively without ever
 * overwriting existing scalar values, existing nested keys, or non-object JSON payloads.
 */
function deepFillMissing(
    target: Record<string, unknown>,
    incoming: Record<string, unknown>,
): { Changed: boolean; Result: Record<string, unknown> } {
    let changed = false;
    const out: Record<string, unknown> = { ...target };
    for (const [key, value] of Object.entries(incoming)) {
        if (value === undefined) continue;
        const existing = out[key];
        if (existing === undefined || (existing === null && value !== null)) {
            out[key] = value;
            changed = true;
        } else if (isPlainObject(existing) && isPlainObject(value)) {
            const nested = deepFillMissing(existing, value);
            if (nested.Changed) {
                out[key] = nested.Result;
                changed = true;
            }
        }
        // Existing non-null conflicting scalar/array value is preserved verbatim.
    }
    return { Changed: changed, Result: out };
}

/**
 * Append/deduplicate source projection provenance into `SourceProjections` array so multiple
 * downstream source aliases merged onto the same Activity are all preserved for later fallback
 * correlation (M3) without overwriting the original `SourceProjection` object.
 */
function mergeSourceProjectionAliases(
    existingTarget: Record<string, unknown>,
    incoming: Record<string, unknown>,
): { Changed: boolean; Result: Record<string, unknown> } {
    const incomingProj = isPlainObject(incoming['SourceProjection']) ? incoming['SourceProjection'] : null;
    const baseMerge = deepFillMissing(existingTarget, incoming);
    if (!incomingProj) return baseMerge;

    const existingList = Array.isArray(baseMerge.Result['SourceProjections'])
        ? [...(baseMerge.Result['SourceProjections'] as unknown[])]
        : [];
    const existingPrimary = isPlainObject(existingTarget['SourceProjection']) ? existingTarget['SourceProjection'] : null;

    const keyOf = (entry: Record<string, unknown>): string => {
        const sys = typeof entry['SourceSystem'] === 'string' ? entry['SourceSystem'].trim().toLowerCase() : '';
        const rec = typeof entry['SourceRecordID'] === 'string' ? normalizeSourceRecordKey(entry['SourceRecordID']) ?? '' : '';
        return `${sys}|${rec}`;
    };

    const seenKeys = new Set<string>();
    const normalizedList: Record<string, unknown>[] = [];
    const addIfNew = (candidate: unknown): boolean => {
        if (!isPlainObject(candidate)) return false;
        const k = keyOf(candidate);
        if (!k || k === '|' || seenKeys.has(k)) return false;
        seenKeys.add(k);
        normalizedList.push(candidate);
        return true;
    };

    for (const item of existingList) addIfNew(item);
    if (existingPrimary) addIfNew(existingPrimary);
    const addedIncoming = addIfNew(incomingProj);

    const listChanged = addedIncoming || existingList.length !== normalizedList.length;
    if (!listChanged) return baseMerge;

    return {
        Changed: true,
        Result: {
            ...baseMerge.Result,
            SourceProjections: normalizedList,
        },
    };
}

export function MergeProjectionDetailsNonDestructively(
    existingJson: string | null | undefined,
    incoming: Record<string, unknown> | null | undefined,
): { Changed: boolean; Value: string | null } {
    if (!incoming || Object.keys(incoming).length === 0) {
        return { Changed: false, Value: existingJson ?? null };
    }
    if (!existingJson?.trim()) {
        return { Changed: true, Value: JSON.stringify(incoming) };
    }
    let parsed: unknown;
    try {
        parsed = JSON.parse(existingJson);
    } catch {
        // Non-JSON text in Details: never overwrite or discard it.
        return { Changed: false, Value: existingJson };
    }
    if (!isPlainObject(parsed)) {
        // Valid non-object JSON (array/string/number/boolean): never overwrite or discard it.
        return { Changed: false, Value: existingJson };
    }
    const merged = mergeSourceProjectionAliases(parsed, incoming);
    return {
        Changed: merged.Changed,
        Value: merged.Changed ? JSON.stringify(merged.Result) : existingJson,
    };
}

function resolveEntityID(provider: IMetadataProvider, entityName: string): string | null {
    return (
        provider.EntityByName?.(entityName)?.ID ??
        provider.Entities?.find((e) => e.Name === entityName)?.ID ??
        null
    );
}

/**
 * Resolve the `Meeting` ActivityType ID via `CommonEngine` taxonomy cache when loaded (M4),
 * falling back to `RunView.FromMetadataProvider` only when the engine is not initialized
 * (e.g. isolated provider tests).
 */
function getCachedMeetingTypeIDForProvider(provider: IMetadataProvider, contextUser: UserInfo): string | null {
    const engine = CommonEngine.Instance;
    if (engine && typeof engine.IsConfiguredFor === 'function' && engine.IsConfiguredFor(provider, contextUser)) {
        return engine.GetActivityTypeByCode('Meeting')?.ID ?? null;
    }
    return null;
}

async function resolveMeetingActivityTypeID(
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<{ Failed: false; ID: string | null } | { Failed: true; Error: string }> {
    const cached = getCachedMeetingTypeIDForProvider(provider, contextUser);
    if (cached) {
        return { Failed: false, ID: cached };
    }
    const rv = RunView.FromMetadataProvider(provider);
    const res = await rv.RunView<{ ID: string }>(
        {
            EntityName: ACTIVITY_SYNC_ENTITIES.ActivityTypes,
            ExtraFilter: `Code = '${EscapeText('Meeting')}'`,
            Fields: ['ID'],
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!res?.Success) {
        return { Failed: true, Error: res?.ErrorMessage || 'Failed to resolve Meeting ActivityType.' };
    }
    return { Failed: false, ID: res.Results?.[0]?.ID ?? null };
}

function activityHasSourceProjectionMatch(
    detailsJson: string | null | undefined,
    normalizedRecordID: string,
): boolean {
    if (!detailsJson?.trim()) return false;
    try {
        const parsed: unknown = JSON.parse(detailsJson);
        if (!isPlainObject(parsed)) return false;
        const candidates: unknown[] = [];
        if (isPlainObject(parsed['SourceProjection'])) {
            candidates.push(parsed['SourceProjection']);
        }
        if (Array.isArray(parsed['SourceProjections'])) {
            candidates.push(...parsed['SourceProjections']);
        }
        for (const entry of candidates) {
            if (!isPlainObject(entry)) continue;
            const projRec =
                typeof entry['SourceRecordID'] === 'string' ? normalizeSourceRecordKey(entry['SourceRecordID']) : null;
            if (projRec === normalizedRecordID) { // uuid-compare-ok: normalized UUID string
                return true;
            }
        }
    } catch {
        // Ignore non-JSON Details
    }
    return false;
}

type SourceLinkLookupOutcome =
    | { Failed: false; ActivityID: string | null }
    | { Failed: true; Error: string };

/**
 * Verified fallback identity lookup (H6 + M3 + M4 + M6): locates an existing Meeting Activity
 * linked as `'Regarding'` to `(SourceEntityName, SourceRecordID)` ONLY when the Activity has
 * `ActivityType = 'Meeting'` AND carries matching `SourceProjection` / `SourceProjections`
 * provenance in `Details` (never matching unrelated Email/Call Activities). Does not truncate
 * candidate links with an arbitrary cap (M3), uses `CommonEngine` taxonomy cache when loaded (M4),
 * and propagates read failures loudly.
 */
function detailsCannotStoreProjection(detailsJson: string | null | undefined): boolean {
    if (!detailsJson?.trim()) return false;
    try {
        const parsed: unknown = JSON.parse(detailsJson);
        return !isPlainObject(parsed);
    } catch {
        return true;
    }
}

async function findVerifiedMeetingActivityBySourceLink(
    sourceEntityName: string | null | undefined,
    sourceRecordID: string | null | undefined,
    sourceSystem: string | null,
    expectedStartedAt: Date,
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<SourceLinkLookupOutcome> {
    if (!sourceEntityName?.trim() || !sourceRecordID?.trim()) return { Failed: false, ActivityID: null };
    const entityID = resolveEntityID(provider, sourceEntityName.trim());
    if (!entityID) return { Failed: false, ActivityID: null };
    const recordUUID = RequireUUID(sourceRecordID.trim(), 'SourceRecordID');
    const entityUUID = RequireUUID(entityID, 'SourceEntityID');
    const normalizedRecordID = normalizeSourceRecordKey(sourceRecordID)!;

    const rv = RunView.FromMetadataProvider(provider);
    const cachedMeetingTypeID = getCachedMeetingTypeIDForProvider(provider, contextUser);

    let linksRes;
    let meetingTypeID: string | null = cachedMeetingTypeID;

    if (cachedMeetingTypeID) {
        linksRes = await rv.RunView<{ ActivityID: string }>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                ExtraFilter: `EntityID = '${entityUUID}' AND RecordID = '${recordUUID}' AND Role = 'Regarding'`,
                Fields: ['ActivityID'],
                OrderBy: '__mj_CreatedAt DESC, ID DESC',
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
    } else {
        const [lRes, typeRes] = await rv.RunViews(
            [
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                    ExtraFilter: `EntityID = '${entityUUID}' AND RecordID = '${recordUUID}' AND Role = 'Regarding'`,
                    Fields: ['ActivityID'],
                    OrderBy: '__mj_CreatedAt DESC, ID DESC',
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.ActivityTypes,
                    ExtraFilter: `Code = '${EscapeText('Meeting')}'`,
                    Fields: ['ID'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
            ],
            contextUser,
        );
        linksRes = lRes;
        if (!typeRes?.Success) {
            return { Failed: true, Error: typeRes?.ErrorMessage || 'Failed to resolve Meeting ActivityType.' };
        }
        meetingTypeID = (typeRes.Results as Array<{ ID: string }> | undefined)?.[0]?.ID ?? null;
    }

    if (!linksRes?.Success) {
        return { Failed: true, Error: linksRes?.ErrorMessage || 'Failed to look up ActivityLinks by source record.' };
    }

    const candidateIDs = [
        ...new Set(
            ((linksRes.Results as Array<{ ActivityID: string }> | undefined) ?? [])
                .map((r) => r.ActivityID)
                .filter(Boolean),
        ),
    ];
    if (!meetingTypeID || candidateIDs.length === 0) {
        return { Failed: false, ActivityID: null };
    }

    const actsRes = await rv.RunView<{
        ID: string;
        ActivityTypeID: string;
        SourceSystem: string | null;
        ExternalID: string | null;
        Details: string | null;
        StartedAt?: Date | string | null;
    }>(
        {
            EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
            ExtraFilter:
                `ID IN (${UuidInList(candidateIDs, 'ActivityID')}) ` +
                `AND ActivityTypeID = '${RequireUUID(meetingTypeID, 'MeetingActivityTypeID')}' ` +
                `AND (ExternalID IS NULL OR ExternalID NOT LIKE '${WITHDRAWN_PREFIX}%')`,
            Fields: ['ID', 'ActivityTypeID', 'SourceSystem', 'ExternalID', 'Details', 'StartedAt'],
            OrderBy: '__mj_CreatedAt ASC, ID ASC',
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!actsRes?.Success) {
        return { Failed: true, Error: actsRes?.ErrorMessage || 'Failed to verify candidate Meeting Activities.' };
    }

    const candidates = actsRes.Results ?? [];
    // H5: Resolve exact source matches across ALL candidates BEFORE considering fallback heuristics
    // so an older unrelated Meeting with non-object Details can never beat a later exact source match.
    for (const act of candidates) {
        if (sourceSystem && act.SourceSystem === sourceSystem && act.ExternalID === ExternalKey(normalizedRecordID)) { // uuid-compare-ok: external string keys
            return { Failed: false, ActivityID: act.ID };
        }
    }
    for (const act of candidates) {
        if (activityHasSourceProjectionMatch(act.Details, normalizedRecordID)) {
            return { Failed: false, ActivityID: act.ID };
        }
    }
    for (const act of candidates) {
        // M3: Only when NO exact source-key or SourceProjection match exists, correlate a Meeting
        // whose non-object/non-JSON Details could not store SourceProjection via Regarding + StartedAt ± 60s.
        if (detailsCannotStoreProjection(act.Details) && act.StartedAt) {
            const actStartMs = act.StartedAt instanceof Date ? act.StartedAt.getTime() : Date.parse(act.StartedAt);
            if (!Number.isNaN(actStartMs) && Math.abs(actStartMs - expectedStartedAt.getTime()) <= ICAL_OCCURRENCE_TOLERANCE_MS) {
                return { Failed: false, ActivityID: act.ID };
            }
        }
    }
    return { Failed: false, ActivityID: null };
}

/**
 * Project a structured meeting onto `MJ_BizApps_Common: Activities` (`ActivityType = 'Meeting'`)
 * with deterministic `ICalUID` deduplication and optional non-destructive enrichment of an existing
 * calendar-synced Activity.
 */
export async function ProjectMeetingToActivityTimeline(
    input: ProjectMeetingToActivityInput,
    provider: IMetadataProvider,
    contextUser: UserInfo,
    writer: ActivityWriter = new ActivityWriter(),
): Promise<ProjectMeetingToActivityResult> {
    const issues: string[] = [];

    if (!input.Title?.trim()) {
        return {
            Success: false,
            ActivityID: null,
            Action: 'Failed',
            MatchedBy: null,
            LinksAdded: 0,
            Activity: null,
            Issues: ['Title is required to project a meeting to the activity timeline.'],
        };
    }

    if (!(input.StartedAt instanceof Date) || Number.isNaN(input.StartedAt.getTime())) {
        return {
            Success: false,
            ActivityID: null,
            Action: 'Failed',
            MatchedBy: null,
            LinksAdded: 0,
            Activity: null,
            Issues: ['StartedAt must be a valid Date.'],
        };
    }

    if (input.EndedAt instanceof Date && input.EndedAt.getTime() < input.StartedAt.getTime()) {
        return {
            Success: false,
            ActivityID: null,
            Action: 'Failed',
            MatchedBy: null,
            LinksAdded: 0,
            Activity: null,
            Issues: ['EndedAt must be on or after StartedAt.'],
        };
    }

    const planned = buildPlannedLinks(input);
    issues.push(...planned.Skipped);

    const normalizedSourceRecordID = normalizeSourceRecordKey(input.SourceRecordID);
    const hasSourceRecord = Boolean(normalizedSourceRecordID);
    const sourceSystem = hasSourceRecord
        ? (input.SourceSystem?.trim() || DEFAULT_MEETING_PROJECTION_SOURCE_SYSTEM)
        : null;
    const externalID = hasSourceRecord ? ExternalKey(normalizedSourceRecordID!) : null;
    const keyedICalUID = ICalUIDKey(input.ICalUID);
    const defaultStatus: ActivityStatusValue =
        input.Status ??
        (input.EndedAt && input.EndedAt.getTime() <= Date.now() ? 'Completed' : 'Scheduled');

    // Attach source projection provenance into Details so cross-source merges retain source alias metadata.
    const enrichedIncomingDetails: Record<string, unknown> | null =
        input.Details || (sourceSystem && normalizedSourceRecordID) || input.ICalUID?.trim()
            ? {
                  ...(input.Details ?? {}),
                  ...(input.ICalUID?.trim() ? { iCalUId: input.ICalUID.trim() } : {}),
                  ...(sourceSystem && normalizedSourceRecordID
                      ? {
                            SourceProjection: {
                                SourceSystem: sourceSystem,
                                SourceRecordID: normalizedSourceRecordID,
                                SourceEntityName: input.SourceEntityName?.trim() || null,
                            },
                        }
                      : {}),
              }
            : null;

    // H4: When ICalUID is absent and a source key is provided, check for a global exact
    // (SourceSystem, ExternalID) Meeting Activity FIRST before running linked-candidate fallback,
    // so an exact source-key Activity created without SourceEntityName never loses to an unrelated
    // linked Meeting with non-object Details.
    if (!keyedICalUID && hasSourceRecord && sourceSystem && externalID && IsDatabaseProvider(provider)) {
        const meetingType = await resolveMeetingActivityTypeID(provider, contextUser);
        if (meetingType.Failed) {
            return {
                Success: false,
                ActivityID: null,
                Action: 'Failed',
                MatchedBy: null,
                LinksAdded: 0,
                Activity: null,
                Issues: [...issues, meetingType.Error],
            };
        }
        if (meetingType.ID) {
            const platform = (provider as { PlatformKey?: string }).PlatformKey?.toLowerCase();
            const lit = (v: string) => (platform === 'sqlserver' ? `N'${EscapeText(v)}'` : `'${EscapeText(v)}'`);
            const exactRes = await RunView.FromMetadataProvider(provider).RunView<{ ID: string }>(
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                    ExtraFilter:
                        `SourceSystem = ${lit(sourceSystem)} ` +
                        `AND ExternalID = ${lit(externalID)} ` +
                        `AND ActivityTypeID = '${RequireUUID(meetingType.ID, 'MeetingActivityTypeID')}'`,
                    Fields: ['ID'],
                    MaxRows: 1,
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                contextUser,
            );
            if (!exactRes?.Success) {
                return {
                    Success: false,
                    ActivityID: null,
                    Action: 'Failed',
                    MatchedBy: null,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [...issues, exactRes?.ErrorMessage || 'Failed checking exact SourceSystem+ExternalID match.'],
                };
            }
            const exactMatchID = exactRes.Results?.[0]?.ID ?? null;
            if (exactMatchID) {
                if (input.EnrichExisting === false) {
                    return {
                        Success: true,
                        ActivityID: exactMatchID,
                        Action: 'AlreadyPresent',
                        MatchedBy: 'ExternalID',
                        LinksAdded: 0,
                        Activity: null,
                        Issues: issues,
                    };
                }
                return enrichExistingActivity(
                    exactMatchID,
                    'ExternalID',
                    input,
                    keyedICalUID,
                    defaultStatus,
                    planned.Links,
                    enrichedIncomingDetails,
                    provider,
                    contextUser,
                    issues,
                );
            }
        }
    }

    // Fallback identity retention (H6 + M6 + M8): when ICalUID is absent and no exact source key
    // matched globally, verify whether a previously merged Meeting Activity already carries a
    // 'Regarding' link + SourceProjection provenance for this (SourceEntityName, SourceRecordID).
    if (!keyedICalUID && hasSourceRecord && input.SourceEntityName?.trim() && IsDatabaseProvider(provider)) {
        const linked = await findVerifiedMeetingActivityBySourceLink(
            input.SourceEntityName,
            input.SourceRecordID,
            sourceSystem,
            input.StartedAt,
            provider,
            contextUser,
        );
        if (linked.Failed) {
            return {
                Success: false,
                ActivityID: null,
                Action: 'Failed',
                MatchedBy: null,
                LinksAdded: 0,
                Activity: null,
                Issues: [...issues, linked.Error],
            };
        }
        if (linked.ActivityID) {
            if (input.EnrichExisting === false) {
                return {
                    Success: true,
                    ActivityID: linked.ActivityID,
                    Action: 'AlreadyPresent',
                    MatchedBy: 'SourceLink',
                    LinksAdded: 0,
                    Activity: null,
                    Issues: issues,
                };
            }
            return enrichExistingActivity(
                linked.ActivityID,
                'SourceLink',
                input,
                keyedICalUID,
                defaultStatus,
                planned.Links,
                enrichedIncomingDetails,
                provider,
                contextUser,
                issues,
            );
        }
    }

    const written = await writer.WriteManual(
        {
            TypeCode: 'Meeting',
            Title: input.Title.trim(),
            StartedAt: input.StartedAt,
            EndedAt: input.EndedAt ?? null,
            Description: input.Description ?? null,
            Direction: input.Direction ?? 'Internal',
            Status: defaultStatus,
            Visibility: input.Visibility ?? 'Internal',
            Source: 'System',
            Location: input.Location ?? null,
            Details: enrichedIncomingDetails,
            SourceSystem: sourceSystem,
            ExternalID: externalID,
            ExternalThreadID: input.ExternalThreadID ?? null,
            ICalUID: keyedICalUID,
            AllowMultiRoleLinks: true,
            // H6: Defer ICalUID backfill until inside enrichExistingActivity's locked transaction
            // AFTER ActivityType, withdrawal, and visibility validation pass.
            SkipICalBackfill: true,
            Links: planned.Links,
        },
        provider,
        contextUser,
    );

    issues.push(...written.Issues);

    if (!written.Success || !written.ActivityID) {
        return {
            Success: false,
            ActivityID: null,
            Action: 'Failed',
            MatchedBy: null,
            LinksAdded: 0,
            Activity: null,
            Issues: issues,
        };
    }

    if (!written.AlreadyPresent) {
        return {
            Success: true,
            ActivityID: written.ActivityID,
            Action: 'Created',
            MatchedBy: null,
            LinksAdded: written.Links.length,
            Activity: written.Activity,
            Issues: issues,
        };
    }

    const matchedBy = written.DedupeMatch ?? (keyedICalUID ? 'ICalUID' : 'ExternalID');
    if (input.EnrichExisting === false || !IsDatabaseProvider(provider)) {
        return {
            Success: true,
            ActivityID: written.ActivityID,
            Action: 'AlreadyPresent',
            MatchedBy: matchedBy,
            LinksAdded: 0,
            Activity: written.Activity,
            Issues: issues,
        };
    }

    return enrichExistingActivity(
        written.ActivityID,
        matchedBy,
        input,
        keyedICalUID,
        defaultStatus,
        planned.Links,
        enrichedIncomingDetails,
        provider,
        contextUser,
        issues,
    );
}

async function enrichExistingActivity(
    activityID: string,
    matchedBy: 'ICalUID' | 'ExternalID' | 'SourceLink',
    input: ProjectMeetingToActivityInput,
    keyedICalUID: string | null,
    targetStatus: ActivityStatusValue,
    plannedLinks: readonly ActivityLinkSpec[],
    incomingDetails: Record<string, unknown> | null,
    provider: DatabaseProviderBase,
    contextUser: UserInfo,
    issues: string[],
): Promise<ProjectMeetingToActivityResult> {
    const normalizedActivityID = RequireUUID(activityID, 'ActivityID');
    return WithActivityKeyLock(`activity:${NormalizeUUID(normalizedActivityID)}`, async () => {
        const scope = await provider.BeginEntityTransaction();
        try {
            // Acquire verified database row-level lock before loading/mutating so cross-process
            // withdrawal and enrichment serialize cleanly at the database layer (H4/M1).
            const locked = await AcquireActivityRowLock(provider, normalizedActivityID, contextUser);
            if (!locked) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [
                        ...issues,
                        `Matched Activity ${activityID} could not be locked for enrichment (missing or inaccessible).`,
                    ],
                };
            }

            const activity = await provider.GetEntityObject<mjBizAppsCommonActivityEntity>(
                ACTIVITY_SYNC_ENTITIES.Activities,
                contextUser,
            );
            if (!(await activity.Load(activityID))) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [
                        ...issues,
                        `Matched Activity ${activityID} could not be loaded for enrichment under the current user's permissions.`,
                    ],
                };
            }

            // H7: Verify the matched Activity is a Meeting before performing any backfill or enrichment.
            const meetingTypeOutcome = await resolveMeetingActivityTypeID(provider, contextUser);
            if (meetingTypeOutcome.Failed) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [...issues, meetingTypeOutcome.Error],
                };
            }
            if (
                meetingTypeOutcome.ID &&
                activity.ActivityTypeID &&
                !UUIDsEqual(activity.ActivityTypeID, meetingTypeOutcome.ID)
            ) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [
                        ...issues,
                        `Matched Activity ${activityID} is not of ActivityType 'Meeting'; refusing to enrich a non-Meeting activity.`,
                    ],
                };
            }

            // Revalidate withdrawal status inside the locked transaction so enrichment NEVER
            // restores content, ICalUID, or participant links onto a withdrawn Activity (H2/H4).
            if (typeof activity.ExternalID === 'string' && activity.ExternalID.startsWith(WITHDRAWN_PREFIX)) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [
                        ...issues,
                        `Activity ${activityID} has been withdrawn by the mailbox owner and cannot be enriched.`,
                    ],
                };
            }

            // Visibility guard (H5): never write Private meeting content onto an Internal Activity.
            const incomingVisibility = input.Visibility ?? 'Internal';
            if (incomingVisibility === 'Private' && activity.Visibility !== 'Private') {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [
                        ...issues,
                        `Refusing to merge Private meeting content into Internal Activity ${activityID} to prevent unintended disclosure.`,
                    ],
                };
            }

            let activityChanged = false;
            if (keyedICalUID && !activity.ICalUID) {
                activity.ICalUID = keyedICalUID;
                activityChanged = true;
            }
            const trimmedDesc = input.Description?.trim() || null;
            if (
                trimmedDesc &&
                (!activity.Description?.trim() ||
                    (input.OverwriteDescription === true && activity.Description.trim() !== trimmedDesc))
            ) {
                activity.Description = trimmedDesc;
                activityChanged = true;
            }
            if (input.Location?.trim() && !activity.Location) {
                activity.Location = FitToWidth(input.Location.trim(), ACTIVITY_LOCATION_MAX_LENGTH);
                activityChanged = true;
            }
            if (input.EndedAt && !activity.EndedAt) {
                activity.EndedAt = input.EndedAt;
                activityChanged = true;
            }
            if (
                (targetStatus === 'Completed' || targetStatus === 'Cancelled') &&
                (activity.Status === 'Scheduled' || activity.Status === 'Logged')
            ) {
                activity.Status = targetStatus;
                activityChanged = true;
            }
            const mergedDetails = MergeProjectionDetailsNonDestructively(activity.Details, incomingDetails);
            if (mergedDetails.Changed) {
                activity.Details = mergedDetails.Value;
                activityChanged = true;
            }

            if (activityChanged && !(await activity.Save())) {
                await scope.Rollback();
                const why = activity.LatestResult?.CompleteMessage ?? 'Activity enrichment Save failed.';
                LogError(`ProjectMeetingToActivityTimeline: failed to enrich Activity ${activityID}: ${why}`);
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [...issues, why],
                };
            }

            const existingLinksRes = await RunView.FromMetadataProvider(provider).RunView<ExistingLinkRow>(
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                    ExtraFilter: `ActivityID = '${normalizedActivityID}'`,
                    Fields: ['Role', 'EntityID', 'RecordID', 'IdentityKind', 'IdentityValue', 'Sequence'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                contextUser,
            );
            if (!existingLinksRes.Success) {
                await scope.Rollback();
                return {
                    Success: false,
                    ActivityID: activityID,
                    Action: 'Failed',
                    MatchedBy: matchedBy,
                    LinksAdded: 0,
                    Activity: null,
                    Issues: [...issues, existingLinksRes.ErrorMessage || 'Failed to read existing ActivityLinks.'],
                };
            }

            const existingRows = existingLinksRes.Results ?? [];
            const existingKeys = new Set<string>();
            let maxSequence = 0;
            for (const row of existingRows) {
                if (typeof row.Sequence === 'number' && row.Sequence > maxSequence) {
                    maxSequence = row.Sequence;
                }
                const role = row.Role ?? '';
                if (row.EntityID && row.RecordID) {
                    existingKeys.add(`r:${role}:${NormalizeUUID(row.EntityID)}:${NormalizeUUID(row.RecordID)}`);
                } else if (row.IdentityKind && row.IdentityValue) {
                    existingKeys.add(`i:${role}:${row.IdentityKind}:${row.IdentityValue.toLowerCase()}`);
                }
            }

            let linksAdded = 0;
            for (const link of plannedLinks) {
                if (link.RecordID && link.EntityName) {
                    RequireUUID(link.RecordID, `ActivityLink.RecordID (role ${link.Role})`);
                    const entityID = resolveEntityID(provider, link.EntityName);
                    if (!entityID) {
                        issues.push(`Entity "${link.EntityName}" is not in metadata; link skipped.`);
                        continue;
                    }
                    const key = `r:${link.Role}:${NormalizeUUID(entityID)}:${NormalizeUUID(link.RecordID)}`;
                    if (existingKeys.has(key)) continue;

                    const row = await provider.GetEntityObject<mjBizAppsCommonActivityLinkEntity>(
                        ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                        contextUser,
                    );
                    row.NewRecord();
                    row.ActivityID = activityID;
                    row.Role = link.Role;
                    row.Sequence = ++maxSequence;
                    row.EntityID = entityID;
                    row.RecordID = link.RecordID;
                    if (!(await row.Save())) {
                        await scope.Rollback();
                        const why = row.LatestResult?.CompleteMessage ?? 'ActivityLink.Save failed during enrichment.';
                        return {
                            Success: false,
                            ActivityID: activityID,
                            Action: 'Failed',
                            MatchedBy: matchedBy,
                            LinksAdded: 0,
                            Activity: null,
                            Issues: [...issues, why],
                        };
                    }
                    existingKeys.add(key);
                    linksAdded++;
                } else if (link.IdentityKind && link.IdentityValue) {
                    const key = `i:${link.Role}:${link.IdentityKind}:${link.IdentityValue.toLowerCase()}`;
                    if (existingKeys.has(key)) continue;

                    const row = await provider.GetEntityObject<mjBizAppsCommonActivityLinkEntity>(
                        ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                        contextUser,
                    );
                    row.NewRecord();
                    row.ActivityID = activityID;
                    row.Role = link.Role;
                    row.Sequence = ++maxSequence;
                    row.IdentityKind = link.IdentityKind;
                    row.IdentityValue = link.IdentityValue;
                    if (!(await row.Save())) {
                        await scope.Rollback();
                        const why = row.LatestResult?.CompleteMessage ?? 'ActivityLink.Save failed during enrichment.';
                        return {
                            Success: false,
                            ActivityID: activityID,
                            Action: 'Failed',
                            MatchedBy: matchedBy,
                            LinksAdded: 0,
                            Activity: null,
                            Issues: [...issues, why],
                        };
                    }
                    existingKeys.add(key);
                    linksAdded++;
                }
            }

            await scope.Commit();
            return {
                Success: true,
                ActivityID: activityID,
                Action: activityChanged || linksAdded > 0 ? 'Merged' : 'AlreadyPresent',
                MatchedBy: matchedBy,
                LinksAdded: linksAdded,
                Activity: activity,
                Issues: issues,
            };
        } catch (err) {
            try {
                await scope.Rollback();
            } catch (rollbackErr) {
                LogError(`ProjectMeetingToActivityTimeline rollback failed: ${rollbackErr}`);
            }
            return {
                Success: false,
                ActivityID: activityID,
                Action: 'Failed',
                MatchedBy: matchedBy,
                LinksAdded: 0,
                Activity: null,
                Issues: [...issues, err instanceof Error ? err.message : String(err)],
            };
        }
    });
}

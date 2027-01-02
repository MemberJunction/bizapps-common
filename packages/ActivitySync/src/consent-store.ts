/**
 * @fileoverview Where a Tagged connection's consent lives, and the one write it makes.
 *
 * CONSENT BELONGS TO A CONNECTION, NOT TO AN ACTIVITY ROW. One email in two ADs' mailboxes is one
 * Activity (it is keyed on the RFC Message-ID), but each mailbox owner consents separately. So consent
 * is read from the RUN DETAILS of this connection's own runs — `DecidedByStage = 'Consent'`, decision
 * `Included` or `Duplicate` — never from `Activity.ActivitySyncConnectionID`, which names only whichever
 * connection happened to write the row first.
 *
 * Every read is for ONE SURFACE (mail or calendar, by Activity type code), so the mail pass never treats a
 * meeting's iCalUId as a Message-ID and the calendar pass never counts tagged emails as missing.
 *
 * The interface is what `ConsentIntake` depends on; `DatabaseConsentStore` is the SQL behind it.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import { RunView, type IMetadataProvider, type UserInfo } from '@memberjunction/core';
import { NormalizeUUID, UUIDMap } from '@memberjunction/global';
import { SaveActivityWithdrawal } from '@mj-biz-apps/common-entities/dist/activity-withdrawal-save.js';
import type { mjBizAppsCommonActivityEntity, mjBizAppsCommonActivityLinkEntity } from '@mj-biz-apps/common-entities';

import { AcquireActivityRowLock, WithActivityKeyLock } from './activity-lock.js';
import { FitToWidth } from './column-width.js';
import { WITHDRAWN_PREFIX, WITHDRAWN_TITLE } from './consent.js';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { ExternalKey, ICalUIDKey, IsHashedExternalKey } from './external-key.js';
import { EscapeText, RequireUUID, UuidInList } from './sql.js';
import type { ActivityLinkRole } from './types.js';
import { ICAL_OCCURRENCE_TOLERANCE_MS, IsDatabaseProvider } from './writer.js';

/** One activity this connection consented to, with the reason of its LATEST consent decision. */
export interface ConsentRecord {
    ActivityID: string;
    ExternalID: string;
    ExternalThreadID: string | null;
    /** The stored Graph payload (`Activity.Details`), for the participants of a prior message. */
    Details: string | null;
    /** e.g. `Tagged "CRM" by the mailbox owner`, `Proven reply to <id>`. */
    Reason: string;
    /** When this connection last consented to it. Withdrawal windows on this, not on the message's date. */
    ConsentedAt: Date;
    /** The occurrence or item start timestamp (`ActivitySyncRunDetail.OccurredAt` or `Activity.StartedAt`). */
    OccurredAt?: Date | null;
    /** Canonical lowercase RFC 5545 iCalendar UID (or hash-keyed form) when present on the calendar activity/detail (H2). */
    ICalUID?: string | null;
}

export interface ConsentQuery {
    ConnectionID: string;
    /** `Email` or `Meeting`: the surface being run. */
    TypeCode: string;
    /** Only these activities (by ExternalID). */
    ExternalIDs?: readonly string[];
    /** Optional pre-upgrade legacy bare-UID ExternalIDs (including hashed >400-char forms) for recurring calendars (H4). */
    LegacyExternalIDs?: readonly string[];
    /** Optional occurrence start timestamps keyed by ExternalID so hashed recurring keys retain ±60s drift matching (H2). */
    OccurredAtByExternalID?: ReadonlyMap<string, Date>;
    /** Optional canonical ICalUID keys keyed by ExternalID so hashed recurring keys correlate cleanly (H2). */
    CanonicalICalUIDByExternalID?: ReadonlyMap<string, string>;
    /** Only consent given at or after this instant. */
    ConsentedSince?: Date;
    /** Newest first, at most this many. */
    MaxRows?: number;
}

export type StoreResult<T> = { Failed: false; Value: T } | { Failed: true; Issue: string };

export interface ConsentStore {
    ConsentedActivities(query: ConsentQuery): Promise<StoreResult<ConsentRecord[]>>;
    /**
     * Which of these messages (by ExternalID) ANOTHER connection still consents to, judged by that
     * connection's LATEST Consent decision, so they must not be withdrawn here.
     */
    ConsentedElsewhere(
        externalIDs: readonly string[],
        connectionID: string,
        occurredAtByExternalID?: ReadonlyMap<string, Date>,
        rawUidByExternalID?: ReadonlyMap<string, string>,
        nonRecurringExternalIDs?: ReadonlySet<string>,
    ): Promise<StoreResult<Set<string>>>;
    /** Purge one activity's content and participant links, keep the row. Returns an issue, or null. */
    Withdraw(activityID: string): Promise<string | null>;
}

/** Common's own links, written from the message's participants. `Regarding`/`LoggedFor` belong to consumers. */
const PARTICIPANT_ROLES: readonly ActivityLinkRole[] = ['Participant', 'From', 'To', 'Cc', 'Bcc', 'Organizer', 'Attendee'];
/**
 * Every Consent-stage decision counts, including the `Excluded` one a mailbox records when its consent
 * ends: a mailbox's LATEST decision about a message says whether it consents now.
 *
 * Linked by ExternalID, not ActivityID: `CK_ActivitySyncRunDetail_ActivityOnlyWhenIncluded` keeps
 * ActivityID off every non-Included detail, so a `Duplicate` (the second mailbox's consent to a shared
 * Activity) can only be tied to its message by ExternalID, which on a Tagged connection is the stable
 * RFC Message-ID / iCalUId the Activity carries too.
 */
// Real decisions only. A dry run writes `WouldInclude` / `WouldExclude` under the same stage; it decided
// nothing, so it must never be the "latest" decision that hides a mailbox's actual consent.
const CONSENT_STAGE = `DecidedByStage = 'Consent' AND Decision IN ('Included', 'Duplicate', 'Excluded')`;
const GRANTING: ReadonlySet<string> = new Set(['Included', 'Duplicate']);

interface DetailRow {
    ExternalID: string;
    ExternalThreadID?: string | null;
    ICalUID?: string | null;
    ActivityID?: string | null;
    ActivitySyncRunID: string;
    Decision: string;
    Reason: string | null;
    OccurredAt?: Date | string | null;
    __mj_CreatedAt: Date | string;
}

/** Platform-aware SQL string literal: uses `N'...'` on SQL Server for full supplementary Unicode parity (M5). */
function sqlStringLiteral(value: string, provider?: IMetadataProvider): string {
    const escaped = EscapeText(value);
    const platform = (provider as { PlatformKey?: string } | undefined)?.PlatformKey?.toLowerCase();
    return platform === 'sqlserver' ? `N'${escaped}'` : `'${escaped}'`;
}

/**
 * M5: Escapes SQL LIKE metacharacters (`\`, `%`, `_`, and `[` on SQL Server) for use with
 * `ESCAPE '\'` so literal calendar UIDs containing `[1]`, `%`, or `_` match reliably on both engines.
 */
function escapeSqlLikePrefix(prefix: string, provider?: IMetadataProvider): string {
    const platform = (provider as { PlatformKey?: string } | undefined)?.PlatformKey?.toLowerCase();
    const isPg = Boolean(platform && platform.includes('postgre'));
    let escaped = prefix.replace(/\\/g, '\\\\').replace(/%/g, '\\%').replace(/_/g, '\\_');
    if (!isPg) {
        escaped = escaped.replace(/\[/g, '\\[');
    }
    return escaped;
}

function sqlLikePredicate(columnExpr: string, literalPrefix: string, suffix: string, provider?: IMetadataProvider): string {
    const pattern = `${escapeSqlLikePrefix(literalPrefix, provider)}${suffix}`;
    return `${columnExpr} LIKE ${sqlStringLiteral(pattern, provider)} ESCAPE '\\'`;
}

interface ActivityRow {
    ID: string;
    ExternalID: string;
    ExternalThreadID: string | null;
    ICalUID?: string | null;
    StartedAt?: Date | string | null;
    Details: string | null;
}

interface ParsedCalendarDetailKey {
    /** Raw case-preserved base before any `@<ISO>` suffix (or full key if non-recurring / hashed). */
    baseRaw: string;
    /** Raw lowercase base before any `@<ISO>` suffix (or full lowercase key if non-recurring / hashed). */
    baseLower: string;
    /** Canonical 255-char lowercase `ICalUID` key when unhashed; `null` when hash-truncated (>400 chars). */
    iCalKey: string | null;
    /** True when the key carried an explicit `@<ISO>` recurring occurrence suffix. */
    hasOccurrenceSuffix: boolean;
    /** Parsed occurrence start epoch ms from `@<ISO>` suffix or `OccurredAt`. */
    occurrenceStartMs: number | null;
    /** True when the key was hash-truncated by `ExternalKey` (`~sha256:`), requiring exact raw-UID verification. */
    isHashed: boolean;
    /** Raw external key string as stored on the detail. */
    rawExternalID: string;
}

function parseTimestampMs(value: Date | string | null | undefined): number | null {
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

/** M2: ASCII-only lowercase helper so non-ASCII Unicode UIDs (e.g. É vs é) never collide across comparisons. */
function asciiLower(value: string): string {
    return value.replace(/[A-Z]/g, (c) => c.toLowerCase());
}

/** M2: ASCII-only uppercase helper matching `asciiLower` so Unicode-wide folding never occurs. */
function asciiUpper(value: string): string {
    return value.replace(/[a-z]/g, (c) => c.toUpperCase());
}

/**
 * Parse a calendar run-detail `ExternalID` (plus its persisted `OccurredAt`) into its canonical
 * identity and occurrence start timestamp.
 */
function parseCalendarDetailKey(externalID: string, occurredAt?: Date | string | null): ParsedCalendarDetailKey {
    const atIso = /@(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z)$/.exec(externalID);
    const base = atIso ? externalID.slice(0, atIso.index) : externalID;
    const isHashed = IsHashedExternalKey(base);
    const suffixStartMs = atIso ? Date.parse(atIso[1]) : null;
    const occurredMs = parseTimestampMs(occurredAt);
    const occurrenceStartMs =
        suffixStartMs !== null && !Number.isNaN(suffixStartMs) ? suffixStartMs : occurredMs;
    return {
        baseRaw: base.trim(),
        baseLower: asciiLower(base.trim()),
        iCalKey: isHashed ? null : ICalUIDKey(base),
        hasOccurrenceSuffix: atIso !== null,
        occurrenceStartMs,
        isHashed,
        rawExternalID: externalID,
    };
}

/**
 * Extract the raw `iCalUId` stored inside `Activity.Details` JSON when present.
 * Used for deterministic exact verification of long (>400-char) hash-truncated UIDs (H1)
 * instead of ambiguous prefix matching.
 */
export function ExtractRawICalUIdFromDetails(detailsJson: string | null | undefined): string | null {
    if (!detailsJson?.trim()) return null;
    try {
        const parsed: unknown = JSON.parse(detailsJson);
        if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
            const rec = parsed as Record<string, unknown>;
            const raw = rec['iCalUId'] ?? rec['ICalUID'];
            if (typeof raw === 'string' && raw.trim()) {
                return raw.trim();
            }
        }
    } catch {
        // Non-JSON Details
    }
    return null;
}

/**
 * Build deterministic case variants of a raw `iCalUId` against a hashed detail key so mixed-case,
 * uppercase, and lowercase projections all verify cryptographically without ever matching on prefix (H4).
 */
function rawUidCaseVariants(rawUid: string, detailRawExternalID: string): string[] {
    // M2: Strictly ASCII-only case variants so distinct Unicode characters (e.g. É vs é) NEVER collide!
    const variants = new Set<string>([rawUid, asciiLower(rawUid), asciiUpper(rawUid)]);
    const markerIdx = detailRawExternalID.indexOf('~sha256:');
    if (markerIdx > 0) {
        const detailHead = detailRawExternalID.slice(0, markerIdx);
        if (rawUid.length >= detailHead.length && asciiLower(rawUid.slice(0, detailHead.length)) === asciiLower(detailHead)) {
            const tail = rawUid.slice(detailHead.length);
            variants.add(detailHead + tail);
            variants.add(detailHead + asciiLower(tail));
            variants.add(detailHead + asciiUpper(tail));
        }
    }
    return [...variants];
}

/**
 * Cryptographically verify that a raw `iCalUId` produces `targetExternalID` (either unhashed,
 * hashed bare `ExternalKey(rawUid)`, or hashed recurring `ExternalKey(rawUid + '@' + iso)`).
 * Returns whether it matched AND whether the match required an `@<ISO>` occurrence suffix (H1).
 */
export function VerifyRawUidMatchesDetailKeyDetailed(
    rawUid: string,
    targetExternalID: string,
    candidateTimestampsMs: readonly number[],
): { Matched: boolean; MatchedBare: boolean; MatchedRecurring: boolean } {
    const targetAscii = asciiLower(targetExternalID);
    const parsedTarget = parseCalendarDetailKey(targetExternalID);
    if (!parsedTarget.isHashed) {
        const matched = parsedTarget.baseLower === asciiLower(rawUid.trim());
        return {
            Matched: matched,
            MatchedBare: matched && !parsedTarget.hasOccurrenceSuffix,
            MatchedRecurring: matched && parsedTarget.hasOccurrenceSuffix,
        };
    }
    const variants = rawUidCaseVariants(rawUid.trim(), targetExternalID);
    for (const v of variants) {
        if (asciiLower(ExternalKey(v)) === targetAscii) { // uuid-compare-ok: external string keys
            return { Matched: true, MatchedBare: true, MatchedRecurring: false };
        }
        for (const ms of candidateTimestampsMs) {
            const iso = new Date(ms).toISOString();
            if (asciiLower(ExternalKey(`${v}@${iso}`)) === targetAscii) { // uuid-compare-ok: external string keys
                return { Matched: true, MatchedBare: false, MatchedRecurring: true };
            }
        }
    }
    return { Matched: false, MatchedBare: false, MatchedRecurring: false };
}

function verifyRawUidMatchesDetailKey(
    rawUid: string,
    targetExternalID: string,
    candidateTimestampsMs: readonly number[],
): boolean {
    return VerifyRawUidMatchesDetailKeyDetailed(rawUid, targetExternalID, candidateTimestampsMs).Matched;
}

/**
 * Deterministic verification that a hashed `detail.ExternalID` corresponds to a specific Activity's
 * stored raw `iCalUId` without ever matching by prefix (H1 + H4 + M6).
 */
function verifyHashedDetailAgainstActivity(
    parsed: ParsedCalendarDetailKey,
    row: ActivityRow,
    rawUidCache: Map<string, string | null>,
): { Matched: boolean; MatchedBare: boolean; MatchedRecurring: boolean } {
    const rawUid = rawUidCache.get(NormalizeUUID(row.ID));
    if (!rawUid) return { Matched: false, MatchedBare: false, MatchedRecurring: false };
    const candidatesMs: number[] = [];
    if (parsed.occurrenceStartMs !== null) candidatesMs.push(parsed.occurrenceStartMs);
    const rowMs = parseTimestampMs(row.StartedAt);
    if (rowMs !== null && !candidatesMs.includes(rowMs)) candidatesMs.push(rowMs);
    return VerifyRawUidMatchesDetailKeyDetailed(rawUid, parsed.rawExternalID, candidatesMs);
}

function matchCalendarRowByDetail(
    detail: DetailRow,
    byICal: Map<string, ActivityRow[]>,
    allRows: readonly ActivityRow[],
    rawUidCache: Map<string, string | null>,
): ActivityRow | undefined {
    const parsed = parseCalendarDetailKey(detail.ExternalID, detail.OccurredAt);
    const candidates: ActivityRow[] = [];
    let hashedMatchedRecurring = false;

    // H4: Check persisted canonical `detail.ICalUID` FIRST before parsed external key or raw payload
    // reconstruction so >400-char mixed-case Duplicate details and 390-char drifting recurring UIDs
    // resolve deterministically to the shared canonical Activity!
    const persistedCanonical = ICalUIDKey(detail.ICalUID);
    if (persistedCanonical) {
        candidates.push(...(byICal.get(persistedCanonical) ?? []));
    }
    if (candidates.length === 0 && parsed.iCalKey) {
        candidates.push(...(byICal.get(parsed.iCalKey) ?? []));
    }
    if (candidates.length === 0 && parsed.isHashed) {
        // H1 + H4 + H2 (Round 12) + M6: Deterministic cryptographic verification against cached Details.iCalUId.
        // When a legacy null-key row verifies via raw-hash prefix, ALSO derive its canonical ASCII-folded
        // ICalUID key and merge matching populated canonical rows (even if their raw Details.iCalUId uses
        // different ASCII casing beyond the retained hash prefix!).
        const seenIds = new Set<string>();
        const pushUnique = (row: ActivityRow): void => {
            const norm = NormalizeUUID(row.ID);
            if (!seenIds.has(norm)) {
                seenIds.add(norm);
                candidates.push(row);
            }
        };
        for (const r of allRows) {
            const check = verifyHashedDetailAgainstActivity(parsed, r, rawUidCache);
            if (check.Matched) {
                pushUnique(r);
                if (check.MatchedRecurring) hashedMatchedRecurring = true;
                const derivedCanonical = ICalUIDKey(rawUidCache.get(NormalizeUUID(r.ID)) ?? r.ICalUID);
                if (derivedCanonical) {
                    for (const canonRow of byICal.get(derivedCanonical) ?? []) {
                        pushUnique(canonRow);
                    }
                }
            }
        }
    }

    if (candidates.length === 0) return undefined;

    // H4 (Round 11): Deterministically prefer verified rows carrying a populated canonical `ICalUID`
    // over legacy null-`ICalUID` rows regardless of candidate ordering!
    const canonicalCandidates = candidates.filter((r) => Boolean(ICalUIDKey(r.ICalUID)));
    const orderedCandidates =
        canonicalCandidates.length > 0
            ? [...canonicalCandidates, ...candidates.filter((r) => !ICalUIDKey(r.ICalUID))]
            : candidates;

    // H1: ALWAYS resolve exact occurrence timestamp matches (±60s) FIRST before considering
    // non-recurring fallback, so a Dec 8 recurring occurrence can never match a Dec 1 Activity.
    if (parsed.occurrenceStartMs !== null) {
        const exactOccurrence = orderedCandidates.find((r) => {
            const ms = parseTimestampMs(r.StartedAt);
            return ms !== null && Math.abs(ms - parsed.occurrenceStartMs!) <= ICAL_OCCURRENCE_TOLERANCE_MS;
        });
        if (exactOccurrence) {
            return exactOccurrence;
        }
    }

    // H1 + M2 + H4: Only when NO occurrence matched within ±60s AND the detail is NOT recurring
    // (no `@<ISO>` suffix, no persisted `ExternalThreadID`, and hashed key matched bare UID rather than `uid@ISO`),
    // allow non-recurring reschedule matching by ICalUID (preferring a unique populated canonical row first).
    const isRecurringKey =
        parsed.hasOccurrenceSuffix || hashedMatchedRecurring || Boolean(detail.ExternalThreadID?.trim());
    if (!isRecurringKey) {
        const nonRecurringCanonical = canonicalCandidates.filter((r) => !r.ExternalThreadID?.trim());
        if (nonRecurringCanonical.length === 1) {
            return nonRecurringCanonical[0];
        }
        const nonRecurring = candidates.filter((r) => !r.ExternalThreadID?.trim());
        if (nonRecurring.length === 1) {
            return nonRecurring[0];
        }
    }

    if (parsed.occurrenceStartMs === null && !isRecurringKey) {
        if (canonicalCandidates.length === 1) {
            return canonicalCandidates[0];
        }
        if (candidates.length === 1) {
            return candidates[0];
        }
    }

    return undefined;
}

function resolveCalendarActivityForDetail(
    detail: DetailRow,
    byExternal: Map<string, ActivityRow>,
    byICal: Map<string, ActivityRow[]>,
    allRows: readonly ActivityRow[],
    rawUidCache: Map<string, string | null>,
): ActivityRow | undefined {
    const direct = byExternal.get(detail.ExternalID); // uuid-compare-ok: external string key
    if (direct) {
        const parsed = parseCalendarDetailKey(detail.ExternalID, detail.OccurredAt);
        // H3/H5: Direct ExternalID match MUST NOT accept an unrelated Activity when canonical ICalUID
        // conflicts OR when persisted `direct.ICalUID` is null while a matching canonical-ICalUID Activity
        // exists (including pre-upgrade hashed details whose `detail.ICalUID` is also null!).
        const detailCanonical = ICalUIDKey(detail.ICalUID) ?? parsed.iCalKey;
        const directCanonical = ICalUIDKey(direct.ICalUID);
        if (detailCanonical && directCanonical && detailCanonical !== directCanonical) { // uuid-compare-ok: canonical ICalUID
            return matchCalendarRowByDetail(detail, byICal, allRows, rawUidCache);
        }
        if (!directCanonical && (detailCanonical || parsed.isHashed)) {
            const canonicalMatch = matchCalendarRowByDetail(detail, byICal, allRows, rawUidCache);
            if (canonicalMatch && ICalUIDKey(canonicalMatch.ICalUID)) {
                return canonicalMatch;
            }
        }
        // H2 + H3: On calendar surfaces, never let a legacy bare-UID detail for occurrence B
        // directly match Activity A from a different date whenever EITHER side indicates recurrence!
        if (direct.ExternalThreadID?.trim() || detail.ExternalThreadID?.trim()) {
            const directMs = parseTimestampMs(direct.StartedAt);
            if (
                parsed.occurrenceStartMs !== null &&
                directMs !== null &&
                Math.abs(directMs - parsed.occurrenceStartMs) > ICAL_OCCURRENCE_TOLERANCE_MS
            ) {
                return matchCalendarRowByDetail(detail, byICal, allRows, rawUidCache);
            }
        }
        return direct;
    }
    return matchCalendarRowByDetail(detail, byICal, allRows, rawUidCache);
}

/**
 * Builds case-insensitive, bare <-> `@<ISO>`, and hashed/376-400-char prefix SQL predicates
 * for querying `ActivitySyncRunDetail.ExternalID` on calendar surfaces (H2 + H3).
 */
function buildCalendarRunDetailIdFilter(
    externalIDs: readonly string[],
    occurredAtByExternalID?: ReadonlyMap<string, Date>,
    provider?: IMetadataProvider,
    canonicalICalUIDs?: readonly string[],
): string {
    const parsedRequested = externalIDs.map((id) =>
        parseCalendarDetailKey(id, occurredAtByExternalID?.get(id)),
    );
    const exactLowerSet = [...new Set(externalIDs.map((id) => id.toLowerCase()))];
    const lit = (s: string) => sqlStringLiteral(s, provider);
    const filterParts: string[] = [
        `ExternalID IN (${inList(externalIDs, provider)})`,
        `LOWER(ExternalID) IN (${inList(exactLowerSet, provider)})`,
    ];
    if (canonicalICalUIDs && canonicalICalUIDs.length > 0) {
        filterParts.push(`ICalUID IN (${inList(canonicalICalUIDs, provider)})`);
    }
    const seenPatterns = new Set<string>();
    for (const req of parsedRequested) {
        const looksLikeEmailMsgId = req.rawExternalID.startsWith('<') && req.rawExternalID.endsWith('>');
        if (looksLikeEmailMsgId) continue;

        if (req.isHashed) {
            const head = req.baseLower.split('~sha256:')[0];
            if (head && !seenPatterns.has(`h:${head}`)) {
                seenPatterns.add(`h:${head}`);
                filterParts.push(sqlLikePredicate('LOWER(ExternalID)', head, '%', provider));
            }
        } else {
            if (!seenPatterns.has(`b:${req.baseLower}`)) {
                seenPatterns.add(`b:${req.baseLower}`);
                filterParts.push(`LOWER(ExternalID) = ${lit(req.baseLower)}`);
                filterParts.push(sqlLikePredicate('LOWER(ExternalID)', `${req.baseLower}@`, '%', provider));
            }
            if (req.baseLower.length > 365) {
                const hashHead = FitToWidth(req.baseLower, 328);
                if (hashHead && !seenPatterns.has(`lh:${hashHead}`)) {
                    seenPatterns.add(`lh:${hashHead}`);
                    filterParts.push(sqlLikePredicate('LOWER(ExternalID)', `${hashHead}~sha256:`, '%', provider));
                }
            }
        }
    }
    return `(${filterParts.join(' OR ')})`;
}

/**
 * Determine whether two calendar consent detail keys represent the same canonical meeting occurrence
 * across mailboxes (H2 + H3):
 * - Enforces occurrence timestamps (±60s) on recurring items while allowing rescheduled non-recurring
 *   meetings to correlate cleanly across mailboxes (H2).
 * - NEVER equates two distinct hashed keys purely by prefix.
 * - Cryptographically correlates unhashed 376-400 char legacy bare UIDs against hashed `uid@ISO`
 *   keys (H3), and correlates two hashed keys ONLY via exact hash equality OR verified raw `iCalUId`.
 */
function sameCalendarOccurrence(
    req: ParsedCalendarDetailKey,
    other: ParsedCalendarDetailKey,
    rawUidCandidates: readonly string[],
    isNonRecurring: boolean,
): boolean {
    const enforceOccurrenceWindow = !(isNonRecurring && !req.hasOccurrenceSuffix && !other.hasOccurrenceSuffix);
    if (enforceOccurrenceWindow && req.occurrenceStartMs !== null && other.occurrenceStartMs !== null) {
        if (Math.abs(req.occurrenceStartMs - other.occurrenceStartMs) > ICAL_OCCURRENCE_TOLERANCE_MS) {
            return false;
        }
    }
    // 1. Both unhashed: exact case-insensitive base equality
    if (!req.isHashed && !other.isHashed) {
        return req.baseLower === other.baseLower;
    }
    // 2. Both hashed: exact identical hash, OR verified raw iCalUId(s) with identical lowercase
    //    RFC 5545 UID match BOTH keys cryptographically (handles mixed-case >400-char UIDs across mailboxes).
    if (req.isHashed && other.isHashed) {
        if (req.rawExternalID.toLowerCase() === other.rawExternalID.toLowerCase()) { // uuid-compare-ok: external string keys
            return true;
        }
        const tsReq = req.occurrenceStartMs !== null ? [req.occurrenceStartMs] : [];
        const tsOther = other.occurrenceStartMs !== null ? [other.occurrenceStartMs] : [];
        const allTs = [...new Set([...tsReq, ...tsOther])];
        const reqMatches = new Map<string, boolean>();
        const otherMatches = new Map<string, boolean>();
        for (const rawUid of rawUidCandidates) {
            const normLower = rawUid.trim().toLowerCase();
            if (!normLower) continue;
            const cReq = VerifyRawUidMatchesDetailKeyDetailed(rawUid, req.rawExternalID, allTs);
            if (cReq.Matched) {
                reqMatches.set(normLower, (reqMatches.get(normLower) ?? false) || cReq.MatchedRecurring);
            }
            const cOther = VerifyRawUidMatchesDetailKeyDetailed(rawUid, other.rawExternalID, allTs);
            if (cOther.Matched) {
                otherMatches.set(normLower, (otherMatches.get(normLower) ?? false) || cOther.MatchedRecurring);
            }
        }
        for (const [normLower, reqRecurring] of reqMatches) {
            const otherRecurring = otherMatches.get(normLower);
            if (otherRecurring === undefined) continue;
            // If either hashed key encoded a recurring `@ISO` suffix, enforce ±60s window!
            if (
                (reqRecurring || otherRecurring) &&
                req.occurrenceStartMs !== null &&
                other.occurrenceStartMs !== null &&
                Math.abs(req.occurrenceStartMs - other.occurrenceStartMs) > ICAL_OCCURRENCE_TOLERANCE_MS
            ) {
                continue;
            }
            return true;
        }
        return false;
    }
    // 3. H3: One unhashed (e.g. legacy 376-400 char bare UID) and one hashed (e.g. ExternalKey(uid + '@' + iso)):
    const unhashed = req.isHashed ? other : req;
    const hashed = req.isHashed ? req : other;
    const tsList: number[] = [];
    if (hashed.occurrenceStartMs !== null) tsList.push(hashed.occurrenceStartMs);
    if (unhashed.occurrenceStartMs !== null && !tsList.includes(unhashed.occurrenceStartMs)) {
        tsList.push(unhashed.occurrenceStartMs);
    }
    const check = VerifyRawUidMatchesDetailKeyDetailed(unhashed.baseRaw, hashed.rawExternalID, tsList);
    if (!check.Matched) return false;
    if (
        check.MatchedRecurring &&
        req.occurrenceStartMs !== null &&
        other.occurrenceStartMs !== null &&
        Math.abs(req.occurrenceStartMs - other.occurrenceStartMs) > ICAL_OCCURRENCE_TOLERANCE_MS
    ) {
        return false;
    }
    return true;
}

export class DatabaseConsentStore implements ConsentStore {
    public constructor(
        private readonly provider: IMetadataProvider,
        private readonly user: UserInfo,
    ) {}

    public async ConsentedActivities(query: ConsentQuery): Promise<StoreResult<ConsentRecord[]>> {
        const conn = RequireUUID(query.ConnectionID, 'ActivitySyncConnectionID');
        const rv = RunView.FromMetadataProvider(this.provider);

        // Step 1 (RLS-safe, batched): read this connection's runs and the surface's Activity Type
        // via RunViews instead of embedding raw SQL subqueries against vw* views.
        const [runsRes, typesRes] = await rv.RunViews(
            [
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.Runs,
                    ExtraFilter: `ActivitySyncConnectionID = '${conn}'`,
                    Fields: ['ID'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.ActivityTypes,
                    ExtraFilter: `Code = '${EscapeText(query.TypeCode)}'`,
                    Fields: ['ID'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
            ],
            this.user,
        );
        if (!runsRes?.Success) return { Failed: true, Issue: `Consent run lookup failed: ${runsRes?.ErrorMessage}` };
        if (!typesRes?.Success) return { Failed: true, Issue: `Consent activity type lookup failed: ${typesRes?.ErrorMessage}` };

        const runIDs = ((runsRes.Results ?? []) as Array<{ ID: string }>).map((r) => r.ID);
        const typeIDs = ((typesRes.Results ?? []) as Array<{ ID: string }>).map((t) => t.ID);
        if (runIDs.length === 0 || typeIDs.length === 0) {
            return { Failed: false, Value: [] };
        }

        // Step 2: read consent-stage run details scoped to those runs (including OccurredAt for H1/H2/H3).
        // H2: For Calendar surfaces, when a caller passes occurrence-disambiguated keys (`uid@<ISO>`),
        // also query the pre-upgrade legacy bare UID key (`uid`) so historical recurring consent remains reachable.
        const isCalendarSurface = query.TypeCode.toLowerCase() === 'meeting';
        const combinedQueryIDs =
            query.ExternalIDs || query.LegacyExternalIDs
                ? [
                      ...new Set([
                          ...(query.ExternalIDs ?? []),
                          ...(query.LegacyExternalIDs ?? []),
                      ]),
                  ]
                : undefined;
        const canonicalQueryICalUIDs = query.CanonicalICalUIDByExternalID
            ? [...new Set([...query.CanonicalICalUIDByExternalID.values()].map((u) => ICalUIDKey(u)).filter((k): k is string => k !== null))]
            : undefined;
        const detailIdClause = combinedQueryIDs
            ? isCalendarSurface
                ? ` AND ${buildCalendarRunDetailIdFilter(combinedQueryIDs, query.OccurredAtByExternalID, this.provider, canonicalQueryICalUIDs)}`
                : ` AND ExternalID IN (${inList(combinedQueryIDs, this.provider)})`
            : '';
        const details = await rv.RunView<DetailRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.RunDetails,
                ExtraFilter:
                    `${CONSENT_STAGE} AND ActivitySyncRunID IN (${UuidInList(runIDs, 'ActivitySyncRunID')})` +
                    detailIdClause +
                    (query.ConsentedSince ? ` AND __mj_CreatedAt >= '${query.ConsentedSince.toISOString()}'` : ''),
                Fields: ['ExternalID', 'ExternalThreadID', 'ICalUID', 'ActivitySyncRunID', 'Decision', 'Reason', 'OccurredAt', '__mj_CreatedAt'],
                OrderBy: '__mj_CreatedAt DESC',
                ResultType: 'simple',
                CacheLocal: false,
            },
            this.user,
        );
        if (!details.Success) return { Failed: true, Issue: `Consent lookup failed: ${details.ErrorMessage}` };
        const allDetails = details.Results ?? [];
        if (allDetails.length === 0) return { Failed: false, Value: [] };

        // Step 3: read matching live (non-withdrawn) activities for this surface via RunView.
        // For non-calendar surfaces, group newest-first by ExternalID before querying.
        // For calendar surfaces (M1 + H4), resolve ALL details (including newer Excluded decisions
        // across reschedules or legacy-bare -> @ISO upgrades) to their live Activity first so the
        // newest decision per live Activity strictly wins and never emits duplicate records.
        const activeDetails = isCalendarSurface
            ? allDetails
            : latestPerMessage(allDetails).filter((d) => GRANTING.has(d.Decision));
        if (activeDetails.length === 0 || !activeDetails.some((d) => GRANTING.has(d.Decision))) {
            return { Failed: false, Value: [] };
        }

        const detailExternalIDs = [...new Set(activeDetails.map((d) => d.ExternalID))];
        const parsedDetails = isCalendarSurface
            ? activeDetails.map((d) => parseCalendarDetailKey(d.ExternalID, d.OccurredAt))
            : [];
        const iCalKeys = isCalendarSurface
            ? [
                  ...new Set([
                      ...parsedDetails.map((p) => p.iCalKey).filter((k): k is string => k !== null),
                      ...activeDetails.map((d) => ICalUIDKey(d.ICalUID)).filter((k): k is string => k !== null),
                  ]),
              ]
            : [];
        // H4 + M3 + M5: For hash-truncated (>400-char) details, query by escaped surrogate-safe 183-unit
        // lowercase ICalUID prefix WITHOUT restricting StartedAt.
        const hashedICalPrefixes = isCalendarSurface
            ? [
                  ...new Set(
                      parsedDetails
                          .filter((p) => p.isHashed)
                          .map((p) => FitToWidth(p.baseLower.split('~sha256:')[0], 183))
                          .filter((h) => h.length > 0),
                  ),
              ]
            : [];

        const predicates: string[] = [`ExternalID IN (${inList(detailExternalIDs, this.provider)})`];
        if (iCalKeys.length > 0) predicates.push(`ICalUID IN (${inList(iCalKeys, this.provider)})`);
        for (const prefix of hashedICalPrefixes) {
            predicates.push(sqlLikePredicate('ICalUID', `${prefix}~sha256:`, '%', this.provider));
        }
        const matchPredicate = predicates.length === 1 ? predicates[0] : `(${predicates.join(' OR ')})`;

        const rows = await rv.RunView<ActivityRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                ExtraFilter:
                    `${matchPredicate} ` +
                    `AND (ExternalID IS NULL OR ExternalID NOT LIKE '${WITHDRAWN_PREFIX}%') ` +
                    `AND ActivityTypeID IN (${UuidInList(typeIDs, 'ActivityTypeID')})`,
                Fields: ['ID', 'ExternalID', 'ExternalThreadID', 'ICalUID', 'StartedAt', 'Details'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            this.user,
        );
        if (!rows.Success) return { Failed: true, Issue: `Consented activity lookup failed: ${rows.ErrorMessage}` };
        const allRows = rows.Results ?? [];
        const byExternal = new Map<string, ActivityRow>();
        const byICal = new Map<string, ActivityRow[]>();
        // M6: Pre-parse raw iCalUId from Activity.Details ONCE per row before reconciling details.
        const rawUidCache = new Map<string, string | null>();
        for (const r of allRows) {
            if (r.ExternalID) byExternal.set(r.ExternalID, r); // uuid-compare-ok: external string key, not a UUID
            const normICal = ICalUIDKey(r.ICalUID);
            if (normICal) {
                const list = byICal.get(normICal) ?? [];
                list.push(r);
                byICal.set(normICal, list);
            }
            if (isCalendarSurface) {
                rawUidCache.set(NormalizeUUID(r.ID), ExtractRawICalUIdFromDetails(r.Details));
            }
        }

        let records: ConsentRecord[];
        if (isCalendarSurface) {
            // M1 + M3: Walk newest-first and keep ONLY the latest Consent decision per live Activity.
            // Use `query.ExternalIDs` (NOT dateless `LegacyExternalIDs`) as the authoritative occurrence
            // filter before slicing MaxRows so a recurring legacy bare UID never widens Dec 1 into Dec 8!
            const authoritativeFilterIDs =
                query.ExternalIDs && query.ExternalIDs.length > 0
                    ? query.ExternalIDs
                    : query.LegacyExternalIDs && query.LegacyExternalIDs.length > 0
                      ? query.LegacyExternalIDs
                      : null;
            const requestedEntries = authoritativeFilterIDs
                ? authoritativeFilterIDs.map((id) => {
                      const parsed = parseCalendarDetailKey(id, query.OccurredAtByExternalID?.get(id));
                      const canonical =
                          ICalUIDKey(query.CanonicalICalUIDByExternalID?.get(id)) ?? parsed.iCalKey;
                      return { parsed, canonical };
                  })
                : null;
            const decidedActivities = new Set<string>();
            records = [];
            for (const d of activeDetails) {
                const matched = resolveCalendarActivityForDetail(d, byExternal, byICal, allRows, rawUidCache);
                if (!matched) continue;
                const activityKey = NormalizeUUID(matched.ID);
                if (decidedActivities.has(activityKey)) continue;
                decidedActivities.add(activityKey);
                if (!GRANTING.has(d.Decision)) continue;
                if (requestedEntries) {
                    const detailParsed = parseCalendarDetailKey(d.ExternalID, d.OccurredAt ?? matched.StartedAt);
                    const rawUid = rawUidCache.get(NormalizeUUID(matched.ID));
                    const rawList = rawUid ? [rawUid] : [];
                    const isNonRecurring = !matched.ExternalThreadID?.trim() && !d.ExternalThreadID?.trim();
                    const detailCanonical =
                        ICalUIDKey(d.ICalUID) ?? ICalUIDKey(matched.ICalUID) ?? ICalUIDKey(rawUid);
                    const matchesRequested = requestedEntries.some(({ parsed: req, canonical: reqCanonical }) => {
                        if (sameCalendarOccurrence(req, detailParsed, rawList, isNonRecurring)) return true;
                        if (detailCanonical && reqCanonical && detailCanonical === reqCanonical) { // uuid-compare-ok: canonical ICalUID
                            // H6: Hash truncation alone (>400 chars) does NOT imply recurrence — non-recurring
                            // rescheduled long UIDs match across date changes when neither side has thread/suffix!
                            const enforceWindow = !(
                                isNonRecurring &&
                                !req.hasOccurrenceSuffix &&
                                !detailParsed.hasOccurrenceSuffix
                            );
                            const detailStartMs = detailParsed.occurrenceStartMs ?? parseTimestampMs(matched.StartedAt);
                            return (
                                !enforceWindow ||
                                req.occurrenceStartMs === null ||
                                detailStartMs === null ||
                                Math.abs(req.occurrenceStartMs - detailStartMs) <= ICAL_OCCURRENCE_TOLERANCE_MS
                            );
                        }
                        return false;
                    });
                    if (!matchesRequested) continue;
                }
                records.push(...toRecord(d, matched));
            }
        } else {
            records = activeDetails.flatMap((d) => toRecord(d, byExternal.get(d.ExternalID))); // uuid-compare-ok: external string key
        }
        return {
            Failed: false,
            Value: query.MaxRows === undefined ? records : records.slice(0, query.MaxRows),
        };
    }

    public async ConsentedElsewhere(
        externalIDs: readonly string[],
        connectionID: string,
        occurredAtByExternalID?: ReadonlyMap<string, Date>,
        rawUidByExternalID?: ReadonlyMap<string, string>,
        nonRecurringExternalIDs?: ReadonlySet<string>,
    ): Promise<StoreResult<Set<string>>> {
        const found = new Set<string>();
        if (externalIDs.length === 0) return { Failed: false, Value: found };
        const conn = RequireUUID(connectionID, 'ActivitySyncConnectionID');
        const rv = RunView.FromMetadataProvider(this.provider);

        const parsedRequested = externalIDs.map((id) =>
            parseCalendarDetailKey(id, occurredAtByExternalID?.get(id)),
        );
        const reqCanonicalByExternalID = new Map<string, string>();
        const allReqCanonicals = new Set<string>();
        for (const req of parsedRequested) {
            const raw = rawUidByExternalID?.get(req.rawExternalID); // uuid-compare-ok: external string key
            const canonical = ICalUIDKey(raw) ?? req.iCalKey;
            if (canonical) {
                reqCanonicalByExternalID.set(req.rawExternalID, canonical); // uuid-compare-ok: external string key
                allReqCanonicals.add(canonical);
            }
        }
        const idFilter = buildCalendarRunDetailIdFilter(
            externalIDs,
            occurredAtByExternalID,
            this.provider,
            [...allReqCanonicals],
        );

        // Two-step RLS-safe read: query consent details first (including persisted canonical ICalUID, H4),
        // then resolve other connections' runs.
        const details = await rv.RunView<DetailRow>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.RunDetails,
                ExtraFilter: `${CONSENT_STAGE} AND ${idFilter}`,
                Fields: ['ExternalID', 'ExternalThreadID', 'ICalUID', 'ActivityID', 'ActivitySyncRunID', 'Decision', 'Reason', 'OccurredAt', '__mj_CreatedAt'],
                OrderBy: '__mj_CreatedAt DESC',
                ResultType: 'simple',
                CacheLocal: false,
            },
            this.user,
        );
        if (!details.Success) return { Failed: true, Issue: `Other-mailbox consent lookup failed: ${details.ErrorMessage}` };
        const rows = details.Results ?? [];
        if (rows.length === 0) return { Failed: false, Value: found };

        const runRows = await rv.RunView<{ ID: string; ActivitySyncConnectionID: string }>(
            {
                EntityName: ACTIVITY_SYNC_ENTITIES.Runs,
                ExtraFilter:
                    `ID IN (${UuidInList([...new Set(rows.map((r) => r.ActivitySyncRunID))], 'ActivitySyncRunID')}) ` +
                    `AND ActivitySyncConnectionID <> '${conn}'`,
                Fields: ['ID', 'ActivitySyncConnectionID'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            this.user,
        );
        if (!runRows.Success) return { Failed: true, Issue: `Other-mailbox run lookup failed: ${runRows.ErrorMessage}` };
        const connectionOf = new UUIDMap<string>();
        for (const r of runRows.Results ?? []) connectionOf.Set(r.ID, r.ActivitySyncConnectionID);

        // H4 + M2: Build O(1) index tables ONCE (O(R + A) total digest work, ZERO O(N^3) loops!)
        // so colliding-prefix UIDs and mixed-case >400-char Duplicate details correlate in linear time.
        const otherRows = rows.filter((d) => Boolean(connectionOf.Get(d.ActivitySyncRunID)));
        const legacyHashedOtherRows = otherRows.filter((d) => !d.ICalUID && IsHashedExternalKey(d.ExternalID));
        const hashedPrefixesToLoad = [
            ...new Set(
                parsedRequested
                    .filter((req) => req.isHashed)
                    .map((req) => FitToWidth(req.baseLower.split('~sha256:')[0], 183))
                    .filter((h) => h.length > 0),
            ),
        ];
        const linkedActivityIds = [
            ...new Set(
                otherRows
                    .filter((d) => !d.ICalUID && typeof d.ActivityID === 'string' && d.ActivityID.length > 0)
                    .map((d) => d.ActivityID as string),
            ),
        ];

        const activityICalById = new Map<string, string>();
        // Precomputed exact legacy hashed ExternalKey -> { canonical ICalUID, recurring } (O(R + A) digests total!)
        const hashedKeyToCanonical = new Map<string, { canonical: string; recurring: boolean }>();
        const registerRawUidHashes = (raw: string | null | undefined, occurrenceMs: number | null): void => {
            if (!raw?.trim()) return;
            const trimmed = raw.trim();
            const canonical = ICalUIDKey(trimmed);
            if (!canonical) return;
            const variants = new Set<string>([trimmed, asciiLower(trimmed)]);
            for (const v of variants) {
                const bareKey = asciiLower(ExternalKey(v));
                if (!hashedKeyToCanonical.has(bareKey)) {
                    hashedKeyToCanonical.set(bareKey, { canonical, recurring: false });
                }
                if (occurrenceMs !== null) {
                    const iso = new Date(occurrenceMs).toISOString();
                    const occKey = asciiLower(ExternalKey(`${v}@${iso}`));
                    if (!hashedKeyToCanonical.has(occKey)) {
                        hashedKeyToCanonical.set(occKey, { canonical, recurring: true });
                    }
                }
            }
        };

        for (const req of parsedRequested) {
            const raw = rawUidByExternalID?.get(req.rawExternalID); // uuid-compare-ok: external string key
            if (raw) {
                registerRawUidHashes(raw, req.occurrenceStartMs);
            } else if (!req.isHashed && req.baseRaw.length > 365) {
                registerRawUidHashes(req.baseRaw, req.occurrenceStartMs);
            }
        }
        // M1: Strictly linear O(R + A + D) hashing — NEVER iterate a prefix x timestamp Cartesian product!
        for (const d of otherRows) {
            const parsedD = parseCalendarDetailKey(d.ExternalID, d.OccurredAt);
            if (!parsedD.isHashed && parsedD.baseRaw.length > 365) {
                registerRawUidHashes(parsedD.baseRaw, parsedD.occurrenceStartMs);
            }
        }

        if ((hashedPrefixesToLoad.length > 0 && legacyHashedOtherRows.length > 0) || linkedActivityIds.length > 0) {
            const actPreds: string[] = [];
            for (const p of hashedPrefixesToLoad) {
                actPreds.push(sqlLikePredicate('ICalUID', `${p}~sha256:`, '%', this.provider));
            }
            if (linkedActivityIds.length > 0) {
                actPreds.push(`ID IN (${UuidInList(linkedActivityIds, 'ActivityID')})`);
            }
            const actRows = await rv.RunView<{ ID: string; ICalUID: string | null; StartedAt?: Date | string | null; Details: string | null }>(
                {
                    EntityName: ACTIVITY_SYNC_ENTITIES.Activities,
                    ExtraFilter:
                        `(${actPreds.join(' OR ')}) ` +
                        `AND (ExternalID IS NULL OR ExternalID NOT LIKE '${WITHDRAWN_PREFIX}%')`,
                    Fields: ['ID', 'ICalUID', 'StartedAt', 'Details'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                this.user,
            );
            if (!actRows?.Success) {
                return {
                    Failed: true,
                    Issue: `Other-mailbox raw iCalUId verification lookup failed: ${actRows?.ErrorMessage ?? 'unknown error'}`,
                };
            }
            for (const a of actRows.Results ?? []) {
                if (a.ID && a.ICalUID) {
                    const norm = ICalUIDKey(a.ICalUID);
                    if (norm) activityICalById.set(NormalizeUUID(a.ID), norm);
                }
                registerRawUidHashes(ExtractRawICalUIdFromDetails(a.Details), parseTimestampMs(a.StartedAt));
            }
        }

        // M1 + M2: O(1) lookup maps with ASCII-only lowercasing (preserving Unicode distinctions like É vs é)
        // and 60s time-bucket indexing so recurring series with N occurrences reconcile in O(R + D), never O(N²)!
        const timeBucketOf = (ms: number): number => Math.floor(ms / ICAL_OCCURRENCE_TOLERANCE_MS);
        const reqByExactAscii = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByBaseAscii = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByBaseTimed = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByBaseUntimed = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByBaseNonRecurring = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByCanonicalTimed = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByCanonicalUntimed = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByCanonicalNonRecurring = new Map<string, ParsedCalendarDetailKey[]>();
        const reqByCanonicalAll = new Map<string, ParsedCalendarDetailKey[]>();
        const addToMap = (map: Map<string, ParsedCalendarDetailKey[]>, key: string, item: ParsedCalendarDetailKey): void => {
            const list = map.get(key) ?? [];
            list.push(item);
            map.set(key, list);
        };
        for (const req of parsedRequested) {
            addToMap(reqByExactAscii, asciiLower(req.rawExternalID), req);
            const canonical =
                reqCanonicalByExternalID.get(req.rawExternalID) ?? // uuid-compare-ok: external string key
                hashedKeyToCanonical.get(asciiLower(req.rawExternalID))?.canonical ??
                null;
            const reqHashRecurring = req.isHashed
                ? (hashedKeyToCanonical.get(asciiLower(req.rawExternalID))?.recurring ?? false)
                : false;
            const reqIsNonRecurring =
                Boolean(nonRecurringExternalIDs?.has(req.rawExternalID)) && // uuid-compare-ok: external string key
                !req.hasOccurrenceSuffix &&
                !reqHashRecurring;
            if (!req.isHashed) {
                addToMap(reqByBaseAscii, req.baseLower, req);
                if (req.occurrenceStartMs !== null) {
                    addToMap(reqByBaseTimed, `${req.baseLower}|${timeBucketOf(req.occurrenceStartMs)}`, req);
                } else {
                    addToMap(reqByBaseUntimed, req.baseLower, req);
                }
                if (reqIsNonRecurring) {
                    addToMap(reqByBaseNonRecurring, req.baseLower, req);
                }
            }
            if (canonical) {
                addToMap(reqByCanonicalAll, canonical, req);
                if (req.occurrenceStartMs !== null) {
                    addToMap(reqByCanonicalTimed, `${canonical}|${timeBucketOf(req.occurrenceStartMs)}`, req);
                } else {
                    addToMap(reqByCanonicalUntimed, canonical, req);
                }
                if (reqIsNonRecurring) {
                    addToMap(reqByCanonicalNonRecurring, canonical, req);
                }
            }
        }

        // Newest first: evaluate each other mailbox's latest Consent decision per requested occurrence in O(R + D).
        const decided = new Set<string>();
        for (const d of otherRows) {
            const otherConn = connectionOf.Get(d.ActivitySyncRunID);
            if (!otherConn) continue;
            const parsedDetail = parseCalendarDetailKey(d.ExternalID, d.OccurredAt);
            const detailExactAscii = asciiLower(parsedDetail.rawExternalID);
            const detailCanonical =
                ICalUIDKey(d.ICalUID) ??
                (d.ActivityID ? activityICalById.get(NormalizeUUID(d.ActivityID)) ?? null : null) ??
                (!parsedDetail.isHashed ? parsedDetail.iCalKey : hashedKeyToCanonical.get(detailExactAscii)?.canonical ?? null);
            const detailHashRecurring = parsedDetail.isHashed
                ? (hashedKeyToCanonical.get(detailExactAscii)?.recurring ?? false)
                : false;

            const candidateReqs = new Set<ParsedCalendarDetailKey>();
            for (const r of reqByExactAscii.get(detailExactAscii) ?? []) candidateReqs.add(r);
            const detailMs = parsedDetail.occurrenceStartMs;
            const detailIsBareUntimedNonRecurring =
                !parsedDetail.hasOccurrenceSuffix && !detailHashRecurring && !d.ExternalThreadID?.trim();
            if (!parsedDetail.isHashed) {
                if (detailMs !== null) {
                    const b = timeBucketOf(detailMs);
                    for (const bucket of [b - 1, b, b + 1]) {
                        for (const r of reqByBaseTimed.get(`${parsedDetail.baseLower}|${bucket}`) ?? []) candidateReqs.add(r);
                    }
                    for (const r of reqByBaseUntimed.get(parsedDetail.baseLower) ?? []) candidateReqs.add(r);
                    if (detailIsBareUntimedNonRecurring) {
                        for (const r of reqByBaseNonRecurring.get(parsedDetail.baseLower) ?? []) candidateReqs.add(r);
                    }
                } else {
                    for (const r of reqByBaseAscii.get(parsedDetail.baseLower) ?? []) candidateReqs.add(r);
                }
            }
            if (detailCanonical) {
                if (detailMs !== null) {
                    const b = timeBucketOf(detailMs);
                    for (const bucket of [b - 1, b, b + 1]) {
                        for (const r of reqByCanonicalTimed.get(`${detailCanonical}|${bucket}`) ?? []) candidateReqs.add(r);
                    }
                    for (const r of reqByCanonicalUntimed.get(detailCanonical) ?? []) candidateReqs.add(r);
                    if (detailIsBareUntimedNonRecurring) {
                        for (const r of reqByCanonicalNonRecurring.get(detailCanonical) ?? []) candidateReqs.add(r);
                    }
                } else {
                    for (const r of reqByCanonicalAll.get(detailCanonical) ?? []) candidateReqs.add(r);
                }
            }

            for (const req of candidateReqs) {
                const looksLikeEmailMsgId = req.rawExternalID.startsWith('<') && req.rawExternalID.endsWith('>');
                let matches: boolean;
                if (looksLikeEmailMsgId) {
                    matches =
                        d.ExternalID === req.rawExternalID || // uuid-compare-ok: email Message-ID
                        detailExactAscii === asciiLower(req.rawExternalID); // uuid-compare-ok: email Message-ID
                } else {
                    const isNonRecurring =
                        Boolean(nonRecurringExternalIDs?.has(req.rawExternalID)) && !d.ExternalThreadID?.trim(); // uuid-compare-ok: external string key
                    const reqHashRecurring = req.isHashed
                        ? (hashedKeyToCanonical.get(asciiLower(req.rawExternalID))?.recurring ?? false)
                        : false;
                    const enforceWindow = !(
                        isNonRecurring &&
                        !req.hasOccurrenceSuffix &&
                        !parsedDetail.hasOccurrenceSuffix &&
                        !reqHashRecurring &&
                        !detailHashRecurring
                    );
                    matches =
                        !enforceWindow ||
                        req.occurrenceStartMs === null ||
                        parsedDetail.occurrenceStartMs === null ||
                        Math.abs(req.occurrenceStartMs - parsedDetail.occurrenceStartMs) <= ICAL_OCCURRENCE_TOLERANCE_MS;
                }
                if (!matches) continue;
                const key = `${otherConn.toLowerCase()}|${req.rawExternalID}`;
                if (decided.has(key)) continue;
                decided.add(key);
                if (GRANTING.has(d.Decision)) found.add(req.rawExternalID);
            }
        }
        return { Failed: false, Value: found };
    }

    public async Withdraw(activityID: string): Promise<string | null> {
        const provider = this.provider;
        if (!IsDatabaseProvider(provider)) return 'Withdrawal needs a database provider; nothing was withdrawn.';
        const normalizedID = RequireUUID(activityID, 'ActivityID');
        return WithActivityKeyLock(`activity:${NormalizeUUID(normalizedID)}`, async () => {
            const scope = await provider.BeginEntityTransaction();
            try {
                // Acquire verified DB row-level lock BEFORE reading/deleting participant links or updating
                // the Activity so cross-process enrichment/backfill cannot interleave with withdrawal (H4/M1).
                const locked = await AcquireActivityRowLock(provider, normalizedID, this.user);
                if (!locked) {
                    throw new Error('activity row could not be locked (missing or inaccessible)');
                }

                const links = await RunView.FromMetadataProvider(provider).RunView<mjBizAppsCommonActivityLinkEntity>(
                    {
                        EntityName: ACTIVITY_SYNC_ENTITIES.ActivityLinks,
                        ExtraFilter: `ActivityID = '${normalizedID}' AND Role IN (${PARTICIPANT_ROLES.map((r) => `'${r}'`).join(', ')})`,
                        ResultType: 'entity_object',
                        CacheLocal: false,
                    },
                    this.user,
                );
                if (!links.Success) {
                    await scope.Rollback();
                    return `Withdraw ${activityID}: link lookup failed: ${links.ErrorMessage}`;
                }
                for (const link of links.Results ?? []) {
                    if (!(await link.Delete())) throw new Error(`link ${link.ID}: ${link.LatestResult?.CompleteMessage ?? 'delete failed'}`);
                }
                const activity = await provider.GetEntityObject<mjBizAppsCommonActivityEntity>(ACTIVITY_SYNC_ENTITIES.Activities, this.user);
                if (!(await activity.Load(activityID))) throw new Error('activity could not be loaded');
                // Satisfy CK_Activity_External when withdrawing an Activity that originally had SourceSystem = NULL (H2).
                if (!activity.SourceSystem) {
                    activity.SourceSystem = 'ActivitySync';
                }
                activity.ExternalID = `${WITHDRAWN_PREFIX}${activity.ID}`;
                activity.ExternalThreadID = null;
                activity.ICalUID = null;
                activity.Title = WITHDRAWN_TITLE;
                activity.Description = null;
                activity.Details = null;
                // A meeting's address or online-meeting link: arranged by the owner, so content like the rest.
                activity.Location = null;
                activity.SentimentScore = null;
                activity.MeaningfulnessScore = null;
                activity.MeaningfulnessScoredAt = null;
                activity.MeaningfulnessReason = null;
                // Private whatever the connection's Settings.Visibility: nobody else needs to see a withdrawn row.
                activity.Visibility = 'Private';
                // The withdrawal trigger scrubs earlier snapshots inside this transaction.
                // Suppress the post-update diff which would reintroduce the old values.
                if (!(await SaveActivityWithdrawal(activity))) throw new Error(activity.LatestResult?.CompleteMessage ?? 'save failed');
                await scope.Commit();
                return null;
            } catch (e) {
                await scope.Rollback();
                return `Withdraw ${activityID} failed and was rolled back: ${(e as Error).message}`;
            }
        });
    }
}

/** Details arrive newest first; keep the first (latest) per message. */
function latestPerMessage(details: readonly DetailRow[]): DetailRow[] {
    const seen = new Set<string>();
    const out: DetailRow[] = [];
    for (const d of details) {
        if (seen.has(d.ExternalID)) continue; // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        seen.add(d.ExternalID);
        out.push(d);
    }
    return out;
}

function inList(values: readonly string[], provider?: IMetadataProvider): string {
    return values.length > 0 ? values.map((v) => sqlStringLiteral(v, provider)).join(', ') : "''";
}

function toRecord(detail: DetailRow, activity: ActivityRow | undefined): ConsentRecord[] {
    if (!activity) return [];
    const occurredMs = parseTimestampMs(detail.OccurredAt ?? activity.StartedAt);
    return [
        {
            ActivityID: activity.ID,
            // Preserve the consenting detail's stable ExternalID so ChooseWithdrawals() correlates
            // cross-source activities (e.g. meeting projected first, then tagged in Outlook) cleanly (H2).
            ExternalID: detail.ExternalID,
            ExternalThreadID: activity.ExternalThreadID,
            Details: activity.Details,
            Reason: detail.Reason ?? '',
            ConsentedAt: new Date(detail.__mj_CreatedAt),
            OccurredAt: occurredMs !== null ? new Date(occurredMs) : null,
            ICalUID:
                ICalUIDKey(detail.ICalUID) ??
                ICalUIDKey(activity.ICalUID) ??
                ICalUIDKey(ExtractRawICalUIdFromDetails(activity.Details)),
        },
    ];
}

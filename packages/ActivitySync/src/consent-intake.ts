/**
 * @fileoverview What a `Tagged` connection does around the cascade: gather, then withdraw.
 *
 * GATHER (before qualification)
 * - The window read only sees mail by RECEIVED time. A tag added later changes `lastModifiedDateTime`,
 *   so a second read, the late-tag sweep, asks for tagged items modified since the last sweep. It reads
 *   in windows and only claims to have read a window that came back whole: a capped page means a wider
 *   page, then a narrower window. The one exception is an instant too crowded for either, which is
 *   stepped past and reported so it cannot block every later tag (see `sweep`).
 * - Every item is re-keyed to its stable id (Message-ID / iCalUId) and loses its blind copy.
 * - A tagged message names its ancestors in `References`; those not in hand are read by Message-ID.
 *   A message tagged LATE may already have replies behind the watermark, so its conversation is read too.
 * - What this connection consented to on earlier runs, among the messages the batch names, is loaded so a
 *   reply arriving today can be proven against it.
 *
 * WITHDRAW (after the writes)
 * A capture is withdrawn only on POSITIVE evidence that consent is gone: the item was read and carries the
 * skip tag; or it was captured for its tag, was read, and now has neither the tag nor standing consent; or
 * it was proven only by a message that is itself being withdrawn and has no consent of its own now. A
 * STANDING capture is never withdrawn because a source's list changed: an account changing hands does not
 * unsay last month's correspondence. Anything
 * that cannot be read, a re-read that came back cut off, or an item another mailbox still consents to, is
 * KEPT and reported. Mass-withdrawing history because a read went wrong is the worst failure this pass has.
 *
 * Consent is per connection and per surface; see `consent-store.ts`.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import type { BaseActivitySyncProvider } from './BaseActivitySyncProvider.js';
import {
    HasTag,
    InternetMessageId,
    MAX_ANCESTOR_REFERENCES,
    MAX_WITHDRAW_CHECKS,
    PreferTaggedCopy,
    ReplyReferences,
    StableExternalId,
    StableItem,
    StandingMatch,
    MarkUnreadable,
    StandingRefusal,
    type ConsentPolicy,
    type ConsentedMessage,
    type StandingDomains,
} from './consent.js';
import { ExternalKey, ICalUIDKey, IsHashedExternalKey } from './external-key.js';
import { REASON_PROVEN, REASON_TAGGED } from './consent-stages.js';
import { ExtractRawICalUIdFromDetails, VerifyRawUidMatchesDetailKeyDetailed, type ConsentRecord, type ConsentStore } from './consent-store.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from './limits.config.js';
import type { ActivitySourceKind, ActivitySourceQuery, NormalizedItem } from './types.js';
import { ICAL_OCCURRENCE_TOLERANCE_MS } from './writer.js';

/** The Activity type code each surface writes (GraphMessageMapper / MSGraphCalendarSyncProvider). */
export const SURFACE_TYPE_CODE: Record<ActivitySourceKind, string> = {
    Message: 'Email',
    Calendar: 'Meeting',
    Social: 'Social',
    Chat: 'Chat',
};

/**
 * Requests one sweep may make. Each drains a window, widens the page, halves the window or steps past
 * an instant. Narrowing an hour to one second takes 12 of them and a month takes 22, so the budget
 * has to cover that descent and the way back out, or a crowded instant is never reached.
 */
export const MAX_SWEEP_REQUESTS = DEFAULT_ACTIVITY_SYNC_LIMITS.ResourceGuards.MaxSweepRequests;
/**
 * The page a sweep asks for once a window has come back full: Graph's largest `$top` for messages.
 * A burst of tags (a rep back-filling a customer, "mark all as read" over tagged mail) lands in one
 * second of `lastModifiedDateTime`, and a window cannot be narrowed below that.
 */
// ProtocolLimit: Microsoft Graph messages endpoint maximum $top page size is 1000.
export const SWEEP_WIDE_PAGE = 1000;
/** `lastModifiedDateTime` filters resolve to the second, so a narrower window reads nothing new. */
// ProtocolLimit: Microsoft Graph lastModifiedDateTime OData filter resolves to 1-second (1000 ms) precision.
const MIN_SWEEP_WINDOW_MS = 1_000;
/**
 * Each sweep starts this far before its recorded position. The position is our clock; the tag time is
 * Exchange's. A server running ahead of Exchange would otherwise skip a tag made in the gap, for good.
 * Items read twice are absorbed by de-duplication.
 */
export const SWEEP_OVERLAP_MS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.SweepOverlapMs;
/** Message-IDs per re-read request, so a page holds every copy of every id it names. */
export const REREAD_BATCH = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.RereadBatchSize;

export interface GatherResult {
    Items: NormalizedItem[];
    Prior: Map<string, ConsentedMessage>;
    Issues: string[];
    /** How far the sweep has read COMPLETELY; where the next sweep starts. Null: no progress to record. */
    SweptThrough: Date | null;
    /** Set when a read failed: the run must fail closed rather than decide on half the picture. */
    Failure?: string;
}

export interface WithdrawResult {
    Withdrawn: number;
    Unknown: number;
    Issues: string[];
    /**
     * Items whose consent THIS mailbox no longer gives, whether or not the row was withdrawn (another
     * mailbox may still hold it). The run records each as a Consent `Excluded` decision, so this mailbox
     * stops counting as consenting the next time anyone asks.
     */
    Revoked: NormalizedItem[];
}

type TaggedPolicy = ConsentPolicy & { Tag: string };

export class ConsentIntake {
    public constructor(private readonly Now: () => Date = () => new Date()) {}

    public async Gather(
        plugin: BaseActivitySyncProvider,
        query: ActivitySourceQuery,
        windowItems: readonly NormalizedItem[],
        policy: TaggedPolicy,
        connectionID: string,
        store: ConsentStore,
    ): Promise<GatherResult> {
        const issues: string[] = [];
        const items = new Map<string, NormalizedItem>();
        const add = (batch: readonly NormalizedItem[]): void => {
            for (const item of batch) {
                const stable = StableItem(item, plugin.Kind);
                items.set(stable.ExternalID, PreferTaggedCopy(items.get(stable.ExternalID), stable, policy.Tag, policy.SkipTag, policy.StandingIgnoresSensitivity)); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
            }
        };
        add(windowItems);
        if (plugin.Kind !== 'Message') {
            return { Items: [...items.values()], Prior: new Map(), Issues: issues, SweptThrough: null };
        }
        const failed = (failure: string): GatherResult => ({ Items: [], Prior: new Map(), Issues: issues, SweptThrough: null, Failure: failure });

        const sweep = await this.sweep(plugin, query, policy, windowItems);
        if (sweep.Failure) return failed(sweep.Failure);
        issues.push(...sweep.Issues);
        add(sweep.Items);

        const lateTagged = sweep.Items.filter((i) => HasTag(i.Raw, policy.Tag));
        const threads = [...new Set(lateTagged.map((i) => i.ExternalThreadID).filter((t): t is string => !!t))];
        if (threads.length > 0) {
            const conversations = await plugin.Fetch({ ...query, Lookup: { Kind: 'Conversations', ConversationIds: threads } });
            if (conversations.Failed) return failed(`Conversation lookup failed: ${conversations.Issues.join(' | ')}`);
            if (conversations.Capped) issues.push('A late-tagged conversation held more messages than one read returns; later replies may be missing.');
            issues.push(...conversations.Issues);
            add(conversations.Items);
        }

        const missing = missingAncestors([...items.values()], policy.Tag);
        if (missing.length > 0) {
            const ancestors = await plugin.Fetch({ ...query, Lookup: { Kind: 'MessageIds', MessageIds: missing } });
            if (ancestors.Failed) return failed(`Ancestor lookup failed: ${ancestors.Issues.join(' | ')}`);
            issues.push(...ancestors.Issues);
            add(ancestors.Items);
        }

        const all = [...items.values()];
        if (all.length > 0 && !all.some((i) => Array.isArray(i.Raw['singleValueExtendedProperties']))) {
            issues.push(
                'No reply headers came back with these messages, so no reply could be proven: replies are captured ' +
                    'only when tagged or covered by standing consent. The MJ Graph provider must forward ContextData.Expand.',
            );
        }
        const prior = await loadPrior(all, connectionID, SURFACE_TYPE_CODE[plugin.Kind], store);
        if (prior.Failed) return failed(prior.Issue);
        return { Items: all, Prior: prior.Value, Issues: issues, SweptThrough: sweep.SweptThrough };
    }

    /**
     * Tagged items modified since the last sweep, read window by window.
     *
     * Graph returns a lookup page in no order we can rely on, so a page that comes back FULL says only
     * that the window holds too much. It is read again with the widest page Graph allows, and if that is
     * full too the window is halved; the upper half is remembered and read once the lower one is done. A
     * window that comes back short was read completely, and only then does the sweep position move past it.
     *
     * THE ONE WINDOW THAT IS LEFT UNREAD. A window already one second wide that still fills the widest
     * page cannot be narrowed. Waiting there would stop the sweep for good, and every later tag on the
     * connection with it, so the sweep keeps what the page returned, says which instant may hold more,
     * and moves on. Missing those items fails closed (they are not captured); missing everything after
     * them would not be recoverable.
     */
    private async sweep(
        plugin: BaseActivitySyncProvider,
        query: ActivitySourceQuery,
        policy: TaggedPolicy,
        windowItems: readonly NormalizedItem[],
    ): Promise<{ Items: NormalizedItem[]; Issues: string[]; SweptThrough: Date | null; Failure?: string }> {
        const now = this.Now();
        // A FIRST RUN HAS NOTHING TO SWEEP: with no watermark the window read covers every message, tagged
        // or not. Its position is the newest change it actually READ (Exchange's clock, not ours), so the
        // next sweep catches every tag made after the read.
        const recorded = policy.SweptThrough ?? query.Since;
        if (recorded === null) return { Items: [], Issues: [], SweptThrough: newestModified(windowItems) };
        const limits = ResolveActivitySyncLimits();
        let from = new Date(recorded.getTime() - limits.Tuning.SweepOverlapMs);
        let to = now;
        let limit = query.Limit;
        const later: Date[] = []; // upper bounds of the halves set aside, narrowest last
        const items: NormalizedItem[] = [];
        const issues: string[] = [];
        for (let request = 0; request < limits.ResourceGuards.MaxSweepRequests; request++) {
            const page = await plugin.Fetch({ ...query, Limit: limit, Lookup: { Kind: 'Tagged', Tag: policy.Tag, ModifiedSince: from, ModifiedBefore: to } });
            if (page.Failed) return { Items: [], Issues: [], SweptThrough: null, Failure: `Late-tag sweep failed: ${page.Issues.join(' | ')}` };
            issues.push(...page.Issues);
            if (page.Capped && limit < SWEEP_WIDE_PAGE) {
                limit = SWEEP_WIDE_PAGE;
                continue;
            }
            const half = Math.floor((to.getTime() - from.getTime()) / 2);
            if (page.Capped && half >= MIN_SWEEP_WINDOW_MS) {
                later.push(to);
                to = new Date(from.getTime() + half);
                continue;
            }
            if (page.Capped) issues.push(crowdedInstantIssue(from, to, page.Items.length));
            items.push(...page.Items);
            from = to;
            if (to.getTime() >= now.getTime()) return { Items: items, Issues: issues, SweptThrough: now };
            to = later.pop() ?? now;
        }
        return { Items: items, Issues: [...issues, sweepCutShortIssue(from, recorded)], SweptThrough: from.getTime() > recorded.getTime() ? from : null };
    }

    /**
     * Withdraw captures whose consent is gone. `present` is what the run already read: for the calendar
     * the whole window, so no second read is needed; for mail, every candidate is re-read by Message-ID.
     * `standing` is this run's cleaned standing domains: an item they cover is not withdrawn for losing its tag.
     */
    public async Withdraw(
        plugin: BaseActivitySyncProvider,
        query: ActivitySourceQuery,
        present: readonly NormalizedItem[],
        policy: TaggedPolicy,
        connectionID: string,
        dryRun: boolean,
        store: ConsentStore,
        standing: StandingDomains = new Map(),
    ): Promise<WithdrawResult> {
        const limits = ResolveActivitySyncLimits();
        const maxWithdrawChecks = limits.ResourceGuards.MaxWithdrawChecks;
        const result: WithdrawResult = { Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] };
        const since = new Date(this.Now().getTime() - policy.WithdrawWindowDays * 86_400_000);
        // THE CALENDAR IS NOT RE-READ PER CANDIDATE: this run's read is all it has, so a meeting it did
        // not read (one a calendar backfill passed, or one that left the rolling window) cannot be judged.
        // Only the meetings it read are asked for, by their stable ids: loading the rest filled the cap
        // ahead of meetings that could be judged, loaded every backfilled consent each run for a month,
        // and reported each unread tagged one as missing. Mail re-reads every candidate it loads.
        const readOnly = plugin.Kind !== 'Message';
        if (readOnly && present.length === 0) return result;
        const legacyCalendarIDs =
            plugin.Kind === 'Calendar'
                ? [
                      ...new Set(
                          present.flatMap((i) => {
                              if (typeof i.Raw['seriesMasterId'] !== 'string' || !i.Raw['seriesMasterId']) return [];
                              const rawUid =
                                  typeof i.Raw['iCalUId'] === 'string' && i.Raw['iCalUId'].trim()
                                      ? i.Raw['iCalUId'].trim()
                                      : i.ICalUID?.trim() || i.ExternalID;
                              const legacy = ExternalKey(rawUid);
                              return legacy !== StableExternalId(i, plugin.Kind) ? [legacy] : []; // uuid-compare-ok: external string key
                          }),
                      ),
                  ]
                : [];
        const occurredAtByExternalID = new Map<string, Date>();
        const canonicalICalByExternalID = new Map<string, string>();
        if (plugin.Kind === 'Calendar') {
            for (const i of present) {
                const stableId = StableExternalId(i, plugin.Kind);
                if (i.StartedAt instanceof Date && !Number.isNaN(i.StartedAt.getTime())) {
                    occurredAtByExternalID.set(stableId, i.StartedAt); // uuid-compare-ok: external string key
                }
                const rawUid =
                    typeof i.Raw['iCalUId'] === 'string' && i.Raw['iCalUId'].trim()
                        ? i.Raw['iCalUId'].trim()
                        : i.ICalUID?.trim() || null;
                const canonical = rawUid ? ICalUIDKey(rawUid) : null;
                if (canonical) {
                    canonicalICalByExternalID.set(stableId, canonical); // uuid-compare-ok: external string key
                }
            }
        }
        const loaded = await store.ConsentedActivities({
            ConnectionID: connectionID,
            TypeCode: SURFACE_TYPE_CODE[plugin.Kind],
            ConsentedSince: since,
            ExternalIDs: readOnly ? [...new Set(present.map((i) => StableExternalId(i, plugin.Kind)))] : undefined,
            LegacyExternalIDs: legacyCalendarIDs.length > 0 ? legacyCalendarIDs : undefined,
            OccurredAtByExternalID: occurredAtByExternalID.size > 0 ? occurredAtByExternalID : undefined,
            CanonicalICalUIDByExternalID: canonicalICalByExternalID.size > 0 ? canonicalICalByExternalID : undefined,
            MaxRows: maxWithdrawChecks + 1,
        });
        if (loaded.Failed) {
            result.Issues.push(`Withdrawal skipped: ${loaded.Issue}`);
            return result;
        }
        if (loaded.Value.length > maxWithdrawChecks) {
            result.Issues.push(`More than ${maxWithdrawChecks} consented items in the window; only the newest were checked for a removed tag.`);
        }
        const candidates = loaded.Value.slice(0, maxWithdrawChecks);
        if (candidates.length === 0) return result;

        const seen = await this.currentState(plugin, query, present, candidates, policy);
        if ('Issue' in seen) {
            result.Issues.push(seen.Issue);
            return result;
        }
        result.Issues.push(...seen.Issues);
        const chosen = ChooseWithdrawals(candidates, seen.Items, policy.Tag, {
            SkipTag: policy.SkipTag,
            Standing: standing,
            Kind: plugin.Kind,
            StandingIgnoresSensitivity: policy.StandingIgnoresSensitivity,
        });
        result.Unknown = chosen.Unknown;

        // H1 + H2 + H3 + M6: Carry per-occurrence identity (OccurredAt, raw iCalUId, and non-recurring flag)
        // into ConsentedElsewhere in parallel across disjoint batches so non-recurring reschedules match
        // another mailbox's consent/exclusion while recurring occurrences remain strictly date-isolated.
        const keptCandidateKeys = new Set<string>();
        const batches: ConsentRecord[][] = [];
        for (const row of chosen.Rows) {
            let placed = false;
            for (const batch of batches) {
                if (!batch.some((b) => b.ExternalID === row.ExternalID)) { // uuid-compare-ok: external string key
                    batch.push(row);
                    placed = true;
                    break;
                }
            }
            if (!placed) batches.push([row]);
        }
        const elsewhereResults = await Promise.all(
            batches.map(async (batch) => {
                const occurredAtByExternalID = new Map<string, Date>();
                const rawUidByExternalID = new Map<string, string>();
                const nonRecurringExternalIDs = new Set<string>();
                for (const row of batch) {
                    const cKey = withdrawalCandidateKey(row, plugin.Kind);
                    const matchedItem = seen.Items.get(cKey) ?? seen.Items.get(row.ExternalID); // uuid-compare-ok: external string key
                    const isRecurring =
                        Boolean(row.ExternalThreadID?.trim()) ||
                        (typeof matchedItem?.Raw['seriesMasterId'] === 'string' && Boolean(matchedItem.Raw['seriesMasterId'])) ||
                        /@\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z$/.test(row.ExternalID);
                    if (plugin.Kind === 'Calendar' && !isRecurring) {
                        nonRecurringExternalIDs.add(row.ExternalID); // uuid-compare-ok: external string key
                    }
                    // For non-recurring meetings that moved, prefer current item's StartedAt; for recurring
                    // occurrences, preserve the occurrence timestamp.
                    if (!isRecurring && matchedItem?.StartedAt instanceof Date && !Number.isNaN(matchedItem.StartedAt.getTime())) {
                        occurredAtByExternalID.set(row.ExternalID, matchedItem.StartedAt); // uuid-compare-ok: external string key
                    } else if (row.OccurredAt instanceof Date && !Number.isNaN(row.OccurredAt.getTime())) {
                        occurredAtByExternalID.set(row.ExternalID, row.OccurredAt); // uuid-compare-ok: external string key
                    } else if (matchedItem?.StartedAt instanceof Date && !Number.isNaN(matchedItem.StartedAt.getTime())) {
                        occurredAtByExternalID.set(row.ExternalID, matchedItem.StartedAt); // uuid-compare-ok: external string key
                    }
                    const rawUid =
                        (typeof matchedItem?.Raw['iCalUId'] === 'string' && matchedItem.Raw['iCalUId'].trim()
                            ? matchedItem.Raw['iCalUId'].trim()
                            : matchedItem?.ICalUID?.trim()) ||
                        ExtractRawICalUIdFromDetails(row.Details);
                    if (rawUid) {
                        rawUidByExternalID.set(row.ExternalID, rawUid); // uuid-compare-ok: external string key
                    }
                }
                const res = await store.ConsentedElsewhere(
                    batch.map((r) => r.ExternalID),
                    connectionID,
                    occurredAtByExternalID.size > 0 ? occurredAtByExternalID : undefined,
                    rawUidByExternalID.size > 0 ? rawUidByExternalID : undefined,
                    nonRecurringExternalIDs.size > 0 ? nonRecurringExternalIDs : undefined,
                );
                return { batch, res };
            }),
        );
        for (const { batch, res: elsewhere } of elsewhereResults) {
            if (elsewhere.Failed) {
                result.Issues.push(`Withdrawal skipped: ${elsewhere.Issue}`);
                return result;
            }
            for (const row of batch) {
                if (elsewhere.Value.has(row.ExternalID)) { // uuid-compare-ok: external string key
                    keptCandidateKeys.add(withdrawalCandidateKey(row, plugin.Kind));
                }
            }
        }
        result.Revoked = chosen.Rows.flatMap((r) => {
            const item = seen.Items.get(withdrawalCandidateKey(r, plugin.Kind)) ?? seen.Items.get(r.ExternalID); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
            return item ? [item] : [];
        });
        const kept = chosen.Rows.filter((r) => keptCandidateKeys.has(withdrawalCandidateKey(r, plugin.Kind)));
        for (const row of chosen.Rows.filter((r) => !keptCandidateKeys.has(withdrawalCandidateKey(r, plugin.Kind)))) {
            const issue = dryRun ? null : await store.Withdraw(row.ActivityID);
            if (issue) result.Issues.push(issue);
            else result.Withdrawn++;
        }
        if (result.Withdrawn > 0) {
            const why = policy.SkipTag ? `whose "${policy.Tag}" tag was removed or that now carry "${policy.SkipTag}"` : `whose "${policy.Tag}" tag was removed`;
            result.Issues.push(`${dryRun ? 'Would withdraw' : 'Withdrew'} ${result.Withdrawn} item(s) ${why}.`);
        }
        if (kept.length > 0) result.Issues.push(`${kept.length} untagged item(s) were kept because another mailbox also consented to them.`);
        if (result.Unknown > 0) {
            result.Issues.push(
                `${result.Unknown} tagged item(s) could not be found in the mailbox, or now rest on standing consent whose ` +
                    `${policy.StandingIgnoresSensitivity ? 'message class' : 'Private mark'} could not be read, and were kept, not withdrawn.`,
            );
        }
        return result;
    }

    /** The candidates as they are now. A re-read that came back cut off proves nothing, so it is refused. */
    private async currentState(
        plugin: BaseActivitySyncProvider,
        query: ActivitySourceQuery,
        present: readonly NormalizedItem[],
        candidates: readonly ConsentRecord[],
        policy: TaggedPolicy,
    ): Promise<{ Items: Map<string, NormalizedItem>; Issues: string[] } | { Issue: string }> {
        const seen = new Map<string, NormalizedItem>();
        const keep = (item: NormalizedItem): void => {
            const stable = StableItem(item, plugin.Kind);
            seen.set(stable.ExternalID, PreferTaggedCopy(seen.get(stable.ExternalID), stable, policy.Tag, policy.SkipTag, policy.StandingIgnoresSensitivity)); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        };
        present.forEach(keep);
        if (plugin.Kind !== 'Message') {
            // H1 + H3: Index each Calendar candidate under its occurrence-scoped key (`ExternalID\0OccurredAtMs`)
            // matching case-insensitively and across ±60s timestamp drift so 30s shifts or UID casing changes
            // never prevent withdrawal while keeping recurring occurrences strictly isolated.
            if (plugin.Kind === 'Calendar') {
                for (const candidate of candidates) {
                    const cKey = withdrawalCandidateKey(candidate, plugin.Kind);
                    const candidateMs = candidate.OccurredAt instanceof Date && !Number.isNaN(candidate.OccurredAt.getTime())
                        ? candidate.OccurredAt.getTime()
                        : null;
                    const candidateIsRecurring =
                        Boolean(candidate.ExternalThreadID?.trim()) ||
                        /@\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z$/.test(candidate.ExternalID);
                    const asciiLower = (s: string): string => s.replace(/[A-Z]/g, (c) => c.toLowerCase());
                    const candidateCanonical =
                        ICalUIDKey(candidate.ICalUID) ??
                        ICalUIDKey(ExtractRawICalUIdFromDetails(candidate.Details));
                    const matching = present.filter((item) => {
                        const stableId = StableExternalId(item, plugin.Kind);
                        const rawUid = typeof item.Raw['iCalUId'] === 'string' && item.Raw['iCalUId'].trim()
                            ? item.Raw['iCalUId'].trim()
                            : item.ICalUID?.trim() || item.ExternalID;
                        const itemIsRecurring =
                            typeof item.Raw['seriesMasterId'] === 'string' && Boolean(item.Raw['seriesMasterId']);
                        const isDirect = asciiLower(stableId) === asciiLower(candidate.ExternalID); // uuid-compare-ok: ASCII case-insensitive external string key
                        const itemCanonical = ICalUIDKey(rawUid);
                        const canonicalMatched = Boolean(
                            itemCanonical && candidateCanonical && itemCanonical === candidateCanonical,
                        ); // uuid-compare-ok: canonical ICalUID
                        const timestamps: number[] = [item.StartedAt.getTime()];
                        if (candidateMs !== null && !timestamps.includes(candidateMs)) timestamps.push(candidateMs);
                        const uidCheck = VerifyRawUidMatchesDetailKeyDetailed(rawUid, candidate.ExternalID, timestamps);
                        if (!isDirect && !uidCheck.Matched && !canonicalMatched) return false;
                        // H6: Hash truncation alone (>400 chars) does NOT establish recurrence!
                        const requiresOccurrenceMatch =
                            candidateIsRecurring || itemIsRecurring || uidCheck.MatchedRecurring;
                        if (requiresOccurrenceMatch && candidateMs !== null) {
                            return Math.abs(item.StartedAt.getTime() - candidateMs) <= ICAL_OCCURRENCE_TOLERANCE_MS;
                        }
                        return true;
                    });
                    if (matching.length === 1) {
                        const stable = StableItem(matching[0], plugin.Kind);
                        seen.set(cKey, { ...stable, ExternalID: candidate.ExternalID }); // uuid-compare-ok: external string key
                    }
                }
            }
            return { Items: seen, Issues: [] };
        }
        const issues: string[] = [];
        const rereadBatch = ResolveActivitySyncLimits().Tuning.RereadBatchSize;
        const ids = candidates.map(RereadMessageId);
        for (let i = 0; i < ids.length; i += rereadBatch) {
            const reread = await plugin.Fetch({ ...query, Lookup: { Kind: 'MessageIds', MessageIds: ids.slice(i, i + rereadBatch) } });
            if (reread.Failed) return { Issue: `Could not re-read consented items, so none were withdrawn: ${reread.Issues.join(' | ')}` };
            if (reread.Capped) return { Issue: 'A re-read of consented items came back cut off, so none were withdrawn this run.' };
            issues.push(...reread.Issues);
            reread.Items.forEach(keep);
        }
        return { Items: seen, Issues: [...new Set(issues)] };
    }
}

/** What withdrawal needs beyond the tag. All optional: without them it decides as a tag-only connection. */
export interface WithdrawalRules {
    /** The "never log this" category. A capture read carrying it is withdrawn, however it was captured. */
    SkipTag?: string | null;
    /** This run's standing domains. An item they cover keeps its consent when its tag is removed. */
    Standing?: StandingDomains;
    Kind?: ActivitySourceKind;
    /**
     * `ConsentPolicy.StandingIgnoresSensitivity`: standing consent still holds for an item now marked
     * Private, so removing its tag does not withdraw it. Absent: false, the stricter rule.
     */
    StandingIgnoresSensitivity?: boolean;
}

/**
 * Which consented captures lose their consent.
 *
 * ANY capture whose item was read and now carries the skip tag. A TAGGED capture whose item was read
 * and has neither the tag nor standing consent now. A PROVEN capture whose proving message (`Via`, from
 * its reason) is being withdrawn, unless the item has consent of its own now; this follows the actual
 * reply chain, not the whole conversation, and settles chains of replies in rounds. A tagged capture
 * that could not be read is counted Unknown and kept. A STANDING capture (its reason starts
 * `Standing consent`) is touched by the skip tag only: nothing here re-asks whether its domain is
 * still on a source's list.
 */
export function ChooseWithdrawals(
    candidates: readonly ConsentRecord[],
    seen: ReadonlyMap<string, NormalizedItem>,
    tag: string,
    rules: WithdrawalRules = {},
): { Rows: ConsentRecord[]; Unknown: number } {
    const kind = rules.Kind ?? 'Message';
    const read = (r: ConsentRecord): NormalizedItem | undefined => {
        const cKey = withdrawalCandidateKey(r, kind);
        const exact = seen.get(cKey);
        if (exact !== undefined) return exact;
        const fallback = seen.get(r.ExternalID); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        if (!fallback) return undefined;
        // H1: On Calendar surfaces, never bind an unread recurring occurrence to a different date's item.
        if (
            kind === 'Calendar' &&
            r.OccurredAt instanceof Date &&
            !Number.isNaN(r.OccurredAt.getTime()) &&
            fallback.StartedAt instanceof Date &&
            !Number.isNaN(fallback.StartedAt.getTime()) &&
            (r.ExternalThreadID?.trim() || (typeof fallback.Raw['seriesMasterId'] === 'string' && fallback.Raw['seriesMasterId'])) &&
            Math.abs(fallback.StartedAt.getTime() - r.OccurredAt.getTime()) > ICAL_OCCURRENCE_TOLERANCE_MS
        ) {
            return undefined;
        }
        return fallback;
    };
    // 'Unknown': standing consent would cover the item, but its Private mark could not be read now. That
    // is not evidence consent is gone, so the capture is kept (the header's rule for anything unread).
    const consentedNow = (r: ConsentRecord): boolean | 'Unknown' => {
        const item = read(r);
        if (item === undefined) return false;
        if (HasTag(item.Raw, tag)) return true;
        if (!rules.Standing || StandingMatch(item, rules.Standing) === null) return false;
        const ignoresSensitivity = rules.StandingIgnoresSensitivity === true;
        if (MarkUnreadable(item.Raw, kind, ignoresSensitivity) !== null) return 'Unknown';
        return StandingRefusal(item.Raw, kind, ignoresSensitivity) === null;
    };
    let unknown = 0;
    const gone = new Set<string>();
    for (const r of candidates) {
        const item = read(r);
        if (item !== undefined && rules.SkipTag && HasTag(item.Raw, rules.SkipTag)) gone.add(withdrawalCandidateKey(r, kind));
    }
    for (const r of candidates.filter((c) => c.Reason.startsWith(REASON_TAGGED))) {
        const now = read(r) === undefined ? 'Unknown' : consentedNow(r);
        if (now === 'Unknown') unknown++;
        else if (!now) gone.add(withdrawalCandidateKey(r, kind));
    }
    const proven = candidates.filter((c) => c.Reason.startsWith(REASON_PROVEN));
    for (let round = 0; round < proven.length; round++) {
        // `Via` is the proving Message-ID as the headers named it; `gone` holds stored keys.
        const next = proven.filter((r) => !gone.has(withdrawalCandidateKey(r, kind)) && consentedNow(r) === false && gone.has(ExternalKey(ViaOf(r.Reason) ?? ''))); // uuid-compare-ok: an RFC Message-ID / iCalUId / conversation id, not a UUID
        if (next.length === 0) break;
        next.forEach((r) => gone.add(withdrawalCandidateKey(r, kind)));
    }
    return { Rows: candidates.filter((c) => gone.has(withdrawalCandidateKey(c, kind))), Unknown: unknown };
}

function withdrawalCandidateKey(record: ConsentRecord, kind: ActivitySourceKind): string {
    if (kind === 'Calendar' && record.OccurredAt instanceof Date && !Number.isNaN(record.OccurredAt.getTime())) {
        return `${record.ExternalID}\u0000${record.OccurredAt.getTime()}`;
    }
    return record.ExternalID;
}

/**
 * The Message-ID to ask Graph for when re-reading a stored capture: its key, unless the key was cut to fit
 * the column ({@link IsHashedExternalKey}), in which case the full Message-ID is read from the stored payload.
 *
 * The writer stores the payload as JSON with its `internetMessageId`, so the fallback to the key is for a
 * payload changed by hand. Asking by the key finds nothing, and the capture then counts as not read: a
 * tagged capture is kept as Unknown, and a proven one follows its proving message (`ChooseWithdrawals`).
 */
export function RereadMessageId(record: ConsentRecord): string {
    if (!IsHashedExternalKey(record.ExternalID) || !record.Details) return record.ExternalID;
    const raw = parsedDetails(record.Details);
    const full = raw ? InternetMessageId(raw) : null;
    return full !== null && ExternalKey(full) === record.ExternalID ? full : record.ExternalID; // uuid-compare-ok: an RFC Message-ID, not a UUID
}

/** `Activity.Details` as an object, or null when it is not a JSON object. */
function parsedDetails(details: string): Record<string, unknown> | null {
    let raw: unknown;
    try {
        raw = JSON.parse(details);
    } catch (e) {
        if (e instanceof SyntaxError) return null;
        throw e;
    }
    return raw !== null && typeof raw === 'object' && !Array.isArray(raw) ? (raw as Record<string, unknown>) : null;
}

/** The Message-ID a proven capture was proven by: the last `<...>` in its reason. */
export function ViaOf(reason: string): string | null {
    const ids = reason.match(/<[^<>\s]+>/g);
    return ids ? ids[ids.length - 1] : null;
}

/** The sweep stepped past a window it could not read whole. Says where, so the owner can look. */
function crowdedInstantIssue(from: Date, to: Date, read: number): string {
    return (
        `More tagged items changed between ${from.toISOString()} and ${to.toISOString()} than one read returns ` +
        `(${SWEEP_WIDE_PAGE}). ${read} were read; the rest may have been missed and are not captured. ` +
        'Changing such an item again (re-applying the tag) lets a later run read it.'
    );
}

/** The request budget ran out before the present. Says whether the next run starts further on or not. */
function sweepCutShortIssue(from: Date, recorded: Date): string {
    const maxRequests = ResolveActivitySyncLimits().ResourceGuards.MaxSweepRequests;
    const next =
        from.getTime() > recorded.getTime()
            ? `the next run continues from ${from.toISOString()}`
            : `it read no further than its recorded position (${recorded.toISOString()}), so the next run starts from the same place`;
    return `The late-tag sweep did not reach the present in ${maxRequests} reads; ${next}.`;
}

function newestModified(items: readonly NormalizedItem[]): Date | null {
    let newest: number | null = null;
    for (const item of items) {
        const raw = item.Raw['lastModifiedDateTime'];
        const at = typeof raw === 'string' ? Date.parse(raw) : NaN;
        if (!Number.isNaN(at) && (newest === null || at > newest)) newest = at;
    }
    return newest === null ? null : new Date(newest);
}

function missingAncestors(items: readonly NormalizedItem[], tag: string): string[] {
    const maxRefs = ResolveActivitySyncLimits().ResourceGuards.MaxAncestorReferences;
    const have = new Set(items.map((i) => InternetMessageId(i.Raw)).filter(Boolean));
    const wanted = items.filter((i) => HasTag(i.Raw, tag)).flatMap((i) => ReplyReferences(i.Raw).slice(-maxRefs));
    return [...new Set(wanted)].filter((id) => !have.has(id));
}

/**
 * What THIS connection consented to on earlier runs, among the messages the batch names in its reply
 * headers. Looked up by Message-ID, not by conversation: proof is by headers, and a reply whose subject
 * changed lands in a new conversation while still answering a consented message.
 */
async function loadPrior(
    items: readonly NormalizedItem[],
    connectionID: string,
    typeCode: string,
    store: ConsentStore,
): Promise<{ Failed: false; Value: Map<string, ConsentedMessage> } | { Failed: true; Issue: string }> {
    const maxRefs = ResolveActivitySyncLimits().ResourceGuards.MaxAncestorReferences;
    const prior = new Map<string, ConsentedMessage>();
    const named = [...new Set(items.flatMap((i) => ReplyReferences(i.Raw).slice(-maxRefs)))];
    if (named.length === 0) return { Failed: false, Value: prior };
    // Stored under its key, named in headers in full: a Message-ID longer than the column is looked up by
    // ExternalKey and handed back under the Message-ID the batch names, which is what the grants match.
    const byKey = new Map(named.map((id) => [ExternalKey(id), id] as const));
    const res = await store.ConsentedActivities({ ConnectionID: connectionID, TypeCode: typeCode, ExternalIDs: [...byKey.keys()] });
    if (res.Failed) return { Failed: true, Issue: res.Issue };
    for (const r of res.Value) {
        const messageId = byKey.get(r.ExternalID) ?? r.ExternalID; // uuid-compare-ok: an RFC Message-ID / iCalUId, not a UUID
        prior.set(messageId, { MessageId: messageId, Participants: ParticipantsFromDetails(r.Details) });
    }
    return { Failed: false, Value: prior };
}

/**
 * The addresses on a stored Graph payload (`Activity.Details`), as the mapper reads them: `from`, or
 * `sender` when `from` is absent, plus To and Cc. Never BCC.
 */
export function ParticipantsFromDetails(details: string | null): string[] {
    if (!details) return [];
    let raw: Record<string, unknown>;
    try {
        raw = JSON.parse(details) as Record<string, unknown>;
    } catch {
        // Details is written by this package as JSON.stringify(Raw). Unreadable means hand-edited; an
        // empty list makes any outbound reply to it look like it adds recipients, which fails closed.
        return [];
    }
    const out: string[] = [];
    const grab = (r: unknown): void => {
        const address = (r as { emailAddress?: { address?: unknown } })?.emailAddress?.address;
        if (typeof address === 'string' && address.trim()) out.push(address.trim().toLowerCase());
    };
    grab(raw['from'] ?? raw['sender']);
    for (const key of ['toRecipients', 'ccRecipients']) {
        const list = raw[key];
        if (Array.isArray(list)) list.forEach(grab);
    }
    return out;
}

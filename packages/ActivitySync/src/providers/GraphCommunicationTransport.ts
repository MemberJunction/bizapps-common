/**
 * The live transport: MJ's Communication MS Graph provider, with credentials from MJ's Credentials
 * engine.
 *
 * WRAPS, DOES NOT REIMPLEMENT. `BaseActivitySyncProvider` already states the rule — "Providers WRAP
 * existing plumbing rather than reinventing transport: MJ Communication providers for Gmail and
 * Microsoft Graph" — and this is that rule finally being followed. MJ's `MSGraphProvider` already
 * owns token acquisition (`ClientSecretCredential`), the client cache, paging and `$filter`
 * construction. Rebuilding any of it here would fork behaviour MJ maintains.
 *
 * WHY IT READS SourceData RATHER THAN Messages. `GetMessagesResult.Messages` is MJ's normalized
 * shape, and it is lossy for this purpose: `GetMessages` sets `To` from `replyTo[0]`, which is right
 * for replying and wrong for recording who a message was addressed to. `SourceData` carries Graph's
 * own payload verbatim, which is what `GraphMessageMapper` is written against and what
 * `NormalizedItem.Raw` is meant to preserve.
 *
 * THE CREDENTIAL IS NEVER HELD. It is resolved per fetch and passed straight into the call.
 * `clientSecret` is flagged `isSecret` on the "Azure Service Principal" credential type, so MJ
 * decrypts it at load and it lives only for the duration of the request. It is never logged, never
 * cached on this object, and never interpolated into an issue string.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import type { BaseCommunicationProvider } from '@memberjunction/communication-types';
import type { UserInfo } from '@memberjunction/core';

import {
    CONSENT_MESSAGE_EXPAND,
    EXTENDED_PROPERTY_CONTROL_FILTER,
    ORDINARY_MAIL_FILTER,
    PROBED_ORDINARY,
    PROBED_SENSITIVITY,
    SENSITIVE_MAIL_FILTER,
    type ProbedOrdinary,
    type ProbedSensitivity,
} from '../consent.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from '../limits.config.js';
import type { ActivityLookup, ActivitySourceQuery, RawBatch } from '../types.js';
import type { ActivityMessageTransport } from './MessageTransport.js';

/**
 * The credential type used, BY NAME. "Azure Service Principal" rather than "OAuth2 Client
 * Credentials": both are seeded, but only this one carries `tenantId`, and MJ's `MSGraphProvider`
 * needs a tenant to build its authority URL.
 */
export const GRAPH_CREDENTIAL_TYPE = 'Azure Service Principal';

/** The name MJ registers its Graph communication provider under. Must match its `@RegisterClass`. */
export const GRAPH_COMMUNICATION_PROVIDER = 'Microsoft Graph';

/** What this transport needs from MJ's Credentials engine. */
export interface GraphServicePrincipal {  // case-violation-ok-legacy-back-compat: Legacy exported type contract (>14d) — renaming breaks consumers
    tenantId: string;
    clientId: string;
    clientSecret: string;
}

/**
 * How many requests one mail pass may make while it looks for a date window that fits `Limit`.
 *
 * Each request is one `GetMessages` call of at most `Limit` messages. Halving a window that holds
 * too much converges in about log2(span / fitting width) requests, so this covers a span of decades
 * down to a window of minutes; a pass that runs out says so rather than looping.
 */
export const DEFAULT_MAX_MAIL_REQUESTS = DEFAULT_ACTIVITY_SYNC_LIMITS.ResourceGuards.MaxMailRequests;

/** A window narrower than this that still overflows a page is reported, not narrowed further. */
// ProtocolLimit: Microsoft Graph receivedDateTime OData filter resolves to 1-second (1000 ms) precision.
const MIN_MAIL_WINDOW_MS = 1_000;

/** The slice of MJ's communication provider this uses. Structural, to avoid a hard runtime import. */
export interface GraphMessageReader {
    GetMessages(
        params: {
            Identifier?: string;
            NumMessages: number;
            UnreadOnly?: boolean;
            ReceivedAfter?: Date;
            ReceivedBefore?: Date;
            ContextData?: Record<string, unknown>;
        },
        credentials?: unknown,
    ): Promise<{
        Success: boolean;
        Messages?: unknown[];
        SourceData?: unknown[];
        ErrorMessage?: string;
        AppliedFilters?: { ReceivedAfter?: boolean; ReceivedBefore?: boolean };
    }>;
}

/**
 * COMPILE-TIME PROOF THAT THE STRUCTURAL TYPE ABOVE IS NOT FICTION.
 *
 * `GraphMessageReader` is declared structurally so this package takes no runtime dependency on the
 * Communication provider. The cost of that choice is that nothing checked the shape against MJ: the
 * only value ever assigned to it is a test stub, and that stub is cast with `as unknown as`, which
 * bypasses checking entirely. A drift in MJ's `GetMessages` would therefore have surfaced on the
 * FIRST LIVE CALL and nowhere earlier — the exact class of silent failure this package keeps being
 * designed against.
 *
 * So the compiler is made to check it instead. `@memberjunction/communication-types` is already a
 * declared peer and this is a TYPE-only import, so no runtime dependency is added and these lines
 * emit no JavaScript. If MJ changes the signature, the BUILD breaks here rather than a live sync.
 */
type AssertTrue<T extends true> = T;
export type GraphMessageReaderMatchesMJ = AssertTrue<
    BaseCommunicationProvider extends GraphMessageReader ? true : false
>;

/**
 * How the two collaborators are obtained.
 *
 * Injected rather than imported so this package takes no hard RUNTIME dependency on the
 * Communication or Credentials engines — a host that syncs only fixtures should not have to install
 * either. Both are peer dependencies, for their types.
 */
export interface GraphTransportDeps {
    ResolveCredential(): Promise<GraphServicePrincipal>;
    ResolveProvider(): Promise<GraphMessageReader>;
    ContextUser?: UserInfo;
}

export class GraphCommunicationTransport implements ActivityMessageTransport {
    public readonly Describe = 'Microsoft Graph (live, via MJ Communication)';
    public readonly IsLive = true;

    public constructor(
        private readonly Deps: GraphTransportDeps,
        private readonly MaxRequests: number = ResolveActivitySyncLimits().ResourceGuards.MaxMailRequests,
        /** Injectable so a test can pin the end of the window without freezing global time. */
        private readonly Now: () => Date = () => new Date(),
    ) {}

    public async Fetch(query: ActivitySourceQuery): Promise<RawBatch> {
        const issues: string[] = [];

        const credential = await this.Deps.ResolveCredential();
        const missing = (['tenantId', 'clientId', 'clientSecret'] as const).filter(
            (k) => !String(credential?.[k] ?? '').trim(),
        );
        if (missing.length > 0) {
            // Field NAMES are reported, never values. The names are what an operator needs in order
            // to fix it, and one of the values is a secret.
            throw new Error(
                `The "${GRAPH_CREDENTIAL_TYPE}" credential is missing required field(s): ${missing.join(', ')}. ` +
                    'Complete it in MJ before enabling live fetch.',
            );
        }

        const provider = await this.Deps.ResolveProvider();
        if (query.Lookup) {
            return this.lookup(provider, credential, query, query.Lookup);
        }
        const drain = await this.drain(provider, credential, query);
        return this.toBatch(drain, query, issues);
    }

    /**
     * Read the mailbox OLDEST WINDOW FIRST, so a backlog larger than one page still drains (#308).
     *
     * WHY NOT ONE REQUEST. MJ's `GetMessages` sends `$top` with no `$orderby` and no paging, so one
     * request of `Limit` returns the newest `Limit` messages. When more than that arrived since the
     * watermark, the watermark was withheld and the next run sent the same request and got the same
     * page back: the older mail was never read on any run.
     *
     * HOW. `ReceivedAfter`/`ReceivedBefore` (inclusive, Graph `ge`/`le`) bound a window starting at
     * the watermark. A window whose page comes back SHORT holds nothing more, so everything received
     * up to its end has been read and the next window starts there, twice as wide. A FULL page says
     * only that the window holds too much, whatever order Graph returned it in, so the window is
     * narrowed and read again. Progress is kept across runs through the watermark itself: a pass that
     * stops before reaching now reports `ReadThrough`, the end of the last window it drained.
     *
     * Messages from a full page are not kept. Drained windows are kept only while their total stays
     * within `Limit`, so a pass never returns more than one page's worth.
     */
    private async drain(
        provider: GraphMessageReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
    ): Promise<MailDrain> {
        const now = this.Now();
        const state: MailDrain = { Drained: [], FirstPage: [], ReadThrough: null, Requests: 0, Stop: 'Budget', Issues: [] };
        const seen = new Set<string>();
        let cursor = query.Since ?? new Date(0);
        let width = Math.max(now.getTime() - cursor.getTime(), MIN_MAIL_WINDOW_MS);
        while (state.Requests < this.MaxRequests) {
            const hi = new Date(cursor.getTime() + width);
            const open = hi.getTime() >= now.getTime();
            const after = cursor.getTime() > 0 ? cursor : undefined;
            const page = await this.readPage(provider, credential, query, after, open ? undefined : hi);
            state.Requests++;
            if (state.Requests === 1) state.FirstPage = page.Payloads;
            const full = page.Payloads.length >= query.Limit;
            if (!full && (open || page.Bounded)) {
                // Drained: everything in this window is on this page. Taken only while the pass stays
                // within Limit; past that the window is left for the next run, which starts here.
                const merged = keepNew(state.Drained, page.Payloads, seen);
                if (merged.length > query.Limit) return state;
                state.Drained = merged;
                if (page.Issue) state.Issues.push(page.Issue);
                if (open) return { ...state, Stop: 'CaughtUp' };
                state.ReadThrough = hi;
                cursor = hi;
                width *= 2;
                continue;
            }
            if (!page.Bounded) return { ...state, Stop: 'Unbounded' };
            width = narrowedWidth(cursor, open ? now : hi, page.Payloads);
            if (width < MIN_MAIL_WINDOW_MS) return { ...state, Stop: 'Crowded', CrowdedAt: cursor };
        }
        return state;
    }

    /**
     * A lookup is one filtered read per request, not a drained window. Message-IDs go in groups of
     * `MESSAGE_ID_BATCH` so the OData filter stays well inside Graph's restriction limits.
     *
     * `Expand` asks for the reply headers, sensitivity and message class (`CONSENT_MESSAGE_EXPAND`).
     * An MJ build whose `GetMessages` does not forward it returns the messages without them; the
     * consent pass reports that, and grants no continuation it cannot prove.
     */
    private async lookup(
        provider: GraphMessageReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        request: ActivityLookup,
    ): Promise<RawBatch> {
        const batchSize = ResolveActivitySyncLimits().Tuning.MessageIdBatchSize;
        const filters =
            request.Kind === 'Tagged'
                ? [TaggedFilter(request.Tag, request.ModifiedSince, request.ModifiedBefore ?? null)]
                : request.Kind === 'MessageIds'
                  ? MessageIdFilters(request.MessageIds, batchSize, MESSAGE_ID_FILTER_CHARS)
                  : chunk(request.ConversationIds, batchSize).map(ConversationFilter);
        const payloads: Record<string, unknown>[] = [];
        const issues: string[] = [];
        let capped = false;
        for (const filter of filters) {
            const result = await provider.GetMessages(
                { Identifier: query.Mailbox, NumMessages: query.Limit, ContextData: { Filter: filter, Expand: CONSENT_MESSAGE_EXPAND } },
                { ...credential, accountEmail: query.Mailbox, disableEnvironmentFallback: true },
            );
            if (!result?.Success) {
                throw new Error(result?.ErrorMessage?.trim() || `Graph returned no result for the ${request.Kind} lookup on "${query.Mailbox}".`);
            }
            const page = (result.SourceData ?? []) as Record<string, unknown>[];
            const full = page.length >= query.Limit;
            capped = capped || full;
            // A tagged item is captured for its tag whatever its mark, so the late-tag sweep is never probed.
            const probe = query.ReadPrivateMarks === true && request.Kind !== 'Tagged' && !full;
            const marked = probe ? await this.readPrivateMarks(provider, credential, query, page, { Filter: filter }) : { Payloads: page, Issue: null };
            if (marked.Issue) issues.push(marked.Issue);
            payloads.push(...marked.Payloads);
        }
        return { Payloads: payloads, Issues: issues, Capped: capped };
    }

    /**
     * One `GetMessages` request, and whether Graph applied the bounds it was sent.
     *
     * `accountEmail` IS REQUIRED BY MJ. `MSGraphProvider.resolveCredentials` validates four fields —
     * tenantId, clientId, clientSecret AND accountEmail — before it does anything, and the "Azure
     * Service Principal" credential carries only the first three. The request path already targets
     * `Identifier`, so the value here only satisfies validation, and the mailbox named in the query
     * is the one correct value per connection, where a host-wide environment variable could never be.
     *
     * `disableEnvironmentFallback` MAKES THE HEADER'S PROMISE ENFORCED. MJ resolves each field as
     * "the value passed, else the AZURE_* environment variable". Without this flag a credential with
     * a blank field would silently borrow the host's, and read whatever mailbox THAT points at.
     *
     * A BOUND GRAPH IGNORED IS NOT A BOUND. MJ documents that a provider unable to filter by date
     * returns unfiltered results rather than failing; `AppliedFilters` is how that is told apart.
     */
    private async readPage(
        provider: GraphMessageReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        after: Date | undefined,
        before: Date | undefined,
    ): Promise<{ Payloads: Record<string, unknown>[]; Bounded: boolean; Issue: string | null }> {
        const result = await provider.GetMessages(
            {
                Identifier: query.Mailbox,
                NumMessages: query.Limit,
                ReceivedAfter: after,
                ReceivedBefore: before,
                ContextData: { Expand: CONSENT_MESSAGE_EXPAND },
            },
            { ...credential, accountEmail: query.Mailbox, disableEnvironmentFallback: true },
        );
        if (!result?.Success) {
            throw new Error(result?.ErrorMessage?.trim() || `Graph returned no result for mailbox "${query.Mailbox}".`);
        }
        const applied = result.AppliedFilters;
        const bounded =
            (!after || applied?.ReceivedAfter === true) && (!before || applied?.ReceivedBefore === true);
        const payloads = (result.SourceData ?? []) as Record<string, unknown>[];
        // A FULL page is never kept as a drained window (the drain narrows and reads again), so its
        // marks would be thrown away. It is used only as the capped fallback, where its mail stays
        // unmarked and standing consent fails closed on it, as it did before the probe existed.
        if (payloads.length >= query.Limit || query.ReadPrivateMarks !== true) return { Payloads: payloads, Bounded: bounded, Issue: null };
        // An OPEN window (no upper bound) is closed at the END OF THE SECOND of the newest message read, so
        // mail arriving between the requests cannot fill a probe page. Not at the newest time itself: Graph
        // shows `receivedDateTime` in whole seconds but filters on the stored instant, so `le 09:00:00` left
        // out a bounce received at 09:00:00.6 (live, 2026-12-02), and the control then refused the window.
        const newest = before ? undefined : newestReceived(payloads);
        const probeBefore = before ?? (newest ? new Date(newest.getTime() + MIN_MAIL_WINDOW_MS - 1) : undefined);
        const marked = await this.readPrivateMarks(provider, credential, query, payloads, { ReceivedAfter: after, ReceivedBefore: probeBefore });
        return { Payloads: marked.Payloads, Bounded: bounded, Issue: marked.Issue };
    }

    /**
     * Learn the Private mark of mail that came back WITHOUT its extended properties, and whether it is
     * ordinary email, by asking for them.
     *
     * MJ 6.2's `GetMessages` drops `ContextData.Expand` (MJ#6728 is on `next` only), so PidTagSensitivity
     * and the message class never arrive: every standing grant on mail is refused as unreadable, and a
     * bounce or an automatic reply cannot be told from a person's mail. It DOES AND `ContextData.Filter`
     * into `$filter`. So this sends requests with the SAME scope as the read (same date bounds, or the
     * same lookup filter) plus a filter of its own, and each unread payload is returned with
     * {@link PROBED_SENSITIVITY} and {@link PROBED_ORDINARY} set:
     *
     *   1. SENSITIVITY ({@link SENSITIVE_MAIL_FILTER}): the sensitive messages of the scope. A message of
     *      the read that is not in it is Normal, once step 3 has passed.
     *   2. ORDINARY ({@link ORDINARY_MAIL_FILTER}): the messages of class `IPM.Note`. Read by PRESENCE:
     *      a message not in it is `Other` and standing consent refuses it, so this answer fails closed
     *      by itself (Graph refuses `startswith` and `or` here, so "which are automatic?" cannot be asked).
     *   3. CONTROL ({@link EXTENDED_PROPERTY_CONTROL_FILTER}): every message with a message class, which
     *      is every message. It must return every message the read did. Both answers turn an absence into
     *      a verdict (Normal; `Other`), so without this check an answer emptied by a filter Graph did not
     *      evaluate as written would mark Private mail Normal, and a message that moved folder would be
     *      refused for good as automatic mail.
     *
     * THE CONTROL RUNS LAST, ON PURPOSE. Answers are matched on Graph's `id`, which changes when a
     * message moves folder (MJ 6.2 asks for no ImmutableId). A Private message moved or deleted after the
     * read is absent from the sensitivity answer under the id the read saw. With the control last, that
     * same move makes the control miss the id, so the mail is refused. An id the control still returns
     * was the same message, under the same id, throughout every query.
     *
     * An MJ that forwards `$expand` returns the properties, nothing is unread, and no request is made.
     *
     * EVERY DOUBT LEAVES THE MAIL UNMARKED (neither answer is written), which `StandingRefusal` reads as
     * "could not be read": a request failed or threw, the control missed a message, or an answer page
     * came back FULL (cut at `$top`, so the answer may be incomplete; mail that arrived between requests
     * can do this). The mail itself is still returned, because a tag does not depend on the mark, and the
     * returned issue says why automatic capture was refused. A TAGGED bounce is still captured on such a
     * build: the owner chose it, and its class cannot be read to block it.
     *
     * Costs three requests per drained window or lookup page, and only on such a build; `MaxRequests`
     * counts reads, so a pass makes at most four times that.
     *
     * WHEN STANDING CONSENT IGNORES THE MARK (`query.StandingIgnoresSensitivity`), step 1 is skipped and
     * only {@link PROBED_ORDINARY} is written: two requests instead of three. The control still runs,
     * last, for the ORDINARY answer (PR #519 review: #518 asked for ORDINARY alone, which turned a folder
     * move into a permanent exclusion). The same doubts leave the mail unmarked.
     */
    private async readPrivateMarks(
        provider: GraphMessageReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        payloads: Record<string, unknown>[],
        scope: { ReceivedAfter?: Date; ReceivedBefore?: Date; Filter?: string },
    ): Promise<{ Payloads: Record<string, unknown>[]; Issue: string | null }> {
        const unread = payloads.filter((p) => !Array.isArray(p['singleValueExtendedProperties']));
        if (unread.length === 0) return { Payloads: payloads, Issue: null };
        // With standing consent ignoring the mark, only the class is wanted, so no sensitivity query.
        const classOnly = query.StandingIgnoresSensitivity === true;
        const refused = (why: string) => ({
            Payloads: payloads,
            Issue:
                `Could not read the ${classOnly ? 'message class' : 'Private mark'} of ${unread.length} message(s) in "${query.Mailbox}": ${why} ` +
                'Their extended properties did not come back (an MJ Graph provider that does not forward ContextData.Expand), ' +
                'so standing consent could not decide them; they are left for the next run. Tagged items are unaffected.',
        });

        let sensitive: Set<string> | null = null;
        if (!classOnly) {
            const answer = await this.scopedIds(provider, credential, query, scope, SENSITIVE_MAIL_FILTER);
            if ('Failure' in answer) return refused(`the sensitivity query ${answer.Failure}.`);
            if (answer.Full) return refused(`the sensitivity query returned a full page of ${query.Limit}, so the answer may be incomplete.`);
            sensitive = answer.Ids;
        }

        const ordinary = await this.scopedIds(provider, credential, query, scope, ORDINARY_MAIL_FILTER);
        if ('Failure' in ordinary) return refused(`the ordinary-email query ${ordinary.Failure}.`);
        if (ordinary.Full) return refused(`the ordinary-email query returned a full page of ${query.Limit}, so the answer may be incomplete.`);

        // AFTER every answer; see "THE CONTROL RUNS LAST" above. It runs with the opt-in too: ORDINARY is
        // read by presence, so without it a message that moved folder would be marked `Other` for good.
        const control = await this.scopedIds(provider, credential, query, scope, EXTENDED_PROPERTY_CONTROL_FILTER);
        if ('Failure' in control) return refused(`the extended-property control query ${control.Failure}.`);
        const missed = unread.filter((p) => typeof p['id'] !== 'string' || !control.Ids.has(p['id'])).length;
        if (missed > 0) {
            return refused(
                `the extended-property control query did not return ${missed} of them (moved, deleted, or the filter ` +
                    'was not evaluated as written), so an answer read by absence could not be trusted.',
            );
        }

        return {
            Payloads: markUnread(payloads, (id): Record<string, string> => {
                const kind: ProbedOrdinary = ordinary.Ids.has(id) ? 'Ordinary' : 'Other';
                if (sensitive === null) return { [PROBED_ORDINARY]: kind };
                const mark: ProbedSensitivity = sensitive.has(id) ? 'Sensitive' : 'Normal';
                return { [PROBED_SENSITIVITY]: mark, [PROBED_ORDINARY]: kind };
            }),
            Issue: null,
        };
    }

    /**
     * The Graph ids of the messages in `scope` that also match `filter`, one request of `Limit`.
     * `Full` says the page was cut at `$top`. A failure is returned with its cause, never thrown, because
     * every caller answers it the same way: leave the mail unmarked and say why.
     */
    private async scopedIds(
        provider: GraphMessageReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        scope: { ReceivedAfter?: Date; ReceivedBefore?: Date; Filter?: string },
        filter: string,
    ): Promise<{ Ids: Set<string>; Full: boolean } | { Failure: string }> {
        try {
            const result = await provider.GetMessages(
                {
                    Identifier: query.Mailbox,
                    NumMessages: query.Limit,
                    ReceivedAfter: scope.ReceivedAfter,
                    ReceivedBefore: scope.ReceivedBefore,
                    ContextData: { Filter: scope.Filter ? `(${scope.Filter}) and (${filter})` : filter },
                },
                { ...credential, accountEmail: query.Mailbox, disableEnvironmentFallback: true },
            );
            if (!result?.Success) return { Failure: `failed (${result?.ErrorMessage?.trim() || 'no result'})` };
            const page = (result.SourceData ?? []) as Record<string, unknown>[];
            const ids = new Set(page.map((m) => m['id']).filter((id): id is string => typeof id === 'string'));
            return { Ids: ids, Full: page.length >= query.Limit };
        } catch (e) {
            if (!(e instanceof Error)) throw e;
            return { Failure: `threw (${e.message})` };
        }
    }

    /**
     * What the drain read, as a batch the provider base understands.
     *
     * Caught up: the drained mail, and the watermark comes from its newest item as before. Drained
     * part of the way: the drained mail, NOT capped, with `ReadThrough` so the watermark moves to the
     * end of the last drained window and the next run starts there. Drained nothing: the first page,
     * CAPPED, so the watermark is withheld — the old behaviour, now reached only when the date bound
     * cannot help, and saying why.
     */
    private toBatch(drain: MailDrain, query: ActivitySourceQuery, issues: string[]): RawBatch {
        issues.push(...drain.Issues);
        if (drain.Stop === 'CaughtUp') {
            return { Payloads: drain.Drained, Issues: issues };
        }
        const reason = stopReason(drain, query);
        if (drain.ReadThrough) {
            issues.push(
                `Read mail for "${query.Mailbox}" received through ${drain.ReadThrough.toISOString()} in ` +
                    `${drain.Requests} request(s); newer mail remains and the next run continues from there. ${reason}`.trim(),
            );
            return { Payloads: drain.Drained, Issues: issues, ReadThrough: drain.ReadThrough };
        }
        // `Capped` is what actually protects the mail; the issue only TELLS someone. Without it the
        // watermark would advance to the newest item in a truncated batch and the rest never be read.
        const context = query.Since
            ? 'while a watermark was set, so older items may remain unread'
            : 'on a FIRST run with no watermark, so anything older than this page has not been read';
        issues.push(
            `Fetched the maximum of ${query.Limit} message(s) for "${query.Mailbox}" ${context}. ` +
                `The watermark is being withheld so nothing is skipped. ${reason}`.trim(),
        );
        return { Payloads: drain.FirstPage, Issues: issues, Capped: true };
    }
}

/**
 * Each payload that came back WITHOUT extended properties, with the probe's answers for its Graph id. A
 * payload that has them was read in full and is returned untouched: probed answers on it would be noise.
 */
function markUnread(payloads: readonly Record<string, unknown>[], answers: (id: string) => Record<string, string>): Record<string, unknown>[] {
    return payloads.map((p) => (Array.isArray(p['singleValueExtendedProperties']) ? p : { ...p, ...answers(p['id'] as string) }));
}

/** Where a drain stopped, and what it had when it did. */
interface MailDrain {
    /** Every message from windows that came back short, de-duplicated by Graph id. At most `Limit`. */
    Drained: Record<string, unknown>[];
    /** The first request's page, returned when nothing could be drained. */
    FirstPage: Record<string, unknown>[];
    /** End of the last drained window; null when none was. */
    ReadThrough: Date | null;
    Requests: number;
    Stop: 'CaughtUp' | 'Budget' | 'Unbounded' | 'Crowded';
    /** For `Crowded`: the instant more than one page of mail arrived within a second of. */
    CrowdedAt?: Date;
    /** Why the Private mark of some drained mail could not be read (`readPrivateMarks`). */
    Issues: string[];
}

function stopReason(drain: MailDrain, query: ActivitySourceQuery): string {
    switch (drain.Stop) {
        case 'Unbounded':
            return 'Graph did not apply the received-date bound, so a re-run reads this same page; raise the limit.';
        case 'Crowded':
            return (
                `More than ${query.Limit} message(s) were received within one second of ` +
                `${drain.CrowdedAt?.toISOString()}; raise the limit.`
            );
        case 'Budget':
            return drain.ReadThrough
                ? ''
                : `No date window narrow enough to fit the limit was found in ${drain.Requests} request(s); raise the limit.`;
        default:
            return '';
    }
}

/**
 * The width of the next window to try after `[from, to]` overflowed a page: half of it, or less when
 * the page itself shows that everything it returned arrived later than that. Graph returns newest
 * first in practice, so the oldest message on a full page is usually where the unread mail begins;
 * nothing relies on that, it only lets the window shrink faster.
 *
 * Zero when every message on the page was received AT `from`: no narrower window can hold fewer.
 */
function narrowedWidth(from: Date, to: Date, page: readonly Record<string, unknown>[]): number {
    let width = Math.floor((to.getTime() - from.getTime()) / 2);
    let allAtStart = page.length > 0;
    for (const message of page) {
        const raw = message.receivedDateTime;
        const at = typeof raw === 'string' ? new Date(raw).getTime() : NaN;
        if (Number.isNaN(at) || at > from.getTime()) allAtStart = false;
        if (!Number.isNaN(at) && at > from.getTime()) width = Math.min(width, at - from.getTime());
    }
    return allAtStart ? 0 : width;
}

/** The latest `receivedDateTime` on a page; undefined when any is missing or unparsable (then no bound is set). */
function newestReceived(page: readonly Record<string, unknown>[]): Date | undefined {
    let newest = -Infinity;
    for (const message of page) {
        const at = typeof message.receivedDateTime === 'string' ? Date.parse(message.receivedDateTime) : NaN;
        if (Number.isNaN(at)) return undefined;
        newest = Math.max(newest, at);
    }
    return Number.isFinite(newest) ? new Date(newest) : undefined;
}

/** `kept` plus whatever in `page` it does not already hold by Graph id. Windows share their boundary instant. */
function keepNew(
    kept: Record<string, unknown>[],
    page: readonly Record<string, unknown>[],
    seen: Set<string>,
): Record<string, unknown>[] {
    const out = [...kept];
    for (const message of page) {
        const id = typeof message.id === 'string' ? message.id : '';
        if (id && seen.has(id)) continue;
        if (id) seen.add(id);
        out.push(message);
    }
    return out;
}

/**
 * Build the deps from MJ's engines, resolving both lazily.
 *
 * Separate from the class so the class stays testable with neither engine loaded — the tests inject
 * their own deps, which is also how the recorded path avoids dragging the Credentials engine into a
 * demo that has no credential to resolve.
 */
export function MJGraphTransportDeps(args: {
    CredentialName: string;
    ContextUser?: UserInfo;
    GetCredentialEngine: () => {
        getCredential<T>(name: string, options?: Record<string, unknown>): Promise<{ values: T }>;
    };
    GetCommunicationProvider: (name: string) => GraphMessageReader | null | undefined;
}): GraphTransportDeps {
    return {
        ContextUser: args.ContextUser,
        async ResolveCredential(): Promise<GraphServicePrincipal> {
            const resolved = await args
                .GetCredentialEngine()
                .getCredential<GraphServicePrincipal>(args.CredentialName, { contextUser: args.ContextUser });
            if (!resolved?.values) {
                throw new Error(`Credential "${args.CredentialName}" resolved with no values.`);
            }
            return resolved.values;
        },
        async ResolveProvider(): Promise<GraphMessageReader> {
            const provider = args.GetCommunicationProvider(GRAPH_COMMUNICATION_PROVIDER);
            if (!provider) {
                // A REGISTRATION problem, not a credential one. Saying which keeps an operator from
                // hunting for a secret that is present and correct.
                throw new Error(
                    `MJ communication provider "${GRAPH_COMMUNICATION_PROVIDER}" is not registered. ` +
                        'Ensure @memberjunction/communication-ms-graph is loaded in this host.',
                );
            }
            return provider;
        },
    };
}

/** Message-IDs per lookup request. */
export const MESSAGE_ID_BATCH = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.MessageIdBatchSize;

/** OData for "carries the tag, modified in [since, before)". `categories/any` is Graph's documented form. */
export function TaggedFilter(tag: string, modifiedSince: Date | null, modifiedBefore: Date | null = null): string {
    const clauses = [`categories/any(c:c eq '${odataString(tag)}')`];
    if (modifiedSince) clauses.push(`lastModifiedDateTime ge ${modifiedSince.toISOString()}`);
    if (modifiedBefore) clauses.push(`lastModifiedDateTime lt ${modifiedBefore.toISOString()}`);
    return clauses.join(' and ');
}

export function ConversationFilter(ids: string[]): string {
    return ids.map((id) => `conversationId eq '${odataString(id)}'`).join(' or ');
}

export function MessageIdFilter(ids: string[]): string {
    return ids.map((id) => `internetMessageId eq '${odataString(id)}'`).join(' or ');
}

/**
 * The longest Message-ID `$filter` one request is built to, before URL encoding and before the Private-mark
 * probe wraps it in its own clause. A Message-ID has no fixed length (RFC 5322 allows a 998-character
 * line), so a batch of ten can be any size; Graph documents no length limit for a mail `$filter`, and the
 * only figure it gives for a filter URL is 2,048 characters. Ten ordinary Message-IDs fit, so the batch
 * size alone still decides for them.
 */
// ProtocolLimit: conservative Microsoft Graph request-URL budget for one Message-ID $filter, in characters.
export const MESSAGE_ID_FILTER_CHARS = 1_500;

/**
 * The Message-IDs as `$filter`s of at most `batchSize` ids and `maxChars` characters each, in order. An id
 * whose clause alone is longer than `maxChars` is still asked for, in a request of its own: skipping it
 * would read as "not found", which is not true.
 */
export function MessageIdFilters(ids: readonly string[], batchSize: number, maxChars: number): string[] {
    const filters: string[] = [];
    let batch: string[] = [];
    for (const id of ids) {
        const grown = MessageIdFilter([...batch, id]);
        if (batch.length > 0 && (batch.length >= batchSize || grown.length > maxChars)) {
            filters.push(MessageIdFilter(batch));
            batch = [];
        }
        batch.push(id);
    }
    if (batch.length > 0) filters.push(MessageIdFilter(batch));
    return filters;
}

function odataString(value: string): string {
    return value.replace(/'/g, "''");
}

function chunk<T>(values: readonly T[], size: number): T[][] {
    const out: T[][] = [];
    for (let i = 0; i < values.length; i += size) out.push(values.slice(i, i + size));
    return out;
}

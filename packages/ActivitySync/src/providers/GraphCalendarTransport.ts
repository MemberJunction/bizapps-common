/**
 * The live calendar transport: MJ's Communication MS Graph provider, with credentials from MJ's
 * Credentials engine.
 *
 * WRAPS, DOES NOT REIMPLEMENT — and until recently there was nothing to wrap. `MSGraphProvider` could
 * send, read, reply, forward, draft, move, archive, search and subscribe, and had no calendar API at
 * all, while the piece that would have made one possible (`getGraphClient`, which owns token
 * acquisition and the credential-keyed client cache) is private. Building a client here would have
 * forked exactly the behaviour `BaseActivitySyncProvider` says to wrap. So calendar retrieval was
 * added to MJ first and this wraps it.
 *
 * WHY IT READS SourceData RATHER THAN Events. `GetEventsResult.Events` is MJ's normalized shape and
 * is deliberately thin; `MapGraphEvent` in this package is written against Graph's own `event`
 * resource and reads fields the normalized form drops (`iCalUId`, attendee `type`, `bodyPreview`
 * nuances). `SourceData` carries the payload verbatim, which is what `NormalizedItem.Raw` is meant to
 * preserve. Same choice, for the same reason, as the message transport.
 *
 * THE CREDENTIAL IS NEVER HELD. Resolved per fetch and passed straight into the call. `clientSecret`
 * is flagged `isSecret` on the "Azure Service Principal" credential type, so MJ decrypts it at load
 * and it lives only for the duration of the request. Never logged, never cached on this object,
 * never interpolated into an issue string.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import type { BaseCommunicationProvider } from '@memberjunction/communication-types';
import type { UserInfo } from '@memberjunction/core';

import type { ActivitySourceQuery, RawBatch } from '../types.js';
import type { ActivityMessageTransport } from './MessageTransport.js';
import { GraphEventInstant, type GraphEventLike } from './MSGraphCalendarSyncProvider.js';
// Reused, not redeclared: mail and calendar reach the SAME MJ provider under the same registration
// name and resolve the SAME credential type. Two copies could drift into naming different things.
import {
    GRAPH_COMMUNICATION_PROVIDER,
    GRAPH_CREDENTIAL_TYPE,
    type GraphServicePrincipal,
} from './GraphCommunicationTransport.js';

import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from '../limits.config.js';

/**
 * How far back a FIRST run reaches when the connection has no calendar watermark.
 *
 * A bound is required rather than optional: `/calendarView` refuses a request without one, and the
 * alternative endpoint returns series masters instead of occurrences. Thirty days is a starting
 * point, not a rule — it is a constructor argument, and a run that falls back to it says so in its
 * issues rather than letting an operator believe the whole calendar was read.
 */
export const DEFAULT_FIRST_RUN_LOOKBACK_DAYS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.FirstRunLookbackDays;

/**
 * How far FORWARD a read reaches.
 *
 * Not zero, deliberately. `Activity.Status` includes `Scheduled`, so a meeting that has not happened
 * yet is a thing this schema models, and a calendar sync that only ever looked backwards could not
 * produce one.
 */
export const DEFAULT_FORWARD_HORIZON_DAYS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.ForwardHorizonDays;

/**
 * How many requests one calendar pass may make before it stops and reports.
 *
 * `Limit` is the size of ONE request. The window is the same on every run (see `Fetch`), so when a
 * mailbox held more than `Limit` events in it, every run read the same first page and nothing past
 * it, on any run (#312). The pass now pages through the window until a page comes back short; this
 * bound keeps a pathological calendar from turning one run into an unbounded number of requests.
 */
export const DEFAULT_MAX_CALENDAR_PAGES = DEFAULT_ACTIVITY_SYNC_LIMITS.ResourceGuards.MaxCalendarPages;

/** The slice of MJ's communication provider this uses. Structural, to avoid a hard runtime import. */
export interface GraphEventReader {
    GetEvents(
        params: {
            Identifier?: string;
            NumEvents: number;
            StartDateTime?: Date;
            EndDateTime?: Date;
            IncludeCancelled?: boolean;
            ContextData?: Record<string, unknown>;
        },
        credentials?: unknown,
    ): Promise<{
        Success: boolean;
        Events?: unknown[];
        SourceData?: unknown[];
        ErrorMessage?: string;
        RecurrenceExpanded?: boolean;
    }>;
}

/**
 * COMPILE-TIME PROOF THAT THE STRUCTURAL TYPE ABOVE IS NOT FICTION.
 *
 * Declared structurally so this package takes no runtime dependency on the Communication engine. The
 * cost of that is that nothing checks the shape against MJ: the only value ever assigned to it in
 * tests is a stub, and a stub cast with `as unknown as` bypasses checking entirely. Drift in MJ's
 * `GetEvents` would then surface on the FIRST LIVE CALL and nowhere earlier.
 *
 * So the compiler checks it instead. `@memberjunction/communication-types` is already a declared peer
 * and this is a TYPE-only import, so no runtime dependency is added and these lines emit no
 * JavaScript. If MJ changes the signature, the BUILD breaks here rather than a live sync.
 */
type AssertTrue<T extends true> = T;
export type GraphEventReaderMatchesMJ = AssertTrue<
    BaseCommunicationProvider extends GraphEventReader ? true : false
>;

/** How the two collaborators are obtained. Injected, so neither engine is a runtime dependency. */
export interface GraphCalendarTransportDeps {
    ResolveCredential(): Promise<GraphServicePrincipal>;
    ResolveProvider(): Promise<GraphEventReader>;
    ContextUser?: UserInfo;
}

export class GraphCalendarTransport implements ActivityMessageTransport {
    public readonly Describe = 'Microsoft Graph calendar (live, via MJ Communication)';
    public readonly IsLive = true;

    public constructor(
        private readonly Deps: GraphCalendarTransportDeps,
        private readonly LookbackDays: number = ResolveActivitySyncLimits().Tuning.FirstRunLookbackDays,
        private readonly ForwardDays: number = ResolveActivitySyncLimits().Tuning.ForwardHorizonDays,
        /** Injectable so a test can pin the window without freezing global time. */
        private readonly Now: () => Date = () => new Date(),
        private readonly MaxPages: number = ResolveActivitySyncLimits().ResourceGuards.MaxCalendarPages,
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

        const now = this.Now();
        /**
         * THE WINDOW IS ROLLING, AND DELIBERATELY IGNORES THE WATERMARK.
         *
         * `WatermarkBasisForKind('Calendar')` is `ObservationTime` — for a calendar the watermark
         * records WHEN WE LAST LOOKED, not how far through the data we got. That basis is correct and
         * the reason is in its own docblock: a meeting can be dated in the future, so an item-time
         * watermark would skip straight past anything scheduled earlier than the newest thing seen.
         *
         * This used to pass that same value as `StartDateTime`, which filters on the EVENT'S OWN time.
         * The two are different quantities and using one as the other loses data silently: run 1 at T0
         * sets the watermark to T0, and a meeting that took place last week but is added to the
         * calendar tomorrow starts before T0, so it falls outside run 2's window — and outside every
         * later window, since each one starts later still. It is never read, on any run, with no issue
         * raised and `Success = true`. Retroactive additions and back-dated invitations are ordinary
         * calendar behaviour, not an edge case.
         *
         * So the window is always `[now - LookbackDays, now + ForwardDays]` and the same events are
         * re-read every run. That is not waste: de-duplication is by `ExternalID` in the writer, so a
         * re-read costs one lookup and writes nothing, while a missed event is unrecoverable.
         */
        const start = new Date(now.getTime() - this.LookbackDays * 86_400_000);
        const end = new Date(now.getTime() + this.ForwardDays * 86_400_000);

        if (!query.Since) {
            // Said out loud on the FIRST run only, because that is when someone expects full history.
            // On later runs the same bound applies and saying so every time would be noise.
            issues.push(
                `First calendar run for ${query.Mailbox}: the window starts ${this.LookbackDays} days ` +
                    `back (${start.toISOString()}). ` +
                    (query.CalendarBackfillFrom
                        ? `Older meetings are read by the backfill from ${query.CalendarBackfillFrom.toISOString()}.`
                        : 'Anything older was not read.'),
            );
        }

        const provider = await this.Deps.ResolveProvider();
        const seen = new Set<string>();
        const rolling = await this.readWindow(provider, credential, query, start, end, seen, issues, this.MaxPages);
        const capped = rolling.Stop !== 'Done';
        if (rolling.Stop === 'Budget') {
            issues.push(
                `The calendar read hit its limit of ${this.MaxPages} page(s) of ${query.Limit} events for ` +
                    `${query.Mailbox}; the window holds more than this pass returned.`,
            );
        }
        if (!query.CalendarBackfillFrom) return { Payloads: rolling.Payloads, Issues: issues, Capped: capped };

        const backfill = await this.readBackfill(provider, credential, query, query.CalendarBackfillFrom, start, seen, issues);
        return { Payloads: [...rolling.Payloads, ...backfill.Payloads], Issues: issues, Capped: capped, BackfillThrough: backfill.Through };
    }

    /**
     * Past meetings in `[from, rollingStart]`, the slice of a backfill this pass can afford.
     *
     * ENDS WHERE THE ROLLING WINDOW BEGINS, so the two reads leave no gap and need no handover: once
     * the backfill has caught up, each later pass reads only the sliver the rolling window let go of
     * since the last one. Shares `seen` with the rolling read, so a meeting both see is returned once.
     *
     * READ IN SLICES OF {@link BACKFILL_SLICE_DAYS}: `/calendarView` expands every recurring series over
     * the whole span of each request, so one request across years is slow on a busy calendar and can
     * be refused outright. Progress moves one finished slice at a time.
     *
     * ITS OWN PAGE BUDGET (`MaxPages`, the same number as the rolling read's but spent separately), so a
     * deep backfill can never starve the rolling window. When the budget runs out the pass says so and
     * returns the cursor as `Through`: every meeting starting before it has been returned, so the next
     * pass resumes there and skips nothing. Never `Capped`: that would withhold the calendar watermark
     * for a reason that has nothing to do with the rolling window.
     *
     * A REFUSED REQUEST STOPS ONLY THE BACKFILL. The rolling window was already read and is current
     * meetings; losing it to a throttled request for 2022 would stop today's sync. The refusal is
     * reported, the meetings read so far are kept, and `Through` stays at the last finished slice.
     * `Through` is absent when nothing was finished, so no progress is recorded.
     */
    private async readBackfill(
        provider: GraphEventReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        from: Date,
        rollingStart: Date,
        seen: Set<string>,
        issues: string[],
    ): Promise<{ Payloads: Record<string, unknown>[]; Through?: Date }> {
        if (from.getTime() >= rollingStart.getTime()) return { Payloads: [] };
        const payloads: Record<string, unknown>[] = [];
        let through: Date | undefined;
        let sliceStart = from;
        let pagesLeft = this.MaxPages;
        try {
            while (sliceStart.getTime() < rollingStart.getTime()) {
                if (pagesLeft === 0) {
                    issues.push(this.backfillStopped(query, from, sliceStart, rollingStart, 'Budget'));
                    return { Payloads: payloads, Through: through };
                }
                const sliceEnd = new Date(Math.min(sliceStart.getTime() + BACKFILL_SLICE_DAYS * 86_400_000, rollingStart.getTime()));
                const read = await this.readWindow(provider, credential, query, sliceStart, sliceEnd, seen, issues, pagesLeft);
                payloads.push(...read.Payloads);
                pagesLeft -= read.Pages;
                if (read.Stop !== 'Done') {
                    issues.push(this.backfillStopped(query, from, read.Cursor, rollingStart, read.Stop));
                    return { Payloads: payloads, Through: read.Cursor };
                }
                through = sliceEnd;
                sliceStart = sliceEnd;
            }
            return { Payloads: payloads, Through: through };
        } catch (err) {
            if (!(err instanceof Error)) throw err;
            issues.push(
                `The calendar backfill for ${query.Mailbox} failed reading from ${sliceStart.toISOString()}: ${err.message}. ` +
                    `The rolling window was read and kept; the backfill resumes from ${(through ?? from).toISOString()} on the next run.`,
            );
            return { Payloads: payloads, Through: through };
        }
    }

    /** Why a backfill pass stopped short. A stuck read starts at the same instant next run and sticks again. */
    private backfillStopped(query: ActivitySourceQuery, from: Date, cursor: Date, rollingStart: Date, stop: 'Budget' | 'Stuck'): string {
        const said = `The calendar backfill for ${query.Mailbox} read meetings from ${from.toISOString()} through ${cursor.toISOString()}`;
        return stop === 'Budget'
            ? `${said} and stopped at its limit of ${this.MaxPages} page(s) of ${query.Limit} events; the next run ` +
                  `continues from there (it reaches ${rollingStart.toISOString()}, where the rolling window begins).`
            : `${said} and will not move past ${cursor.toISOString()} until the limit is raised.`;
    }

    /**
     * Every event in `[start, end]`, one page at a time, at most `maxPages` pages, and where it stopped.
     *
     * `/calendarView` is ordered by start, so the next page starts where the last one ended: at the
     * latest start it returned, less a millisecond. The window selects OVERLAP, so that page also
     * brings back events already read (anything still running at that instant, and ties at it);
     * they are dropped by Graph `id` here (`seen`) rather than handed to the writer twice in one batch.
     * `seen` is shared with the other read of the pass: a backfill page holding only meetings the
     * rolling read returned holds only meetings that run into the rolling window, so they all overlap
     * the next cursor too, and the page is a real `Stuck`, not one the shared set invented.
     *
     * `Stop` says whether something was left unread: `Budget` when the page budget ran out, `Stuck` when
     * a full page could not move the cursor because more than `Limit` events overlap one instant (said
     * here, since only this loop knows the instant). Every event starting before `Cursor` was returned.
     */
    private async readWindow(
        provider: GraphEventReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        start: Date,
        end: Date,
        seen: Set<string>,
        issues: string[],
        maxPages: number,
    ): Promise<{ Payloads: Record<string, unknown>[]; Stop: 'Done' | 'Budget' | 'Stuck'; Cursor: Date; Pages: number }> {
        const payloads: Record<string, unknown>[] = [];
        let cursor = start;
        for (let page = 0; page < maxPages; page++) {
            const read = await this.readPage(provider, credential, query, cursor, end);
            if (read.RecurrenceExpanded === false && !issues.includes(RECURRENCE_NOT_EXPANDED)) {
                issues.push(RECURRENCE_NOT_EXPANDED);
            }
            const fresh = read.Events.filter((e) => firstSighting(e, seen));
            payloads.push(...fresh);
            if (read.Events.length < query.Limit) {
                return { Payloads: payloads, Stop: 'Done', Cursor: end, Pages: page + 1 };
            }
            const next = latestStart(read.Events);
            if (fresh.length === 0 || next === null || next.getTime() - 1 <= cursor.getTime()) {
                issues.push(
                    `The calendar read for ${query.Mailbox} could not page past ${cursor.toISOString()}: ` +
                        `more than ${query.Limit} events overlap that instant. Raise the limit to read the rest of the window.`,
                );
                return { Payloads: payloads, Stop: 'Stuck', Cursor: cursor, Pages: page + 1 };
            }
            cursor = new Date(next.getTime() - 1);
        }
        return { Payloads: payloads, Stop: 'Budget', Cursor: cursor, Pages: maxPages };
    }

    /** One `/calendarView` request from `from` to `end`. Throws on a refusal, never returns empty for one. */
    private async readPage(
        provider: GraphEventReader,
        credential: GraphServicePrincipal,
        query: ActivitySourceQuery,
        from: Date,
        end: Date,
    ): Promise<{ Events: Record<string, unknown>[]; RecurrenceExpanded?: boolean }> {
        const result = await provider.GetEvents(
            {
                Identifier: query.Mailbox,
                NumEvents: query.Limit,
                StartDateTime: from,
                EndDateTime: end,
                // A cancellation is a real thing that happened to a meeting somebody attended, and
                // `MapGraphEvent` already carries `Cancelled` through to the Activity.
                IncludeCancelled: true,
            },
            // Same MJ requirements as the message path, for the same reasons — see
            // GraphCommunicationTransport: accountEmail is validated before any request and the
            // credential type does not carry it, and disableEnvironmentFallback stops a gap being
            // filled from AZURE_* on the host, which is the difference between failing on a missing
            // field and reading a calendar nobody asked for.
            { ...credential, accountEmail: query.Mailbox, disableEnvironmentFallback: true },
        );

        if (!result?.Success) {
            throw new Error(
                result?.ErrorMessage?.trim() || `Graph returned no calendar result for mailbox "${query.Mailbox}".`,
            );
        }
        return {
            Events: (result.SourceData ?? []) as Record<string, unknown>[],
            RecurrenceExpanded: result.RecurrenceExpanded,
        };
    }
}

/**
 * BOTH BOUNDS WERE SENT, so MJ should have expanded recurrence. If it says otherwise the payloads
 * are series MASTERS, and one row would be filed for a weekly meeting at whatever date the series
 * began. That is wrong in a way no downstream check would catch, because a master and an occurrence
 * look alike.
 */
/**
 * The longest span one backfill request asks Graph for. `/calendarView` expands recurring series over
 * the whole span of every request, so the cost of a page grows with the span, not with the page; half a
 * year keeps each request near the rolling window's size while a backfill from years back still fits
 * the default page budget in one pass on a sparse calendar.
 */
// ResourceGuard: bounds the span of each backfill /calendarView request.
export const BACKFILL_SLICE_DAYS = 180;

const RECURRENCE_NOT_EXPANDED =
    'Graph did not expand recurring series despite a bounded window, so repeating meetings ' +
    'are represented by their series master rather than by occurrences. Times for those ' +
    'will be the start of the series.';

/** True the first time an event's Graph `id` is met. An event with no id is kept; the mapper reports it. */
function firstSighting(event: Record<string, unknown>, seen: Set<string>): boolean {
    const id = typeof event.id === 'string' ? event.id : '';
    if (!id) return true;
    if (seen.has(id)) return false;
    seen.add(id);
    return true;
}

/** The latest start on a page, read the way `MapGraphEvent` reads it. Null when none parses. */
function latestStart(events: readonly Record<string, unknown>[]): Date | null {
    let latest: Date | null = null;
    for (const event of events) {
        const at = GraphEventInstant((event as GraphEventLike).start);
        if (at && (latest === null || at.getTime() > latest.getTime())) latest = at;
    }
    return latest;
}

/**
 * Build the deps from MJ's engines, resolving both lazily.
 *
 * Separate from the class so the class stays testable with neither engine loaded — the tests inject
 * their own deps, which is also how a recorded run avoids dragging the Credentials engine into a
 * replay that has no credential to resolve.
 */
export function MJGraphCalendarTransportDeps(args: {
    CredentialName: string;
    ContextUser?: UserInfo;
    GetCredentialEngine: () => {
        getCredential<T>(name: string, options?: Record<string, unknown>): Promise<{ values: T }>;
    };
    GetCommunicationProvider: (name: string) => GraphEventReader | null | undefined;
}): GraphCalendarTransportDeps {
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
        async ResolveProvider(): Promise<GraphEventReader> {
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

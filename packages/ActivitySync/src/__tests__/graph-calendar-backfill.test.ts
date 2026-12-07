/**
 * Calendar backfill (#518 item 2): reading past meetings older than the rolling window, a bounded slice
 * per run, resuming where the last run stopped.
 *
 * WHY IT IS SEPARATE FROM THE ROLLING WINDOW. The rolling window is `[now - LookbackDays, now +
 * ForwardDays]` on every run and deliberately ignores the calendar watermark, whose basis is
 * observation time (see `GraphCalendarTransport.Fetch`). A first run therefore never reached further
 * back than `FirstRunLookbackDays` (at most 365), so a deployment that decided "the first run goes back
 * to 2022-01-01" had no way to get there. The backfill reads `[from, now - LookbackDays]`, which ends
 * exactly where the rolling window begins: no gap, no handover, and the rolling window is unchanged.
 */
import { describe, expect, it, vi } from 'vitest';

import { GraphCalendarTransport, type GraphEventReader } from '../providers/GraphCalendarTransport.js';
import type { GraphServicePrincipal } from '../providers/GraphCommunicationTransport.js';
import type { ActivitySourceQuery } from '../types.js';

const CREDENTIAL: GraphServicePrincipal = { tenantId: 't', clientId: 'c', clientSecret: 's' };
const NOW = new Date('2026-09-04T12:00:00Z');
const LOOKBACK_DAYS = 30;
const ROLLING_START = new Date(NOW.getTime() - LOOKBACK_DAYS * 86_400_000);
const QUERY: ActivitySourceQuery = { Mailbox: 'rep@example.com', Since: NOW, Limit: 3 };
const FROM = new Date('2022-01-01T00:00:00Z');

const iso = (d: Date) => d.toISOString().replace('Z', '');
function event(id: string, start: string, hours = 1) {
    const s = new Date(start);
    return {
        id,
        subject: id,
        start: { dateTime: iso(s), timeZone: 'UTC' },
        end: { dateTime: iso(new Date(s.getTime() + hours * 3_600_000)), timeZone: 'UTC' },
        organizer: { emailAddress: { address: 'rep@example.com' } },
        attendees: [{ emailAddress: { address: 'buyer@customer.com' } }],
    };
}

const PAST = [
    event('2022-kickoff', '2022-01-03T10:00:00Z'),
    event('2022-review', '2022-06-01T10:00:00Z'),
    event('2023-qbr', '2023-03-15T10:00:00Z'),
    event('2024-qbr', '2024-03-15T10:00:00Z'),
    event('2025-qbr', '2025-03-15T10:00:00Z'),
    event('2026-spring', '2026-04-01T10:00:00Z'),
];
/** Starts before the rolling window and ends inside it, so both reads see it. */
const STRADDLES = event('straddles', new Date(ROLLING_START.getTime() - 3_600_000).toISOString(), 2);
const RECENT = event('recent', '2026-09-02T14:00:00Z');
const CALENDAR = [...PAST, STRADDLES, RECENT];

/** Behaves like `/calendarView`: overlap with the window, ordered by start, `$top` honoured. */
function calendarReader(events: ReturnType<typeof event>[]) {
    const GetEvents = vi.fn(async (params: { NumEvents: number; StartDateTime?: Date; EndDateTime?: Date }) => {
        const from = params.StartDateTime!.getTime();
        const to = params.EndDateTime!.getTime();
        const inWindow = events
            .filter((e) => new Date(`${e.end.dateTime}Z`).getTime() > from && new Date(`${e.start.dateTime}Z`).getTime() < to)
            .sort((a, b) => Date.parse(`${a.start.dateTime}Z`) - Date.parse(`${b.start.dateTime}Z`));
        return { Success: true, SourceData: inWindow.slice(0, params.NumEvents), RecurrenceExpanded: true };
    });
    return { GetEvents } as unknown as GraphEventReader;
}

function transport(reader: GraphEventReader, maxPages = 10) {
    return new GraphCalendarTransport(
        { ResolveCredential: async () => CREDENTIAL, ResolveProvider: async () => reader },
        LOOKBACK_DAYS,
        30,
        () => NOW,
        maxPages,
    );
}

const calls = (reader: GraphEventReader) =>
    (reader.GetEvents as ReturnType<typeof vi.fn>).mock.calls.map((c) => c[0] as { StartDateTime: Date; EndDateTime: Date });

describe('GraphCalendarTransport: backfill of past meetings', () => {
    it('without a backfill start, reads only the rolling window, exactly as before', async () => {
        const reader = calendarReader(CALENDAR);
        const batch = await transport(reader).Fetch(QUERY);

        expect(calls(reader).every((c) => c.StartDateTime.getTime() >= ROLLING_START.getTime() - 1)).toBe(true);
        expect(batch.Payloads.map((p) => p.id)).toEqual(['straddles', 'recent']);
        expect(batch.BackfillThrough).toBeUndefined();
    });

    it('reads every meeting from the start up to where the rolling window begins, and says it got there', async () => {
        const reader = calendarReader(CALENDAR);
        const batch = await transport(reader).Fetch({ ...QUERY, CalendarBackfillFrom: FROM });

        expect(batch.Payloads.map((p) => p.id).sort()).toEqual(CALENDAR.map((e) => e.id).sort());
        expect(batch.BackfillThrough).toEqual(ROLLING_START);
        expect(batch.Capped).toBeFalsy();
    });

    it('the rolling window is read first and with the same request as without a backfill', async () => {
        const without = calendarReader(CALENDAR);
        await transport(without).Fetch(QUERY);
        const withBackfill = calendarReader(CALENDAR);
        await transport(withBackfill).Fetch({ ...QUERY, CalendarBackfillFrom: FROM });

        expect(calls(withBackfill)[0]).toEqual(calls(without)[0]);
        const backfillCalls = calls(withBackfill).slice(calls(without).length);
        expect(backfillCalls[0].StartDateTime).toEqual(FROM);
        expect(backfillCalls.every((c) => c.EndDateTime.getTime() === ROLLING_START.getTime())).toBe(true);
    });

    it('a meeting both reads see is returned once', async () => {
        const reader = calendarReader(CALENDAR);
        const ids = (await transport(reader).Fetch({ ...QUERY, CalendarBackfillFrom: FROM })).Payloads.map((p) => p.id);
        expect(new Set(ids).size).toBe(ids.length);
    });

    it('resumes from the start it is given: nothing earlier is asked for', async () => {
        const reader = calendarReader(CALENDAR);
        const resumeAt = new Date('2024-01-01T00:00:00Z');
        const batch = await transport(reader).Fetch({ ...QUERY, CalendarBackfillFrom: resumeAt });

        expect(calls(reader).some((c) => c.StartDateTime.getTime() < resumeAt.getTime())).toBe(false);
        expect(batch.Payloads.map((p) => p.id)).not.toContain('2023-qbr');
        expect(batch.Payloads.map((p) => p.id)).toContain('2024-qbr');
    });

    it('a start at or after the rolling window asks for nothing more', async () => {
        const reader = calendarReader(CALENDAR);
        const without = calendarReader(CALENDAR);
        await transport(without).Fetch(QUERY);
        const batch = await transport(reader).Fetch({ ...QUERY, CalendarBackfillFrom: ROLLING_START });

        expect(calls(reader)).toHaveLength(calls(without).length);
        expect(batch.BackfillThrough).toEqual(ROLLING_START);
    });

    // #518 review: a backfill that cannot page past one instant stays there every run. Saying "the next
    // run continues" would promise progress that will not come.
    it('when it cannot page past one instant, says the backfill will not move until the limit is raised', async () => {
        const crowded = ['a', 'b', 'c', 'd'].map((id) => event(`crowd-${id}`, '2023-03-15T10:00:00Z'));
        const batch = await transport(calendarReader([...crowded, RECENT])).Fetch({ ...QUERY, CalendarBackfillFrom: FROM });
        const said = batch.Issues.join(' ');

        expect(said).toMatch(/backfill.*will not move past .*until the limit is raised/i);
        expect(said).not.toMatch(/next run continues/i);
        expect(batch.BackfillThrough!.getTime()).toBeLessThan(ROLLING_START.getTime());
    });

    describe('when the page budget runs out', () => {
        it('stops, reports it, and names how far it read so the next run resumes there', async () => {
            const reader = calendarReader(CALENDAR);
            const batch = await transport(reader, 2).Fetch({ ...QUERY, CalendarBackfillFrom: FROM });

            // Two pages of three, oldest first: the cursor is just before the latest start the second page read.
            expect(batch.BackfillThrough!.getTime()).toBeLessThan(ROLLING_START.getTime());
            expect(batch.BackfillThrough!.getTime()).toBeGreaterThan(FROM.getTime());
            expect(batch.Issues.join(' ')).toMatch(/backfill.*rep@example\.com.*next run/i);
            // The rolling window was read in full; only the backfill stopped short. Capped would withhold
            // the calendar watermark for a reason that has nothing to do with it.
            expect(batch.Capped).toBeFalsy();
        });

        it('everything before the progress mark was returned, so resuming there skips nothing', async () => {
            const first = await transport(calendarReader(CALENDAR), 2).Fetch({ ...QUERY, CalendarBackfillFrom: FROM });
            const second = await transport(calendarReader(CALENDAR), 2).Fetch({ ...QUERY, CalendarBackfillFrom: first.BackfillThrough });
            const read = new Set([...first.Payloads, ...second.Payloads].map((p) => p.id));

            for (const e of PAST) expect(read.has(e.id), e.id).toBe(true);
            expect(second.BackfillThrough).toEqual(ROLLING_START);
        });
    });
});

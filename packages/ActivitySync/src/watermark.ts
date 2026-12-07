/**
 * @fileoverview The two watermark rules, as enforced behaviour rather than advice.
 *
 * These live in the engine (and are consumed by {@link BaseActivitySyncProvider}) rather than being
 * exported as helpers a provider may forget to call. Both failure modes are SILENT and PERMANENT,
 * which is exactly the class of rule that must not be optional.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import type { ConsentMode } from './consent.js';
import { ActivitySourceKind, NormalizedItem, WatermarkBasisForKind } from './types.js';

/** The per-item tallies a run produces, and the only input to whether the watermark may move. */
export interface RunOutcome {
    /** Passed qualification and was written (or was a duplicate — a duplicate has been seen). */
    Settled: number;
    /** Qualification said no. SEEN to a conclusion, so the watermark may pass it. */
    Discarded: number;
    /**
     * Errored before reaching a conclusion. NOT seen.
     *
     * The distinction is the whole rule. Where a transport has no date filter, anything the
     * watermark passes can never be re-fetched, so advancing over a failure loses the item
     * permanently.
     */
    Failed: number;
}

/**
 * The newest point this batch can honestly claim to have seen.
 *
 * @param kind        the surface — selects the basis (see {@link WatermarkBasisForKind})
 * @param items       the batch's normalized items
 * @param observedAt  when the provider looked; used by future-dated surfaces
 * @returns the candidate watermark, or null when there is nothing to claim
 */
export function ResolveHighWatermark(
    kind: ActivitySourceKind,
    items: readonly NormalizedItem[],
    observedAt: Date,
): Date | null {
    if (WatermarkBasisForKind(kind) === 'ObservationTime') {
        // A future-dated surface reports when it LOOKED, not when its items happen.
        return items.length > 0 ? observedAt : null;
    }
    return newestStartedAt(items);
}

/** The latest `StartedAt` across the batch, or null when the batch is empty. */
function newestStartedAt(items: readonly NormalizedItem[]): Date | null {
    let newest: Date | null = null;
    for (const item of items) {
        if (newest === null || item.StartedAt.getTime() > newest.getTime()) {
            newest = item.StartedAt;
        }
    }
    return newest;
}

/**
 * Whether the run earned the right to move the watermark forward.
 *
 * Any failure withholds it. The cost of not advancing is re-fetching items the next run will
 * recognise as duplicates; the cost of advancing wrongly is losing them for good. Those are not
 * comparable, so this is deliberately not a threshold.
 */
export function CanAdvanceWatermark(outcome: RunOutcome): boolean {
    return outcome.Failed === 0;
}

/**
 * The watermark to persist after a run — the current value unless the run both earned an advance
 * and actually moved forward.
 *
 * Never moves BACKWARDS. Two runs racing (a scheduled job whose `ConcurrencyMode` is not `Skip`)
 * can otherwise leave the watermark behind where the earlier run reached, which silently re-reads
 * a window on every subsequent pass.
 */
/** Calendar watermark lives in ActivitySyncConnection.Settings so it cannot hide behind LastSyncAt. */
export const CALENDAR_WATERMARK_SETTING = 'CalendarLastSyncAt';

export function ParseConnectionSettings(settings: string | null | undefined): Record<string, unknown> {
    if (!settings) return {};
    try {
        const parsed: unknown = JSON.parse(settings);
        if (parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed)) {
            return parsed as Record<string, unknown>;
        }
    } catch {
        /* hand-edited JSON is treated as empty — re-read the window, let dedupe absorb it */
    }
    return {};
}

function asDate(value: Date | string | null | undefined): Date | null {
    if (value == null || value === '') return null;
    const d = value instanceof Date ? value : new Date(value);
    return Number.isNaN(d.getTime()) ? null : d;
}

/**
 * One watermark per surface. Messages use LastSyncAt; calendar uses Settings.
 * A shared column takes the max of both, so a meeting older than the newest
 * email is judged already-seen and skipped forever.
 */
export function SurfaceWatermark(
    kind: ActivitySourceKind,
    lastSyncAt: Date | string | null | undefined,
    settings: string | null | undefined,
): Date | null {
    if (kind === 'Calendar') {
        const raw = ParseConnectionSettings(settings)[CALENDAR_WATERMARK_SETTING];
        return typeof raw === 'string' ? asDate(raw) : null;
    }
    return asDate(lastSyncAt);
}

/** Merge the calendar watermark into Settings without dropping other keys. */
/**
 * Settings parsed for a WRITE: the object to merge a position into, or null when the stored text is not
 * a JSON object. {@link ParseConnectionSettings} reads anything else as `{}`, which is safe for reading a
 * position (the run re-reads and dedupe absorbs it) and destructive for writing one: the save would
 * replace an operator's whole column with `{}` and one key, consent block included. Empty Settings
 * hold nothing to lose, so they merge into `{}`.
 */
export function ConnectionSettingsForWrite(settings: string | null | undefined): Record<string, unknown> | null {
    if (!settings) return {};
    let parsed: unknown;
    try {
        parsed = JSON.parse(settings);
    } catch (e) {
        if (e instanceof SyntaxError) return null;
        throw e;
    }
    return parsed !== null && typeof parsed === 'object' && !Array.isArray(parsed) ? (parsed as Record<string, unknown>) : null;
}

export function MergeCalendarWatermark(settings: string | null | undefined, at: Date): string | null {
    const bag = ConnectionSettingsForWrite(settings);
    if (bag === null) return null;
    bag[CALENDAR_WATERMARK_SETTING] = at.toISOString();
    return JSON.stringify(bag);
}

/** The key under `ActivitySyncConnection.Settings` that asks for a backfill of past meetings. */
export const CALENDAR_BACKFILL_SETTING = 'CalendarBackfill';

/** Where a calendar backfill starts, and how far the last run that recorded progress got. */
export interface CalendarBackfill {
    From: Date;
    /** Every meeting starting before this has been read. Null before the first slice lands. */
    Through: Date | null;
}

export type CalendarBackfillResult = { Backfill: CalendarBackfill | null; Error?: undefined } | { Backfill?: undefined; Error: string };

/**
 * `Settings.CalendarBackfill`: `{"From":"2022-01-01"}`, plus the `Progress` the engine records.
 *
 * AN EXPLICIT START, NEVER `LastSyncAt` OR THE CALENDAR WATERMARK. Both record when we last looked;
 * read as an event time they lose meetings (the bug `GraphCalendarTransport.Fetch` documents).
 *
 * PROGRESS BELONGS TO A START. It is kept as `{ From, Through }` and used only while `From` matches the
 * configured start, so an operator who moves the start earlier gets the earlier years read rather than
 * skipped past a mark recorded for a later start. Re-reading what was already filed costs only the
 * dedupe lookup.
 *
 * FAILS CLOSED, like the consent block: a block that is present and unreadable is an error, and the
 * engine refuses the calendar run on it rather than running without the backfill someone asked for.
 */
/**
 * A date an operator typed, read strictly: `YYYY-MM-DD` (midnight UTC) or an ISO timestamp WITH a zone
 * (`Z` or `±hh:mm`). `new Date()` alone reads `"2022-02-31"` as 3 March, `"1"` as 2001 and a zoneless
 * time in the host's zone, so a typo would move a backfill silently. Null when the text is not one.
 */
function strictIsoDate(text: string): Date | null {
    const m = /^(\d{4})-(\d{2})-(\d{2})(?:T(\d{2}):(\d{2})(?::(\d{2})(?:\.\d{1,3})?)?(Z|[+-]\d{2}:\d{2}))?$/.exec(text);
    if (!m) return null;
    const [, y, mo, d, h, mi] = m;
    const day = new Date(Date.UTC(Number(y), Number(mo) - 1, Number(d)));
    if (day.getUTCFullYear() !== Number(y) || day.getUTCMonth() !== Number(mo) - 1 || day.getUTCDate() !== Number(d)) return null;
    if (h === undefined) return day;
    const at = new Date(text);
    return Number(h) > 23 || Number(mi) > 59 || Number.isNaN(at.getTime()) ? null : at;
}

/**
 * `now`: when the run started, so a From in the future is refused rather than silently doing nothing.
 *
 * `mode`: the connection's consent mode. A backfill is TAGGED ONLY, like `StandingIgnoresSensitivity`:
 * KnownContact's stages never read the Private mark, so a backfill there would bring in every Private
 * meeting with a known attendee back to `From` in one run. Every backfilled meeting on a Tagged connection
 * passes the consent cascade, which does read it. Relaxing this later breaks no configuration.
 */
export function CalendarBackfillFromSettings(settings: string | null | undefined, now: Date, mode: ConsentMode): CalendarBackfillResult {
    const text = (settings ?? '').trim();
    if (!text) return { Backfill: null };
    let bag: unknown;
    try {
        bag = JSON.parse(text);
    } catch (e) {
        if (!(e instanceof SyntaxError)) throw e;
        return { Error: `ActivitySyncConnection.Settings is not JSON (${e.message}), so ${CALENDAR_BACKFILL_SETTING} cannot be read.` };
    }
    if (bag === null || typeof bag !== 'object' || Array.isArray(bag)) {
        return { Error: `ActivitySyncConnection.Settings must be a JSON object, so ${CALENDAR_BACKFILL_SETTING} cannot be read.` };
    }
    const block = (bag as Record<string, unknown>)[CALENDAR_BACKFILL_SETTING];
    if (block === undefined) return { Backfill: null };
    if (block === null || typeof block !== 'object' || Array.isArray(block)) {
        return { Error: `Settings.${CALENDAR_BACKFILL_SETTING} must be an object like {"From":"2022-01-01"}.` };
    }
    if (mode !== 'Tagged') {
        return { Error: `Settings.${CALENDAR_BACKFILL_SETTING} needs "Consent":{"Mode":"Tagged"}: on a ${mode} connection it would capture years of Private meetings.` };
    }
    const fields = block as Record<string, unknown>;
    const from = typeof fields['From'] === 'string' ? strictIsoDate(fields['From'].trim()) : null;
    if (!from) {
        return { Error: `Settings.${CALENDAR_BACKFILL_SETTING}.From is ${JSON.stringify(fields['From'])}; it must be a date such as "2022-01-01".` };
    }
    if (from.getTime() > now.getTime()) {
        return { Error: `Settings.${CALENDAR_BACKFILL_SETTING}.From is ${JSON.stringify(fields['From'])}, in the future; a backfill reads the past.` };
    }
    const progress = backfillProgress(fields['Progress']);
    if (progress === 'Unreadable') {
        return { Error: `Settings.${CALENDAR_BACKFILL_SETTING}.Progress cannot be read; remove it to restart the backfill from ${fields['From']}.` };
    }
    const through = progress && progress.From.getTime() === from.getTime() ? progress.Through : null;
    return { Backfill: { From: from, Through: through } };
}

function backfillProgress(raw: unknown): { From: Date; Through: Date } | null | 'Unreadable' {
    if (raw === undefined) return null;
    if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) return 'Unreadable';
    const p = raw as Record<string, unknown>;
    const from = typeof p['From'] === 'string' ? asDate(p['From']) : null;
    const through = typeof p['Through'] === 'string' ? asDate(p['Through']) : null;
    return from && through ? { From: from, Through: through } : 'Unreadable';
}

/** Where this run's backfill starts: the progress mark once there is one, else the configured start. */
export function CalendarBackfillStart(backfill: CalendarBackfill): Date {
    return backfill.Through ?? backfill.From;
}

/**
 * Record how far the backfill for `from` has read, keeping every other Settings key and the configured
 * block as the operator wrote it. NEVER BACKWARDS for the same start: two overlapping runs can finish
 * out of order, and the later save must not undo the further point the other one recorded.
 *
 * NOTHING IS WRITTEN WHEN THE BLOCK IS GONE (an operator removed it while the run read): a block holding
 * only `Progress` has no `From`, and every later calendar run would refuse it as a bad setting.
 */
export function MergeCalendarBackfillProgress(settings: string | null | undefined, from: Date, through: Date): string | null {
    const bag = ConnectionSettingsForWrite(settings);
    if (bag === null) return null;
    const raw = bag[CALENDAR_BACKFILL_SETTING];
    if (raw === null || typeof raw !== 'object' || Array.isArray(raw)) return JSON.stringify(bag);
    const block: Record<string, unknown> = { ...(raw as Record<string, unknown>) };
    const stored = backfillProgress(block['Progress']);
    if (stored && stored !== 'Unreadable' && stored.From.getTime() === from.getTime() && stored.Through.getTime() >= through.getTime()) {
        return JSON.stringify(bag);
    }
    bag[CALENDAR_BACKFILL_SETTING] = { ...block, Progress: { From: from.toISOString(), Through: through.toISOString() } };
    return JSON.stringify(bag);
}

export function NextWatermark(current: Date | null, candidate: Date | null, outcome: RunOutcome): Date | null {
    if (!CanAdvanceWatermark(outcome) || candidate === null) {
        return current;
    }
    if (current !== null && candidate.getTime() <= current.getTime()) {
        return current;
    }
    return candidate;
}

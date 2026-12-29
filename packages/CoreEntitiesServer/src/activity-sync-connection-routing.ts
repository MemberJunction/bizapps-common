/**
 * Which Activity Sync Connection columns decide whose mail and calendar the sync reads (#392).
 *
 * The Microsoft 365 credential behind a connection is usually an app-only grant that can read
 * every mailbox in the tenant, and the `Mailbox` column only narrows what the sync ASKS for. So
 * whoever may change these columns can point the hourly sync at any mailbox, or make themselves
 * the connection owner and read the Private activities it ingests. These are the columns only an
 * administrator may set.
 *
 * Pure functions, so the rule is unit-tested without a database.
 *
 * @module @mj-biz-apps/common-core-entities-server
 */
import { UUIDsEqual } from '@memberjunction/global';
import type { mjBizAppsCommonActivitySyncConnectionEntityType } from '@mj-biz-apps/common-entities';
import { NormalizeStored, type StoredValues } from './entity-guards.js';

type ConnectionField = keyof mjBizAppsCommonActivitySyncConnectionEntityType;

/** Text columns that route the sync: compared as trimmed text. */
const ROUTING_TEXT_FIELDS: readonly ConnectionField[] = ['Mailbox', 'CredentialsRef', 'Provider'];

/** Foreign keys that route the sync or decide who owns what it ingests: compared as UUIDs. */
const ROUTING_ID_FIELDS: readonly ConnectionField[] = ['OwnerUserID', 'ActivitySyncProviderTypeID'];

/** Every column the routing rule reads, for the stored-row query. */
export const CONNECTION_ROUTING_FIELDS: readonly ConnectionField[] = [
    ...ROUTING_TEXT_FIELDS,
    ...ROUTING_ID_FIELDS,
    'Settings',
];

/**
 * The calendar watermark the sync engine writes into `Settings` after each calendar run
 * (`CALENDAR_WATERMARK_SETTING` in `@mj-biz-apps/common-activity-sync`). It is the only part of
 * `Settings` an ordinary save may change. Repeated here rather than imported because this package
 * does not depend on Activity Sync; a unit test pins the two together.
 */
export const CALENDAR_WATERMARK_KEY = 'CalendarLastSyncAt';

/**
 * The other positions the engine records inside `Settings` blocks an administrator configures: how far
 * the calendar backfill read (`CalendarBackfill.Progress`) and how far the late-tag sweep read
 * (`Consent.SweptThrough`). Like the watermark they say where the next run starts, never whose mail it
 * reads, and refusing them stopped a sync that runs as an ordinary user from ever recording either. Only
 * these keys are ignored: the rest of each block (the backfill's start, the consent mode and tag) is
 * still an administrator's. Pinned to the engine's own merges by a unit test.
 */
export const ENGINE_POSITION_KEYS: ReadonlyArray<readonly [block: string, key: string]> = [
    ['CalendarBackfill', 'Progress'],
    ['Consent', 'SweptThrough'],
];

/**
 * A JSON value rebuilt with every object's keys sorted, at every depth, so two values that differ
 * only in key order serialize to the same text and any nested difference shows up in it.
 */
function canonical(value: unknown): unknown {
    if (Array.isArray(value)) return value.map(canonical);
    if (value === null || typeof value !== 'object') return value;
    const source = value as Record<string, unknown>;
    const sorted: Record<string, unknown> = {};
    for (const key of Object.keys(source).sort()) sorted[key] = canonical(source[key]);
    return sorted;
}

/**
 * `Settings` with the engine's positions removed (the top-level calendar watermark and
 * {@link ENGINE_POSITION_KEYS}), as stable text for comparison. Everything else, nested objects and
 * arrays included, is compared in full: only key order is ignored.
 */
export function SettingsWithoutWatermark(settings: unknown): string | null {
    const text = NormalizeStored(settings);
    if (text === null) return null;
    let parsed: unknown;
    try {
        parsed = JSON.parse(text);
    } catch {
        // Not JSON: compare the raw text, so any edit to it counts as a change.
        return text;
    }
    if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) return text;
    const bag: Record<string, unknown> = { ...(parsed as Record<string, unknown>) };
    delete bag[CALENDAR_WATERMARK_KEY];
    for (const [blockKey, key] of ENGINE_POSITION_KEYS) {
        const block = bag[blockKey];
        if (block === null || typeof block !== 'object' || Array.isArray(block)) continue;
        const rest: Record<string, unknown> = { ...(block as Record<string, unknown>) };
        delete rest[key];
        bag[blockKey] = rest;
    }
    return Object.keys(bag).length === 0 ? null : JSON.stringify(canonical(bag));
}

function sameID(a: unknown, b: unknown): boolean {
    const left = NormalizeStored(a);
    const right = NormalizeStored(b);
    if (left === null || right === null) return left === right;
    return UUIDsEqual(left, right);
}

/**
 * The routing columns whose value about to be saved differs from the stored row. `current` and
 * `stored` are keyed by field name. An empty list means the save leaves routing alone.
 */
export function ChangedRoutingFields(current: StoredValues, stored: StoredValues): string[] {
    const changed: string[] = [];
    for (const field of ROUTING_TEXT_FIELDS) {
        if (NormalizeStored(current[field]) !== NormalizeStored(stored[field])) changed.push(field);
    }
    for (const field of ROUTING_ID_FIELDS) {
        if (!sameID(current[field], stored[field])) changed.push(field);
    }
    if (SettingsWithoutWatermark(current.Settings) !== SettingsWithoutWatermark(stored.Settings)) {
        changed.push('Settings');
    }
    return changed;
}

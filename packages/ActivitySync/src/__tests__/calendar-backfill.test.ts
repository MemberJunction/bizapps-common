import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * `Settings.CalendarBackfill` (#518 item 2): where a calendar backfill starts, how its progress is kept,
 * and the engine's part — asking the transport, then recording progress only after the slice was written.
 *
 * Shape: `{"CalendarBackfill":{"From":"2022-01-01"}}`. The engine adds
 * `"Progress":{"From":"2022-01-01T00:00:00.000Z","Through":"<instant>"}` as slices land.
 *
 * NOT `LastSyncAt`, NOT the calendar watermark. Both are observation times ("when we last looked"), and
 * reading one as an event time is the bug `GraphCalendarTransport.Fetch` documents. The start is an
 * explicit setting and progress is its own key.
 */
import { describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const TYPE = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';

let connectionRow: Record<string, unknown> = {};
let typeRow: Record<string, unknown> = {};

vi.mock('@memberjunction/core', () => ({
    RunView: class {
        public async RunView(params: { EntityName?: string }) {
            const name = params.EntityName ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') return { Success: true, Results: [connectionRow] };
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') return { Success: true, Results: [typeRow] };
            return { Success: true, Results: [] };
        }
    },
    LogError: () => undefined,
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import type { ConsentIntake, GatherResult, WithdrawResult } from '../consent-intake.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import type { ActivitySourceKind, ActivitySourceQuery, NormalizedItem, RawBatch } from '../types.js';
import { CalendarBackfillFromSettings, CalendarBackfillStart, MergeCalendarBackfillProgress } from '../watermark.js';
import type { ActivityWriter } from '../writer.js';

const FROM = '2022-01-01T00:00:00.000Z';

const NOW = new Date('2026-12-07T12:00:00Z');

describe('CalendarBackfillFromSettings: strict reading (PR #519 review #7)', () => {
    const NOW_AT = new Date('2026-12-07T12:00:00Z');
    it.each([
        ['a day that does not exist', '2022-02-31'],
        ['a bare number', '1'],
        ['a local time with no zone', '2022-01-01T09:00:00'],
        ['prose', 'January 2022'],
    ])('refuses %s as From', (_why, from) => {
        const read = CalendarBackfillFromSettings(JSON.stringify({ CalendarBackfill: { From: from } }), NOW_AT, 'Tagged');
        expect(read.Error).toMatch(/From/);
    });

    it('accepts a date and a zoned timestamp', () => {
        expect(CalendarBackfillFromSettings('{"CalendarBackfill":{"From":"2022-01-01"}}', NOW_AT, 'Tagged').Backfill?.From).toEqual(new Date('2022-01-01T00:00:00Z'));
        expect(CalendarBackfillFromSettings('{"CalendarBackfill":{"From":"2022-01-01T05:00:00-05:00"}}', NOW_AT, 'Tagged').Backfill?.From).toEqual(new Date('2022-01-01T10:00:00Z'));
    });

    it('refuses a From in the future: a typo would otherwise do nothing, silently', () => {
        expect(CalendarBackfillFromSettings('{"CalendarBackfill":{"From":"2027-01-01"}}', NOW_AT, 'Tagged').Error).toMatch(/future/);
    });

    // PR #519 review (rkihm-BC): KnownContact never reads the Private mark, so a backfill there would bring in
    // years of Private meetings in one run. Tagged only, like StandingIgnoresSensitivity.
    it('refuses a backfill on a connection that is not Tagged', () => {
        const read = CalendarBackfillFromSettings('{"CalendarBackfill":{"From":"2022-01-01"}}', NOW_AT, 'KnownContact');
        expect(read.Error).toMatch(/Tagged/);
        expect(CalendarBackfillFromSettings('{"StoreBody":"Full"}', NOW_AT, 'KnownContact')).toEqual({ Backfill: null });
    });

    it('refuses Settings that are JSON but not an object', () => {
        expect(CalendarBackfillFromSettings('[]', NOW_AT, 'Tagged').Error).toMatch(/object/);
        expect(CalendarBackfillFromSettings('"x"', NOW_AT, 'Tagged').Error).toMatch(/object/);
    });
});

describe('CalendarBackfillFromSettings', () => {
    it('no setting, no backfill', () => {
        expect(CalendarBackfillFromSettings(null, NOW, 'Tagged')).toEqual({ Backfill: null });
        expect(CalendarBackfillFromSettings('{"StoreBody":"Full"}', NOW, 'Tagged')).toEqual({ Backfill: null });
    });

    it('reads the start; a date alone means midnight UTC', () => {
        expect(CalendarBackfillFromSettings('{"CalendarBackfill":{"From":"2022-01-01"}}', NOW, 'Tagged')).toEqual({ Backfill: { From: new Date(FROM), Through: null } });
    });

    it('reads progress recorded for the same start', () => {
        const settings = JSON.stringify({ CalendarBackfill: { From: '2022-01-01', Progress: { From: FROM, Through: '2023-05-01T00:00:00.000Z' } } });
        expect(CalendarBackfillFromSettings(settings, NOW, 'Tagged').Backfill?.Through).toEqual(new Date('2023-05-01T00:00:00.000Z'));
    });

    it('ignores progress recorded for another start: moving the start earlier must not skip the years between', () => {
        const settings = JSON.stringify({ CalendarBackfill: { From: '2020-01-01', Progress: { From: FROM, Through: '2023-05-01T00:00:00.000Z' } } });
        expect(CalendarBackfillFromSettings(settings, NOW, 'Tagged').Backfill).toEqual({ From: new Date('2020-01-01T00:00:00.000Z'), Through: null });
    });

    it.each([
        ['a block that is not an object', '{"CalendarBackfill":"2022-01-01"}'],
        ['no From', '{"CalendarBackfill":{}}'],
        ['a From that is not a date', '{"CalendarBackfill":{"From":"last year"}}'],
        ['a From that is not text', '{"CalendarBackfill":{"From":20220101}}'],
        ['progress that is not readable', '{"CalendarBackfill":{"From":"2022-01-01","Progress":{"From":"2022-01-01T00:00:00.000Z","Through":"soon"}}}'],
        ['Settings that are not JSON', '{"CalendarBackfill":'],
    ])('refuses %s, naming the setting', (_label, settings) => {
        const read = CalendarBackfillFromSettings(settings, NOW, 'Tagged');
        expect(read.Backfill).toBeUndefined();
        expect(read.Error).toMatch(/CalendarBackfill/);
    });
});

describe('CalendarBackfillStart', () => {
    it('is the progress mark once there is one, the configured start before', () => {
        expect(CalendarBackfillStart({ From: new Date(FROM), Through: null })).toEqual(new Date(FROM));
        expect(CalendarBackfillStart({ From: new Date(FROM), Through: new Date('2023-05-01T00:00:00Z') })).toEqual(new Date('2023-05-01T00:00:00Z'));
    });
});

describe('MergeCalendarBackfillProgress', () => {
    const base = JSON.stringify({ StoreBody: 'Full', CalendarBackfill: { From: '2022-01-01' } });

    // #518 review: a run that ends after the operator removed the backfill must not write a block with
    // no From back, which every later calendar run would refuse as a bad setting.
    it('writes nothing when the backfill was removed while the run was reading', () => {
        const removed = JSON.stringify({ StoreBody: 'Full' });
        const merged = MergeCalendarBackfillProgress(removed, new Date(FROM), new Date('2023-05-01T00:00:00Z'));
        expect(JSON.parse(merged!)).toEqual({ StoreBody: 'Full' });
        expect(CalendarBackfillFromSettings(merged, NOW, 'Tagged')).toEqual({ Backfill: null });
    });

    it('records progress under the start it belongs to, keeping every other key', () => {
        const merged = JSON.parse(MergeCalendarBackfillProgress(base, new Date(FROM), new Date('2023-05-01T00:00:00Z'))!);
        expect(merged).toEqual({ StoreBody: 'Full', CalendarBackfill: { From: '2022-01-01', Progress: { From: FROM, Through: '2023-05-01T00:00:00.000Z' } } });
    });

    it('never moves progress backwards: two overlapping runs can finish out of order', () => {
        const ahead = MergeCalendarBackfillProgress(base, new Date(FROM), new Date('2024-01-01T00:00:00Z'));
        const behind = JSON.parse(MergeCalendarBackfillProgress(ahead, new Date(FROM), new Date('2023-01-01T00:00:00Z'))!);
        expect(behind.CalendarBackfill.Progress.Through).toBe('2024-01-01T00:00:00.000Z');
    });

    it('progress for a new start replaces progress for an old one', () => {
        const old = MergeCalendarBackfillProgress(base, new Date(FROM), new Date('2024-01-01T00:00:00Z'));
        const restarted = JSON.parse(MergeCalendarBackfillProgress(old, new Date('2020-01-01T00:00:00Z'), new Date('2021-01-01T00:00:00Z'))!);
        expect(restarted.CalendarBackfill.Progress).toEqual({ From: '2020-01-01T00:00:00.000Z', Through: '2021-01-01T00:00:00.000Z' });
    });
});

/** A calendar fixture whose transport says how far a backfill got. */
class BackfillingFixture extends FixtureActivitySyncProvider {
    public constructor(items: NormalizedItem[], private readonly through: Date | undefined, kind: ActivitySourceKind = 'Calendar') {
        super(items, kind);
    }
    protected override async FetchRaw(query: ActivitySourceQuery): Promise<RawBatch> {
        const raw = await super.FetchRaw(query);
        return { ...raw, BackfillThrough: query.CalendarBackfillFrom ? this.through : undefined };
    }
}

function meeting(id: string): NormalizedItem {
    return {
        ExternalID: id,
        ExternalThreadID: null,
        TypeCode: 'Meeting',
        Subject: 'QBR',
        Body: null,
        StartedAt: new Date('2022-03-01T10:00:00Z'),
        EndedAt: null,
        Participants: [
            { Address: 'rep@tenant.test', Name: null, Role: 'Organizer', IdentityKind: 'Email' },
            { Address: 'buyer@acme.test', Name: null, Role: 'Attendee', IdentityKind: 'Email' },
        ],
        HasAttachments: false,
        Location: null,
        Direction: 'Outbound',
        Cancelled: false,
        Raw: { iCalUId: id, categories: ['AIDP'], sensitivity: 'normal' },
    };
}

function recordingEntity(sink: Array<Record<string, unknown>>) {
    const row: Record<string, unknown> = { Settings: connectionRow['Settings'] };
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'Load') return async () => true;
            if (prop === 'Save') return async () => { sink.push({ ...target }); return true; };
            if (prop === 'LatestResult') return {};
            if (prop === 'ID') return 'row-1';
            return target[prop];
        },
        set(target, prop: string, value) { target[prop] = value; return true; },
    });
}

async function run(settings: Record<string, unknown>, plugin: FixtureActivitySyncProvider, writeFails = false, dryRun = false) {
    connectionRow = {
        ID: CONN, Status: 'Active', Provider: 'Microsoft365', Mailbox: 'rep@tenant.test', OwnerUserID: null,
        StartAt: null, EndAt: null, LastSyncAt: null, ActivitySyncProviderTypeID: TYPE,
        SkippedContentPolicy: null, EncryptionKeyID: null, Settings: JSON.stringify({ Consent: { Mode: 'Tagged', Tag: 'AIDP' }, ...settings }),
    };
    typeRow = {
        ID: TYPE, Code: 'Microsoft365', DriverClass: 'Microsoft365', DefaultQualificationPolicy: 'Exclude',
        CalendarDriverClass: 'Microsoft365Calendar', IsActive: true, DefaultSkippedContentPolicy: null, DefaultEncryptionKeyID: null,
    };
    const saved: Array<Record<string, unknown>> = [];
    const resolution: IdentityResolution = { LookupFailed: false, Resolved: [], Unresolved: [], Known: new Map() };
    const resolver = { Resolve: async () => resolution } as unknown as IdentityResolver;
    const writer = {
        Write: async () => (writeFails ? { Success: false, AlreadyPresent: false, ActivityID: null, Issues: ['deadlock victim'] } : { Success: true, AlreadyPresent: false, ActivityID: 'act-1', Issues: [] }),
    } as unknown as ActivityWriter;
    const intake = {
        Gather: async (_p: unknown, _q: unknown, batch: readonly NormalizedItem[]): Promise<GatherResult> =>
            ({ Items: [...batch], Prior: new Map(), Issues: [], SweptThrough: null }),
        Withdraw: async (): Promise<WithdrawResult> => ({ Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] }),
    } as unknown as ConsentIntake;
    const provider = { Entities: [], ...createInMemoryLockProvider().sql, GetEntityObject: async () => recordingEntity(saved) } as unknown as IMetadataProvider;
    const engine = new ActivitySyncEngine(resolver, writer, undefined, null, null, intake);
    const result = await engine.Run(CONN, { DryRun: dryRun, TriggerType: 'Manual', Limit: 10 }, provider, { ID: 'user-1' } as UserInfo, plugin);
    const progress = saved
        .map((r) => (typeof r['Settings'] === 'string' && r['Settings'].startsWith('{') && r['Settings'].endsWith('}') ? JSON.parse(r['Settings']).CalendarBackfill?.Progress : undefined))
        .filter(Boolean);
    return { result, progress, saved };
}

describe('ActivitySyncEngine: calendar backfill', () => {
    const THROUGH = new Date('2023-05-01T00:00:00Z');

    it('asks the calendar transport to backfill from the configured start, then records progress', async () => {
        const plugin = new BackfillingFixture([meeting('ical-1')], THROUGH);
        const { result, progress } = await run({ CalendarBackfill: { From: '2022-01-01' } }, plugin);
        expect(result.Success, result.Issues.join(' | ')).toBe(true);
        expect(plugin.Calls[0].CalendarBackfillFrom).toEqual(new Date(FROM));
        expect(progress).toEqual([{ From: FROM, Through: THROUGH.toISOString() }]);
    });

    // PR #519 review #3: Settings re-read for the stamp were parsed leniently, so a typo saved during the
    // run became `{}` and the save replaced the whole column, consent block included.
    it('leaves Settings an operator broke during the run exactly as they are', async () => {
        const BROKEN = '{"Consent":{"Mode":"Tagged","Tag":"AIDP"},"CalendarBackfill":{"From":"2022-01-01"';
        class BrokenMidRun extends BackfillingFixture {
            protected override async FetchRaw(query: ActivitySourceQuery): Promise<RawBatch> {
                const raw = await super.FetchRaw(query);
                connectionRow['Settings'] = BROKEN;
                return raw;
            }
        }
        const { result, saved } = await run({ CalendarBackfill: { From: '2022-01-01' } }, new BrokenMidRun([meeting('ical-1')], THROUGH));
        expect(saved.length, 'something was saved').toBeGreaterThan(0);
        expect(saved.map((r) => r['Settings'])).toEqual(saved.map(() => BROKEN));
        expect(result.Issues.join(' ')).toContain('Failed to persist the calendar backfill position');
    });

    it('resumes from the recorded progress', async () => {
        const plugin = new BackfillingFixture([], new Date('2024-01-01T00:00:00Z'));
        await run({ CalendarBackfill: { From: '2022-01-01', Progress: { From: FROM, Through: THROUGH.toISOString() } } }, plugin);
        expect(plugin.Calls[0].CalendarBackfillFrom).toEqual(THROUGH);
    });

    it('does not record progress when an item of the slice failed to write: the next run reads it again', async () => {
        const plugin = new BackfillingFixture([meeting('ical-1')], THROUGH);
        const { result, progress } = await run({ CalendarBackfill: { From: '2022-01-01' } }, plugin, true);
        expect(result.Failed).toBeGreaterThan(0);
        expect(progress).toEqual([]);
    });

    it('a dry run records nothing', async () => {
        const plugin = new BackfillingFixture([meeting('ical-1')], THROUGH);
        const { progress } = await run({ CalendarBackfill: { From: '2022-01-01' } }, plugin, false, true);
        expect(plugin.Calls[0].CalendarBackfillFrom).toEqual(new Date(FROM));
        expect(progress).toEqual([]);
    });

    it('the mail surface of the same connection is never asked to backfill', async () => {
        const plugin = new BackfillingFixture([], THROUGH, 'Message');
        await run({ CalendarBackfill: { From: '2022-01-01' } }, plugin);
        expect(plugin.Calls[0].CalendarBackfillFrom).toBeUndefined();
    });

    it('a KnownContact connection is refused a backfill before the calendar is read', async () => {
        const plugin = new BackfillingFixture([meeting('ical-1')], THROUGH);
        const { result, progress } = await run({ Consent: { Mode: 'KnownContact' }, CalendarBackfill: { From: '2022-01-01' } }, plugin);
        expect(result.Success).toBe(false);
        expect(result.Issues.join(' ')).toMatch(/CalendarBackfill.*Tagged/);
        expect(plugin.Calls).toHaveLength(0);
        expect(progress).toEqual([]);
    });

    it('a setting that cannot be read stops the calendar run before the calendar is read', async () => {
        const plugin = new BackfillingFixture([meeting('ical-1')], THROUGH);
        const { result } = await run({ CalendarBackfill: { From: 'last year' } }, plugin);
        expect(result.Success).toBe(false);
        expect(result.Issues.join(' ')).toMatch(/CalendarBackfill/);
        expect(plugin.Calls).toHaveLength(0);
    });
});

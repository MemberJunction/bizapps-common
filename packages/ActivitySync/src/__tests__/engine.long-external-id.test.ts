import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * A meeting whose iCalUId is longer than the ExternalID column must not stop the calendar for good.
 *
 * Production, Dec 2026: one Google Calendar invite (iCalUId 448 characters) in a backfill slice. MJ
 * refused to save it ("External ID cannot be longer than 400 characters"), the Failed detail row had the
 * same id and was refused too, the run failed, the backfill position stayed, and every hourly run read
 * the same slice and failed the same way.
 *
 * Real code here: MapGraphEvent, StableItem (as the consent intake applies it), ActivityWriter and
 * ActivitySyncEngine. Only the database is simulated: the entity mock applies MJ BaseEntity's
 * max-length rule, with MJ's message, to ExternalID on every entity that has one.
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const TYPE = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';
let connectionRow: Record<string, unknown> = {};
let typeRow: Record<string, unknown> = {};
/** The Activity table: ExternalID -> Activity ID. */
const stored = new Map<string, string>();

vi.mock('@memberjunction/core', () => ({
    RunView: class MockRunView {
        public static FromMetadataProvider() {
            return new MockRunView();
        }
        public async RunView(params: { EntityName?: string; ExtraFilter?: string }) {
            const name = params.EntityName ?? '';
            const filter = params.ExtraFilter ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') return { Success: true, Results: [connectionRow] };
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') return { Success: true, Results: [typeRow] };
            if (filter.startsWith('Code =')) return { Success: true, Results: [{ ID: 'type-meeting' }] };
            if (name === 'MJ_BizApps_Common: Activities') {
                const hit = [...stored.entries()].find(([ext]) => filter.includes(`'${ext}'`));
                return { Success: true, Results: hit ? [{ ID: hit[1] }] : [] };
            }
            return { Success: true, Results: [] };
        }
        public async RunViews(requests: Array<{ EntityName?: string; ExtraFilter?: string }>) {
            return Promise.all(requests.map((r) => this.RunView(r)));
        }
    },
    LogError: () => undefined,
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { StableItem } from '../consent.js';
import type { ConsentIntake, GatherResult, WithdrawResult } from '../consent-intake.js';
import { EXTERNAL_ID_MAX_LENGTH, ExternalKey } from '../external-key.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import { MapGraphEvent } from '../providers/MSGraphCalendarSyncProvider.js';
import type { ActivitySourceQuery, NormalizedItem, RawBatch } from '../types.js';
import { ActivityWriter } from '../writer.js';

const FROM = '2022-01-01T00:00:00.000Z';
const THROUGH = new Date('2024-11-26T18:44:59.999Z');
const VCAL_HEADER = '040000008200E00074C5B7101A82E0080000000000000000000000000000000000000000B80000007643616C2D55696401000000';
const iCal = (senderUid: string): string => `${VCAL_HEADER}${Buffer.from(senderUid).toString('hex').toUpperCase()}00`; // NUL-terminated UID
const LONG = iCal(`${'a1b2c3d4e5'.repeat(15)}abcdefghij@google.com`); // 448, as in production
const SHORT = iCal('3hl9q@google.com');

function graphEvent(id: string, iCalUId: string) {
    return {
        id, iCalUId, subject: 'QBR', categories: ['AIDP'], sensitivity: 'normal',
        start: { dateTime: '2024-07-08T18:00:00.0000000', timeZone: 'UTC' },
        end: { dateTime: '2024-07-08T19:00:00.0000000', timeZone: 'UTC' },
        organizer: { emailAddress: { address: 'rep@tenant.test' } },
        attendees: [{ emailAddress: { address: 'buyer@acme.test' }, type: 'required' }],
    };
}

function mapped(id: string, iCalUId: string): NormalizedItem {
    const issues: string[] = [];
    const item = MapGraphEvent(graphEvent(id, iCalUId) as never, issues);
    if (!item) throw new Error(issues.join('; '));
    return item;
}

class BackfillingFixture extends FixtureActivitySyncProvider {
    public constructor(items: NormalizedItem[]) { super(items, 'Calendar'); }
    protected override async FetchRaw(query: ActivitySourceQuery): Promise<RawBatch> {
        const raw = await super.FetchRaw(query);
        return { ...raw, BackfillThrough: query.CalendarBackfillFrom ? THROUGH : undefined };
    }
}

/** MJ BaseEntity's max-length check, as the database layer applies it. */
const refused: string[] = [];
function entity(entityName: string, settingsSink: string[]) {
    const row: Record<string, unknown> = { Settings: connectionRow['Settings'] };
    let latest: { CompleteMessage?: string } = {};
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'Load') return async () => true;
            if (prop === 'LatestResult') return latest;
            if (prop === 'ID') return target['ID'] ?? `id-${entityName}`;
            if (prop === 'Save') {
                return async () => {
                    const ext = target['ExternalID'];
                    if (typeof ext === 'string' && ext.length > EXTERNAL_ID_MAX_LENGTH) {
                        latest = { CompleteMessage: `External ID cannot be longer than 400 characters. Current value is ${ext.length} characters` };
                        refused.push(entityName);
                        return false;
                    }
                    if (entityName === 'MJ_BizApps_Common: Activities' && typeof ext === 'string') {
                        target['ID'] = `act-${stored.size + 1}`;
                        stored.set(ext, target['ID'] as string);
                    }
                    if (typeof target['Settings'] === 'string') settingsSink.push(target['Settings']);
                    return true;
                };
            }
            return target[prop];
        },
        set(target, prop: string, value) { target[prop] = value; return true; },
    });
}

async function hourlyRun(settings: Record<string, unknown>, plugin: BackfillingFixture, consent: Record<string, unknown> = { Mode: 'Tagged', Tag: 'AIDP' }) {
    connectionRow = {
        ID: CONN, Status: 'Active', Provider: 'Microsoft365', Mailbox: 'rep@tenant.test', OwnerUserID: null,
        StartAt: null, EndAt: null, LastSyncAt: null, ActivitySyncProviderTypeID: TYPE,
        SkippedContentPolicy: null, EncryptionKeyID: null,
        Settings: JSON.stringify({ Consent: consent, ...settings }),
    };
    typeRow = {
        ID: TYPE, Code: 'Microsoft365', DriverClass: 'Microsoft365', DefaultQualificationPolicy: 'Exclude',
        CalendarDriverClass: 'Microsoft365Calendar', IsActive: true, DefaultSkippedContentPolicy: null, DefaultEncryptionKeyID: null,
    };
    const settingsSaved: string[] = [];
    const resolution: IdentityResolution = { LookupFailed: false, Resolved: [], Unresolved: [], Known: new Map() };
    const resolver = { Resolve: async () => resolution } as unknown as IdentityResolver;
    // As the real intake does: every item re-keyed to its stable id.
    const intake = {
        Gather: async (_p: unknown, _q: unknown, batch: readonly NormalizedItem[]): Promise<GatherResult> =>
            ({ Items: batch.map((i) => StableItem(i, 'Calendar')), Prior: new Map(), Issues: [], SweptThrough: null }),
        Withdraw: async (): Promise<WithdrawResult> => ({ Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] }),
    } as unknown as ConsentIntake;
    const provider = {
        Entities: [],
        BeginEntityTransaction: async () => ({ Commit: async () => undefined, Rollback: async () => undefined }),
        ...createInMemoryLockProvider().sql, GetEntityObject: async (name: string) => entity(name, settingsSaved),
    } as unknown as IMetadataProvider;
    const engine = new ActivitySyncEngine(resolver, new ActivityWriter(), undefined, null, null, intake);
    const result = await engine.Run(CONN, { DryRun: false, TriggerType: 'Scheduled', Limit: 10 }, provider, { ID: 'user-1' } as UserInfo, plugin);
    const progress = settingsSaved.map((s) => JSON.parse(s).CalendarBackfill?.Progress).filter(Boolean);
    return { result, progress };
}

describe('ActivitySyncEngine: a meeting id longer than the ExternalID column', () => {
    beforeEach(() => { stored.clear(); refused.length = 0; });

    it('the production meeting is written, under a key that fits, and the backfill moves on', async () => {
        expect(LONG).toHaveLength(448);
        const plugin = new BackfillingFixture([mapped('graph-1', SHORT), mapped('graph-2', LONG)]);
        const { result, progress } = await hourlyRun({ CalendarBackfill: { From: '2022-01-01' } }, plugin);

        expect(result.Failed, result.Issues.join(' | ')).toBe(0);
        expect(result.Included).toBe(2);
        expect(refused).toEqual([]);
        expect([...stored.keys()]).toEqual([SHORT, ExternalKey(LONG)]);
        expect(progress).toEqual([{ From: FROM, Through: THROUGH.toISOString() }]);
    });

    it('the next run sees it as already written, by the same key', async () => {
        const settings = { CalendarBackfill: { From: '2022-01-01' } };
        await hourlyRun(settings, new BackfillingFixture([mapped('graph-2', LONG)]));
        const again = await hourlyRun(settings, new BackfillingFixture([mapped('graph-2-other-mailbox', LONG)]));
        expect(again.result.Failed).toBe(0);
        expect(again.result.Duplicates).toBe(1);
        expect(stored.size).toBe(1);
    });

    it('KnownContact mode (no consent intake) keys an over-long provider id the same way: no refused row, no lost audit', async () => {
        // A provider is free to hand back any id; only the Tagged intake used to cut it to the column.
        const long = mapped('g'.repeat(450), SHORT);
        const { result } = await hourlyRun({}, new BackfillingFixture([{ ...long, ExternalID: 'g'.repeat(450) }]), { Mode: 'KnownContact' });
        expect(refused, result.Issues.join(' | ')).toEqual([]);
        expect(result.Failed).toBe(0);
    });
});

import { createInMemoryLockProvider } from './lock-mock.js';
/**
 * One item must not stop a mailbox, and a person's pause must not be undone by a run.
 *
 * Production, Dec 2026: one meeting whose id did not fit its column failed every hourly run, and because
 * a failed item keeps the backfill position and the watermark where they are, the calendar never moved
 * past it. #551 fixed that id. This file covers the rest of the same class:
 *
 * - every other text a provider hands over that has a narrower column (Location, the thread id, a
 *   participant address) is made to fit, so MJ does not refuse the row;
 * - an item that still fails on every run (any cause) is set aside after a bounded number of failed runs,
 *   so the sync moves on and the failure stays on record;
 * - a refused save is logged with what was being saved;
 * - a run that fails does not overwrite a connection a person paused (or disabled) while it ran.
 *
 * Real code here: ActivityWriter and ActivitySyncEngine. Only the database is simulated: the entity mock
 * applies MJ BaseEntity's max-length rule, with MJ's message, to each column below, and can be told to
 * refuse one row the way a database refuses it.
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

const CONN = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const OTHER_CONN = '7c9e6679-7425-40de-944b-e07fc1f90ae7';
const TYPE = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';
const RUN_A = 'a1111111-1111-4111-8111-111111111111';
const RUN_B = 'b2222222-2222-4222-8222-222222222222';
const RUN_C = 'c3333333-3333-4333-8333-333333333333';

/** Column widths, as the production schema has them (INFORMATION_SCHEMA, Dec 2026). */
const WIDTHS: Record<string, Record<string, number>> = {
    'MJ_BizApps_Common: Activities': { ExternalID: 400, ExternalThreadID: 400, Location: 500, Title: 500 },
    'MJ_BizApps_Common: Activity Sync Run Details': { ExternalID: 400, ExternalThreadID: 400, DecidedByStage: 100 },
    'MJ_BizApps_Common: Activity Links': { IdentityValue: 320 },
};

let connectionRow: Record<string, unknown> = {};
let typeRow: Record<string, unknown> = {};
/** What a person changed on the connection after the run loaded it. */
let liveConnection: Record<string, unknown> = {};
/** Activity Sync Run Details already in the database, for the prior-failure lookup. */
let priorDetails: Array<{ ExternalID: string; ActivitySyncRunID: string; Decision: string; DecidedByStage: string }> = [];
let priorRuns: Array<{ ID: string; ActivitySyncConnectionID: string }> = [];
let priorLookupFails = false;
/** A Title the "database" refuses, every time, as a trigger or a constraint would. */
let poisonTitle: string | null = null;
/** A Title whose save throws, as MJ does when a trigger aborts the transaction. */
let throwTitle: string | null = null;
let refuseConnectionSave = false;
/** What the consent intake reports as swept through, for the late-tag sweep position. */
let sweptThrough: Date | null = null;
/** An ExternalID whose run detail the "database" refuses. */
let refuseDetailFor: string | null = null;

const stored = new Map<string, string>();
const saved: Record<string, Array<Record<string, unknown>>> = {};
const refused: string[] = [];
const logged: string[] = [];

function matchesIn(filter: string, field: string, value: string): boolean {
    const m = filter.match(new RegExp(`${field} IN \\(([^)]*)\\)`));
    return !!m && m[1].split(',').map((s) => s.trim().replace(/^'|'$/g, '').replace(/''/g, "'")).includes(value);
}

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
            if (name === 'MJ_BizApps_Common: Activity Sync Run Details' && filter.includes("Decision = 'Failed'")) {
                if (priorLookupFails) return { Success: false, ErrorMessage: 'timeout', Results: [] };
                const rows = priorDetails.filter(
                    (d) => d.Decision === 'Failed' && matchesIn(filter, 'ExternalID', d.ExternalID) && matchesIn(filter, 'DecidedByStage', d.DecidedByStage),
                );
                return { Success: true, Results: rows };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Runs') {
                const conn = filter.match(/ActivitySyncConnectionID = '([^']+)'/)?.[1];
                const rows = priorRuns.filter((r) => matchesIn(filter, 'ID', r.ID) && r.ActivitySyncConnectionID === conn);
                return { Success: true, Results: rows };
            }
            return { Success: true, Results: [] };
        }
        public async RunViews(requests: Array<{ EntityName?: string; ExtraFilter?: string }>) {
            return Promise.all(requests.map((r) => this.RunView(r)));
        }
    },
    LogError: (message: unknown) => { logged.push(String(message)); },
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { StableItem } from '../consent.js';
import type { ConsentIntake, GatherResult, WithdrawResult } from '../consent-intake.js';
import { ExternalKey } from '../external-key.js';
import { RegisterActivitySyncLimits, ResetActivitySyncLimits } from '../limits.config.js';
import type { IdentityResolver, IdentityResolution } from '../identity.js';
import type { IQualificationStage } from '../qualification.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import type { ActivitySourceKind, ActivitySourceQuery, NormalizedItem, RawBatch } from '../types.js';
import { ActivityWriter } from '../writer.js';

const FROM = '2022-01-01T00:00:00.000Z';
const THROUGH = new Date('2024-11-26T18:44:59.999Z');

let seq = 0;
function meeting(over: Partial<NormalizedItem> = {}): NormalizedItem {
    seq++;
    return {
        ExternalID: `ical-${seq}`,
        ExternalThreadID: null,
        TypeCode: 'Meeting',
        Subject: `Meeting ${seq}`,
        Body: null,
        StartedAt: new Date(Date.UTC(2024, 6, seq)),
        EndedAt: new Date(Date.UTC(2024, 6, seq, 1)),
        Location: null,
        HasAttachments: false,
        Direction: 'Internal',
        Participants: [{ Address: 'buyer@acme.test', Name: null, Role: 'Attendee', IdentityKind: 'Email' }],
        Cancelled: false,
        Raw: { categories: ['AIDP'] },
        ...over,
    } as NormalizedItem;
}

class BackfillingFixture extends FixtureActivitySyncProvider {
    public constructor(items: NormalizedItem[], kind: ActivitySourceKind = 'Calendar') { super(items, kind); }
    protected override async FetchRaw(query: ActivitySourceQuery): Promise<RawBatch> {
        const raw = await super.FetchRaw(query);
        return { ...raw, BackfillThrough: query.CalendarBackfillFrom ? THROUGH : undefined };
    }
}

/** MJ BaseEntity's max-length check and a refused row, as the database layer applies them. */
function entity(entityName: string) {
    const row: Record<string, unknown> = {};
    let latest: { CompleteMessage?: string } = {};
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'Load') {
                return async () => {
                    if (entityName === 'MJ_BizApps_Common: Activity Sync Connections') Object.assign(target, connectionRow, liveConnection);
                    return true;
                };
            }
            if (prop === 'LatestResult') return latest;
            if (prop === 'ID') return target['ID'] ?? `id-${entityName}`;
            if (prop === 'Save') {
                return async () => {
                    for (const [field, width] of Object.entries(WIDTHS[entityName] ?? {})) {
                        const value = target[field];
                        if (typeof value === 'string' && value.length > width) {
                            latest = { CompleteMessage: `${field} cannot be longer than ${width} characters. Current value is ${value.length} characters` };
                            refused.push(`${entityName}.${field}`);
                            return false;
                        }
                    }
                    if (entityName === 'MJ_BizApps_Common: Activities' && throwTitle !== null && target['Title'] === throwTitle) {
                        throw new Error('TransactionError: Transaction has been aborted.');
                    }
                    if (entityName === 'MJ_BizApps_Common: Activities' && poisonTitle !== null && target['Title'] === poisonTitle) {
                        latest = { CompleteMessage: 'The database refused this row.' };
                        refused.push(`${entityName}.Title`);
                        return false;
                    }
                    if (entityName === 'MJ_BizApps_Common: Activity Sync Run Details' && target['ExternalID'] === refuseDetailFor) {
                        latest = { CompleteMessage: 'Run detail refused.' };
                        return false;
                    }
                    if (entityName === 'MJ_BizApps_Common: Activity Sync Connections' && refuseConnectionSave) {
                        latest = { CompleteMessage: 'Connection save refused.' };
                        return false;
                    }
                    if (entityName === 'MJ_BizApps_Common: Activities' && typeof target['ExternalID'] === 'string') {
                        target['ID'] = `act-${stored.size + 1}`;
                        stored.set(target['ExternalID'] as string, target['ID'] as string);
                    }
                    (saved[entityName] ??= []).push({ ...target });
                    return true;
                };
            }
            return target[prop];
        },
        set(target, prop: string, value) { target[prop] = value; return true; },
    });
}

async function hourlyRun(
    plugin: BackfillingFixture,
    settings: Record<string, unknown> = { CalendarBackfill: { From: '2022-01-01' } },
    options: { Consent?: Record<string, unknown>; Stages?: IQualificationStage[] } = {},
) {
    for (const k of Object.keys(saved)) delete saved[k]; // each run reports only its own saves
    connectionRow = {
        ID: CONN, Status: 'Active', Provider: 'Microsoft365', Mailbox: 'rep@tenant.test', OwnerUserID: null,
        StartAt: null, EndAt: null, LastSyncAt: null, ActivitySyncProviderTypeID: TYPE,
        SkippedContentPolicy: null, EncryptionKeyID: null, LastError: null,
        Settings: JSON.stringify({ Consent: options.Consent ?? { Mode: 'Tagged', Tag: 'AIDP' }, ...settings }),
    };
    typeRow = {
        ID: TYPE, Code: 'Microsoft365', DriverClass: 'Microsoft365', DefaultQualificationPolicy: 'Exclude',
        CalendarDriverClass: 'Microsoft365Calendar', IsActive: true, DefaultSkippedContentPolicy: null, DefaultEncryptionKeyID: null,
    };
    // Every participant is unresolved, so each becomes an identity link.
    const resolver = {
        Resolve: async (participants: NormalizedItem['Participants']): Promise<IdentityResolution> => ({
            LookupFailed: false,
            Resolved: [],
            Unresolved: participants.map((p) => ({ Kind: p.IdentityKind, Value: p.Address, Role: p.Role })),
            Known: new Map(),
        }),
    } as unknown as IdentityResolver;
    const intake = {
        Gather: async (_p: unknown, _q: unknown, batch: readonly NormalizedItem[]): Promise<GatherResult> =>
            ({ Items: batch.map((i) => StableItem(i, plugin.Kind)), Prior: new Map(), Issues: [], SweptThrough: sweptThrough }),
        Withdraw: async (): Promise<WithdrawResult> => ({ Withdrawn: 0, Unknown: 0, Issues: [], Revoked: [] }),
    } as unknown as ConsentIntake;
    const provider = {
        Entities: [],
        BeginEntityTransaction: async () => ({ Commit: async () => undefined, Rollback: async () => undefined }),
        ...createInMemoryLockProvider().sql, GetEntityObject: async (name: string) => entity(name),
    } as unknown as IMetadataProvider;
    const engine = new ActivitySyncEngine(resolver, new ActivityWriter(), options.Stages, null, null, intake);
    const result = await engine.Run(CONN, { DryRun: false, TriggerType: 'Scheduled', Limit: 10 }, provider, { ID: 'user-1' } as UserInfo, plugin);
    const connectionSaves = saved['MJ_BizApps_Common: Activity Sync Connections'] ?? [];
    const progress = connectionSaves
        .map((s) => (typeof s['Settings'] === 'string' ? JSON.parse(s['Settings'] as string).CalendarBackfill?.Progress : undefined))
        .filter(Boolean);
    return {
        result,
        progress,
        activities: saved['MJ_BizApps_Common: Activities'] ?? [],
        details: saved['MJ_BizApps_Common: Activity Sync Run Details'] ?? [],
        links: saved['MJ_BizApps_Common: Activity Links'] ?? [],
        health: connectionSaves[connectionSaves.length - 1],
        mailWatermark: connectionSaves.map((s) => s['LastSyncAt']).filter(Boolean),
        sweep: connectionSaves
            .map((s) => (typeof s['Settings'] === 'string' ? JSON.parse(s['Settings'] as string).Consent?.SweptThrough : undefined))
            .filter(Boolean),
    };
}

function failedBefore(externalID: string, runs: string[], stage = 'Write', connection = CONN): void {
    for (const run of runs) {
        priorDetails.push({ ExternalID: externalID, ActivitySyncRunID: run, Decision: 'Failed', DecidedByStage: stage });
        if (!priorRuns.some((r) => r.ID === run)) priorRuns.push({ ID: run, ActivitySyncConnectionID: connection });
    }
}

beforeEach(() => {
    stored.clear();
    for (const k of Object.keys(saved)) delete saved[k];
    refused.length = 0;
    logged.length = 0;
    liveConnection = {};
    priorDetails = [];
    priorRuns = [];
    priorLookupFails = false;
    poisonTitle = null;
    throwTitle = null;
    refuseConnectionSave = false;
    refuseDetailFor = null;
    sweptThrough = null;
    ResetActivitySyncLimits();
});

describe('a provider text longer than its column', () => {
    it('a meeting Location over 500 characters is cut to the column, and the backfill moves on', async () => {
        const place = 'Conference bridge: '.padEnd(600, 'x');
        const { result, activities, progress } = await hourlyRun(new BackfillingFixture([meeting({ Location: place })]));

        expect(refused, result.Issues.join(' | ')).toEqual([]);
        expect(result.Included).toBe(1);
        expect(activities[0]['Location']).toBe(place.slice(0, 500));
        expect(progress).toEqual([{ From: FROM, Through: THROUGH.toISOString() }]);
    });

    it('a Location of exactly 500 characters is stored unchanged', async () => {
        const place = 'y'.repeat(500);
        const { activities } = await hourlyRun(new BackfillingFixture([meeting({ Location: place })]));
        expect(activities[0]['Location']).toBe(place);
    });

    it('the cut never splits a character made of two UTF-16 units', async () => {
        const place = `${'z'.repeat(499)}😀tail`; // the emoji's first unit is the 500th
        const { activities } = await hourlyRun(new BackfillingFixture([meeting({ Location: place })]));
        expect(activities[0]['Location']).toBe('z'.repeat(499));
    });

    it('a thread id over 400 characters is keyed like the id: written on the Activity and the run detail, the same key for the same thread', async () => {
        const thread = `series-${'s'.repeat(450)}`;
        const { result, activities, details } = await hourlyRun(new BackfillingFixture([
            meeting({ ExternalThreadID: thread }),
            meeting({ ExternalThreadID: thread }),
        ]));

        expect(refused, result.Issues.join(' | ')).toEqual([]);
        expect(result.Included).toBe(2);
        expect(activities.map((a) => a['ExternalThreadID'])).toEqual([ExternalKey(thread), ExternalKey(thread)]);
        expect(details.map((d) => d['ExternalThreadID'])).toEqual([ExternalKey(thread), ExternalKey(thread)]);
    });

    it('a participant address over 320 characters gets no link; the meeting and its other links are written, and the run says so', async () => {
        const huge = `${'q'.repeat(330)}@acme.test`;
        const { result, links } = await hourlyRun(new BackfillingFixture([meeting({
            Participants: [
                { Address: 'buyer@acme.test', Name: null, Role: 'Attendee', IdentityKind: 'Email' },
                { Address: huge, Name: null, Role: 'Attendee', IdentityKind: 'Email' },
            ],
        })]));

        expect(refused, result.Issues.join(' | ')).toEqual([]);
        expect(result.Included).toBe(1);
        expect(links.map((l) => l['IdentityValue'])).toEqual(['buyer@acme.test']);
        expect(result.Issues.join(' | ')).toMatch(/an address \(role Attendee\) is longer than 320 characters/);
        expect(result.Issues.join(' | ')).not.toContain(huge);
    });

    it('an address of exactly 320 characters keeps its link', async () => {
        const edge = `${'q'.repeat(310)}@acme.test`;
        expect(edge).toHaveLength(320);
        const { links } = await hourlyRun(new BackfillingFixture([meeting({
            Participants: [{ Address: edge, Name: null, Role: 'Attendee', IdentityKind: 'Email' }],
        })]));
        expect(links.map((l) => l['IdentityValue'])).toEqual([edge]);
    });
});

describe('an item that fails on every run', () => {
    it('its first failures keep the backfill where it is, as before', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A]);
        const { result, progress, details } = await hourlyRun(new BackfillingFixture([meeting(), bad]));

        expect(result.Failed).toBe(1);
        expect(progress).toEqual([]);
        expect(details.find((d) => d['ExternalID'] === bad.ExternalID)?.['Reason']).not.toMatch(/^Set aside/);
    });

    it('after failing in 3 runs it is set aside: the backfill moves on and the failure stays on record', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B]);
        const { result, progress, details, health } = await hourlyRun(new BackfillingFixture([meeting(), bad]));

        expect(result.Failed).toBe(1);
        expect(result.Included).toBe(1);
        expect(progress).toEqual([{ From: FROM, Through: THROUGH.toISOString() }]);
        const row = details.find((d) => d['ExternalID'] === bad.ExternalID);
        expect(row?.['Decision']).toBe('Failed');
        expect(row?.['Reason']).toMatch(/^Set aside after 3 failed runs/);
        expect(row?.['Reason']).toMatch(/The database refused this row\./);
        expect(result.Issues.join(' | ')).toMatch(/set aside/i);
        // Still a failed run, so the connection shows it.
        expect(health?.['Status']).toBe('Error');
    });

    it('the mail watermark moves past a set-aside message too', async () => {
        poisonTitle = 'POISON';
        const good = meeting({ TypeCode: 'Email', EndedAt: null });
        const bad = meeting({ TypeCode: 'Email', EndedAt: null, Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B]);
        const { mailWatermark } = await hourlyRun(new BackfillingFixture([good, bad], 'Message'), {});
        expect(mailWatermark).toEqual([bad.StartedAt]);
    });

    it('is not set aside when nothing else in the run was written: no proof the database itself works', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B]);
        const { progress, details } = await hourlyRun(new BackfillingFixture([bad]));

        expect(progress).toEqual([]);
        expect(details[0]?.['Reason']).not.toMatch(/^Set aside/);
    });

    it('a duplicate is no proof: when inserts fail and reads work, nothing is set aside and the mail watermark stays', async () => {
        // rkihm-BC's probe on #554: a stored message comes back as a duplicate (a read), two new ones are refused.
        const stored1 = meeting({ TypeCode: 'Email', EndedAt: null });
        await hourlyRun(new BackfillingFixture([stored1], 'Message'), {});
        poisonTitle = 'POISON';
        const new1 = meeting({ TypeCode: 'Email', EndedAt: null, Subject: 'POISON' });
        const new2 = meeting({ TypeCode: 'Email', EndedAt: null, Subject: 'POISON' });
        failedBefore(new1.ExternalID, [RUN_A, RUN_B]);
        failedBefore(new2.ExternalID, [RUN_A, RUN_B]);
        const { result, mailWatermark, details } = await hourlyRun(new BackfillingFixture([stored1, new1, new2], 'Message'), {});

        expect(result.Duplicates).toBe(1);
        expect(result.Failed).toBe(2);
        expect(mailWatermark).toEqual([]);
        expect(details.filter((d) => String(d['Reason']).startsWith('Set aside'))).toEqual([]);
    });

    it('the late-tag sweep position moves past a set-aside item too', async () => {
        poisonTitle = 'POISON';
        sweptThrough = new Date('2024-11-01T00:00:00.000Z');
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B]);
        const { sweep } = await hourlyRun(new BackfillingFixture([meeting(), bad]));
        expect(sweep).toContain(sweptThrough.toISOString());
    });

    it('a qualification stage that throws is not counted: an outside service it calls can be down for every item', async () => {
        poisonTitle = null;
        const stage: IQualificationStage = {
            Name: 'HostStage',
            RequiresInference: false,
            Evaluate: async (item) => {
                if (item.Subject === 'STAGE-DOWN') throw new Error('outside service unavailable');
                return { Decision: 'Include', Reason: 'host stage', StageName: 'HostStage' };
            },
        };
        const good = meeting({ TypeCode: 'Email', EndedAt: null });
        const bad = meeting({ TypeCode: 'Email', EndedAt: null, Subject: 'STAGE-DOWN' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B], 'Qualification');
        const { result, mailWatermark, details } = await hourlyRun(
            new BackfillingFixture([good, bad], 'Message'),
            {},
            { Consent: { Mode: 'KnownContact' }, Stages: [stage] },
        );
        expect(result.Included, result.Issues.join(' | ')).toBe(1);
        expect(result.Failed).toBe(1);
        expect(mailWatermark).toEqual([]);
        expect(details.find((d) => d['ExternalID'] === bad.ExternalID)?.['Reason']).not.toMatch(/^Set aside/);
    });

    it('is not set aside when the earlier failures cannot be read; the run says why', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B]);
        priorLookupFails = true;
        const { result, progress } = await hourlyRun(new BackfillingFixture([meeting(), bad]));

        expect(progress).toEqual([]);
        expect(result.Issues.join(' | ')).toMatch(/earlier failures could not be read/i);
    });

    it('counts only its failures on this connection', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B], 'Write', OTHER_CONN);
        const { progress } = await hourlyRun(new BackfillingFixture([meeting(), bad]));
        expect(progress).toEqual([]);
    });

    it('does not count a failure to look up contacts, which says nothing about the item', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_B], 'Resolve');
        const { progress } = await hourlyRun(new BackfillingFixture([meeting(), bad]));
        expect(progress).toEqual([]);
    });

    it('counts a run once, however many rows it left for the item', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_A, RUN_A]);
        const { progress } = await hourlyRun(new BackfillingFixture([meeting(), bad]));
        expect(progress).toEqual([]);
    });

    it('honours a host that lowers the number of failed runs (MaxItemFailedRuns)', async () => {
        RegisterActivitySyncLimits({ ResourceGuards: { MaxItemFailedRuns: 2 } });
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        failedBefore(bad.ExternalID, [RUN_C]);
        const { progress, details } = await hourlyRun(new BackfillingFixture([meeting(), bad]));
        expect(progress).toEqual([{ From: FROM, Through: THROUGH.toISOString() }]);
        expect(details.find((d) => d['ExternalID'] === bad.ExternalID)?.['Reason']).toMatch(/^Set aside after 2 failed runs/);
    });

    it('a refused run detail is logged with its decision and reason, since the run detail was where they were going', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        refuseDetailFor = bad.ExternalID;
        const { result } = await hourlyRun(new BackfillingFixture([bad]));
        const line = logged.find((l) => l.includes('run detail') && l.includes(bad.ExternalID));
        expect(line, logged.join('\n')).toMatch(/Failed run detail .* was not saved \(Run detail refused\.\); its reason: The database refused this row\./);
        expect(result.Issues.join(' | ')).toMatch(/Run detail for .* was not saved: Run detail refused\./);
    });

    it('a save that throws (a trigger aborting the transaction) is logged with the connection and the item too', async () => {
        throwTitle = 'THROWS';
        const bad = meeting({ Subject: 'THROWS' });
        const { result } = await hourlyRun(new BackfillingFixture([bad]));
        expect(result.Failed).toBe(1);
        const line = logged.find((l) => l.includes('Transaction has been aborted'));
        expect(line, logged.join('\n')).toContain(bad.ExternalID);
        expect(line).toContain(CONN);
    });

    it('a refused Activity save is logged with the connection, the item and the database message', async () => {
        poisonTitle = 'POISON';
        const bad = meeting({ Subject: 'POISON' });
        await hourlyRun(new BackfillingFixture([bad]));
        const line = logged.find((l) => l.includes(bad.ExternalID));
        expect(line, logged.join('\n')).toBeDefined();
        expect(line).toContain(CONN);
        expect(line).toContain('The database refused this row.');
    });
});

describe('a person pauses the connection while a run is going', () => {
    it('a failed run keeps the pause and records the error', async () => {
        poisonTitle = 'POISON';
        liveConnection = { Status: 'Paused' };
        const { health } = await hourlyRun(new BackfillingFixture([meeting({ Subject: 'POISON' })]));
        expect(health?.['Status']).toBe('Paused');
        expect(health?.['LastError']).toMatch(/The database refused this row\./);
    });

    it('a failed run keeps Disabled too', async () => {
        poisonTitle = 'POISON';
        liveConnection = { Status: 'Disabled' };
        const { health } = await hourlyRun(new BackfillingFixture([meeting({ Subject: 'POISON' })]));
        expect(health?.['Status']).toBe('Disabled');
    });

    it('a good run keeps the pause and clears the error', async () => {
        liveConnection = { Status: 'Paused', LastError: 'old' };
        const { health } = await hourlyRun(new BackfillingFixture([meeting()]));
        expect(health?.['Status']).toBe('Paused');
        expect(health?.['LastError']).toBeNull();
    });

    it('an Active connection still goes to Error on a failed run, and back to Active on a good one', async () => {
        poisonTitle = 'POISON';
        const failed = await hourlyRun(new BackfillingFixture([meeting({ Subject: 'POISON' })]));
        expect(failed.health?.['Status']).toBe('Error');
        liveConnection = { Status: 'Error' };
        const good = await hourlyRun(new BackfillingFixture([meeting()]));
        expect(good.health?.['Status']).toBe('Active');
    });

    it('a refused health save is logged, not dropped', async () => {
        refuseConnectionSave = true;
        await hourlyRun(new BackfillingFixture([meeting()]));
        expect(logged.join('\n')).toMatch(new RegExp(`health.*${CONN}.*Connection save refused\\.`, 's'));
    });
});

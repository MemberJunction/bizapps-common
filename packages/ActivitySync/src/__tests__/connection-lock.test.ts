import { describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

const loggedErrors: string[] = [];
vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    return {
        ...actual,
        LogError: (message: unknown) => {
            loggedErrors.push(String(message));
        },
    };
});
import {
    AcquireConnectionLock,
    CONNECTION_LOCK_LEASE_MS,
    ExtendConnectionLock,
    ReleaseConnectionLock,
    ShouldRenewConnectionLock,
} from '../connection-lock.js';
import { ActionResultFromFleet, TotalsFromFleet } from '../action-result.js';
import { ActivitySyncEngine, type SyncEngineResult } from '../ActivitySyncEngine.js';
import { BaseActivitySyncProvider } from '../BaseActivitySyncProvider.js';
import type { ActivitySourceBatch, ActivitySourceQuery, NormalizedItem } from '../types.js';
import { createInMemoryLockProvider } from './lock-mock.js';

const CONN_ID = '11111111-1111-4111-8111-111111111111';
const USER = { ID: '22222222-2222-4222-8222-222222222222', Email: 'sync@example.test' } as unknown as UserInfo;

function stubConnection() {
    return {
        ID: CONN_ID,
        Status: 'Active',
        StartAt: null,
        EndAt: null,
        Settings: null,
        LastSyncAt: null,
        Mailbox: 'owner@example.test',
        CredentialsRef: null,
        ActivitySyncProviderTypeID: null,
        SkippedContentPolicy: 'None',
        EncryptionKeyID: null,
        OwnerUserID: null,
    } as never;
}

function makeItem(id: string): NormalizedItem {
    return {
        ExternalID: id,
        ExternalThreadID: `thread-${id}`,
        Direction: 'Inbound',
        Subject: `Subject ${id}`,
        BodyText: `Body ${id}`,
        BodyHtml: null,
        OccurredAt: new Date('2026-12-17T11:00:00Z'),
        Participants: [{ Address: 'external@partner.test', Role: 'From', DisplayName: 'Partner' }],
        Attachments: [],
        Raw: {},
    } as unknown as NormalizedItem;
}

class StubSource extends BaseActivitySyncProvider {
    public readonly ProviderTypeCode = 'Stub';
    public readonly Kind = 'Message' as const;
    public readonly IsLive = false;
    public FetchCount = 0;
    public constructor(
        private readonly highWatermark: Date | null = new Date('2026-12-17T12:00:00Z'),
        private readonly items: NormalizedItem[] = [],
    ) {
        super();
    }
    public async FetchRaw(_query: ActivitySourceQuery): Promise<{ Payloads: Record<string, unknown>[]; HighWatermark: Date | null; Issues: string[]; Failed: boolean }> {
        return { Payloads: [], HighWatermark: this.highWatermark, Issues: [], Failed: false };
    }
    public Normalize(): never {
        throw new Error('not called');
    }
    public override async Fetch(_query: ActivitySourceQuery): Promise<ActivitySourceBatch> {
        this.FetchCount++;
        return { Items: [...this.items], HighWatermark: this.highWatermark, Issues: [], Failed: false };
    }
}

describe('ActivitySyncConnection overlap lock', () => {
    it('emits exact dialect-neutral SQL text and parameter order for acquire, extend, and release (N9)', async () => {
        const { sql, state } = createInMemoryLockProvider();
        const provider = sql as unknown as IMetadataProvider;
        const t0 = new Date('2026-12-17T10:00:00Z');
        const token = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';
        const instance = 'worker-1:42';
        const leaseMs = 60_000;

        const acq = await AcquireConnectionLock(CONN_ID, provider, USER, { Now: t0, LeaseMs: leaseMs, Token: token, Instance: instance });
        expect(acq.Status).toBe('acquired');
        if (acq.Status !== 'acquired') return;

        expect(state.Calls[0]).toEqual({
            description: 'ActivitySyncConnection.AcquireLock',
            sql:
                'UPDATE [__mj_BizAppsCommon].[ActivitySyncConnection] ' +
                'SET [LockedAt] = @p0, [LockToken] = @p1, [LockedByInstance] = @p2, [LockExpiresAt] = @p3 ' +
                'WHERE [ID] = @p4 AND ([LockToken] IS NULL OR [LockExpiresAt] IS NULL OR [LockExpiresAt] <= @p5)',
            params: [t0, token, instance, new Date(t0.getTime() + leaseMs), CONN_ID, t0],
        });
        expect(state.Calls[1]).toEqual({
            description: 'ActivitySyncConnection.VerifyLock',
            sql: 'SELECT [LockToken] FROM [__mj_BizAppsCommon].[ActivitySyncConnection] WHERE [ID] = @p0',
            params: [CONN_ID],
        });

        const t1 = new Date('2026-12-17T10:00:30Z');
        expect(await ExtendConnectionLock(acq.Handle, provider, USER, { Now: t1, LeaseMs: leaseMs })).toBe(true);
        expect(state.Calls[2]).toEqual({
            description: 'ActivitySyncConnection.ExtendLock',
            sql: 'UPDATE [__mj_BizAppsCommon].[ActivitySyncConnection] SET [LockExpiresAt] = @p0 WHERE [ID] = @p1 AND [LockToken] = @p2',
            params: [new Date(t1.getTime() + leaseMs), CONN_ID, token],
        });
        expect(state.Calls[3]).toEqual({
            description: 'ActivitySyncConnection.VerifyExtendedLock',
            sql: 'SELECT [LockToken] FROM [__mj_BizAppsCommon].[ActivitySyncConnection] WHERE [ID] = @p0',
            params: [CONN_ID],
        });

        expect(await ReleaseConnectionLock(acq.Handle, provider, USER)).toBe(true);
        expect(state.Calls[4]).toEqual({
            description: 'ActivitySyncConnection.ReleaseLock',
            sql:
                'UPDATE [__mj_BizAppsCommon].[ActivitySyncConnection] ' +
                'SET [LockedAt] = NULL, [LockToken] = NULL, [LockedByInstance] = NULL, [LockExpiresAt] = NULL ' +
                'WHERE [ID] = @p0 AND [LockToken] = @p1',
            params: [CONN_ID, token],
        });
        expect(state.Calls[5]).toEqual({
            description: 'ActivitySyncConnection.VerifyReleasedLock',
            sql: 'SELECT [LockToken] FROM [__mj_BizAppsCommon].[ActivitySyncConnection] WHERE [ID] = @p0',
            params: [CONN_ID],
        });
    });

    it('allows exactly one winner across two concurrent acquires and matches uppercase UUIDs', async () => {
        const { sql } = createInMemoryLockProvider();
        const provider = sql as unknown as IMetadataProvider;
        const now = new Date('2026-12-17T10:00:00Z');

        const [a, b] = await Promise.all([
            AcquireConnectionLock(CONN_ID, provider, USER, { Now: now, Token: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa', Instance: 'host-a:1' }),
            AcquireConnectionLock(CONN_ID, provider, USER, { Now: now, Token: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb', Instance: 'host-b:2' }),
        ]);

        expect([a, b].filter((r) => r.Status === 'acquired')).toHaveLength(1);
        expect([a, b].filter((r) => r.Status === 'locked')).toHaveLength(1);

        const upperMock = createInMemoryLockProvider({ Rows: new Map(), Calls: [], TokenCase: 'upper' });
        const upperRes = await AcquireConnectionLock(CONN_ID, upperMock.sql as unknown as IMetadataProvider, USER, {
            Now: now,
            Token: 'cccccccc-cccc-4ccc-8ccc-cccccccccccc',
        });
        expect(upperRes.Status).toBe('acquired');
    });

    it('reclaims a row whose LockToken is NULL even with a future LockExpiresAt (N3)', async () => {
        const { sql, state } = createInMemoryLockProvider();
        const t0 = new Date('2026-12-17T10:00:00Z');
        state.Rows.set(CONN_ID.toLowerCase(), {
            LockedAt: t0,
            LockToken: null,
            LockedByInstance: 'stale:1',
            LockExpiresAt: new Date(t0.getTime() + CONNECTION_LOCK_LEASE_MS),
        });
        const res = await AcquireConnectionLock(CONN_ID, sql as unknown as IMetadataProvider, USER, { Now: t0 });
        expect(res.Status).toBe('acquired');
    });

    it('reclaims an expired lease, keeps stale extend/release as no-ops, and logs mismatch on stale release (N4)', async () => {
        const { sql, state } = createInMemoryLockProvider();
        const provider = sql as unknown as IMetadataProvider;
        loggedErrors.length = 0;
        const t0 = new Date('2026-12-17T10:00:00Z');
        const first = await AcquireConnectionLock(CONN_ID, provider, USER, { Now: t0, LeaseMs: CONNECTION_LOCK_LEASE_MS });
        expect(first.Status).toBe('acquired');
        if (first.Status !== 'acquired') return;

        const tMid = new Date(t0.getTime() + 5 * 60 * 1000);
        expect((await AcquireConnectionLock(CONN_ID, provider, USER, { Now: tMid })).Status).toBe('locked');

        const tExp = new Date(t0.getTime() + CONNECTION_LOCK_LEASE_MS);
        const second = await AcquireConnectionLock(CONN_ID, provider, USER, { Now: tExp, Instance: 'host-b:9' });
        expect(second.Status).toBe('acquired');
        if (second.Status !== 'acquired') return;
        const freshExpiry = second.Handle.ExpiresAt.getTime();

        expect(await ExtendConnectionLock(first.Handle, provider, USER, { Now: new Date(tExp.getTime() + 60_000) })).toBe(false);
        expect(await ReleaseConnectionLock(first.Handle, provider, USER)).toBe(false);
        expect(loggedErrors.some((m) => m.includes('token mismatch'))).toBe(true);

        const row = state.Rows.get(CONN_ID.toLowerCase());
        expect(row?.LockToken).toBe(second.Handle.Token);
        expect(row?.LockExpiresAt?.getTime()).toBe(freshExpiry);

        expect(await ExtendConnectionLock(second.Handle, provider, USER, { Now: new Date(tExp.getTime() + 60_000) })).toBe(true);
        expect(await ReleaseConnectionLock(second.Handle, provider, USER)).toBe(true);
        expect(row?.LockToken).toBeNull();
        expect(row?.LockedAt).toBeNull();
        expect(row?.LockedByInstance).toBeNull();
        expect(row?.LockExpiresAt).toBeNull();
    });

    it('returns error for missing connection row (N5), missing EntityByName metadata (N6), SQL error, or missing ExecuteSQL', async () => {
        const missingMock = createInMemoryLockProvider({ Rows: new Map(), Calls: [], MissingIds: new Set([CONN_ID.toLowerCase()]) });
        expect((await AcquireConnectionLock(CONN_ID, missingMock.sql as unknown as IMetadataProvider, USER)).Status).toBe('error');

        const noMetaMock = createInMemoryLockProvider({ Rows: new Map(), Calls: [], OmitEntityMetadata: true });
        expect((await AcquireConnectionLock(CONN_ID, noMetaMock.sql as unknown as IMetadataProvider, USER)).Status).toBe('error');

        const errMock = createInMemoryLockProvider();
        errMock.state.FailOnDescription = 'AcquireLock';
        loggedErrors.length = 0;
        expect((await AcquireConnectionLock(CONN_ID, errMock.sql as unknown as IMetadataProvider, USER)).Status).toBe('error');

        expect((await AcquireConnectionLock(CONN_ID, {} as IMetadataProvider, USER)).Status).toBe('error');
    });

    it('ShouldRenewConnectionLock respects heartbeat interval and CONNECTION_LOCK_LEASE_MS is 20 minutes (B1)', () => {
        expect(CONNECTION_LOCK_LEASE_MS).toBe(1_200_000);
        const t0 = new Date('2026-12-17T10:00:00Z');
        const handle = { ConnectionID: CONN_ID, Token: 't', Instance: 'i', ExpiresAt: new Date(t0.getTime() + 60_000), LastRenewedAt: t0 };
        expect(ShouldRenewConnectionLock(handle, new Date(t0.getTime() + 59_999), 60_000)).toBe(false);
        expect(ShouldRenewConnectionLock(handle, new Date(t0.getTime() + 60_000), 60_000)).toBe(true);
    });

    it('on contention in Run() writes no ActivitySyncRun, skips stampConnectionHealth, and skips mailbox fetch', async () => {
        const { sql, state } = createInMemoryLockProvider();
        state.Rows.set(CONN_ID.toLowerCase(), {
            LockedAt: new Date(),
            LockToken: '99999999-9999-4999-8999-999999999999',
            LockedByInstance: 'other:42',
            LockExpiresAt: new Date(Date.now() + CONNECTION_LOCK_LEASE_MS),
        });

        const getEntitySpy = vi.fn();
        const provider = { ...sql, GetEntityObject: getEntitySpy } as unknown as IMetadataProvider;
        const source = new StubSource();
        const resolver = { Resolve: async () => ({ LookupFailed: false, ByAddress: new Map(), Matches: new Map(), Known: new Set(), Resolved: [], Unresolved: [] }) } as never;
        const engine = new ActivitySyncEngine(resolver);
        const healthSpy = vi.spyOn(engine as unknown as { stampConnectionHealth: () => Promise<void> }, 'stampConnectionHealth');
        const persistSpy = vi.spyOn(engine as unknown as { persistRun: () => Promise<void> }, 'persistRun');

        const res = await engine.Run(CONN_ID, { DryRun: false, Limit: 10, TriggerType: 'Scheduled' }, provider, USER, source, {
            connection: stubConnection(),
            typeRow: null,
            stampHealth: true,
        });

        expect(res.Locked).toBe(true);
        expect(res.Success).toBe(false);
        expect(res.Failed).toBe(0);
        expect(res.RunID).toBeNull();
        expect(source.FetchCount).toBe(0);
        expect(persistSpy).not.toHaveBeenCalled();
        expect(healthSpy).not.toHaveBeenCalled();
        expect(getEntitySpy).not.toHaveBeenCalled();
    });

    it('RunConnections acquires ONE lock across primary + calendar (N2) and treats contention as success with Locked=1 (N1)', async () => {
        const { sql, state } = createInMemoryLockProvider();
        const provider = sql as unknown as IMetadataProvider;
        const resolver = { Resolve: async () => ({ LookupFailed: false, ByAddress: new Map(), Matches: new Map(), Known: new Set(), Resolved: [], Unresolved: [] }) } as never;
        const engine = new ActivitySyncEngine(resolver);
        const healthSpy = vi.spyOn(engine as unknown as { stampConnectionHealth: () => Promise<void> }, 'stampConnectionHealth')
            .mockResolvedValue(undefined);
        vi.spyOn(engine as unknown as { loadRunnableConnections: () => Promise<unknown> }, 'loadRunnableConnections')
            .mockResolvedValue({
                Failed: false,
                Rows: [{ ID: CONN_ID, Status: 'Active', ActivitySyncProviderTypeID: '33333333-3333-4333-8333-333333333333' }],
            });
        vi.spyOn(engine as unknown as { loadProviderType: () => Promise<unknown> }, 'loadProviderType')
            .mockResolvedValue({
                Failed: false,
                Rows: [{ ID: '33333333-3333-4333-8333-333333333333', Code: 'M365', CalendarDriverClass: 'StubCal', IsActive: true }],
            });
        vi.spyOn(engine as unknown as { resolvePlugin: () => unknown }, 'resolvePlugin').mockReturnValue(new StubSource());

        const okResult: SyncEngineResult = {
            Success: true, RunID: 'r1', Fetched: 0, Included: 0, Excluded: 0, Duplicates: 0, Failed: 0, ExtensionErrors: 0, WatermarkAdvancedTo: null, Issues: [],
        };
        const observedTokens: Array<string | undefined> = [];
        const runSpy = vi.spyOn(engine, 'Run').mockImplementation(async (_id, _opts, _prov, _user, _src, surface) => {
            observedTokens.push(surface?.lockHandle?.Token);
            return okResult;
        });

        // Case 1: uncontended -> 1 acquire, 1 release, same lockHandle passed to both surfaces
        const fleetOk = await engine.RunConnections({ DryRun: false, Limit: 10, TriggerType: 'Scheduled' }, provider, USER);
        expect(fleetOk.Success).toBe(true);
        expect(fleetOk.Locked).toBe(0);
        expect(runSpy).toHaveBeenCalledTimes(2);
        expect(observedTokens[0]).toBeTruthy();
        expect(observedTokens[0]).toBe(observedTokens[1]);
        expect(state.Calls.filter((c) => c.description === 'ActivitySyncConnection.AcquireLock')).toHaveLength(1);
        expect(state.Calls.filter((c) => c.description === 'ActivitySyncConnection.ReleaseLock')).toHaveLength(1);
        expect(healthSpy).toHaveBeenCalledOnce();

        // Case 2: contended -> fleet.Success remains true, fleet.Locked = 1, neither surface runs, action message notes locked 1
        state.Calls.length = 0;
        healthSpy.mockClear();
        runSpy.mockClear();
        state.Rows.set(CONN_ID.toLowerCase(), {
            LockedAt: new Date(),
            LockToken: '99999999-9999-4999-8999-999999999999',
            LockedByInstance: 'other:42',
            LockExpiresAt: new Date(Date.now() + CONNECTION_LOCK_LEASE_MS),
        });
        const fleetLocked = await engine.RunConnections({ DryRun: false, Limit: 10, TriggerType: 'Scheduled' }, provider, USER);
        expect(fleetLocked.Success).toBe(true);
        expect(fleetLocked.Locked).toBe(1);
        expect(fleetLocked.Results).toHaveLength(1);
        expect(fleetLocked.Results[0].Result.Locked).toBe(true);
        expect(runSpy).not.toHaveBeenCalled();
        expect(healthSpy).not.toHaveBeenCalled();

        const actionRes = ActionResultFromFleet(fleetLocked, TotalsFromFleet(fleetLocked));
        expect(actionRes.Success).toBe(true);
        expect(actionRes.ResultCode).toBe('SUCCESS');
        expect(actionRes.Message).toContain('locked 1');
    });

    it('renews the lock during a long item loop so a run outlasting the initial lease keeps the lock (B1)', async () => {
        vi.useFakeTimers();
        const t0 = new Date('2026-12-17T10:00:00Z');
        vi.setSystemTime(t0);
        try {
            const { sql, state } = createInMemoryLockProvider();
            const provider = {
                ...sql,
                GetEntityObject: async () => ({ NewRecord: () => undefined, Load: async () => true, Save: async () => true, LatestResult: {} }),
            } as unknown as IMetadataProvider;
            const items = [makeItem('m1'), makeItem('m2'), makeItem('m3')];
            const source = new StubSource(new Date('2026-12-17T12:00:00Z'), items);
            const resolver = { Resolve: async () => ({ LookupFailed: false, ByAddress: new Map(), Matches: new Map(), Known: new Set(), Resolved: [], Unresolved: [] }) } as never;
            const writeSpy = vi.fn().mockImplementation(async () => {
                // Each item takes 8 minutes (3 * 8 = 24 min > 20 min lease)
                vi.advanceTimersByTime(8 * 60 * 1000);
                return { Success: true, AlreadyPresent: false, ActivityID: 'act-1', Issues: [] };
            });
            const includeStage = { Name: 'AlwaysInclude', Evaluate: async () => ({ Decision: 'Include', StageName: 'AlwaysInclude', Reason: 'test' }) } as never;
            const engine = new ActivitySyncEngine(resolver, { Write: writeSpy } as never, [includeStage]);
            vi.spyOn(engine as unknown as { loadExtensions: () => Promise<unknown> }, 'loadExtensions').mockResolvedValue({ Failed: false, Rows: [] });
            vi.spyOn(engine as unknown as { loadBoundSetIds: () => Promise<unknown> }, 'loadBoundSetIds').mockResolvedValue({ Failed: false, Rows: [] });
            vi.spyOn(engine as unknown as { loadRuleContext: () => Promise<unknown> }, 'loadRuleContext').mockResolvedValue({
                exclusions: { Failed: false, Rows: [] },
                rules: { Failed: false, Rows: [] },
                internalDomains: { Failed: false, Rows: [] },
            });
            const watermarkSpy = vi.spyOn(engine as unknown as { stampSurfaceWatermark: () => Promise<boolean> }, 'stampSurfaceWatermark').mockResolvedValue(true);
            vi.spyOn(engine as unknown as { persistRun: () => Promise<void> }, 'persistRun').mockResolvedValue(undefined);
            vi.spyOn(engine as unknown as { stampConnectionHealth: () => Promise<void> }, 'stampConnectionHealth').mockResolvedValue(undefined);

            const res = await engine.Run(CONN_ID, { DryRun: false, Limit: 10, TriggerType: 'Scheduled' }, provider, USER, source, {
                connection: stubConnection(),
                typeRow: null,
                stampHealth: true,
            });

            expect(res.Success).toBe(true);
            expect(writeSpy).toHaveBeenCalledTimes(3);
            // Extended: after Fetch + before item 2 + before item 3 + before setAsideStuckItems (>= 4)
            const extendsCalled = state.Calls.filter((c) => c.description === 'ActivitySyncConnection.ExtendLock');
            expect(extendsCalled.length).toBeGreaterThanOrEqual(4);
            expect(watermarkSpy).toHaveBeenCalledOnce();
        } finally {
            vi.useRealTimers();
        }
    });

    it('aborts mid-loop when lock renewal fails: no further writes, no setAside, no watermark, no health stamp (B1/N8)', async () => {
        vi.useFakeTimers();
        vi.setSystemTime(new Date('2026-12-17T10:00:00Z'));
        try {
            const { sql, state } = createInMemoryLockProvider();
            let extendCount = 0;
            state.BeforeExecute = (desc) => {
                if (desc === 'ActivitySyncConnection.ExtendLock') {
                    extendCount++;
                    // First extend (post-Fetch) succeeds; second extend (top of item 2 after 2 min) sees lock stolen
                    if (extendCount === 2) {
                        state.Rows.set(CONN_ID.toLowerCase(), {
                            LockedAt: new Date(),
                            LockToken: 'ffffffff-ffff-4fff-8fff-ffffffffffff',
                            LockedByInstance: 'other:99',
                            LockExpiresAt: new Date(Date.now() + CONNECTION_LOCK_LEASE_MS),
                        });
                    }
                }
            };

            const provider = {
                ...sql,
                GetEntityObject: async () => ({ NewRecord: () => undefined, Load: async () => true, Save: async () => true, LatestResult: {} }),
            } as unknown as IMetadataProvider;
            const items = [makeItem('m1'), makeItem('m2'), makeItem('m3')];
            const source = new StubSource(new Date('2026-12-17T12:30:00Z'), items);
            const resolver = { Resolve: async () => ({ LookupFailed: false, ByAddress: new Map(), Matches: new Map(), Known: new Set(), Resolved: [], Unresolved: [] }) } as never;
            const writeSpy = vi.fn().mockImplementation(async () => {
                vi.advanceTimersByTime(2 * 60 * 1000);
                return { Success: true, AlreadyPresent: false, ActivityID: 'act-1', Issues: [] };
            });
            const includeStage = { Name: 'AlwaysInclude', Evaluate: async () => ({ Decision: 'Include', StageName: 'AlwaysInclude', Reason: 'test' }) } as never;
            const engine = new ActivitySyncEngine(resolver, { Write: writeSpy } as never, [includeStage]);
            vi.spyOn(engine as unknown as { loadExtensions: () => Promise<unknown> }, 'loadExtensions').mockResolvedValue({ Failed: false, Rows: [] });
            vi.spyOn(engine as unknown as { loadBoundSetIds: () => Promise<unknown> }, 'loadBoundSetIds').mockResolvedValue({ Failed: false, Rows: [] });
            vi.spyOn(engine as unknown as { loadRuleContext: () => Promise<unknown> }, 'loadRuleContext').mockResolvedValue({
                exclusions: { Failed: false, Rows: [] },
                rules: { Failed: false, Rows: [] },
                internalDomains: { Failed: false, Rows: [] },
            });
            const setAsideSpy = vi.spyOn(engine as unknown as { setAsideStuckItems: () => Promise<number> }, 'setAsideStuckItems');
            const watermarkSpy = vi.spyOn(engine as unknown as { stampSurfaceWatermark: () => Promise<boolean> }, 'stampSurfaceWatermark');
            const healthSpy = vi.spyOn(engine as unknown as { stampConnectionHealth: () => Promise<void> }, 'stampConnectionHealth');
            const persistSpy = vi.spyOn(engine as unknown as { persistRun: () => Promise<void> }, 'persistRun').mockResolvedValue(undefined);

            const res = await engine.Run(CONN_ID, { DryRun: false, Limit: 10, TriggerType: 'Scheduled' }, provider, USER, source, {
                connection: stubConnection(),
                typeRow: null,
                stampHealth: true,
            });

            expect(res.Success).toBe(false);
            expect(res.LockLost).toBe(true);
            expect(res.WatermarkAdvancedTo).toBeNull();
            expect(res.Issues.some((i) => i.includes('lock was lost'))).toBe(true);
            expect(writeSpy).toHaveBeenCalledTimes(1);
            expect(setAsideSpy).not.toHaveBeenCalled();
            expect(watermarkSpy).not.toHaveBeenCalled();
            expect(healthSpy).not.toHaveBeenCalled();
            expect(persistSpy).toHaveBeenCalledOnce();
            expect(state.Rows.get(CONN_ID.toLowerCase())?.LockToken).toBe('ffffffff-ffff-4fff-8fff-ffffffffffff');
        } finally {
            vi.useRealTimers();
        }
    });
});

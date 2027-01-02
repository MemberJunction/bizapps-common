import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { EntityInfo, IMetadataProvider, UserInfo } from '@memberjunction/core';
import type { NotificationResult } from '@memberjunction/notifications';

import { createInMemoryLockProvider } from './lock-mock.js';

const CONN_ID = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const OWNER_USER_ID = '11111111-1111-4111-8111-111111111111';
const ADMIN_USER_ID = '22222222-2222-4222-8222-222222222222';
const INTEGRATION_ADMIN_ID = '33333333-3333-4333-8333-333333333333';
const INACTIVE_ADMIN_ID = '44444444-4444-4444-8444-444444444444';
const SYSTEM_USER_ID = 'ECAFCCEC-6A37-EF11-86D4-000D3A4E707E';
const NOTIF_A = 'aaaa1111-1111-4111-8111-111111111111';
const NOTIF_B = 'bbbb2222-2222-4222-8222-222222222222';

const state = vi.hoisted(() => ({
    connectionRow: {} as Record<string, unknown>,
    liveConnection: {} as Record<string, unknown>,
    recentRuns: [] as Array<{ ID: string; Status: string; IsDryRun?: boolean }>,
    ownerUsers: [] as Array<{ ID: string; IsActive: boolean }>,
    roleRows: [] as Array<{ UserID: string }>,
    openNotifications: [] as Array<{ ID: string; UserID?: string }>,
    openNotifLookupFails: false,
    notificationQueries: [] as Array<{ EntityName: string; ExtraFilter: string }>,
    savedConnections: [] as Array<Record<string, unknown>>,
    savedNotifications: [] as Array<Record<string, unknown>>,
    refuseNotificationSaveIds: new Set<string>(),
    throwNotificationSaveIds: new Set<string>(),
    loggedErrors: [] as string[],
    engineMock: {
        Loaded: false,
        Config: vi.fn(async () => {
            state.engineMock.Loaded = true;
        }),
        SendNotification: vi.fn(async (): Promise<NotificationResult> => ({
            success: true,
            inAppNotificationId: 'in-app-1',
            deliveryChannels: { inApp: true, email: true, sms: false },
        })),
    },
}));

vi.mock('@memberjunction/core', () => ({
    RunView: class MockRunView {
        public static FromMetadataProvider() {
            return new MockRunView();
        }
        public async RunView(params: { EntityName?: string; ExtraFilter?: string }) {
            const name = params.EntityName ?? '';
            const filter = params.ExtraFilter ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') {
                return { Success: true, Results: [state.connectionRow] };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Runs') {
                return { Success: true, Results: state.recentRuns };
            }
            if (name === 'MJ: Users') {
                return { Success: true, Results: state.ownerUsers };
            }
            if (name === 'MJ: User Roles') {
                return { Success: true, Results: state.roleRows };
            }
            if (name === 'MJ: User Notifications') {
                state.notificationQueries.push({ EntityName: name, ExtraFilter: filter });
                if (state.openNotifLookupFails) {
                    return { Success: false, ErrorMessage: 'Notifications query timed out', Results: [] };
                }
                return { Success: true, Results: state.openNotifications };
            }
            return { Success: true, Results: [] };
        }
        public async RunViews(requests: Array<{ EntityName?: string; ExtraFilter?: string }>) {
            return Promise.all(requests.map((r) => this.RunView(r)));
        }
    },
    LogError: (message: unknown) => {
        state.loggedErrors.push(String(message));
    },
}));

vi.mock('@memberjunction/notifications', () => ({
    NotificationEngine: {
        get Instance() {
            return state.engineMock;
        },
    },
}));

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import type { ActivitySourceQuery, RawBatch } from '../types.js';
import {
    ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE,
    BuildActivitySyncFailureNotificationParams,
    COMMON_APPLICATION_ID,
    CompleteActivitySyncFailureNotifications,
    CountLeadingFailedRuns,
    DispatchViaNotificationEngine,
    HasActionCompletedAtField,
    IsAuthExpirationError,
    NotifyActivitySyncFailureIfNeeded,
    ResolveCommonApplicationId,
    type ExtendedSendNotificationParams,
} from '../sync-notifications.js';

class FailingProvider extends FixtureActivitySyncProvider {
    public constructor(private readonly errorText: string) {
        super([], 'Message');
    }
    protected override async FetchRaw(_query: ActivitySourceQuery): Promise<RawBatch> {
        throw new Error(this.errorText);
    }
}

function makeEntity(entityName: string, hasActionCompletedAt: boolean) {
    const row: Record<string, unknown> = {};
    let latest: { CompleteMessage?: string } = {};
    const fields = hasActionCompletedAt
        ? [{ Name: 'ID' }, { Name: 'Unread' }, { Name: 'ActionCompletedAt' }]
        : [{ Name: 'ID' }, { Name: 'Unread' }];
    return new Proxy(row, {
        get(target, prop: string) {
            if (prop === 'NewRecord') return () => undefined;
            if (prop === 'EntityInfo') {
                return entityName === 'MJ: User Notifications' ? { Name: entityName, Fields: fields } : undefined;
            }
            if (prop === 'Set') {
                return (fieldName: string, value: unknown) => {
                    target[fieldName] = value;
                };
            }
            if (prop === 'Load') {
                return async (id: string) => {
                    target['ID'] = id;
                    if (entityName === 'MJ_BizApps_Common: Activity Sync Connections') {
                        Object.assign(target, state.connectionRow, state.liveConnection);
                    }
                    return true;
                };
            }
            if (prop === 'LatestResult') return latest;
            if (prop === 'ID') return target['ID'] ?? `id-${entityName}`;
            if (prop === 'Save') {
                return async () => {
                    if (entityName === 'MJ: User Notifications') {
                        const id = String(target['ID'] ?? '');
                        if (state.throwNotificationSaveIds.has(id)) {
                            throw new Error(`Simulated save crash for ${id}`);
                        }
                        if (state.refuseNotificationSaveIds.has(id)) {
                            latest = { CompleteMessage: `Simulated save refusal for ${id}` };
                            return false;
                        }
                        state.savedNotifications.push({ ...target });
                        return true;
                    }
                    if (entityName === 'MJ_BizApps_Common: Activity Sync Connections') {
                        state.savedConnections.push({ ...target });
                    }
                    return true;
                };
            }
            return target[prop];
        },
        set(target, prop: string, value) {
            target[prop] = value;
            return true;
        },
    });
}

function makeProvider(options: { hasActionCompletedAt?: boolean; commonAppId?: string } = {}): IMetadataProvider {
    const hasField = options.hasActionCompletedAt ?? false;
    const notifEntity = {
        Name: 'MJ: User Notifications',
        Fields: hasField
            ? [{ Name: 'ID' }, { Name: 'UserID' }, { Name: 'Unread' }, { Name: 'ActionCompletedAt' }]
            : [{ Name: 'ID' }, { Name: 'UserID' }, { Name: 'Unread' }],
    } as unknown as EntityInfo;

    return {
        Entities: [notifEntity],
        EntityByName: (name: string) => (name === 'MJ: User Notifications' ? notifEntity : undefined),
        Applications: options.commonAppId ? [{ ID: options.commonAppId, Name: 'Common' }] : [],
        ...createInMemoryLockProvider().sql,
        GetEntityObject: async (name: string) => makeEntity(name, hasField),
    } as unknown as IMetadataProvider;
}

const CONTEXT_USER = { ID: '99999999-9999-4999-8999-999999999999' } as UserInfo;

beforeEach(() => {
    state.connectionRow = {
        ID: CONN_ID,
        Name: 'Alex Morgan / Microsoft 365',
        Status: 'Active',
        Provider: 'Microsoft365',
        Mailbox: 'alex.morgan@tenant.test',
        OwnerUserID: OWNER_USER_ID,
        StartAt: null,
        EndAt: null,
        LastSyncAt: null,
        LastError: null,
        ActivitySyncProviderTypeID: null,
        SkippedContentPolicy: null,
        EncryptionKeyID: null,
        Settings: null,
    };
    state.liveConnection = {};
    state.recentRuns = [];
    state.ownerUsers = [
        { ID: ADMIN_USER_ID, IsActive: true },
        { ID: OWNER_USER_ID.toUpperCase(), IsActive: true }, // duplicate in different casing
        { ID: INACTIVE_ADMIN_ID, IsActive: false },
        { ID: SYSTEM_USER_ID, IsActive: true },
    ];
    state.roleRows = [
        { UserID: INTEGRATION_ADMIN_ID },
        { UserID: ADMIN_USER_ID.toUpperCase() }, // duplicate in different casing
        { UserID: SYSTEM_USER_ID.toLowerCase() },
    ];
    state.openNotifications = [];
    state.openNotifLookupFails = false;
    state.notificationQueries = [];
    state.savedConnections = [];
    state.savedNotifications = [];
    state.refuseNotificationSaveIds.clear();
    state.throwNotificationSaveIds.clear();
    state.loggedErrors = [];
    state.engineMock.Loaded = false;
    state.engineMock.Config.mockClear();
    state.engineMock.SendNotification.mockClear();
    state.engineMock.SendNotification.mockResolvedValue({
        success: true,
        inAppNotificationId: 'in-app-1',
        deliveryChannels: { inApp: true, email: true, sms: false },
    });
});

describe('IsAuthExpirationError', () => {
    it.each([
        'HTTP 401 Unauthorized: token expired',
        'Graph returned 403 Forbidden: Access Denied',
        'AADSTS7000215: Invalid client secret provided',
        'InvalidAuthenticationToken: Access token has expired',
        'OAuth error invalid_grant: refresh token revoked',
        'The "Azure Service Principal" credential is missing required field(s): clientSecret',
        'Connection CredentialsRef is empty or invalid',
        'Authentication failed — please re-authenticate mailbox',
    ])('detects auth expiration signature: %s', (msg) => {
        expect(IsAuthExpirationError(msg)).toBe(true);
    });

    it.each([
        null,
        undefined,
        '',
        '   ',
        '503 Service Unavailable from Microsoft Graph',
        'The database refused this row.',
        'ContactMethod lookup failed — watermark will not advance.',
        'ECONNRESET while reading mailbox',
    ])('does not misclassify non-auth error: %s', (msg) => {
        expect(IsAuthExpirationError(msg)).toBe(false);
    });
});

describe('CountLeadingFailedRuns', () => {
    it('counts consecutive Failed runs and stops at the first Completed run while skipping dry runs', () => {
        expect(
            CountLeadingFailedRuns([
                { Status: 'Failed', IsDryRun: false },
                { Status: 'Completed', IsDryRun: true },
                { Status: 'Failed', IsDryRun: false },
                { Status: 'Failed', IsDryRun: false },
                { Status: 'Completed', IsDryRun: false },
                { Status: 'Failed', IsDryRun: false },
            ]),
        ).toBe(3);
    });
});

describe('HasActionCompletedAtField & ResolveCommonApplicationId', () => {
    it('detects ActionCompletedAt presence safely on provider EntityInfo.Fields', () => {
        expect(HasActionCompletedAtField(makeProvider({ hasActionCompletedAt: false }))).toBe(false);
        expect(HasActionCompletedAtField(makeProvider({ hasActionCompletedAt: true }))).toBe(true);
        expect(HasActionCompletedAtField(null)).toBe(false);
    });

    it('resolves Common ApplicationID from provider metadata with fallback to seeded UUID', () => {
        const customId = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';
        expect(ResolveCommonApplicationId(makeProvider({ commonAppId: customId }))).toBe(customId);
        expect(ResolveCommonApplicationId(makeProvider())).toBe(COMMON_APPLICATION_ID);
    });
});

describe('BuildActivitySyncFailureNotificationParams', () => {
    it('populates forward-compatible Unified Inbox fields', () => {
        const params = BuildActivitySyncFailureNotificationParams({
            userId: OWNER_USER_ID,
            connection: {
                ConnectionID: CONN_ID,
                ConnectionName: 'Alex Morgan / Microsoft 365',
                Mailbox: 'alex.morgan@tenant.test',
                OwnerUserID: OWNER_USER_ID,
            },
            reason: 'auth_expiration',
            consecutiveFailures: 1,
            errorMessage: '401 Unauthorized: Access token has expired',
            sourceApplicationId: COMMON_APPLICATION_ID,
        });

        expect(params.userId).toBe(OWNER_USER_ID);
        expect(params.typeNameOrId).toBe(ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE);
        expect(params.priority).toBe('High');
        expect(params.needsAction).toBe(true);
        expect(params.sourceApplicationId).toBe(COMMON_APPLICATION_ID);
        expect(params.resourceEntityName).toBe('MJ_BizApps_Common: Activity Sync Connections');
        expect(params.resourceRecordId).toBe(CONN_ID);
        expect(params.resourceConfiguration).toMatchObject({
            Entity: 'MJ_BizApps_Common: Activity Sync Connections',
            PrimaryKey: { ID: CONN_ID },
            ConnectionID: CONN_ID,
            FailureReason: 'auth_expiration',
            ConsecutiveFailures: 1,
        });
    });
});

describe('ActivitySyncEngine failure notification emission', () => {
    it('emits Common: Activity Sync Failed immediately on auth expiration to owner and active admins, deduplicated case-insensitively', async () => {
        const sent: ExtendedSendNotificationParams[] = [];
        const provider = makeProvider({ hasActionCompletedAt: true });
        const engine = new ActivitySyncEngine(undefined, undefined, undefined, null, null, undefined, {
            Dispatch: async (params) => {
                sent.push(params);
                return { success: true, deliveryChannels: { inApp: true, email: true, sms: false } };
            },
        });

        const result = await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FailingProvider('HTTP 401 Unauthorized: InvalidAuthenticationToken (token expired)'),
        );

        expect(result.Success).toBe(false);
        expect(state.savedConnections[state.savedConnections.length - 1]?.['Status']).toBe('Error');
        expect(sent.map((p) => p.userId)).toEqual([OWNER_USER_ID, ADMIN_USER_ID, INTEGRATION_ADMIN_ID]);
        for (const p of sent) {
            expect(p.typeNameOrId).toBe('Common: Activity Sync Failed');
            expect(p.priority).toBe('High');
            expect(p.needsAction).toBe(true);
            expect(p.sourceApplicationId).toBe(COMMON_APPLICATION_ID);
            expect(p.resourceEntityName).toBe('MJ_BizApps_Common: Activity Sync Connections');
            expect(p.resourceRecordId).toBe(CONN_ID);
            expect(p.title).toContain('authentication expired');
            expect(p.message).toContain('401 Unauthorized');
        }
    });

    it('stays silent on 1 or 2 transient non-auth failures and emits on the 3rd consecutive failure', async () => {
        const sent: ExtendedSendNotificationParams[] = [];
        const provider = makeProvider({ hasActionCompletedAt: true });
        const engine = new ActivitySyncEngine(undefined, undefined, undefined, null, null, undefined, {
            Dispatch: async (params) => {
                sent.push(params);
                return { success: true, deliveryChannels: { inApp: true, email: true, sms: false } };
            },
        });

        // 1st failure
        state.recentRuns = [{ ID: 'r1', Status: 'Failed', IsDryRun: false }];
        await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FailingProvider('503 Service Unavailable'),
        );
        expect(sent).toHaveLength(0);

        // 2nd consecutive failure
        state.recentRuns = [
            { ID: 'r2', Status: 'Failed', IsDryRun: false },
            { ID: 'r1', Status: 'Failed', IsDryRun: false },
        ];
        await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FailingProvider('503 Service Unavailable'),
        );
        expect(sent).toHaveLength(0);

        // 3rd consecutive failure -> emits!
        state.recentRuns = [
            { ID: 'r3', Status: 'Failed', IsDryRun: false },
            { ID: 'r2', Status: 'Failed', IsDryRun: false },
            { ID: 'r1', Status: 'Failed', IsDryRun: false },
        ];
        await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FailingProvider('503 Service Unavailable'),
        );
        expect(sent).toHaveLength(3);
        expect(sent[0].title).toContain('3 consecutive runs');
        expect(sent[0].resourceConfiguration).toMatchObject({
            FailureReason: 'consecutive_failures',
            ConsecutiveFailures: 3,
        });
    });

    it('suppresses duplicate notifications for recipients who already have an open alert for the connection', async () => {
        state.openNotifications = [
            { ID: NOTIF_A, UserID: OWNER_USER_ID.toUpperCase() },
            { ID: NOTIF_B, UserID: ADMIN_USER_ID },
        ];
        const sent: ExtendedSendNotificationParams[] = [];
        const outcome = await NotifyActivitySyncFailureIfNeeded(
            {
                ConnectionID: CONN_ID,
                ConnectionName: 'Alex Morgan / Microsoft 365',
                Mailbox: 'alex.morgan@tenant.test',
                OwnerUserID: OWNER_USER_ID,
                CurrentStatus: 'Error',
            },
            '401 Unauthorized: token expired',
            makeProvider({ hasActionCompletedAt: true }),
            CONTEXT_USER,
            {
                Dispatch: async (params) => {
                    sent.push(params);
                    return { success: true, deliveryChannels: { inApp: true, email: true, sms: false } };
                },
            },
        );

        expect(outcome.Notified).toBe(true);
        expect(outcome.RecipientUserIds).toEqual([INTEGRATION_ADMIN_ID]);
        expect(outcome.SkippedDuplicateUserIds).toEqual([OWNER_USER_ID, ADMIN_USER_ID]);
        expect(sent).toHaveLength(1);
        expect(sent[0].userId).toBe(INTEGRATION_ADMIN_ID);
    });

    it('does not notify when an operator paused or disabled the connection during the run', async () => {
        const sent: ExtendedSendNotificationParams[] = [];
        state.liveConnection = { Status: 'Paused' };
        const engine = new ActivitySyncEngine(undefined, undefined, undefined, null, null, undefined, {
            Dispatch: async (params) => {
                sent.push(params);
                return { success: true, deliveryChannels: { inApp: true, email: true, sms: false } };
            },
        });

        await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            makeProvider({ hasActionCompletedAt: true }),
            CONTEXT_USER,
            new FailingProvider('401 Unauthorized: token expired'),
        );

        expect(sent).toHaveLength(0);
    });

    it('routes default DispatchViaNotificationEngine through NotificationEngine.Instance', async () => {
        const provider = makeProvider({ hasActionCompletedAt: true });
        const params = BuildActivitySyncFailureNotificationParams({
            userId: OWNER_USER_ID,
            connection: {
                ConnectionID: CONN_ID,
                ConnectionName: 'Alex Morgan / Microsoft 365',
                Mailbox: 'alex.morgan@tenant.test',
                OwnerUserID: OWNER_USER_ID,
            },
            reason: 'auth_expiration',
            consecutiveFailures: 1,
            errorMessage: '401 Unauthorized',
            sourceApplicationId: COMMON_APPLICATION_ID,
        });

        const res = await DispatchViaNotificationEngine(params, CONTEXT_USER, provider);
        expect(res.success).toBe(true);
        expect(state.engineMock.Config).toHaveBeenCalledTimes(1);
        expect(state.engineMock.Config).toHaveBeenCalledWith(false, CONTEXT_USER, provider);
        expect(state.engineMock.SendNotification).toHaveBeenCalledTimes(1);
        expect(state.engineMock.SendNotification).toHaveBeenCalledWith(params, CONTEXT_USER);
    });
});

describe('Healthy recovery ActionCompletedAt stamping', () => {
    it('auto-stamps ActionCompletedAt on open failure notifications when a failing connection recovers (MJ 6.3.0-edge.10+)', async () => {
        state.liveConnection = { Status: 'Error', LastError: '401 Unauthorized: token expired' };
        state.openNotifications = [
            { ID: NOTIF_A, UserID: OWNER_USER_ID },
            { ID: NOTIF_B, UserID: ADMIN_USER_ID },
        ];
        const provider = makeProvider({ hasActionCompletedAt: true });
        const engine = new ActivitySyncEngine();

        const result = await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FixtureActivitySyncProvider([], 'Message'),
        );

        expect(result.Success).toBe(true);
        expect(state.savedConnections[state.savedConnections.length - 1]?.['Status']).toBe('Active');
        expect(state.savedConnections[state.savedConnections.length - 1]?.['LastError']).toBeNull();
        expect(state.savedNotifications).toHaveLength(2);
        expect(state.savedNotifications.map((n) => n['ID'])).toEqual([NOTIF_A, NOTIF_B]);
        for (const n of state.savedNotifications) {
            expect(n['ActionCompletedAt']).toBeInstanceOf(Date);
        }
    });

    it('safely no-ops on recovery when ActionCompletedAt is absent from EntityInfo.Fields (MJ 6.3.0-edge.4)', async () => {
        state.liveConnection = { Status: 'Error', LastError: '401 Unauthorized: token expired' };
        state.openNotifications = [{ ID: NOTIF_A, UserID: OWNER_USER_ID }];
        const provider = makeProvider({ hasActionCompletedAt: false });
        const engine = new ActivitySyncEngine();

        const result = await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FixtureActivitySyncProvider([], 'Message'),
        );

        expect(result.Success).toBe(true);
        expect(state.notificationQueries).toHaveLength(0);
        expect(state.savedNotifications).toHaveLength(0);
    });

    it('does not query MJ: User Notifications on ordinary healthy runs (not recovering from Error)', async () => {
        state.liveConnection = { Status: 'Active', LastError: null };
        const provider = makeProvider({ hasActionCompletedAt: true });
        const engine = new ActivitySyncEngine();

        const result = await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FixtureActivitySyncProvider([], 'Message'),
        );

        expect(result.Success).toBe(true);
        expect(state.notificationQueries).toHaveLength(0);
        expect(state.savedNotifications).toHaveLength(0);
    });
});

describe('Error isolation', () => {
    it('isolates NotificationEngine throws and failures so sync error handling completes and remaining recipients are still notified', async () => {
        const attempted: string[] = [];
        const provider = makeProvider({ hasActionCompletedAt: true });
        const engine = new ActivitySyncEngine(undefined, undefined, undefined, null, null, undefined, {
            Dispatch: async (params) => {
                if (params.userId) {
                    attempted.push(params.userId);
                }
                if (params.userId === OWNER_USER_ID) {
                    throw new Error('NotificationEngine transport crashed');
                }
                if (params.userId === ADMIN_USER_ID) {
                    return {
                        success: false,
                        deliveryChannels: { inApp: false, email: false, sms: false },
                        errors: ['SMTP down'],
                    };
                }
                return { success: true, deliveryChannels: { inApp: true, email: true, sms: false } };
            },
        });

        const result = await engine.Run(
            CONN_ID,
            { DryRun: false, TriggerType: 'Scheduled', Limit: 10 },
            provider,
            CONTEXT_USER,
            new FailingProvider('401 Unauthorized: token expired'),
        );

        // Sync health stamping succeeded despite notification errors
        expect(result.Success).toBe(false);
        expect(state.savedConnections[state.savedConnections.length - 1]?.['Status']).toBe('Error');
        expect(String(state.savedConnections[state.savedConnections.length - 1]?.['LastError'])).toContain('401 Unauthorized');

        // All 3 recipients were attempted even though #1 threw and #2 returned success: false
        expect(attempted).toEqual([OWNER_USER_ID, ADMIN_USER_ID, INTEGRATION_ADMIN_ID]);
        expect(state.loggedErrors.some((m) => m.includes('NotificationEngine transport crashed'))).toBe(true);
        expect(state.loggedErrors.some((m) => m.includes('SMTP down'))).toBe(true);
    });

    it('isolates recovery ActionCompletedAt errors so connection recovery never breaks', async () => {
        state.openNotifications = [{ ID: NOTIF_A }, { ID: NOTIF_B }];
        state.throwNotificationSaveIds.add(NOTIF_A);
        const provider = makeProvider({ hasActionCompletedAt: true });

        const outcome = await CompleteActivitySyncFailureNotifications(CONN_ID, provider, CONTEXT_USER);
        expect(outcome.Supported).toBe(true);
        expect(outcome.CompletedCount).toBe(1);
        expect(outcome.Errors).toHaveLength(1);
        expect(outcome.Errors[0]).toContain('Simulated save crash');
        expect(state.savedNotifications.map((n) => n['ID'])).toEqual([NOTIF_B]);
    });

    it('isolates failed RunView lookup during recovery without throwing', async () => {
        state.openNotifLookupFails = true;
        const provider = makeProvider({ hasActionCompletedAt: true });

        const outcome = await CompleteActivitySyncFailureNotifications(CONN_ID, provider, CONTEXT_USER);
        expect(outcome.Supported).toBe(true);
        expect(outcome.CompletedCount).toBe(0);
        expect(outcome.Errors).toEqual(['Notifications query timed out']);
    });
});

describe('Common: Activity Sync Failed metadata', () => {
    it('declares the expected notification type fields and sync config under metadata/notification-types/', () => {
        const repoRoot = join(dirname(fileURLToPath(import.meta.url)), '../../../..');
        const syncConfig = JSON.parse(
            readFileSync(join(repoRoot, 'metadata/notification-types/.mj-sync.json'), 'utf8'),
        ) as { entity: string; filePattern: string };
        const records = JSON.parse(
            readFileSync(join(repoRoot, 'metadata/notification-types/.common-notification-types.json'), 'utf8'),
        ) as Array<{ fields: Record<string, unknown>; primaryKey: { ID: string } }>;

        expect(syncConfig.entity).toBe('MJ: User Notification Types');
        expect(syncConfig.filePattern).toBe('**/.*.json');
        expect(records).toHaveLength(1);
        expect(records[0].primaryKey.ID).toMatch(/^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}$/);
        expect(records[0].fields).toEqual({
            Name: 'Common: Activity Sync Failed',
            Description:
                'Sent to the connection owner and integration admins when an Activity Sync connection hits auth expiration or consecutive sync failures.',
            DefaultInApp: true,
            DefaultEmail: true,
            DefaultSMS: false,
            AllowUserPreference: true,
            Icon: 'fa-plug-circle-exclamation',
            Color: '#D97706',
            AutoExpireDays: 30,
            Priority: 10,
            DefaultPriority: 'High',
            DefaultNeedsAction: true,
            WrapInBrandKit: true,
        });
    });
});

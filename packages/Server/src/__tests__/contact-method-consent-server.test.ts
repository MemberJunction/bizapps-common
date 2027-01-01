import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
    BaseEntity,
    BaseEntityResult,
    LogError,
    Metadata,
    RunView,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    ContactMethodConsentEntity,
    MarkSkipConsentReconcile,
} from '@mj-biz-apps/common-entities';
import { ContactMethodConsentEntityServer } from '@mj-biz-apps/common-core-entities-server';

const CONTACT_METHOD_ID = '11111111-1111-4111-8111-111111111111';
const PURPOSE_MKT = '22222222-2222-4222-8222-222222222222';
const ORG_A = '33333333-3333-4333-8333-333333333333';
const NARROW_CONSENT_ID = '44444444-4444-4444-8444-444444444444';
const WIDER_CONSENT_ID = '55555555-5555-4555-8555-555555555555';
const STAFF_USER = { ID: '99999999-9999-4999-8999-999999999999', Type: 'User' } as UserInfo;

interface FakeHistoryItem {
    IsSaved: boolean;
    NewConsentStatus: string;
    ConsentStatusAt: Date;
    ConsentSource: string;
    ConsentDetails: string | null;
    RecordedByUserID: string | null;
}

function makeFakeHistoryCollection(initial: FakeHistoryItem[] = []) {
    const items: FakeHistoryItem[] = [...initial];
    return {
        Items: items,
        Create: vi.fn(async () => {
            const row: FakeHistoryItem = {
                IsSaved: false,
                NewConsentStatus: 'Not Specified',
                ConsentStatusAt: new Date(),
                ConsentSource: 'Staff',
                ConsentDetails: null,
                RecordedByUserID: null,
            };
            items.push(row);
            return row;
        }),
        Load: vi.fn(async () => true),
    };
}

function makeConsentServer(
    provider: IMetadataProvider,
    overrides: Record<string, unknown> = {},
): {
    entity: ContactMethodConsentEntityServer;
    results: BaseEntityResult[];
    history: ReturnType<typeof makeFakeHistoryCollection>;
} {
    const entity = Object.create(ContactMethodConsentEntityServer.prototype) as ContactMethodConsentEntityServer;
    const results: BaseEntityResult[] = [];
    const history = makeFakeHistoryCollection();
    const state: Record<string, unknown> = {
        ID: '66666666-6666-4666-8666-666666666666',
        ContactMethodID: CONTACT_METHOD_ID,
        ConsentPurposeID: null,
        RequestingOrganizationID: null,
        ConsentStatus: 'Opted Out',
        IsSaved: true,
        ActiveUser: STAFF_USER,
        ProviderToUse: provider,
        RunViewProviderToUse: provider,
        History: history,
        PendingConsentSource: null,
        PendingConsentDetails: null,
        GetFieldByName: (name: string) => (name === 'ConsentStatus' ? { Dirty: true } : { Dirty: false }),
        RegisterResultHistoryEntry: (r: BaseEntityResult) => {
            results.push(r);
        },
        ...overrides,
    };
    for (const [k, v] of Object.entries(state)) {
        Object.defineProperty(entity, k, { value: v, writable: true, configurable: true });
    }
    Object.defineProperty(entity, 'LatestResult', {
        get: () => results[results.length - 1],
        configurable: true,
    });
    return { entity, results, history };
}

function makeFakeDbProvider(opts: {
    platformKey?: string;
    onCreateIndependent?: () => Promise<IMetadataProvider>;
    onReleaseIndependent?: () => Promise<void>;
    onBeginTx?: () => Promise<void>;
    onCommitTx?: () => Promise<void>;
    onRollbackTx?: () => Promise<void>;
    onExecuteSQL?: (...args: unknown[]) => Promise<unknown[]>;
} = {}): IMetadataProvider & Record<string, unknown> {
    const commit = vi.fn(opts.onCommitTx ?? (async () => undefined));
    const rollback = vi.fn(opts.onRollbackTx ?? (async () => undefined));
    const begin = vi.fn(async () => {
        if (opts.onBeginTx) await opts.onBeginTx();
        return { Commit: commit, Rollback: rollback };
    });
    const execSql = vi.fn(opts.onExecuteSQL ?? (async () => [{ ID: CONTACT_METHOD_ID }]));
    const release = vi.fn(opts.onReleaseIndependent ?? (async () => undefined));
    const provider: Record<string, unknown> = {
        Entities: [],
        EntityByName: () => ({ SchemaName: '__mj_BizAppsCommon', BaseTable: 'ContactMethod' }),
        PlatformKey: opts.platformKey ?? 'sqlserver',
        SupportsEntityTransactions: true,
        BeginEntityTransaction: begin,
        CommitEntityTransaction: commit,
        RollbackEntityTransaction: rollback,
        ExecuteSQL: execSql,
        QuoteSchemaAndView: (s: string, t: string) => `[${s}].[${t}]`,
        QuoteIdentifier: (c: string) => `[${c}]`,
        BuildParameterPlaceholder: (i: number) => `@p${i}`,
        ReleaseIndependentInstance: release,
    };
    if (opts.onCreateIndependent) {
        provider['CreateIndependentInstance'] = vi.fn(opts.onCreateIndependent);
    }
    return provider as unknown as IMetadataProvider & Record<string, unknown>;
}

describe('ContactMethodConsentEntityServer (Item 11)', () => {
    let baseSaveSpy: ReturnType<typeof vi.spyOn>;
    let runViewSpy: ReturnType<typeof vi.spyOn>;
    let originalMetadataProvider: IMetadataProvider;

    beforeEach(() => {
        originalMetadataProvider = Metadata.Provider;
        baseSaveSpy = vi.spyOn(BaseEntity.prototype, 'Save').mockResolvedValue(true);
        runViewSpy = vi.spyOn(RunView.prototype, 'RunView');
    });

    afterEach(() => {
        Metadata.Provider = originalMetadataProvider;
        vi.restoreAllMocks();
    });

    it('re-entrancy guard: entity marked with MarkSkipConsentReconcile bypasses locking and reconciliation', async () => {
        const reqProvider = makeFakeDbProvider();
        const { entity } = makeConsentServer(reqProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted Out',
        });
        MarkSkipConsentReconcile(entity);

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(baseSaveSpy).toHaveBeenCalledTimes(1);
        expect(reqProvider['BeginEntityTransaction']).not.toHaveBeenCalled();
        expect(reqProvider['ExecuteSQL']).not.toHaveBeenCalled();
        expect(runViewSpy).not.toHaveBeenCalled();
    });

    it('per-request isolated provider: locks ContactMethod, saves, cascades narrower Opted In row inside one transaction without recursion', async () => {
        const reqProvider = makeFakeDbProvider();
        const narrowerHistory = makeFakeHistoryCollection();
        const narrowerSaveSpy = vi.fn(async () => true);
        const narrowerRow = Object.create(ContactMethodConsentEntity.prototype) as ContactMethodConsentEntity;
        Object.defineProperties(narrowerRow, {
            ID: { value: NARROW_CONSENT_ID, writable: true, configurable: true },
            ContactMethodID: { value: CONTACT_METHOD_ID, writable: true, configurable: true },
            ConsentPurposeID: { value: PURPOSE_MKT, writable: true, configurable: true },
            RequestingOrganizationID: { value: ORG_A, writable: true, configurable: true },
            ConsentStatus: { value: 'Opted In', writable: true, configurable: true },
            ActiveUser: { value: STAFF_USER, writable: true, configurable: true },
            History: { value: narrowerHistory, writable: true, configurable: true },
            Save: { value: narrowerSaveSpy, writable: true, configurable: true },
        });

        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                return { Success: true, Results: [narrowerRow] };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                return {
                    Success: true,
                    Results: [
                        {
                            ContactMethodConsentID: NARROW_CONSENT_ID,
                            ConsentStatusAt: new Date('2026-01-01T00:00:00Z'),
                            ConsentSource: 'Web Form',
                            ConsentDetails: null,
                            RecordedByUserID: null,
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const { entity } = makeConsentServer(reqProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: ORG_A,
            ConsentStatus: 'Opted Out',
        });

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(reqProvider['BeginEntityTransaction']).toHaveBeenCalledTimes(1);
        expect(reqProvider['CommitEntityTransaction']).toHaveBeenCalledTimes(1);
        expect(reqProvider['ExecuteSQL']).toHaveBeenCalledTimes(1);
        expect(String((reqProvider['ExecuteSQL'] as ReturnType<typeof vi.fn>).mock.calls[0][0])).toContain(
            'WITH (UPDLOCK, HOLDLOCK)',
        );
        expect(narrowerRow.ConsentStatus).toBe('Opted Out');
        expect(narrowerSaveSpy).toHaveBeenCalledTimes(1);
        expect(narrowerHistory.Items).toHaveLength(1);
        expect(narrowerHistory.Items[0].NewConsentStatus).toBe('Opted Out');
    });

    it('direct in-process Save() on shared Metadata.Provider: never opens tx on Metadata.Provider; logs and refuses Save() if independent reconciliation fails', async () => {
        const logErrSpy = vi.spyOn({ LogError }, 'LogError');
        void logErrSpy;
        const isolatedRelease = vi.fn(async () => undefined);
        const isolatedProvider = makeFakeDbProvider({
            onReleaseIndependent: isolatedRelease,
        });
        const sharedProvider = makeFakeDbProvider({
            onCreateIndependent: async () => isolatedProvider,
        });
        Metadata.Provider = sharedProvider;

        // Reconciliation query on the independent instance fails
        runViewSpy.mockResolvedValueOnce({
            Success: false,
            ErrorMessage: 'simulated cascade query timeout',
            Results: [],
        });

        const { entity } = makeConsentServer(sharedProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted Out',
        });

        const ok = await entity.Save();
        expect(ok).toBe(false);
        expect(entity.LatestResult?.Success).toBe(false);
        expect(entity.LatestResult?.Message).toContain('simulated cascade query timeout');
        // Shared Metadata.Provider MUST NEVER open a transaction
        expect(sharedProvider['BeginEntityTransaction']).not.toHaveBeenCalled();
        // Independent instance was acquired, transacted, rolled back, and released
        expect(sharedProvider['CreateIndependentInstance']).toHaveBeenCalledTimes(1);
        expect(isolatedProvider['BeginEntityTransaction']).toHaveBeenCalledTimes(1);
        expect(isolatedProvider['RollbackEntityTransaction']).toHaveBeenCalledTimes(1);
        expect(isolatedRelease).toHaveBeenCalledTimes(1);
    });

    it('older narrow Opted In saved directly behind a strictly newer wider Opted Out stays Opted Out with two history entries', async () => {
        const reqProvider = makeFakeDbProvider();
        const t1 = new Date('2026-01-01T10:00:00Z');
        const t2 = new Date('2026-02-01T10:00:00Z');

        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                return { Success: true, Results: [{ ID: WIDER_CONSENT_ID }] };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                return {
                    Success: true,
                    Results: [
                        {
                            ContactMethodConsentID: WIDER_CONSENT_ID,
                            ConsentStatusAt: t2,
                            ConsentSource: 'Unsubscribe Link',
                            ConsentDetails: 'wider opt-out',
                            RecordedByUserID: null,
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const { entity, history } = makeConsentServer(reqProvider, {
            IsSaved: false,
            ConsentPurposeID: PURPOSE_MKT,
            RequestingOrganizationID: ORG_A,
            ConsentStatus: 'Opted In',
        });
        await entity.RecordConsentChange('Web Form', t1, 'late import');

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(entity.ConsentStatus).toBe('Opted Out');
        expect(history.Items).toHaveLength(2);
        expect(history.Items[0]).toMatchObject({ NewConsentStatus: 'Opted In', ConsentStatusAt: t1 });
        expect(history.Items[1]).toMatchObject({ NewConsentStatus: 'Opted Out', ConsentStatusAt: t2 });
    });
});

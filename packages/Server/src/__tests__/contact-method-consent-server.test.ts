import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
    BaseEntity,
    BaseEntityResult,
    Metadata,
    RunView,
    type EntityField,
    type EntityFieldState,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    ContactMethodConsentEntity,
    MarkSkipConsentReconcile,
    type ContactConsentStatus,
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
    NewConsentStatus: ContactConsentStatus;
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
        Remove: vi.fn((item: FakeHistoryItem) => {
            const idx = items.indexOf(item);
            if (idx >= 0) items.splice(idx, 1);
        }),
        Load: vi.fn(async () => true),
    };
}

function makeTrackedField(name: string, value: unknown, oldValue: unknown): EntityField {
    let cur = value;
    let old = oldValue;
    return {
        Name: name,
        get Value() {
            return cur;
        },
        set Value(v: unknown) {
            cur = v;
        },
        get OldValue() {
            return old;
        },
        get Dirty() {
            return cur !== old;
        },
        ResetOldValue() {
            old = cur;
        },
        GetState(): EntityFieldState {
            return {
                Value: cur,
                OldValue: old,
                NotLoaded: false,
                NeverSet: false,
                WrittenAfterNotLoaded: false,
            };
        },
        RestoreState(s: EntityFieldState) {
            cur = s.Value;
            old = s.OldValue;
        },
    } as unknown as EntityField;
}

function makeConsentServer(
    provider: IMetadataProvider,
    overrides: Record<string, unknown> = {},
    dirtyFields?: Record<string, { value: unknown; oldValue: unknown }>,
): {
    entity: ContactMethodConsentEntityServer;
    results: BaseEntityResult[];
    history: ReturnType<typeof makeFakeHistoryCollection>;
    fields: Map<string, EntityField>;
} {
    const entity = Object.create(ContactMethodConsentEntityServer.prototype) as ContactMethodConsentEntityServer;
    const results: BaseEntityResult[] = [];
    const history = makeFakeHistoryCollection();
    const initialStatus = (overrides.ConsentStatus as ContactConsentStatus | undefined) ?? 'Opted Out';
    const initialPurpose = (overrides.ConsentPurposeID as string | null | undefined) ?? null;
    const initialOrg = (overrides.RequestingOrganizationID as string | null | undefined) ?? null;
    const initialMethod = (overrides.ContactMethodID as string | undefined) ?? CONTACT_METHOD_ID;

    const fields = new Map<string, EntityField>([
        [
            'ConsentStatus',
            makeTrackedField(
                'ConsentStatus',
                dirtyFields?.ConsentStatus?.value ?? initialStatus,
                dirtyFields?.ConsentStatus?.oldValue ?? 'Not Specified',
            ),
        ],
        [
            'ConsentPurposeID',
            makeTrackedField(
                'ConsentPurposeID',
                dirtyFields?.ConsentPurposeID?.value ?? initialPurpose,
                dirtyFields?.ConsentPurposeID?.oldValue ?? initialPurpose,
            ),
        ],
        [
            'RequestingOrganizationID',
            makeTrackedField(
                'RequestingOrganizationID',
                dirtyFields?.RequestingOrganizationID?.value ?? initialOrg,
                dirtyFields?.RequestingOrganizationID?.oldValue ?? initialOrg,
            ),
        ],
        [
            'ContactMethodID',
            makeTrackedField(
                'ContactMethodID',
                dirtyFields?.ContactMethodID?.value ?? initialMethod,
                dirtyFields?.ContactMethodID?.oldValue ?? initialMethod,
            ),
        ],
    ]);

    const state: Record<string, unknown> = {
        ID: '66666666-6666-4666-8666-666666666666',
        IsSaved: true,
        ActiveUser: STAFF_USER,
        ProviderToUse: provider,
        RunViewProviderToUse: provider,
        History: history,
        PendingConsentSource: null,
        PendingConsentDetails: null,
        Fields: Array.from(fields.values()),
        GetFieldByName: (name: string) => fields.get(name),
        NewRecord: vi.fn(() => {
            Object.defineProperty(entity, 'IsSaved', { value: false, writable: true, configurable: true });
        }),
        RegisterResultHistoryEntry: (r: BaseEntityResult) => {
            results.push(r);
        },
        ...overrides,
    };
    for (const [k, v] of Object.entries(state)) {
        if (k === 'ConsentStatus' || k === 'ConsentPurposeID' || k === 'RequestingOrganizationID' || k === 'ContactMethodID') {
            continue;
        }
        Object.defineProperty(entity, k, { value: v, writable: true, configurable: true });
    }
    for (const fieldName of ['ConsentStatus', 'ConsentPurposeID', 'RequestingOrganizationID', 'ContactMethodID'] as const) {
        Object.defineProperty(entity, fieldName, {
            get: () => fields.get(fieldName)!.Value,
            set: (v: unknown) => {
                fields.get(fieldName)!.Value = v;
            },
            configurable: true,
        });
    }
    Object.defineProperty(entity, 'LatestResult', {
        get: () => results[results.length - 1],
        configurable: true,
    });
    return { entity, results, history, fields };
}

function makeFakeDbProvider(opts: {
    platformKey?: string;
    transactionScopeCacheKey?: string | null;
    onCreateIndependent?: () => Promise<IMetadataProvider>;
    onReleaseIndependent?: () => Promise<void>;
    onBeginTx?: () => Promise<void>;
    onCommitTx?: () => Promise<void>;
    onRollbackTx?: () => Promise<void>;
    onExecuteSQL?: (...args: unknown[]) => Promise<unknown[]>;
    onGetEntityObject?: (...args: unknown[]) => Promise<unknown>;
} = {}): IMetadataProvider & Record<string, unknown> {
    const commit = vi.fn(opts.onCommitTx ?? (async () => undefined));
    const rollback = vi.fn(opts.onRollbackTx ?? (async () => undefined));
    const begin = vi.fn(async () => {
        if (opts.onBeginTx) await opts.onBeginTx();
        return { Commit: commit, Rollback: rollback };
    });
    const isPg = opts.platformKey === 'postgresql';
    const execSql = vi.fn(opts.onExecuteSQL ?? (async () => [{ ID: CONTACT_METHOD_ID }]));
    const release = vi.fn(opts.onReleaseIndependent ?? (async () => undefined));
    const provider: Record<string, unknown> = {
        Entities: [],
        EntityByName: () => ({ SchemaName: '__mj_BizAppsCommon', BaseTable: 'ContactMethod' }),
        PlatformKey: opts.platformKey ?? 'sqlserver',
        TransactionScopeCacheKey: opts.transactionScopeCacheKey ?? null,
        SupportsEntityTransactions: true,
        BeginEntityTransaction: begin,
        CommitEntityTransaction: commit,
        RollbackEntityTransaction: rollback,
        ExecuteSQL: execSql,
        QuoteSchemaAndView: isPg
            ? (s: string, t: string) => `"${s}"."${t}"`
            : (s: string, t: string) => `[${s}].[${t}]`,
        QuoteIdentifier: isPg ? (c: string) => `"${c}"` : (c: string) => `[${c}]`,
        BuildParameterPlaceholder: isPg ? (i: number) => `$${i + 1}` : (i: number) => `@p${i}`,
        ReleaseIndependentInstance: release,
        GetEntityObject: vi.fn(opts.onGetEntityObject ?? (async () => null)),
    };
    if (opts.onCreateIndependent) {
        provider['CreateIndependentInstance'] = vi.fn(opts.onCreateIndependent);
    }
    return provider as unknown as IMetadataProvider & Record<string, unknown>;
}

describe('ContactMethodConsentEntityServer', () => {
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

    it('per-request isolated provider: locks ContactMethod, saves, and cascades narrower non-Opted-Out rows inside one transaction', async () => {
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
                            NewConsentStatus: 'Opted In',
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

    it('joins an existing ambient transaction on shared Metadata.Provider instead of acquiring a second connection', async () => {
        const sharedCreateSpy = vi.fn(async () => {
            throw new Error('MUST NOT OPEN SECOND CONNECTION INSIDE AMBIENT TX');
        });
        const sharedProvider = makeFakeDbProvider({
            platformKey: 'postgresql',
            transactionScopeCacheKey: 'tx:shared:7',
            onCreateIndependent: sharedCreateSpy,
        });
        Metadata.Provider = sharedProvider;
        runViewSpy.mockResolvedValue({ Success: true, Results: [] });

        const { entity } = makeConsentServer(sharedProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted Out',
        });

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(sharedCreateSpy).not.toHaveBeenCalled();
        expect(sharedProvider['BeginEntityTransaction']).toHaveBeenCalledTimes(1);
        expect(String((sharedProvider['ExecuteSQL'] as ReturnType<typeof vi.fn>).mock.calls[0][0])).toContain('FOR UPDATE');
    });

    it('retry after Path A rollback restores dirty field state and pending history so the retry persists cleanly', async () => {
        const reqProvider = makeFakeDbProvider();
        let shouldFailCascade = true;
        baseSaveSpy.mockImplementation(async function (this: ContactMethodConsentEntityServer) {
            // Simulate BaseEntity.Save finalizing fields and history items as clean/saved
            for (const f of this.Fields) {
                f.ResetOldValue();
            }
            for (const h of this.History.Items) {
                (h as unknown as FakeHistoryItem).IsSaved = true;
            }
            return true;
        });
        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                if (shouldFailCascade) {
                    return { Success: false, ErrorMessage: 'transient cascade failure', Results: [] };
                }
                return { Success: true, Results: [] };
            }
            return { Success: true, Results: [] };
        });

        const { entity } = makeConsentServer(reqProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted Out',
        });

        const first = await entity.Save();
        expect(first).toBe(false);
        expect(reqProvider['RollbackEntityTransaction']).toHaveBeenCalledTimes(1);
        // Dirty state was restored after rollback
        expect(entity.ConsentStatusChanged).toBe(true);

        shouldFailCascade = false;
        const retry = await entity.Save();
        expect(retry).toBe(true);
        expect(baseSaveSpy).toHaveBeenCalledTimes(2);
        expect(reqProvider['CommitEntityTransaction']).toHaveBeenCalledTimes(1);
    });

    it('retry after Path B post-save isolated cascade failure completes reconciliation instead of returning true without cascading', async () => {
        const isolatedRelease = vi.fn(async () => undefined);
        const isolatedProvider = makeFakeDbProvider({ onReleaseIndependent: isolatedRelease });
        const sharedProvider = makeFakeDbProvider({
            transactionScopeCacheKey: null,
            onCreateIndependent: async () => isolatedProvider,
        });
        Metadata.Provider = sharedProvider;

        baseSaveSpy.mockImplementation(async function (this: ContactMethodConsentEntityServer) {
            for (const f of this.Fields) {
                f.ResetOldValue();
            }
            return true;
        });

        let failOnce = true;
        const narrowerSaveSpy = vi.fn(async () => true);
        const narrowerRow = Object.create(ContactMethodConsentEntity.prototype) as ContactMethodConsentEntity;
        Object.defineProperties(narrowerRow, {
            ID: { value: NARROW_CONSENT_ID, writable: true, configurable: true },
            ContactMethodID: { value: CONTACT_METHOD_ID, writable: true, configurable: true },
            ConsentPurposeID: { value: PURPOSE_MKT, writable: true, configurable: true },
            RequestingOrganizationID: { value: ORG_A, writable: true, configurable: true },
            ConsentStatus: { value: 'Opted In', writable: true, configurable: true },
            ActiveUser: { value: STAFF_USER, writable: true, configurable: true },
            History: { value: makeFakeHistoryCollection(), writable: true, configurable: true },
            Save: { value: narrowerSaveSpy, writable: true, configurable: true },
        });

        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                if (failOnce) {
                    failOnce = false;
                    return { Success: false, ErrorMessage: 'simulated cascade query timeout', Results: [] };
                }
                return { Success: true, Results: [narrowerRow] };
            }
            return { Success: true, Results: [] };
        });

        const { entity } = makeConsentServer(sharedProvider, {
            ConsentPurposeID: null,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted Out',
        });

        const first = await entity.Save();
        expect(first).toBe(false);
        expect(entity.LatestResult?.Message).toContain('simulated cascade query timeout');
        expect(sharedProvider['BeginEntityTransaction']).not.toHaveBeenCalled();

        // Retry with no new edits -> must re-run isolated cascade and close narrowerRow!
        const retry = await entity.Save();
        expect(retry).toBe(true);
        expect(narrowerRow.ConsentStatus).toBe('Opted Out');
        expect(narrowerSaveSpy).toHaveBeenCalledTimes(1);
    });

    it('widening an existing Opted Out row (clearing ConsentPurposeID) triggers wide opt-out cascade even when ConsentStatus did not change', async () => {
        const reqProvider = makeFakeDbProvider();
        const narrowerSaveSpy = vi.fn(async () => true);
        const narrowerRow = Object.create(ContactMethodConsentEntity.prototype) as ContactMethodConsentEntity;
        Object.defineProperties(narrowerRow, {
            ID: { value: NARROW_CONSENT_ID, writable: true, configurable: true },
            ContactMethodID: { value: CONTACT_METHOD_ID, writable: true, configurable: true },
            ConsentPurposeID: { value: PURPOSE_MKT, writable: true, configurable: true },
            RequestingOrganizationID: { value: ORG_A, writable: true, configurable: true },
            ConsentStatus: { value: 'Opted In', writable: true, configurable: true },
            ActiveUser: { value: STAFF_USER, writable: true, configurable: true },
            History: { value: makeFakeHistoryCollection(), writable: true, configurable: true },
            Save: { value: narrowerSaveSpy, writable: true, configurable: true },
        });

        runViewSpy.mockImplementation(async (params: { EntityName: string; ExtraFilter?: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                return {
                    Success: true,
                    Results: [
                        {
                            ContactMethodConsentID: '66666666-6666-4666-8666-666666666666',
                            ConsentStatusAt: new Date('2026-06-01T00:00:00Z'),
                            ConsentSource: 'Staff',
                            ConsentDetails: null,
                            RecordedByUserID: null,
                            NewConsentStatus: 'Opted Out',
                        },
                        {
                            ContactMethodConsentID: NARROW_CONSENT_ID,
                            ConsentStatusAt: new Date('2026-05-01T00:00:00Z'),
                            ConsentSource: 'Web Form',
                            ConsentDetails: null,
                            RecordedByUserID: null,
                            NewConsentStatus: 'Opted In',
                        },
                    ],
                };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                return { Success: true, Results: [narrowerRow] };
            }
            return { Success: true, Results: [] };
        });

        const { entity } = makeConsentServer(
            reqProvider,
            { ConsentPurposeID: null, RequestingOrganizationID: ORG_A, ConsentStatus: 'Opted Out' },
            {
                ConsentStatus: { value: 'Opted Out', oldValue: 'Opted Out' },
                ConsentPurposeID: { value: null, oldValue: PURPOSE_MKT },
            },
        );

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(narrowerRow.ConsentStatus).toBe('Opted Out');
        expect(narrowerSaveSpy).toHaveBeenCalledTimes(1);
    });

    it('Path B narrow opt-in re-checks wider opt-out under the isolated row lock after super.Save()', async () => {
        const t1 = new Date('2026-01-01T10:00:00Z');
        const t2 = new Date('2026-01-02T10:00:00Z');
        const reloadedSaveSpy = vi.fn(async () => true);
        const reloadedHistory = makeFakeHistoryCollection();
        const reloadedRow = Object.create(ContactMethodConsentEntity.prototype) as ContactMethodConsentEntity;
        Object.defineProperties(reloadedRow, {
            ID: { value: NARROW_CONSENT_ID, writable: true, configurable: true },
            ConsentStatus: { value: 'Opted In', writable: true, configurable: true },
            ActiveUser: { value: STAFF_USER, writable: true, configurable: true },
            History: { value: reloadedHistory, writable: true, configurable: true },
            Load: { value: vi.fn(async () => true), writable: true, configurable: true },
            Save: { value: reloadedSaveSpy, writable: true, configurable: true },
        });

        const isolatedProvider = makeFakeDbProvider({
            onGetEntityObject: async () => reloadedRow,
        });
        const sharedProvider = makeFakeDbProvider({
            transactionScopeCacheKey: null,
            onCreateIndependent: async () => isolatedProvider,
        });
        Metadata.Provider = sharedProvider;

        // First pre-save check (outside lock) sees NO wider opt-out; post-save locked check sees a
        // concurrent wider opt-out at t2!
        let widerChecks = 0;
        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                widerChecks++;
                if (widerChecks === 1) {
                    return { Success: true, Results: [] };
                }
                return { Success: true, Results: [{ ID: WIDER_CONSENT_ID, ConsentStatus: 'Opted Out' }] };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                return {
                    Success: true,
                    Results: [
                        {
                            ContactMethodConsentID: WIDER_CONSENT_ID,
                            ConsentStatusAt: t2,
                            ConsentSource: 'Unsubscribe Link',
                            ConsentDetails: null,
                            RecordedByUserID: null,
                            NewConsentStatus: 'Opted Out',
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const { entity, history } = makeConsentServer(sharedProvider, {
            ID: NARROW_CONSENT_ID,
            IsSaved: false,
            ConsentPurposeID: PURPOSE_MKT,
            RequestingOrganizationID: ORG_A,
            ConsentStatus: 'Opted In',
        });
        history.Items.push({
            IsSaved: false,
            NewConsentStatus: 'Opted In',
            ConsentStatusAt: t1,
            ConsentSource: 'Web Form',
            ConsentDetails: null,
            RecordedByUserID: STAFF_USER.ID,
        });

        const ok = await entity.Save();
        expect(ok).toBe(true);
        expect(isolatedProvider['ExecuteSQL']).toHaveBeenCalledTimes(1);
        expect(reloadedRow.ConsentStatus).toBe('Opted Out');
        expect(reloadedSaveSpy).toHaveBeenCalledTimes(1);
        expect(entity.ConsentStatus).toBe('Opted Out');
    });

    it('direct save with an older-dated history row keeps persisted ConsentStatus while recording the historical entry', async () => {
        const reqProvider = makeFakeDbProvider();
        const t1 = new Date('2026-01-01T10:00:00Z');
        const t2 = new Date('2026-02-01T10:00:00Z');
        runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                return {
                    Success: true,
                    Results: [
                        {
                            ContactMethodConsentID: NARROW_CONSENT_ID,
                            ConsentStatusAt: t2,
                            ConsentSource: 'Unsubscribe Link',
                            ConsentDetails: null,
                            RecordedByUserID: null,
                            NewConsentStatus: 'Opted Out',
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const { entity, history } = makeConsentServer(
            reqProvider,
            {
                ID: NARROW_CONSENT_ID,
                IsSaved: true,
                ConsentPurposeID: PURPOSE_MKT,
                RequestingOrganizationID: ORG_A,
                ConsentStatus: 'Opted In',
            },
            {
                ConsentStatus: { value: 'Opted In', oldValue: 'Opted Out' },
            },
        );
        history.Items.push({
            IsSaved: false,
            NewConsentStatus: 'Opted In',
            ConsentStatusAt: t1,
            ConsentSource: 'Import',
            ConsentDetails: null,
            RecordedByUserID: STAFF_USER.ID,
        });

        const ok = await entity.Save();
        expect(ok).toBe(true);
        // Kept persisted 'Opted Out' because t1 < t2!
        expect(entity.ConsentStatus).toBe('Opted Out');
        expect(history.Items[0]).toMatchObject({ NewConsentStatus: 'Opted In', ConsentStatusAt: t1 });
    });

    it('arrival-order invariance via ContactMethodConsentEntityServer: wider Opted Out history after later wide Opted In, same-timestamp tie, and undated __mj_UpdatedAt all keep narrow Opted Out', async () => {
        const t1 = new Date('2026-01-01T10:00:00Z');
        const t2 = new Date('2026-01-05T10:00:00Z');

        const cases: Array<{
            name: string;
            incomingStatus: ContactConsentStatus;
            incomingAt: Date;
            widerRow: { ID: string; ConsentStatus: string; __mj_UpdatedAt?: Date };
            widerOptOutHistory: Array<{ ContactMethodConsentID: string; ConsentStatusAt: Date; ConsentSource: string; ConsentDetails: null; RecordedByUserID: null; NewConsentStatus: string }>;
        }> = [
            {
                name: 'wider row moved back to Opted In at t3 but had Opted Out history at t2 > t1',
                incomingStatus: 'Opted In',
                incomingAt: t1,
                widerRow: { ID: WIDER_CONSENT_ID, ConsentStatus: 'Opted In' },
                widerOptOutHistory: [
                    {
                        ContactMethodConsentID: WIDER_CONSENT_ID,
                        ConsentStatusAt: t2,
                        ConsentSource: 'Unsubscribe Link',
                        ConsentDetails: null,
                        RecordedByUserID: null,
                        NewConsentStatus: 'Opted Out',
                    },
                ],
            },
            {
                name: 'same-timestamp tie (t1 === t1) between narrow Opted In and wide Opted Out',
                incomingStatus: 'Opted In',
                incomingAt: t1,
                widerRow: { ID: WIDER_CONSENT_ID, ConsentStatus: 'Opted Out' },
                widerOptOutHistory: [
                    {
                        ContactMethodConsentID: WIDER_CONSENT_ID,
                        ConsentStatusAt: t1,
                        ConsentSource: 'Unsubscribe Link',
                        ConsentDetails: null,
                        RecordedByUserID: null,
                        NewConsentStatus: 'Opted Out',
                    },
                ],
            },
            {
                name: 'narrow Not Specified arriving after wide Opted Out at t2',
                incomingStatus: 'Not Specified',
                incomingAt: t1,
                widerRow: { ID: WIDER_CONSENT_ID, ConsentStatus: 'Opted Out' },
                widerOptOutHistory: [
                    {
                        ContactMethodConsentID: WIDER_CONSENT_ID,
                        ConsentStatusAt: t2,
                        ConsentSource: 'Unsubscribe Link',
                        ConsentDetails: null,
                        RecordedByUserID: null,
                        NewConsentStatus: 'Opted Out',
                    },
                ],
            },
            {
                name: 'undated wide Opted Out falling back to __mj_UpdatedAt = t2',
                incomingStatus: 'Opted In',
                incomingAt: t1,
                widerRow: { ID: WIDER_CONSENT_ID, ConsentStatus: 'Opted Out', __mj_UpdatedAt: t2 },
                widerOptOutHistory: [],
            },
        ];

        for (const tc of cases) {
            const reqProvider = makeFakeDbProvider();
            runViewSpy.mockImplementation(async (params: { EntityName: string }) => {
                if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
                    return { Success: true, Results: [tc.widerRow] };
                }
                if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                    return { Success: true, Results: tc.widerOptOutHistory };
                }
                return { Success: true, Results: [] };
            });

            const { entity, history } = makeConsentServer(reqProvider, {
                IsSaved: false,
                ConsentPurposeID: PURPOSE_MKT,
                RequestingOrganizationID: ORG_A,
                ConsentStatus: tc.incomingStatus,
            });
            history.Items.push({
                IsSaved: false,
                NewConsentStatus: tc.incomingStatus,
                ConsentStatusAt: tc.incomingAt,
                ConsentSource: 'Web Form',
                ConsentDetails: null,
                RecordedByUserID: STAFF_USER.ID,
            });

            const ok = await entity.Save();
            expect(ok, tc.name).toBe(true);
            expect(entity.ConsentStatus, tc.name).toBe('Opted Out');
            expect(history.Items, tc.name).toHaveLength(2);
            expect(history.Items[0].NewConsentStatus, tc.name).toBe(tc.incomingStatus);
            expect(history.Items[1].NewConsentStatus, tc.name).toBe('Opted Out');
        }
    });
});

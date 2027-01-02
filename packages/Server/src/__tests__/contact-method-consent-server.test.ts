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
const OWNER_ROLE_ID = '88888888-8888-4888-8888-888888888888';
const STAFF_USER = {
    ID: '99999999-9999-4999-8999-999999999999',
    Name: 'Staff User',
    Email: 'staff@example.test',
    Type: 'Owner',
    UserRoles: [{ UserID: '99999999-9999-4999-8999-999999999999', RoleID: OWNER_ROLE_ID, Role: 'Administrator' }],
} as unknown as UserInfo;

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

    it('retry after Path A cascade failure leaves entity dirty and unsaved so retry succeeds on first super.Save', async () => {
        const reqProvider = makeFakeDbProvider();
        let shouldFailCascade = true;
        baseSaveSpy.mockImplementation(async function (this: ContactMethodConsentEntityServer) {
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
        // Cascade ran before super.Save(), so super.Save() never ran on the failed attempt and entity stays dirty
        expect(baseSaveSpy).toHaveBeenCalledTimes(0);
        expect(entity.ConsentStatusChanged).toBe(true);

        shouldFailCascade = false;
        const retry = await entity.Save();
        expect(retry).toBe(true);
        expect(baseSaveSpy).toHaveBeenCalledTimes(1);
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

// =============================================================================
// Real-BaseEntity + Real-RelatedRecordCollection + Transactional Store Suite
// Drives real ContactPreferenceEngine.SetConsent AND real ContactMethodConsentEntityServer
// (Path A and Path B) through MJ's real BaseEntity.Save(), NewRecord(), EntityField,
// and RelatedRecordCollection (History) with snapshot-rollback transactions.
// =============================================================================

import { randomUUID } from 'node:crypto';
import {
    CompositeKey,
    EntityInfo,
    type EntitySaveOptions,
    type IEntityDataProvider,
    type IRunViewProvider,
    type RunViewParams,
    type RunViewResult,
} from '@memberjunction/core';
import {
    ContactPreferenceEngine,
    ShouldSkipConsentReconcile,
    mjBizAppsCommonContactMethodConsentHistoryEntity,
} from '@mj-biz-apps/common-entities';

interface StoredConsentRow {
    ID: string;
    ContactMethodID: string;
    ConsentPurposeID: string | null;
    RequestingOrganizationID: string | null;
    ConsentStatus: ContactConsentStatus;
    __mj_CreatedAt: Date;
    __mj_UpdatedAt: Date;
}

interface StoredHistoryRow {
    ID: string;
    ContactMethodConsentID: string;
    NewConsentStatus: ContactConsentStatus;
    ConsentStatusAt: Date;
    ConsentSource: string;
    RecordedByUserID: string | null;
    ConsentDetails: string | null;
    __mj_CreatedAt: Date;
    __mj_UpdatedAt: Date;
}

function buildRealEntityInfos(): {
    consentInfo: EntityInfo;
    historyInfo: EntityInfo;
    methodInfo: EntityInfo;
    purposeInfo: EntityInfo;
    contactTypeInfo: EntityInfo;
    baseMsgTypeInfo: EntityInfo;
} {
    const consentEntityId = 'e1111111-1111-4111-8111-111111111111';
    const historyEntityId = 'e2222222-2222-4222-8222-222222222222';
    const methodEntityId = 'e3333333-3333-4333-8333-333333333333';
    const purposeEntityId = 'e4444444-4444-4444-8444-444444444444';

    const makeField = (
        entityId: string,
        seq: number,
        name: string,
        type: string,
        opts: {
            isPrimaryKey?: boolean;
            allowsNull?: boolean;
            defaultValue?: string | null;
            allowUpdateAPI?: boolean;
            values?: string[];
        } = {},
    ) => ({
        ID: randomUUID(),
        EntityID: entityId,
        Sequence: seq,
        Name: name,
        DisplayName: name,
        Type: type,
        AllowsNull: opts.allowsNull ?? false,
        IsPrimaryKey: opts.isPrimaryKey ?? false,
        AutoIncrement: false,
        DefaultValue: opts.defaultValue ?? null,
        AllowUpdateAPI: opts.allowUpdateAPI ?? true,
        IsVirtual: false,
        IsUnique: opts.isPrimaryKey ?? false,
        ValueListType: opts.values ? 'List' : 'None',
        EntityFieldValues: (opts.values ?? []).map((v, i) => ({ Value: v, Sequence: i + 1 })),
    });

    const fullPerms = (entityId: string) => [
        { EntityID: entityId, RoleID: OWNER_ROLE_ID, CanRead: true, CanCreate: true, CanUpdate: true, CanDelete: true },
    ];

    const consentInfo = new EntityInfo({
        ID: consentEntityId,
        Name: 'MJ_BizApps_Common: Contact Method Consents',
        SchemaName: '__mj_BizAppsCommon',
        BaseTable: 'ContactMethodConsent',
        BaseView: 'vwContactMethodConsents',
        IncludeInAPI: true,
        AllowCreateAPI: true,
        AllowUpdateAPI: true,
        AllowDeleteAPI: true,
        Permissions: fullPerms(consentEntityId),
        Fields: [
            makeField(consentEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true, defaultValue: 'newsequentialid()' }),
            makeField(consentEntityId, 2, 'ContactMethodID', 'uniqueidentifier'),
            makeField(consentEntityId, 3, 'ConsentPurposeID', 'uniqueidentifier', { allowsNull: true }),
            makeField(consentEntityId, 4, 'RequestingOrganizationID', 'uniqueidentifier', { allowsNull: true }),
            makeField(consentEntityId, 5, 'ConsentStatus', 'nvarchar', {
                defaultValue: 'Not Specified',
                values: ['Not Specified', 'Opted In', 'Opted Out'],
            }),
            makeField(consentEntityId, 6, '__mj_CreatedAt', 'datetimeoffset', { allowUpdateAPI: false, allowsNull: true }),
            makeField(consentEntityId, 7, '__mj_UpdatedAt', 'datetimeoffset', { allowUpdateAPI: false, allowsNull: true }),
        ],
    });

    const historyInfo = new EntityInfo({
        ID: historyEntityId,
        Name: 'MJ_BizApps_Common: Contact Method Consent Histories',
        SchemaName: '__mj_BizAppsCommon',
        BaseTable: 'ContactMethodConsentHistory',
        BaseView: 'vwContactMethodConsentHistories',
        IncludeInAPI: true,
        AllowCreateAPI: true,
        AllowUpdateAPI: true,
        AllowDeleteAPI: true,
        Permissions: fullPerms(historyEntityId),
        Fields: [
            makeField(historyEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true, defaultValue: 'newsequentialid()' }),
            makeField(historyEntityId, 2, 'ContactMethodConsentID', 'uniqueidentifier'),
            makeField(historyEntityId, 3, 'NewConsentStatus', 'nvarchar', {
                values: ['Not Specified', 'Opted In', 'Opted Out'],
            }),
            makeField(historyEntityId, 4, 'ConsentStatusAt', 'datetimeoffset'),
            makeField(historyEntityId, 5, 'ConsentSource', 'nvarchar', {
                defaultValue: 'Staff',
                values: ['Import', 'Other', 'Staff', 'Unsubscribe Link', 'Web Form'],
            }),
            makeField(historyEntityId, 6, 'RecordedByUserID', 'uniqueidentifier', { allowsNull: true }),
            makeField(historyEntityId, 7, 'ConsentDetails', 'nvarchar', { allowsNull: true }),
            makeField(historyEntityId, 8, '__mj_CreatedAt', 'datetimeoffset', { allowUpdateAPI: false, allowsNull: true }),
            makeField(historyEntityId, 9, '__mj_UpdatedAt', 'datetimeoffset', { allowUpdateAPI: false, allowsNull: true }),
        ],
    });

    const methodInfo = new EntityInfo({
        ID: methodEntityId,
        Name: 'MJ_BizApps_Common: Contact Methods',
        SchemaName: '__mj_BizAppsCommon',
        BaseTable: 'ContactMethod',
        BaseView: 'vwContactMethods',
        IncludeInAPI: true,
        Permissions: fullPerms(methodEntityId),
        Fields: [makeField(methodEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true })],
    });

    const purposeInfo = new EntityInfo({
        ID: purposeEntityId,
        Name: 'MJ_BizApps_Common: Consent Purposes',
        SchemaName: '__mj_BizAppsCommon',
        BaseTable: 'ConsentPurpose',
        BaseView: 'vwConsentPurposes',
        IncludeInAPI: true,
        Permissions: fullPerms(purposeEntityId),
        Fields: [
            makeField(purposeEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true }),
            makeField(purposeEntityId, 2, 'Name', 'nvarchar'),
        ],
    });

    const contactTypeEntityId = 'e5555555-5555-4555-8555-555555555555';
    const contactTypeInfo = new EntityInfo({
        ID: contactTypeEntityId,
        Name: 'MJ_BizApps_Common: Contact Types',
        SchemaName: '__mj_BizAppsCommon',
        BaseTable: 'ContactType',
        BaseView: 'vwContactTypes',
        IncludeInAPI: true,
        Permissions: fullPerms(contactTypeEntityId),
        Fields: [
            makeField(contactTypeEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true }),
            makeField(contactTypeEntityId, 2, 'Name', 'nvarchar'),
        ],
    });

    const baseMsgTypeEntityId = 'e6666666-6666-4666-8666-666666666666';
    const baseMsgTypeInfo = new EntityInfo({
        ID: baseMsgTypeEntityId,
        Name: 'MJ: Communication Base Message Types',
        SchemaName: '__mj',
        BaseTable: 'CommunicationBaseMessageType',
        BaseView: 'vwCommunicationBaseMessageTypes',
        IncludeInAPI: true,
        Permissions: fullPerms(baseMsgTypeEntityId),
        Fields: [
            makeField(baseMsgTypeEntityId, 1, 'ID', 'uniqueidentifier', { isPrimaryKey: true }),
            makeField(baseMsgTypeEntityId, 2, 'Type', 'nvarchar'),
        ],
    });

    return { consentInfo, historyInfo, methodInfo, purposeInfo, contactTypeInfo, baseMsgTypeInfo };
}

class RealTransactionalConsentStore {
    public consents: StoredConsentRow[] = [];
    public histories: StoredHistoryRow[] = [];
    public readonly infos = buildRealEntityInfos();
    public failNextCascadeQuery = false;
    public failNextSaveForConsentId: string | null = null;
    public failNextSaveReturnNull = false;
    public failNextSaveThrow = false;
    public deletedHistoryIds: string[] = [];

    private snapshotStack: Array<{ consents: StoredConsentRow[]; histories: StoredHistoryRow[] }> = [];

    private cloneRows() {
        return {
            consents: this.consents.map((r) => ({
                ...r,
                __mj_CreatedAt: new Date(r.__mj_CreatedAt.getTime()),
                __mj_UpdatedAt: new Date(r.__mj_UpdatedAt.getTime()),
            })),
            histories: this.histories.map((h) => ({
                ...h,
                ConsentStatusAt: new Date(h.ConsentStatusAt.getTime()),
                __mj_CreatedAt: new Date(h.__mj_CreatedAt.getTime()),
                __mj_UpdatedAt: new Date(h.__mj_UpdatedAt.getTime()),
            })),
        };
    }

    public createProvider(opts: { shared?: boolean; inAmbientTx?: boolean } = {}): IMetadataProvider & IEntityDataProvider & IRunViewProvider {
        const store = this;
        const entities = [
            store.infos.consentInfo,
            store.infos.historyInfo,
            store.infos.methodInfo,
            store.infos.purposeInfo,
            store.infos.contactTypeInfo,
            store.infos.baseMsgTypeInfo,
        ];

        const makeInstance = (shared: boolean, inAmbientTx: boolean): IMetadataProvider & IEntityDataProvider & IRunViewProvider => {
            const txDepth = { count: inAmbientTx ? 1 : 0 };
            const prov: Record<string, unknown> = {
                Entities: entities,
                PlatformKey: 'sqlserver',
                SupportsEntityTransactions: true,
                get TransactionScopeCacheKey() {
                    return txDepth.count > 0 ? `tx:store:${txDepth.count}` : null;
                },
                EntityByName: (name: string) => entities.find((e) => e.Name === name) ?? null,
                EntityByID: (id: string) => entities.find((e) => e.ID === id) ?? null,
                QuoteSchemaAndView: (s: string, t: string) => `[${s}].[${t}]`,
                QuoteIdentifier: (c: string) => `[${c}]`,
                BuildParameterPlaceholder: (i: number) => `@p${i}`,
                ExecuteSQL: async () => [{ ID: CONTACT_METHOD_ID }],
                BeginEntityTransaction: async () => {
                    store.snapshotStack.push(store.cloneRows());
                    txDepth.count++;
                    return {
                        Commit: async () => {
                            store.snapshotStack.pop();
                            txDepth.count = Math.max(0, txDepth.count - 1);
                        },
                        Rollback: async () => {
                            const snap = store.snapshotStack.pop();
                            if (snap) {
                                store.consents = snap.consents;
                                store.histories = snap.histories;
                            }
                            txDepth.count = Math.max(0, txDepth.count - 1);
                        },
                    };
                },
                GetEntityObject: async (entityName: string, contextUser?: UserInfo) => {
                    const info = entities.find((e) => e.Name === entityName);
                    if (!info) throw new Error(`Unknown entity: ${entityName}`);
                    if (entityName === 'MJ_BizApps_Common: Contact Method Consents') {
                        const obj = new ContactMethodConsentEntityServer(info, prov as unknown as IEntityDataProvider);
                        obj.ContextCurrentUser = contextUser ?? STAFF_USER;
                        return obj;
                    }
                    if (entityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                        const obj = new mjBizAppsCommonContactMethodConsentHistoryEntity(info, prov as unknown as IEntityDataProvider);
                        obj.ContextCurrentUser = contextUser ?? STAFF_USER;
                        return obj;
                    }
                    throw new Error(`Unsupported entity in store: ${entityName}`);
                },
                Load: async (entity: BaseEntity, compositeKey: CompositeKey) => {
                    const id = String(compositeKey.GetValueByFieldName('ID') ?? '').toLowerCase();
                    if (entity.EntityInfo.Name === 'MJ_BizApps_Common: Contact Method Consents') {
                        const row = store.consents.find((r) => r.ID.toLowerCase() === id);
                        return row ? { ...row } : null;
                    }
                    if (entity.EntityInfo.Name === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                        const row = store.histories.find((h) => h.ID.toLowerCase() === id);
                        return row ? { ...row } : null;
                    }
                    return null;
                },
                Save: async (entity: BaseEntity, _user: UserInfo, _options: EntitySaveOptions) => {
                    if (entity.EntityInfo.Name === 'MJ_BizApps_Common: Contact Method Consents') {
                        if (store.failNextSaveThrow) {
                            store.failNextSaveThrow = false;
                            throw new Error('simulated DB write error');
                        }
                        if (store.failNextSaveReturnNull) {
                            store.failNextSaveReturnNull = false;
                            return null;
                        }
                        const id = (entity.Get('ID') as string | null) || randomUUID();
                        if (store.failNextSaveForConsentId && store.failNextSaveForConsentId.toLowerCase() === id.toLowerCase()) {
                            store.failNextSaveForConsentId = null;
                            return null;
                        }
                        const now = new Date();
                        const row: StoredConsentRow = {
                            ID: id,
                            ContactMethodID: entity.Get('ContactMethodID') as string,
                            ConsentPurposeID: (entity.Get('ConsentPurposeID') as string | null) ?? null,
                            RequestingOrganizationID: (entity.Get('RequestingOrganizationID') as string | null) ?? null,
                            ConsentStatus: entity.Get('ConsentStatus') as ContactConsentStatus,
                            __mj_CreatedAt: (entity.Get('__mj_CreatedAt') as Date | null) ?? now,
                            __mj_UpdatedAt: now,
                        };
                        const idx = store.consents.findIndex((r) => r.ID.toLowerCase() === id.toLowerCase());
                        if (idx >= 0) {
                            store.consents[idx] = row;
                        } else {
                            // Unique scope check
                            const dup = store.consents.find(
                                (r) =>
                                    r.ContactMethodID.toLowerCase() === row.ContactMethodID.toLowerCase() &&
                                    (r.ConsentPurposeID?.toLowerCase() ?? null) === (row.ConsentPurposeID?.toLowerCase() ?? null) &&
                                    (r.RequestingOrganizationID?.toLowerCase() ?? null) === (row.RequestingOrganizationID?.toLowerCase() ?? null),
                            );
                            if (dup) {
                                throw new Error('Violation of UNIQUE KEY constraint UQ_ContactMethodConsent_Method_Purpose_Organization (2627)');
                            }
                            store.consents.push(row);
                        }
                        return { ...row };
                    }
                    if (entity.EntityInfo.Name === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                        const id = (entity.Get('ID') as string | null) || randomUUID();
                        const now = new Date();
                        const row: StoredHistoryRow = {
                            ID: id,
                            ContactMethodConsentID: entity.Get('ContactMethodConsentID') as string,
                            NewConsentStatus: entity.Get('NewConsentStatus') as ContactConsentStatus,
                            ConsentStatusAt: entity.Get('ConsentStatusAt') as Date,
                            ConsentSource: (entity.Get('ConsentSource') as string | null) ?? 'Staff',
                            RecordedByUserID: (entity.Get('RecordedByUserID') as string | null) ?? null,
                            ConsentDetails: (entity.Get('ConsentDetails') as string | null) ?? null,
                            __mj_CreatedAt: now,
                            __mj_UpdatedAt: now,
                        };
                        const idx = store.histories.findIndex((h) => h.ID.toLowerCase() === id.toLowerCase());
                        if (idx >= 0) store.histories[idx] = row;
                        else store.histories.push(row);
                        return { ...row };
                    }
                    return null;
                },
                Delete: async (entity: BaseEntity) => {
                    if (entity.EntityInfo.Name === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                        const id = String(entity.Get('ID') ?? '');
                        store.deletedHistoryIds.push(id);
                        store.histories = store.histories.filter((h) => h.ID.toLowerCase() !== id.toLowerCase());
                        return true;
                    }
                    return true;
                },
                RunView: async (params: RunViewParams): Promise<RunViewResult<Record<string, unknown>>> => {
                    return store.evalRunView(params, prov as unknown as IMetadataProvider & IEntityDataProvider & IRunViewProvider);
                },
                RunViews: async (paramsList: RunViewParams[]) => {
                    const out: RunViewResult<Record<string, unknown>>[] = [];
                    for (const p of paramsList) {
                        out.push(await store.evalRunView(p, prov as unknown as IMetadataProvider & IEntityDataProvider & IRunViewProvider));
                    }
                    return out;
                },
            };
            if (shared) {
                prov['CreateIndependentInstance'] = async () => makeInstance(false, false);
            } else {
                prov['ReleaseIndependentInstance'] = async () => undefined;
            }
            return prov as unknown as IMetadataProvider & IEntityDataProvider & IRunViewProvider;
        };

        return makeInstance(Boolean(opts.shared), Boolean(opts.inAmbientTx));
    }

    private evalScopeClause(row: StoredConsentRow, clause: string): boolean {
        // Parse AND-separated predicates inside one OR branch (supports IS NULL, IS NOT NULL, = 'uuid', <> 'status')
        const parts = clause
            .replace(/^\s*\(+|\)+\s*$/g, '')
            .split(/\s+AND\s+/i)
            .map((p) => p.replace(/^\s*\(+|\)+\s*$/g, '').trim())
            .filter(Boolean);
        for (const p of parts) {
            let m: RegExpMatchArray | null;
            if ((m = p.match(/^ContactMethodID\s*=\s*'([^']+)'$/i))) {
                if (row.ContactMethodID.toLowerCase() !== m[1].toLowerCase()) return false;
            } else if (/^ConsentPurposeID\s+IS\s+NULL$/i.test(p)) {
                if (row.ConsentPurposeID !== null) return false;
            } else if (/^ConsentPurposeID\s+IS\s+NOT\s+NULL$/i.test(p)) {
                if (row.ConsentPurposeID === null) return false;
            } else if ((m = p.match(/^ConsentPurposeID\s*=\s*'([^']+)'$/i))) {
                if ((row.ConsentPurposeID?.toLowerCase() ?? null) !== m[1].toLowerCase()) return false;
            } else if (/^RequestingOrganizationID\s+IS\s+NULL$/i.test(p)) {
                if (row.RequestingOrganizationID !== null) return false;
            } else if (/^RequestingOrganizationID\s+IS\s+NOT\s+NULL$/i.test(p)) {
                if (row.RequestingOrganizationID === null) return false;
            } else if ((m = p.match(/^RequestingOrganizationID\s*=\s*'([^']+)'$/i))) {
                if ((row.RequestingOrganizationID?.toLowerCase() ?? null) !== m[1].toLowerCase()) return false;
            } else if ((m = p.match(/^ConsentStatus\s*<>\s*'([^']+)'$/i))) {
                if (row.ConsentStatus === m[1]) return false;
            } else if ((m = p.match(/^ConsentStatus\s*=\s*'([^']+)'$/i))) {
                if (row.ConsentStatus !== m[1]) return false;
            }
        }
        return true;
    }

    private evalConsentFilter(row: StoredConsentRow, filter: string): boolean {
        if (!filter.trim()) return true;
        // Handle ContactMethodID = '...' AND (branch1 OR branch2 ...) AND ConsentStatus <> '...'
        const cmMatch = filter.match(/ContactMethodID\s*=\s*'([^']+)'/i);
        if (cmMatch && row.ContactMethodID.toLowerCase() !== cmMatch[1].toLowerCase()) {
            return false;
        }
        const neqStatus = filter.match(/ConsentStatus\s*<>\s*'([^']+)'/i);
        if (neqStatus && row.ConsentStatus === neqStatus[1]) {
            return false;
        }
        // Check if there is an OR-grouped scope filter
        const orGroupMatch = filter.match(/AND\s*\(((?:[^()]|\([^()]*\))+OR(?:[^()]|\([^()]*\))+)\)/i);
        if (orGroupMatch) {
            const branches = orGroupMatch[1].split(/\s+OR\s+/i);
            return branches.some((b) => this.evalScopeClause(row, b));
        }
        return this.evalScopeClause(row, filter);
    }

    private async evalRunView(
        params: RunViewParams,
        provider: IMetadataProvider & IEntityDataProvider & IRunViewProvider,
    ): Promise<RunViewResult<Record<string, unknown>>> {
        const filter = typeof params.ExtraFilter === 'string' ? params.ExtraFilter : '';
        if (params.EntityName === 'MJ_BizApps_Common: Consent Purposes') {
            return {
                Success: true,
                Results: [{ ID: PURPOSE_MKT, Name: 'Marketing', IsActive: true }],
            } as unknown as RunViewResult<Record<string, unknown>>;
        }
        if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consents') {
            if (this.failNextCascadeQuery && filter.includes("ConsentStatus <> 'Opted Out'")) {
                this.failNextCascadeQuery = false;
                return { Success: false, ErrorMessage: 'simulated cascade query error', Results: [] } as unknown as RunViewResult<Record<string, unknown>>;
            }
            const matched = this.consents.filter((r) => this.evalConsentFilter(r, filter));
            if (params.ResultType === 'entity_object') {
                const objs: ContactMethodConsentEntityServer[] = [];
                for (const r of matched) {
                    const obj = new ContactMethodConsentEntityServer(this.infos.consentInfo, provider);
                    obj.ContextCurrentUser = STAFF_USER;
                    await obj.LoadFromData(r as unknown as Record<string, unknown>);
                    objs.push(obj);
                }
                return { Success: true, Results: objs } as unknown as RunViewResult<Record<string, unknown>>;
            }
            return { Success: true, Results: matched.map((r) => ({ ...r })) } as unknown as RunViewResult<Record<string, unknown>>;
        }
        if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
            let matched = [...this.histories];
            const eqId = filter.match(/ContactMethodConsentID\s*=\s*'([^']+)'/i);
            const inIds = filter.match(/ContactMethodConsentID\s+IN\s*\(([^)]+)\)/i);
            if (eqId) {
                matched = matched.filter((h) => h.ContactMethodConsentID.toLowerCase() === eqId[1].toLowerCase());
            } else if (inIds) {
                const ids = new Set(
                    Array.from(inIds[1].matchAll(/'([^']+)'/g)).map((m) => m[1].toLowerCase()),
                );
                matched = matched.filter((h) => ids.has(h.ContactMethodConsentID.toLowerCase()));
            }
            const statusEq = filter.match(/NewConsentStatus\s*=\s*'([^']+)'/i);
            if (statusEq) {
                matched = matched.filter((h) => h.NewConsentStatus === statusEq[1]);
            }
            if (typeof params.OrderBy === 'string' && /DESC/i.test(params.OrderBy)) {
                matched.sort((a, b) => b.ConsentStatusAt.getTime() - a.ConsentStatusAt.getTime());
            }
            if (params.ResultType === 'entity_object') {
                const objs: mjBizAppsCommonContactMethodConsentHistoryEntity[] = [];
                for (const h of matched) {
                    const obj = new mjBizAppsCommonContactMethodConsentHistoryEntity(this.infos.historyInfo, provider);
                    obj.ContextCurrentUser = STAFF_USER;
                    await obj.LoadFromData(h as unknown as Record<string, unknown>);
                    objs.push(obj);
                }
                return { Success: true, Results: objs } as unknown as RunViewResult<Record<string, unknown>>;
            }
            return { Success: true, Results: matched.map((h) => ({ ...h })) } as unknown as RunViewResult<Record<string, unknown>>;
        }
        return { Success: true, Results: [] } as unknown as RunViewResult<Record<string, unknown>>;
    }
}

interface ArrivalEvent {
    which: 'wide' | 'narrow';
    status: ContactConsentStatus;
    at: Date;
    undated?: boolean;
}

function permutations<T>(arr: readonly T[]): T[][] {
    if (arr.length <= 1) return [[...arr]];
    const out: T[][] = [];
    for (let i = 0; i < arr.length; i++) {
        const rest = [...arr.slice(0, i), ...arr.slice(i + 1)];
        for (const perm of permutations(rest)) {
            out.push([arr[i], ...perm]);
        }
    }
    return out;
}

describe('ContactMethodConsentEntityServer — real BaseEntity + RelatedRecordCollection verification', () => {
    let originalMetadataProvider: IMetadataProvider;
    let originalRunViewProvider: IRunViewProvider;

    beforeEach(() => {
        originalMetadataProvider = Metadata.Provider;
        originalRunViewProvider = RunView.Provider;
    });

    afterEach(() => {
        Metadata.Provider = originalMetadataProvider;
        RunView.Provider = originalRunViewProvider;
        vi.restoreAllMocks();
    });

    it('shared arrival-order matrix: all 5 scope pairs x all arrival orders x SetConsent vs Direct Save Path A vs Path B match with 0 order-dependent sets', async () => {
        const scopePairs: Array<{
            name: string;
            wide: { purpose: string | null; org: string | null };
            narrow: { purpose: string | null; org: string | null };
        }> = [
            { name: '(P, O) under (P, null)', wide: { purpose: PURPOSE_MKT, org: null }, narrow: { purpose: PURPOSE_MKT, org: ORG_A } },
            { name: '(P, O) under (null, O)', wide: { purpose: null, org: ORG_A }, narrow: { purpose: PURPOSE_MKT, org: ORG_A } },
            { name: '(P, O) under (null, null)', wide: { purpose: null, org: null }, narrow: { purpose: PURPOSE_MKT, org: ORG_A } },
            { name: '(P, null) under (null, null)', wide: { purpose: null, org: null }, narrow: { purpose: PURPOSE_MKT, org: null } },
            { name: '(null, O) under (null, null)', wide: { purpose: null, org: null }, narrow: { purpose: null, org: ORG_A } },
        ];

        const t1 = new Date('2026-06-01T10:00:00Z');
        const t2 = new Date('2026-06-02T10:00:00Z');
        const t3 = new Date('2026-06-03T10:00:00Z');

        const eventSets: Array<{ name: string; events: ArrivalEvent[] }> = [
            {
                name: 'narrow In t1, wide Out t2, wide In t3',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t2 },
                    { which: 'wide', status: 'Opted In', at: t3 },
                ],
            },
            {
                name: 'narrow In t1, wide Out t2, wide Not Specified t3',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t2 },
                    { which: 'wide', status: 'Not Specified', at: t3 },
                ],
            },
            {
                name: 'same-timestamp tie: narrow In t1 and wide Out t1',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t1 },
                ],
            },
            {
                name: 'narrow In t1, narrow Not Specified t2, wide Out t3',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'narrow', status: 'Not Specified', at: t2 },
                    { which: 'wide', status: 'Opted Out', at: t3 },
                ],
            },
            {
                name: 'narrow In t1, wide Out t2, narrow In t3 (re-opt-in after wide opt-out)',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t2 },
                    { which: 'narrow', status: 'Opted In', at: t3 },
                ],
            },
            {
                name: 'narrow In t1, wide Out t2',
                events: [
                    { which: 'narrow', status: 'Opted In', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t2 },
                ],
            },
            {
                name: 'narrow Not Specified t1, wide Out t2',
                events: [
                    { which: 'narrow', status: 'Not Specified', at: t1 },
                    { which: 'wide', status: 'Opted Out', at: t2 },
                ],
            },
        ];

        const runSequence = async (
            mode: 'setConsent' | 'directPathA' | 'directPathB',
            pair: (typeof scopePairs)[number],
            seq: ArrivalEvent[],
        ): Promise<{ wide: string | null; narrow: string | null }> => {
            const store = new RealTransactionalConsentStore();
            const provider = store.createProvider({ shared: mode === 'directPathB', inAmbientTx: false });
            if (mode === 'directPathB') {
                Metadata.Provider = provider;
            } else {
                Metadata.Provider = store.createProvider({ shared: true });
            }
            RunView.Provider = provider;

            const engine = ContactPreferenceEngine.Instance;
            await engine.Config(true, STAFF_USER, provider);

            for (const ev of seq) {
                const scope = ev.which === 'wide' ? pair.wide : pair.narrow;
                if (mode === 'setConsent') {
                    const res = await engine.SetConsent(
                        {
                            ContactMethodID: CONTACT_METHOD_ID,
                            Purpose: scope.purpose ? 'Marketing' : null,
                            RequestingOrganizationID: scope.org,
                            Status: ev.status,
                            Source: 'Staff',
                            At: ev.at,
                            Provider: provider,
                        },
                        STAFF_USER,
                    );
                    expect(res.Success, `SetConsent failed (${pair.name} ${ev.which} ${ev.status}): ${res.ErrorMessage}`).toBe(true);
                } else {
                    // Direct save via real ContactMethodConsentEntityServer (existing row if present, else new)
                    const existing = store.consents.find(
                        (r) =>
                            (r.ConsentPurposeID ?? null) === scope.purpose &&
                            (r.RequestingOrganizationID ?? null) === scope.org,
                    );
                    const entity = (await provider.GetEntityObject(
                        'MJ_BizApps_Common: Contact Method Consents',
                        STAFF_USER,
                    )) as ContactMethodConsentEntityServer;
                    if (existing) {
                        expect(await entity.Load(existing.ID)).toBe(true);
                    } else {
                        entity.NewRecord();
                        entity.ContactMethodID = CONTACT_METHOD_ID;
                        entity.ConsentPurposeID = scope.purpose;
                        entity.RequestingOrganizationID = scope.org;
                    }
                    entity.ConsentStatus = ev.status;
                    const hist = await entity.RecordConsentChange('Staff', ev.at, null);
                    hist.NewConsentStatus = ev.status;
                    expect(await entity.Save()).toBe(true);
                }
            }

            const wideRow = store.consents.find(
                (r) => (r.ConsentPurposeID ?? null) === pair.wide.purpose && (r.RequestingOrganizationID ?? null) === pair.wide.org,
            );
            const narrowRow = store.consents.find(
                (r) => (r.ConsentPurposeID ?? null) === pair.narrow.purpose && (r.RequestingOrganizationID ?? null) === pair.narrow.org,
            );
            return {
                wide: wideRow?.ConsentStatus ?? null,
                narrow: narrowRow?.ConsentStatus ?? null,
            };
        };

        for (const pair of scopePairs) {
            for (const set of eventSets) {
                const orders = permutations(set.events);
                let baseline: { wide: string | null; narrow: string | null } | null = null;
                for (const mode of ['setConsent', 'directPathA', 'directPathB'] as const) {
                    for (let idx = 0; idx < orders.length; idx++) {
                        const ans = await runSequence(mode, pair, orders[idx]);
                        if (!baseline) {
                            baseline = ans;
                        } else {
                            expect(ans, `${pair.name} | ${set.name} | ${mode} | perm#${idx}`).toEqual(baseline);
                        }
                    }
                }
            }

            // Also verify undated wide Opted Out (__mj_UpdatedAt = t2) + narrow In at t1 across all 3 paths
            for (const mode of ['setConsent', 'directPathA', 'directPathB'] as const) {
                const store = new RealTransactionalConsentStore();
                store.consents.push({
                    ID: randomUUID(),
                    ContactMethodID: CONTACT_METHOD_ID,
                    ConsentPurposeID: pair.wide.purpose,
                    RequestingOrganizationID: pair.wide.org,
                    ConsentStatus: 'Opted Out',
                    __mj_CreatedAt: t2,
                    __mj_UpdatedAt: t2,
                });
                const provider = store.createProvider({ shared: mode === 'directPathB', inAmbientTx: false });
                if (mode === 'directPathB') {
                    Metadata.Provider = provider;
                } else {
                    Metadata.Provider = store.createProvider({ shared: true });
                }
                RunView.Provider = provider;
                const engine = ContactPreferenceEngine.Instance;
                await engine.Config(true, STAFF_USER, provider);

                if (mode === 'setConsent') {
                    const res = await engine.SetConsent(
                        {
                            ContactMethodID: CONTACT_METHOD_ID,
                            Purpose: pair.narrow.purpose ? 'Marketing' : null,
                            RequestingOrganizationID: pair.narrow.org,
                            Status: 'Opted In',
                            Source: 'Staff',
                            At: t1,
                            Provider: provider,
                        },
                        STAFF_USER,
                    );
                    expect(res.Success, `SetConsent failed (${pair.name} undated): ${res.ErrorMessage}`).toBe(true);
                } else {
                    const entity = (await provider.GetEntityObject(
                        'MJ_BizApps_Common: Contact Method Consents',
                        STAFF_USER,
                    )) as ContactMethodConsentEntityServer;
                    entity.NewRecord();
                    entity.ContactMethodID = CONTACT_METHOD_ID;
                    entity.ConsentPurposeID = pair.narrow.purpose;
                    entity.RequestingOrganizationID = pair.narrow.org;
                    entity.ConsentStatus = 'Opted In';
                    const hist = await entity.RecordConsentChange('Staff', t1, null);
                    hist.NewConsentStatus = 'Opted In';
                    expect(await entity.Save()).toBe(true);
                }

                const narrowRow = store.consents.find(
                    (r) =>
                        (r.ConsentPurposeID ?? null) === pair.narrow.purpose &&
                        (r.RequestingOrganizationID ?? null) === pair.narrow.org,
                );
                expect(narrowRow?.ConsentStatus, `${pair.name} | undated wide Opted Out | ${mode}`).toBe('Opted Out');
            }
        }
    });

    it('Path A retry with real BaseEntity + RelatedRecordCollection succeeds across all 4 cases (new/existing x with/without queued history) without duplicate cascade history or queued DELETEs', async () => {
        const cases: Array<{ name: string; isNew: boolean; withQueuedHistory: boolean }> = [
            { name: 'new row without queued history', isNew: true, withQueuedHistory: false },
            { name: 'new row with queued history', isNew: true, withQueuedHistory: true },
            { name: 'existing row without queued history', isNew: false, withQueuedHistory: false },
            { name: 'existing row with queued history', isNew: false, withQueuedHistory: true },
        ];

        for (const tc of cases) {
            const store = new RealTransactionalConsentStore();
            const narrowId = randomUUID();
            const t1 = new Date('2026-07-01T10:00:00Z');
            const t2 = new Date('2026-07-02T10:00:00Z');

            // Seed narrower (Marketing, null) = Opted In at t1
            store.consents.push({
                ID: narrowId,
                ContactMethodID: CONTACT_METHOD_ID,
                ConsentPurposeID: PURPOSE_MKT,
                RequestingOrganizationID: null,
                ConsentStatus: 'Opted In',
                __mj_CreatedAt: t1,
                __mj_UpdatedAt: t1,
            });
            store.histories.push({
                ID: randomUUID(),
                ContactMethodConsentID: narrowId,
                NewConsentStatus: 'Opted In',
                ConsentStatusAt: t1,
                ConsentSource: 'Staff',
                RecordedByUserID: STAFF_USER.ID,
                ConsentDetails: null,
                __mj_CreatedAt: t1,
                __mj_UpdatedAt: t1,
            });

            let existingWideId: string | null = null;
            if (!tc.isNew) {
                existingWideId = randomUUID();
                store.consents.push({
                    ID: existingWideId,
                    ContactMethodID: CONTACT_METHOD_ID,
                    ConsentPurposeID: null,
                    RequestingOrganizationID: null,
                    ConsentStatus: 'Opted In',
                    __mj_CreatedAt: t1,
                    __mj_UpdatedAt: t1,
                });
                store.histories.push({
                    ID: randomUUID(),
                    ContactMethodConsentID: existingWideId,
                    NewConsentStatus: 'Opted In',
                    ConsentStatusAt: t1,
                    ConsentSource: 'Staff',
                    RecordedByUserID: STAFF_USER.ID,
                    ConsentDetails: null,
                    __mj_CreatedAt: t1,
                    __mj_UpdatedAt: t1,
                });
            }

            const provider = store.createProvider({ shared: false });
            const entity = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;

            if (tc.isNew) {
                entity.NewRecord();
                entity.ContactMethodID = CONTACT_METHOD_ID;
                entity.ConsentPurposeID = null;
                entity.RequestingOrganizationID = null;
            } else {
                expect(await entity.Load(existingWideId!)).toBe(true);
            }
            entity.ConsentStatus = 'Opted Out';
            if (tc.withQueuedHistory) {
                const h = await entity.RecordConsentChange('Staff', t2, 'explicit');
                h.NewConsentStatus = 'Opted Out';
            }

            // Fail the cascade on attempt 1
            store.failNextCascadeQuery = true;
            const first = await entity.Save();
            expect(first, `${tc.name}: first Save must fail`).toBe(false);
            expect(entity.History.Removed, `${tc.name}: must NEVER queue a DELETE on rolled-back history`).toHaveLength(0);
            expect(store.deletedHistoryIds, `${tc.name}: must delete 0 history rows`).toHaveLength(0);
            expect(entity.ContactMethodID, `${tc.name}: ContactMethodID must remain intact`).toBe(CONTACT_METHOD_ID);

            // Retry Save() on the same entity instance — must persist cleanly with NO duplicate cascade history
            const retry = await entity.Save();
            expect(retry, `${tc.name}: retry Save failed: ${entity.LatestResult?.CompleteMessage}`).toBe(true);
            expect(entity.IsSaved, tc.name).toBe(true);
            expect(store.deletedHistoryIds, `${tc.name}: still 0 deleted history rows after retry`).toHaveLength(0);

            const wideRow = store.consents.find((r) => r.ConsentPurposeID === null && r.RequestingOrganizationID === null);
            expect(wideRow?.ConsentStatus, tc.name).toBe('Opted Out');
            const narrowRow = store.consents.find((r) => r.ID === narrowId);
            expect(narrowRow?.ConsentStatus, tc.name).toBe('Opted Out');
            const narrowOptOutHist = store.histories.filter(
                (h) => h.ContactMethodConsentID === narrowId && h.NewConsentStatus === 'Opted Out',
            );
            expect(narrowOptOutHist, `${tc.name}: must add cascade history row exactly ONCE`).toHaveLength(1);
        }
    });

    it('Path A rolls back cascades and preserves LatestResult verbatim when super.Save() returns false', async () => {
        const store = new RealTransactionalConsentStore();
        const narrowId = randomUUID();
        const t1 = new Date('2026-07-01T10:00:00Z');
        store.consents.push({
            ID: narrowId,
            ContactMethodID: CONTACT_METHOD_ID,
            ConsentPurposeID: PURPOSE_MKT,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted In',
            __mj_CreatedAt: t1,
            __mj_UpdatedAt: t1,
        });
        store.histories.push({
            ID: randomUUID(),
            ContactMethodConsentID: narrowId,
            NewConsentStatus: 'Opted In',
            ConsentStatusAt: t1,
            ConsentSource: 'Staff',
            RecordedByUserID: STAFF_USER.ID,
            ConsentDetails: null,
            __mj_CreatedAt: t1,
            __mj_UpdatedAt: t1,
        });

        const provider = store.createProvider({ shared: false });
        const entity = (await provider.GetEntityObject(
            'MJ_BizApps_Common: Contact Method Consents',
            STAFF_USER,
        )) as ContactMethodConsentEntityServer;
        entity.NewRecord();
        entity.ContactMethodID = CONTACT_METHOD_ID;
        entity.ConsentPurposeID = null;
        entity.RequestingOrganizationID = null;
        entity.ConsentStatus = 'Opted Out';

        // Cause super.Save() (provider.Save) to fail ONLY for the parent row after cascade runs
        store.failNextSaveForConsentId = entity.ID;
        const ok = await entity.Save();
        expect(ok).toBe(false);
        // Cascade was rolled back atomically
        const narrowAfterFail = store.consents.find((r) => r.ID === narrowId);
        expect(narrowAfterFail?.ConsentStatus).toBe('Opted In');
        expect(store.histories.filter((h) => h.ContactMethodConsentID === narrowId)).toHaveLength(1);
        // LatestResult was preserved from super.Save() (not overwritten by RefuseSave('Consent reconciliation failed...'))
        expect(entity.LatestResult?.CompleteMessage ?? '').not.toContain('Consent reconciliation failed');

        // Retrying succeeds and cascades once
        const retry = await entity.Save();
        expect(retry).toBe(true);
        expect(store.consents.find((r) => r.ID === narrowId)?.ConsentStatus).toBe('Opted Out');
        expect(store.histories.filter((h) => h.ContactMethodConsentID === narrowId && h.NewConsentStatus === 'Opted Out')).toHaveLength(1);
    });

    it('multiple queued history rows use the newest row (cascading on Opted Out) and refuse when queued history disagrees with ConsentStatus', async () => {
        const store = new RealTransactionalConsentStore();
        const narrowId = randomUUID();
        const t0 = new Date('2026-08-01T10:00:00Z');
        const t1 = new Date('2026-08-01T10:01:00Z');
        const t2 = new Date('2026-08-01T10:02:00Z');
        store.consents.push({
            ID: narrowId,
            ContactMethodID: CONTACT_METHOD_ID,
            ConsentPurposeID: PURPOSE_MKT,
            RequestingOrganizationID: null,
            ConsentStatus: 'Opted In',
            __mj_CreatedAt: t0,
            __mj_UpdatedAt: t0,
        });
        store.histories.push({
            ID: randomUUID(),
            ContactMethodConsentID: narrowId,
            NewConsentStatus: 'Opted In',
            ConsentStatusAt: t0,
            ConsentSource: 'Staff',
            RecordedByUserID: STAFF_USER.ID,
            ConsentDetails: null,
            __mj_CreatedAt: t0,
            __mj_UpdatedAt: t0,
        });

        const provider = store.createProvider({ shared: false });
        const entity = (await provider.GetEntityObject(
            'MJ_BizApps_Common: Contact Method Consents',
            STAFF_USER,
        )) as ContactMethodConsentEntityServer;
        entity.NewRecord();
        entity.ContactMethodID = CONTACT_METHOD_ID;
        entity.ConsentPurposeID = null;
        entity.RequestingOrganizationID = null;
        // Simulate edit-twice with queued history rows: In@t1, then Out@t2
        entity.ConsentStatus = 'Opted In';
        const h1 = await entity.RecordConsentChange('Staff', t1, null);
        h1.NewConsentStatus = 'Opted In';
        entity.ConsentStatus = 'Opted Out';
        const h2 = await entity.RecordConsentChange('Staff', t2, null);
        h2.NewConsentStatus = 'Opted Out';

        expect(await entity.Save()).toBe(true);
        // Must pick newest queued row (Out@t2) and cascade Marketing to Opted Out!
        expect(store.consents.find((r) => r.ID === narrowId)?.ConsentStatus).toBe('Opted Out');

        // Disagreement case: newest queued history says 'Opted In' while ConsentStatus is dirty 'Opted Out' -> refused
        const badEntity = (await provider.GetEntityObject(
            'MJ_BizApps_Common: Contact Method Consents',
            STAFF_USER,
        )) as ContactMethodConsentEntityServer;
        badEntity.NewRecord();
        badEntity.ContactMethodID = CONTACT_METHOD_ID;
        badEntity.ConsentPurposeID = PURPOSE_MKT;
        badEntity.RequestingOrganizationID = ORG_A;
        badEntity.ConsentStatus = 'Opted In';
        const bh = await badEntity.RecordConsentChange('Staff', t1, null);
        bh.NewConsentStatus = 'Opted In';
        badEntity.ConsentStatus = 'Opted Out'; // disagrees with newest queued row!
        expect(await badEntity.Save()).toBe(false);
        expect(badEntity.LatestResult?.CompleteMessage).toContain('disagrees');
    });

    it('interactive form saves use authoritative monotonic server timestamps (immune to slow/fast browser clocks, edit-twice, and same-millisecond General+Marketing saves)', async () => {
        // 1. Slow browser clock (09:57) while server is at 10:02 and stored General = In at 10:00 -> MUST save Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const t1000 = new Date('2026-09-01T10:00:00Z');
            const t1002 = new Date('2026-09-01T10:02:00Z');
            const generalId = randomUUID();
            store.consents.push({
                ID: generalId,
                ContactMethodID: CONTACT_METHOD_ID,
                ConsentPurposeID: null,
                RequestingOrganizationID: null,
                ConsentStatus: 'Opted In',
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            store.histories.push({
                ID: randomUUID(),
                ContactMethodConsentID: generalId,
                NewConsentStatus: 'Opted In',
                ConsentStatusAt: t1000,
                ConsentSource: 'Staff',
                RecordedByUserID: STAFF_USER.ID,
                ConsentDetails: null,
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });

            vi.spyOn(Date, 'now').mockReturnValue(t1002.getTime());
            const provider = store.createProvider({ shared: false });
            const general = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;
            expect(await general.Load(generalId)).toBe(true);
            // Browser sets ONLY ConsentStatus (no browser timestamp!)
            general.ConsentStatus = 'Opted Out';
            expect(await general.Save()).toBe(true);
            expect(store.consents.find((r) => r.ID === generalId)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }

        // 2. Fast browser clock (10:07) while server is at 10:02, followed by unsubscribe-all at 10:03 -> Marketing MUST end Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const t1002 = new Date('2026-09-02T10:02:00Z');
            const t1003 = new Date('2026-09-02T10:03:00Z');
            vi.spyOn(Date, 'now').mockReturnValue(t1002.getTime());
            const provider = store.createProvider({ shared: false });
            Metadata.Provider = store.createProvider({ shared: true });
            RunView.Provider = provider;

            const mkt = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;
            mkt.NewRecord();
            mkt.ContactMethodID = CONTACT_METHOD_ID;
            mkt.ConsentPurposeID = PURPOSE_MKT;
            mkt.RequestingOrganizationID = null;
            mkt.ConsentStatus = 'Opted In';
            expect(await mkt.Save()).toBe(true);

            // Unsubscribe-all arrives at 10:03 (server time)
            const engine = ContactPreferenceEngine.Instance;
            await engine.Config(true, STAFF_USER, provider);
            const res = await engine.SetConsent(
                {
                    ContactMethodID: CONTACT_METHOD_ID,
                    Purpose: null,
                    RequestingOrganizationID: null,
                    Status: 'Opted Out',
                    Source: 'Unsubscribe Link',
                    At: t1003,
                    Provider: provider,
                },
                STAFF_USER,
            );
            expect(res.Success).toBe(true);
            expect(store.consents.find((r) => r.ConsentPurposeID === PURPOSE_MKT)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }

        // 3. Edit-twice before save (General -> In, then Out) with no browser history rows -> General=Opted Out AND Marketing cascades to Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const t1000 = new Date('2026-09-03T10:00:00Z');
            const t1002 = new Date('2026-09-03T10:02:00Z');
            const mktId = randomUUID();
            store.consents.push({
                ID: mktId,
                ContactMethodID: CONTACT_METHOD_ID,
                ConsentPurposeID: PURPOSE_MKT,
                RequestingOrganizationID: null,
                ConsentStatus: 'Opted In',
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            store.histories.push({
                ID: randomUUID(),
                ContactMethodConsentID: mktId,
                NewConsentStatus: 'Opted In',
                ConsentStatusAt: t1000,
                ConsentSource: 'Staff',
                RecordedByUserID: STAFF_USER.ID,
                ConsentDetails: null,
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            vi.spyOn(Date, 'now').mockReturnValue(t1002.getTime());
            const provider = store.createProvider({ shared: false });
            const general = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;
            general.NewRecord();
            general.ContactMethodID = CONTACT_METHOD_ID;
            general.ConsentPurposeID = null;
            general.RequestingOrganizationID = null;
            general.ConsentStatus = 'Opted In';
            general.ConsentStatus = 'Opted Out';
            expect(await general.Save()).toBe(true);
            expect(store.consents.find((r) => r.ConsentPurposeID === null)?.ConsentStatus).toBe('Opted Out');
            expect(store.consents.find((r) => r.ID === mktId)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }

        // 4. Simultaneous General = Opted Out (saved 1st) + Marketing = Opted In (saved 2nd) in same millisecond -> General=Out, Marketing=In
        {
            const store = new RealTransactionalConsentStore();
            const frozenMs = new Date('2026-09-04T10:02:00.500Z').getTime();
            vi.spyOn(Date, 'now').mockReturnValue(frozenMs);
            const provider = store.createProvider({ shared: false });

            const general = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;
            general.NewRecord();
            general.ContactMethodID = CONTACT_METHOD_ID;
            general.ConsentPurposeID = null;
            general.RequestingOrganizationID = null;
            general.ConsentStatus = 'Opted Out';

            const mkt = (await provider.GetEntityObject(
                'MJ_BizApps_Common: Contact Method Consents',
                STAFF_USER,
            )) as ContactMethodConsentEntityServer;
            mkt.NewRecord();
            mkt.ContactMethodID = CONTACT_METHOD_ID;
            mkt.ConsentPurposeID = PURPOSE_MKT;
            mkt.RequestingOrganizationID = null;
            mkt.ConsentStatus = 'Opted In';

            // Save in collection order: General first, Marketing second, while server Date.now() returns the exact same ms
            expect(await general.Save()).toBe(true);
            expect(await mkt.Save()).toBe(true);
            expect(store.consents.find((r) => r.ConsentPurposeID === null)?.ConsentStatus).toBe('Opted Out');
            expect(store.consents.find((r) => r.ConsentPurposeID === PURPOSE_MKT)?.ConsentStatus).toBe('Opted In');
            vi.restoreAllMocks();
        }
    });

    it('clears the skip-reconcile flag in finally after a failed or throwing Save()', async () => {
        const store = new RealTransactionalConsentStore();
        const provider = store.createProvider({ shared: false });
        Metadata.Provider = store.createProvider({ shared: true });

        let capturedConsent: ContactMethodConsentEntityServer | null = null;
        const origGet = provider.GetEntityObject.bind(provider);
        vi.spyOn(provider, 'GetEntityObject').mockImplementation((async (
            entityName: string,
            arg2?: UserInfo | CompositeKey,
            arg3?: UserInfo,
        ) => {
            const obj =
                arg2 instanceof CompositeKey
                    ? await origGet(entityName, arg2, arg3)
                    : await origGet(entityName, arg2);
            if (entityName === 'MJ_BizApps_Common: Contact Method Consents') {
                capturedConsent = obj as unknown as ContactMethodConsentEntityServer;
            }
            return obj;
        }) as typeof provider.GetEntityObject);

        const engine = ContactPreferenceEngine.Instance;
        await engine.Config(true, STAFF_USER, provider);

        // 1. Save returns false
        store.failNextSaveReturnNull = true;
        const resFalse = await engine.SetConsent(
            {
                ContactMethodID: CONTACT_METHOD_ID,
                Purpose: null,
                RequestingOrganizationID: null,
                Status: 'Opted Out',
                Source: 'Staff',
                At: new Date('2026-09-05T10:00:00Z'),
                Provider: provider,
            },
            STAFF_USER,
        );
        expect(resFalse.Success).toBe(false);
        expect(capturedConsent).not.toBeNull();
        expect(ShouldSkipConsentReconcile(capturedConsent!)).toBe(false);

        // 2. Save throws
        capturedConsent = null;
        store.failNextSaveThrow = true;
        const resThrow = await engine.SetConsent(
            {
                ContactMethodID: CONTACT_METHOD_ID,
                Purpose: null,
                RequestingOrganizationID: null,
                Status: 'Opted Out',
                Source: 'Staff',
                At: new Date('2026-09-05T10:01:00Z'),
                Provider: provider,
            },
            STAFF_USER,
        );
        expect(resThrow.Success).toBe(false);
        expect(capturedConsent).not.toBeNull();
        expect(ShouldSkipConsentReconcile(capturedConsent!)).toBe(false);
    });

    it('generated-form browser ContactMethodConsentEntity.Save() on client provider forwards no browser-clock history so slow/fast browser clocks and edit-twice succeed on server', async () => {
        const infos = buildRealEntityInfos();
        const runClientToServerSave = async (opts: {
            store: RealTransactionalConsentStore;
            serverProvider: IMetadataProvider & IEntityDataProvider & IRunViewProvider;
            browserClockMs: number;
            serverClockMs: number;
            existingId?: string;
            purposeId: string | null;
            orgId: string | null;
            statusEdits: ContactConsentStatus[];
        }): Promise<boolean> => {
            // Simulate GraphQLDataProvider in the browser: PlatformKey='sqlserver', NO BeginEntityTransaction.
            // Its Save() forwards the entity's status and any unsaved History rows the client queued to the server!
            const clientProvider: Record<string, unknown> = {
                Entities: [infos.consentInfo, infos.historyInfo],
                PlatformKey: 'sqlserver',
                EntityByName: (name: string) => (name === infos.consentInfo.Name ? infos.consentInfo : infos.historyInfo),
                GetEntityObject: async (entityName: string, user?: UserInfo) => {
                    const obj = new mjBizAppsCommonContactMethodConsentHistoryEntity(
                        infos.historyInfo,
                        clientProvider as unknown as IEntityDataProvider,
                    );
                    obj.ContextCurrentUser = user ?? STAFF_USER;
                    return obj;
                },
                Load: async (_e: BaseEntity, key: CompositeKey) => {
                    const id = String(key.GetValueByFieldName('ID') ?? '').toLowerCase();
                    const row = opts.store.consents.find((r) => r.ID.toLowerCase() === id);
                    return row ? { ...row } : null;
                },
                Save: async (clientEntity: BaseEntity) => {
                    // Server receives the mutation at serverClockMs (NOT browserClockMs!)
                    vi.spyOn(Date, 'now').mockReturnValue(opts.serverClockMs);
                    const serverEntity = (await opts.serverProvider.GetEntityObject(
                        'MJ_BizApps_Common: Contact Method Consents',
                        STAFF_USER,
                    )) as ContactMethodConsentEntityServer;
                    if (opts.existingId) {
                        expect(await serverEntity.Load(opts.existingId)).toBe(true);
                    } else {
                        serverEntity.NewRecord();
                        serverEntity.ContactMethodID = CONTACT_METHOD_ID;
                        serverEntity.ConsentPurposeID = opts.purposeId;
                        serverEntity.RequestingOrganizationID = opts.orgId;
                    }
                    serverEntity.ConsentStatus = clientEntity.Get('ConsentStatus') as ContactConsentStatus;
                    // Forward EVERY unsaved History row that the client entity queued during clientEntity.Save()!
                    // (Before the IsDatabaseProvider guard, ContactMethodConsentEntity.Save() queued a browser-clock row here.)
                    const clientHist = (clientEntity as ContactMethodConsentEntity).History.Items.filter((h) => !h.IsSaved);
                    for (const ch of clientHist) {
                        const sh = await serverEntity.RecordConsentChange(ch.ConsentSource, ch.ConsentStatusAt, ch.ConsentDetails);
                        sh.NewConsentStatus = ch.NewConsentStatus;
                        sh.RecordedByUserID = ch.RecordedByUserID;
                    }
                    const saved = await serverEntity.Save();
                    if (!saved) return null;
                    return opts.store.consents.find((r) => r.ID.toLowerCase() === serverEntity.ID.toLowerCase()) ?? null;
                },
            };

            vi.spyOn(Date, 'now').mockReturnValue(opts.browserClockMs);
            const clientEntity = new ContactMethodConsentEntity(
                infos.consentInfo,
                clientProvider as unknown as IEntityDataProvider,
            );
            clientEntity.ContextCurrentUser = STAFF_USER;
            if (opts.existingId) {
                expect(await clientEntity.Load(opts.existingId)).toBe(true);
            } else {
                clientEntity.NewRecord();
                clientEntity.ContactMethodID = CONTACT_METHOD_ID;
                clientEntity.ConsentPurposeID = opts.purposeId;
                clientEntity.RequestingOrganizationID = opts.orgId;
            }
            for (const s of opts.statusEdits) {
                clientEntity.ConsentStatus = s;
            }
            const ok = await clientEntity.Save();
            // Client provider must NOT have auto-queued any browser-dated history row
            expect(clientEntity.History.Items.filter((h) => !h.IsSaved)).toHaveLength(0);
            return ok;
        };

        // 1. Slow browser clock (09:57) vs stored 10:00 General=In & server 10:02 -> MUST save Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const t1000 = new Date('2026-10-01T10:00:00Z');
            const generalId = randomUUID();
            store.consents.push({
                ID: generalId,
                ContactMethodID: CONTACT_METHOD_ID,
                ConsentPurposeID: null,
                RequestingOrganizationID: null,
                ConsentStatus: 'Opted In',
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            store.histories.push({
                ID: randomUUID(),
                ContactMethodConsentID: generalId,
                NewConsentStatus: 'Opted In',
                ConsentStatusAt: t1000,
                ConsentSource: 'Staff',
                RecordedByUserID: STAFF_USER.ID,
                ConsentDetails: null,
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            const serverProvider = store.createProvider({ shared: false });
            const ok = await runClientToServerSave({
                store,
                serverProvider,
                browserClockMs: new Date('2026-10-01T09:57:00Z').getTime(),
                serverClockMs: new Date('2026-10-01T10:02:00Z').getTime(),
                existingId: generalId,
                purposeId: null,
                orgId: null,
                statusEdits: ['Opted Out'],
            });
            expect(ok).toBe(true);
            expect(store.consents.find((r) => r.ID === generalId)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }

        // 2. Fast browser clock (10:07) vs server 10:02, followed by unsubscribe-all at 10:03 -> Marketing MUST end Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const serverProvider = store.createProvider({ shared: false });
            Metadata.Provider = store.createProvider({ shared: true });
            RunView.Provider = serverProvider;
            const ok = await runClientToServerSave({
                store,
                serverProvider,
                browserClockMs: new Date('2026-10-02T10:07:00Z').getTime(),
                serverClockMs: new Date('2026-10-02T10:02:00Z').getTime(),
                purposeId: PURPOSE_MKT,
                orgId: null,
                statusEdits: ['Opted In'],
            });
            expect(ok).toBe(true);

            const engine = ContactPreferenceEngine.Instance;
            await engine.Config(true, STAFF_USER, serverProvider);
            const unsub = await engine.SetConsent(
                {
                    ContactMethodID: CONTACT_METHOD_ID,
                    Purpose: null,
                    RequestingOrganizationID: null,
                    Status: 'Opted Out',
                    Source: 'Unsubscribe Link',
                    At: new Date('2026-10-02T10:03:00Z'),
                    Provider: serverProvider,
                },
                STAFF_USER,
            );
            expect(unsub.Success).toBe(true);
            expect(store.consents.find((r) => r.ConsentPurposeID === PURPOSE_MKT)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }

        // 3. Edit twice (In -> Out) on client before Save -> General=Opted Out AND Marketing cascades to Opted Out
        {
            const store = new RealTransactionalConsentStore();
            const t1000 = new Date('2026-10-03T10:00:00Z');
            const mktId = randomUUID();
            store.consents.push({
                ID: mktId,
                ContactMethodID: CONTACT_METHOD_ID,
                ConsentPurposeID: PURPOSE_MKT,
                RequestingOrganizationID: null,
                ConsentStatus: 'Opted In',
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            store.histories.push({
                ID: randomUUID(),
                ContactMethodConsentID: mktId,
                NewConsentStatus: 'Opted In',
                ConsentStatusAt: t1000,
                ConsentSource: 'Staff',
                RecordedByUserID: STAFF_USER.ID,
                ConsentDetails: null,
                __mj_CreatedAt: t1000,
                __mj_UpdatedAt: t1000,
            });
            const serverProvider = store.createProvider({ shared: false });
            const ok = await runClientToServerSave({
                store,
                serverProvider,
                browserClockMs: new Date('2026-10-03T09:57:00Z').getTime(),
                serverClockMs: new Date('2026-10-03T10:02:00Z').getTime(),
                purposeId: null,
                orgId: null,
                statusEdits: ['Opted In', 'Opted Out'],
            });
            expect(ok).toBe(true);
            expect(store.consents.find((r) => r.ConsentPurposeID === null)?.ConsentStatus).toBe('Opted Out');
            expect(store.consents.find((r) => r.ID === mktId)?.ConsentStatus).toBe('Opted Out');
            vi.restoreAllMocks();
        }
    });
});

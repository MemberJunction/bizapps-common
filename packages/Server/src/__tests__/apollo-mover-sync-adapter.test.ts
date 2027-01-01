import { describe, it, expect, vi } from 'vitest';
import {
    EntityInfo,
    UserInfo,
    type EntityTransactionScope,
    type RunViewParams,
    type RunViewResult,
} from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import {
    COMMON_EMAIL_CONTACT_TYPE_ID,
    COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID,
    COMMON_LINKEDIN_CONTACT_TYPE_ID,
    COMMON_MOVER_ENTITIES,
    CommonAmbiguousOrganizationError,
    CommonApolloMoverSyncAdapter,
    NormalizeEmailAddress,
    NormalizeLinkedInProfilePath,
    NormalizeOrganizationDomain,
    type CommonExternalIdentityRecord,
    type CommonExternalIdentityStore,
    type CommonMoverSyncProvider,
    type PersonEmployerMovedEvent,
} from '../custom/apollo-mover-sync-adapter.js';

const USER = new UserInfo(undefined, { ID: '11111111-1111-4111-8111-111111111111', Name: 'Sync Service', Email: 'sync@example.org' });
const PERSON_ID = '22222222-2222-4222-8222-222222222222';
const OTHER_PERSON_ID = '22222222-2222-4222-8222-222222222299';
const ORG_OLD_ID = '33333333-3333-4333-8333-333333333333';
const ORG_NEW_ID = '44444444-4444-4444-8444-444444444444';
const REL_OLD_ID = '55555555-5555-4555-8555-555555555555';
const REL_NEW_ID = '66666666-6666-4666-8666-666666666666';
const BOARD_TYPE_ID = '2FE33D05-5FD0-4076-8EF2-A30A640651B4';
const CM_OLD_EMAIL_ID = '77777777-7777-4777-8777-777777777777';
const CM_NEW_EMAIL_ID = '77777777-7777-4777-8777-777777777778';
const CM_DUP_EMAIL_ID = '77777777-7777-4777-8777-777777777779';
const CM_LINKEDIN_1_ID = '77777777-7777-4777-8777-777777777781';
const CM_LINKEDIN_2_ID = '77777777-7777-4777-8777-777777777782';
const EXT_ROW_ID = '88888888-8888-4888-8888-888888888888';
const JF_EXEC_ID = '7E010001-A101-4B01-8C01-000000000012';
const SL_CLEVEL_ID = '7E020001-A101-4B01-8C01-000000000005';

type FixtureScalar = string | number | boolean | Date | null | undefined;

interface FixtureEntityRecord {
    ID: string;
    FirstName?: string | null;
    LastName?: string | null;
    Title?: string | null;
    Email?: string | null;
    PhotoURL?: string | null;
    Status?: string;
    FromPersonID?: string | null;
    ToOrganizationID?: string | null;
    ToOrganization?: string | null;
    RelationshipTypeID?: string;
    StartDate?: Date | null;
    EndDate?: Date | null;
    JobFunctionID?: string | null;
    JobFunction?: string | null;
    SeniorityLevelID?: string | null;
    SeniorityLevel?: string | null;
    IsTopExecutive?: boolean;
    PersonID?: string | null;
    ContactTypeID?: string;
    Value?: string;
    Label?: string | null;
    IsPrimary?: boolean;
    SourceSystem?: string;
    ExternalID?: string | null;
    MatchStatus?: string;
    LastCheckedAt?: Date | null;
    LastMatchedAt?: Date | null;
    Name?: string | null;
    Website?: string | null;
    Description?: string | null;
    Phone?: string | null;
    LogoURL?: string | null;
}

interface SavedEntityLog {
    EntityName: string;
    ID: string;
    Fields: FixtureEntityRecord;
    IsNew: boolean;
}

function makeFakeEntity(
    entityName: string,
    store: Map<string, FixtureEntityRecord>,
    savedLog: SavedEntityLog[],
    idCounter: { next: number },
    failOnEntityName?: string,
) {
    let record: FixtureEntityRecord = { ID: '' };
    let isNew = false;

    const readField = (field: string): FixtureScalar =>
        (record as unknown as Record<string, FixtureScalar>)[field];
    const writeField = (field: string, value: FixtureScalar): void => {
        (record as unknown as Record<string, FixtureScalar>)[field] = value;
    };

    const facade = {
        NewRecord() {
            isNew = true;
            idCounter.next += 1;
            const hex = idCounter.next.toString(16).padStart(12, '0');
            record = { ID: `99999999-9999-4999-8999-${hex}` };
        },
        async Load(id: string): Promise<boolean> {
            const existing = store.get(NormalizeUUID(id));
            if (!existing) return false;
            isNew = false;
            record = { ...existing };
            return true;
        },
        async InnerLoad(ck: { KeyValuePairs: Array<{ Value: string }> }): Promise<boolean> {
            const id = ck.KeyValuePairs[0]?.Value;
            if (!id) return false;
            return facade.Load(id);
        },
        Get(field: string): FixtureScalar {
            return readField(field);
        },
        Set(field: string, value: FixtureScalar): void {
            writeField(field, value);
        },
        SetMany(values: Record<string, FixtureScalar>): void {
            for (const [k, v] of Object.entries(values)) {
                writeField(k, v);
            }
        },
        LatestResult: { CompleteMessage: '' },
        async Save(): Promise<boolean> {
            if (failOnEntityName && entityName === failOnEntityName) {
                facade.LatestResult = { CompleteMessage: `Simulated failure saving ${entityName}` };
                return false;
            }
            store.set(NormalizeUUID(record.ID), { ...record });
            savedLog.push({ EntityName: entityName, ID: record.ID, Fields: { ...record }, IsNew: isNew });
            return true;
        },
    };

    return new Proxy(facade, {
        get(target, prop: string) {
            if (prop in target) {
                return target[prop as keyof typeof target];
            }
            return readField(prop);
        },
        set(target, prop: string, value: FixtureScalar) {
            if (prop in target) {
                return false;
            }
            writeField(prop, value);
            return true;
        },
    });
}

function buildPersonExternalIdentityEntityInfo(options?: {
    canRead?: boolean;
    canCreate?: boolean;
    canUpdate?: boolean;
    returnNullPermissions?: boolean;
    fieldNames?: string[];
}): EntityInfo {
    const names = options?.fieldNames ?? [
        'ID',
        'PersonID',
        'SourceSystem',
        'ExternalID',
        'MatchStatus',
        'LastCheckedAt',
        'LastMatchedAt',
    ];
    const info = new EntityInfo({
        ID: 'E0000000-0000-4000-8000-000000000282',
        Name: COMMON_MOVER_ENTITIES.PersonExternalIdentity,
        BaseTable: 'PersonExternalIdentity',
        BaseView: 'vwPersonExternalIdentities',
        Fields: names.map((name, idx) => ({
            ID: `F0000000-0000-4000-8000-${String(idx + 1).padStart(12, '0')}`,
            Name: name,
        })),
    });
    info.GetUserPermisions = () => {
        if (options?.returnNullPermissions) {
            return null as unknown as ReturnType<EntityInfo['GetUserPermisions']>;
        }
        return {
            CanRead: options?.canRead ?? true,
            CanCreate: options?.canCreate ?? true,
            CanUpdate: options?.canUpdate ?? true,
            CanDelete: false,
        } as ReturnType<EntityInfo['GetUserPermisions']>;
    };
    return info;
}

interface FakeProviderOptions {
    entities?: Map<string, FixtureEntityRecord>;
    runViewHandler?: (params: RunViewParams) => Promise<RunViewResult>;
    externalIdentityEntityInfo?: EntityInfo | null;
    supportsEntityTransactions?: boolean;
    failSaveOnEntityName?: string;
}

function createFakeProvider(options: FakeProviderOptions = {}) {
    const store = options.entities ?? new Map<string, FixtureEntityRecord>();
    const savedLog: SavedEntityLog[] = [];
    const runViewCalls: RunViewParams[] = [];
    const runViewsBatches: RunViewParams[][] = [];
    const txEvents: string[] = [];
    const idCounter = { next: 0 };

    const defaultRunView = async (_params: RunViewParams): Promise<RunViewResult> => ({
        Success: true,
        Results: [],
        UserViewRunID: '',
        RowCount: 0,
        TotalRowCount: 0,
        ExecutionTime: 1,
        ErrorMessage: '',
    });

    const executeSingleView = async (params: RunViewParams): Promise<RunViewResult> => {
        runViewCalls.push(params);
        if (options.runViewHandler) {
            return options.runViewHandler(params);
        }
        return defaultRunView(params);
    };

    const providerBase: Partial<CommonMoverSyncProvider> = {
        SupportsEntityTransactions: options.supportsEntityTransactions ?? true,
        BeginEntityTransaction: async (): Promise<EntityTransactionScope> => {
            txEvents.push('begin');
            const snapshot = new Map<string, FixtureEntityRecord>();
            for (const [k, v] of store.entries()) {
                snapshot.set(k, { ...v });
            }
            let settled = false;
            return {
                IsNested: false,
                Commit: async () => {
                    if (settled) return;
                    settled = true;
                    txEvents.push('commit');
                },
                Rollback: async () => {
                    if (settled) return;
                    settled = true;
                    txEvents.push('rollback');
                    store.clear();
                    for (const [k, v] of snapshot.entries()) {
                        store.set(k, { ...v });
                    }
                },
            };
        },
        EntityByName: (name: string) => {
            if (name === COMMON_MOVER_ENTITIES.PersonExternalIdentity && options.externalIdentityEntityInfo) {
                return options.externalIdentityEntityInfo;
            }
            return undefined;
        },
        GetEntityObject: async <T>(entityName: string): Promise<T> =>
            makeFakeEntity(entityName, store, savedLog, idCounter, options.failSaveOnEntityName) as T,
        RunView: executeSingleView as CommonMoverSyncProvider['RunView'],
        RunViews: (async (paramsList: RunViewParams[]): Promise<RunViewResult[]> => {
            runViewsBatches.push(paramsList);
            const results: RunViewResult[] = [];
            for (const p of paramsList) {
                results.push(await executeSingleView(p));
            }
            return results;
        }) as CommonMoverSyncProvider['RunViews'],
    };

    return {
        provider: providerBase as CommonMoverSyncProvider,
        store,
        savedLog,
        runViewCalls,
        runViewsBatches,
        txEvents,
    };
}

function makeOkResult<T>(rows: T[], totalRowCount?: number): RunViewResult<T> {
    return {
        Success: true,
        Results: rows,
        UserViewRunID: '',
        RowCount: rows.length,
        TotalRowCount: totalRowCount ?? rows.length,
        ExecutionTime: 1,
        ErrorMessage: '',
    };
}

function filterString(params: RunViewParams): string {
    return typeof params.ExtraFilter === 'string' ? params.ExtraFilter : '';
}

describe('CommonApolloMoverSyncAdapter', () => {
    it('normalizes emails, hostname-validated Unicode LinkedIn URLs (H7), and organization domains', () => {
        expect(NormalizeEmailAddress('  CEO@Example.ORG ')).toBe('ceo@example.org');
        expect(NormalizeEmailAddress('not-an-email')).toBeNull();
        expect(NormalizeEmailAddress('user@nodot')).toBeNull();

        expect(NormalizeLinkedInProfilePath('https://example.org/in/jane')).toBeNull();
        expect(NormalizeLinkedInProfilePath('https://www.linkedin.com/in/Jane-Doe/?trk=abc')).toBe('/in/jane-doe');
        expect(NormalizeLinkedInProfilePath('https://linkedin.com/in/jan%C3%A9')).toBe('/in/jané');
        expect(NormalizeLinkedInProfilePath('/in/jané/')).toBe('/in/jané');
        expect(NormalizeLinkedInProfilePath('https://linkedin.com/company/acme')).toBeNull();

        expect(NormalizeOrganizationDomain('https://www.Association-Example.org/about?x=1')).toBe(
            'association-example.org',
        );
    });

    it('requires Provider, ContextUser, and transaction capability unless an explicit TransactionRunner is supplied (H2, M5)', async () => {
        const nonTx = createFakeProvider({ supportsEntityTransactions: false });
        expect(
            () =>
                new CommonApolloMoverSyncAdapter({
                    Provider: nonTx.provider,
                    ContextUser: USER,
                }),
        ).toThrow(/transaction-capable Provider/i);

        const tx = createFakeProvider({
            entities: new Map([[NormalizeUUID(PERSON_ID), { ID: PERSON_ID, FirstName: 'Old', LastName: 'Name' }]]),
            supportsEntityTransactions: true,
        });
        const adapter = new CommonApolloMoverSyncAdapter({ Provider: tx.provider, ContextUser: USER });

        await expect(
            adapter.RunInTransaction(async () => {
                await adapter.UpdatePersonFields(PERSON_ID, { FirstName: 'Updated' });
                throw new Error('simulated downstream failure');
            }),
        ).rejects.toThrow('simulated downstream failure');

        expect(tx.txEvents).toEqual(['begin', 'rollback']);
        expect(tx.store.get(NormalizeUUID(PERSON_ID))?.FirstName).toBe('Old');
    });

    it('enforces ownership, active status, employment type, and org target on EndEmploymentRelationships AND UpdateActiveRelationshipTitle (H5, H9)', async () => {
        const entities = new Map<string, FixtureEntityRecord>([
            [
                NormalizeUUID(REL_OLD_ID),
                {
                    ID: REL_OLD_ID,
                    FromPersonID: PERSON_ID,
                    ToOrganizationID: ORG_OLD_ID,
                    RelationshipTypeID: COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID,
                    Status: 'Active',
                    Title: 'Chief Executive Officer',
                    JobFunctionID: JF_EXEC_ID,
                    SeniorityLevelID: SL_CLEVEL_ID,
                    IsTopExecutive: true,
                    EndDate: null,
                },
            ],
            [
                NormalizeUUID(REL_NEW_ID),
                {
                    ID: REL_NEW_ID,
                    FromPersonID: null,
                    ToOrganizationID: ORG_OLD_ID,
                    RelationshipTypeID: COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID,
                    Status: 'Inactive',
                    Title: 'Orphan',
                    EndDate: null,
                },
            ],
        ]);
        const { provider, savedLog, store } = createFakeProvider({ entities });
        const adapter = new CommonApolloMoverSyncAdapter({ Provider: provider, ContextUser: USER });

        // Rejects UpdateActiveRelationshipTitle without verified ownership (H5)
        expect(await adapter.UpdateActiveRelationshipTitle(REL_OLD_ID, 'New Title')).toBe(false);
        // Rejects wrong expectedPersonID (H5)
        expect(await adapter.UpdateActiveRelationshipTitle(REL_OLD_ID, 'New Title', OTHER_PERSON_ID)).toBe(false);
        expect(savedLog).toHaveLength(0);

        // Accepts UpdateActiveRelationshipTitle with matching expectedPersonID and invalidates derived classification (H9)
        expect(await adapter.UpdateActiveRelationshipTitle(REL_OLD_ID, 'Senior Advisor', PERSON_ID)).toBe(true);
        const updatedRel = store.get(NormalizeUUID(REL_OLD_ID));
        expect(updatedRel?.Title).toBe('Senior Advisor');
        expect(updatedRel?.JobFunctionID).toBeNull();
        expect(updatedRel?.SeniorityLevelID).toBeNull();
        expect(updatedRel?.IsTopExecutive).toBe(false);

        // Respects ShouldPreserveClassification provenance guard when manually maintained (H9)
        if (updatedRel) {
            updatedRel.JobFunctionID = JF_EXEC_ID;
            updatedRel.IsTopExecutive = true;
        }
        const preservingAdapter = new CommonApolloMoverSyncAdapter({
            Provider: provider,
            ContextUser: USER,
            ShouldPreserveClassification: () => true,
        });
        expect(await preservingAdapter.UpdateActiveRelationshipTitle(REL_OLD_ID, 'Managing Principal', PERSON_ID)).toBe(true);
        expect(store.get(NormalizeUUID(REL_OLD_ID))?.JobFunctionID).toBe(JF_EXEC_ID);
        expect(store.get(NormalizeUUID(REL_OLD_ID))?.IsTopExecutive).toBe(true);

        // Batch containing one valid + one invalid (null FromPersonID / Inactive) rejects BEFORE mutating either!
        savedLog.length = 0;
        expect(
            await adapter.EndEmploymentRelationships({
                PersonID: PERSON_ID,
                RelationshipIDs: [REL_OLD_ID, REL_NEW_ID],
                EndDate: new Date('2026-06-01T00:00:00Z'),
            }),
        ).toBe(false);
        expect(savedLog).toHaveLength(0);
        expect(store.get(NormalizeUUID(REL_OLD_ID))?.Status).toBe('Active');

        // Rejects non-employment (Board Member) relationship
        entities.set(NormalizeUUID(REL_NEW_ID), {
            ID: REL_NEW_ID,
            FromPersonID: PERSON_ID,
            ToOrganizationID: ORG_OLD_ID,
            RelationshipTypeID: BOARD_TYPE_ID,
            Status: 'Active',
        });
        expect(
            await adapter.EndEmploymentRelationships({
                PersonID: PERSON_ID,
                RelationshipIDs: [REL_NEW_ID],
                EndDate: new Date('2026-06-01T00:00:00Z'),
            }),
        ).toBe(false);

        // Valid active employment relationship ends cleanly with Status = 'Ended'
        const endDate = new Date('2026-06-01T00:00:00Z');
        expect(
            await adapter.EndEmploymentRelationships({
                PersonID: PERSON_ID,
                RelationshipIDs: [REL_OLD_ID],
                EndDate: endDate,
            }),
        ).toBe(true);
        expect(store.get(NormalizeUUID(REL_OLD_ID))?.Status).toBe('Ended');
        expect(store.get(NormalizeUUID(REL_OLD_ID))?.EndDate).toEqual(endDate);
    });

    it('preserves distinct scalar Person.Email and primary ContactMethods while demoting duplicate primaries on RotatePrimaryEmail (M7)', async () => {
        const entities = new Map<string, FixtureEntityRecord>([
            [NormalizeUUID(PERSON_ID), { ID: PERSON_ID, FirstName: 'Alex', LastName: 'Rivera', Email: 'scalar@legacy.org' }],
            [
                NormalizeUUID(CM_OLD_EMAIL_ID),
                {
                    ID: CM_OLD_EMAIL_ID,
                    PersonID: PERSON_ID,
                    ContactTypeID: COMMON_EMAIL_CONTACT_TYPE_ID,
                    Value: 'alex@old-org.org',
                    Label: 'Work',
                    IsPrimary: true,
                },
            ],
            [
                NormalizeUUID(CM_NEW_EMAIL_ID),
                {
                    ID: CM_NEW_EMAIL_ID,
                    PersonID: PERSON_ID,
                    ContactTypeID: COMMON_EMAIL_CONTACT_TYPE_ID,
                    Value: 'alex@new-org.org',
                    Label: 'Work',
                    IsPrimary: true,
                },
            ],
            [
                NormalizeUUID(CM_DUP_EMAIL_ID),
                {
                    ID: CM_DUP_EMAIL_ID,
                    PersonID: PERSON_ID,
                    ContactTypeID: COMMON_EMAIL_CONTACT_TYPE_ID,
                    Value: 'ALEX@NEW-ORG.ORG',
                    Label: 'Work',
                    IsPrimary: true,
                },
            ],
        ]);

        const { provider, savedLog, store } = createFakeProvider({
            entities,
            runViewHandler: async (params) => {
                if (params.EntityName === COMMON_MOVER_ENTITIES.ContactMethod) {
                    return makeOkResult([
                        entities.get(NormalizeUUID(CM_OLD_EMAIL_ID)),
                        entities.get(NormalizeUUID(CM_NEW_EMAIL_ID)),
                        entities.get(NormalizeUUID(CM_DUP_EMAIL_ID)),
                    ]);
                }
                return makeOkResult([]);
            },
        });

        const adapter = new CommonApolloMoverSyncAdapter({ Provider: provider, ContextUser: USER });
        const ok = await adapter.RotatePrimaryEmail({
            PersonID: PERSON_ID,
            PreviousEmail: 'alex@old-org.org',
            NewEmail: 'alex@new-org.org',
            RecordedAt: new Date('2026-06-01T00:00:00Z'),
        });

        expect(ok).toBe(true);
        expect(store.get(NormalizeUUID(CM_OLD_EMAIL_ID))?.IsPrimary).toBe(false);
        expect(store.get(NormalizeUUID(CM_OLD_EMAIL_ID))?.Label).toBe('Former Work');
        expect(store.get(NormalizeUUID(CM_NEW_EMAIL_ID))?.IsPrimary).toBe(true);
        expect(store.get(NormalizeUUID(CM_DUP_EMAIL_ID))?.IsPrimary).toBe(false);
        const preservedScalar = savedLog.find(
            (s) =>
                s.EntityName === COMMON_MOVER_ENTITIES.ContactMethod &&
                s.IsNew &&
                s.Fields.Value === 'scalar@legacy.org',
        );
        expect(preservedScalar).toBeDefined();
        expect(preservedScalar?.Fields.IsPrimary).toBe(false);
        expect(preservedScalar?.Fields.Label).toBe('Former Work');
        expect(store.get(NormalizeUUID(PERSON_ID))?.Email).toBe('alex@new-org.org');
        expect(savedLog.some((s) => UUIDsEqual(s.ID, CM_OLD_EMAIL_ID))).toBe(true);
    });

    it('reconciles #282 PersonExternalIdentity with fail-closed null permissions (M5), explicit SourceSystemValue (M6), batched queries (M13), and timestamps (H3, H4, M10)', async () => {
        // M5: Null permission result must fail CLOSED (zero external-identity queries!)
        const nullPermProvider = createFakeProvider({
            externalIdentityEntityInfo: buildPersonExternalIdentityEntityInfo({ returnNullPermissions: true }),
        });
        const deniedAdapter = new CommonApolloMoverSyncAdapter({ Provider: nullPermProvider.provider, ContextUser: USER });
        expect(await deniedAdapter.FindByApolloPersonID('apollo-1')).toEqual([]);
        expect(nullPermProvider.runViewCalls).toHaveLength(0);

        // H3, H4, M6, M10, M13: Full #282 schema + explicit SourceSystemValue override
        const entities = new Map<string, FixtureEntityRecord>([
            [NormalizeUUID(PERSON_ID), { ID: PERSON_ID, FirstName: 'Jamie', LastName: 'Patel', Title: 'CEO' }],
            [
                NormalizeUUID(EXT_ROW_ID),
                {
                    ID: EXT_ROW_ID,
                    PersonID: PERSON_ID,
                    SourceSystem: 'SourceB',
                    ExternalID: null,
                    MatchStatus: 'NotFound',
                    LastCheckedAt: new Date('2026-01-01T00:00:00Z'),
                    LastMatchedAt: null,
                },
            ],
        ]);

        const extInfo = buildPersonExternalIdentityEntityInfo();
        const { provider, store, runViewCalls, runViewsBatches } = createFakeProvider({
            entities,
            externalIdentityEntityInfo: extInfo,
            runViewHandler: async (params) => {
                if (params.EntityName === COMMON_MOVER_ENTITIES.PersonExternalIdentity) {
                    const filter = filterString(params);
                    if (filter.includes("ExternalID = 'apollo-taken'")) {
                        return makeOkResult([{ ID: '88888888-8888-4888-8888-888888888899', PersonID: OTHER_PERSON_ID, ExternalID: 'apollo-taken' }]);
                    }
                    if (filter.includes(PERSON_ID)) {
                        return makeOkResult([store.get(NormalizeUUID(EXT_ROW_ID))]);
                    }
                }
                if (params.EntityName === COMMON_MOVER_ENTITIES.Person) {
                    return makeOkResult([store.get(NormalizeUUID(PERSON_ID))]);
                }
                return makeOkResult([]);
            },
        });

        const adapter = new CommonApolloMoverSyncAdapter({
            Provider: provider,
            ContextUser: USER,
            ExternalIdentity: { SourceSystemValue: 'SourceB' },
        });

        // Ownership conflict rejected AND batched in one RunViews call (H4, M13)
        expect(
            await adapter.UpdatePersonFields(PERSON_ID, {
                ApolloPersonID: 'apollo-taken',
                EnrichedAt: new Date('2026-06-01T00:00:00Z'),
            }),
        ).toBe(false);
        expect(runViewsBatches[0]).toHaveLength(2);
        // M6: Explicit SourceSystemValue ('SourceB') used on filter!
        expect(filterString(runViewCalls[0])).toContain("SourceSystem = 'SourceB'");

        // Updates existing NotFound row in place with LastCheckedAt & LastMatchedAt (H3, H4)
        const observedAt = new Date('2026-06-15T12:00:00Z');
        expect(
            await adapter.UpdatePersonFields(PERSON_ID, {
                ApolloPersonID: 'apollo-ceo-99',
                EnrichedAt: observedAt,
            }),
        ).toBe(true);
        const extRow = store.get(NormalizeUUID(EXT_ROW_ID));
        expect(extRow?.ExternalID).toBe('apollo-ceo-99');
        expect(extRow?.MatchStatus).toBe('Matched');
        expect(extRow?.LastCheckedAt).toEqual(observedAt);
        expect(extRow?.LastMatchedAt).toEqual(observedAt);

        // M13: Hydrating person batches Person + ContactMethod + Relationship + PersonExternalIdentity in ONE 4-query RunViews call!
        runViewsBatches.length = 0;
        const loaded = await adapter.LoadPersonByID(PERSON_ID);
        expect(loaded?.ApolloPersonID).toBe('apollo-ceo-99');
        expect(runViewsBatches).toHaveLength(1);
        expect(runViewsBatches[0]).toHaveLength(4);

        // M10: EnrichedAt-only refresh updates LastCheckedAt & LastMatchedAt
        const refreshedAt = new Date('2026-07-01T09:00:00Z');
        expect(await adapter.UpdatePersonFields(PERSON_ID, { EnrichedAt: refreshedAt })).toBe(true);
        expect(store.get(NormalizeUUID(EXT_ROW_ID))?.LastCheckedAt).toEqual(refreshedAt);
        expect(store.get(NormalizeUUID(EXT_ROW_ID))?.LastMatchedAt).toEqual(refreshedAt);
    });

    it('uses keyset pagination beyond 500 rows and fails closed when duplicate boundary rows conceal missing records (H6, M13)', async () => {
        const page1 = Array.from({ length: 500 }, (_, i) => ({
            ID: `00000000-0000-4000-8000-${String(i + 1).padStart(12, '0')}`,
            PersonID: OTHER_PERSON_ID,
            ContactTypeID: COMMON_LINKEDIN_CONTACT_TYPE_ID,
            Value: `https://linkedin.com/in/other-${i}`,
            Label: 'LinkedIn',
            IsPrimary: true,
        }));
        const page2 = [
            {
                ID: '00000000-0000-4000-8000-000000000501',
                PersonID: PERSON_ID,
                ContactTypeID: COMMON_LINKEDIN_CONTACT_TYPE_ID,
                Value: 'https://www.linkedin.com/in/jan%C3%A9',
                Label: 'LinkedIn',
                IsPrimary: true,
            },
        ];

        const { provider, runViewCalls, runViewsBatches } = createFakeProvider({
            runViewHandler: async (params) => {
                const filter = filterString(params);
                if (params.EntityName === COMMON_MOVER_ENTITIES.ContactMethod && filter.includes('/in/')) {
                    return filter.includes("ID > '00000000-0000-4000-8000-000000000500'")
                        ? makeOkResult(page2, 501)
                        : makeOkResult(page1, 501);
                }
                if (params.EntityName === COMMON_MOVER_ENTITIES.Person) {
                    return makeOkResult([
                        { ID: PERSON_ID, FirstName: 'Jané', LastName: 'Smith', Title: 'CEO', Email: 'jane@acme.org', PhotoURL: null },
                    ]);
                }
                return makeOkResult([]);
            },
        });

        const adapter = new CommonApolloMoverSyncAdapter({ Provider: provider, ContextUser: USER });
        const people = await adapter.FindByNormalizedLinkedInURL('https://linkedin.com/in/jané');
        expect(people).toHaveLength(1);
        expect(UUIDsEqual(people[0].PersonID, PERSON_ID)).toBe(true);
        expect(runViewsBatches.length).toBeGreaterThanOrEqual(1);
        expect(runViewCalls.every((c) => c.BypassCache === true && c.CacheLocal === false)).toBe(true);

        // H6: Overlapping duplicate boundary row (page 2 repeats last row of page 1 instead of row 501) MUST throw!
        const dupBoundary = createFakeProvider({
            runViewHandler: async (params) => {
                const filter = filterString(params);
                if (params.EntityName === COMMON_MOVER_ENTITIES.ContactMethod) {
                    return filter.includes('ID > ')
                        ? makeOkResult([page1[499]], 501)
                        : makeOkResult(page1, 501);
                }
                return makeOkResult([]);
            },
        });
        const dupAdapter = new CommonApolloMoverSyncAdapter({ Provider: dupBoundary.provider, ContextUser: USER });
        await expect(dupAdapter.FindByNormalizedLinkedInURL('https://linkedin.com/in/jané')).rejects.toThrow(
            /Non-progressing paginated result/i,
        );
    });

    it('treats organization name fallback with contradictory domain as ambiguous and supports custom AmbiguousOrganizationErrorFactory (M3, M4)', async () => {
        class HostAmbiguousError extends Error {
            public readonly CandidateOrganizationIDs: string[];
            public constructor(msg: string, ids: string[]) {
                super(msg);
                this.CandidateOrganizationIDs = ids;
            }
        }

        const { provider } = createFakeProvider({
            runViewHandler: async (params) => {
                if (params.EntityName === COMMON_MOVER_ENTITIES.Organization) {
                    if (filterString(params).includes('Website')) {
                        return makeOkResult([]);
                    }
                    return makeOkResult([
                        { ID: ORG_OLD_ID, Name: 'National Association', Website: 'https://different-domain.org' },
                    ]);
                }
                return makeOkResult([]);
            },
        });

        const adapter = new CommonApolloMoverSyncAdapter({
            Provider: provider,
            ContextUser: USER,
            AmbiguousOrganizationErrorFactory: (msg, ids) => new HostAmbiguousError(msg, ids),
        });

        await expect(
            adapter.ResolveOrganizationID({
                ApolloOrganizationID: null,
                Name: 'National Association',
                Domain: 'expected-domain.org',
            }),
        ).rejects.toBeInstanceOf(HostAmbiguousError);

        const defaultAdapter = new CommonApolloMoverSyncAdapter({ Provider: provider, ContextUser: USER });
        let defaultThrown: (Error & { CandidateOrganizationIDs?: string[] }) | null = null;
        try {
            await defaultAdapter.ResolveOrganizationID({
                ApolloOrganizationID: null,
                Name: 'National Association',
                Domain: 'expected-domain.org',
            });
        } catch (err) {
            defaultThrown = err as Error & { CandidateOrganizationIDs?: string[] };
        }
        expect(defaultThrown).toBeInstanceOf(Error);
        expect(defaultThrown?.name).toBe('AmbiguousOrganizationError');
        expect(defaultThrown?.CandidateOrganizationIDs).toEqual([ORG_OLD_ID]);
        // Also verify CommonAmbiguousOrganizationError preserves exact shape when instantiated directly
        const fallbackErr = new CommonAmbiguousOrganizationError('ambiguous', [ORG_OLD_ID]);
        expect(fallbackErr.name).toBe('AmbiguousOrganizationError');
        expect(fallbackErr.CandidateOrganizationIDs).toEqual([ORG_OLD_ID]);
    });

    it('keeps partial FK classifications Pending (H8), always verifies relationship ownership even on complete overrides (M11), and runs listeners independently', async () => {
        const rawEvent = {
            PersonID: PERSON_ID,
            PreviousOrganizationID: ORG_OLD_ID,
            PreviousOrganizationName: 'Prior Association',
            NewOrganizationID: ORG_NEW_ID,
            NewOrganizationName: 'New Federation',
            PreviousTitle: 'COO',
            NewTitle: 'Chief Executive Officer',
            PreviousEmail: 'ceo@prior.org',
            NewEmail: 'ceo@newfed.org',
            EmailChanged: true,
            EndedRelationshipIDs: [REL_OLD_ID],
            CreatedRelationshipID: REL_NEW_ID,
            EffectiveDate: new Date('2026-07-01T00:00:00Z'),
            MatchedBy: 'LinkedInURL' as const,
        };

        // H8: JobFunctionID & SeniorityLevelID populated, IsTopExecutive withheld (false default) -> stays Pending with isTopExecutive: null!
        const partialFk = createFakeProvider({
            runViewHandler: async () =>
                makeOkResult([
                    {
                        ID: REL_NEW_ID,
                        FromPersonID: PERSON_ID,
                        ToOrganizationID: ORG_NEW_ID,
                        JobFunctionID: JF_EXEC_ID,
                        JobFunction: 'Executive',
                        SeniorityLevelID: SL_CLEVEL_ID,
                        SeniorityLevel: 'C-Level',
                        IsTopExecutive: false,
                    },
                ]),
        });
        const pendingAdapter = new CommonApolloMoverSyncAdapter({ Provider: partialFk.provider, ContextUser: USER });
        const pendingEvt = await pendingAdapter.BuildEmployerMoveEvent(rawEvent);
        expect(pendingEvt.classificationStatus).toBe('Pending');
        expect(pendingEvt.isTopExecutive).toBeNull();
        expect(pendingEvt.jobFunctionCode).toBe('Executive');

        // M11: Mismatched relationship owner rejects EVEN a complete classification override!
        const mismatchedOwner = createFakeProvider({
            runViewHandler: async () =>
                makeOkResult([
                    {
                        ID: REL_NEW_ID,
                        FromPersonID: OTHER_PERSON_ID,
                        ToOrganizationID: ORG_NEW_ID,
                        JobFunctionID: JF_EXEC_ID,
                        JobFunction: 'Executive',
                        SeniorityLevelID: SL_CLEVEL_ID,
                        SeniorityLevel: 'C-Level',
                        IsTopExecutive: true,
                    },
                ]),
        });
        const mismatchAdapter = new CommonApolloMoverSyncAdapter({ Provider: mismatchedOwner.provider, ContextUser: USER });
        const mismatchEvt = await mismatchAdapter.BuildEmployerMoveEvent(rawEvent, {
            JobFunctionID: JF_EXEC_ID,
            JobFunctionCode: 'Executive',
            SeniorityLevelID: SL_CLEVEL_ID,
            SeniorityLevelCode: 'C-Level',
            IsTopExecutive: true,
        });
        expect(mismatchEvt.classificationStatus).toBe('Pending');
        expect(mismatchEvt.isTopExecutive).toBeNull();
        expect(mismatchEvt.jobFunctionCode).toBeNull();

        // Inline ClassifyRelationship + multiple listeners (first throws, second STILL runs!)
        const receivedBySecond: PersonEmployerMovedEvent[] = [];
        const secondListener = vi.fn((e: PersonEmployerMovedEvent) => {
            receivedBySecond.push(e);
        });
        const hookAdapter = new CommonApolloMoverSyncAdapter({
            Provider: partialFk.provider,
            ContextUser: USER,
            ClassifyRelationship: async () => ({ IsTopExecutive: true }),
            OnPersonEmployerMoved: [
                async () => {
                    throw new Error('listener-1 boom');
                },
                secondListener,
            ],
        });

        const onMove = hookAdapter.CreateOnMoveHook();
        await expect(onMove(rawEvent)).rejects.toThrow(/1 OnPersonEmployerMoved listener\(s\) failed: listener-1 boom/);
        expect(secondListener).toHaveBeenCalledTimes(1);
        expect(receivedBySecond[0].classificationStatus).toBe('Classified');
        expect(receivedBySecond[0].jobFunctionCode).toBe('Executive');
        expect(receivedBySecond[0].isTopExecutive).toBe(true);
    });

    it('surfaces conflicting primary LinkedIn profiles for review (M8) and supports typed ExternalIdentityStore delegate (L2)', async () => {
        const entities = new Map<string, FixtureEntityRecord>([
            [NormalizeUUID(PERSON_ID), { ID: PERSON_ID, FirstName: 'Sam', LastName: 'Lee', Title: 'ED', Email: null }],
            [
                NormalizeUUID(CM_LINKEDIN_1_ID),
                {
                    ID: CM_LINKEDIN_1_ID,
                    PersonID: PERSON_ID,
                    ContactTypeID: COMMON_LINKEDIN_CONTACT_TYPE_ID,
                    Value: 'https://linkedin.com/in/sam-lee-a',
                    Label: 'LinkedIn',
                    IsPrimary: true,
                },
            ],
            [
                NormalizeUUID(CM_LINKEDIN_2_ID),
                {
                    ID: CM_LINKEDIN_2_ID,
                    PersonID: PERSON_ID,
                    ContactTypeID: COMMON_LINKEDIN_CONTACT_TYPE_ID,
                    Value: 'https://linkedin.com/in/sam-lee-b',
                    Label: 'LinkedIn',
                    IsPrimary: true,
                },
            ],
        ]);

        const mockStore: CommonExternalIdentityStore = {
            FindPersonIDsByExternalID: vi.fn(async () => [PERSON_ID]),
            FindRecentMatches: vi.fn(async (): Promise<CommonExternalIdentityRecord[]> => [
                {
                    PersonID: PERSON_ID,
                    ExternalID: 'ext-sam-1',
                    SourceSystem: 'PDL',
                    MatchStatus: 'Matched',
                    LastCheckedAt: new Date('2026-06-01T00:00:00Z'),
                    LastMatchedAt: new Date('2026-06-01T00:00:00Z'),
                },
            ]),
            LoadByPersonIDs: vi.fn(async (): Promise<CommonExternalIdentityRecord[]> => [
                {
                    PersonID: PERSON_ID,
                    ExternalID: 'ext-sam-1',
                    SourceSystem: 'PDL',
                    MatchStatus: 'Matched',
                    LastCheckedAt: new Date('2026-06-01T00:00:00Z'),
                    LastMatchedAt: new Date('2026-06-01T00:00:00Z'),
                },
            ]),
            UpsertMatchedIdentity: vi.fn(async () => true),
            TouchLastMatchedAt: vi.fn(async () => true),
        };

        const { provider, store } = createFakeProvider({
            entities,
            runViewHandler: async (params) => {
                if (params.EntityName === COMMON_MOVER_ENTITIES.ContactMethod) {
                    return makeOkResult([
                        store.get(NormalizeUUID(CM_LINKEDIN_1_ID)),
                        store.get(NormalizeUUID(CM_LINKEDIN_2_ID)),
                    ]);
                }
                if (params.EntityName === COMMON_MOVER_ENTITIES.Person) {
                    return makeOkResult([store.get(NormalizeUUID(PERSON_ID))]);
                }
                return makeOkResult([]);
            },
        });

        const adapter = new CommonApolloMoverSyncAdapter({
            Provider: provider,
            ContextUser: USER,
            ProviderName: 'PDL',
            ExternalIdentityStore: mockStore,
        });

        // M8: Conflicting primary LinkedIn profiles refuse silent overwrite and surface conflicting URL on lookup!
        expect(await adapter.UpdatePersonFields(PERSON_ID, { LinkedInURL: 'https://linkedin.com/in/sam-lee-a' })).toBe(
            false,
        );
        const byLinkedIn = await adapter.FindByNormalizedLinkedInURL('https://linkedin.com/in/sam-lee-a');
        expect(byLinkedIn).toHaveLength(1);
        expect(byLinkedIn[0].ConflictingLinkedInURLs).toHaveLength(2);
        // Surfaces the alternative conflicting primary URL so MJ#8528 engine triggers NeedsReview!
        expect(byLinkedIn[0].LinkedInURL).toBe('https://linkedin.com/in/sam-lee-b');
    });
});

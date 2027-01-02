/**
 * Unit & contract tests for Feature 1: Opt-In User / Employee -> Person Auto-Sync
 * (`UserEmployeePersonSyncService`, `PlanUserEmployeePersonSync`,
 * `SyncUsersAndEmployeesToPeopleAction`, and declarative Action / Scheduled Job metadata).
 */
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { afterEach, describe, expect, it, vi } from 'vitest';
import {
    Metadata,
    type EntityInfo,
    type IMetadataProvider,
    type RunViewParams,
    type RunViewResult,
    type UserInfo,
} from '@memberjunction/core';
import type { ActionParam, RunActionParams } from '@memberjunction/actions-base';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import { PEOPLE_ENTITY, type mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
import { SYSTEM_USER_ID } from '@mj-biz-apps/common-core-entities-server';
import {
    ANONYMOUS_USER_ID,
    DerivePersonNameParts,
    NormalizeSyncEmail,
    PlanUserEmployeePersonSync,
    UserEmployeePersonSyncService,
    type SyncEmployeeRow,
    type SyncPersonRow,
    type SyncPlannedAction,
    type SyncUserRow,
} from '../custom/user-employee-person-sync.service.js';
import {
    BuildUserEmployeePersonSyncActionResult,
    ParseBooleanActionParam,
    SYNC_USERS_EMPLOYEES_TO_PEOPLE_DRIVER_CLASS,
    SyncUsersAndEmployeesToPeopleAction,
} from '../custom/sync-users-employees-to-people.action.js';

const PEOPLE_ENTITY_ID = '11111111-1111-4111-8111-111111111111';
const SUBTYPE_ENTITY_ID = '22222222-2222-4222-8222-222222222222';
const USER_1_ID = '10000001-0000-4000-8000-000000000001';
const USER_2_ID = '10000001-0000-4000-8000-000000000002';
const USER_3_ID = '10000001-0000-4000-8000-000000000003';
const USER_4_ID = '10000001-0000-4000-8000-000000000004';
const EMP_1_ID = '20000001-0000-4000-8000-000000000001';
const EMP_2_ID = '20000001-0000-4000-8000-000000000002';
const PERSON_1_ID = '30000001-0000-4000-8000-000000000001';
const PERSON_2_ID = '30000001-0000-4000-8000-000000000002';
const PERSON_3_ID = '30000001-0000-4000-8000-000000000003';

const CONTEXT_USER = {
    ID: '99999999-9999-4999-8999-999999999999',
    Name: 'Sync Admin',
    Email: 'admin@example.com',
} as UserInfo;

function makeProviderStub(options: {
    canReadEmployees?: boolean;
    hasEmployeesEntity?: boolean;
    onRunViews?: (params: RunViewParams[]) => RunViewResult[] | Promise<RunViewResult[]>;
    onRunView?: (param: RunViewParams) => RunViewResult | Promise<RunViewResult>;
    getEntityObject?: (entityName: string) => Promise<mjBizAppsCommonPersonEntity>;
} = {}): IMetadataProvider {
    const peopleEntity = {
        ID: PEOPLE_ENTITY_ID,
        Name: PEOPLE_ENTITY,
        ParentChain: [],
        GetUserPermisions: () => ({ CanRead: true }),
    } as unknown as EntityInfo;

    const subtypeEntity = {
        ID: SUBTYPE_ENTITY_ID,
        Name: 'Staff Members',
        ParentChain: [peopleEntity],
        GetUserPermisions: () => ({ CanRead: true }),
    } as unknown as EntityInfo;

    const employeesEntity = {
        ID: '33333333-3333-4333-8333-333333333333',
        Name: 'MJ: Employees',
        ParentChain: [],
        GetUserPermisions: () => ({ CanRead: options.canReadEmployees !== false }),
    } as unknown as EntityInfo;

    const entities: EntityInfo[] = [peopleEntity, subtypeEntity];
    if (options.hasEmployeesEntity !== false) {
        entities.push(employeesEntity);
    }

    const provider = {
        Entities: entities,
        EntityByID: (id: string) => entities.find((e) => UUIDsEqual(e.ID, id)) ?? null,
        EntityByName: (name: string) => entities.find((e) => e.Name === name) ?? null,
        RunViews: async (params: RunViewParams[]) => (options.onRunViews ? await options.onRunViews(params) : []),
        RunView: async (param: RunViewParams) => {
            if (options.onRunView) return await options.onRunView(param);
            if (options.onRunViews) {
                const res = await options.onRunViews([param]);
                return res[0];
            }
            return { Success: true, Results: [], TotalRowCount: 0 } as RunViewResult;
        },
        GetEntityObject: async (entityName: string) => {
            if (!options.getEntityObject) {
                throw new Error('Unexpected GetEntityObject call');
            }
            return options.getEntityObject(entityName);
        },
    };

    return provider as unknown as IMetadataProvider;
}

function makeUser(overrides: Partial<SyncUserRow> & { ID: string }): SyncUserRow {
    return {
        Name: 'Jane Doe',
        FirstName: 'Jane',
        LastName: 'Doe',
        Title: null,
        Email: 'jane@acme.com',
        IsActive: true,
        IsTemplate: false,
        EmployeeID: null,
        LinkedEntityID: null,
        LinkedEntityRecordID: null,
        ...overrides,
    };
}

function makeEmployee(overrides: Partial<SyncEmployeeRow> & { ID: string }): SyncEmployeeRow {
    return {
        FirstName: 'Jane',
        LastName: 'Doe',
        Title: 'Staff Engineer',
        Email: 'jane@acme.com',
        Phone: '555-0100',
        Active: true,
        ...overrides,
    };
}

function makePerson(overrides: Partial<SyncPersonRow> & { ID: string }): SyncPersonRow {
    return {
        FirstName: 'Jane',
        LastName: 'Doe',
        Title: null,
        Email: 'jane@acme.com',
        PrimaryEmail: null,
        Phone: null,
        LinkedUserID: null,
        Status: 'Active',
        ...overrides,
    };
}

function applyPlanToSnapshot(
    people: SyncPersonRow[],
    actions: readonly SyncPlannedAction[],
): SyncPersonRow[] {
    const next = people.map((p) => ({ ...p }));
    let counter = 100;
    for (const action of actions) {
        if (action.Operation === 'create') {
            counter++;
            const newId = `40000001-0000-4000-8000-${String(counter).padStart(12, '0')}`;
            next.push({
                ID: newId,
                FirstName: action.Patch.FirstName ?? '',
                LastName: action.Patch.LastName ?? '',
                Title: action.Patch.Title ?? null,
                Email: action.Patch.Email ?? null,
                PrimaryEmail: null,
                Phone: action.Patch.Phone ?? null,
                LinkedUserID: action.Patch.LinkedUserID ?? null,
                Status: action.Patch.Status ?? 'Active',
            });
        } else {
            const target = next.find((p) => UUIDsEqual(p.ID, action.PersonID));
            if (!target) throw new Error(`Missing target person ${action.PersonID}`);
            if (action.Patch.FirstName !== undefined) target.FirstName = action.Patch.FirstName;
            if (action.Patch.LastName !== undefined) target.LastName = action.Patch.LastName;
            if (action.Patch.Email !== undefined) target.Email = action.Patch.Email;
            if (action.Patch.Title !== undefined) target.Title = action.Patch.Title;
            if (action.Patch.Phone !== undefined) target.Phone = action.Patch.Phone;
            if (action.Patch.LinkedUserID !== undefined) target.LinkedUserID = action.Patch.LinkedUserID;
            if (action.Patch.Status !== undefined) target.Status = action.Patch.Status;
        }
    }
    return next;
}

describe('NormalizeSyncEmail & DerivePersonNameParts', () => {
    it('normalizes valid emails and rejects malformed values', () => {
        expect(NormalizeSyncEmail('  Jane.Doe@ACME.com ')).toBe('jane.doe@acme.com');
        expect(NormalizeSyncEmail('')).toBeNull();
        expect(NormalizeSyncEmail('not-an-email')).toBeNull();
        expect(NormalizeSyncEmail('@acme.com')).toBeNull();
        expect(NormalizeSyncEmail('a@b@c.com')).toBeNull();
        expect(NormalizeSyncEmail(null)).toBeNull();
    });

    it('derives name parts from user, employee, display name, or email local-part', () => {
        expect(
            DerivePersonNameParts(
                { FirstName: 'Ada', LastName: 'Lovelace', Name: null, Email: null },
                null,
            ),
        ).toEqual({ FirstName: 'Ada', LastName: 'Lovelace' });

        expect(
            DerivePersonNameParts(
                { FirstName: null, LastName: null, Name: 'Grace Murray Hopper', Email: 'g@navy.mil' },
                null,
            ),
        ).toEqual({ FirstName: 'Grace', LastName: 'Murray Hopper' });

        expect(
            DerivePersonNameParts(
                { FirstName: null, LastName: null, Name: null, Email: 'alan.turing@bletchley.uk' },
                null,
            ),
        ).toEqual({ FirstName: 'Alan', LastName: 'Turing' });

        expect(
            DerivePersonNameParts(
                { FirstName: null, LastName: null, Name: null, Email: null },
                null,
            ),
        ).toBeNull();
    });
});

describe('PlanUserEmployeePersonSync — precedence, dedup, sync, and conflict handling', () => {
    it('links an existing unlinked Person by normalized email (case-insensitive) without duplicating', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [makeUser({ ID: USER_1_ID, Email: '  JANE@ACME.COM ' })],
            Employees: [makeEmployee({ ID: EMP_1_ID, Email: 'jane@acme.com', Title: 'VP Engineering', Phone: '555-1234' })],
            People: [makePerson({ ID: PERSON_1_ID, Email: 'jane@acme.com', LinkedUserID: null, Title: null })],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.PlannedActions).toHaveLength(1);
        expect(plan.PlannedActions[0]).toMatchObject({
            Operation: 'link',
            SourceKind: 'User',
            SourceID: USER_1_ID,
            PersonID: PERSON_1_ID,
            MatchStrategy: 'normalized_email',
            Patch: {
                LinkedUserID: USER_1_ID,
                Title: 'VP Engineering',
                Phone: '555-1234',
            },
        });
    });

    it('matches person-user-link.ts precedence: prefers User.LinkedEntityRecordID over legacy LinkedUserID and does NOT backfill LinkedUserID (H1)', () => {
        const provider = makeProviderStub();
        // Scenario 1: User U has LinkedEntityRecordID -> Person A (with intentional NULL LinkedUserID),
        // while legacy Person B still has LinkedUserID = U.
        const plan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({
                    ID: USER_1_ID,
                    Email: 'new-email@acme.com',
                    LinkedEntityID: SUBTYPE_ENTITY_ID,
                    LinkedEntityRecordID: PERSON_1_ID,
                }),
            ],
            Employees: [],
            People: [
                makePerson({ ID: PERSON_1_ID, Email: null, LinkedUserID: null }),
                makePerson({ ID: PERSON_2_ID, Email: 'legacy@acme.com', LinkedUserID: USER_1_ID }),
            ],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.PlannedActions).toHaveLength(1);
        // Must update Person A (PERSON_1_ID), NOT Person B, backfilling blank email and NOT writing LinkedUserID!
        expect(plan.PlannedActions[0]).toEqual({
            Operation: 'update',
            SourceKind: 'User',
            SourceID: USER_1_ID,
            PersonID: PERSON_1_ID,
            MatchStrategy: 'user_linked_entity',
            Patch: {
                Email: 'new-email@acme.com',
            },
        });
    });

    it('preserves curated Person.Email when PrimaryEmail matches or Email is non-blank (R2-M2) and emits LINKED_PERSON_NOT_FOUND when LinkedEntityRecordID target is missing (R2-L1)', () => {
        const provider = makeProviderStub();

        // R2-M2 Scenario 1: Person A bound via LinkedEntityRecordID has personal Email + matching corporate PrimaryEmail
        const primaryMatchPlan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({
                    ID: USER_1_ID,
                    Email: 'jane@co.com',
                    LinkedEntityID: SUBTYPE_ENTITY_ID,
                    LinkedEntityRecordID: PERSON_1_ID,
                }),
            ],
            Employees: [],
            People: [
                makePerson({
                    ID: PERSON_1_ID,
                    Email: 'jane@example.com',
                    PrimaryEmail: 'jane@co.com',
                    LinkedUserID: null,
                }),
            ],
            Provider: provider,
        });
        expect(primaryMatchPlan.PlannedActions).toHaveLength(0);
        expect(primaryMatchPlan.Conflicts).toHaveLength(0);
        expect(primaryMatchPlan.UnchangedCount).toBe(1);

        // R2-L1: User references missing/unreadable Person via LinkedEntityRecordID -> LINKED_PERSON_NOT_FOUND (no fallback create!)
        const missingTargetPlan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({
                    ID: USER_1_ID,
                    Email: 'jane@co.com',
                    LinkedEntityID: SUBTYPE_ENTITY_ID,
                    LinkedEntityRecordID: PERSON_3_ID,
                }),
            ],
            Employees: [],
            People: [],
            Provider: provider,
        });
        expect(missingTargetPlan.PlannedActions).toHaveLength(0);
        expect(missingTargetPlan.Conflicts).toHaveLength(1);
        expect(missingTargetPlan.Conflicts[0]).toMatchObject({
            Code: 'LINKED_PERSON_NOT_FOUND',
            SourceID: USER_1_ID,
            CandidatePersonIDs: [PERSON_3_ID],
        });
    });

    it('leaves Person unchanged when bound via LinkedEntityRecordID with intentional NULL LinkedUserID and matching email (H1)', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({
                    ID: USER_1_ID,
                    Email: 'jane@acme.com',
                    LinkedEntityID: SUBTYPE_ENTITY_ID,
                    LinkedEntityRecordID: PERSON_1_ID,
                }),
            ],
            Employees: [],
            People: [makePerson({ ID: PERSON_1_ID, Email: 'jane@acme.com', LinkedUserID: null })],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.PlannedActions).toHaveLength(0);
        expect(plan.UnchangedCount).toBe(1);
    });

    it('creates missing People records for unlinked active Users and enriches from linked Employee', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({
                    ID: USER_1_ID,
                    FirstName: 'Sam',
                    LastName: 'Carter',
                    Email: 'sam@acme.com',
                    EmployeeID: EMP_1_ID,
                }),
            ],
            Employees: [
                makeEmployee({
                    ID: EMP_1_ID,
                    FirstName: 'Sam',
                    LastName: 'Carter',
                    Email: 'sam@acme.com',
                    Title: 'Director',
                    Phone: '555-9999',
                }),
            ],
            People: [],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.PlannedActions).toHaveLength(1);
        expect(plan.PlannedActions[0]).toEqual({
            Operation: 'create',
            SourceKind: 'User',
            SourceID: USER_1_ID,
            PersonID: null,
            MatchStrategy: 'created',
            Patch: {
                FirstName: 'Sam',
                LastName: 'Carter',
                Email: 'sam@acme.com',
                Title: 'Director',
                Phone: '555-9999',
                LinkedUserID: USER_1_ID,
                Status: 'Active',
            },
        });
    });

    it('keeps LinkedUserID, blank email, and Active/Inactive status in sync on subsequent runs and never overwrites Deceased', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({ ID: USER_1_ID, Email: 'alice.new@acme.com', IsActive: true }),
                makeUser({ ID: USER_2_ID, Email: 'bob@acme.com', IsActive: false }),
                makeUser({ ID: USER_3_ID, Email: 'carol@acme.com', IsActive: false }),
                makeUser({ ID: USER_4_ID, Email: 'dave@acme.com', IsActive: false }),
            ],
            Employees: [],
            People: [
                makePerson({ ID: PERSON_1_ID, Email: null, LinkedUserID: USER_1_ID, Status: 'Inactive' }),
                makePerson({ ID: PERSON_2_ID, Email: 'bob@acme.com', LinkedUserID: USER_2_ID, Status: 'Active' }),
                makePerson({ ID: PERSON_3_ID, Email: 'carol@acme.com', LinkedUserID: USER_3_ID, Status: 'Deceased' }),
            ],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.UsersScanned).toBe(1);
        expect(plan.PlannedActions).toHaveLength(2);
        expect(plan.PlannedActions[0]).toMatchObject({
            Operation: 'update',
            PersonID: PERSON_1_ID,
            Patch: { Email: 'alice.new@acme.com', Status: 'Active' },
        });
        expect(plan.PlannedActions[1]).toMatchObject({
            Operation: 'update',
            PersonID: PERSON_2_ID,
            Patch: { Status: 'Inactive' },
        });
        expect(plan.UnchangedCount).toBe(1);
    });

    it('does NOT overwrite a linked Person email into a duplicate email even when OverwriteExistingEmail is enabled (M8)', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [makeUser({ ID: USER_1_ID, Email: 'work@acme.com', IsActive: true })],
            Employees: [],
            People: [
                makePerson({ ID: PERSON_1_ID, Email: 'personal@example.com', LinkedUserID: USER_1_ID, Status: 'Active' }),
                makePerson({ ID: PERSON_2_ID, Email: 'work@acme.com', LinkedUserID: null, Status: 'Active' }),
            ],
            Provider: provider,
            Options: { OverwriteExistingEmail: true },
        });

        expect(plan.PlannedActions).toHaveLength(0);
        expect(plan.Conflicts).toHaveLength(1);
        expect(plan.Conflicts[0]).toMatchObject({
            Code: 'EMAIL_COLLISION_ON_UPDATE',
            SourceID: USER_1_ID,
            Email: 'work@acme.com',
            CandidatePersonIDs: [PERSON_1_ID, PERSON_2_ID],
        });
    });

    it('records missing-email Employees in SkippedEntries without inflating ConflictCount (L4)', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [],
            Employees: [makeEmployee({ ID: EMP_1_ID, Email: null, Active: true })],
            People: [],
            Provider: provider,
        });

        expect(plan.Conflicts).toHaveLength(0);
        expect(plan.SkippedEntries).toHaveLength(1);
        expect(plan.SkippedEntries[0].Code).toBe('MISSING_IDENTITY');
        expect(plan.SkippedCount).toBe(1);
    });

    it('is strictly idempotent across repeated runs', () => {
        const provider = makeProviderStub();
        const users: SyncUserRow[] = [
            makeUser({ ID: USER_1_ID, FirstName: 'Alice', LastName: 'Smith', Email: 'alice@acme.com' }),
            makeUser({ ID: USER_2_ID, FirstName: 'Bob', LastName: 'Jones', Email: 'bob@acme.com' }),
        ];
        const employees: SyncEmployeeRow[] = [
            makeEmployee({ ID: EMP_1_ID, FirstName: 'Eve', LastName: 'Stone', Email: 'eve@acme.com', Title: 'Analyst' }),
        ];
        const initialPeople: SyncPersonRow[] = [
            makePerson({ ID: PERSON_1_ID, FirstName: 'Alice', LastName: 'Smith', Email: 'alice@acme.com', LinkedUserID: null }),
        ];

        const firstPlan = PlanUserEmployeePersonSync({ Users: users, Employees: employees, People: initialPeople, Provider: provider });
        expect(firstPlan.PlannedActions).toHaveLength(3);

        const afterFirstRun = applyPlanToSnapshot(initialPeople, firstPlan.PlannedActions);
        const secondPlan = PlanUserEmployeePersonSync({ Users: users, Employees: employees, People: afterFirstRun, Provider: provider });

        expect(secondPlan.PlannedActions).toHaveLength(0);
        expect(secondPlan.Conflicts).toHaveLength(0);
        expect(secondPlan.UnchangedCount).toBe(3);
    });

    it('skips system, anonymous, and template users', () => {
        const provider = makeProviderStub();
        const plan = PlanUserEmployeePersonSync({
            Users: [
                makeUser({ ID: SYSTEM_USER_ID, Name: 'System', Email: 'system@memberjunction.com' }),
                makeUser({ ID: ANONYMOUS_USER_ID, Name: 'Anonymous', Email: 'anon@memberjunction.com' }),
                makeUser({ ID: USER_1_ID, Name: 'Template', Email: 'template@acme.com', IsTemplate: true }),
            ],
            Employees: [],
            People: [],
            Provider: provider,
        });

        expect(plan.UsersScanned).toBe(0);
        expect(plan.PlannedActions).toHaveLength(0);
        expect(plan.Conflicts).toHaveLength(0);
    });

    it('skips and reports AMBIGUOUS_EMAIL_MATCH, DUPLICATE_USER_EMAIL, PERSON_ALREADY_LINKED_TO_OTHER_USER, and DUPLICATE_EMPLOYEE_EMAIL', () => {
        const provider = makeProviderStub();

        const ambig = PlanUserEmployeePersonSync({
            Users: [makeUser({ ID: USER_1_ID, Email: 'shared@acme.com' })],
            Employees: [],
            People: [
                makePerson({ ID: PERSON_1_ID, Email: 'shared@acme.com', LinkedUserID: null }),
                makePerson({ ID: PERSON_2_ID, PrimaryEmail: 'SHARED@ACME.COM', Email: null, LinkedUserID: null }),
            ],
            Provider: provider,
        });
        expect(ambig.Conflicts[0]).toMatchObject({
            Code: 'AMBIGUOUS_EMAIL_MATCH',
            CandidatePersonIDs: [PERSON_1_ID, PERSON_2_ID],
        });

        const dupUsers = PlanUserEmployeePersonSync({
            Users: [
                makeUser({ ID: USER_1_ID, Email: 'ops@acme.com' }),
                makeUser({ ID: USER_2_ID, Email: 'OPS@ACME.COM' }),
            ],
            Employees: [],
            People: [makePerson({ ID: PERSON_1_ID, Email: 'ops@acme.com', LinkedUserID: null })],
            Provider: provider,
        });
        expect(dupUsers.Conflicts.map((c) => c.Code)).toEqual(['DUPLICATE_USER_EMAIL', 'DUPLICATE_USER_EMAIL']);

        const stolen = PlanUserEmployeePersonSync({
            Users: [
                makeUser({ ID: USER_1_ID, Email: 'taken@acme.com' }),
                makeUser({ ID: USER_2_ID, Email: 'other@acme.com' }),
            ],
            Employees: [],
            People: [makePerson({ ID: PERSON_1_ID, Email: 'taken@acme.com', LinkedUserID: USER_2_ID })],
            Provider: provider,
        });
        expect(stolen.Conflicts[0]).toMatchObject({
            Code: 'PERSON_ALREADY_LINKED_TO_OTHER_USER',
            CandidatePersonIDs: [PERSON_1_ID],
        });

        const dupEmps = PlanUserEmployeePersonSync({
            Users: [],
            Employees: [
                makeEmployee({ ID: EMP_1_ID, Email: 'dup@acme.com', Active: true }),
                makeEmployee({ ID: EMP_2_ID, Email: 'DUP@ACME.COM', Active: true }),
            ],
            People: [],
            Provider: provider,
        });
        expect(dupEmps.Conflicts.map((c) => c.Code)).toEqual([
            'DUPLICATE_EMPLOYEE_EMAIL',
            'DUPLICATE_EMPLOYEE_EMAIL',
        ]);
    });
});

describe('UserEmployeePersonSyncService & SyncUsersAndEmployeesToPeopleAction', () => {
    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('uses targeted two-step RunViews (no full People scan) + keyset pagination when TotalRowCount is undefined (H2)', async () => {
        const seenBatches: RunViewParams[][] = [];
        const seenKeysetPages: RunViewParams[] = [];

        const provider = makeProviderStub({
            canReadEmployees: false,
            onRunViews: (batch) => {
                seenBatches.push(batch);
                if (batch[0].EntityName === 'MJ: Users') {
                    // Page 1 returns exactly PageSize=1 row with TotalRowCount undefined -> must trigger keyset page 2!
                    return [
                        {
                            Success: true,
                            Results: [makeUser({ ID: USER_1_ID, Email: 'u1@acme.com' })],
                        } as RunViewResult,
                    ];
                }
                // Step 2: sargable targeted People lookup — NO LOWER() or PrimaryEmail scans, and BypassCache: true!
                expect(batch.every((p) => p.EntityName === PEOPLE_ENTITY && Boolean(p.ExtraFilter))).toBe(true);
                expect(batch.every((p) => !String(p.ExtraFilter).includes('LOWER('))).toBe(true);
                expect(batch.every((p) => !String(p.ExtraFilter).includes('PrimaryEmail'))).toBe(true);
                expect(batch.every((p) => p.CacheLocal === false && p.BypassCache === true && p.ResultType === 'simple')).toBe(true);
                return batch.map(() => ({ Success: true, Results: [] } as RunViewResult));
            },
            onRunView: (param) => {
                seenKeysetPages.push(param);
                if (param.ExtraFilter === `ID > '${USER_1_ID}'`) {
                    return {
                        Success: true,
                        Results: [makeUser({ ID: USER_2_ID, Email: 'u2@acme.com' })],
                    } as RunViewResult;
                }
                return { Success: true, Results: [] } as RunViewResult;
            },
        });

        const service = new UserEmployeePersonSyncService();
        const report = await service.Run({ DryRun: true, IncludeEmployees: true, PageSize: 1 }, provider, CONTEXT_USER);

        expect(report.DryRun).toBe(true);
        expect(report.EmployeesEntityAvailable).toBe(false);
        expect(report.UsersScanned).toBe(2);
        expect(report.Created).toBe(2);
        expect(seenBatches).toHaveLength(2); // Step 1 (Users) + Step 2 (targeted People)
        expect(seenKeysetPages.map((p) => p.ExtraFilter)).toEqual([
            `ID > '${USER_1_ID}'`,
            `ID > '${USER_2_ID}'`,
        ]);
    });

    it('prevents overlapping live runs via single-flight lock and prevents duplicate Employee creates via pre-insert check (M6)', async () => {
        let releaseFirstRun!: () => void;
        const firstRunGate = new Promise<void>((resolve) => {
            releaseFirstRun = resolve;
        });

        const getEntitySpy = vi.fn();
        const provider = makeProviderStub({
            canReadEmployees: true,
            onRunViews: async (batch) => {
                if (batch[0].EntityName === 'MJ: Users') {
                    await firstRunGate;
                    return [
                        { Success: true, Results: [] } as RunViewResult,
                        {
                            Success: true,
                            Results: [makeEmployee({ ID: EMP_1_ID, Email: 'race@acme.com', Active: true })],
                        } as RunViewResult,
                    ];
                }
                if (batch[0].MaxRows === 2) {
                    // Pre-insert targeted re-check discovers a concurrently inserted Person!
                    expect(batch[0].EntityName).toBe(PEOPLE_ENTITY);
                    expect(batch[0].BypassCache).toBe(true);
                    return [{ Success: true, Results: [{ ID: PERSON_1_ID }] } as RunViewResult];
                }
                return batch.map(() => ({ Success: true, Results: [] } as RunViewResult));
            },
            getEntityObject: getEntitySpy,
        });

        const service = new UserEmployeePersonSyncService();
        const firstPromise = service.Run({ DryRun: false, IncludeEmployees: true }, provider, CONTEXT_USER);

        // Second overlapping live run must fail immediately due to single-flight guard
        await expect(
            service.Run({ DryRun: false, IncludeEmployees: true }, provider, CONTEXT_USER),
        ).rejects.toThrow(/already in progress/i);

        releaseFirstRun();
        const report = await firstPromise;

        expect(report.Created).toBe(0);
        expect(report.ConflictCount).toBe(1);
        expect(report.Conflicts[0].Code).toBe('CONCURRENT_MATCH_DETECTED');
        expect(getEntitySpy).not.toHaveBeenCalled();
    });

    it('applies writes in live mode, preserves DryRun input param (L3), and reports PARTIAL on individual save failure', async () => {
        const savedPeople: Array<Record<string, unknown>> = [];
        let callIndex = 0;

        const provider = makeProviderStub({
            canReadEmployees: true,
            onRunViews: (batch) => {
                if (batch[0].EntityName === 'MJ: Users') {
                    return [
                        {
                            Success: true,
                            Results: [
                                makeUser({ ID: USER_1_ID, FirstName: 'Alice', LastName: 'Ok', Email: 'alice@acme.com' }),
                                makeUser({ ID: USER_2_ID, FirstName: 'Bob', LastName: 'Fail', Email: 'bob@acme.com' }),
                            ],
                        } as RunViewResult,
                        { Success: true, Results: [] } as RunViewResult,
                    ];
                }
                return batch.map(() => ({ Success: true, Results: [] } as RunViewResult));
            },
            onRunView: () => ({ Success: true, Results: [] } as RunViewResult),
            getEntityObject: async (entityName: string) => {
                expect(entityName).toBe(PEOPLE_ENTITY);
                const idx = callIndex++;
                const record: Record<string, unknown> = {
                    NewRecord: vi.fn(),
                    Load: vi.fn(async () => true),
                    Save: vi.fn(async () => {
                        if (idx === 1) return false;
                        savedPeople.push({
                            FirstName: record.FirstName,
                            LastName: record.LastName,
                            Email: record.Email,
                            LinkedUserID: record.LinkedUserID,
                            Status: record.Status,
                        });
                        return true;
                    }),
                    LatestResult: idx === 1 ? { CompleteMessage: 'Simulated constraint error' } : undefined,
                };
                return record as unknown as mjBizAppsCommonPersonEntity;
            },
        });

        vi.spyOn(Metadata, 'Provider', 'get').mockReturnValue(provider);

        const action = new SyncUsersAndEmployeesToPeopleAction();
        const dryRunInput = { Name: 'DryRun', Value: 'false', Type: 'Input' } as ActionParam;
        const params: RunActionParams = {
            Action: { ID: 'action-id', Name: 'Sync Users And Employees To People' } as RunActionParams['Action'],
            ContextUser: CONTEXT_USER,
            Params: [dryRunInput],
            Filters: [],
        };

        const result = await action.Run(params);
        expect(result.Success).toBe(false);
        expect(result.ResultCode).toBe('PARTIAL');
        // Input param DryRun must remain untouched as string 'false' (L3)
        expect(dryRunInput.Value).toBe('false');
        expect(savedPeople).toEqual([
            {
                FirstName: 'Alice',
                LastName: 'Ok',
                Email: 'alice@acme.com',
                LinkedUserID: USER_1_ID,
                Status: 'Active',
            },
        ]);

        const out = (name: string) => params.Params.find((p) => p.Name === name)?.Value;
        expect(out('Created')).toBe(1);
        expect(out('Failed')).toBe(1);
        expect(out('UsersScanned')).toBe(2);
        const parsedReport = JSON.parse(String(out('Report'))) as { Errors: Array<{ Message: string }> };
        expect(parsedReport.Errors[0].Message).toContain('Simulated constraint error');
    });

    it('returns VALIDATION_ERROR when ContextUser is missing and maps result codes cleanly', async () => {
        expect(ParseBooleanActionParam('true', false)).toBe(true);
        expect(ParseBooleanActionParam('1', false)).toBe(true);
        expect(ParseBooleanActionParam('false', true)).toBe(false);
        expect(ParseBooleanActionParam(undefined, true)).toBe(true);

        const action = new SyncUsersAndEmployeesToPeopleAction();
        const result = await action.Run({
            Action: { ID: 'action-id', Name: 'Sync Users And Employees To People' } as RunActionParams['Action'],
            ContextUser: undefined as unknown as UserInfo,
            Params: [],
            Filters: [],
        });
        expect(result.Success).toBe(false);
        expect(result.ResultCode).toBe('VALIDATION_ERROR');

        const clean = BuildUserEmployeePersonSyncActionResult({
            DryRun: true,
            EmployeesEntityAvailable: true,
            UsersScanned: 3,
            EmployeesScanned: 2,
            Created: 1,
            Linked: 2,
            Updated: 0,
            Unchanged: 0,
            Skipped: 1,
            ConflictCount: 0,
            Failed: 0,
            Conflicts: [],
            SkippedEntries: [],
            Errors: [],
            PlannedActions: [],
            Notes: [],
        });
        expect(clean.Success).toBe(true);
        expect(clean.ResultCode).toBe('SUCCESS');

        const conflicted = BuildUserEmployeePersonSyncActionResult({
            DryRun: false,
            EmployeesEntityAvailable: true,
            UsersScanned: 3,
            EmployeesScanned: 0,
            Created: 1,
            Linked: 1,
            Updated: 0,
            Unchanged: 0,
            Skipped: 1,
            ConflictCount: 1,
            Failed: 0,
            Conflicts: [
                {
                    Code: 'AMBIGUOUS_EMAIL_MATCH',
                    SourceKind: 'User',
                    SourceID: USER_1_ID,
                    Email: 'dup@acme.com',
                    Message: '2 People share email',
                },
            ],
            SkippedEntries: [],
            Errors: [],
            PlannedActions: [],
            Notes: [],
        });
        expect(conflicted.Success).toBe(true);
        expect(conflicted.ResultCode).toBe('COMPLETED_WITH_CONFLICTS');
    });
});

describe('Feature 1 Metadata Contract — Opt-In Action & Disabled-by-Default Scheduled Job', () => {
    it('ships Action and Disabled Scheduled Job wired to Common.SyncUsersAndEmployeesToPeople', () => {
        const actionsPath = fileURLToPath(new URL('../../../../metadata/actions/.common-actions.json', import.meta.url));
        const jobsPath = fileURLToPath(
            new URL('../../../../metadata/scheduled-jobs/.common-scheduled-jobs.json', import.meta.url),
        );

        const actions = JSON.parse(readFileSync(actionsPath, 'utf8')) as Array<{
            fields: Record<string, unknown>;
            primaryKey: { ID: string };
            relatedEntities?: {
                'MJ: Action Params'?: Array<{ fields: Record<string, unknown> }>;
                'MJ: Action Result Codes'?: Array<{ fields: Record<string, unknown> }>;
            };
        }>;
        const jobs = JSON.parse(readFileSync(jobsPath, 'utf8')) as Array<{
            fields: Record<string, unknown>;
            primaryKey: { ID: string };
        }>;

        const syncAction = actions.find(
            (a) => a.fields.DriverClass === SYNC_USERS_EMPLOYEES_TO_PEOPLE_DRIVER_CLASS,
        );
        expect(syncAction).toBeDefined();
        expect(syncAction?.fields.Name).toBe('Sync Users And Employees To People');
        expect(syncAction?.fields.Status).toBe('Active');

        const paramNames = (syncAction?.relatedEntities?.['MJ: Action Params'] ?? []).map((p) => p.fields.Name);
        expect(paramNames).toEqual(
            expect.arrayContaining(['DryRun', 'IncludeEmployees', 'SyncInactiveStatus', 'Report']),
        );

        const resultCodes = (syncAction?.relatedEntities?.['MJ: Action Result Codes'] ?? []).map(
            (r) => r.fields.ResultCode,
        );
        expect(resultCodes).toEqual(
            expect.arrayContaining(['SUCCESS', 'COMPLETED_WITH_CONFLICTS', 'PARTIAL', 'VALIDATION_ERROR', 'ERROR']),
        );

        const syncJob = jobs.find((j) => {
            const cfg = j.fields.Configuration as { ActionID?: string } | undefined;
            return cfg?.ActionID === `@lookup:MJ: Actions.DriverClass=${SYNC_USERS_EMPLOYEES_TO_PEOPLE_DRIVER_CLASS}`;
        });
        expect(syncJob).toBeDefined();
        expect(syncJob?.fields.Status).toBe('Disabled');
        expect(syncJob?.fields.ConcurrencyMode).toBe('Skip');
        expect(syncJob?.fields.MissedRunPolicy).toBe('RunOnce');
        expect(syncJob?.fields.RunImmediatelyIfNeverRun).toBe(false);
        expect(NormalizeUUID(syncJob?.primaryKey.ID ?? '')).toMatch(/^[0-9a-f-]{36}$/);
    });
});

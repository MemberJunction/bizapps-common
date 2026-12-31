/**
 * GraphQL-wire integration checks for opt-in `MJ: Users` / `MJ: Employees` -> `MJ_BizApps_Common: People`
 * synchronization (`Common.SyncUsersAndEmployeesToPeople` action + Disabled opt-in Scheduled Job).
 *
 * Every entity write, RunView, and RunAction call goes through `GraphQLDataProvider` -> MJAPI.
 */
import type { ActionParam, ActionResult } from '@memberjunction/actions-base';
import { MJCompanyEntity, MJEmployeeEntity, MJUserEntity } from '@memberjunction/core-entities';
import { GraphQLActionClient, GraphQLDataProvider } from '@memberjunction/graphql-dataprovider';
import { UUIDsEqual } from '@memberjunction/global';
import {
    Assert,
    AssertEqual,
    IntegrationCheckRegistry,
    type IntegrationCheckContext,
    type NamedCheck,
} from '@memberjunction/testing-integration/registry';
import { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES, WORLD_EMAIL_DOMAIN } from '../entity-names.js';
import { FindRows, LoadById, Quote, RequireSave } from '../wire.js';

/** `Sync Users And Employees To People` in `metadata/actions/.common-actions.json`. */
const SYNC_USERS_EMPLOYEES_ACTION_ID = '44299B4B-962A-4F40-AEA0-2BB5DE03E7F1';
/** `Common — User & Employee to Person Sync (hourly)` in `metadata/scheduled-jobs/.common-scheduled-jobs.json`. */
const SYNC_USERS_EMPLOYEES_JOB_ID = '4140E3D8-5691-4C20-86A0-8EDF29685F40';

interface ParsedSyncActionReport {
    DryRun: boolean;
    EmployeesEntityAvailable: boolean;
    Conflicts: Array<{
        Code: string;
        SourceKind: 'User' | 'Employee';
        SourceID: string;
        Email: string | null;
        CandidatePersonIDs?: string[];
        Message: string;
    }>;
    PlannedActions: Array<{
        Operation: 'create' | 'link' | 'update';
        SourceKind: 'User' | 'Employee';
        SourceID: string;
        PersonID: string | null;
        MatchStrategy: string;
    }>;
}

async function runUserEmployeeSyncAction(
    ctx: IntegrationCheckContext,
    opts: { DryRun: boolean; IncludeEmployees?: boolean; SyncInactiveStatus?: boolean },
): Promise<{ Result: ActionResult; Report: ParsedSyncActionReport }> {
    const provider = ctx.Provider;
    if (!(provider instanceof GraphQLDataProvider)) {
        throw new Error(
            'user-employee-person-sync checks require GraphQLDataProvider (run through test-harnesses/integration.mjs or mj test)',
        );
    }

    const params: ActionParam[] = [
        { Name: 'DryRun', Value: String(opts.DryRun), Type: 'Input' },
        { Name: 'IncludeEmployees', Value: String(opts.IncludeEmployees ?? true), Type: 'Input' },
        { Name: 'SyncInactiveStatus', Value: String(opts.SyncInactiveStatus ?? true), Type: 'Input' },
    ];
    const result = await new GraphQLActionClient(provider).RunAction(SYNC_USERS_EMPLOYEES_ACTION_ID, params);
    const reportParam = result.Params?.find((p) => p.Name?.toLowerCase() === 'report')?.Value;
    Assert(typeof reportParam === 'string' && reportParam.length > 0, `sync action returned no Report JSON: ${result.Message ?? ''}`);
    const parsed = JSON.parse(reportParam as string) as ParsedSyncActionReport;
    return { Result: result, Report: parsed };
}

async function createTestUser(
    ctx: IntegrationCheckContext,
    input: { Name: string; FirstName: string; LastName: string; Email: string; Title?: string; IsActive?: boolean },
): Promise<MJUserEntity> {
    const user = await ctx.Provider.GetEntityObject<MJUserEntity>(COMMON_ENTITIES.User, ctx.User);
    user.NewRecord();
    user.Name = input.Name;
    user.FirstName = input.FirstName;
    user.LastName = input.LastName;
    user.Email = input.Email;
    user.Title = input.Title ?? null;
    user.Type = 'User';
    user.IsActive = input.IsActive ?? true;
    user.IsTemplate = false;
    user.LinkedRecordType = 'None';
    await RequireSave(user, `create test User ${input.Email}`);
    return user;
}

async function createTestPerson(
    ctx: IntegrationCheckContext,
    input: { FirstName: string; LastName: string; Email: string; Status?: mjBizAppsCommonPersonEntity['Status'] },
): Promise<mjBizAppsCommonPersonEntity> {
    const person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(COMMON_ENTITIES.Person, ctx.User);
    person.NewRecord();
    person.FirstName = input.FirstName;
    person.LastName = input.LastName;
    person.Email = input.Email;
    person.Status = input.Status ?? 'Active';
    await RequireSave(person, `create test Person ${input.Email}`);
    return person;
}

async function deletePeopleMatchingEmails(ctx: IntegrationCheckContext, emails: readonly string[]): Promise<void> {
    for (const email of emails) {
        const rows = await FindRows<{ ID: string }>(
            ctx,
            COMMON_ENTITIES.Person,
            `Email = '${Quote(email)}'`,
            ['ID'],
        );
        for (const row of rows) {
            const person = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(COMMON_ENTITIES.Person, ctx.User);
            await LoadById(person, row.ID);
            await person.Delete();
        }
    }
}

const checks: NamedCheck[] = [
    {
        Id: 'user-employee-person-sync.UES1',
        Name: 'UES1 — DryRun previews planned creates and links without writing any People records',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            const newEmail = `ues1.new.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            const existingEmail = `ues1.existing.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            let userNew: MJUserEntity | null = null;
            let userExisting: MJUserEntity | null = null;
            let existingPerson: mjBizAppsCommonPersonEntity | null = null;

            try {
                existingPerson = await createTestPerson(ctx, {
                    FirstName: 'Existing',
                    LastName: 'DryRun',
                    Email: existingEmail,
                });
                userExisting = await createTestUser(ctx, {
                    Name: `Existing DryRun ${stamp}`,
                    FirstName: 'Existing',
                    LastName: 'DryRun',
                    Email: existingEmail,
                    Title: 'Staff Engineer',
                });
                userNew = await createTestUser(ctx, {
                    Name: `New DryRun ${stamp}`,
                    FirstName: 'New',
                    LastName: 'DryRun',
                    Email: newEmail,
                    Title: 'Product Analyst',
                });

                const { Result, Report } = await runUserEmployeeSyncAction(ctx, {
                    DryRun: true,
                    IncludeEmployees: true,
                    SyncInactiveStatus: true,
                });
                Assert(Result.Success, `DryRun action failed: ${Result.Message ?? 'unknown'}`);
                Assert(Report.DryRun === true, 'Report.DryRun must be true');

                const plannedCreate = Report.PlannedActions.find(
                    (a) => a.Operation === 'create' && a.SourceKind === 'User' && UUIDsEqual(a.SourceID, userNew!.ID),
                );
                const plannedLink = Report.PlannedActions.find(
                    (a) =>
                        a.Operation === 'link' &&
                        a.SourceKind === 'User' &&
                        UUIDsEqual(a.SourceID, userExisting!.ID) &&
                        UUIDsEqual(a.PersonID, existingPerson!.ID),
                );
                Assert(!!plannedCreate, 'DryRun must plan create for unlinked active User');
                Assert(!!plannedLink, 'DryRun must plan link for email-matched existing Person');

                // Zero writes occurred
                const createdPeople = await FindRows<{ ID: string }>(
                    ctx,
                    COMMON_ENTITIES.Person,
                    `Email = '${Quote(newEmail)}'`,
                    ['ID'],
                );
                AssertEqual(createdPeople.length, 0, 'DryRun must not create People');

                const reloadedExisting = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                await LoadById(reloadedExisting, existingPerson.ID);
                Assert(reloadedExisting.LinkedUserID === null, 'DryRun must not mutate LinkedUserID');
            } finally {
                if (existingPerson?.IsSaved) await existingPerson.Delete();
                if (userNew?.IsSaved) await userNew.Delete();
                if (userExisting?.IsSaved) await userExisting.Delete();
                await deletePeopleMatchingEmails(ctx, [newEmail]);
            }
        },
    },
    {
        Id: 'user-employee-person-sync.UES2',
        Name: 'UES2 — Live sync links existing People, provisions missing User & Employee People, and re-runs idempotently',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            const linkEmail = `ues2.link.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            const createUserEmail = `ues2.user.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            const standaloneEmpEmail = `ues2.emp.${stamp}@${WORLD_EMAIL_DOMAIN}`;

            let existingPerson: mjBizAppsCommonPersonEntity | null = null;
            let userToLink: MJUserEntity | null = null;
            let userToCreate: MJUserEntity | null = null;
            let testCompany: MJCompanyEntity | null = null;
            let standaloneEmployee: MJEmployeeEntity | null = null;

            try {
                existingPerson = await createTestPerson(ctx, {
                    FirstName: 'Linked',
                    LastName: 'Curated',
                    Email: linkEmail,
                });
                userToLink = await createTestUser(ctx, {
                    Name: `Linked Curated ${stamp}`,
                    FirstName: 'Linked',
                    LastName: 'Curated',
                    Email: linkEmail.toUpperCase(),
                    Title: 'Lead Architect',
                });
                userToCreate = await createTestUser(ctx, {
                    Name: `Provisioned User ${stamp}`,
                    FirstName: 'Provisioned',
                    LastName: 'User',
                    Email: createUserEmail,
                    Title: 'Operations Lead',
                });

                const hasEmployeesEntity = Boolean(ctx.Provider.EntityByName(COMMON_ENTITIES.Employee));
                if (hasEmployeesEntity) {
                    const existingCompanies = await FindRows<{ ID: string }>(ctx, COMMON_ENTITIES.Company, '', ['ID']);
                    let companyId = existingCompanies[0]?.ID ?? null;
                    if (!companyId) {
                        testCompany = await ctx.Provider.GetEntityObject<MJCompanyEntity>(COMMON_ENTITIES.Company, ctx.User);
                        testCompany.NewRecord();
                        testCompany.Name = `UES2 Company ${stamp}`;
                        testCompany.Description = 'Integration test company for UES2 employee sync';
                        await RequireSave(testCompany, 'UES2 test Company');
                        companyId = testCompany.ID;
                    }
                    standaloneEmployee = await ctx.Provider.GetEntityObject<MJEmployeeEntity>(
                        COMMON_ENTITIES.Employee,
                        ctx.User,
                    );
                    standaloneEmployee.NewRecord();
                    standaloneEmployee.FirstName = 'Standalone';
                    standaloneEmployee.LastName = 'Employee';
                    standaloneEmployee.Email = standaloneEmpEmail;
                    standaloneEmployee.Title = 'Quality Specialist';
                    standaloneEmployee.CompanyID = companyId;
                    standaloneEmployee.Active = true;
                    await RequireSave(standaloneEmployee, 'UES2 standalone Employee');
                }

                // 1. Live sync run
                const first = await runUserEmployeeSyncAction(ctx, {
                    DryRun: false,
                    IncludeEmployees: true,
                    SyncInactiveStatus: true,
                });
                Assert(first.Result.Success, `live sync failed: ${first.Result.Message ?? 'unknown'}`);

                // Existing Person linked in-place (deduped — still only 1 row for linkEmail)
                const linkedRows = await FindRows<{ ID: string; LinkedUserID: string | null; Title: string | null }>(
                    ctx,
                    COMMON_ENTITIES.Person,
                    `Email = '${Quote(linkEmail)}'`,
                    ['ID', 'LinkedUserID', 'Title'],
                );
                AssertEqual(linkedRows.length, 1, 'email match must link existing Person without duplicating');
                Assert(UUIDsEqual(linkedRows[0].ID, existingPerson.ID), 'linked row is original Person');
                Assert(UUIDsEqual(linkedRows[0].LinkedUserID, userToLink.ID), 'LinkedUserID populated on existing Person');

                // Unlinked active User provisioned
                const createdUserRows = await FindRows<{ ID: string; LinkedUserID: string | null; Status: string }>(
                    ctx,
                    COMMON_ENTITIES.Person,
                    `LinkedUserID = '${Quote(userToCreate.ID)}'`,
                    ['ID', 'LinkedUserID', 'Status'],
                );
                AssertEqual(createdUserRows.length, 1, 'missing active User must be provisioned to People');
                AssertEqual(createdUserRows[0].Status, 'Active', 'provisioned Person is Active');

                // Standalone active Employee provisioned when entity exists
                if (standaloneEmployee) {
                    const empPeople = await FindRows<{ ID: string; LinkedUserID: string | null; Status: string }>(
                        ctx,
                        COMMON_ENTITIES.Person,
                        `Email = '${Quote(standaloneEmpEmail)}'`,
                        ['ID', 'LinkedUserID', 'Status'],
                    );
                    AssertEqual(empPeople.length, 1, 'standalone active Employee must be provisioned to People');
                    Assert(empPeople[0].LinkedUserID === null, 'standalone Employee Person has null LinkedUserID');
                }

                // 2. Idempotent second run produces zero planned writes for our test records
                const second = await runUserEmployeeSyncAction(ctx, {
                    DryRun: false,
                    IncludeEmployees: true,
                    SyncInactiveStatus: true,
                });
                Assert(second.Result.Success, `second sync run failed: ${second.Result.Message ?? 'unknown'}`);
                const repeatActions = second.Report.PlannedActions.filter(
                    (a) =>
                        UUIDsEqual(a.SourceID, userToLink!.ID) ||
                        UUIDsEqual(a.SourceID, userToCreate!.ID) ||
                        (standaloneEmployee !== null && UUIDsEqual(a.SourceID, standaloneEmployee.ID)),
                );
                AssertEqual(repeatActions.length, 0, 'second run must be strictly idempotent for synced records');
            } finally {
                await deletePeopleMatchingEmails(ctx, [createUserEmail, standaloneEmpEmail]);
                if (existingPerson?.IsSaved) {
                    await LoadById(existingPerson, existingPerson.ID);
                    await existingPerson.Delete();
                }
                if (standaloneEmployee?.IsSaved) await standaloneEmployee.Delete();
                if (userToLink?.IsSaved) await userToLink.Delete();
                if (userToCreate?.IsSaved) await userToCreate.Delete();
                if (testCompany?.IsSaved) await testCompany.Delete();
            }
        },
    },
    {
        Id: 'user-employee-person-sync.UES3',
        Name: 'UES3 — Ambiguous duplicate People emails trigger AMBIGUOUS_EMAIL_MATCH conflict without creating duplicates',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            const dupEmail = `ues3.conflict.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            let personA: mjBizAppsCommonPersonEntity | null = null;
            let personB: mjBizAppsCommonPersonEntity | null = null;
            let conflictUser: MJUserEntity | null = null;

            try {
                personA = await createTestPerson(ctx, { FirstName: 'DupA', LastName: 'Conflict', Email: dupEmail });
                personB = await createTestPerson(ctx, { FirstName: 'DupB', LastName: 'Conflict', Email: dupEmail });
                conflictUser = await createTestUser(ctx, {
                    Name: `Dup Conflict ${stamp}`,
                    FirstName: 'Dup',
                    LastName: 'Conflict',
                    Email: dupEmail,
                });

                const { Result, Report } = await runUserEmployeeSyncAction(ctx, {
                    DryRun: false,
                    IncludeEmployees: false,
                    SyncInactiveStatus: true,
                });
                Assert(Result.Success, `conflict run should succeed safely: ${Result.Message ?? 'unknown'}`);
                const conflict = Report.Conflicts.find(
                    (c) => c.Code === 'AMBIGUOUS_EMAIL_MATCH' && UUIDsEqual(c.SourceID, conflictUser!.ID),
                );
                Assert(!!conflict, 'expected AMBIGUOUS_EMAIL_MATCH conflict for user with duplicate People emails');

                // Neither Person was linked and no 3rd duplicate Person was created
                const peopleAfter = await FindRows<{ ID: string; LinkedUserID: string | null }>(
                    ctx,
                    COMMON_ENTITIES.Person,
                    `Email = '${Quote(dupEmail)}'`,
                    ['ID', 'LinkedUserID'],
                );
                AssertEqual(peopleAfter.length, 2, 'conflict must not create a 3rd duplicate Person');
                Assert(
                    peopleAfter.every((p) => p.LinkedUserID === null),
                    'conflict must not link either ambiguous Person',
                );
            } finally {
                if (personB?.IsSaved) await personB.Delete();
                if (personA?.IsSaved) await personA.Delete();
                if (conflictUser?.IsSaved) await conflictUser.Delete();
            }
        },
    },
    {
        Id: 'user-employee-person-sync.UES4',
        Name: 'UES4 — Scheduled Job ships Disabled (opt-in) and SyncInactiveStatus aligns Inactive while preserving Deceased',
        RequiresMutation: true,
        Fn: async (ctx) => {
            const stamp = Date.now();
            const inactiveEmail = `ues4.inactive.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            const deceasedEmail = `ues4.deceased.${stamp}@${WORLD_EMAIL_DOMAIN}`;
            let inactiveUser: MJUserEntity | null = null;
            let deceasedUser: MJUserEntity | null = null;
            let inactivePerson: mjBizAppsCommonPersonEntity | null = null;
            let deceasedPerson: mjBizAppsCommonPersonEntity | null = null;

            try {
                // 1. Verify opt-in Scheduled Job metadata ships Disabled (when synced)
                if (ctx.Provider.EntityByName(COMMON_ENTITIES.ScheduledJob)) {
                    const jobs = await FindRows<{ ID: string; Name: string; Status: string }>(
                        ctx,
                        COMMON_ENTITIES.ScheduledJob,
                        `ID = '${Quote(SYNC_USERS_EMPLOYEES_JOB_ID)}'`,
                        ['ID', 'Name', 'Status'],
                    );
                    if (jobs.length === 1) {
                        AssertEqual(jobs[0].Status, 'Disabled', 'opt-in sync Scheduled Job must ship Disabled');
                    }
                }

                // 2. Deactivated linked User -> Active Person becomes Inactive; Deceased Person remains Deceased
                inactiveUser = await createTestUser(ctx, {
                    Name: `Inactive Staff ${stamp}`,
                    FirstName: 'Inactive',
                    LastName: 'Staff',
                    Email: inactiveEmail,
                    IsActive: false,
                });
                deceasedUser = await createTestUser(ctx, {
                    Name: `Deceased Staff ${stamp}`,
                    FirstName: 'Deceased',
                    LastName: 'Staff',
                    Email: deceasedEmail,
                    IsActive: false,
                });

                inactivePerson = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                inactivePerson.NewRecord();
                inactivePerson.FirstName = 'Inactive';
                inactivePerson.LastName = 'Staff';
                inactivePerson.Email = inactiveEmail;
                inactivePerson.Status = 'Active';
                inactivePerson.LinkedUserID = inactiveUser.ID;
                await RequireSave(inactivePerson, 'UES4 inactive-user linked Person');

                deceasedPerson = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                deceasedPerson.NewRecord();
                deceasedPerson.FirstName = 'Deceased';
                deceasedPerson.LastName = 'Staff';
                deceasedPerson.Email = deceasedEmail;
                deceasedPerson.Status = 'Deceased';
                deceasedPerson.LinkedUserID = deceasedUser.ID;
                await RequireSave(deceasedPerson, 'UES4 deceased linked Person');

                const { Result } = await runUserEmployeeSyncAction(ctx, {
                    DryRun: false,
                    IncludeEmployees: false,
                    SyncInactiveStatus: true,
                });
                Assert(Result.Success, `SyncInactiveStatus run failed: ${Result.Message ?? 'unknown'}`);

                const reloadedInactive = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                await LoadById(reloadedInactive, inactivePerson.ID);
                AssertEqual(reloadedInactive.Status, 'Inactive', 'deactivated linked User must transition Person to Inactive');

                const reloadedDeceased = await ctx.Provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
                    COMMON_ENTITIES.Person,
                    ctx.User,
                );
                await LoadById(reloadedDeceased, deceasedPerson.ID);
                AssertEqual(reloadedDeceased.Status, 'Deceased', 'Deceased Person status must never be overwritten');
            } finally {
                if (deceasedPerson?.IsSaved) await deceasedPerson.Delete();
                if (inactivePerson?.IsSaved) await inactivePerson.Delete();
                if (deceasedUser?.IsSaved) await deceasedUser.Delete();
                if (inactiveUser?.IsSaved) await inactiveUser.Delete();
            }
        },
    },
];

for (const check of checks) {
    IntegrationCheckRegistry.Instance.Register(check);
}

IntegrationCheckRegistry.Instance.RegisterLifecycle('user-employee-person-sync', {
    Setup: async () => {},
    Teardown: async () => {},
});

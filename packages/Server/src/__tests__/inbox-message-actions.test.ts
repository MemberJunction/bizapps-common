import { describe, expect, it, vi } from 'vitest';
import {
    BaseEntity,
    type DatabaseProviderBase,
    type IMetadataProvider,
    type RunViewParams,
    type UserInfo,
} from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import {
    BaseInboxMessageAction,
    LinkMessageToOrganizationAction,
    LinkMessageToPersonAction,
    LoadBizAppsCommonInboxMessageActions,
    LogPersonCommunicationAction,
    type InboxCreateConfirmedLinkParams,
    type InboxCreatedLinkRef,
    type InboxMessageActionContext,
} from '../custom/inbox-message-actions.js';

const USER_CLAIRE: UserInfo = {
    ID: '11111111-1111-4111-8111-111111111111',
    Name: 'Claire Dubois',
    Email: 'claire.dubois@morecheese.example',
} as UserInfo;

const USER_RESTRICTED: UserInfo = {
    ID: '22222222-2222-4222-8222-222222222222',
    Name: 'Restricted Intern',
    Email: 'intern@morecheese.example',
} as UserInfo;

const PERSON_HENRI_ID = '33333333-3333-4333-8333-333333333333';
const ORG_CREAMERY_ID = '44444444-4444-4444-8444-444444444444';
const ORG_GUILD_ID = '55555555-5555-4555-8555-555555555555';
const THREAD_ID = '66666666-6666-4666-8666-666666666666';
const MESSAGE_ID = '77777777-7777-4777-8777-777777777777';
const ACTIVITY_TYPE_EMAIL_ID = '88888888-8888-4888-8888-888888888888';
const ENTITY_ID_PEOPLE = '99999999-9999-4999-8999-999999999901';
const ENTITY_ID_ORGS = '99999999-9999-4999-8999-999999999902';
const ENTITY_ID_CONTACT_METHODS = '99999999-9999-4999-8999-999999999903';
const ENTITY_ID_RELATIONSHIPS = '99999999-9999-4999-8999-999999999904';
const ENTITY_ID_ACTIVITIES = '99999999-9999-4999-8999-999999999905';
const ENTITY_ID_ACTIVITY_LINKS = '99999999-9999-4999-8999-999999999906';
const ENTITY_ID_ACTIVITY_TYPES = '99999999-9999-4999-8999-999999999907';

interface MockSavedRecord {
    EntityName: string;
    Fields: Record<string, unknown>;
}

interface MockProviderHarness {
    Provider: IMetadataProvider;
    RunViewCalls: Array<{ Params: RunViewParams; User: UserInfo | undefined }>;
    SavedRecords: MockSavedRecord[];
    Transactions: { Begun: number; Committed: number; RolledBack: number };
}

function createMockProvider(
    resolver: (params: RunViewParams, user: UserInfo | undefined) => unknown[],
    options: { Transactional?: boolean } = {},
): MockProviderHarness {
    const entityMeta = [
        { ID: ENTITY_ID_PEOPLE, Name: 'MJ_BizApps_Common: People' },
        { ID: ENTITY_ID_ORGS, Name: 'MJ_BizApps_Common: Organizations' },
        { ID: ENTITY_ID_CONTACT_METHODS, Name: 'MJ_BizApps_Common: Contact Methods' },
        { ID: ENTITY_ID_RELATIONSHIPS, Name: 'MJ_BizApps_Common: Relationships' },
        { ID: ENTITY_ID_ACTIVITIES, Name: 'MJ_BizApps_Common: Activities' },
        { ID: ENTITY_ID_ACTIVITY_LINKS, Name: 'MJ_BizApps_Common: Activity Links' },
        { ID: ENTITY_ID_ACTIVITY_TYPES, Name: 'MJ_BizApps_Common: Activity Types' },
    ];
    const runViewCalls: Array<{ Params: RunViewParams; User: UserInfo | undefined }> = [];
    const savedRecords: MockSavedRecord[] = [];
    const transactions = { Begun: 0, Committed: 0, RolledBack: 0 };
    let seq = 1;

    const runView = async (params: RunViewParams, user?: UserInfo) => {
        runViewCalls.push({ Params: params, User: user });
        return {
            Success: true,
            Results: resolver(params, user),
            ErrorMessage: '',
            TotalRowCount: 0,
            RowCount: 0,
            ExecutionTime: 1,
            UserViewRunID: '',
        };
    };

    const providerObj: Record<string, unknown> = {
        Entities: entityMeta,
        EntityByName: (name: string) =>
            entityMeta.find((e) => e.Name.toLowerCase() === name.trim().toLowerCase()) ?? null,
        RunView: runView,
        RunViews: async (paramsList: RunViewParams[], user?: UserInfo) =>
            Promise.all(paramsList.map((p) => runView(p, user))),
        GetEntityObject: async (entityName: string) => {
            const fields: Record<string, unknown> = {
                ID: `aaaaaaa0-aaaa-4aaa-8aaa-aaaaaaaa000${seq++}`,
            };
            const proxy = new Proxy(
                {
                    NewRecord: () => true,
                    Save: async () => {
                        savedRecords.push({ EntityName: entityName, Fields: { ...fields } });
                        return true;
                    },
                    Get: (k: string) => fields[k],
                    Set: (k: string, v: unknown) => {
                        fields[k] = v;
                    },
                    LatestResult: { Success: true, CompleteMessage: '' },
                },
                {
                    get(target, prop: string) {
                        if (prop in target) return (target as Record<string, unknown>)[prop];
                        return fields[prop];
                    },
                    set(target, prop: string, value: unknown) {
                        if (prop in target) {
                            (target as Record<string, unknown>)[prop] = value;
                            return true;
                        }
                        fields[prop] = value;
                        return true;
                    },
                },
            );
            return proxy as unknown as BaseEntity;
        },
    };

    if (options.Transactional !== false) {
        providerObj.BeginEntityTransaction = async () => {
            transactions.Begun += 1;
            return {
                Commit: async () => {
                    transactions.Committed += 1;
                },
                Rollback: async () => {
                    transactions.RolledBack += 1;
                },
            };
        };
    }

    return {
        Provider: providerObj as unknown as DatabaseProviderBase,
        RunViewCalls: runViewCalls,
        SavedRecords: savedRecords,
        Transactions: transactions,
    };
}

function createBaseContext(
    provider: IMetadataProvider,
    overrides: Partial<InboxMessageActionContext> = {},
): InboxMessageActionContext {
    return {
        Provider: provider,
        ContextUser: USER_CLAIRE,
        Thread: {
            ID: THREAD_ID,
            Subject: 'Artisan Creamery 2027 ICF Renewal',
        },
        Message: {
            ID: MESSAGE_ID,
            Direction: 'Inbound',
            SentAt: new Date('2026-12-20T14:30:00.000Z'),
        },
        Sender: {
            Name: 'Henri Dubois',
            Address: 'henri.dubois@artisan-creamery.example',
            Role: 'From',
        },
        Participants: [
            { Name: 'Henri Dubois', Address: 'henri.dubois@artisan-creamery.example', Role: 'From' },
            { Name: 'Claire Dubois', Address: 'claire.dubois@morecheese.example', Role: 'To' },
        ],
        LinkedRecords: [],
        CreateConfirmedLink: vi.fn(
            async (params: InboxCreateConfirmedLinkParams): Promise<InboxCreatedLinkRef> => ({
                LinkID: 'bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb',
                EntityID:
                    params.EntityName === 'MJ_BizApps_Common: People'
                        ? ENTITY_ID_PEOPLE
                        : ENTITY_ID_ORGS,
                EntityName: params.EntityName,
                RecordID: params.RecordID,
                DisplayName: params.DisplayName ?? null,
            }),
        ),
        ...overrides,
    };
}

describe('BizApps Common Axis 5 Inbox Message Actions', () => {
    it('registers all 3 actions with MJGlobal ClassFactory under BaseInboxMessageAction', () => {
        LoadBizAppsCommonInboxMessageActions();
        const regs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseInboxMessageAction);
        const keys = regs.map((r) => r.Key);
        expect(keys).toContain('Common.LinkMessageToPerson');
        expect(keys).toContain('Common.LinkMessageToOrganization');
        expect(keys).toContain('Common.LogPersonCommunication');
    });

    describe('LinkMessageToPersonAction', () => {
        it('matches sender email via Contact Methods / People under ctx.ContextUser and creates confirmed link', async () => {
            const harness = createMockProvider((params, user) => {
                if (user?.ID !== USER_CLAIRE.ID) return [];
                if (params.EntityName === 'MJ_BizApps_Common: Contact Methods') {
                    return [{ PersonID: PERSON_HENRI_ID, Value: 'henri.dubois@artisan-creamery.example' }];
                }
                if (
                    params.EntityName === 'MJ_BizApps_Common: People' &&
                    typeof params.ExtraFilter === 'string' &&
                    params.ExtraFilter.includes(PERSON_HENRI_ID)
                ) {
                    return [
                        {
                            ID: PERSON_HENRI_ID,
                            DisplayName: 'Henri Dubois',
                            Title: 'Head Affineur',
                            CurrentOrganizationName: 'Artisan Creamery',
                            Email: 'henri@artisan-creamery.example',
                        },
                    ];
                }
                return [];
            });

            const action = new LinkMessageToPersonAction();
            const ctx = createBaseContext(harness.Provider);
            const offers = await action.Evaluate(ctx);

            expect(offers).toHaveLength(1);
            expect(offers[0]).toMatchObject({
                OfferID: `link-person:${PERSON_HENRI_ID}`,
                ActionKey: 'Common.LinkMessageToPerson',
                Label: 'Link to Person: Henri Dubois',
                Subtitle: 'Head Affineur · Artisan Creamery',
                AppName: 'Common',
                Group: 'Link',
            });
            expect(offers[0].InputFields).toBeUndefined();
            expect(harness.RunViewCalls.every((c) => c.User?.ID === USER_CLAIRE.ID)).toBe(true);
            // Verify index-friendly filters (no vwPeople.PrimaryEmail scan or LOWER() index defeat)
            const peopleLookup = harness.RunViewCalls.find(
                (c) =>
                    c.Params.EntityName === 'MJ_BizApps_Common: People' &&
                    typeof c.Params.ExtraFilter === 'string' &&
                    c.Params.ExtraFilter.includes('Email ='),
            );
            const cmLookup = harness.RunViewCalls.find(
                (c) => c.Params.EntityName === 'MJ_BizApps_Common: Contact Methods',
            );
            expect(peopleLookup?.Params.ExtraFilter).toBe(
                "Email = 'henri.dubois@artisan-creamery.example'",
            );
            expect(cmLookup?.Params.ExtraFilter).toBe(
                "Value = 'henri.dubois@artisan-creamery.example' AND PersonID IS NOT NULL",
            );

            const exec = await action.Execute(ctx, offers[0].OfferID);
            expect(exec.Success).toBe(true);
            expect(exec.RefreshConnectedRecords).toBe(true);
            expect(exec.CreatedLinks).toHaveLength(1);
            expect(exec.CreatedLinks?.[0]).toMatchObject({
                EntityName: 'MJ_BizApps_Common: People',
                RecordID: PERSON_HENRI_ID,
                DisplayName: 'Henri Dubois',
            });
        });

        it('skips people already linked (case-insensitive UUID) and hides restricted records under RLS', async () => {
            const harness = createMockProvider((params, user) => {
                if (user?.ID === USER_RESTRICTED.ID) return [];
                if (params.EntityName === 'MJ_BizApps_Common: People') {
                    return [{ ID: PERSON_HENRI_ID.toUpperCase(), DisplayName: 'Henri Dubois' }];
                }
                return [];
            });

            const action = new LinkMessageToPersonAction();

            // Already linked with lowercase UUID vs uppercase DB UUID
            const alreadyLinkedCtx = createBaseContext(harness.Provider, {
                LinkedRecords: [
                    {
                        LinkID: 'link-1',
                        EntityID: ENTITY_ID_PEOPLE,
                        EntityName: 'MJ_BizApps_Common: People',
                        RecordID: PERSON_HENRI_ID.toLowerCase(),
                        DisplayName: 'Henri Dubois',
                        LinkType: 'Private Link',
                    },
                ],
            });
            expect(await action.Evaluate(alreadyLinkedCtx)).toEqual([]);

            // Restricted caller cannot see Henri under RLS
            const restrictedCtx = createBaseContext(harness.Provider, {
                ContextUser: USER_RESTRICTED,
            });
            expect(await action.Evaluate(restrictedCtx)).toEqual([]);
        });
    });

    describe('LinkMessageToOrganizationAction', () => {
        it('queries active organization relationships (both directions + CurrentOrganizationID) and links on click', async () => {
            const harness = createMockProvider((params, user) => {
                if (user?.ID !== USER_CLAIRE.ID) return [];
                if (params.EntityName === 'MJ_BizApps_Common: People') {
                    return [
                        {
                            ID: PERSON_HENRI_ID,
                            DisplayName: 'Henri Dubois',
                            CurrentOrganizationID: ORG_CREAMERY_ID,
                            CurrentOrganizationName: 'Artisan Creamery',
                            CurrentJobTitle: 'Head Affineur',
                        },
                    ];
                }
                if (params.EntityName === 'MJ_BizApps_Common: Relationships') {
                    return [
                        {
                            FromOrganizationID: ORG_GUILD_ID,
                            ToPersonID: PERSON_HENRI_ID,
                            Title: 'Board Member',
                            Status: 'Active',
                            EndDate: null,
                        },
                    ];
                }
                if (params.EntityName === 'MJ_BizApps_Common: Organizations') {
                    if (
                        typeof params.ExtraFilter === 'string' &&
                        params.ExtraFilter.includes(ORG_CREAMERY_ID) &&
                        params.ExtraFilter.includes('ID =')
                    ) {
                        return [{ ID: ORG_CREAMERY_ID, Name: 'Artisan Creamery' }];
                    }
                    return [
                        {
                            ID: ORG_CREAMERY_ID,
                            Name: 'Artisan Creamery',
                            OrganizationType: 'Producer',
                            WebsiteDomain: 'artisan-creamery.example',
                        },
                        {
                            ID: ORG_GUILD_ID,
                            Name: 'International Cheese Federation',
                            OrganizationType: 'Association',
                        },
                    ];
                }
                return [];
            });

            const action = new LinkMessageToOrganizationAction();
            expect(action.TriggerEntityNames).toEqual(['MJ_BizApps_Common: People']);

            const ctx = createBaseContext(harness.Provider, {
                LinkedRecords: [
                    {
                        LinkID: 'link-p',
                        EntityID: ENTITY_ID_PEOPLE,
                        EntityName: 'MJ_BizApps_Common: People',
                        RecordID: PERSON_HENRI_ID,
                        DisplayName: 'Henri Dubois',
                        LinkType: 'Private Link',
                    },
                ],
            });

            const offers = await action.Evaluate(ctx);
            expect(offers.map((o) => o.Label)).toEqual([
                'Link to Organization: Artisan Creamery',
                'Link to Organization: International Cheese Federation',
            ]);
            expect(offers[0].Subtitle).toContain('Head Affineur');
            expect(offers[1].Subtitle).toContain('Board Member');
            const relCall = harness.RunViewCalls.find(
                (c) => c.Params.EntityName === 'MJ_BizApps_Common: Relationships',
            );
            expect(String(relCall?.Params.ExtraFilter)).toMatch(
                /AND Status = 'Active' AND \(EndDate IS NULL OR EndDate >= '\d{4}-\d{2}-\d{2}'\)/,
            );

            const exec = await action.Execute(ctx, `link-org:${ORG_CREAMERY_ID}`);
            expect(exec.Success).toBe(true);
            expect(exec.RefreshConnectedRecords).toBe(true);
            expect(exec.CreatedLinks?.[0]).toMatchObject({
                EntityName: 'MJ_BizApps_Common: Organizations',
                RecordID: ORG_CREAMERY_ID,
                DisplayName: 'Artisan Creamery',
            });
        });

        it('omits organizations already linked to the thread', async () => {
            const harness = createMockProvider((params) => {
                if (params.EntityName === 'MJ_BizApps_Common: People') {
                    return [
                        {
                            ID: PERSON_HENRI_ID,
                            DisplayName: 'Henri Dubois',
                            CurrentOrganizationID: ORG_CREAMERY_ID,
                        },
                    ];
                }
                return [];
            });

            const action = new LinkMessageToOrganizationAction();
            const ctx = createBaseContext(harness.Provider, {
                LinkedRecords: [
                    {
                        LinkID: 'link-p',
                        EntityID: ENTITY_ID_PEOPLE,
                        EntityName: 'MJ_BizApps_Common: People',
                        RecordID: PERSON_HENRI_ID,
                        DisplayName: 'Henri Dubois',
                        LinkType: 'Private Link',
                    },
                    {
                        LinkID: 'link-o',
                        EntityID: ENTITY_ID_ORGS,
                        EntityName: 'MJ_BizApps_Common: Organizations',
                        RecordID: ORG_CREAMERY_ID.toUpperCase(),
                        DisplayName: 'Artisan Creamery',
                        LinkType: 'Private Link',
                    },
                ],
            });

            expect(await action.Evaluate(ctx)).toEqual([]);
        });
    });

    describe('LogPersonCommunicationAction', () => {
        it('requires explicit ConfirmShare consent, never auto-copies body, and writes via ActivityWriter', async () => {
            const harness = createMockProvider((params) => {
                if (params.EntityName === 'MJ_BizApps_Common: Activity Types') {
                    return [{ ID: ACTIVITY_TYPE_EMAIL_ID }];
                }
                if (params.EntityName === 'MJ_BizApps_Common: Activities') {
                    return [];
                }
                return [];
            });

            const action = new LogPersonCommunicationAction();
            expect(action.TriggerEntityNames).toEqual([
                'MJ_BizApps_Common: People',
                'MJ_BizApps_Common: Organizations',
            ]);

            const ctx = createBaseContext(harness.Provider, {
                LinkedRecords: [
                    {
                        LinkID: 'link-p',
                        EntityID: ENTITY_ID_PEOPLE,
                        EntityName: 'MJ_BizApps_Common: People',
                        RecordID: PERSON_HENRI_ID,
                        DisplayName: 'Henri Dubois',
                        LinkType: 'Private Link',
                    },
                ],
            });

            const offers = await action.Evaluate(ctx);
            expect(offers).toHaveLength(1);
            expect(offers[0].Label).toBe('Log Communication on Henri Dubois');
            expect(offers[0].InputFields?.map((f) => f.Name)).toEqual([
                'Title',
                'Summary',
                'Visibility',
                'ConfirmShare',
            ]);
            const summaryField = offers[0].InputFields?.find((f) => f.Name === 'Summary');
            const consentField = offers[0].InputFields?.find((f) => f.Name === 'ConfirmShare');
            expect(summaryField?.DefaultValue).toBeUndefined();
            expect(consentField?.DefaultValue).toBe(false);
            expect(consentField?.Required).toBe(true);

            // Rejects execution when ConfirmShare is not explicitly true
            const refused = await action.Execute(ctx, offers[0].OfferID, {
                Title: 'Renewal call summary',
                Summary: 'Henri confirmed 2027 ICF renewal scope.',
                Visibility: 'Internal',
                ConfirmShare: false,
            });
            expect(refused.Success).toBe(false);
            expect(refused.ErrorMessage).toContain('Explicit confirmation');
            expect(harness.SavedRecords).toHaveLength(0);

            // Succeeds when ConfirmShare === true and writes Activity + ActivityLink via ActivityWriter
            const accepted = await action.Execute(ctx, offers[0].OfferID, {
                Title: 'Artisan Creamery 2027 ICF Renewal',
                Summary: 'Henri confirmed Artisan Creamery is ready to renew ICF membership.',
                Visibility: 'Internal',
                ConfirmShare: true,
            });
            expect(accepted.Success).toBe(true);
            expect(accepted.RefreshConnectedRecords).toBe(false);
            expect(accepted.CreatedRecordEntityName).toBe('MJ_BizApps_Common: Activities');
            expect(accepted.CreatedRecordID).toBeTruthy();
            expect(harness.Transactions.Begun).toBe(1);
            expect(harness.Transactions.Committed).toBe(1);

            const activitySave = harness.SavedRecords.find(
                (r) => r.EntityName === 'MJ_BizApps_Common: Activities',
            );
            const linkSave = harness.SavedRecords.find(
                (r) => r.EntityName === 'MJ_BizApps_Common: Activity Links',
            );
            expect(activitySave?.Fields.Title).toBe('Artisan Creamery 2027 ICF Renewal');
            expect(activitySave?.Fields.Description).toBe(
                'Henri confirmed Artisan Creamery is ready to renew ICF membership.',
            );
            expect(activitySave?.Fields.Source).toBe('Manual');
            expect(activitySave?.Fields.Visibility).toBe('Internal');
            expect(linkSave?.Fields.EntityID).toBe(ENTITY_ID_PEOPLE);
            expect(linkSave?.Fields.RecordID).toBe(PERSON_HENRI_ID);
            expect(linkSave?.Fields.Role).toBe('Regarding');

            // Rejects invalid Visibility (fails closed rather than silently defaulting to Internal)
            const invalidVis = await action.Execute(ctx, offers[0].OfferID, {
                Title: 'Invalid visibility note',
                Summary: 'Should not save.',
                Visibility: 'private',
                ConfirmShare: true,
            });
            expect(invalidVis.Success).toBe(false);
            expect(invalidVis.ErrorMessage).toContain('Timeline Visibility');

            // Second distinct note on the same message/person produces a distinct ExternalID (never silently dropped)
            const secondNote = await action.Execute(ctx, offers[0].OfferID, {
                Title: 'Follow-up pricing note',
                Summary: 'Henri requested Lyon cave showcase confirmation as well.',
                Visibility: 'Private',
                ConfirmShare: true,
            });
            expect(secondNote.Success).toBe(true);
            const activitySaves = harness.SavedRecords.filter(
                (r) => r.EntityName === 'MJ_BizApps_Common: Activities',
            );
            expect(activitySaves).toHaveLength(2);
            expect(activitySaves[0].Fields.ExternalID).not.toBe(activitySaves[1].Fields.ExternalID);
            expect(String(activitySaves[0].Fields.ExternalID)).toContain(USER_CLAIRE.ID.toLowerCase());
        });
    });
});

import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { EntityInfo, RunViewParams, UserInfo } from '@memberjunction/core';
import { LoadExternalIdentityDrivers } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    runViewHandler: vi.fn(),
    runViewsHandler: vi.fn(),
    entityFactory: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    class MockRunView {
        public static FromMetadataProvider(): MockRunView {
            return new MockRunView();
        }
        public async RunView(params: RunViewParams, user?: UserInfo) {
            return H.runViewHandler(params, user);
        }
        public async RunViews(params: RunViewParams[], user?: UserInfo) {
            return H.runViewsHandler(params, user);
        }
    }
    return {
        ...actual,
        RunView: MockRunView,
    };
});

import {
    CommonExternalIdentityEntityStore,
    EXTERNAL_IDENTITY_ENTITIES,
} from '../custom/external-identity-entity-store.js';
import type { CommonMoverSyncProvider } from '../custom/apollo-mover-sync-adapter.js';

const USER = { ID: '11111111-1111-1111-1111-111111111111', Name: 'Admin' } as UserInfo;
const APOLLO_TYPE_ID = '630DFDF0-6DCB-4010-AED4-9EA04DD20FA5';
const PERSON_A = 'AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA1';
const PERSON_B = 'AAAAAAAA-AAAA-AAAA-AAAA-AAAAAAAAAAA2';
const EXT_ROW_ID = 'EEEEEEEE-EEEE-EEEE-EEEE-EEEEEEEEEEE1';

function createProvider(): CommonMoverSyncProvider {
    return {
        CurrentUser: USER,
        GetEntityObject: H.entityFactory,
        EntityByName: (name: string) => ({ ID: '00000000-0000-0000-0000-000000000001', Name: name }) as unknown as EntityInfo,
    } as unknown as CommonMoverSyncProvider;
}

describe('CommonExternalIdentityEntityStore', () => {
    beforeEach(() => {
        vi.clearAllMocks();
        LoadExternalIdentityDrivers();
    });

    it('finds person IDs by normalized Apollo external ID', async () => {
        H.runViewHandler
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    {
                        ID: APOLLO_TYPE_ID,
                        Code: 'Apollo',
                        Name: 'Apollo',
                        DriverClass: 'ApolloExternalIdentityDriver',
                        BaseURL: 'https://app.apollo.io',
                        IsActive: true,
                    },
                ],
            })
            .mockResolvedValueOnce({
                Success: true,
                Results: [{ ID: EXT_ROW_ID, PersonID: PERSON_A, ExternalID: 'apollo_42', MatchStatus: 'Matched' }],
            });

        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const ids = await store.FindPersonIDsByExternalID('https://app.apollo.io/#/people/apollo_42', 'Apollo');
        expect(ids).toEqual([PERSON_A]);
    });

    it('refuses to hijack an external ID already matched to another person', async () => {
        H.runViewHandler.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: APOLLO_TYPE_ID,
                    Code: 'Apollo',
                    Name: 'Apollo',
                    DriverClass: 'ApolloExternalIdentityDriver',
                    BaseURL: 'https://app.apollo.io',
                    IsActive: true,
                },
            ],
        });
        H.runViewsHandler.mockResolvedValueOnce([
            {
                Success: true,
                Results: [{ ID: EXT_ROW_ID, PersonID: PERSON_B, ExternalID: 'apollo_42', MatchStatus: 'Matched' }],
            },
            { Success: true, Results: [] },
        ]);

        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const ok = await store.UpsertMatchedIdentity({
            PersonID: PERSON_A,
            ExternalID: 'apollo_42',
            SourceSystem: 'Apollo',
            ObservedAt: new Date('2027-01-01T00:00:00Z'),
        });

        expect(ok).toBe(false);
        expect(H.entityFactory).not.toHaveBeenCalled();
    });

    it('creates a new matched ExternalIdentity with driver-constructed ExternalURL', async () => {
        H.runViewHandler.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: APOLLO_TYPE_ID,
                    Code: 'Apollo',
                    Name: 'Apollo',
                    DriverClass: 'ApolloExternalIdentityDriver',
                    BaseURL: 'https://app.apollo.io',
                    IsActive: true,
                },
            ],
        });
        H.runViewsHandler.mockResolvedValueOnce([
            { Success: true, Results: [] },
            { Success: true, Results: [] },
        ]);

        const savedState: Record<string, unknown> = {};
        const mockEntity = {
            NewRecord: vi.fn(),
            Save: vi.fn().mockResolvedValue(true),
            set ExternalIdentityTypeID(v: string) {
                savedState.ExternalIdentityTypeID = v;
            },
            set PersonID(v: string | null) {
                savedState.PersonID = v;
            },
            set OrganizationID(v: string | null) {
                savedState.OrganizationID = v;
            },
            set ExternalID(v: string) {
                savedState.ExternalID = v;
            },
            set MatchStatus(v: string) {
                savedState.MatchStatus = v;
            },
            get ExternalURL(): string | null {
                return (savedState.ExternalURL as string | null) ?? null;
            },
            set ExternalURL(v: string | null) {
                savedState.ExternalURL = v;
            },
            set LastEnrichedAt(v: Date | null) {
                savedState.LastEnrichedAt = v;
            },
        };
        H.entityFactory.mockResolvedValue(mockEntity);

        const observedAt = new Date('2027-01-01T10:00:00Z');
        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const ok = await store.UpsertMatchedIdentity({
            PersonID: PERSON_A,
            ExternalID: 'apollo_99',
            SourceSystem: 'Apollo',
            ObservedAt: observedAt,
        });

        expect(ok).toBe(true);
        expect(H.entityFactory).toHaveBeenCalledWith(EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity, USER);
        expect(savedState.ExternalIdentityTypeID).toBe(APOLLO_TYPE_ID);
        expect(savedState.PersonID).toBe(PERSON_A);
        expect(savedState.OrganizationID).toBeNull();
        expect(savedState.ExternalID).toBe('apollo_99');
        expect(savedState.ExternalURL).toBe('https://app.apollo.io/#/people/apollo_99');
        expect(savedState.LastEnrichedAt).toEqual(observedAt);
    });

    it('resolves matched ExternalIdentityID for a person by provider code', async () => {
        H.runViewHandler
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    {
                        ID: APOLLO_TYPE_ID,
                        Code: 'Apollo',
                        Name: 'Apollo',
                        DriverClass: 'ApolloExternalIdentityDriver',
                        BaseURL: 'https://app.apollo.io',
                        IsActive: true,
                    },
                ],
            })
            .mockResolvedValueOnce({
                Success: true,
                Results: [{ ID: EXT_ROW_ID }],
            });

        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const resolved = await store.FindMatchedIdentityIDForPerson(PERSON_A, 'Apollo');
        expect(resolved).toBe(EXT_ROW_ID);
    });

    it('refuses to override an explicitly Rejected external identity for the same person', async () => {
        H.runViewHandler.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: APOLLO_TYPE_ID,
                    Code: 'Apollo',
                    Name: 'Apollo',
                    DriverClass: 'ApolloExternalIdentityDriver',
                    BaseURL: 'https://app.apollo.io',
                    IsActive: true,
                },
            ],
        });
        H.runViewsHandler.mockResolvedValueOnce([
            {
                Success: true,
                Results: [{ ID: EXT_ROW_ID, PersonID: PERSON_A, ExternalID: 'apollo_42', MatchStatus: 'Rejected' }],
            },
            { Success: true, Results: [] },
        ]);

        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const ok = await store.UpsertMatchedIdentity({
            PersonID: PERSON_A,
            ExternalID: 'apollo_42',
            SourceSystem: 'Apollo',
            ObservedAt: new Date('2027-01-01T00:00:00Z'),
        });
        expect(ok).toBe(false);
        expect(H.entityFactory).not.toHaveBeenCalled();
    });

    it('ranks populated LastEnrichedAt ahead of NULL timestamps in FindMatchedIdentityIDForPerson', async () => {
        const enrichedRowId = 'EEEEEEEE-EEEE-EEEE-EEEE-EEEEEEEEEEE2';
        H.runViewHandler
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    {
                        ID: APOLLO_TYPE_ID,
                        Code: 'Apollo',
                        Name: 'Apollo',
                        DriverClass: 'ApolloExternalIdentityDriver',
                        BaseURL: 'https://app.apollo.io',
                        IsActive: true,
                    },
                ],
            })
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    { ID: EXT_ROW_ID, LastEnrichedAt: null },
                    { ID: enrichedRowId, LastEnrichedAt: '2027-01-01T10:00:00Z' },
                ],
            });

        const store = new CommonExternalIdentityEntityStore(createProvider(), USER);
        const resolved = await store.FindMatchedIdentityIDForPerson(PERSON_A, 'Apollo');
        expect(resolved).toBe(enrichedRowId);
    });
});

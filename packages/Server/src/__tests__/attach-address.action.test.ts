import { describe, expect, it, vi, beforeEach } from 'vitest';
import type { ActionParam, RunActionParams } from '@memberjunction/actions-base';
import type { UserInfo } from '@memberjunction/core';

const H = vi.hoisted(() => ({
    runView: vi.fn(),
    beginTransaction: vi.fn(),
    commitTransaction: vi.fn(),
    rollbackTransaction: vi.fn(),
    releaseIndependentInstance: vi.fn(),
    createdAddresses: [] as Array<Record<string, unknown>>,
    createdLinks: [] as Array<Record<string, unknown>>,
    loadedLinks: new Map<string, Record<string, unknown>>(),
    entities: [{ ID: 'entity-people-1', Name: 'MJ_BizApps_Common: People' }],
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    const ownProvider = {
        Entities: H.entities,
        EntityByName: (name: string) => H.entities.find((e) => e.Name.toLowerCase() === name.toLowerCase()),
        BeginEntityTransaction: vi.fn(),
        BeginTransaction: H.beginTransaction,
        CommitTransaction: H.commitTransaction,
        RollbackTransaction: H.rollbackTransaction,
        ReleaseIndependentInstance: H.releaseIndependentInstance,
        CreateIndependentInstance: async () => ownProvider,
        GetEntityObject: async (entityName: string) => {
            if (entityName === 'MJ_BizApps_Common: Addresses') {
                const record: Record<string, unknown> = {
                    ID: `addr-${H.createdAddresses.length + 1}`,
                    NewRecord: () => undefined,
                    Save: async () => {
                        H.createdAddresses.push(record);
                        return true;
                    },
                    LatestResult: {},
                };
                return record;
            }
            if (entityName === 'MJ_BizApps_Common: Address Links') {
                const record: Record<string, unknown> = {
                    ID: `link-${H.createdLinks.length + 1}`,
                    NewRecord: () => undefined,
                    Load: async (id: string) => {
                        const existing = H.loadedLinks.get(id);
                        if (!existing) return false;
                        Object.assign(record, existing);
                        return true;
                    },
                    Save: async () => {
                        if (H.loadedLinks.has(String(record.ID))) {
                            H.loadedLinks.set(String(record.ID), { ...record });
                        } else {
                            H.createdLinks.push(record);
                        }
                        return true;
                    },
                    LatestResult: {},
                };
                return record;
            }
            throw new Error(`Unexpected entity ${entityName}`);
        },
    };
    return {
        ...actual,
        LogError: vi.fn(),
        Metadata: { Provider: ownProvider },
        RunView: {
            FromMetadataProvider: () => ({
                RunView: H.runView,
            }),
        },
    };
});

import { AttachAddressAction, ParseAttachAddressParams } from '../custom/attach-address.action.js';
import type { ActionResultSimple } from '@memberjunction/actions-base';

type RunnableAction = { InternalRunAction(params: RunActionParams): Promise<ActionResultSimple> };

async function runAction(action: AttachAddressAction, params: RunActionParams): Promise<ActionResultSimple> {
    return (action as unknown as RunnableAction).InternalRunAction(params);
}

function makeParams(
    values: Record<string, unknown>,
    contextUser: UserInfo | null = { ID: 'user-1' } as UserInfo,
): RunActionParams {
    const Params: ActionParam[] = Object.entries(values).map(([Name, Value]) => ({
        Name,
        Value,
        Type: 'Input',
    })) as ActionParam[];
    return {
        Action: {} as RunActionParams['Action'],
        Params,
        Filters: [],
        ContextUser: contextUser ?? undefined,
    };
}

function outputValue(params: RunActionParams, name: string): unknown {
    return params.Params?.find((p) => p.Name === name)?.Value;
}

describe('ParseAttachAddressParams', () => {
    it('requires EntityName, RecordID, and at least one address field', () => {
        const res = ParseAttachAddressParams({});
        expect(res.Input).toBeNull();
        expect(res.Errors).toHaveLength(3);
    });

    it('accepts location-only addresses and defaults Country to US', () => {
        const res = ParseAttachAddressParams({
            EntityName: 'MJ_BizApps_Common: People',
            RecordID: 'person-1',
            City: 'Austin',
            StateProvince: 'TX',
            IsPrimary: 'true',
        });
        expect(res.Errors).toEqual([]);
        expect(res.Input).toMatchObject({
            EntityName: 'MJ_BizApps_Common: People',
            RecordID: 'person-1',
            Line1: null,
            City: 'Austin',
            StateProvince: 'TX',
            Country: 'US',
            IsPrimary: true,
        });
    });
});

describe('AttachAddressAction (#374)', () => {
    beforeEach(() => {
        H.runView.mockReset();
        H.beginTransaction.mockReset().mockResolvedValue(undefined);
        H.commitTransaction.mockReset().mockResolvedValue(undefined);
        H.rollbackTransaction.mockReset().mockResolvedValue(undefined);
        H.releaseIndependentInstance.mockReset().mockResolvedValue(undefined);
        H.createdAddresses.length = 0;
        H.createdLinks.length = 0;
        H.loadedLinks.clear();
    });

    it('creates a new Address and AddressLink in one transaction and sets outputs', async () => {
        H.runView
            // AddressType lookup
            .mockResolvedValueOnce({ Success: true, Results: [{ ID: 'type-home', Name: 'Home', DefaultRank: 1 }] })
            // Address dedupe lookup (no match)
            .mockResolvedValueOnce({ Success: true, Results: [] });

        const action = new AttachAddressAction();
        const params = makeParams({
            EntityName: 'MJ_BizApps_Common: People',
            RecordID: 'person-1',
            Line1: '100 Main St',
            City: 'Austin',
            StateProvince: 'TX',
            PostalCode: '78701',
            AddressType: 'Home',
        });

        const result = await runAction(action, params);

        expect(result.Success).toBe(true);
        expect(result.ResultCode).toBe('SUCCESS');
        expect(H.beginTransaction).toHaveBeenCalledTimes(1);
        expect(H.commitTransaction).toHaveBeenCalledTimes(1);
        expect(H.releaseIndependentInstance).toHaveBeenCalledTimes(1);
        expect(H.createdAddresses).toHaveLength(1);
        expect(H.createdLinks).toHaveLength(1);
        expect(H.createdLinks[0]).toMatchObject({
            AddressID: 'addr-1',
            EntityID: 'entity-people-1',
            RecordID: 'person-1',
            AddressTypeID: 'type-home',
            IsPrimary: false,
        });
        expect(outputValue(params, 'AddressID')).toBe('addr-1');
        expect(outputValue(params, 'AddressLinkID')).toBe('link-1');
        expect(outputValue(params, 'ReusedAddress')).toBe(false);
    });

    it('reuses an identical existing Address and demotes prior primary links when IsPrimary is true', async () => {
        H.loadedLinks.set('old-primary-link', { ID: 'old-primary-link', IsPrimary: true });
        H.runView
            // Address dedupe lookup (existing match)
            .mockResolvedValueOnce({ Success: true, Results: [{ ID: 'addr-existing' }] })
            // Existing primary links lookup
            .mockResolvedValueOnce({
                Success: true,
                Results: [
                    { ID: 'old-primary-link', AddressID: 'addr-0', AddressTypeID: 'type-home', IsPrimary: true },
                    { ID: 'link-1', AddressID: 'addr-existing', AddressTypeID: 'type-home', IsPrimary: true },
                ],
            });

        const action = new AttachAddressAction();
        const params = makeParams({
            EntityName: 'MJ_BizApps_Common: People',
            RecordID: 'person-1',
            Line1: '100 Main St',
            AddressTypeID: 'type-home',
            IsPrimary: true,
        });

        const result = await runAction(action, params);

        expect(result.Success).toBe(true);
        expect(H.createdAddresses).toHaveLength(0);
        expect(H.createdLinks).toHaveLength(1);
        expect(H.createdLinks[0]).toMatchObject({ AddressID: 'addr-existing', IsPrimary: true });
        expect(H.loadedLinks.get('old-primary-link')?.IsPrimary).toBe(false);
        expect(outputValue(params, 'ReusedAddress')).toBe(true);
    });

    it('returns VALIDATION_ERROR when ContextUser is missing or EntityName is unknown', async () => {
        const action = new AttachAddressAction();
        const noUser = await runAction(action, makeParams({ EntityName: 'MJ_BizApps_Common: People', RecordID: 'p1', Line1: '1 St' }, null));
        expect(noUser.Success).toBe(false);
        expect(noUser.ResultCode).toBe('VALIDATION_ERROR');

        const badEntity = await runAction(action, makeParams({ EntityName: 'Unknown: Entity', RecordID: 'p1', Line1: '1 St' }));
        expect(badEntity.Success).toBe(false);
        expect(badEntity.ResultCode).toBe('VALIDATION_ERROR');
    });
});

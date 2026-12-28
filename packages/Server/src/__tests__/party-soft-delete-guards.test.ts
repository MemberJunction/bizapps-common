import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import {
    BaseEntity,
    BaseEntityResult,
    CompositeKey,
    type EntityInfo,
    type IMetadataProvider,
    type RecordDependency,
    type UserInfo,
} from '@memberjunction/core';
import {
    OrganizationEntityServer,
    PersonEntityServer,
} from '@mj-biz-apps/common-core-entities-server';

/**
 * Unit tests for soft-delete & record-merge enablement on People and Organizations
 * (MemberJunction/bizapps-common#185, BlueCypress/bc-aidp-next-golive#249):
 *
 * 1. Application-level delete guards in `PersonEntityServer` and `OrganizationEntityServer`
 *    that replace the DB foreign-key guard lost when `DeleteType` changes from `Hard` to `Soft`.
 * 2. Metadata & migration contract checks verifying `DeleteType = 'Soft'`, `AllowDeleteAPI = true`,
 *    and `AllowRecordMerge = true` on both entities.
 */

const PEOPLE_ENTITY_ID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F';
const ORGS_ENTITY_ID = 'C70448F9-9792-41D7-A82C-784B66429D54';
const SALES_CONTACT_ENTITY_ID = '11111111-1111-1111-1111-111111111111';
const SALES_ACCOUNT_ENTITY_ID = '22222222-2222-2222-2222-222222222222';
const ORDERS_ENTITY_ID = '33333333-3333-3333-3333-333333333333';
const DEALS_ENTITY_ID = '44444444-4444-4444-4444-444444444444';
const RECORD_ID = '55555555-5555-5555-5555-555555555555';
const OTHER_RECORD_ID = '66666666-6666-6666-6666-666666666666';
const ACTING_USER = { ID: '77777777-7777-7777-7777-777777777777', Type: 'User' } as UserInfo;

function makeEntityInfo(
    id: string,
    name: string,
    parentID: string | null = null,
): EntityInfo {
    return {
        ID: id,
        Name: name,
        ParentID: parentID,
        PrimaryKeys: [{ Name: 'ID' }],
    } as unknown as EntityInfo;
}

const ENTITIES: EntityInfo[] = [
    makeEntityInfo(PEOPLE_ENTITY_ID, 'MJ_BizApps_Common: People'),
    makeEntityInfo(ORGS_ENTITY_ID, 'MJ_BizApps_Common: Organizations'),
    makeEntityInfo(SALES_CONTACT_ENTITY_ID, 'MJ_BizApps_Sales: Sales Contacts', PEOPLE_ENTITY_ID),
    makeEntityInfo(SALES_ACCOUNT_ENTITY_ID, 'MJ_BizApps_Sales: Sales Accounts', ORGS_ENTITY_ID),
    makeEntityInfo(ORDERS_ENTITY_ID, 'MJ_BizApps_Orders: Orders'),
    makeEntityInfo(DEALS_ENTITY_ID, 'MJ_BizApps_Sales: Deals'),
];

function makeProvider(
    getRecordDependencies: (
        entityName: string,
        key: CompositeKey,
        contextUser?: UserInfo,
    ) => Promise<RecordDependency[]>,
): IMetadataProvider {
    return {
        Entities: ENTITIES,
        EntityByName: (name: string) =>
            ENTITIES.find((e) => e.Name.toLowerCase() === name.toLowerCase()),
        GetRecordDependencies: getRecordDependencies,
    } as unknown as IMetadataProvider;
}

function makeDep(
    entityName: string,
    relatedEntityName: string,
    fieldName: string,
    recordID: string = OTHER_RECORD_ID,
    isSoftLink = false,
): RecordDependency {
    return {
        EntityName: entityName,
        RelatedEntityName: relatedEntityName,
        FieldName: fieldName,
        FieldDisplayName: fieldName,
        PrimaryKey: CompositeKey.FromKeyValuePair('ID', recordID),
        IsSoftLink: isSoftLink,
    };
}

function makeParty<T extends BaseEntity>(
    cls: { prototype: T },
    entityInfo: EntityInfo,
    provider: IMetadataProvider,
): { entity: T; results: BaseEntityResult[] } {
    const entity = Object.create(cls.prototype) as T;
    const results: BaseEntityResult[] = [];
    const pinned: Record<string, unknown> = {
        EntityInfo: entityInfo,
        PrimaryKey: CompositeKey.FromKeyValuePair('ID', RECORD_ID),
        ActiveUser: ACTING_USER,
        ProviderToUse: provider,
        RegisterResultHistoryEntry: (r: BaseEntityResult) => results.push(r),
    };
    for (const [name, value] of Object.entries(pinned)) {
        Object.defineProperty(entity, name, { value, writable: true, configurable: true });
    }
    return { entity, results };
}

let baseDelete: ReturnType<typeof vi.spyOn>;

beforeEach(() => {
    baseDelete = vi.spyOn(BaseEntity.prototype, 'Delete').mockResolvedValue(true);
});

afterEach(() => vi.restoreAllMocks());

describe('Party soft-delete dependency guards (#185, golive#249)', () => {
    const peopleInfo = ENTITIES[0];
    const orgsInfo = ENTITIES[1];

    it('allows PersonEntityServer.Delete() when no dependent records remain', async () => {
        const getDeps = vi.fn().mockResolvedValue([]);
        const { entity, results } = makeParty(PersonEntityServer, peopleInfo, makeProvider(getDeps));

        expect(await entity.Delete()).toBe(true);
        expect(getDeps).toHaveBeenCalledWith(peopleInfo.Name, entity.PrimaryKey, ACTING_USER);
        expect(baseDelete).toHaveBeenCalledOnce();
        expect(results).toHaveLength(0);
    });

    it('refuses PersonEntityServer.Delete() when dependent records exist across consuming apps', async () => {
        const getDeps = vi.fn().mockResolvedValue([
            makeDep(peopleInfo.Name, 'MJ_BizApps_Orders: Orders', 'BillToPersonID', '88888888-8888-8888-8888-888888888888'),
            makeDep(peopleInfo.Name, 'MJ_BizApps_Sales: Deals', 'PrimaryContactID', '99999999-9999-9999-9999-999999999999'),
            makeDep(peopleInfo.Name, 'MJ_BizApps_Orders: Orders', 'ShipToPersonID', 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa'),
        ]);
        const { entity, results } = makeParty(PersonEntityServer, peopleInfo, makeProvider(getDeps));

        expect(await entity.Delete()).toBe(false);
        expect(baseDelete).not.toHaveBeenCalled();
        expect(results).toHaveLength(1);
        expect(results[0].Type).toBe('delete');
        expect(results[0].Success).toBe(false);
        expect(results[0].Message).toContain('3 dependent record(s)');
        expect(results[0].Message).toContain('MJ_BizApps_Orders: Orders (2), MJ_BizApps_Sales: Deals (1)');
    });

    it('allows OrganizationEntityServer.Delete() when only an IS-A child shared-PK edge is returned', async () => {
        // BaseEntity.Delete() enforces IS-A child deletion protection directly; the guard must
        // not double-block shared-PK IS-A child edges during leaf-to-root cascades or MergeRecords.
        const getDeps = vi.fn().mockResolvedValue([
            makeDep(orgsInfo.Name, 'MJ_BizApps_Sales: Sales Accounts', 'ID', RECORD_ID),
        ]);
        const { entity, results } = makeParty(OrganizationEntityServer, orgsInfo, makeProvider(getDeps));

        expect(await entity.Delete()).toBe(true);
        expect(baseDelete).toHaveBeenCalledOnce();
        expect(results).toHaveLength(0);
    });

    it('ignores self-referencing links on the record itself but blocks links from other rows of the same entity', async () => {
        // Self-reference on the same record -> allowed
        const selfOnly = vi.fn().mockResolvedValue([
            makeDep(orgsInfo.Name, orgsInfo.Name, 'ParentID', RECORD_ID),
        ]);
        const { entity: selfOrg } = makeParty(OrganizationEntityServer, orgsInfo, makeProvider(selfOnly));
        expect(await selfOrg.Delete()).toBe(true);
        expect(baseDelete).toHaveBeenCalledOnce();

        // Child organization pointing to this organization -> refused
        baseDelete.mockClear();
        const childOrg = vi.fn().mockResolvedValue([
            makeDep(orgsInfo.Name, orgsInfo.Name, 'ParentID', OTHER_RECORD_ID),
        ]);
        const { entity: parentOrg, results } = makeParty(OrganizationEntityServer, orgsInfo, makeProvider(childOrg));
        expect(await parentOrg.Delete()).toBe(false);
        expect(baseDelete).not.toHaveBeenCalled();
        expect(results[0].Message).toContain('MJ_BizApps_Common: Organizations (1)');
    });

    it('blocks soft-delete on polymorphic soft links (e.g., Activity Links)', async () => {
        const getDeps = vi.fn().mockResolvedValue([
            makeDep(orgsInfo.Name, 'MJ_BizApps_Common: Activity Links', 'RecordID', OTHER_RECORD_ID, true),
        ]);
        const { entity, results } = makeParty(OrganizationEntityServer, orgsInfo, makeProvider(getDeps));

        expect(await entity.Delete()).toBe(false);
        expect(baseDelete).not.toHaveBeenCalled();
        expect(results[0].Message).toContain('MJ_BizApps_Common: Activity Links (1)');
    });

    it('fails closed when GetRecordDependencies throws', async () => {
        const getDeps = vi.fn().mockRejectedValue(new Error('transient SQL timeout'));
        const { entity, results } = makeParty(OrganizationEntityServer, orgsInfo, makeProvider(getDeps));

        expect(await entity.Delete()).toBe(false);
        expect(baseDelete).not.toHaveBeenCalled();
        expect(results).toHaveLength(1);
        expect(results[0].Message).toContain('dependency check failed (transient SQL timeout)');
    });
});

describe('People and Organizations soft-delete & merge metadata contract', () => {
    const repoRoot = resolve(__dirname, '../../../..');

    it('enables DeleteType = Soft, AllowDeleteAPI = true, and AllowRecordMerge = true in metadata/entities/.entities.json', () => {
        const raw = readFileSync(resolve(repoRoot, 'metadata/entities/.entities.json'), 'utf8');
        const entries = JSON.parse(raw) as Array<{
            primaryKey?: { ID?: string };
            fields?: Record<string, unknown>;
        }>;

        const people = entries.find((e) => e.primaryKey?.ID === '@lookup:MJ: Entities.Name=MJ_BizApps_Common: People');
        const orgs = entries.find((e) => e.primaryKey?.ID === '@lookup:MJ: Entities.Name=MJ_BizApps_Common: Organizations');

        expect(people?.fields?.DeleteType).toBe('Soft');
        expect(people?.fields?.AllowDeleteAPI).toBe(true);
        expect(people?.fields?.AllowRecordMerge).toBe(true);
        expect(people?.fields?.CascadeDeletes).toBe(false);
        expect(people?.fields?.AllowMultipleSubtypes).toBe(true);

        expect(orgs?.fields?.DeleteType).toBe('Soft');
        expect(orgs?.fields?.AllowDeleteAPI).toBe(true);
        expect(orgs?.fields?.AllowRecordMerge).toBe(true);
        expect(orgs?.fields?.CascadeDeletes).toBe(false);
        expect(orgs?.fields?.AllowMultipleSubtypes).toBe(true);
    });

    it('ships the soft-delete + record-merge migration with __mj_DeletedAt, filtered unique indexes, views, and soft spDelete SPs', () => {
        const sql = readFileSync(
            resolve(repoRoot, 'migrations/V202612281400__v7.2.x__Soft_Delete_And_Record_Merge_People_Organizations.sql'),
            'utf8',
        );

        expect(sql).toContain('ADD [__mj_DeletedAt] DATETIMEOFFSET NULL');
        expect(sql).toContain('WHERE [LinkedUserID] IS NOT NULL AND [__mj_DeletedAt] IS NULL');
        expect(sql).toContain('WHERE [LinkedCompanyID] IS NOT NULL AND [__mj_DeletedAt] IS NULL');
        expect(sql).toContain("SET [DeleteType] = N'Soft'");
        expect(sql).toContain('[AllowRecordMerge] = 1');
        expect(sql).toContain('o.[__mj_DeletedAt] IS NULL');
        expect(sql).toContain('p.[__mj_DeletedAt] IS NULL');
        expect(sql).toContain('CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganization]');
        expect(sql).toContain('CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePerson]');
        expect(sql).toContain('__mj_DeletedAt = GETUTCDATE()');
    });
});

import fs from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';

const REPO_ROOT = path.resolve(import.meta.dirname, '..', '..', '..', '..');
const TSQL_MIGRATION = path.join(
    REPO_ROOT,
    'migrations',
    'V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.sql',
);
const PG_MIGRATION = path.join(
    REPO_ROOT,
    'migrations-pg',
    'V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.pg.sql',
);
const HIERARCHY_META = path.join(REPO_ROOT, 'metadata', 'entities', '.entity-field-hierarchy-configurations.json');
const POLICY_META = path.join(REPO_ROOT, 'metadata', 'entity-access-policies', '.entity-access-policies.json');
const RLS_META = path.join(REPO_ROOT, 'metadata', 'row-level-security-filters', '.row-level-security-filters.json');
const UI_PERMS_META = path.join(REPO_ROOT, 'metadata', 'entities', '.activity-ui-create-permissions.json');
const SYNC_META = path.join(REPO_ROOT, 'metadata', '.mj-sync.json');

interface HierarchyConfigEntry {
    fields: { Name: string };
    relatedEntities: {
        'MJ: Entity Fields': Array<{
            primaryKey: { ID: string };
            fields: {
                Configuration: {
                    Hierarchy?: {
                        IsHierarchy?: boolean;
                        MaintainClosure?: boolean;
                        ClosureInheritanceScope?: string;
                        ClosureInheritanceCondition?: {
                            Field: string;
                            Op: string;
                            Values?: Array<string | number | boolean>;
                        };
                        MaxClosureDepth?: number;
                    };
                };
            };
        }>;
    };
}

interface EntityAccessPolicyEntry {
    primaryKey: { ID: string };
    fields: {
        EntityID: string;
        Name: string;
        PolicyKind: string;
        SourceEntityID: string | null;
        TargetRecordField: string;
        PrincipalSourceType: string | null;
        PrincipalIDField: string | null;
        VisibilityField: string | null;
        VisibilityTierMapJSON: string | null;
        DefaultMaxVisibilityTier: number;
        InheritUpHierarchy: boolean;
        PropagatesToLinked: boolean;
        CanRead: boolean;
        CanUpdate: boolean;
        CanDelete: boolean;
        CanShare: boolean;
        ParentEntityField: string | null;
        ConditionRulesJSON: string | null;
        IsActive: boolean;
        Sequence: number;
    };
}

interface RlsFilterEntry {
    primaryKey: { ID: string };
    fields: {
        Name: string;
        Description: string;
        FilterText: string;
        PlatformVariants: string;
    };
}

interface UiPermEntry {
    fields: { Name: string };
    relatedEntities: {
        'MJ: Entity Permissions': Array<{
            fields: {
                CanRead: number;
                CanCreate: number;
                ReadRLSFilterID?: string;
            };
        }>;
    };
}

describe('Record Access Slice 5A — bizapps-common', () => {
    it('configures MaintainClosure metadata on Person.SupervisorPersonID, Organization.ParentID, and Activity.ParentActivityID', () => {
        const entries = JSON.parse(fs.readFileSync(HIERARCHY_META, 'utf8')) as HierarchyConfigEntry[];
        const byEntity = new Map(entries.map((e) => [e.fields.Name, e]));

        const personField = byEntity.get('MJ_BizApps_Common: People')?.relatedEntities['MJ: Entity Fields'][0];
        expect(personField?.primaryKey.ID).toContain('Name=SupervisorPersonID');
        expect(personField?.fields.Configuration.Hierarchy).toEqual({
            IsHierarchy: true,
            MaintainClosure: true,
            ClosureInheritanceScope: 'Reporting',
            MaxClosureDepth: 32,
        });

        const orgField = byEntity.get('MJ_BizApps_Common: Organizations')?.relatedEntities['MJ: Entity Fields'][0];
        expect(orgField?.primaryKey.ID).toContain('Name=ParentID');
        expect(orgField?.fields.Configuration.Hierarchy).toEqual({
            IsHierarchy: true,
            MaintainClosure: true,
            ClosureInheritanceScope: 'Membership',
            MaxClosureDepth: 32,
        });

        const actField = byEntity.get('MJ_BizApps_Common: Activities')?.relatedEntities['MJ: Entity Fields'][0];
        expect(actField?.primaryKey.ID).toContain('Name=ParentActivityID');
        expect(actField?.fields.Configuration.Hierarchy).toEqual({
            IsHierarchy: true,
            MaintainClosure: true,
            ClosureInheritanceScope: 'Containment',
            ClosureInheritanceCondition: {
                Field: 'Visibility',
                Op: '<>',
                Values: ['Private'],
            },
            MaxClosureDepth: 32,
        });
    });

    it('declares strict zero-free-SQL EntityAccessPolicy metadata matching MJ Core S3 contracts', () => {
        const policies = JSON.parse(fs.readFileSync(POLICY_META, 'utf8')) as EntityAccessPolicyEntry[];
        expect(policies.length).toBe(2);

        const ownerPolicy = policies.find((p) => p.fields.PolicyKind === 'Owner');
        expect(ownerPolicy).toBeDefined();
        expect(ownerPolicy?.fields.EntityID).toBe('@lookup:MJ: Entities.Name=MJ_BizApps_Common: Activities');
        expect(ownerPolicy?.fields.PrincipalSourceType).toBe('User');
        expect(ownerPolicy?.fields.PrincipalIDField).toBe('LoggedByUserID');
        expect(ownerPolicy?.fields.VisibilityField).toBe('Visibility');
        expect(JSON.parse(ownerPolicy?.fields.VisibilityTierMapJSON ?? '{}')).toEqual({
            Private: 0,
            Internal: 1,
        });
        expect(ownerPolicy?.fields.InheritUpHierarchy).toBe(true);
        expect(ownerPolicy?.fields.PropagatesToLinked).toBe(false);
        expect('ConditionSQL' in (ownerPolicy?.fields ?? {})).toBe(false);

        const parentPolicy = policies.find((p) => p.fields.PolicyKind === 'ParentInherit');
        expect(parentPolicy).toBeDefined();
        expect(parentPolicy?.fields.ParentEntityField).toBe('ParentActivityID');
        expect(parentPolicy?.fields.PropagatesToLinked).toBe(true);
    });

    it('ships template-generated Native/Native RLS filters for Activities and Activity Links with zero vwPersonReportingChain references', () => {
        const filters = JSON.parse(fs.readFileSync(RLS_META, 'utf8')) as RlsFilterEntry[];
        expect(filters.length).toBe(2);

        const actFilter = filters.find((f) => f.fields.Name === 'Common: Accessible Activities');
        expect(actFilter).toBeDefined();
        expect(actFilter?.fields.FilterText).toContain('[__mj].[RecordAccessGrant]');
        expect(actFilter?.fields.FilterText).toContain('[__mj].[UserEffectivePrincipal]');
        expect(actFilter?.fields.FilterText).toContain('[__mj].[RecordHierarchyClosure]');
        expect(actFilter?.fields.FilterText).toContain('[al].[RecordUUID]');
        expect(actFilter?.fields.FilterText).toContain("'{{IsAnonymous}}'");
        expect(actFilter?.fields.FilterText).not.toContain('vwPersonReportingChain');

        const actVariants = JSON.parse(actFilter?.fields.PlatformVariants ?? '{}') as {
            FilterText?: { postgresql?: string };
            _meta?: { templateHash?: string; templateMarker?: string };
        };
        expect(actVariants._meta?.templateHash).toMatch(/^[a-f0-9]{64}$/);
        expect(actVariants._meta?.templateHash).toBe(
            '92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a',
        );
        expect(actVariants._meta?.templateMarker).toContain('@mj-rls-template-hash:');
        expect(actVariants.FilterText?.postgresql).toContain('"__mj"."UserEffectivePrincipal"');
        expect(actVariants.FilterText?.postgresql).toContain('"__mj_bizappscommon"."ActivityLink"');
        expect(actVariants.FilterText?.postgresql).not.toContain('"__mj_BizAppsCommon"');
        expect(actVariants.FilterText?.postgresql).not.toContain('vwPersonReportingChain');

        const linkFilter = filters.find((f) => f.fields.Name === 'Common: Accessible Activity Links');
        expect(linkFilter).toBeDefined();
        expect(linkFilter?.fields.FilterText).toContain('[ActivityLink].[RecordUUID]');
        expect(linkFilter?.fields.FilterText).toContain("N'sha256:'");
        expect(linkFilter?.fields.FilterText).not.toContain('vwPersonReportingChain');
        const linkVariants = JSON.parse(linkFilter?.fields.PlatformVariants ?? '{}') as {
            FilterText?: { postgresql?: string };
        };
        expect(linkVariants.FilterText?.postgresql).toContain('"ActivityLink"."RecordUUID"');
        expect(linkVariants.FilterText?.postgresql).toContain("'sha256:'");
        expect(linkVariants.FilterText?.postgresql).not.toContain('vwPersonReportingChain');

        // Verify UI role permission bindings and sync ordering
        const uiPerms = JSON.parse(fs.readFileSync(UI_PERMS_META, 'utf8')) as UiPermEntry[];
        const actPerm = uiPerms.find((u) => u.fields.Name === 'MJ_BizApps_Common: Activities');
        const linkPerm = uiPerms.find((u) => u.fields.Name === 'MJ_BizApps_Common: Activity Links');
        expect(actPerm?.relatedEntities['MJ: Entity Permissions'][0]?.fields.ReadRLSFilterID).toBe(
            '@lookup:MJ: Row Level Security Filters.Name=Common: Accessible Activities',
        );
        expect(linkPerm?.relatedEntities['MJ: Entity Permissions'][0]?.fields.ReadRLSFilterID).toBe(
            '@lookup:MJ: Row Level Security Filters.Name=Common: Accessible Activity Links',
        );

        const syncCfg = JSON.parse(fs.readFileSync(SYNC_META, 'utf8')) as { directoryOrder: string[] };
        const rlsIdx = syncCfg.directoryOrder.indexOf('row-level-security-filters');
        const entitiesIdx = syncCfg.directoryOrder.indexOf('entities');
        const policiesIdx = syncCfg.directoryOrder.indexOf('entity-access-policies');
        expect(rlsIdx).toBeGreaterThan(-1);
        expect(rlsIdx).toBeLessThan(entitiesIdx);
        expect(policiesIdx).toBeGreaterThan(entitiesIdx);
    });

    it('verifies dual-DB migration parity: computed RecordUUID, closure triggers, PrincipalGroupMember sync, and atomic backfill-before-flip', () => {
        const tsql = fs.readFileSync(TSQL_MIGRATION, 'utf8');
        const pg = fs.readFileSync(PG_MIGRATION, 'utf8');

        // Computed RecordUUID (with strict LEN=39 / LEN=36 guards) + filtered/partial index
        expect(tsql).toContain('TRY_CONVERT(');
        expect(tsql).toContain('LEN(LTRIM(RTRIM([RecordID]))) = 39');
        expect(tsql).toContain('PERSISTED');
        expect(tsql).toContain('IDX_ActivityLink_EntityID_RecordUUID');
        expect(tsql).toContain('WHERE [EntityID] IS NOT NULL;');
        expect(tsql).not.toContain('WHERE [RecordUUID] IS NOT NULL;');
        expect(pg).toContain('GENERATED ALWAYS AS');
        expect(pg).toContain('STORED');
        expect(pg).toContain('IDX_ActivityLink_EntityID_RecordUUID');
        expect(pg).toContain('WHERE "EntityID" IS NOT NULL;');
        expect(pg).not.toContain('WHERE "RecordUUID" IS NOT NULL;');

        // All 3 closure triggers + 5 PrincipalGroupMember triggers (incl. Employee/User live sync) + Activity EntityAccessPolicy trigger
        for (const trig of [
            'trgPerson_SupervisorPersonID_HierarchyClosure',
            'trgOrganization_ParentID_HierarchyClosure',
            'trgActivity_ParentActivityID_HierarchyClosure',
            'trgPerson_ProjectPrincipalGroupMember',
            'trgRelationship_ProjectPrincipalGroupMember',
            'trgOrganization_ProjectPrincipalGroupMember',
            'trgCommon_Employee_ProjectOrgPrincipalGroupMember',
            'trgCommon_User_ProjectOrgPrincipalGroupMember',
            'trgActivity_ProjectEntityAccessPolicy',
        ]) {
            expect(tsql).toContain(trig);
            expect(pg).toContain(trig);
        }

        // StartDate <= today and membership RelationshipType tightening
        expect(tsql).toContain('r.[StartDate] <= @TodayUtc');
        expect(tsql).toContain("rt.[Name] IN (N'Employee', N'Board Member', N'Member')");
        expect(pg).toContain('r."StartDate" <= v_today_utc');
        expect(pg).toContain("rt.\"Name\" IN ('Employee', 'Board Member', 'Member')");

        // Security context, anonymous exclusion, and lock/cycle protections
        expect(tsql).toContain("WITH EXECUTE AS N'mj_rls_trigger_exec'");
        expect(tsql).toContain('sp_getapplock');
        expect(tsql).toContain('273910DF-28F1-45C1-A8F8-6E9AD8E5F008');
        expect(pg).toContain('SECURITY DEFINER');
        expect(pg).toContain('fn_mj_rls_apply_hierarchy_closure_delta');
        expect(pg).toContain('273910DF-28F1-45C1-A8F8-6E9AD8E5F008');

        // Atomic backfill-before-flip ordering in both engines
        const tsqlBackfillIdx = tsql.indexOf('6e. Backfill Activity Owner RecordAccessGrant rows');
        const tsqlFlipIdx = tsql.indexOf("SET [RecordAccessModel] = N'RecordGrant'");
        expect(tsqlBackfillIdx).toBeGreaterThan(-1);
        expect(tsqlFlipIdx).toBeGreaterThan(tsqlBackfillIdx);
        expect(tsql).toContain('BEGIN TRANSACTION;');
        expect(tsql).toContain('COMMIT TRANSACTION;');

        const pgBackfillIdx = pg.indexOf('6e. Backfill Activity Owner RecordAccessGrant rows');
        const pgFlipIdx = pg.indexOf('SET "RecordAccessModel" = \'RecordGrant\'');
        expect(pgBackfillIdx).toBeGreaterThan(-1);
        expect(pgFlipIdx).toBeGreaterThan(pgBackfillIdx);
    });
});

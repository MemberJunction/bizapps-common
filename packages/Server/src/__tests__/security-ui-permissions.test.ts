import fs from 'node:fs';
import path from 'node:path';
import { describe, expect, it } from 'vitest';

const REPO_ROOT = path.resolve(import.meta.dirname, '..', '..', '..', '..');
const ENTITIES_DIR = path.join(REPO_ROOT, 'metadata', 'entities');
const RLS_DIR = path.join(REPO_ROOT, 'metadata', 'row-level-security-filters');
const SYNC_META = path.join(REPO_ROOT, 'metadata', '.mj-sync.json');
const SEC_UI_PERMS_PATH = path.join(ENTITIES_DIR, '.security-ui-permissions.json');
const RUN_DETAILS_PATH = path.join(ENTITIES_DIR, '.activity-sync-run-details.json');
const SEC_RLS_PATH = path.join(RLS_DIR, '.security-rls-filters.json');

const UUID_UPPER_REGEX = /^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}$/;
const ANONYMOUS_USER_ID = '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';

interface EntityPermissionFields {
    CanRead?: number;
    CanCreate?: number;
    CanUpdate?: number;
    CanDelete?: number;
    ReadRLSFilterID?: string | null;
}

interface EntityPermissionRecord {
    primaryKey: { ID: string };
    fields: EntityPermissionFields;
    sync?: unknown;
}

interface EntityMetadataRecord {
    primaryKey: { ID: string };
    fields?: { Name?: string };
    relatedEntities?: {
        'MJ: Entity Permissions'?: EntityPermissionRecord[];
    };
    sync?: unknown;
}

interface RlsFilterRecord {
    primaryKey: { ID: string };
    fields: {
        Name: string;
        Description: string;
        FilterText: string;
        PlatformVariants: string;
    };
    sync?: unknown;
}

interface PlatformVariantsPayload {
    FilterText?: {
        postgresql?: string;
    };
    _meta?: {
        translatedBy?: string;
        sourceDialect?: string;
        verified?: boolean;
    };
}

const SEC12_REVOKED_UI_ENTITIES = [
    'MJ_BizApps_Common: Activity Sync Run Details',
    'MJ_BizApps_Common: Activity Sync Rule Sets',
    'MJ_BizApps_Common: Activity Sync Exclusions',
    'MJ_BizApps_Common: Addresses',
    'MJ_BizApps_Common: Address Links',
    'MJ_BizApps_Common: Company Sender Identities',
] as const;

const SEC12_RLS_SCOPED_UI_ENTITIES: Readonly<Record<string, string>> = {
    'MJ_BizApps_Common: Activity Sync Connections': 'Common: Own Activity Sync Connections',
    'MJ_BizApps_Common: Activity Sync Runs': 'Common: Own Activity Sync Connection Children',
    'MJ_BizApps_Common: Activity Sync Connection Rule Sets': 'Common: Own Activity Sync Connection Children',
    'MJ_BizApps_Common: Activity Sync Rules': 'Common: Own Activity Sync Connection Children',
    'MJ_BizApps_Common: Activity Files': 'Common: Accessible Activity Files',
};

function readJson<T>(filePath: string): T {
    return JSON.parse(fs.readFileSync(filePath, 'utf8')) as T;
}

function collectAllEntityPermissions(): Array<{ file: string; entityName: string; perm: EntityPermissionRecord }> {
    const results: Array<{ file: string; entityName: string; perm: EntityPermissionRecord }> = [];
    for (const file of fs.readdirSync(ENTITIES_DIR).sort()) {
        if (!file.endsWith('.json') || file === '.mj-sync.json') continue;
        const records = readJson<EntityMetadataRecord[]>(path.join(ENTITIES_DIR, file));
        for (const rec of records) {
            const entityName =
                rec.fields?.Name ??
                rec.primaryKey.ID.replace(/^@lookup:MJ: Entities\.Name=/, '');
            const perms = rec.relatedEntities?.['MJ: Entity Permissions'] ?? [];
            for (const perm of perms) {
                results.push({ file, entityName, perm });
            }
        }
    }
    return results;
}

function collectAllRlsFilters(): Map<string, RlsFilterRecord> {
    const map = new Map<string, RlsFilterRecord>();
    for (const file of fs.readdirSync(RLS_DIR).sort()) {
        if (!file.endsWith('.json') || file === '.mj-sync.json') continue;
        const records = readJson<RlsFilterRecord[]>(path.join(RLS_DIR, file));
        for (const rec of records) {
            map.set(rec.fields.Name, rec);
        }
    }
    return map;
}

describe('SEC-12 — UI Entity Permissions and RLS Filter Hardening', () => {
    it('prevents unfiltered UI CanRead = 1 on all 11 SEC-12 BizApps Common entities', () => {
        const allPerms = collectAllEntityPermissions();
        const uiPermsByEntity = new Map<string, EntityPermissionRecord>();

        for (const { entityName, perm } of allPerms) {
            if (perm.primaryKey.ID.includes('&RoleID=@lookup:MJ: Roles.Name=UI')) {
                expect(uiPermsByEntity.has(entityName)).toBe(false);
                uiPermsByEntity.set(entityName, perm);
            }
        }

        // 1. Revoked entities must have CanRead = 0 (and all CUD = 0) for UI
        for (const entityName of SEC12_REVOKED_UI_ENTITIES) {
            const perm = uiPermsByEntity.get(entityName);
            expect(perm, `Missing UI EntityPermission override for ${entityName}`).toBeDefined();
            expect(perm?.fields.CanRead).toBe(0);
            expect(perm?.fields.CanCreate).toBe(0);
            expect(perm?.fields.CanUpdate).toBe(0);
            expect(perm?.fields.CanDelete).toBe(0);
        }

        // 2. RLS-scoped entities must bind an existing RLS filter and keep CUD = 0 for UI
        const allFilters = collectAllRlsFilters();
        for (const [entityName, expectedFilterName] of Object.entries(SEC12_RLS_SCOPED_UI_ENTITIES)) {
            const perm = uiPermsByEntity.get(entityName);
            expect(perm, `Missing UI EntityPermission override for ${entityName}`).toBeDefined();
            expect(perm?.fields.CanRead).toBe(1);
            expect(perm?.fields.CanCreate).toBe(0);
            expect(perm?.fields.CanUpdate).toBe(0);
            expect(perm?.fields.CanDelete).toBe(0);
            expect(perm?.fields.ReadRLSFilterID).toBe(
                `@lookup:MJ: Row Level Security Filters.Name=${expectedFilterName}`,
            );
            expect(allFilters.has(expectedFilterName), `Missing RLS filter '${expectedFilterName}'`).toBe(true);
        }
    });

    it('ships dual-dialect SQL Server and PostgreSQL SEC-12 RLS filters with uppercase UUIDs and anonymous-user exclusion', () => {
        const filters = readJson<RlsFilterRecord[]>(SEC_RLS_PATH);
        expect(filters.length).toBe(3);

        for (const filter of filters) {
            expect(filter.primaryKey.ID).toMatch(UUID_UPPER_REGEX);
            expect(filter.sync).toBeUndefined();
            expect(filter.fields.FilterText).toContain('{{UserID}}');
            expect(filter.fields.FilterText).toContain(ANONYMOUS_USER_ID);
            expect(filter.fields.FilterText).toContain("'{{IsAnonymous}}'");
            expect(filter.fields.FilterText).not.toContain('vwPersonReportingChain');

            const variants = JSON.parse(filter.fields.PlatformVariants) as PlatformVariantsPayload;
            const pgSql = variants.FilterText?.postgresql ?? '';
            expect(pgSql.length).toBeGreaterThan(0);
            expect(pgSql).toContain('{{UserID}}');
            expect(pgSql).toContain(ANONYMOUS_USER_ID);
            expect(pgSql).toContain("'{{IsAnonymous}}'");
            expect(pgSql).not.toContain('"__mj_BizAppsCommon"');
            expect(pgSql).not.toContain('GETUTCDATE()');
            expect(pgSql).not.toContain('vwPersonReportingChain');
        }

        const connFilter = filters.find((f) => f.fields.Name === 'Common: Own Activity Sync Connections');
        expect(connFilter?.fields.FilterText).toContain('[OwnerUserID]');

        const childFilter = filters.find((f) => f.fields.Name === 'Common: Own Activity Sync Connection Children');
        expect(childFilter?.fields.FilterText).toContain('[ActivitySyncConnectionID]');
        expect(childFilter?.fields.FilterText).toContain('[__mj_BizAppsCommon].[ActivitySyncConnection]');

        const filesFilter = filters.find((f) => f.fields.Name === 'Common: Accessible Activity Files');
        expect(filesFilter?.fields.FilterText).toContain('[ActivityID]');
        expect(filesFilter?.fields.FilterText).toContain('[__mj].[RecordAccessGrant]');
        expect(filesFilter?.fields.FilterText).toContain('[__mj].[UserEffectivePrincipal]');
        expect(filesFilter?.fields.FilterText).toContain('[__mj].[RecordHierarchyClosure]');
    });

    it('declares no sync blocks on new PR metadata, no duplicate EntityPermission lookups, and syncs RLS filters before entities', () => {
        const secPerms = readJson<EntityMetadataRecord[]>(SEC_UI_PERMS_PATH);
        expect(secPerms.length).toBe(10);
        for (const entry of secPerms) {
            expect(entry.sync).toBeUndefined();
            for (const perm of entry.relatedEntities?.['MJ: Entity Permissions'] ?? []) {
                expect(perm.sync).toBeUndefined();
            }
        }

        // Preserve existing Activity Sync Run Details metadata file untouched
        const runDetails = readJson<EntityMetadataRecord[]>(RUN_DETAILS_PATH);
        expect(runDetails.length).toBe(1);
        expect(runDetails[0]?.fields?.Name).toBe('MJ_BizApps_Common: Activity Sync Run Details');

        // Zero duplicate (Entity, Role) lookup keys across all metadata/entities/*.json
        const seenKeys = new Set<string>();
        for (const { perm } of collectAllEntityPermissions()) {
            expect(seenKeys.has(perm.primaryKey.ID), `Duplicate permission key: ${perm.primaryKey.ID}`).toBe(false);
            seenKeys.add(perm.primaryKey.ID);
        }

        // row-level-security-filters must run before entities in metadata/.mj-sync.json
        const syncCfg = readJson<{ directoryOrder: string[] }>(SYNC_META);
        const rlsIdx = syncCfg.directoryOrder.indexOf('row-level-security-filters');
        const entitiesIdx = syncCfg.directoryOrder.indexOf('entities');
        expect(rlsIdx).toBeGreaterThan(-1);
        expect(rlsIdx).toBeLessThan(entitiesIdx);
    });
});

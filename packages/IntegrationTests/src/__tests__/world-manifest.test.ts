import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { NormalizeUUID } from '@memberjunction/global';
import { COMMON_ENTITIES } from '../entity-names.js';
import {
    CANONICAL_ADDRESSES,
    CANONICAL_ORGANIZATIONS,
    CANONICAL_PEOPLE,
    CANONICAL_RELATIONSHIPS,
    COMMON_WORLD_APP_SLUG,
} from '../world/canonical-ids.js';
import {
    BuildCommonWorldManifest,
    IsStrictRFC4122UUID,
    LoadUpstreamManifest,
    NIL_UUID,
    SerializeWorldManifest,
    ValidateCommonWorldManifest,
    WriteCommonWorldManifest,
    type CommonWorldManifest,
} from '../world/export-world-manifest.js';

const FIXED_TIMESTAMP = '2026-12-22T00:00:00.000Z';
const FIXED_SHA = '7ffe30e000000000000000000000000000000000';
const HERE = dirname(fileURLToPath(import.meta.url));
const FIXTURE_PATH = join(HERE, '__fixtures__', 'world-manifest.common.json');

describe('world-manifest.common.json emitter', () => {
    it('exports all 99 canonical common-world records with deterministic RFC-4122 UUIDs', () => {
        const first = BuildCommonWorldManifest({
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: true,
            GeneratedAt: FIXED_TIMESTAMP,
        });
        const second = BuildCommonWorldManifest({
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: true,
            GeneratedAt: FIXED_TIMESTAMP,
        });

        expect(SerializeWorldManifest(first)).toBe(SerializeWorldManifest(second));
        expect(first.SchemaVersion).toBe(1);
        expect(first.Layer).toEqual({
            AppSlug: COMMON_WORLD_APP_SLUG,
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: true,
            DependsOn: ['core-mj'],
        });

        const expectedCount =
            CANONICAL_ORGANIZATIONS.length +
            CANONICAL_PEOPLE.length * 2 +
            CANONICAL_ADDRESSES.length * 2 +
            CANONICAL_RELATIONSHIPS.length;
        expect(expectedCount).toBe(99);
        expect(Object.keys(first.Records)).toHaveLength(expectedCount);

        const seenByEntity = new Map<string, Set<string>>();
        for (const [key, rec] of Object.entries(first.Records)) {
            expect(key.startsWith(`${COMMON_WORLD_APP_SLUG}.`)).toBe(true);
            expect(IsStrictRFC4122UUID(rec.Id)).toBe(true);
            expect(rec.AppSlug).toBe(COMMON_WORLD_APP_SLUG);
            expect(rec.Scratch).toBe(false);
            const normalized = NormalizeUUID(rec.Id);
            const entitySet = seenByEntity.get(rec.Entity) ?? new Set<string>();
            expect(entitySet.has(normalized)).toBe(false);
            entitySet.add(normalized);
            seenByEntity.set(rec.Entity, entitySet);
        }

        expect(first.Records['bizapps-common.organizations.riv']?.Id).toBe('EBC342DF-150D-4E6F-863E-3B0A5655D085');
        expect(first.Records['bizapps-common.people.nora-calhoun']?.Id).toBe('2D4C8FEE-C545-4A4F-A184-D69FA8B631DD');
        expect(first.Records['bizapps-common.addresses.bcp-hq']?.Id).toBe('F6FFD540-316C-40F3-B05D-616CFC151130');
        expect(first.Records['bizapps-common.relationships.nora-calhoun-riv']?.Id).toBe('929E1582-A78E-4F9E-A050-40DD6BFB1468');
    });

    it('matches the committed deterministic fixture snapshot byte-for-byte', () => {
        const manifest = BuildCommonWorldManifest({
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: true,
            GeneratedAt: FIXED_TIMESTAMP,
        });

        const fixtureText = readFileSync(FIXTURE_PATH, 'utf8');
        expect(SerializeWorldManifest(manifest)).toBe(fixtureText);
        expect(manifest.SecurityExpectations.length).toBeGreaterThanOrEqual(6);
        expect(manifest.SecurityExpectations.some((s) => s.Identity === 'noGrant' && s.Expect === 'deny')).toBe(true);
        expect(manifest.UiCoverageMap.map((u) => u.DashboardOrResource)).toEqual([
            'CommonPeopleResource',
            'CommonOrganizationsResource',
            'CommonRelationshipGraphResource',
            'CommonActivitiesResource',
        ]);
    });

    it('fails closed on missing, malformed, nil, or duplicate-within-entity UUIDs', () => {
        expect(IsStrictRFC4122UUID('')).toBe(false);
        expect(IsStrictRFC4122UUID('not-a-uuid')).toBe(false);
        expect(IsStrictRFC4122UUID(NIL_UUID)).toBe(false);
        expect(IsStrictRFC4122UUID('EBC342DF-150D-4E6F-863E-3B0A5655D085')).toBe(true);

        const base = BuildCommonWorldManifest({
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: false,
            GeneratedAt: FIXED_TIMESTAMP,
        });

        const withNil: CommonWorldManifest = {
            ...base,
            Records: {
                ...base.Records,
                'bizapps-common.organizations.riv': {
                    ...base.Records['bizapps-common.organizations.riv'],
                    Id: NIL_UUID,
                },
            },
        };
        const nilResult = ValidateCommonWorldManifest(withNil);
        expect(nilResult.Valid).toBe(false);
        expect(nilResult.Errors.some((e) => e.includes('RFC-4122'))).toBe(true);

        const withDuplicate: CommonWorldManifest = {
            ...base,
            Records: {
                'bizapps-common.organizations.a': {
                    Entity: COMMON_ENTITIES.Organization,
                    Id: 'EBC342DF-150D-4E6F-863E-3B0A5655D085',
                    AppSlug: COMMON_WORLD_APP_SLUG,
                },
                'bizapps-common.organizations.b': {
                    Entity: COMMON_ENTITIES.Organization,
                    Id: 'ebc342df-150d-4e6f-863e-3b0a5655d085',
                    AppSlug: COMMON_WORLD_APP_SLUG,
                },
            },
        };
        const dupResult = ValidateCommonWorldManifest(withDuplicate);
        expect(dupResult.Valid).toBe(false);
        expect(dupResult.Errors.some((e) => e.includes('duplicates'))).toBe(true);
    });

    it('merges an upstream world-manifest.core-mj.json and round-trips through disk', () => {
        const dir = mkdtempSync(join(tmpdir(), 'common-world-manifest-'));
        try {
            const upstreamPath = join(dir, 'world-manifest.core-mj.json');
            const outPath = join(dir, 'world-manifest.common.json');
            const upstream: CommonWorldManifest = {
                SchemaVersion: 1,
                Layer: {
                    AppSlug: 'core-mj',
                    Version: '6.3.0-edge.4',
                    GitSha: '5ab55d5be5000000000000000000000000000000',
                    HasNewCommitsSincePriorEdge: true,
                    DependsOn: [],
                },
                Identities: {
                    noGrant: {
                        UserId: 'A137189D-8744-476C-838C-DA9ACA3C1E56',
                        Email: 'nogrant@core-mj.test',
                        AppSlug: 'core-mj',
                        RoleNames: [],
                    },
                    viewer: {
                        UserId: '29B12B22-1DCE-482F-9639-07CF2E18778C',
                        Email: 'viewer@core-mj.test',
                        AppSlug: 'core-mj',
                        RoleNames: ['UI'],
                    },
                },
                Records: {
                    'core-mj.queries.smoke': {
                        Entity: 'MJ: Queries',
                        Id: '8BF43477-CBA7-42CB-BE10-7E5906AE010D',
                        AppSlug: 'core-mj',
                    },
                },
                SecurityExpectations: [],
                UiCoverageMap: [
                    {
                        AppName: 'Home',
                        RequiredTestIds: ['T001'],
                    },
                ],
                GeneratedAt: FIXED_TIMESTAMP,
            };
            writeFileSync(upstreamPath, JSON.stringify(upstream, null, 2), 'utf8');

            const loadedUpstream = LoadUpstreamManifest(upstreamPath);
            const composed = BuildCommonWorldManifest({
                Version: '7.1.0',
                GitSha: FIXED_SHA,
                HasNewCommitsSincePriorEdge: true,
                GeneratedAt: FIXED_TIMESTAMP,
                UpstreamManifest: loadedUpstream,
            });
            WriteCommonWorldManifest(outPath, composed);

            const reread = JSON.parse(readFileSync(outPath, 'utf8')) as CommonWorldManifest;
            expect(reread.Layers?.map((l) => l.AppSlug)).toEqual(['core-mj', 'bizapps-common']);
            expect(reread.Identities.noGrant?.Email).toBe('nogrant@core-mj.test');
            expect(reread.Records['core-mj.queries.smoke']?.Entity).toBe('MJ: Queries');
            expect(reread.Records['bizapps-common.organizations.riv']?.Entity).toBe(COMMON_ENTITIES.Organization);
            expect(reread.UiCoverageMap.length).toBe(5);
        } finally {
            rmSync(dir, { recursive: true, force: true });
        }
    });
});

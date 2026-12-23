import { execFileSync } from 'node:child_process';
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
    IsCanonicalAppSlug,
    IsStrictGitSha,
    IsStrictRFC4122UUID,
    LoadUpstreamManifest,
    NIL_UUID,
    ResolveGitSha,
    SerializeWorldManifest,
    ValidateCommonWorldManifest,
    WriteCommonWorldManifest,
    ZERO_GIT_SHA,
    type CommonWorldManifest,
} from '../world/export-world-manifest.js';

const FIXED_TIMESTAMP = '2026-12-22T00:00:00.000Z';
const FIXED_SHA = '7ffe30e000000000000000000000000000000000';
const HERE = dirname(fileURLToPath(import.meta.url));
const FIXTURE_PATH = join(HERE, '__fixtures__', 'world-manifest.common.json');
const APP_MANIFEST_PATH = join(HERE, '..', '..', '..', '..', 'mj-app.json');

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
        const appManifest = JSON.parse(readFileSync(APP_MANIFEST_PATH, 'utf8')) as { name: string };
        expect(COMMON_WORLD_APP_SLUG).toBe('mj-bizapps-common');
        expect(COMMON_WORLD_APP_SLUG).toBe(appManifest.name);
        expect(first.Layer).toEqual({
            AppSlug: 'mj-bizapps-common',
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: true,
            DependsOn: ['core-mj'],
        });
        expect(first.Layers?.map((l) => l.AppSlug)).toEqual(['mj-bizapps-common']);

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

        expect(first.Records['mj-bizapps-common.organizations.riv']?.Id).toBe('EBC342DF-150D-4E6F-863E-3B0A5655D085');
        expect(first.Records['mj-bizapps-common.people.nora-calhoun']?.Id).toBe('2D4C8FEE-C545-4A4F-A184-D69FA8B631DD');
        expect(first.Records['mj-bizapps-common.addresses.bcp-hq']?.Id).toBe('F6FFD540-316C-40F3-B05D-616CFC151130');
        expect(first.Records['mj-bizapps-common.relationships.nora-calhoun-riv']?.Id).toBe('929E1582-A78E-4F9E-A050-40DD6BFB1468');
        expect(Object.keys(first.Records).some((k) => k.startsWith('bizapps-common.'))).toBe(false);
        expect(Object.values(first.Records).some((r) => r.AppSlug === 'bizapps-common')).toBe(false);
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
                'mj-bizapps-common.organizations.riv': {
                    ...base.Records['mj-bizapps-common.organizations.riv'],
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
                'mj-bizapps-common.organizations.a': {
                    Entity: COMMON_ENTITIES.Organization,
                    Id: 'EBC342DF-150D-4E6F-863E-3B0A5655D085',
                    AppSlug: COMMON_WORLD_APP_SLUG,
                },
                'mj-bizapps-common.organizations.b': {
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

    it('fails closed on non-40-hex GitSha and non-canonical AppSlug values', () => {
        expect(IsStrictGitSha(FIXED_SHA)).toBe(true);
        expect(IsStrictGitSha(FIXED_SHA.toUpperCase())).toBe(true);
        for (const badSha of [
            '',
            'HEAD',
            ZERO_GIT_SHA,
            '7ffe30e',
            '7ffe30e00000000000000000000000000000000',
            '7ffe30e0000000000000000000000000000000000',
            'g'.repeat(40),
            ` ${FIXED_SHA}`,
            `${FIXED_SHA} `,
        ]) {
            expect(IsStrictGitSha(badSha)).toBe(false);
            expect(() =>
                BuildCommonWorldManifest({
                    Version: '7.1.0',
                    GitSha: badSha,
                    HasNewCommitsSincePriorEdge: true,
                    GeneratedAt: FIXED_TIMESTAMP,
                }),
            ).toThrow(/40-character hexadecimal git commit SHA/);
        }

        expect(IsCanonicalAppSlug('mj-bizapps-common')).toBe(true);
        expect(IsCanonicalAppSlug('core-mj')).toBe(true);
        for (const badSlug of ['', 'MJ-BizApps-Common', 'mj_bizapps_common', 'mj/bizapps-common', ' mj-bizapps-common', '-leading']) {
            expect(IsCanonicalAppSlug(badSlug)).toBe(false);
        }

        const base = BuildCommonWorldManifest({
            Version: '7.1.0',
            GitSha: FIXED_SHA,
            HasNewCommitsSincePriorEdge: false,
            GeneratedAt: FIXED_TIMESTAMP,
        });

        const badLayerSlug: CommonWorldManifest = {
            ...base,
            Layer: { ...base.Layer, AppSlug: 'MJ_BizApps_Common', DependsOn: ['core mj'] },
            Layers: [{ ...base.Layer, GitSha: 'not-a-sha' }],
            Identities: {
                viewer: {
                    UserId: '29B12B22-1DCE-482F-9639-07CF2E18778C',
                    Email: 'viewer@core-mj.test',
                    AppSlug: 'BAD/SLUG',
                },
            },
            Records: {
                'mj-bizapps-common.organizations.riv': {
                    ...base.Records['mj-bizapps-common.organizations.riv'],
                    AppSlug: 'UpperCase',
                },
            },
        };
        const slugResult = ValidateCommonWorldManifest(badLayerSlug);
        expect(slugResult.Valid).toBe(false);
        expect(slugResult.Errors.some((e) => e.includes('Layer.AppSlug'))).toBe(true);
        expect(slugResult.Errors.some((e) => e.includes('Layer.DependsOn'))).toBe(true);
        expect(slugResult.Errors.some((e) => e.includes('Layers[0].GitSha'))).toBe(true);
        expect(slugResult.Errors.some((e) => e.includes('Identities.viewer.AppSlug'))).toBe(true);
        expect(slugResult.Errors.some((e) => e.includes('Records.mj-bizapps-common.organizations.riv.AppSlug'))).toBe(true);
    });

    it('resolves real HEAD SHA when GIT_SHA is unset and fails closed otherwise', () => {
        const repoRoot = dirname(APP_MANIFEST_PATH);
        const expectedHead = execFileSync('git', ['rev-parse', '--verify', 'HEAD'], {
            cwd: repoRoot,
            encoding: 'utf8',
        }).trim();
        expect(IsStrictGitSha(expectedHead)).toBe(true);

        const prevGitSha = process.env.GIT_SHA;
        const nonGitDir = mkdtempSync(join(tmpdir(), 'common-world-nogit-'));
        try {
            delete process.env.GIT_SHA;
            expect(ResolveGitSha()).toBe(expectedHead);
            expect(() => ResolveGitSha({ RepoRoot: nonGitDir })).toThrow(/Could not resolve GitSha/);
            expect(() => ResolveGitSha({ ExplicitSha: ZERO_GIT_SHA })).toThrow(/non-zero 40-character/);

            process.env.GIT_SHA = ZERO_GIT_SHA;
            expect(() => ResolveGitSha()).toThrow(/non-zero 40-character/);

            process.env.GIT_SHA = 'not-a-sha';
            expect(() => ResolveGitSha()).toThrow(/non-zero 40-character/);
        } finally {
            if (prevGitSha === undefined) {
                delete process.env.GIT_SHA;
            } else {
                process.env.GIT_SHA = prevGitSha;
            }
            rmSync(nonGitDir, { recursive: true, force: true });
        }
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
            expect(reread.Layers?.map((l) => l.AppSlug)).toEqual(['core-mj', 'mj-bizapps-common']);
            expect(reread.Identities.noGrant?.Email).toBe('nogrant@core-mj.test');
            expect(reread.Records['core-mj.queries.smoke']?.Entity).toBe('MJ: Queries');
            expect(reread.Records['mj-bizapps-common.organizations.riv']?.Entity).toBe(COMMON_ENTITIES.Organization);
            expect(reread.UiCoverageMap.length).toBe(5);
        } finally {
            rmSync(dir, { recursive: true, force: true });
        }
    });
});

import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { NormalizeUUID } from '@memberjunction/global';
import { IsStrictRFC4122UUID } from '../world/export-world-manifest.js';

interface AppManifest {
    certification?: {
        suiteNames?: string[];
        testMetadataDirs?: string[];
        worldSeedScript?: string;
        worldManifestPath?: string;
        regressionSuiteName?: string;
        uiRegressionEnabled?: boolean;
    };
}

interface MjSyncConfig {
    entity?: string;
    directoryOrder?: string[];
}

interface TestRecordJson {
    primaryKey?: { ID?: string };
    fields?: {
        Name?: string;
        Tags?: string;
        ExpectedOutcomes?: Record<string, string | number | boolean | null | string[]>;
        Configuration?: {
            testId?: string;
            securityChecks?: Record<string, string | string[]>;
        };
    };
    sync?: Record<string, string>;
}

interface SuiteTestLinkJson {
    primaryKey?: { ID?: string };
    fields?: {
        SuiteID?: string;
        TestID?: string;
        Sequence?: number;
        Status?: string;
    };
    sync?: Record<string, string>;
}

interface SuiteRecordJson {
    primaryKey?: { ID?: string };
    fields?: {
        Name?: string;
        Status?: string;
    };
    relatedEntities?: {
        'MJ: Test Suite Tests'?: SuiteTestLinkJson[];
    };
    sync?: Record<string, string>;
}

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(HERE, '..', '..', '..', '..');

function loadTestsByPk(testMetadataDirs: string[]): Map<string, TestRecordJson> {
    const byPk = new Map<string, TestRecordJson>();
    for (const relDir of testMetadataDirs) {
        const testsDir = join(REPO_ROOT, relDir, 'tests');
        if (!existsSync(testsDir)) continue;
        for (const entry of readdirSync(testsDir)) {
            if (!entry.endsWith('.json') || entry === '.mj-sync.json') continue;
            const records = JSON.parse(readFileSync(join(testsDir, entry), 'utf8')) as TestRecordJson[];
            for (const rec of records) {
                expect(rec.sync).toBeUndefined();
                expect(IsStrictRFC4122UUID(rec.primaryKey?.ID)).toBe(true);
                byPk.set(NormalizeUUID(rec.primaryKey!.ID!), rec);
            }
        }
    }
    return byPk;
}

function loadSuitesByName(testMetadataDirs: string[]): Map<string, SuiteRecordJson> {
    const byName = new Map<string, SuiteRecordJson>();
    for (const relDir of testMetadataDirs) {
        const rootSyncPath = join(REPO_ROOT, relDir, '.mj-sync.json');
        expect(existsSync(rootSyncPath)).toBe(true);
        const rootSync = JSON.parse(readFileSync(rootSyncPath, 'utf8')) as MjSyncConfig;
        const order = rootSync.directoryOrder ?? [];
        expect(order.indexOf('tests')).toBeGreaterThanOrEqual(0);
        expect(order.indexOf('test-suites')).toBeGreaterThan(order.indexOf('tests'));

        const suitesDir = join(REPO_ROOT, relDir, 'test-suites');
        expect(existsSync(suitesDir)).toBe(true);
        const suiteSync = JSON.parse(readFileSync(join(suitesDir, '.mj-sync.json'), 'utf8')) as MjSyncConfig;
        expect(suiteSync.entity).toBe('MJ: Test Suites');

        for (const entry of readdirSync(suitesDir)) {
            if (!entry.endsWith('.json') || entry === '.mj-sync.json') continue;
            const records = JSON.parse(readFileSync(join(suitesDir, entry), 'utf8')) as SuiteRecordJson[];
            for (const rec of records) {
                expect(rec.sync).toBeUndefined();
                expect(IsStrictRFC4122UUID(rec.primaryKey?.ID)).toBe(true);
                const name = rec.fields?.Name;
                expect(name).toBeTruthy();
                expect(byName.has(name!)).toBe(false);
                byName.set(name!, rec);
            }
        }
    }
    return byName;
}

describe('mj-app.json certification test suites metadata', () => {
    it('resolves every configured suite name to a suite record with ordered literal TestID references', () => {
        const appManifest = JSON.parse(readFileSync(join(REPO_ROOT, 'mj-app.json'), 'utf8')) as AppManifest;
        const cert = appManifest.certification;
        expect(cert).toBeDefined();
        const dirs = cert!.testMetadataDirs ?? [];
        expect(dirs.length).toBeGreaterThan(0);

        const testsByPk = loadTestsByPk(dirs);
        const suitesByName = loadSuitesByName(dirs);

        const requiredSuiteNames = [
            ...(cert!.suiteNames ?? []),
            ...(cert!.regressionSuiteName ? [cert!.regressionSuiteName] : []),
        ];
        expect(requiredSuiteNames).toEqual([
            'BizApps Common — Integration Tests',
            'BizApps Common — UI Regression',
        ]);

        for (const suiteName of requiredSuiteNames) {
            const suite = suitesByName.get(suiteName);
            expect(suite, `Missing MJ: Test Suites record for '${suiteName}'`).toBeDefined();
            const children = suite!.relatedEntities?.['MJ: Test Suite Tests'] ?? [];
            expect(children.length).toBeGreaterThan(0);
            for (const child of children) {
                expect(child.sync).toBeUndefined();
                expect(IsStrictRFC4122UUID(child.primaryKey?.ID)).toBe(true);
                expect(child.fields?.SuiteID).toBe('@parent:ID');
                expect(child.fields?.TestID?.startsWith('@lookup:')).toBe(false);
                expect(IsStrictRFC4122UUID(child.fields?.TestID)).toBe(true);
                expect(testsByPk.has(NormalizeUUID(child.fields!.TestID!))).toBe(true);
            }
        }

        const resolveOrderedIds = (suiteName: string): string[] => {
            const children = [...(suitesByName.get(suiteName)!.relatedEntities?.['MJ: Test Suite Tests'] ?? [])];
            children.sort((a, b) => (a.fields?.Sequence ?? 0) - (b.fields?.Sequence ?? 0));
            return children.map((child) => testsByPk.get(NormalizeUUID(child.fields!.TestID!))!.fields!.Configuration!.testId!);
        };

        expect(resolveOrderedIds('BizApps Common — Integration Tests')).toEqual([
            'IT-COMMON-0001',
            'IT-COMMON-0002',
            'IT-COMMON-0003',
        ]);
        expect(resolveOrderedIds('BizApps Common — UI Regression')).toEqual([
            'REG-COMMON-0001',
            'REG-COMMON-0002',
        ]);
    });

    it('declares an existing worldSeedScript and worldManifestPath', () => {
        const appManifest = JSON.parse(readFileSync(join(REPO_ROOT, 'mj-app.json'), 'utf8')) as AppManifest;
        const cert = appManifest.certification;
        expect(cert?.worldSeedScript).toBe('test-harnesses/seed-common-world.mjs');
        expect(cert?.worldManifestPath).toBe('world-manifest.common.json');
        expect(existsSync(join(REPO_ROOT, cert!.worldSeedScript!))).toBe(true);
    });

    it('keeps IT-COMMON-0003 free of unconsumed declarative securityChecks claims', () => {
        const it3Path = join(REPO_ROOT, 'metadata-optional', 'integration-test', 'tests', 'IT-COMMON-0003.json');
        const [record] = JSON.parse(readFileSync(it3Path, 'utf8')) as TestRecordJson[];
        expect(record.fields?.Tags ?? '').not.toContain('security-rls-fls');
        expect(record.fields?.Configuration?.securityChecks).toBeUndefined();
        expect(record.fields?.ExpectedOutcomes?.['securityChecksPassed']).toBeUndefined();
        expect(record.fields?.Description ?? '').not.toMatch(/RLS|FLS|noGrant|viewer/i);
    });
});

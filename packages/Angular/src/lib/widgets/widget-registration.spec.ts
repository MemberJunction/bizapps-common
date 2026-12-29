import '@angular/compiler';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { MJGlobal } from '@memberjunction/global';
import { BaseDashboardPart } from '@memberjunction/ng-dashboard-viewer';
import {
    COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    CommonActivitySummaryWidgetComponent,
    CommonActivitySyncHealthWidgetComponent,
    CommonDirectorySummaryWidgetComponent,
    CommonOrganizationDirectoryWidgetComponent,
    CommonPeopleDirectoryWidgetComponent,
    CommonRecentActivityWidgetComponent,
    LoadBizAppsCommonClient,
} from '../../public-api';

const HERE = dirname(fileURLToPath(import.meta.url));
const ANGULAR_PKG_ROOT = resolve(HERE, '..', '..', '..');
const REPO_ROOT = resolve(ANGULAR_PKG_ROOT, '..', '..');

function collectWidgetFiles(dir: string): string[] {
    const out: string[] = [];
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
        const full = join(dir, entry.name);
        if (entry.isDirectory()) {
            out.push(...collectWidgetFiles(full));
        } else if (
            (entry.name.endsWith('.ts') ||
                entry.name.endsWith('.html') ||
                entry.name.endsWith('.css')) &&
            !entry.name.endsWith('.spec.ts') &&
            !entry.name.endsWith('.test.ts')
        ) {
            out.push(full);
        }
    }
    return out;
}

describe('Pluggable Common Widget Registration & Static Hygiene', () => {
    it('exports all 6 widget components from public-api.ts and retains them via LoadBizAppsCommonClient()', () => {
        LoadBizAppsCommonClient();

        const expectedPairs = [
            [COMMON_RECENT_ACTIVITY_WIDGET_CLASS, CommonRecentActivityWidgetComponent],
            [COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS, CommonPeopleDirectoryWidgetComponent],
            [COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS, CommonDirectorySummaryWidgetComponent],
            [COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS, CommonOrganizationDirectoryWidgetComponent],
            [COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS, CommonActivitySummaryWidgetComponent],
            [COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS, CommonActivitySyncHealthWidgetComponent],
        ] as const;

        for (const [className, ctor] of expectedPairs) {
            const reg = MJGlobal.Instance.ClassFactory.GetRegistration(BaseDashboardPart, className);
            expect(reg, `Registration missing for ${className}`).toBeDefined();
            expect(reg?.SubClass).toBe(ctor);
        }
    });

    it('enforces unique IDs, classRegistrationKey parity, fa-solid icons, sourceApp Common, and kind compiled-angular', () => {
        const allMeta = [
            CommonRecentActivityWidgetComponent.WidgetDiscoveryMetadata,
            CommonPeopleDirectoryWidgetComponent.WidgetDiscoveryMetadata,
            CommonDirectorySummaryWidgetComponent.WidgetDiscoveryMetadata,
            CommonOrganizationDirectoryWidgetComponent.WidgetDiscoveryMetadata,
            CommonActivitySummaryWidgetComponent.WidgetDiscoveryMetadata,
            CommonActivitySyncHealthWidgetComponent.WidgetDiscoveryMetadata,
        ];

        const ids = new Set(allMeta.map((m) => m.id));
        expect(ids.size).toBe(6);

        for (const meta of allMeta) {
            expect(meta.kind).toBe('compiled-angular');
            expect(meta.Kind).toBe('compiled-angular');
            expect(meta.sourceApp).toBe('Common');
            expect(meta.icon.startsWith('fa-solid ')).toBe(true);
            expect(meta.Icon?.startsWith('fa-solid ')).toBe(true);
            expect(meta.classRegistrationKey).toBe(meta.id);
            expect(meta.CompiledWidgetClassName).toBe(meta.classRegistrationKey);
            const reg = MJGlobal.Instance.ClassFactory.GetRegistration(
                BaseDashboardPart,
                meta.classRegistrationKey,
            );
            expect(reg).toBeDefined();
        }
    });

    it('matches MJ: Components metadata entries in metadata/applications/.common-application.json', () => {
        const rawApp = readFileSync(
            resolve(REPO_ROOT, 'metadata', 'applications', '.common-application.json'),
            'utf8',
        );
        const appRows = JSON.parse(rawApp) as Array<{
            relatedEntities?: {
                'MJ: Components'?: Array<{
                    fields: {
                        Name: string;
                        DriverClass: string;
                        Type: string;
                        Status: string;
                        ApprovalStatus: string;
                        ExecutionMode: string;
                        Icon: string;
                        SupportedSurfaces: string;
                        Specification: {
                            name: string;
                            driverClass: string;
                            supportedSurfaces: string[];
                        };
                    };
                    primaryKey: { ID: string };
                }>;
            };
        }>;
        const components = appRows[0]?.relatedEntities?.['MJ: Components'] ?? [];
        expect(components).toHaveLength(6);

        const pks = new Set(components.map((c) => c.primaryKey.ID));
        expect(pks.size).toBe(6);

        const allMeta = [
            CommonRecentActivityWidgetComponent.WidgetDiscoveryMetadata,
            CommonPeopleDirectoryWidgetComponent.WidgetDiscoveryMetadata,
            CommonDirectorySummaryWidgetComponent.WidgetDiscoveryMetadata,
            CommonOrganizationDirectoryWidgetComponent.WidgetDiscoveryMetadata,
            CommonActivitySummaryWidgetComponent.WidgetDiscoveryMetadata,
            CommonActivitySyncHealthWidgetComponent.WidgetDiscoveryMetadata,
        ];
        const byName = new Map(components.map((c) => [c.fields.Name, c]));

        for (const meta of allMeta) {
            const entry = byName.get(meta.id);
            expect(entry, `Missing MJ: Components row for ${meta.id}`).toBeDefined();
            expect(entry?.fields.Type).toBe('Widget');
            expect(entry?.fields.Status).toBe('Published');
            expect(entry?.fields.ApprovalStatus).toBe('Approved');
            expect(entry?.fields.ExecutionMode).toBe('Compiled');
            expect(entry?.fields.DriverClass).toBe(meta.classRegistrationKey);
            expect(entry?.fields.Icon).toBe(meta.icon);
            expect(entry?.fields.SupportedSurfaces).toBe(meta.SupportedSurfaces.join(','));
            expect(entry?.fields.Specification.name).toBe(meta.id);
            expect(entry?.fields.Specification.driverClass).toBe(meta.classRegistrationKey);
            expect(entry?.fields.Specification.supportedSurfaces).toEqual([
                ...meta.SupportedSurfaces,
            ]);
        }
    });

    it('passes static hygiene checks across widget sources and @angular/* ^21.1.3 devDependencies', () => {
        const files = collectWidgetFiles(HERE);
        expect(files.length).toBeGreaterThanOrEqual(20);

        const forbiddenStorageRe = new RegExp('\\b(local' + 'Storage|session' + 'Storage)\\b');
        const forbiddenPrintRe = new RegExp('window\\.print' + '\\s*\\(');

        for (const filePath of files) {
            const raw = readFileSync(filePath, 'utf8');
            const stripped = raw
                .replace(/\/\*[\s\S]*?\*\//g, '')
                .replace(/<!--[\s\S]*?-->/g, '')
                .replace(/\/\/.*$/gm, '');

            expect(stripped, `Explicit any in ${filePath}`).not.toMatch(/:\s*any\b|\bas\s+any\b|<any>/);
            expect(stripped, `Lazy unknown in ${filePath}`).not.toMatch(
                /:\s*unknown\b|\bas\s+unknown\b|<unknown>/,
            );
            expect(stripped, `.Get()/.Set() in ${filePath}`).not.toMatch(/\.(Get|Set)\s*\(/);
            expect(stripped, `Browser storage in ${filePath}`).not.toMatch(forbiddenStorageRe);
            expect(stripped, `Print call in ${filePath}`).not.toMatch(forbiddenPrintRe);
            if (filePath.endsWith('.component.ts')) {
                expect(stripped).toContain('ChangeDetectionStrategy.OnPush');
            }
        }

        const pkgJson = JSON.parse(
            readFileSync(resolve(ANGULAR_PKG_ROOT, 'package.json'), 'utf8'),
        ) as {
            devDependencies?: Record<string, string>;
        };
        const devDeps = pkgJson.devDependencies ?? {};
        for (const [name, version] of Object.entries(devDeps)) {
            if (name.startsWith('@angular/')) {
                expect(version, `${name} must be ^21.1.3`).toBe('^21.1.3');
            }
        }
    });
});

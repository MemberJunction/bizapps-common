import '@angular/compiler';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { MJGlobal } from '@memberjunction/global';
import { BaseDashboardPart } from '@memberjunction/ng-dashboard-viewer';
import {
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    CommonPeopleDirectoryWidgetComponent,
    CommonRecentActivityWidgetComponent,
    LoadBizAppsCommonClient,
} from '../../public-api';

const HERE = dirname(fileURLToPath(import.meta.url));
const ANGULAR_PKG_ROOT = resolve(HERE, '..', '..', '..');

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
    it('exports both widget components from public-api.ts and retains them via LoadBizAppsCommonClient()', () => {
        LoadBizAppsCommonClient();

        const recentReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
        );
        const peopleReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseDashboardPart,
            COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
        );

        expect(recentReg).toBeDefined();
        expect(recentReg?.SubClass).toBe(CommonRecentActivityWidgetComponent);
        expect(peopleReg).toBeDefined();
        expect(peopleReg?.SubClass).toBe(CommonPeopleDirectoryWidgetComponent);
    });

    it('enforces unique IDs, classRegistrationKey parity, fa-solid icons, sourceApp Common, and kind compiled-angular', () => {
        const allMeta = [
            CommonRecentActivityWidgetComponent.WidgetDiscoveryMetadata,
            CommonPeopleDirectoryWidgetComponent.WidgetDiscoveryMetadata,
        ];

        const ids = new Set(allMeta.map((m) => m.id));
        expect(ids.size).toBe(2);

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

    it('passes static hygiene checks across widget sources and @angular/* ^21.1.3 devDependencies', () => {
        const files = collectWidgetFiles(HERE);
        expect(files.length).toBeGreaterThanOrEqual(8);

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

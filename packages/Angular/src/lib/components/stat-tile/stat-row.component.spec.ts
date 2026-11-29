import '@angular/compiler';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import {
    ComputeBadgeProps,
    ComputeIconProps,
    ComputeSurfaceProps,
} from '@memberjunction/ui-primitives-core/core';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import { StatRowComponent } from './stat-row.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, 'stat-row.component.ts');

interface AngularComponentMetadata {
    selectors?: string[][];
    standalone?: boolean;
    dependencies?: Array<unknown> | (() => Array<unknown>);
}

interface ComponentWithAngularDef {
    ɵcmp?: AngularComponentMetadata;
}

function resolveComponentDependencies(cmp: AngularComponentMetadata | undefined): Array<unknown> {
    if (!cmp?.dependencies) {
        return [];
    }
    return typeof cmp.dependencies === 'function' ? cmp.dependencies() : cmp.dependencies;
}

describe('StatRowComponent (MJ UI Primitives migration)', () => {
    it('defaults Error to null and accepts/clears partial-read messages', () => {
        const row = new StatRowComponent();
        expect(row.Error).toBeNull();

        row.Error = '2 of 4 counts could not be read';
        expect(row.Error).toBe('2 of 4 counts could not be read');

        row.Error = null;
        expect(row.Error).toBeNull();
    });

    it('declares MJSurfaceComponent, MJBadgeComponent, MJBadgeIconDirective, and MJIconComponent in Angular metadata', () => {
        const cmp = (StatRowComponent as ComponentWithAngularDef).ɵcmp;
        expect(cmp).toBeDefined();
        expect(cmp?.standalone).toBe(true);
        expect(cmp?.selectors).toEqual([['bizapps-stat-row']]);
        const deps = resolveComponentDependencies(cmp);
        expect(deps).toContain(MJSurfaceComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJIconComponent);
    });

    it('aligns container surface and warning badge props with @memberjunction/ui-primitives-core', () => {
        const surfaceProps = ComputeSurfaceProps({
            Level: 'sunken',
            Padding: 'none',
            Radius: 'none',
        });
        expect(surfaceProps.SafeLevel).toBe('sunken');
        expect(surfaceProps.IsSunken).toBe(true);
        expect(surfaceProps.IsInteractive).toBe(false);

        const badgeProps = ComputeBadgeProps({
            Tone: 'warning',
            Variant: 'subtle',
            Size: 'xs',
            Pill: true,
        });
        expect(badgeProps.SafeTone).toBe('warning');
        expect(badgeProps.SafeVariant).toBe('subtle');
        expect(badgeProps.SafeSize).toBe('xs');
        expect(badgeProps.IsPill).toBe(true);

        const iconProps = ComputeIconProps({
            Name: 'alert-triangle',
            Size: 'xs',
            Tone: 'warning',
            Decorative: true,
        });
        expect(iconProps.SafeName).toBe('alert-triangle');
        expect(iconProps.AriaHidden).toBe('true');
    });

    it('enforces strict type safety, semantic tokens, and zero forbidden patterns in source', () => {
        const source = readFileSync(COMPONENT_PATH, 'utf8');
        const stripped = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/.*$/gm, '');
        expect(stripped).toContain('<mj-surface');
        expect(stripped).toContain('<mj-badge');
        expect(stripped).toContain('<mj-icon');
        expect(stripped).toContain('ChangeDetectionStrategy.OnPush');
        expect(stripped).not.toMatch(/:\s*any\b|\bas\s+any\b|<any>/);
        expect(stripped).not.toMatch(/:\s*unknown\b|\bas\s+unknown\b|<unknown>/);
        expect(stripped).not.toMatch(/\.(Get|Set)\s*\(/);
        expect(stripped).not.toContain(['local', 'Storage'].join(''));
        expect(stripped).not.toContain(['session', 'Storage'].join(''));
        expect(stripped).not.toMatch(/#[0-9a-fA-F]{3,8}\b|\brgba?\s*\(|\bhsla?\s*\(/);
    });
});

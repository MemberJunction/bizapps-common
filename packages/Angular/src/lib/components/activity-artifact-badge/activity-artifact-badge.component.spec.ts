import '@angular/compiler';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it, vi } from 'vitest';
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
import { ActivityArtifactBadgeComponent } from './activity-artifact-badge.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, 'activity-artifact-badge.component.ts');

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

describe('ActivityArtifactBadgeComponent (MJ UI Primitives migration)', () => {
    it('defaults Badge to none and normalizes null/undefined safely', () => {
        const badge = new ActivityArtifactBadgeComponent();
        expect(badge.Badge).toEqual({ Status: 'none' });
        expect(badge.AllowUnlink).toBe(false);

        badge.Badge = null;
        expect(badge.Badge).toEqual({ Status: 'none' });

        badge.Badge = undefined;
        expect(badge.Badge).toEqual({ Status: 'none' });
    });

    it('emits OpenDoc and UnlinkDoc in resolved state and stops propagation', () => {
        const badge = new ActivityArtifactBadgeComponent();
        badge.Badge = {
            Status: 'resolved',
            ArtifactID: 'ART-100',
            Name: 'Q4 Executive Brief',
            TypeLabel: 'Markdown Document',
        };
        badge.AllowUnlink = true;

        const opened: Array<{ ArtifactID: string; Name: string }> = [];
        const unlinked: string[] = [];
        badge.OpenDoc.subscribe((ev) => opened.push(ev));
        badge.UnlinkDoc.subscribe((id) => unlinked.push(id));

        const stopPropagation = vi.fn();
        const clickEvent = { stopPropagation } as Partial<MouseEvent> as MouseEvent;

        badge.OnOpen(clickEvent);
        badge.OnUnlink(clickEvent);

        expect(stopPropagation).toHaveBeenCalledTimes(2);
        expect(opened).toEqual([{ ArtifactID: 'ART-100', Name: 'Q4 Executive Brief' }]);
        expect(unlinked).toEqual(['ART-100']);
    });

    it('suppresses OpenDoc on unavailable/none states while still permitting UnlinkDoc for unavailable', () => {
        const badge = new ActivityArtifactBadgeComponent();
        const opened: Array<{ ArtifactID: string; Name: string }> = [];
        const unlinked: string[] = [];
        badge.OpenDoc.subscribe((ev) => opened.push(ev));
        badge.UnlinkDoc.subscribe((id) => unlinked.push(id));

        const stopPropagation = vi.fn();
        const clickEvent = { stopPropagation } as Partial<MouseEvent> as MouseEvent;

        // Status: 'none'
        badge.OnOpen(clickEvent);
        badge.OnUnlink(clickEvent);
        expect(opened).toEqual([]);
        expect(unlinked).toEqual([]);

        // Status: 'unavailable'
        badge.Badge = {
            Status: 'unavailable',
            ArtifactID: 'ART-RESTRICTED',
            FallbackLabel: 'Unavailable MJ Doc',
        };
        badge.OnOpen(clickEvent);
        badge.OnUnlink(clickEvent);
        expect(opened).toEqual([]);
        expect(unlinked).toEqual(['ART-RESTRICTED']);
    });

    it('composes MJSurfaceComponent, MJBadgeComponent, MJBadgeIconDirective, and MJIconComponent', () => {
        const cmp = (ActivityArtifactBadgeComponent as ComponentWithAngularDef).ɵcmp;
        expect(cmp).toBeDefined();
        expect(cmp?.standalone).toBe(true);
        expect(cmp?.selectors).toEqual([['bizapps-activity-artifact-badge']]);
        const deps = resolveComponentDependencies(cmp);
        expect(deps).toContain(MJSurfaceComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJIconComponent);

        const surfaceProps = ComputeSurfaceProps({ Level: 'sunken', Padding: 'none', Radius: 'none' });
        expect(surfaceProps.IsSunken).toBe(true);

        const resolvedBadge = ComputeBadgeProps({ Tone: 'info', Variant: 'subtle', Size: 'xs', Pill: true });
        expect(resolvedBadge.SafeTone).toBe('info');
        expect(resolvedBadge.SafeSize).toBe('xs');
        expect(resolvedBadge.IsPill).toBe(true);

        const unavailableBadge = ComputeBadgeProps({ Tone: 'warning', Variant: 'subtle', Size: 'xs', Pill: true });
        expect(unavailableBadge.SafeTone).toBe('warning');

        const unavailableIcon = ComputeIconProps({
            Name: 'alert-triangle',
            Size: 'xs',
            Tone: 'warning',
            Decorative: true,
        });
        expect(unavailableIcon.SafeName).toBe('alert-triangle');
        expect(unavailableIcon.AriaHidden).toBe('true');
    });

    it('enforces strict zero-any, zero-unknown, semantic --mj-* tokens, and no forbidden patterns', () => {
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

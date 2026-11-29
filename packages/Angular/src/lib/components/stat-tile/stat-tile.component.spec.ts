import '@angular/compiler';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { ComputeStatTileProps } from '@memberjunction/ui-primitives-core/core';
import { MJStatTileComponent, MJStatTileFooterDirective } from '@memberjunction/ui-primitives-core/angular';
import {
    MapStatTileTone,
    ResolveStatTilePrimitiveIcon,
    StatTileComponent,
} from './stat-tile.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, 'stat-tile.component.ts');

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

function createEventStub(): { event: Event; isDefaultPrevented: () => boolean } {
    let prevented = false;
    const event = new Event('keydown', { cancelable: true });
    const origPreventDefault = event.preventDefault.bind(event);
    event.preventDefault = () => {
        prevented = true;
        origPreventDefault();
    };
    return {
        event,
        isDefaultPrevented: () => prevented,
    };
}

describe('StatTileComponent (MJ UI Primitives migration)', () => {
    describe('backward compatibility & core behaviors', () => {
        it('renders em dash for null/undefined and preserves 0 and pre-formatted strings', () => {
            const tile = new StatTileComponent();
            expect(tile.DisplayValue).toBe('—');
            tile.Value = undefined;
            expect(tile.DisplayValue).toBe('—');
            tile.Value = 0;
            expect(tile.DisplayValue).toBe('0');
            tile.Value = '1,204';
            expect(tile.DisplayValue).toBe('1,204');
        });

        it('respects Clickable override precedence over Clicked.observed', () => {
            const tile = new StatTileComponent();
            expect(tile.IsClickable).toBe(false);

            tile.Clicked.subscribe(() => undefined);
            expect(tile.IsClickable).toBe(true);

            tile.Clickable = false;
            expect(tile.IsClickable).toBe(false);

            const noSubTile = new StatTileComponent();
            noSubTile.Clickable = true;
            expect(noSubTile.IsClickable).toBe(true);
        });

        it('OnActivate and OnPrimitiveActivate honor IsClickable and preventDefault on Space', () => {
            const tile = new StatTileComponent();
            let count = 0;
            tile.Clicked.subscribe(() => {
                count += 1;
            });

            const stub1 = createEventStub();
            tile.OnActivate(stub1.event);
            expect(count).toBe(1);
            expect(stub1.isDefaultPrevented()).toBe(true);

            tile.OnPrimitiveActivate();
            expect(count).toBe(2);

            const spaceStub = createEventStub();
            tile.OnSpaceKeydown(spaceStub.event);
            expect(spaceStub.isDefaultPrevented()).toBe(true);

            tile.Clickable = false;
            const inertStub = createEventStub();
            tile.OnActivate(inertStub.event);
            tile.OnPrimitiveActivate();
            tile.OnSpaceKeydown(inertStub.event);
            expect(count).toBe(2);
            expect(inertStub.isDefaultPrevented()).toBe(false);
        });
    });

    describe('MJ UI Primitives mapping & composition', () => {
        it('maps StatTileTone onto semantic PrimitiveTone values', () => {
            expect(MapStatTileTone('none')).toBe('neutral');
            expect(MapStatTileTone('warn')).toBe('warning');
            expect(MapStatTileTone('error')).toBe('error');

            const tile = new StatTileComponent();
            expect(tile.PrimitiveTone).toBe('neutral');
            tile.Tone = 'warn';
            expect(tile.PrimitiveTone).toBe('warning');
            tile.Tone = 'error';
            expect(tile.PrimitiveTone).toBe('error');
        });

        it('maps known Font Awesome icons and direct primitive slugs while flagging unmapped FA icons', () => {
            expect(ResolveStatTilePrimitiveIcon(null)).toBeNull();
            expect(ResolveStatTilePrimitiveIcon('   ')).toBeNull();
            expect(ResolveStatTilePrimitiveIcon('activity')).toBe('activity');
            expect(ResolveStatTilePrimitiveIcon('fa-solid fa-user')).toBe('user');
            expect(ResolveStatTilePrimitiveIcon('fa-solid fa-clipboard-check')).toBe('check');
            expect(ResolveStatTilePrimitiveIcon('fa-solid fa-chart-line')).toBe('chart-line');
            expect(ResolveStatTilePrimitiveIcon('fa-solid fa-triangle-exclamation')).toBe('alert-triangle');
            expect(ResolveStatTilePrimitiveIcon('fa-solid fa-building')).toBeNull();

            const tile = new StatTileComponent();
            tile.Icon = 'fa-solid fa-user';
            expect(tile.PrimitiveIconName).toBe('user');
            expect(tile.HasFallbackFaIcon).toBe(false);

            tile.Icon = 'fa-solid fa-building';
            expect(tile.PrimitiveIconName).toBeNull();
            expect(tile.HasFallbackFaIcon).toBe(true);
        });

        it('aligns component inputs with ComputeStatTileProps from @memberjunction/ui-primitives-core', () => {
            const tile = new StatTileComponent();
            tile.Label = 'Open Gaps';
            tile.Value = 12;
            tile.Tone = 'warn';
            tile.Icon = 'fa-solid fa-triangle-exclamation';
            tile.Trend = 'up';
            tile.FormattedDelta = '+3';
            tile.Unit = 'items';
            tile.BadgeText = 'Needs review';
            tile.Clickable = true;

            const props = ComputeStatTileProps({
                Level: 'base',
                Elevation: 'none',
                Size: tile.Size,
                Label: tile.Label,
                Value: tile.DisplayValue,
                FormattedDelta: tile.FormattedDelta,
                Trend: tile.Trend,
                Unit: tile.Unit,
                Tone: tile.PrimitiveTone,
                IconName: tile.PrimitiveIconName,
                BadgeText: tile.BadgeText,
                BadgeTone: tile.BadgeTone ?? tile.PrimitiveTone,
                Interactive: tile.IsClickable,
            });

            expect(props.IsInteractive).toBe(true);
            expect(props.AriaRole).toBe('button');
            expect(props.Metric.FormattedValue).toBe('12');
            expect(props.Metric.SafeTone).toBe('warning');
            expect(props.Metric.SafeTrend).toBe('up');
            expect(props.Metric.SafeUnit).toBe('items');
            expect(props.Icon?.SafeName).toBe('alert-triangle');
            expect(props.BadgeText).toBe('Needs review');
            expect(props.Badge?.SafeTone).toBe('warning');
        });

        it('declares MJStatTileComponent and MJStatTileFooterDirective in Angular metadata', () => {
            const cmp = (StatTileComponent as ComponentWithAngularDef).ɵcmp;
            expect(cmp).toBeDefined();
            expect(cmp?.standalone).toBe(true);
            expect(cmp?.selectors).toEqual([['bizapps-stat-tile']]);
            const deps = resolveComponentDependencies(cmp);
            expect(deps).toContain(MJStatTileComponent);
            expect(deps).toContain(MJStatTileFooterDirective);
        });

        it('enforces strict type safety, semantic tokens, and zero forbidden patterns in source', () => {
            const source = readFileSync(COMPONENT_PATH, 'utf8');
            const stripped = source.replace(/\/\*[\s\S]*?\*\//g, '').replace(/\/\/.*$/gm, '');
            expect(stripped).toContain('<mj-stat-tile');
            expect(stripped).toContain('mjStatTileFooter');
            expect(stripped).toContain('ChangeDetectionStrategy.OnPush');
            expect(stripped).not.toMatch(/:\s*any\b|\bas\s+any\b|<any>/);
            expect(stripped).not.toMatch(/:\s*unknown\b|\bas\s+unknown\b|<unknown>/);
            expect(stripped).not.toMatch(/\.(Get|Set)\s*\(/);
            expect(stripped).not.toContain(['local', 'Storage'].join(''));
            expect(stripped).not.toContain(['session', 'Storage'].join(''));
            expect(stripped).not.toMatch(/#[0-9a-fA-F]{3,8}\b|\brgba?\s*\(|\bhsla?\s*\(/);
        });
    });
});

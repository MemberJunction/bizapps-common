import '@angular/compiler';
import { NgTemplateOutlet } from '@angular/common';
import { ElementRef, Injector, Renderer2, runInInjectionContext } from '@angular/core';
import {
    ASTWithSource,
    parseTemplate,
    TmplAstContent,
    TmplAstElement,
    TmplAstIfBlock,
    TmplAstRecursiveVisitor,
    tmplAstVisitAll,
} from '@angular/compiler';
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
    StatTilePresentationalHostDirective,
} from './stat-tile.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, 'stat-tile.component.ts');

interface AngularComponentMetadata {
    selectors?: string[][];
    standalone?: boolean;
    dependencies?: Array<object> | (() => Array<object>);
}

interface ComponentWithAngularDef {
    ɵcmp?: AngularComponentMetadata;
}

function resolveComponentDependencies(cmp: AngularComponentMetadata | undefined): Array<object> {
    if (!cmp?.dependencies) {
        return [];
    }
    return typeof cmp.dependencies === 'function' ? cmp.dependencies() : cmp.dependencies;
}

function extractInlineTemplate(source: string): string {
    const match = source.match(/template:\s*`([\s\S]*?)`,\s*\n\s*styles:/);
    if (!match?.[1]) {
        throw new Error('Could not extract inline template from stat-tile.component.ts');
    }
    return match[1];
}

function extractInlineStyles(source: string): string {
    const match = source.match(/styles:\s*\[\s*`([\s\S]*?)`,?\s*\]/);
    if (!match?.[1]) {
        throw new Error('Could not extract inline styles from stat-tile.component.ts');
    }
    return match[1];
}

class TemplateCollector extends TmplAstRecursiveVisitor {
    public readonly Elements: TmplAstElement[] = [];
    public readonly IfBlocks: TmplAstIfBlock[] = [];
    public readonly Contents: TmplAstContent[] = [];

    public override visitElement(element: TmplAstElement): void {
        this.Elements.push(element);
        super.visitElement(element);
    }

    public override visitIfBlock(block: TmplAstIfBlock): void {
        this.IfBlocks.push(block);
        super.visitIfBlock(block);
    }

    public override visitContent(content: TmplAstContent): void {
        this.Contents.push(content);
        super.visitContent(content);
    }
}

function exprSource(expr: object | null | undefined): string {
    if (expr instanceof ASTWithSource) {
        return (expr.source ?? '').trim();
    }
    return '';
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

        it('OnActivate emits only when IsClickable and omits hand-rolled keyboard/relay handlers', () => {
            const tile = new StatTileComponent();
            let count = 0;
            tile.Clicked.subscribe(() => {
                count += 1;
            });

            tile.OnActivate();
            expect(count).toBe(1);

            tile.Clickable = false;
            tile.OnActivate();
            expect(count).toBe(1);

            expect('OnSpaceKeydown' in StatTileComponent.prototype).toBe(false);
            expect('OnPrimitiveActivate' in StatTileComponent.prototype).toBe(false);
        });
    });

    describe('native button vs inert div semantics (#309)', () => {
        it('renders native <button type="button"> when IsClickable and inert <div> otherwise', () => {
            const source = readFileSync(COMPONENT_PATH, 'utf8');
            const parsed = parseTemplate(extractInlineTemplate(source), COMPONENT_PATH);
            expect(parsed.errors ?? []).toHaveLength(0);

            const collector = new TemplateCollector();
            tmplAstVisitAll(collector, parsed.nodes);

            const clickableIf = collector.IfBlocks.find((block) =>
                block.branches.some((branch) => exprSource(branch.expression) === 'IsClickable'),
            );
            expect(clickableIf).toBeDefined();
            expect(clickableIf?.branches).toHaveLength(2);

            const clickableBranch = clickableIf!.branches[0];
            const inertBranch = clickableIf!.branches[1];
            expect(exprSource(clickableBranch.expression)).toBe('IsClickable');
            expect(inertBranch.expression).toBeNull();

            const clickableCollector = new TemplateCollector();
            tmplAstVisitAll(clickableCollector, clickableBranch.children);
            const button = clickableCollector.Elements.find((el) => el.name === 'button');
            expect(button).toBeDefined();
            expect(button?.attributes.some((attr) => attr.name === 'type' && attr.value === 'button')).toBe(true);
            expect(
                button?.outputs.some((out) => out.name === 'click' && exprSource(out.handler) === 'OnActivate()'),
            ).toBe(true);
            expect(button?.attributes.some((attr) => attr.name === 'role' || attr.name === 'tabindex')).toBe(false);
            expect(button?.inputs.some((inp) => inp.name === 'role' || inp.name === 'tabindex')).toBe(false);
            expect(
                button?.outputs.some((out) => out.name.startsWith('keydown') || out.name.startsWith('keyup')),
            ).toBe(false);

            const inertCollector = new TemplateCollector();
            tmplAstVisitAll(inertCollector, inertBranch.children);
            expect(inertCollector.Elements.some((el) => el.name === 'button')).toBe(false);
            const div = inertCollector.Elements.find((el) => el.name === 'div');
            expect(div).toBeDefined();
            expect(div?.attributes.some((attr) => attr.name === 'role' || attr.name === 'tabindex')).toBe(false);
            expect(div?.inputs.some((inp) => inp.name === 'role' || inp.name === 'tabindex')).toBe(false);
            expect(
                div?.outputs.some(
                    (out) => out.name === 'click' || out.name.startsWith('keydown') || out.name.startsWith('keyup'),
                ),
            ).toBe(false);
        });

        it('keeps composed <mj-stat-tile> non-interactive with a single shared <ng-content> slot', () => {
            const source = readFileSync(COMPONENT_PATH, 'utf8');
            const parsed = parseTemplate(extractInlineTemplate(source), COMPONENT_PATH);
            expect(parsed.errors ?? []).toHaveLength(0);

            const collector = new TemplateCollector();
            tmplAstVisitAll(collector, parsed.nodes);

            const primitive = collector.Elements.find((el) => el.name === 'mj-stat-tile');
            expect(primitive).toBeDefined();
            const interactiveInput = primitive?.inputs.find((inp) => inp.name === 'Interactive');
            expect(interactiveInput).toBeDefined();
            expect(exprSource(interactiveInput?.value)).toBe('false');
            expect(
                primitive?.outputs.some(
                    (out) =>
                        out.name === 'AfterActivate' ||
                        out.name === 'BeforeActivate' ||
                        out.name === 'click' ||
                        out.name.startsWith('keydown') ||
                        out.name.startsWith('keyup'),
                ),
            ).toBe(false);
            expect(collector.Contents).toHaveLength(1);
        });

        it('resets native <button> UA defaults so clickable and inert tiles render identically', () => {
            const styles = extractInlineStyles(readFileSync(COMPONENT_PATH, 'utf8'));
            expect(styles).toMatch(/appearance:\s*none/);
            expect(styles).toMatch(/font:\s*inherit/);
            expect(styles).toMatch(/color:\s*inherit/);
            expect(styles).toMatch(/text-align:\s*left/);
            expect(styles).toMatch(/background:\s*transparent/);
            expect(styles).toMatch(/border:\s*(0|none)/);
            expect(styles).toMatch(/padding:\s*0/);
            expect(styles).toMatch(/\.bizapps-stat__shell--button:focus-visible/);
        });

        it('strips inner host role and aria-label only when wrapped inside a clickable <button>', () => {
            const attrs = new Map<string, string>([
                ['role', 'region'],
                ['aria-label', 'People: 42'],
            ]);
            const fakeElement = {
                hasAttribute: (name: string): boolean => attrs.has(name),
            };
            const removed: string[] = [];
            const fakeRenderer = {
                removeAttribute: (_el: object, name: string): void => {
                    removed.push(name);
                    attrs.delete(name);
                },
            };
            const injector = Injector.create({
                providers: [
                    { provide: ElementRef, useValue: { nativeElement: fakeElement } },
                    { provide: Renderer2, useValue: fakeRenderer },
                ],
            });
            const directive = runInInjectionContext(injector, () => new StatTilePresentationalHostDirective());

            // Inert tile: host attributes stay untouched.
            directive.Enabled = false;
            directive.ngAfterViewChecked();
            expect(removed).toEqual([]);
            expect(attrs.get('role')).toBe('region');
            expect(attrs.get('aria-label')).toBe('People: 42');

            // Clickable tile: strips role and aria-label so the native <button> owns semantics and full accessible name.
            directive.Enabled = true;
            directive.ngAfterViewChecked();
            expect(removed).toEqual(['role', 'aria-label']);
            expect(attrs.has('role')).toBe(false);
            expect(attrs.has('aria-label')).toBe(false);

            // Idempotent when already stripped.
            directive.ngAfterViewChecked();
            expect(removed).toEqual(['role', 'aria-label']);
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

        it('aligns component inputs with non-interactive ComputeStatTileProps from @memberjunction/ui-primitives-core', () => {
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
                Interactive: false,
            });

            expect(props.IsInteractive).toBe(false);
            expect(props.TabIndex).toBeNull();
            expect(props.Metric.FormattedValue).toBe('12');
            expect(props.Metric.SafeTone).toBe('warning');
            expect(props.Metric.SafeTrend).toBe('up');
            expect(props.Metric.SafeUnit).toBe('items');
            expect(props.Icon?.SafeName).toBe('alert-triangle');
            expect(props.BadgeText).toBe('Needs review');
            expect(props.Badge?.SafeTone).toBe('warning');
        });

        it('declares NgTemplateOutlet, MJStatTileComponent, and MJStatTileFooterDirective in Angular metadata', () => {
            const cmp = (StatTileComponent as ComponentWithAngularDef).ɵcmp;
            expect(cmp).toBeDefined();
            expect(cmp?.standalone).toBe(true);
            expect(cmp?.selectors).toEqual([['bizapps-stat-tile']]);
            const deps = resolveComponentDependencies(cmp);
            expect(deps).toContain(NgTemplateOutlet);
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

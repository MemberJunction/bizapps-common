import '@angular/compiler';
import {
    ASTWithSource,
    parseTemplate,
    TmplAstElement,
    TmplAstIfBlock,
    TmplAstRecursiveVisitor,
    tmplAstVisitAll,
} from '@angular/compiler';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, it, expect } from 'vitest';
import { StatTileComponent } from '../stat-tile.component';
import { StatRowComponent } from '../stat-row.component';

const HERE = dirname(fileURLToPath(import.meta.url));
const COMPONENT_PATH = resolve(HERE, '..', 'stat-tile.component.ts');

class TemplateAstCollector extends TmplAstRecursiveVisitor {
    public readonly Elements: TmplAstElement[] = [];
    public readonly IfBlocks: TmplAstIfBlock[] = [];

    public override visitElement(element: TmplAstElement): void {
        this.Elements.push(element);
        super.visitElement(element);
    }

    public override visitIfBlock(block: TmplAstIfBlock): void {
        this.IfBlocks.push(block);
        super.visitIfBlock(block);
    }
}

function readStatTileTemplate(): string {
    const source = readFileSync(COMPONENT_PATH, 'utf8');
    const match = source.match(/template:\s*`([\s\S]*?)`,\s*\n\s*styles:/);
    if (!match?.[1]) {
        throw new Error('Could not extract inline template from stat-tile.component.ts');
    }
    return match[1];
}

function exprText(expr: object | null | undefined): string {
    return expr instanceof ASTWithSource ? (expr.source ?? '').trim() : '';
}

function findClickableIfBlock(): TmplAstIfBlock {
    const parsed = parseTemplate(readStatTileTemplate(), COMPONENT_PATH);
    expect(parsed.errors ?? []).toHaveLength(0);
    const collector = new TemplateAstCollector();
    tmplAstVisitAll(collector, parsed.nodes);
    const block = collector.IfBlocks.find((candidate) =>
        candidate.branches.some((branch) => exprText(branch.expression) === 'IsClickable'),
    );
    if (!block) {
        throw new Error('Expected an @if (IsClickable) block in stat-tile.component.ts template');
    }
    return block;
}

/**
 * These pin BEHAVIOUR, not markup: the em-dash rule and the "interactive only when observed" rule
 * are the two things every consuming dashboard depends on, and both are silent when they regress —
 * a zero looks like good news, and a dead tile looks like a tile.
 */
describe('StatTileComponent', () => {
    describe('the em-dash rule', () => {
        it('renders an em dash for null — an unreadable count is NOT zero', () => {
            const tile = new StatTileComponent();
            tile.Value = null;
            expect(tile.DisplayValue).toBe('—');
        });

        it('renders an em dash for undefined, the shape a missing property arrives as', () => {
            const tile = new StatTileComponent();
            tile.Value = undefined;
            expect(tile.DisplayValue).toBe('—');
        });

        it('renders a real zero as "0" — nothing to do is a legitimate answer', () => {
            const tile = new StatTileComponent();
            tile.Value = 0;
            expect(tile.DisplayValue).toBe('0');
        });

        it('passes a pre-formatted string through untouched', () => {
            const tile = new StatTileComponent();
            tile.Value = '1,204';
            expect(tile.DisplayValue).toBe('1,204');
        });
    });

    describe('interactivity follows the subscription', () => {
        it('is not clickable with no subscriber', () => {
            const tile = new StatTileComponent();
            expect(tile.IsClickable).toBe(false);
        });

        it('becomes clickable once something subscribes', () => {
            const tile = new StatTileComponent();
            tile.Clicked.subscribe(() => undefined);
            expect(tile.IsClickable).toBe(true);
        });

        it('emits on activation when clickable', () => {
            const tile = new StatTileComponent();
            let fired = 0;
            tile.Clicked.subscribe(() => (fired += 1));
            tile.OnActivate();
            expect(fired).toBe(1);
        });

        it('swallows activation when nothing is listening, rather than emitting into the void', () => {
            const tile = new StatTileComponent();
            expect(() => tile.OnActivate()).not.toThrow();
            expect(tile.IsClickable).toBe(false);
        });

        /**
         * ⚠ THE REGRESSION THIS FILE EXISTS FOR. A template binding subscribes at bind time whatever
         * its handler expression later decides, so `(Clicked)="tile.Target ? Go() : null"` made every
         * tile in a mixed row look and behave like a button. Contracts' dashboard shipped that; the
         * inert "Clients with special terms" tile showed a pointer and did nothing.
         */
        it('an explicit Clickable=false beats an observed subscription', () => {
            const tile = new StatTileComponent();
            tile.Clicked.subscribe(() => undefined);
            tile.Clickable = false;
            expect(tile.IsClickable).toBe(false);
        });

        it('does not emit when explicitly not clickable, even with a subscriber', () => {
            const tile = new StatTileComponent();
            let fired = 0;
            tile.Clicked.subscribe(() => (fired += 1));
            tile.Clickable = false;
            tile.OnActivate();
            expect(fired).toBe(0);
        });

        it('an explicit Clickable=true beats having no subscriber', () => {
            const tile = new StatTileComponent();
            tile.Clickable = true;
            expect(tile.IsClickable).toBe(true);
        });

        it('falls back to the subscription when Clickable is unset', () => {
            const tile = new StatTileComponent();
            expect(tile.Clickable).toBeNull();
            expect(tile.IsClickable).toBe(false);
            tile.Clicked.subscribe(() => undefined);
            expect(tile.IsClickable).toBe(true);
        });

        it('delegates focus, Enter, and Space activation to native <button> without custom key handlers (#309)', () => {
            expect('OnSpaceKeydown' in StatTileComponent.prototype).toBe(false);
            expect('OnPrimitiveActivate' in StatTileComponent.prototype).toBe(false);
            expect(StatTileComponent.prototype.OnActivate.length).toBe(0);
        });

        it('renders a native <button type="button"> when IsClickable is true, without role, tabindex, or keydown handlers (#309)', () => {
            const block = findClickableIfBlock();
            const clickableBranch = block.branches[0];
            expect(exprText(clickableBranch.expression)).toBe('IsClickable');

            const collector = new TemplateAstCollector();
            tmplAstVisitAll(collector, clickableBranch.children);

            const button = collector.Elements.find((el) => el.name === 'button');
            expect(button).toBeDefined();
            expect(button?.attributes.some((attr) => attr.name === 'type' && attr.value === 'button')).toBe(true);
            expect(
                button?.outputs.some((out) => out.name === 'click' && exprText(out.handler) === 'OnActivate()'),
            ).toBe(true);
            expect(button?.attributes.some((attr) => attr.name === 'role' || attr.name === 'tabindex')).toBe(false);
            expect(button?.inputs.some((inp) => inp.name === 'role' || inp.name === 'tabindex')).toBe(false);
            expect(
                button?.outputs.some((out) => out.name.startsWith('keydown') || out.name.startsWith('keyup')),
            ).toBe(false);
        });

        it('renders an inert <div> without role, tabindex, click, or keyboard handlers when IsClickable is false (#309)', () => {
            const block = findClickableIfBlock();
            expect(block.branches).toHaveLength(2);
            const inertBranch = block.branches[1];
            expect(inertBranch.expression).toBeNull();

            const collector = new TemplateAstCollector();
            tmplAstVisitAll(collector, inertBranch.children);

            expect(collector.Elements.some((el) => el.name === 'button')).toBe(false);
            const div = collector.Elements.find((el) => el.name === 'div');
            expect(div).toBeDefined();
            expect(div?.attributes.some((attr) => attr.name === 'role' || attr.name === 'tabindex')).toBe(false);
            expect(div?.inputs.some((inp) => inp.name === 'role' || inp.name === 'tabindex')).toBe(false);
            expect(
                div?.outputs.some(
                    (out) => out.name === 'click' || out.name.startsWith('keydown') || out.name.startsWith('keyup'),
                ),
            ).toBe(false);
        });

        it('toggles IsClickable and activation gating cleanly when Clickable changes dynamically (#309)', () => {
            const tile = new StatTileComponent();
            let fired = 0;
            tile.Clicked.subscribe(() => {
                fired += 1;
            });

            tile.Clickable = false;
            expect(tile.IsClickable).toBe(false);
            tile.OnActivate();
            expect(fired).toBe(0);

            tile.Clickable = true;
            expect(tile.IsClickable).toBe(true);
            tile.OnActivate();
            expect(fired).toBe(1);

            tile.Clickable = null;
            expect(tile.IsClickable).toBe(true);
            tile.OnActivate();
            expect(fired).toBe(2);
        });

        it('keeps the composed <mj-stat-tile> non-interactive and marks it presentational only inside the native button (#309)', () => {
            const parsed = parseTemplate(readStatTileTemplate(), COMPONENT_PATH);
            expect(parsed.errors ?? []).toHaveLength(0);
            const collector = new TemplateAstCollector();
            tmplAstVisitAll(collector, parsed.nodes);

            const primitive = collector.Elements.find((el) => el.name === 'mj-stat-tile');
            expect(primitive).toBeDefined();
            const interactiveInput = primitive?.inputs.find((inp) => inp.name === 'Interactive');
            expect(exprText(interactiveInput?.value)).toBe('false');
            const presentationalInput = primitive?.inputs.find((inp) => inp.name === 'bizappsStatPresentational');
            expect(exprText(presentationalInput?.value)).toBe('IsClickable');
            expect(
                primitive?.outputs.some(
                    (out) => out.name === 'AfterActivate' || out.name.startsWith('keydown') || out.name.startsWith('keyup'),
                ),
            ).toBe(false);
        });
    });

    it('defaults to the neutral tone', () => {
        expect(new StatTileComponent().Tone).toBe('none');
    });
});

describe('StatRowComponent', () => {
    it('carries no error by default', () => {
        expect(new StatRowComponent().Error).toBeNull();
    });
});

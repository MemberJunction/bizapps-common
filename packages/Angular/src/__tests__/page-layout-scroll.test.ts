/**
 * Every Common page is hosted in MJ's `<mj-page-layout>`, a flex column with `overflow: hidden`.
 * A page whose host does not set its own overflow is clipped at the viewport and cannot scroll:
 * the Activities page shipped that way (#542 item 1, a 27,924 px timeline in an 840 px pane).
 * This reads each hosted page's `:host` rule and fails when it leaves overflow to its parent.
 */
import { existsSync, readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const LIB = resolve(dirname(fileURLToPath(import.meta.url)), '..', 'lib');
const SECTIONS = readFileSync(resolve(LIB, 'sections', 'common-sections.component.ts'), 'utf8');

/**
 * Page selectors placed directly inside `<mj-page-layout>` by the section resources. The
 * Relationships resource wraps a fixed-height graph in its own shell, not a page, so it is not one.
 */
function hostedPageSelectors(): string[] {
    return [...SECTIONS.matchAll(/<mj-page-layout>\s*<([a-z-]+-page)\b/g)].map((m) => m[1]);
}

function pageFileFor(selector: string): string {
    const name = selector.replace(/^bizapps-common-/, '').replace(/-page$/, '');
    const candidates = [`${name}.page.ts`, `${name}-list.page.ts`, `${name}-dashboard.page.ts`, `common-${name}.page.ts`];
    for (const file of candidates) {
        const path = resolve(LIB, 'pages', file);
        if (!existsSync(path)) continue;
        const text = readFileSync(path, 'utf8');
        if (text.includes(`selector: '${selector}'`)) return text;
    }
    throw new Error(`No page file declares selector '${selector}'`);
}

describe('pages hosted in mj-page-layout', () => {
    const selectors = hostedPageSelectors();

    it('finds the hosted pages', () => {
        expect(selectors).toContain('bizapps-common-activities-page');
        expect(selectors.length).toBeGreaterThanOrEqual(4);
    });

    it.each(selectors)('%s sets its own overflow on :host, so it can scroll', (selector) => {
        const host = /:host\s*\{([^}]*)\}/.exec(pageFileFor(selector));
        expect(host, `${selector} has no :host rule`).not.toBeNull();
        expect(host?.[1]).toMatch(/overflow(-y)?\s*:\s*(auto|scroll|hidden)/);
    });
});

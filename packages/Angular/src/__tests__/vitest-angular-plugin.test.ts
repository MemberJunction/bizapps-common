import { mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { InlineAngularComponentResources } from '../../vitest.angular-plugin';

describe('InlineAngularComponentResources', () => {
    const tempDirs: string[] = [];

    function makeFixtureDir(): string {
        const dir = mkdtempSync(join(tmpdir(), 'common-ng-dom-plugin-'));
        tempDirs.push(dir);
        return dir;
    }

    afterEach(() => {
        while (tempDirs.length > 0) {
            const dir = tempDirs.pop();
            if (dir) {
                rmSync(dir, { recursive: true, force: true });
            }
        }
    });

    it('inlines templateUrl and styleUrls while ignoring comment text and watches referenced assets', () => {
        const dir = makeFixtureDir();
        const htmlPath = join(dir, 'sample.component.html');
        const cssPath = join(dir, 'sample.component.css');
        const tsPath = join(dir, 'sample.component.ts');

        writeFileSync(htmlPath, '<div class="headline">{{ Title }}</div>');
        writeFileSync(cssPath, '.headline { font-weight: 600; }');

        const source = [
            "import { Component } from '@angular/core';",
            "// templateUrl: './ignored-comment.html'",
            '@Component({',
            "    selector: 'sample-widget',",
            "    templateUrl: './sample.component.html',",
            "    styleUrls: ['./sample.component.css'],",
            '})',
            'export class SampleComponent { Title = "Hello"; }',
        ].join('\n');

        const watchFile = vi.fn();
        const result = InlineAngularComponentResources(source, tsPath, watchFile);

        expect(result).toContain("// templateUrl: './ignored-comment.html'");
        expect(result).toContain('template: "<div class=\\"headline\\">{{ Title }}</div>"');
        expect(result).toContain('styles: [".headline { font-weight: 600; }"]');
        expect(result).not.toContain("templateUrl: './sample.component.html'");
        expect(result).not.toContain("styleUrls: ['./sample.component.css']");
        expect(watchFile).toHaveBeenCalledWith(htmlPath);
        expect(watchFile).toHaveBeenCalledWith(cssPath);
    });

    it('inlines singular styleUrl into styles array', () => {
        const dir = makeFixtureDir();
        const cssPath = join(dir, 'card.css');
        const tsPath = join(dir, 'card.component.ts');

        writeFileSync(cssPath, ':host { display: block; }');

        const source = [
            "import { Component } from '@angular/core';",
            '@Component({',
            "    selector: 'card-widget',",
            "    template: '<span>Card</span>',",
            "    styleUrl: './card.css',",
            '})',
            'export class CardComponent {}',
        ].join('\n');

        const watchFile = vi.fn();
        const result = InlineAngularComponentResources(source, tsPath, watchFile);

        expect(result).toContain('styles: [":host { display: block; }"]');
        expect(watchFile).toHaveBeenCalledWith(cssPath);
    });

    it('throws a descriptive error when a referenced templateUrl asset does not exist', () => {
        const dir = makeFixtureDir();
        const tsPath = join(dir, 'broken.component.ts');

        const source = [
            "import { Component } from '@angular/core';",
            "@Component({ selector: 'broken', templateUrl: './does-not-exist.html' })",
            'export class BrokenComponent {}',
        ].join('\n');

        expect(() => InlineAngularComponentResources(source, tsPath, vi.fn())).toThrow(
            /missing asset "\.\/does-not-exist\.html"/,
        );
    });

    it('returns source unchanged when no external component resources are declared', () => {
        const source = 'export function add(a: number, b: number): number { return a + b; }\n';
        const watchFile = vi.fn();
        const result = InlineAngularComponentResources(source, '/virtual/math.ts', watchFile);

        expect(result).toBe(source);
        expect(watchFile).not.toHaveBeenCalled();
    });
});

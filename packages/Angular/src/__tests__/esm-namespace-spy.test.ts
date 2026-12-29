/**
 * `vi.spyOn(ns, 'X')` on `import * as ns from '@memberjunction/...'` passes in the dev workspace and
 * in CI on `next`, where MJ is built from source and vitest transforms it, but throws "Cannot redefine
 * property" against the published, native-ESM MJ that release CI installs from the lockfile. Three
 * #544 tests shipped that way and would have failed the release PR's required `build` check. Mock the
 * module with `vi.mock(..., importOriginal)` instead. This scans every test file in the repo.
 */
import { readdirSync, readFileSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', '..');

/** The namespace spies in one file's text: `alias.Export` for each `vi.spyOn(alias, 'Export')` on an MJ namespace. */
export function FindMJNamespaceSpies(text: string): string[] {
    const aliases = [...text.matchAll(/import\s+\*\s+as\s+(\w+)\s+from\s+['"]@memberjunction\/[^'"]+['"]/g)].map((m) => m[1]);
    return aliases.flatMap((alias) => [...text.matchAll(new RegExp(`vi\\.spyOn\\(\\s*${alias}\\s*,\\s*['"](\\w+)['"]`, 'g'))].map((m) => `${alias}.${m[1]}`));
}

function testFiles(dir: string): string[] {
    return readdirSync(dir).flatMap((name) => {
        if (name === 'node_modules' || name === 'dist' || name.startsWith('.')) return [];
        const path = join(dir, name);
        if (statSync(path).isDirectory()) return testFiles(path);
        return /\.(test|spec)\.ts$/.test(name) ? [path] : [];
    });
}

describe('no spying on an @memberjunction namespace import', () => {
    it('finds a spy on a namespace import, and ignores vi.mock and spies on classes', () => {
        expect(FindMJNamespaceSpies(`import * as core from '@memberjunction/core';\nvi.spyOn(core, 'LogError');`)).toEqual(['core.LogError']);
        expect(FindMJNamespaceSpies(`import { RunView } from '@memberjunction/core';\nvi.spyOn(RunView, 'FromMetadataProvider');`)).toEqual([]);
        expect(FindMJNamespaceSpies(`import * as core from '@memberjunction/core';\nvi.mocked(core.LogError);`)).toEqual([]);
    });

    it('has none in any package', () => {
        const self = fileURLToPath(import.meta.url);
        const found = testFiles(join(REPO, 'packages')).filter((file) => file !== self).flatMap((file) =>
            FindMJNamespaceSpies(readFileSync(file, 'utf8')).map((spy) => `${relative(REPO, file)}: ${spy}`));
        expect(found).toEqual([]);
    });
});

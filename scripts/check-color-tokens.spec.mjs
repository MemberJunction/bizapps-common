import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { hardcodedColorLiterals, scanRepo } from './check-color-tokens.mjs';

describe('hardcodedColorLiterals', () => {
    it('flags raw hex and non-neutral rgba literals', () => {
        const css = [
            '.a { color: #10b981; }',
            '.b { background: rgba(16, 185, 129, 0.12); }',
            '.c { border-color: rgb(2, 132, 199); }',
        ].join('\n');
        assert.deepEqual(hardcodedColorLiterals(css), [
            { line: 1, value: '#10b981' },
            { line: 2, value: 'rgba(16, 185, 129, 0.12)' },
            { line: 3, value: 'rgb(2, 132, 199)' },
        ]);
    });

    it('allows var(--token, fallback), neutral black/white rgba overlays, and comments', () => {
        const css = [
            '/* #ff0000 in comment */',
            '// rgba(10, 20, 30, 0.5) in line comment',
            '.a { color: var(--mj-text-primary, #1e293b); }',
            '.b { background: var(--mj-bg-surface, rgba(255, 255, 255, 0.9)); }',
            '.c { box-shadow: 0 2px 8px rgba(0, 0, 0, 0.15); }',
            '.d { border: 1px solid rgba(255, 255, 255, 0.2); }',
            '.e { background: color-mix(in srgb, var(--mj-status-success) 16%, transparent); }',
        ].join('\n');
        assert.deepEqual(hardcodedColorLiterals(css), []);
    });

    it('ignores multi-line block comments', () => {
        const css = [
            '/*',
            ' * Example: #10b981 and rgba(16, 185, 129, 0.2)',
            ' */',
            '.ok { color: var(--mj-status-success); }',
        ].join('\n');
        assert.deepEqual(hardcodedColorLiterals(css), []);
    });
});

describe('check-color-tokens on this repo', () => {
    it('finds no hardcoded non-neutral colour literals in packages/Angular/src', () => {
        const { violations, emptyRoots } = scanRepo();
        assert.deepEqual(emptyRoots, []);
        assert.deepEqual(violations, []);
    });
});

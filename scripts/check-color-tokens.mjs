#!/usr/bin/env node
/**
 * No hardcoded non-neutral colour literals in packages/Angular/src (#306).
 *
 * Raw hex values (`#10b981`) and `rgb()`/`rgba()` calls outside `var(--token, fallback)` ignore
 * MemberJunction's theme tokens and break dark mode. Neutral black/white alpha overlays
 * (`rgba(0, 0, 0, …)` and `rgba(255, 255, 255, …)`) and fallback values inside `var(--…, …)`
 * are permitted; everything else must use a semantic `--mj-*` token (or `color-mix()` around one).
 *
 * Plain Node, stdlib only.
 */
import { readdirSync, readFileSync, statSync, realpathSync } from 'node:fs';
import { join, relative, sep, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO_ROOT = join(dirname(fileURLToPath(import.meta.url)), '..');

/** Directories that carry styles. A root that matches no file fails the check. */
export const SEARCH_ROOTS = ['packages/Angular/src'];

const SKIP_DIR = new Set(['generated', 'node_modules', 'dist', '__tests__']);
const SOURCE_FILE = /\.(ts|css|scss|html)$/;
const TEST_FILE = /\.(spec|test)\.ts$/;

/** Matches a hex colour literal (#rgb, #rgba, #rrggbb, #rrggbbaa) not preceded by word/ampersand chars. */
const HEX_LITERAL = /(?<![A-Za-z0-9_&])#[0-9a-fA-F]{3,8}\b/g;

/** Matches rgb(...) or rgba(...) calls. */
const RGB_LITERAL = /\brgba?\(\s*([^)]+)\)/gi;

/** Neutral black or white rgba() overlays used for shadows/scrims. */
const NEUTRAL_RGB = /^(?:0\s*,\s*0\s*,\s*0|255\s*,\s*255\s*,\s*255)(?:\s*,\s*[\d.]+)?$/;

/**
 * Strip `var(--name, fallback)` expressions (including one level of nested parens such as
 * `var(--mj-bg, rgba(0, 0, 0, 0.1))`) so fallbacks inside `var()` are not flagged.
 */
function stripVarExpressions(line) {
    let out = '';
    let i = 0;
    while (i < line.length) {
        if (line.startsWith('var(', i)) {
            let depth = 0;
            let j = i + 3;
            while (j < line.length) {
                if (line[j] === '(') depth++;
                else if (line[j] === ')') {
                    depth--;
                    if (depth === 0) {
                        j++;
                        break;
                    }
                }
                j++;
            }
            out += ' '.repeat(j - i);
            i = j;
        } else {
            out += line[i];
            i++;
        }
    }
    return out;
}

/**
 * Strip single-line comments, CSS block comments on the same line, and data: URI payloads so
 * comment examples and inline SVG URIs don't trigger false positives.
 */
function stripCommentsAndDataUris(line) {
    return line
        .replace(/\/\*[\s\S]*?\*\//g, '')
        .replace(/\/\/.*$/, '')
        .replace(/data:image\/[^'")\s]+/gi, '');
}

/**
 * Find hardcoded non-neutral colour literals in `text`, returning 1-based line numbers and matches.
 */
export function hardcodedColorLiterals(text) {
    const violations = [];
    let inBlockComment = false;
    let inHtmlComment = false;
    const lines = text.split(/\r?\n/);

    for (let i = 0; i < lines.length; i++) {
        let line = lines[i];
        if (inBlockComment) {
            const end = line.indexOf('*/');
            if (end === -1) continue;
            line = line.slice(end + 2);
            inBlockComment = false;
        }
        if (inHtmlComment) {
            const end = line.indexOf('-->');
            if (end === -1) continue;
            line = line.slice(end + 3);
            inHtmlComment = false;
        }
        // Remove complete block and HTML comments on this line before checking for unclosed ones.
        line = line.replace(/\/\*[\s\S]*?\*\//g, '').replace(/<!--[\s\S]*?-->/g, '');
        const openBlock = line.indexOf('/*');
        if (openBlock !== -1) {
            line = line.slice(0, openBlock);
            inBlockComment = true;
        }
        const openHtml = line.indexOf('<!--');
        if (openHtml !== -1) {
            line = line.slice(0, openHtml);
            inHtmlComment = true;
        }

        const cleaned = stripVarExpressions(stripCommentsAndDataUris(line));

        for (const match of cleaned.matchAll(HEX_LITERAL)) {
            violations.push({ line: i + 1, value: match[0] });
        }
        for (const match of cleaned.matchAll(RGB_LITERAL)) {
            const args = match[1].trim();
            if (!NEUTRAL_RGB.test(args)) {
                violations.push({ line: i + 1, value: match[0] });
            }
        }
    }
    return violations;
}

function* walk(dir) {
    let entries;
    try {
        entries = readdirSync(dir);
    } catch {
        return;
    }
    for (const name of entries) {
        const full = join(dir, name);
        if (statSync(full).isDirectory()) {
            if (!SKIP_DIR.has(name)) yield* walk(full);
        } else if (SOURCE_FILE.test(name) && !name.endsWith('.d.ts') && !TEST_FILE.test(name)) {
            yield full;
        }
    }
}

/** Scan every search root; returns violations and any roots that matched no file. */
export function scanRepo(root = REPO_ROOT) {
    const violations = [];
    const emptyRoots = [];
    for (const searchRoot of SEARCH_ROOTS) {
        let files = 0;
        for (const file of walk(join(root, searchRoot))) {
            files++;
            const rel = relative(root, file).split(sep).join('/');
            for (const v of hardcodedColorLiterals(readFileSync(file, 'utf8'))) {
                violations.push({ file: rel, ...v });
            }
        }
        if (files === 0) emptyRoots.push(searchRoot);
    }
    return { violations, emptyRoots };
}

function main() {
    const { violations, emptyRoots } = scanRepo();
    if (emptyRoots.length > 0) {
        console.error(`color-tokens: ERROR — declared root(s) matched no files: ${emptyRoots.join(', ')}.`);
        process.exit(2);
    }
    if (violations.length === 0) {
        console.log('color-tokens: no hardcoded non-neutral colour literals in packages/Angular/src.');
        return;
    }
    console.error(`color-tokens: ${violations.length} hardcoded colour literal(s) outside var(--mj-*):\n`);
    for (const v of violations) console.error(`    ${v.file}:${v.line}  ${v.value}`);
    console.error('\nUse semantic --mj-* tokens (or color-mix() around them) instead.');
    process.exit(1);
}

if (process.argv[1] && realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url))) {
    main();
}

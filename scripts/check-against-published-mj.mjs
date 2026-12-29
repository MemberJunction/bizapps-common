/**
 * Typecheck this repo against the MemberJunction packages that are actually PUBLISHED, rather than
 * whatever the local workspace happens to be linked to.
 *
 * WHY THIS EXISTS. A build here can see three different MemberJunctions, and only one of them is what
 * CI and real consumers get:
 *
 *   1. MJ's `src`      - whatever is committed in the sibling checkout
 *   2. MJ's `dist`     - what the workspace symlink actually exposes, whose freshness is arbitrary:
 *                        it is only as new as the last time someone ran a build over there
 *   3. npm, PINNED     - the version `pnpm-lock.yaml` names, which is what CI installs
 *   4. npm, NEWEST     - the newest release the range in package.json admits
 *
 * `pnpm build` locally resolves (2). CI installs with `--frozen-lockfile`, so CI resolves (3).
 *
 * (3) and (4) are not the same version, and the gap is not academic. Every MemberJunction entry in
 * this lockfile is pinned at 6.1.0-edge.6, while the declared `^6.1.0-edge.6` admits 6.1.3 - four
 * releases apart, and 6.1.3 exports names edge.6 does not, `WellKnownUserSource` among them. An
 * earlier version of this script asked npm for (4). That meant it would pass a file using an API CI
 * cannot see: the exact failure it exists to prevent, reintroduced one level down. It reads the
 * lockfile now, and asks npm only for a name the lockfile does not carry.
 *
 * This script answers the only question that matters before pushing: does the source compile against
 * what is on npm today?
 *
 *   node scripts/check-against-published-mj.mjs                 # every workspace package
 *   node scripts/check-against-published-mj.mjs packages/Angular
 *   node scripts/check-against-published-mj.mjs --refresh       # ignore the cache
 *
 * Build the workspace first. This compiles each package's `src`, and that source imports its sibling
 * `@mj-biz-apps/*` packages, which resolve through their own `dist`. On an unbuilt tree those
 * imports fail, and the errors have nothing to do with MemberJunction - the run detects that case
 * and says so rather than filing it under unpublished API.
 *
 * Read-only with respect to the repo: published tarballs are cached under node_modules/.cache, the
 * generated tsconfig lives there too, third-party dependencies are symlinked into the cache from
 * pnpm's virtual store (never linking @memberjunction or @mj-biz-apps), and nothing in node_modules
 * is relinked or mutated.
 */
import { execFileSync } from 'node:child_process';
import { existsSync, lstatSync, mkdirSync, readFileSync, readdirSync, readlinkSync, realpathSync, rmSync, statSync, symlinkSync, writeFileSync } from 'node:fs';
import { dirname, isAbsolute, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const REPO = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const CACHE = join(REPO, 'node_modules', '.cache', 'published-mj');
const SCOPE = '@memberjunction/';
const SKIP_LINK_ENTRIES = new Set(['@memberjunction', '@mj-biz-apps']);
const DTS_EXT = /\.d\.[cm]?ts$/;

const WIN = process.platform === 'win32';

/**
 * Windows needs `shell: true` for `.cmd` shims - Node refuses to spawn them directly (EINVAL) since
 * the CVE-2024-27980 fix. That means cmd.exe then parses the arguments, where `^` is an escape
 * character and every dependency range here begins with one, so each argument is quoted.
 */
function run(bin, cmdArgs, cwd) {
    const file = WIN ? `${bin}.cmd` : bin;
    const args = WIN ? cmdArgs.map((a) => `"${a}"`) : cmdArgs;
    return execFileSync(file, args, {
        cwd,
        encoding: 'utf8',
        shell: WIN,
        stdio: ['ignore', 'pipe', 'pipe'],
        maxBuffer: 64 * 1024 * 1024,
    }).trim();
}

const DIAG_WITH_FILE = /^(.+?)\(\d+,\d+\):\s+error TS(\d+):/;
const DIAG_ANY = /\berror TS(\d+):/;

const npm = (cmdArgs, cwd) => run('npm', cmdArgs, cwd);

function readJSON(path) {
    return JSON.parse(readFileSync(path, 'utf8'));
}

function toPosix(p) {
    return p.replace(/\\/g, '/');
}

function safeRealpath(p) {
    try {
        return realpathSync(p);
    } catch {
        return resolve(p);
    }
}

/** Workspace packages that declare at least one MemberJunction dependency. */
function packagesToCheck(targets) {
    if (targets.length) {
        return targets.map((t) => {
            const dir = resolve(REPO, t);
            if (!existsSync(join(dir, 'package.json'))) {
                console.error(`No such package: ${t} (missing ${join(dir, 'package.json')})`);
                process.exit(1);
            }
            return dir;
        });
    }
    const root = join(REPO, 'packages');
    return readdirSync(root)
        .map((d) => join(root, d))
        .filter((d) => existsSync(join(d, 'package.json')) && existsSync(join(d, 'tsconfig.json')))
        .filter((d) => Object.keys(allDeps(readJSON(join(d, 'package.json')))).some((k) => k.startsWith(SCOPE)));
}

/** What WE install: dev included, because our own build uses them. */
const allDeps = (pkg) => ({ ...pkg.dependencies, ...pkg.devDependencies, ...pkg.peerDependencies });

/**
 * What a CONSUMER of a published package installs. npm never installs a dependency's
 * devDependencies, so walking them invents transitive work and reports misses that can never
 * affect anyone - `@memberjunction/ng-test-utils`, published only as a 0.0.1 placeholder, is a
 * devDependency of a dozen MJ packages and would otherwise be reported as missing every run.
 */
const runtimeDeps = (pkg) => ({ ...pkg.dependencies, ...pkg.peerDependencies });

/**
 * WHAT CI INSTALLS, read from pnpm-lock.yaml.
 *
 * `npm view <name>@<range> version` answers "the newest release the range admits", and nobody
 * installs that. CI runs `--frozen-lockfile`, so CI installs the version the lockfile names.
 *
 * The lockfile is YAML and this repo has no YAML parser, so this reads only the three shapes pnpm v9
 * writes a resolved version in, each confined to the section it appears in:
 *
 *   importers:   '@memberjunction/core':               a key, then `version:` on a later line
 *                  specifier: ^6.1.0-edge.6
 *                  version: 6.1.0-edge.6
 *   packages:    '@memberjunction/core@6.1.0-edge.6':            the version is inside the key
 *   snapshots:   '@memberjunction/core': 6.1.0-edge.6            inline, under a dependencies map
 *
 * A value that is not a concrete version is skipped, so the `^6.1.0-edge.6` sitting in `overrides`,
 * and any `link:` or `workspace:`, are never mistaken for a pin.
 */
function readLockfile(repoDir = REPO) {
    const path = join(repoDir, 'pnpm-lock.yaml');
    const byImporter = new Map(); // 'packages/Angular' -> Map<name, version>
    const everywhere = new Map(); // name -> Set<version>
    if (!existsSync(path)) return { byImporter, everywhere, present: false };

    const add = (importerMap, name, raw) => {
        // `6.1.0-edge.6(typescript@5.4.5)` - the peer suffix is not part of the version
        const version = raw.trim().replace(/\(.*$/, '').replace(/^['"]|['"]$/g, '').trim();
        if (!/^\d/.test(version)) return; // a range, link:, workspace:, file: - not a pin
        if (importerMap) importerMap.set(name, version);
        if (!everywhere.has(name)) everywhere.set(name, new Set());
        everywhere.get(name).add(version);
    };

    let section = null;  // the top-level block we are inside
    let importer = null; // the Map for the importer block we are inside, if any
    let pending = null;  // a dependency name awaiting its `version:` line
    for (const line of readFileSync(path, 'utf8').split(/\r?\n/)) {
        if (/^\S/.test(line)) {
            section = line.replace(/:.*$/, '').trim();
            importer = null;
            pending = null;
            continue;
        }

        // `  packages/Angular:` - only inside `importers:`, so that a `packages:` key which happens
        // to look like a path cannot open a phantom importer and collect other packages' versions.
        if (section === 'importers') {
            const imp = line.match(/^ {2}(\S[^:]*):\s*$/);
            if (imp) {
                importer = new Map();
                byImporter.set(imp[1].trim(), importer);
                pending = null;
                continue;
            }
        }

        if (section === 'packages' || section === 'snapshots') {
            const keyed = line.match(/^ {2}'?(@memberjunction\/[^@'\s]+)@([^'\s]+?)'?:\s*$/);
            if (keyed) {
                add(null, keyed[1], keyed[2]);
                pending = null;
                continue;
            }
        }

        if (section !== 'importers' && section !== 'snapshots') continue;

        const inline = line.match(/^\s+'?(@memberjunction\/[^@'\s]+)'?:\s+(\S.*)$/);
        if (inline) {
            add(importer, inline[1], inline[2]);
            pending = null;
            continue;
        }
        const bare = line.match(/^\s+'?(@memberjunction\/[^@'\s]+)'?:\s*$/);
        if (bare) {
            pending = bare[1];
            continue;
        }
        if (pending) {
            const version = line.match(/^\s+version:\s*(\S.*)$/);
            if (version) {
                add(importer, pending, version[1]);
                pending = null;
                continue;
            }
            if (!/^\s+specifier:/.test(line)) pending = null;
        }
    }
    return { byImporter, everywhere, present: true };
}

/**
 * The version the lockfile pins for `name`, or null when it does not carry exactly one.
 *
 * The importer's own map wins: that is literally the line CI installs for this package. The
 * repo-wide map serves the transitive walk, where the edge is one published package's dependency on
 * another and no importer has an opinion. A name the lockfile resolves two ways is NOT guessed at -
 * a bad guess here is a check that passes against a version this package never sees, which is the
 * whole defect being fixed.
 */
function lockedVersion(lock, name, importerKey) {
    const mine = importerKey && lock.byImporter.get(importerKey)?.get(name);
    if (mine) return mine;
    const all = lock.everywhere.get(name);
    if (!all || all.size !== 1) return null;
    return [...all][0];
}

// ── Third-party pnpm store resolution ───────────────────────────────────────────────────────────

/**
 * Locate the nearest pnpm virtual store (`node_modules/.pnpm`) starting at `startDir` and walking
 * up to the filesystem root. Works in standalone clones, git worktrees with symlinked node_modules,
 * and parent-installed `mj dev workspace` trees.
 */
export function findPnpmStore(startDir = REPO) {
    let cur = resolve(startDir);
    while (true) {
        const pnpmDir = join(cur, 'node_modules', '.pnpm');
        if (existsSync(pnpmDir)) {
            return {
                pnpmDir: safeRealpath(pnpmDir),
                rootNodeModules: safeRealpath(join(cur, 'node_modules')),
            };
        }
        const parent = dirname(cur);
        if (parent === cur) return null;
        cur = parent;
    }
}

/** Build an index of `@memberjunction+<pkg>@<ver>` -> store directory paths inside `.pnpm`. */
function indexPnpmMJEntries(pnpmDir) {
    const index = new Map();
    if (!pnpmDir || !existsSync(pnpmDir)) return index;
    for (const entry of readdirSync(pnpmDir)) {
        if (!entry.startsWith('@memberjunction+')) continue;
        const atIdx = entry.indexOf('@', 1);
        if (atIdx < 0) continue;
        const rest = entry.slice(atIdx + 1);
        const version = rest.split('_')[0];
        const key = `${entry.slice(0, atIdx)}@${version}`;
        if (!index.has(key)) index.set(key, []);
        const full = join(pnpmDir, entry);
        // Prefer the exact (no peer suffix) directory first if both exist.
        if (entry === key) index.get(key).unshift(full);
        else index.get(key).push(full);
    }
    return index;
}

function ensureDirSymlink(target, linkPath, skipExisting) {
    try {
        if (!statSync(target).isDirectory()) return false;
    } catch {
        return false;
    }
    try {
        const stat = lstatSync(linkPath);
        if (stat.isSymbolicLink() && readlinkSync(linkPath) === target) return true;
        if (skipExisting) return false;
        rmSync(linkPath, { recursive: true, force: true });
    } catch {
        // linkPath does not exist yet
    }
    symlinkSync(target, linkPath, WIN ? 'junction' : 'dir');
    return true;
}

/**
 * Symlink third-party packages from `sourceNodeModules` into `targetNodeModules`.
 *
 * Strictly skips dotfiles (`.bin`, `.pnpm`, `.modules.yaml`), `@memberjunction`, and `@mj-biz-apps`
 * so unpacked tarballs can NEVER accidentally fall back to local workspace links or installed MJ
 * packages. Scoped namespaces (`@types`, `@angular`, etc.) become real directories whose children
 * are symlinked individually so multiple layers (`.pnpm/node_modules` + root `node_modules`) merge.
 */
export function linkThirdPartyEntries(sourceNodeModules, targetNodeModules, { skipExisting = false } = {}) {
    if (!sourceNodeModules || !existsSync(sourceNodeModules)) return 0;
    const canonicalSource = safeRealpath(sourceNodeModules);
    mkdirSync(targetNodeModules, { recursive: true });
    let count = 0;

    for (const entry of readdirSync(canonicalSource)) {
        if (entry.startsWith('.') || SKIP_LINK_ENTRIES.has(entry)) continue;
        const srcEntry = join(canonicalSource, entry);
        if (entry.startsWith('@')) {
            let children;
            try {
                if (!statSync(srcEntry).isDirectory()) continue;
                children = readdirSync(srcEntry);
            } catch {
                continue;
            }
            const scopeDir = join(targetNodeModules, entry);
            mkdirSync(scopeDir, { recursive: true });
            for (const sub of children) {
                if (sub.startsWith('.')) continue;
                if (ensureDirSymlink(join(srcEntry, sub), join(scopeDir, sub), skipExisting)) count++;
            }
        } else if (ensureDirSymlink(srcEntry, join(targetNodeModules, entry), skipExisting)) {
            count++;
        }
    }
    return count;
}

function computeStoreStamp(sourceDirs, storeInfo) {
    const parts = sourceDirs.map((d) => safeRealpath(d));
    const modulesYaml = storeInfo ? join(storeInfo.rootNodeModules, '.modules.yaml') : null;
    if (modulesYaml && existsSync(modulesYaml)) {
        parts.push(`modules:${statSync(modulesYaml).mtimeMs}`);
    } else if (storeInfo && existsSync(storeInfo.pnpmDir)) {
        parts.push(`pnpm:${statSync(storeInfo.pnpmDir).mtimeMs}`);
    }
    return parts.join('|');
}

function syncDirWithStamp(targetDir, stamp, refresh, populate) {
    const stampPath = join(targetDir, '.store-stamp');
    if (!refresh && existsSync(stampPath)) {
        try {
            if (readFileSync(stampPath, 'utf8') === stamp) return true;
        } catch {
            // Re-sync below
        }
    }
    if (existsSync(targetDir)) rmSync(targetDir, { recursive: true, force: true });
    mkdirSync(targetDir, { recursive: true });
    const linked = populate(targetDir);
    if (linked > 0) writeFileSync(stampPath, stamp);
    return linked > 0;
}

/**
 * Populate `CACHE/node_modules` with third-party packages from pnpm's hoisted store and the root
 * `node_modules`, excluding `@memberjunction` and `@mj-biz-apps`. Because every unpacked tarball
 * sits under `CACHE/<pkg>/<version>/package/`, TypeScript walks up to `CACHE/node_modules` for
 * transitive third-party imports (`type-graphql`, `express`, `rxjs`, `@types/*`, etc.).
 */
export function syncSharedThirdPartyStore(cacheDir, storeInfo, refresh = false) {
    if (!storeInfo) return false;
    const hoistedNM = join(storeInfo.pnpmDir, 'node_modules');
    const sources = [hoistedNM, storeInfo.rootNodeModules].filter((d) => existsSync(d));
    if (!sources.length) return false;

    const targetNM = join(cacheDir, 'node_modules');
    const stamp = computeStoreStamp(sources, storeInfo);
    return syncDirWithStamp(targetNM, stamp, refresh, (dst) => {
        let count = 0;
        for (let i = 0; i < sources.length; i++) {
            count += linkThirdPartyEntries(sources[i], dst, { skipExisting: i > 0 });
        }
        return count;
    });
}

function resolvePackageStoreNodeModules(name, version, storeInfo, workspaceDir, pnpmIndex) {
    const encoded = name.replace('/', '+');
    const key = `${encoded}@${version}`;
    let fallbackSiblingNM = null;

    // 1. Prefer the exact .pnpm entry the workspace package itself resolves to, if it matches version.
    const wsLink = workspaceDir ? join(workspaceDir, 'node_modules', name) : null;
    if (wsLink && existsSync(wsLink)) {
        const real = safeRealpath(wsLink);
        if (storeInfo && isInsideDir(real, storeInfo.pnpmDir)) {
            const relSeg = relative(storeInfo.pnpmDir, real).split(/[\\/]/)[0];
            if (relSeg === key || relSeg.startsWith(`${key}_`)) {
                const candidate = join(storeInfo.pnpmDir, relSeg, 'node_modules');
                if (existsSync(candidate)) return candidate;
            }
        } else {
            // In an `mj dev workspace`, the symlink points to `../MJ/packages/<Pkg>`.
            const siblingNM = join(real, 'node_modules');
            if (existsSync(siblingNM)) fallbackSiblingNM = siblingNM;
        }
    }

    // 2. Look up matching `@memberjunction+<pkg>@<ver>*` in `.pnpm`.
    const indexed = pnpmIndex?.get(key);
    if (indexed?.length) {
        const candidate = join(indexed[0], 'node_modules');
        if (existsSync(candidate)) return candidate;
    }

    // 3. Fallback for unhoisted `mj dev workspace` checkouts: borrow ONLY third-party deps.
    return fallbackSiblingNM;
}

/**
 * Link an individual published MJ package's exact third-party deps into `<destDir>/node_modules`
 * (right beside `<destDir>/package`), excluding `@memberjunction` and `@mj-biz-apps`. Closer to
 * the unpacked package than `CACHE/node_modules`, so exact per-package dependency versions win.
 */
export function linkPackageThirdPartyDeps(name, version, destDir, storeInfo, workspaceDir, pnpmIndex, refresh = false) {
    const sourceNM = resolvePackageStoreNodeModules(name, version, storeInfo, workspaceDir, pnpmIndex);
    if (!sourceNM) return false;
    const targetNM = join(destDir, 'node_modules');
    const stamp = computeStoreStamp([sourceNM], storeInfo);
    return syncDirWithStamp(targetNM, stamp, refresh, (dst) => linkThirdPartyEntries(sourceNM, dst));
}

// ── Published declarations & subpath exports ────────────────────────────────────────────────────

function jsToDtsCandidates(relPath) {
    if (!relPath || typeof relPath !== 'string') return [];
    if (DTS_EXT.test(relPath)) return [relPath];
    if (/\.mjs$/.test(relPath)) return [relPath.replace(/\.mjs$/, '.d.mts'), relPath.replace(/\.mjs$/, '.d.ts')];
    if (/\.cjs$/.test(relPath)) return [relPath.replace(/\.cjs$/, '.d.cts'), relPath.replace(/\.cjs$/, '.d.ts')];
    if (/\.js$/.test(relPath)) return [relPath.replace(/\.js$/, '.d.ts')];
    return [];
}

function srcToDtsCandidates(relPath) {
    if (!relPath || typeof relPath !== 'string') return [];
    const distPath = relPath.replace(/^(\.\/)?src\//, '$1dist/');
    if (/\.mts$/.test(distPath)) return [distPath.replace(/\.mts$/, '.d.mts'), distPath.replace(/\.mts$/, '.d.ts')];
    if (/\.cts$/.test(distPath)) return [distPath.replace(/\.cts$/, '.d.cts'), distPath.replace(/\.cts$/, '.d.ts')];
    if (/\.ts$/.test(distPath)) return [distPath.replace(/\.ts$/, '.d.ts')];
    return [];
}

function extractConditionalTargets(value) {
    if (typeof value === 'string') return [value];
    if (!value || typeof value !== 'object' || Array.isArray(value)) return [];
    const out = [];
    for (const key of ['types', 'import', 'default', 'node', 'require']) {
        if (key in value) out.push(...extractConditionalTargets(value[key]));
    }
    return out;
}

function getRootTypesEntry(pkg) {
    if (pkg.types) return pkg.types;
    if (pkg.typings) return pkg.typings;
    const rootExp = pkg.exports && typeof pkg.exports === 'object' && !Array.isArray(pkg.exports)
        ? pkg.exports['.']
        : null;
    if (rootExp && typeof rootExp === 'object' && typeof rootExp.types === 'string') {
        return rootExp.types;
    }
    return '';
}

/**
 * When a published package declares TypeScript source as its `types` entry (e.g.
 * `@memberjunction/server@6.1.5`'s `"types": "./src/index.ts"`), check whether the tarball ALSO
 * ships compiled `.d.ts` declarations next to `main` or under `dist/`. Returns the absolute path
 * to the published `.d.ts` file if found, or `null` for a genuinely source-only package.
 */
export function findPublishedDeclaration(pkgDir, pkg) {
    const typesEntry = getRootTypesEntry(pkg);
    const candidates = [];

    const rootExport = pkg.exports && typeof pkg.exports === 'object' && !Array.isArray(pkg.exports)
        ? pkg.exports['.']
        : null;
    for (const t of extractConditionalTargets(rootExport)) {
        candidates.push(...jsToDtsCandidates(t));
    }
    candidates.push(...jsToDtsCandidates(pkg.main));
    candidates.push(...srcToDtsCandidates(typesEntry));
    candidates.push('./dist/index.d.ts');

    const seen = new Set();
    for (const rel of candidates) {
        if (!rel || seen.has(rel)) continue;
        seen.add(rel);
        const abs = join(pkgDir, rel);
        if (existsSync(abs)) return abs;
    }
    return null;
}

/**
 * Map subpath entries from `pkg.exports` (e.g. `./core`, `./registry`, `./checks/*`, `./cache`)
 * into `tsconfig.paths` entries pointing strictly into the unpacked published tarball. Without
 * this, subpath imports miss `paths["pkg/*"] = ["<dir>/*"]` and silently fall back to workspace
 * `node_modules`.
 */
export function collectSubpathExports(name, pkgDir, pkg) {
    const mapped = {};
    if (!pkg.exports || typeof pkg.exports !== 'object' || Array.isArray(pkg.exports)) return mapped;

    for (const [subpath, target] of Object.entries(pkg.exports)) {
        if (!subpath.startsWith('./') || subpath === './package.json') continue;
        const relSubpath = subpath.slice(2);
        const targets = extractConditionalTargets(target);
        if (!targets.length) continue;

        if (subpath.includes('*')) {
            const first = targets[0];
            const pattern = first.replace(/(\.d)?\.[cm]?[jt]s$/, '');
            mapped[`${name}/${relSubpath}`] = [toPosix(join(pkgDir, pattern))];
            continue;
        }

        let resolved = null;
        for (const t of targets) {
            const dtsCandidates = [...jsToDtsCandidates(t), ...srcToDtsCandidates(t)];
            for (const candidate of dtsCandidates) {
                const abs = join(pkgDir, candidate);
                if (existsSync(abs)) {
                    resolved = abs;
                    break;
                }
            }
            if (resolved) break;
        }
        if (!resolved) {
            for (const t of targets) {
                const rawAbs = join(pkgDir, t);
                if (existsSync(rawAbs)) {
                    resolved = rawAbs;
                    break;
                }
            }
        }
        if (resolved) mapped[`${name}/${relSubpath}`] = [toPosix(resolved)];
    }
    return mapped;
}

// ── Diagnostic classification & verdict ─────────────────────────────────────────────────────────

function isInsideDir(filePath, dirPath) {
    const check = (a, b) => {
        const rel = relative(b, a);
        return rel === '' || (!rel.startsWith('..') && !isAbsolute(rel));
    };
    if (check(filePath, dirPath)) return true;
    return check(safeRealpath(filePath), safeRealpath(dirPath));
}

/**
 * Separate `tsc` errors into:
 *   - `mine`: diagnostics in this workspace package's own files (not inside `node_modules` or
 *     `cacheDir`)
 *   - `unbuilt`: subset of `mine` caused by unbuilt sibling `@mj-biz-apps/*` packages
 *   - `sourceTypedUnresolved`: module-resolution errors (`TS2307`/`TS2882`) occurring inside
 *     genuinely source-only published MJ packages
 */
export function classifyDiagnostics(errors, pkgDir, cacheDir, sourceTypedDirs = []) {
    const mine = [];
    const sourceTypedUnresolved = [];
    const pkgNodeModules = join(pkgDir, 'node_modules');

    for (const line of errors.split(/\r?\n/)) {
        if (!DIAG_ANY.test(line)) continue;
        const fileMatch = line.match(DIAG_WITH_FILE);
        if (!fileMatch) {
            mine.push(line);
            continue;
        }
        const rawFile = fileMatch[1].trim();
        const code = Number(fileMatch[2]);
        const absFile = resolve(pkgDir, rawFile);

        const inPackage =
            isInsideDir(absFile, pkgDir) &&
            !isInsideDir(absFile, pkgNodeModules) &&
            !isInsideDir(absFile, cacheDir) &&
            !rawFile.includes('node_modules') &&
            !rawFile.includes('.cache');

        if (inPackage) {
            mine.push(line);
        } else if ((code === 2307 || code === 2882) && sourceTypedDirs.some((d) => isInsideDir(absFile, d))) {
            sourceTypedUnresolved.push(line);
        }
    }

    const unbuilt = mine.filter((l) => /TS2307/.test(l) && /@mj-biz-apps\//.test(l));
    return { mine, unbuilt, sourceTypedUnresolved };
}

/**
 * Decide a package's check verdict before printing anything.
 *
 * A source-typed published dependency only downgrades repo errors to `inconclusive` when its own
 * TypeScript source genuinely failed to resolve third-party imports (`sourceTypedUnresolved`).
 * When all of its imports resolved (e.g. via the linked pnpm store), errors inside MJ's own source
 * are filtered out by path and any errors in this repo's source are reported as `failed`.
 */
export function decideVerdict(diag, report) {
    if (diag.mine.length && diag.unbuilt.length) return 'inconclusive';
    if (report.sourceTyped.length && diag.sourceTypedUnresolved.length) return 'inconclusive';
    if (diag.mine.length) return 'failed';
    if (report.unresolvable.length) return 'inconclusive';
    return 'ok';
}

// ── Package fetching & execution ────────────────────────────────────────────────────────────────

function createFetcher(lock, refresh, storeInfo, pnpmIndex) {
    const newest = new Map();
    const unpacked = new Map();

    function npmNewest(name, range) {
        const key = `${name}@${range}`;
        if (newest.has(key)) return newest.get(key);
        let version = null;
        try {
            version = JSON.parse(npm(['view', `${name}@${range}`, 'version', '--json'], REPO));
            if (Array.isArray(version)) version = version[version.length - 1];
        } catch {
            version = null; // unpublished, or a range npm cannot satisfy - reported by the caller
        }
        newest.set(key, version);
        return version;
    }

    function unpack(name, version, workspaceDir) {
        const key = `${name}@${version}`;
        const dest = join(CACHE, name.replace('/', '__'), version);
        if (!unpacked.has(key)) {
            if (refresh && existsSync(dest)) rmSync(dest, { recursive: true, force: true });
            if (!existsSync(join(dest, 'package', 'package.json'))) {
                mkdirSync(dest, { recursive: true });
                const tarball = npm(['pack', `${name}@${version}`, '--silent', '--pack-destination', dest], REPO)
                    .split(/\r?\n/)
                    .pop()
                    .trim();
                execFileSync('tar', ['-xzf', tarball], { cwd: dest, stdio: 'ignore' });
            }
            linkPackageThirdPartyDeps(name, version, dest, storeInfo, workspaceDir, pnpmIndex, refresh);
            unpacked.set(key, join(dest, 'package'));
        } else if (!existsSync(join(dest, 'node_modules', '.store-stamp'))) {
            linkPackageThirdPartyDeps(name, version, dest, storeInfo, workspaceDir, pnpmIndex, false);
        }
        return unpacked.get(key);
    }

    function fetchPublished(name, range, importerKey, workspaceDir, report) {
        let version = lockedVersion(lock, name, importerKey);
        const pinned = Boolean(version);
        if (!pinned) {
            if (lock.everywhere.has(name)) {
                report.unresolvable.push(
                    `${name} - pnpm-lock.yaml resolves it ${lock.everywhere.get(name).size} different ways`
                        + ` and this package's importer does not say which; not guessed at`,
                );
                return null;
            }
            version = npmNewest(name, range);
            if (!version) {
                report.unresolvable.push(`${name}@${range} - not in pnpm-lock.yaml, and npm cannot satisfy the range`);
                return null;
            }
        }

        try {
            const dir = unpack(name, version, workspaceDir);
            if (pinned) report.fromLock++;
            else report.fromNpm.push(`${name}@${version}`);
            return { version, dir };
        } catch {
            report.unresolvable.push(
                pinned
                    ? `${name}@${version} - pinned by pnpm-lock.yaml, but npm will not serve it`
                    : `${name}@${version} - npm will not serve it`,
            );
            return null;
        }
    }

    /**
     * The published tree, walked transitively: a published `.d.ts` imports its own MemberJunction
     * dependencies, and those must resolve to published copies too or TypeScript falls back to the
     * workspace link and the whole check quietly tests nothing.
     */
    function collectPublished(entryDeps, report, importerKey, workspaceDir) {
        const paths = {};
        const queue = Object.entries(entryDeps).filter(([n]) => n.startsWith(SCOPE));
        const seen = new Set();

        while (queue.length) {
            const [name, range] = queue.shift();
            if (seen.has(name)) continue;
            seen.add(name);

            const got = fetchPublished(name, range, importerKey, workspaceDir, report);
            if (!got) continue; // fetchPublished has already recorded precisely why
            report.fetched.push(`${name}@${got.version}`);

            const pkg = readJSON(join(got.dir, 'package.json'));
            const typesEntry = getRootTypesEntry(pkg);
            if (typesEntry && !DTS_EXT.test(typesEntry)) {
                const dtsPath = findPublishedDeclaration(got.dir, pkg);
                if (dtsPath) {
                    report.dtsOverride.push(`${name} (types: ${typesEntry} -> ${toPosix(relative(got.dir, dtsPath))})`);
                    paths[name] = [toPosix(dtsPath)];
                } else {
                    report.sourceTyped.push(`${name} (types: ${typesEntry})`);
                    report.sourceTypedDirs.push(got.dir);
                    paths[name] = [toPosix(got.dir)];
                }
            } else {
                paths[name] = [toPosix(got.dir)];
            }

            Object.assign(paths, collectSubpathExports(name, got.dir, pkg));
            paths[`${name}/*`] = [toPosix(join(got.dir, '*'))];

            for (const [n, r] of Object.entries(runtimeDeps(pkg))) {
                if (n.startsWith(SCOPE) && !seen.has(n)) queue.push([n, r]);
            }
        }
        return paths;
    }

    return { collectPublished };
}

function reportVerdict(verdict, diag, report) {
    if (diag.mine.length && diag.unbuilt.length) {
        console.log(`  CANNOT CHECK: ${diag.unbuilt.length} error(s) are missing WORKSPACE packages, not MemberJunction:`);
        for (const line of diag.unbuilt.slice(0, 3)) console.log(`      ${line.trim()}`);
        console.log('  Those are this repo\'s own packages, read from their `dist`, so the tree is not');
        console.log('  built. Run `pnpm build` and re-run. Nothing downstream of those imports has been');
        console.log('  checked against MemberJunction at all.');
    } else if (verdict === 'inconclusive' && report.sourceTyped.length && diag.sourceTypedUnresolved.length) {
        console.log('  INCONCLUSIVE - a source-only dependency could not resolve its own third-party imports:');
        for (const st of report.sourceTyped) console.log(`      ${st}`);
        for (const line of diag.sourceTypedUnresolved.slice(0, 3)) console.log(`      ${line.trim()}`);
        console.log('  Reported, not failed. CI installs the real dependency tree and resolves them.');
        for (const line of diag.mine.slice(0, 5)) console.log(`      ${line.trim()}`);
    } else if (verdict === 'failed') {
        process.stdout.write(`  ${diag.mine.length} error(s) against PUBLISHED MemberJunction:\n`);
        for (const line of diag.mine.slice(0, 20)) process.stdout.write(`    ${line.trim()}\n`);
        if (diag.mine.length > 20) process.stdout.write(`    ... and ${diag.mine.length - 20} more\n`);
    } else if (verdict === 'inconclusive' && report.unresolvable.length) {
        /**
         * ONE UNRESOLVED DEPENDENCY IS NOT A PASS WITH A FOOTNOTE.
         *
         * TypeScript has no path override for a name that did not resolve, so it resolves that one
         * through the workspace link - the local `dist` this whole script exists to look past - and
         * every import reached through it is checked against the wrong copy. The package compiles
         * clean and used to print OK. It is not OK, it is unknown, and unknown outranks the pass.
         */
        console.log('  INCONCLUSIVE - it compiles, but these resolved through the workspace link, not npm:');
        for (const miss of report.unresolvable) console.log(`      ${miss}`);
        console.log('  Whatever they declare is being read from the local build, so this run does not');
        console.log('  cover anything that goes through them.');
    } else {
        process.stdout.write(`  OK - compiles against published MemberJunction\n`);
    }
}

function checkPackage(dir, fetcher) {
    const name = toPosix(relative(REPO, dir));
    const pkg = readJSON(join(dir, 'package.json'));
    const report = {
        fetched: [],
        unresolvable: [],
        sourceTyped: [],
        sourceTypedDirs: [],
        dtsOverride: [],
        fromLock: 0,
        fromNpm: [],
    };

    process.stdout.write(`\n${name}\n`);
    // `name` doubles as the importer key: pnpm-lock.yaml names importers by workspace-relative path.
    const paths = fetcher.collectPublished(allDeps(pkg), report, name, dir);

    // Say where each version came from. "Resolved from npm" was true of the old behaviour and is
    // the thing that was wrong with it, so the run should not be able to claim it without showing it.
    const parts = [`${report.fromLock} pinned by pnpm-lock.yaml`];
    if (report.fromNpm.length) parts.push(`${report.fromNpm.length} newest-in-range from npm`);
    process.stdout.write(`  resolved ${report.fetched.length} published package(s): ${parts.join(', ')}\n`);
    for (const guess of report.fromNpm) {
        process.stdout.write(`  NOT IN LOCKFILE, using newest in range: ${guess}\n`);
    }
    for (const dts of report.dtsOverride) {
        process.stdout.write(`  using published declarations instead of source types: ${dts}\n`);
    }
    for (const miss of report.unresolvable) {
        process.stdout.write(`  UNRESOLVED: ${miss}\n`);
    }

    if (!report.fetched.length) {
        console.log('  CANNOT CHECK: not one MemberJunction dependency resolved.');
        console.log('  Reporting success here would be a lie: with no path overrides TypeScript falls');
        console.log('  back to the workspace links, which is exactly what this exists to look past.');
        return 'cannot-check';
    }

    const out = join(CACHE, '_tsconfig', name.replace(/[\\/]/g, '__'));
    mkdirSync(out, { recursive: true });
    const configPath = join(out, 'tsconfig.published.json');
    writeFileSync(
        configPath,
        JSON.stringify(
            {
                extends: toPosix(join(dir, 'tsconfig.json')),
                compilerOptions: {
                    noEmit: true,
                    baseUrl: toPosix(dir),
                    paths,
                    // The published copies are consumed as declarations only; their own build errors
                    // are not this repo's problem and would drown the signal.
                    skipLibCheck: true,
                },
                include: [toPosix(join(dir, 'src/**/*'))],
            },
            null,
            2,
        ),
    );

    let errors = '';
    try {
        run('npx', ['tsc', '-p', configPath], dir);
    } catch (err) {
        errors = `${err.stdout ?? ''}${err.stderr ?? ''}`;
    }

    const diag = classifyDiagnostics(errors, dir, CACHE, report.sourceTypedDirs);
    const verdict = decideVerdict(diag, report);
    reportVerdict(verdict, diag, report);
    return verdict;
}

function main() {
    const args = process.argv.slice(2);
    const refresh = args.includes('--refresh');
    const targets = args.filter((a) => !a.startsWith('--'));

    const dirs = packagesToCheck(targets);
    if (!dirs.length) {
        console.log('No workspace package declares a MemberJunction dependency.');
        process.exit(0);
    }

    const lock = readLockfile(REPO);
    if (!lock.present || !lock.everywhere.size) {
        console.log(
            lock.present
                ? 'WARNING: pnpm-lock.yaml carries no MemberJunction version this script could read.'
                : 'WARNING: no pnpm-lock.yaml here.',
        );
        console.log('Versions will come from `npm view`, which answers "newest in range" - NOT the version');
        console.log('CI installs. A pass from this run is unproven.');
    }

    const storeInfo = findPnpmStore(REPO);
    syncSharedThirdPartyStore(CACHE, storeInfo, refresh);
    const pnpmIndex = indexPnpmMJEntries(storeInfo?.pnpmDir);
    const fetcher = createFetcher(lock, refresh, storeInfo, pnpmIndex);

    let failed = 0;
    let unresolved = 0;
    let inconclusive = 0;
    for (const dir of dirs) {
        const verdict = checkPackage(dir, fetcher);
        if (verdict === 'failed') failed++;
        else if (verdict === 'cannot-check') unresolved++;
        else if (verdict === 'inconclusive') inconclusive++;
    }

    console.log('');
    if (unresolved) {
        console.log(`${unresolved} package(s) COULD NOT BE CHECKED: no MemberJunction dependency resolved.`);
        console.log('That is a verdict on this run, not on the code. Check access to the npm registry and re-run.');
    }
    if (failed) {
        console.log(`${failed} package(s) use MemberJunction API that is not published yet.`);
        console.log('CI installs the version pnpm-lock.yaml pins, so this is what CI will see regardless of how');
        console.log('the local workspace is linked.');
    }
    if (failed || unresolved) process.exit(1);

    const checked = dirs.length - inconclusive;
    console.log(`${checked} of ${dirs.length} package(s) compile against published MemberJunction.`);
    if (inconclusive) {
        console.log(
            `${inconclusive} INCONCLUSIVE - not checked at all, for the reason given above. This run`
                + ` proves nothing about ${inconclusive === 1 ? 'that package' : 'those packages'}.`,
        );
    }
}

if (process.argv[1] && realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url))) {
    main();
}

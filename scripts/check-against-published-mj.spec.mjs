// Regression and unit tests for scripts/check-against-published-mj.mjs.
//
// Plain Node stdlib only, completely offline (runs in CI repo:guards without pnpm install or
// network access). Tests that invoke real `tsc` run when the local workspace has TypeScript
// installed and skip cleanly otherwise.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { existsSync, lstatSync, mkdirSync, mkdtempSync, readlinkSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  classifyDiagnostics,
  collectSubpathExports,
  decideVerdict,
  findPnpmStore,
  findPublishedDeclaration,
  linkPackageThirdPartyDeps,
  linkThirdPartyEntries,
  syncSharedThirdPartyStore,
} from './check-against-published-mj.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = dirname(HERE);
const SCRIPT = join(HERE, 'check-against-published-mj.mjs');
const LOCAL_TSC = join(REPO_ROOT, 'node_modules', 'typescript', 'bin', 'tsc');

function withTempDir(prefix, fn) {
  const dir = mkdtempSync(join(tmpdir(), prefix));
  try {
    return fn(dir);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

// tooling-4: an explicit target argument that doesn't exist crashed with a raw Node ENOENT
// stack trace, even though the script's own usage doc shows exactly this argument form. Fails
// without the fix because the process dies with an uncaught-exception stack trace instead of a
// clear message.
test('check-against-published-mj.mjs reports a clear error for a nonexistent explicit target', () => {
  const result = spawnSync(process.execPath, [SCRIPT, 'packages/DoesNotExist'], { encoding: 'utf8' });

  assert.notEqual(result.status, 0, 'expected a non-zero exit code');
  const output = result.stdout + result.stderr;
  assert.match(output, /no such package.*packages\/DoesNotExist/i, `expected a clear message, got:\n${output}`);
  assert.doesNotMatch(output, /\n\s+at /, `expected no raw stack trace, got:\n${output}`);
});

// #315: a published package whose package.json declares `types: "./src/index.ts"` (like
// @memberjunction/server@6.1.5) often still ships compiled declarations at dist/index.d.ts next to
// `main: "./dist/index.js"`. Preferring that published .d.ts avoids compiling MJ's raw TS source.
test('findPublishedDeclaration prefers a published .d.ts alongside main for source-typed packages', () => {
  withTempDir('pub-mj-dts-', (dir) => {
    mkdirSync(join(dir, 'dist'), { recursive: true });
    mkdirSync(join(dir, 'src'), { recursive: true });
    writeFileSync(join(dir, 'dist', 'index.js'), 'export {};\n');
    writeFileSync(join(dir, 'dist', 'index.d.ts'), 'export declare const Foo: string;\n');
    writeFileSync(join(dir, 'src', 'index.ts'), 'export const Foo = "x";\n');

    const pkg = { name: '@memberjunction/server', main: './dist/index.js', types: './src/index.ts' };
    const found = findPublishedDeclaration(dir, pkg);
    assert.equal(found, join(dir, 'dist', 'index.d.ts'));
  });
});

test('findPublishedDeclaration returns null when a source-typed package ships no .d.ts', () => {
  withTempDir('pub-mj-src-only-', (dir) => {
    mkdirSync(join(dir, 'src'), { recursive: true });
    writeFileSync(join(dir, 'src', 'index.ts'), 'export const Foo = "x";\n');

    const pkg = { name: '@memberjunction/server', main: './dist/index.js', types: './src/index.ts' };
    assert.equal(findPublishedDeclaration(dir, pkg), null);
  });
});

test('collectSubpathExports maps exact and wildcard package.json exports into the unpacked package', () => {
  withTempDir('pub-mj-exports-', (dir) => {
    mkdirSync(join(dir, 'dist', 'core'), { recursive: true });
    mkdirSync(join(dir, 'dist', 'checks'), { recursive: true });
    writeFileSync(join(dir, 'dist', 'core', 'index.d.ts'), 'export type A = string;\n');
    writeFileSync(join(dir, 'dist', 'cache.d.ts'), 'export declare const c: number;\n');

    const pkg = {
      name: '@memberjunction/example',
      exports: {
        '.': { types: './dist/index.d.ts', default: './dist/index.js' },
        './core': { types: './dist/core/index.d.ts', default: './dist/core/index.js' },
        './cache': './dist/cache.js',
        './source-sub': { types: './src/cache.ts', default: './dist/cache.js' },
        './checks/*': { types: './dist/checks/*.d.ts', default: './dist/checks/*.js' },
        './package.json': './package.json',
      },
    };
    mkdirSync(join(dir, 'src'), { recursive: true });
    writeFileSync(join(dir, 'src', 'cache.ts'), 'export const c = 1;\n');
    const mapped = collectSubpathExports('@memberjunction/example', dir, pkg);
    assert.deepEqual(mapped['@memberjunction/example/core'], [join(dir, 'dist', 'core', 'index.d.ts')]);
    assert.deepEqual(mapped['@memberjunction/example/cache'], [join(dir, 'dist', 'cache.d.ts')]);
    assert.deepEqual(mapped['@memberjunction/example/source-sub'], [join(dir, 'dist', 'cache.d.ts')]);
    assert.deepEqual(mapped['@memberjunction/example/checks/*'], [join(dir, 'dist', 'checks', '*')]);
    assert.equal(mapped['@memberjunction/example'], undefined);
    assert.equal(mapped['@memberjunction/example/package.json'], undefined);
  });
});

// #315: third-party deps from pnpm's store must be linked for unpacked tarballs so imports like
// `type-graphql`, `express`, `rxjs`, and `@types/*` resolve, while @memberjunction and @mj-biz-apps
// are NEVER linked (preventing any fallback to local workspace links).
test('findPnpmStore locates node_modules/.pnpm in an ancestor workspace directory', () => {
  withTempDir('pub-mj-store-', (root) => {
    const pnpmDir = join(root, 'node_modules', '.pnpm');
    const repoDir = join(root, 'bizapps-common');
    mkdirSync(pnpmDir, { recursive: true });
    mkdirSync(repoDir, { recursive: true });

    const store = findPnpmStore(repoDir);
    assert.ok(store, 'expected to find ancestor .pnpm store');
    assert.equal(realpathSync(store.pnpmDir), realpathSync(pnpmDir));
    assert.equal(realpathSync(store.rootNodeModules), realpathSync(join(root, 'node_modules')));
  });
});

test('linkThirdPartyEntries links third-party deps and excludes @memberjunction, @mj-biz-apps, and dotfiles', () => {
  withTempDir('pub-mj-link-', (root) => {
    const src = join(root, 'src-nm');
    const dst = join(root, 'dst-nm');
    mkdirSync(join(src, '.bin'), { recursive: true });
    mkdirSync(join(src, 'type-graphql'), { recursive: true });
    mkdirSync(join(src, '@types', 'express'), { recursive: true });
    mkdirSync(join(src, '@memberjunction', 'server'), { recursive: true });
    mkdirSync(join(src, '@mj-biz-apps', 'common-entities'), { recursive: true });

    linkThirdPartyEntries(src, dst);

    assert.ok(lstatSync(join(dst, 'type-graphql')).isSymbolicLink());
    assert.ok(lstatSync(join(dst, '@types')).isDirectory(), 'scoped dir should be a real directory for merging');
    assert.ok(lstatSync(join(dst, '@types', 'express')).isSymbolicLink());
    assert.equal(existsSync(join(dst, '.bin')), false);
    assert.equal(existsSync(join(dst, '@memberjunction')), false);
    assert.equal(existsSync(join(dst, '@mj-biz-apps')), false);
  });
});

test('syncSharedThirdPartyStore merges scoped @types from .pnpm/node_modules and root node_modules', () => {
  withTempDir('pub-mj-sync-', (root) => {
    const rootNM = join(root, 'node_modules');
    const pnpmDir = join(rootNM, '.pnpm');
    const hoistedNM = join(pnpmDir, 'node_modules');
    const cacheDir = join(root, 'cache');

    mkdirSync(join(hoistedNM, 'type-graphql'), { recursive: true });
    mkdirSync(join(hoistedNM, '@types', 'express'), { recursive: true });
    mkdirSync(join(hoistedNM, '@memberjunction', 'server'), { recursive: true });
    mkdirSync(join(rootNM, '@types', 'node'), { recursive: true });
    mkdirSync(join(rootNM, '@memberjunction', 'core'), { recursive: true });

    const linked = syncSharedThirdPartyStore(cacheDir, { pnpmDir, rootNodeModules: rootNM }, false);
    assert.equal(linked, true);
    assert.ok(existsSync(join(cacheDir, 'node_modules', 'type-graphql')));
    assert.ok(existsSync(join(cacheDir, 'node_modules', '@types', 'express')));
    assert.ok(existsSync(join(cacheDir, 'node_modules', '@types', 'node')));
    assert.equal(existsSync(join(cacheDir, 'node_modules', '@memberjunction')), false);
  });
});

test('linkPackageThirdPartyDeps links exact per-package non-MJ deps from .pnpm store', () => {
  withTempDir('pub-mj-pkg-link-', (root) => {
    const rootNM = join(root, 'node_modules');
    const pnpmDir = join(rootNM, '.pnpm');
    const storeEntry = join(pnpmDir, '@memberjunction+server@6.3.0-edge.4_abc123', 'node_modules');
    const destDir = join(root, 'cache', '@memberjunction__server', '6.3.0-edge.4');

    mkdirSync(join(storeEntry, 'type-graphql'), { recursive: true });
    mkdirSync(join(storeEntry, 'express'), { recursive: true });
    mkdirSync(join(storeEntry, '@memberjunction', 'core'), { recursive: true });
    mkdirSync(join(destDir, 'package'), { recursive: true });

    const pnpmIndex = new Map([['@memberjunction+server@6.3.0-edge.4', [join(pnpmDir, '@memberjunction+server@6.3.0-edge.4_abc123')]]]);
    const linked = linkPackageThirdPartyDeps(
      '@memberjunction/server',
      '6.3.0-edge.4',
      destDir,
      { pnpmDir, rootNodeModules: rootNM },
      root,
      pnpmIndex,
      false,
    );

    assert.equal(linked, true);
    assert.equal(
      realpathSync(readlinkSync(join(destDir, 'node_modules', 'type-graphql'))),
      realpathSync(join(storeEntry, 'type-graphql')),
    );
    assert.ok(existsSync(join(destDir, 'node_modules', 'express')));
    assert.equal(existsSync(join(destDir, 'node_modules', '@memberjunction')), false);
  });
});

// #315: source-typed dependencies with resolved third-party imports must NOT force INCONCLUSIVE.
// Errors inside the published MJ source are filtered by path; errors in this repo's source fail.
test('classifyDiagnostics separates repo errors from published MJ source errors and source-typed TS2307s', () => {
  withTempDir('pub-mj-diag-', (root) => {
    const pkgDir = join(root, 'packages', 'Server');
    const cacheDir = join(root, 'cache');
    const srcTypedPkgDir = join(cacheDir, '@memberjunction__server', '6.1.5', 'package');
    mkdirSync(join(pkgDir, 'src'), { recursive: true });
    mkdirSync(join(srcTypedPkgDir, 'src'), { recursive: true });

    const rawOutput = [
      `${join(srcTypedPkgDir, 'src', 'internal.ts')}(12,5): error TS2322: Type 'string' is not assignable to type 'number'.`,
      `${join(srcTypedPkgDir, 'src', 'resolver.ts')}(3,25): error TS2307: Cannot find module 'missing-third-party'.`,
      `src/index.ts(10,10): error TS2305: Module '"@memberjunction/server"' has no exported member 'UnpublishedThing'.`,
    ].join('\n');

    const { mine, sourceTypedUnresolved } = classifyDiagnostics(rawOutput, pkgDir, cacheDir, [srcTypedPkgDir]);
    assert.equal(mine.length, 1);
    assert.match(mine[0], /src\/index\.ts.*UnpublishedThing/);
    assert.equal(sourceTypedUnresolved.length, 1);
    assert.match(sourceTypedUnresolved[0], /missing-third-party/);
  });
});

test('decideVerdict fails (not inconclusive) when a source-typed dep has all imports resolved and repo code fails', () => {
  const report = {
    sourceTyped: ['@memberjunction/server (types: ./src/index.ts)'],
    unresolvable: [],
  };
  const diag = {
    mine: [`src/index.ts(10,10): error TS2305: Module '"@memberjunction/server"' has no exported member 'UnpublishedThing'.`],
    unbuilt: [],
    sourceTypedUnresolved: [],
  };
  assert.equal(decideVerdict(diag, report), 'failed');
});

test('decideVerdict returns ok when a source-typed dep compiles with zero errors in repo files', () => {
  const report = {
    sourceTyped: ['@memberjunction/server (types: ./src/index.ts)'],
    unresolvable: [],
  };
  const diag = {
    mine: [],
    unbuilt: [],
    sourceTypedUnresolved: [],
  };
  assert.equal(decideVerdict(diag, report), 'ok');
});

test('decideVerdict returns inconclusive only when a source-typed dep genuinely fails to resolve its own imports', () => {
  const report = {
    sourceTyped: ['@memberjunction/server (types: ./src/index.ts)'],
    unresolvable: [],
  };
  const diagWithErrors = {
    mine: [`src/index.ts(10,10): error TS2305: Module '"@memberjunction/server"' has no exported member 'Arg'.`],
    unbuilt: [],
    sourceTypedUnresolved: [`../../cache/@memberjunction__server/6.1.5/package/src/index.ts(1,15): error TS2307: Cannot find module 'type-graphql'.`],
  };
  assert.equal(decideVerdict(diagWithErrors, report), 'inconclusive');

  // Even when repo code compiles cleanly, unresolved imports inside a source-only MJ dep can turn
  // exported types into `any` and mask errors — unknown outranks pass.
  const diagClean = {
    mine: [],
    unbuilt: [],
    sourceTypedUnresolved: diagWithErrors.sourceTypedUnresolved,
  };
  assert.equal(decideVerdict(diagClean, report), 'inconclusive');
});

test(
  'real tsc checks against sibling published .d.ts when a source-typed package also ships dist/index.d.ts',
  { skip: !existsSync(LOCAL_TSC) && 'typescript is not installed in this checkout' },
  () => {
    withTempDir('pub-mj-dts-e2e-', (root) => {
      const rootNM = join(root, 'node_modules');
      const pnpmDir = join(rootNM, '.pnpm');
      const hoistedNM = join(pnpmDir, 'node_modules');
      const cacheDir = join(root, 'cache');
      const pkgDir = join(root, 'packages', 'Server');

      mkdirSync(join(hoistedNM, 'fake-type-graphql'), { recursive: true });
      writeFileSync(
        join(hoistedNM, 'fake-type-graphql', 'package.json'),
        JSON.stringify({ name: 'fake-type-graphql', types: './index.d.ts' }),
      );
      writeFileSync(
        join(hoistedNM, 'fake-type-graphql', 'index.d.ts'),
        'export declare function Resolver(): ClassDecorator;\n',
      );

      // Exact @memberjunction/server@6.1.5 shape: package.json declares `types: "./src/index.ts"`
      // whose source references an uninstalled dev-only import, while dist/index.d.ts is shipped.
      const mjPkgDir = join(cacheDir, '@memberjunction__server', '6.1.5', 'package');
      mkdirSync(join(mjPkgDir, 'src'), { recursive: true });
      mkdirSync(join(mjPkgDir, 'dist'), { recursive: true });
      const mjPkg = { name: '@memberjunction/server', main: './dist/index.js', types: './src/index.ts' };
      writeFileSync(join(mjPkgDir, 'package.json'), JSON.stringify(mjPkg));
      writeFileSync(
        join(mjPkgDir, 'src', 'index.ts'),
        `import 'uninstalled-source-only-dep';\nexport { Resolver } from 'fake-type-graphql';\n`,
      );
      writeFileSync(
        join(mjPkgDir, 'dist', 'index.d.ts'),
        `export { Resolver } from 'fake-type-graphql';\nexport declare class ResolverBase {}\n`,
      );

      syncSharedThirdPartyStore(cacheDir, { pnpmDir, rootNodeModules: rootNM }, false);
      const dtsPath = findPublishedDeclaration(mjPkgDir, mjPkg);
      assert.equal(dtsPath, join(mjPkgDir, 'dist', 'index.d.ts'));

      mkdirSync(join(pkgDir, 'src'), { recursive: true });
      const tsconfigPath = join(cacheDir, 'tsconfig.dts.json');
      writeFileSync(
        tsconfigPath,
        JSON.stringify({
          compilerOptions: {
            module: 'es2022',
            target: 'es2022',
            moduleResolution: 'bundler',
            noEmit: true,
            strict: true,
            skipLibCheck: true,
            baseUrl: pkgDir,
            paths: { '@memberjunction/server': [dtsPath] },
          },
          include: [join(pkgDir, 'src/**/*')],
        }),
      );

      const runTsc = () => {
        try {
          execFileSync(process.execPath, [LOCAL_TSC, '-p', tsconfigPath], {
            cwd: pkgDir,
            encoding: 'utf8',
            stdio: ['ignore', 'pipe', 'pipe'],
          });
          return '';
        } catch (err) {
          return `${err.stdout ?? ''}${err.stderr ?? ''}`;
        }
      };

      writeFileSync(
        join(pkgDir, 'src', 'valid.ts'),
        `import { Resolver, ResolverBase } from '@memberjunction/server';\nexport const v = [Resolver, ResolverBase];\n`,
      );
      const okDiag = classifyDiagnostics(runTsc(), pkgDir, cacheDir, []);
      assert.deepEqual(okDiag.mine, []);
      assert.equal(decideVerdict(okDiag, { sourceTyped: [], unresolvable: [] }), 'ok');

      writeFileSync(
        join(pkgDir, 'src', 'valid.ts'),
        `import { Resolver, UnpublishedServerApi } from '@memberjunction/server';\nexport const v = [Resolver, UnpublishedServerApi];\n`,
      );
      const failDiag = classifyDiagnostics(runTsc(), pkgDir, cacheDir, []);
      assert.equal(failDiag.mine.length, 1);
      assert.match(failDiag.mine[0], /UnpublishedServerApi/);
      assert.equal(decideVerdict(failDiag, { sourceTyped: [], unresolvable: [] }), 'failed');
    });
  },
);

// End-to-end tsc check (skipped cleanly in environments without node_modules/typescript, such as
// bare repo:guards CI): proves that linking pnpm store third-party deps lets real tsc verify a
// package against BOTH a published .d.ts re-exporting a third-party dep AND a source-only MJ pkg,
// catching unpublished API usage while staying green on valid code.
test(
  'real tsc verifies a consumer against unpacked MJ packages with third-party re-exports and source-only entries',
  { skip: !existsSync(LOCAL_TSC) && 'typescript is not installed in this checkout' },
  () => {
    withTempDir('pub-mj-e2e-', (root) => {
      const rootNM = join(root, 'node_modules');
      const pnpmDir = join(rootNM, '.pnpm');
      const hoistedNM = join(pnpmDir, 'node_modules');
      const cacheDir = join(root, 'cache');
      const pkgDir = join(root, 'packages', 'Server');

      // Third-party package only inside pnpm's virtual store (not in root node_modules)
      mkdirSync(join(hoistedNM, 'fake-type-graphql'), { recursive: true });
      writeFileSync(
        join(hoistedNM, 'fake-type-graphql', 'package.json'),
        JSON.stringify({ name: 'fake-type-graphql', types: './index.d.ts' }),
      );
      writeFileSync(
        join(hoistedNM, 'fake-type-graphql', 'index.d.ts'),
        'export declare function Arg(name: string): PropertyDecorator;\n',
      );

      // Unpacked source-only MJ package (no .d.ts at all!) that re-exports fake-type-graphql and
      // also contains an internal TS error that must be ignored by path filtering.
      const mjPkgDir = join(cacheDir, '@memberjunction__server', '6.1.5', 'package');
      mkdirSync(join(mjPkgDir, 'src'), { recursive: true });
      writeFileSync(
        join(mjPkgDir, 'package.json'),
        JSON.stringify({ name: '@memberjunction/server', types: './src/index.ts' }),
      );
      writeFileSync(
        join(mjPkgDir, 'src', 'index.ts'),
        [
          `export { Arg } from 'fake-type-graphql';`,
          `export class ResolverBase { public ok(): string { return 'ok'; } }`,
          `const internalStrictMismatch: number = 'ignored-mj-internal-error';`,
          `void internalStrictMismatch;`,
        ].join('\n'),
      );

      syncSharedThirdPartyStore(cacheDir, { pnpmDir, rootNodeModules: rootNM }, false);

      mkdirSync(join(pkgDir, 'src'), { recursive: true });
      const tsconfigPath = join(cacheDir, 'tsconfig.e2e.json');
      writeFileSync(
        tsconfigPath,
        JSON.stringify({
          compilerOptions: {
            module: 'es2022',
            target: 'es2022',
            moduleResolution: 'bundler',
            noEmit: true,
            strict: true,
            skipLibCheck: true,
            baseUrl: pkgDir,
            paths: {
              '@memberjunction/server': [mjPkgDir],
            },
          },
          include: [join(pkgDir, 'src/**/*')],
        }),
      );

      const runTsc = () => {
        try {
          execFileSync(process.execPath, [LOCAL_TSC, '-p', tsconfigPath], {
            cwd: pkgDir,
            encoding: 'utf8',
            stdio: ['ignore', 'pipe', 'pipe'],
          });
          return '';
        } catch (err) {
          return `${err.stdout ?? ''}${err.stderr ?? ''}`;
        }
      };

      // 1. Valid code using both MJ's own export and the third-party re-export -> OK!
      writeFileSync(
        join(pkgDir, 'src', 'valid.ts'),
        `import { Arg, ResolverBase } from '@memberjunction/server';\nexport const x = [Arg, ResolverBase];\n`,
      );
      const okDiag = classifyDiagnostics(runTsc(), pkgDir, cacheDir, [mjPkgDir]);
      assert.deepEqual(okDiag.mine, []);
      assert.deepEqual(okDiag.sourceTypedUnresolved, []);
      assert.equal(
        decideVerdict(okDiag, { sourceTyped: ['@memberjunction/server (types: ./src/index.ts)'], unresolvable: [] }),
        'ok',
      );

      // 2. Code importing an unpublished MJ symbol -> FAILED (NOT inconclusive)!
      writeFileSync(
        join(pkgDir, 'src', 'valid.ts'),
        `import { Arg, NotPublishedYet } from '@memberjunction/server';\nexport const x = [Arg, NotPublishedYet];\n`,
      );
      const failDiag = classifyDiagnostics(runTsc(), pkgDir, cacheDir, [mjPkgDir]);
      assert.equal(failDiag.mine.length, 1);
      assert.match(failDiag.mine[0], /NotPublishedYet/);
      assert.deepEqual(failDiag.sourceTypedUnresolved, []);
      assert.equal(
        decideVerdict(failDiag, { sourceTyped: ['@memberjunction/server (types: ./src/index.ts)'], unresolvable: [] }),
        'failed',
      );
    });
  },
);

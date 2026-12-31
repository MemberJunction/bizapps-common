// Regression tests for scripts/pg-objectmodel-test.mjs's failure-reporting path.
//
// Both tests spawn the real script against a definitely-closed local port so `pg` fails fast
// (no real Postgres, no network beyond an immediately-refused loopback connection). PGPASSWORD
// is required by the script's own guard, so a dummy value is supplied; no credentials leave the
// machine because the connection never completes.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:net';
import { createRequire } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = join(HERE, '..');
const SCRIPT = join(HERE, 'pg-objectmodel-test.mjs');

// Strip any PGHOST/PGPORT the ambient environment happens to carry, so each test's override is
// the only thing in effect and the script's own `?? 'localhost'` / `?? 5433` defaults apply.
const { PGHOST: _pgHost, PGPORT: _pgPort, ...BASE_ENV } = process.env;

/**
 * True when dependencies have been installed either directly in `repoRoot/node_modules`
 * (standalone clone / published CI mode) or in an enclosing pnpm workspace root that carries
 * both `pnpm-workspace.yaml` and `node_modules` (`mj dev workspace` / `ci-install` next mode).
 */
function hasInstalledNodeModules(repoRoot) {
  if (existsSync(join(repoRoot, 'node_modules'))) {
    return true;
  }
  let dir = dirname(repoRoot);
  while (dir && dir !== dirname(dir)) {
    if (existsSync(join(dir, 'pnpm-workspace.yaml')) && existsSync(join(dir, 'node_modules'))) {
      return true;
    }
    dir = dirname(dir);
  }
  return false;
}

/**
 * `pg` is a root devDependency, so it resolves after `pnpm install` (standalone or dev
 * workspace). `repo: guards` runs `node --test scripts/*.spec.mjs` without installing anything,
 * so in a checkout with no installed `node_modules` (and `PG_OBJECTMODEL_REQUIRE_PG` unset) the
 * pg-dependent specs skip with a named reason. Once dependencies ARE installed — or when
 * `PG_OBJECTMODEL_REQUIRE_PG=1` is set in CI (`ci: build-and-test`) — a missing `pg` MUST NOT
 * silently skip: return `false` so the suite fails loudly instead of masking an undeclared or
 * unlinked dependency (issue #331).
 */
function pgUnavailableReason({
  scriptPath = SCRIPT,
  repoRoot = REPO_ROOT,
  env = process.env,
  resolve = (id) => createRequire(scriptPath).resolve(id),
} = {}) {
  try {
    resolve('pg');
    return false;
  } catch {
    if (env.PG_OBJECTMODEL_REQUIRE_PG === '1' || env.PG_OBJECTMODEL_REQUIRE_PG === 'true' || hasInstalledNodeModules(repoRoot)) {
      return false;
    }
    return 'pg is not installed here (run pnpm install; executed after ci-install in pnpm run test)';
  }
}
const skipNoPg = pgUnavailableReason();

/**
 * A TCP port that nothing is listening on, so `pg` gets an immediate ECONNREFUSED. Bound on all
 * interfaces (no host argument) and then closed, so it is free on both the IPv4 and IPv6 loopback
 * addresses `pg` tries when PGHOST is left at the script's default ('localhost') -- that dual-stack
 * attempt is what produces the AggregateError this test targets.
 */
async function closedPort() {
  const srv = createServer();
  await new Promise((resolve, reject) => {
    srv.once('error', reject);
    srv.listen(0, resolve);
  });
  const { port } = srv.address();
  await new Promise((resolve) => srv.close(resolve));
  return port;
}

test('pgUnavailableReason skips only in an uninstalled checkout and fails loudly once deps exist or PG_OBJECTMODEL_REQUIRE_PG=1', () => {
  const missingResolve = () => {
    throw new Error('MODULE_NOT_FOUND');
  };
  const presentResolve = () => '/fake/node_modules/pg/lib/index.js';

  const root = mkdtempSync(join(tmpdir(), 'bac-pg-spec-skip-'));
  try {
    const bareRepo = join(root, 'bare-repo');
    mkdirSync(bareRepo, { recursive: true });

    // 1. pg resolves -> never skip
    assert.equal(pgUnavailableReason({ repoRoot: bareRepo, env: {}, resolve: presentResolve }), false);

    // 2. pg missing, no node_modules anywhere, env unset -> skip cleanly (repo: guards case)
    const reason = pgUnavailableReason({ repoRoot: bareRepo, env: {}, resolve: missingResolve });
    assert.equal(typeof reason, 'string');
    assert.match(reason, /pg is not installed/);

    // 3. pg missing, PG_OBJECTMODEL_REQUIRE_PG=1 -> refuse to skip
    assert.equal(
      pgUnavailableReason({ repoRoot: bareRepo, env: { PG_OBJECTMODEL_REQUIRE_PG: '1' }, resolve: missingResolve }),
      false,
    );

    // 4. pg missing, repoRoot/node_modules exists (standalone pnpm install) -> refuse to skip
    const standaloneRepo = join(root, 'standalone-repo');
    mkdirSync(join(standaloneRepo, 'node_modules'), { recursive: true });
    assert.equal(pgUnavailableReason({ repoRoot: standaloneRepo, env: {}, resolve: missingResolve }), false);

    // 5. pg missing, enclosing pnpm workspace has pnpm-workspace.yaml + node_modules -> refuse to skip
    const wsParent = join(root, 'dev-workspace');
    const wsMember = join(wsParent, 'bizapps-common');
    mkdirSync(join(wsParent, 'node_modules'), { recursive: true });
    writeFileSync(join(wsParent, 'pnpm-workspace.yaml'), 'packages:\n  - bizapps-common/packages/*\n');
    mkdirSync(wsMember, { recursive: true });
    assert.equal(pgUnavailableReason({ repoRoot: wsMember, env: {}, resolve: missingResolve }), false);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test('pg resolves from scripts/pg-objectmodel-test.mjs when dependencies are installed', { skip: skipNoPg }, () => {
  assert.doesNotThrow(
    () => createRequire(SCRIPT).resolve('pg'),
    'pg must resolve from scripts/pg-objectmodel-test.mjs whenever dependencies are installed (issue #331)',
  );
});

// tooling-1: pg's Pool throws an AggregateError whose own `.message` is "" when a dual-stack
// connection is refused; the real reason lives in `.errors`. Fails without the fix because
// `main().catch((e) => ... e.message)` prints a blank reason ("  ✗ EXCEPTION — ").
test('pg-objectmodel-test.mjs surfaces the inner AggregateError reasons, not a blank message', { skip: skipNoPg }, async () => {
  const port = await closedPort();
  const result = spawnSync(process.execPath, [SCRIPT], {
    encoding: 'utf8',
    env: { ...BASE_ENV, PGPASSWORD: 'dummy', PGPORT: String(port) },
  });

  const exceptionLine = result.stdout.split('\n').find((l) => l.includes('EXCEPTION'));
  assert.ok(exceptionLine, `expected an EXCEPTION line in stdout:\n${result.stdout}\nstderr:\n${result.stderr}`);
  assert.doesNotMatch(
    exceptionLine,
    /EXCEPTION — \s*$/,
    `expected a non-blank reason after "EXCEPTION —", got: ${JSON.stringify(exceptionLine)}`,
  );
  assert.match(exceptionLine, /ECONNREFUSED/, `expected the real connection failure reason, got: ${exceptionLine}`);
});

// tooling-2: a Pool constructed with an invalid config (e.g. non-numeric PGPORT -> port: NaN)
// never settles `pool.end()` in the `.finally()` block, so `process.exit(fail ? 1 : 0)` is never
// reached and Node exits 0 by default once the event loop drains -- a false pass despite the
// printed "1 failed". Fails without the fix because the process exits 0 here.
test('pg-objectmodel-test.mjs exits non-zero when the run failed, even if pool.end() never settles', { skip: skipNoPg }, () => {
  const result = spawnSync(process.execPath, [SCRIPT], {
    encoding: 'utf8',
    env: { ...BASE_ENV, PGPASSWORD: 'x', PGPORT: 'notanumber' },
  });

  assert.match(result.stdout, /RESULT: 0 passed, 1 failed\./, `expected a failed run:\n${result.stdout}\nstderr:\n${result.stderr}`);
  assert.notEqual(result.status, 0, `expected a non-zero exit code for a failed run, got ${result.status}`);
});

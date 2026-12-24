// Regression test for scripts/pg-finalize.mjs's handling of a missing migrations-pg/ directory.
//
// pg-finalize.mjs rewrites files under migrations-pg/ in place, so this test must never point it
// at the real repo directory. It uses the PG_FINALIZE_DIR env var seam to point the script at a
// directory that does not exist, in a temp path -- nothing in the real repo is read or written.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const SCRIPT = join(HERE, 'pg-finalize.mjs');

// tooling-7: a missing migrations-pg/ directory crashed with a raw ENOENT stack trace from
// readdirSync(PG_DIR). Fails without the fix because the process dies with an uncaught-exception
// stack trace instead of a clear message.
test('pg-finalize.mjs reports a clear error when its migrations directory is missing', () => {
  const root = mkdtempSync(join(tmpdir(), 'bac-pg-finalize-nodir-'));
  const missingDir = join(root, 'migrations-pg'); // deliberately never created
  try {
    const result = spawnSync(process.execPath, [SCRIPT], {
      encoding: 'utf8',
      env: { ...process.env, PG_FINALIZE_DIR: missingDir },
    });

    assert.notEqual(result.status, 0, 'expected a non-zero exit code');
    const output = result.stdout + result.stderr;
    assert.match(output, /migrations-pg.*not found|no such.*migrations-pg/i, `expected a clear message, got:\n${output}`);
    assert.doesNotMatch(output, /\n\s+at /, `expected no raw stack trace, got:\n${output}`);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

test('pg-finalize.mjs lowercases Entity.SchemaName while leaving SchemaInfo untouched', () => {
  const root = mkdtempSync(join(tmpdir(), 'bac-pg-finalize-schemaname-'));
  const sampleFile = join(root, 'V202612220000__v7.1.x__Sample.pg.sql');
  try {
    writeFileSync(
      sampleFile,
      [
        `INSERT INTO __mj."Entity" ("ID", "Name", "SchemaName") VALUES ('11111111-1111-1111-1111-111111111111', 'A', '__mj_BizAppsCommon');`,
        `INSERT INTO \${mjSchema}."Entity" ("ID", "Name", "SchemaName") VALUES ('22222222-2222-2222-2222-222222222222', 'B', '__mj_BizAppsCommon');`,
        `INSERT INTO __mj."SchemaInfo" ("ID", "SchemaName") VALUES ('33333333-3333-3333-3333-333333333333', '__mj_BizAppsCommon');`,
      ].join('\n'),
    );

    const first = spawnSync(process.execPath, [SCRIPT], {
      encoding: 'utf8',
      env: { ...process.env, PG_FINALIZE_DIR: root },
    });
    assert.equal(first.status, 0, first.stdout + first.stderr);

    const afterFirst = readFileSync(sampleFile, 'utf8');
    assert.match(afterFirst, /VALUES \('11111111-1111-1111-1111-111111111111', 'A', '__mj_bizappscommon'\);/);
    assert.match(afterFirst, /VALUES \('22222222-2222-2222-2222-222222222222', 'B', '__mj_bizappscommon'\);/);
    assert.match(afterFirst, /"SchemaInfo" \("ID", "SchemaName"\) VALUES \('33333333-3333-3333-3333-333333333333', '__mj_BizAppsCommon'\);/);

    // Idempotent on second run
    const second = spawnSync(process.execPath, [SCRIPT], {
      encoding: 'utf8',
      env: { ...process.env, PG_FINALIZE_DIR: root },
    });
    assert.equal(second.status, 0, second.stdout + second.stderr);
    assert.equal(readFileSync(sampleFile, 'utf8'), afterFirst);

    // Grandfathered shipped V202611061600 must NOT be rewritten (Flyway checksum immutability, N2)
    const shippedCopy = join(root, 'V202611061600__v5.61.x__Contact_Method_Consent.pg.sql');
    const shippedSql = `INSERT INTO __mj."Entity" ("ID", "Name", "SchemaName") VALUES ('2fb1367b-6f20-45be-af8d-ab205ddb6452', 'MJ_BizApps_Common: Consent Purposes', '__mj_BizAppsCommon');`;
    writeFileSync(shippedCopy, shippedSql);
    const third = spawnSync(process.execPath, [SCRIPT], {
      encoding: 'utf8',
      env: { ...process.env, PG_FINALIZE_DIR: root },
    });
    assert.equal(third.status, 0, third.stdout + third.stderr);
    assert.equal(readFileSync(shippedCopy, 'utf8'), shippedSql);
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});

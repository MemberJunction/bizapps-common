import { test } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import {
  scanMigrationsDir,
  scanSqlForMixedCaseEntitySchemaName,
} from '../check-pg-entity-schemaname-case.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const SCRIPT = join(HERE, '..', 'check-pg-entity-schemaname-case.mjs');
const REPO_ROOT = join(HERE, '..', '..', '..');

test('catches the shipped V202611061600 mixed-case Entity.SchemaName pattern in a fixture', () => {
  const shipped = readFileSync(
    join(REPO_ROOT, 'migrations-pg', 'V202611061600__v5.61.x__Contact_Method_Consent.pg.sql'),
    'utf8',
  );
  const dir = mkdtempSync(join(tmpdir(), 'bac-pg-schemaname-v1106-'));
  try {
    writeFileSync(join(dir, 'V202612220000__v7.1.x__Fixture_Copy.pg.sql'), shipped);
    const result = spawnSync(process.execPath, [SCRIPT, '--dir', dir], { encoding: 'utf8' });
    assert.notEqual(result.status, 0, 'expected non-zero exit on V202611061600 pattern');
    const output = result.stdout + result.stderr;
    assert.match(output, /__mj_BizAppsCommon/);
    const hits = scanSqlForMixedCaseEntitySchemaName(shipped, 'fixture.pg.sql');
    assert.equal(hits.length, 3, `expected all 3 consent entities flagged, got ${hits.length}`);
    assert.deepEqual(hits.map((h) => h.line), [650, 735, 820], `expected exact lines [650, 735, 820], got ${JSON.stringify(hits)}`);
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
});

test('catches mixed-case UPDATE Entity SET SchemaName while ignoring WHERE clauses', () => {
  const bad = `UPDATE \${mjSchema}."Entity" SET "SchemaName" = '__mj_BizAppsCommon' WHERE "ID" = '00000000-0000-0000-0000-000000000001';`;
  const good = `UPDATE \${mjSchema}."Entity" SET "SchemaName" = LOWER("SchemaName") WHERE "SchemaName" = '__mj_BizAppsCommon';`;
  assert.equal(scanSqlForMixedCaseEntitySchemaName(bad, 'bad-upd.pg.sql').length, 1);
  assert.deepEqual(scanSqlForMixedCaseEntitySchemaName(good, 'good-upd.pg.sql'), []);
});

test('allows lowercase Entity.SchemaName and mixed-case SchemaInfo inserts', () => {
  const sql = `
    INSERT INTO \${mjSchema}."Entity" ("ID", "Name", "SchemaName", "BaseTable")
    VALUES ('11111111-1111-1111-1111-111111111111', 'Example', '__mj_bizappscommon', 'Example');

    INSERT INTO __mj."SchemaInfo" ("ID", "SchemaName", "CanonicalSchemaName")
    VALUES ('22222222-2222-2222-2222-222222222222', '__mj_BizAppsCommon', '__mj_BizAppsCommon');
  `;
  const hits = scanSqlForMixedCaseEntitySchemaName(sql, 'valid.pg.sql');
  assert.deepEqual(hits, []);
});

test('passes on the real migrations-pg/ directory and --self-test succeeds', () => {
  const selfTest = spawnSync(process.execPath, [SCRIPT, '--self-test'], { encoding: 'utf8' });
  assert.equal(selfTest.status, 0, `self-test failed:\n${selfTest.stdout}\n${selfTest.stderr}`);

  const repoRes = scanMigrationsDir(join(REPO_ROOT, 'migrations-pg'));
  assert.deepEqual(repoRes.violations, [], `unexpected violations in repo: ${JSON.stringify(repoRes.violations)}`);
  assert.equal(repoRes.skippedGrandfathered, 1);
});

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, rmSync, unlinkSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { checkTestIds } from '../check-test-ids.mjs';

function makeRepo(t) {
  const dir = mkdtempSync(join(tmpdir(), 'check-test-ids-'));
  t.after(() => rmSync(dir, { recursive: true, force: true }));
  execFileSync('git', ['init', '-q'], { cwd: dir });
  execFileSync('git', ['config', 'user.email', 'test@example.com'], { cwd: dir });
  execFileSync('git', ['config', 'user.name', 'Test User'], { cwd: dir });
  return dir;
}

function writeJson(root, relPath, data) {
  const abs = join(root, relPath);
  mkdirSync(dirname(abs), { recursive: true });
  writeFileSync(abs, `${JSON.stringify(data, null, 2)}\n`, 'utf8');
}

function commitAll(dir, message) {
  execFileSync('git', ['add', '.'], { cwd: dir });
  execFileSync('git', ['commit', '-q', '-m', message], { cwd: dir });
}

function testRecord({ id, pk, status = 'Active', name = null, config = {}, deleteRecord = false }) {
  const rec = {
    primaryKey: { ID: pk },
    fields: {
      Name: name ?? `${id} - Sample test`,
      Status: status,
      Configuration: {
        testId: id,
        ...config,
      },
    },
  };
  if (deleteRecord) {
    rec.deleteRecord = true;
  }
  return rec;
}

test('passes on valid unique IT/REG/EVAL IDs and ignores missing scan dirs', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: '11111111-1111-4111-8111-111111111111' }),
  ]);
  writeJson(dir, 'metadata-optional/regression-test/tests/REG-COMMON-0001.json', [
    testRecord({ id: 'REG-COMMON-0001', pk: '22222222-2222-4222-8222-222222222222' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/tests/EVAL-COMMON-0001.json', [
    testRecord({ id: 'EVAL-COMMON-0001', pk: '33333333-3333-4333-8333-333333333333' }),
  ]);

  const res = checkTestIds({ rootDir: dir });
  assert.equal(res.passed, true);
  assert.equal(res.uniqueCount, 3);
  assert.equal(res.errors.length, 0);
});

test('rejects invalid test ID format and duplicate test IDs', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/bad.json', [
    testRecord({ id: 'bad-id-1', pk: '11111111-1111-4111-8111-111111111111' }),
    testRecord({ id: 'IT-COMMON-0001', pk: '22222222-2222-4222-8222-222222222222' }),
    testRecord({ id: 'IT-COMMON-0001', pk: '33333333-3333-4333-8333-333333333333' }),
  ]);

  const res = checkTestIds({ rootDir: dir });
  assert.equal(res.passed, false);
  const codes = res.errors.map((e) => e.code);
  assert.ok(codes.includes('INVALID_TEST_ID_FORMAT'));
  assert.ok(codes.includes('DUPLICATE_TEST_ID'));
});

test('enforces CK_Test_Status and retirement deprecatedReason / supersededBy rules', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/status.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: '11111111-1111-4111-8111-111111111111', status: 'Deprecated' }),
    testRecord({ id: 'IT-COMMON-0002', pk: '22222222-2222-4222-8222-222222222222', status: 'Disabled' }),
    testRecord({
      id: 'IT-COMMON-0003',
      pk: '33333333-3333-4333-8333-333333333333',
      status: 'Disabled',
      config: { deprecatedReason: 'Replaced by new flow', supersededBy: 'IT-COMMON-0004' },
    }),
    testRecord({
      id: 'IT-COMMON-0004',
      pk: '44444444-4444-4444-8444-444444444444',
      status: 'Disabled',
      config: { deprecatedReason: 'Bad target', supersededBy: 'not-a-valid-id' },
    }),
  ]);

  const res = checkTestIds({ rootDir: dir });
  assert.equal(res.passed, false);
  assert.ok(res.errors.some((e) => e.code === 'INVALID_STATUS' && e.testId === 'IT-COMMON-0001'));
  assert.ok(res.errors.some((e) => e.code === 'DEPRECATED_MISSING_REASON' && e.testId === 'IT-COMMON-0002'));
  assert.ok(!res.errors.some((e) => e.testId === 'IT-COMMON-0003'));
  assert.ok(res.errors.some((e) => e.code === 'INVALID_SUPERSEDED_BY' && e.testId === 'IT-COMMON-0004'));
});

test('rejects mj-sync deleteRecord directive even without --base', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/del.json', [
    testRecord({
      id: 'IT-COMMON-0001',
      pk: '11111111-1111-4111-8111-111111111111',
      deleteRecord: true,
    }),
  ]);

  const res = checkTestIds({ rootDir: dir });
  assert.equal(res.passed, false);
  assert.ok(res.errors.some((e) => e.code === 'TEST_ID_DELETED'));
});

test('detects deleted, renamed, and reused (TEST_ID_REUSED) IDs against --base including non-ASCII filenames', (t) => {
  const dir = makeRepo(t);
  const nonAsciiFile = 'metadata-optional/integration-test/tests/IT-COMMON-0001-café.json';
  writeJson(dir, nonAsciiFile, [
    testRecord({ id: 'IT-COMMON-0001', pk: '11111111-1111-4111-8111-111111111111' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0002.json', [
    testRecord({ id: 'IT-COMMON-0002', pk: '22222222-2222-4222-8222-222222222222' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0003.json', [
    testRecord({ id: 'IT-COMMON-0003', pk: '33333333-3333-4333-8333-333333333333' }),
  ]);
  commitAll(dir, 'base commit');

  // Delete 0001 (non-ASCII path)
  unlinkSync(join(dir, nonAsciiFile));
  // Rename 0002 (same PK, new ID)
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0002.json', [
    testRecord({ id: 'IT-COMMON-0099', pk: '22222222-2222-4222-8222-222222222222' }),
  ]);
  // Reuse 0003 on a different PK
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0003.json', [
    testRecord({ id: 'IT-COMMON-0003', pk: '99999999-9999-4999-8999-999999999999' }),
  ]);

  const res = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(res.passed, false);
  assert.ok(res.errors.some((e) => e.code === 'TEST_ID_DELETED' && e.testId === 'IT-COMMON-0001'));
  assert.ok(res.errors.some((e) => e.code === 'TEST_ID_RENAMED' && e.testId === 'IT-COMMON-0002'));
  assert.ok(res.errors.some((e) => e.code === 'TEST_ID_REUSED' && e.testId === 'IT-COMMON-0003'));
});

test('fails closed on unresolvable --base ref', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: '11111111-1111-4111-8111-111111111111' }),
  ]);

  const res = checkTestIds({ rootDir: dir, baseRef: 'refs/heads/does-not-exist' });
  assert.equal(res.passed, false);
  assert.ok(res.errors.some((e) => e.code === 'UNRESOLVABLE_BASE_REF'));
});

test('rejects duplicate primaryKey.ID across distinct test IDs (case-insensitive)', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: 'aaaaaaaa-1111-4111-8111-111111111111' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0002.json', [
    testRecord({ id: 'IT-COMMON-0002', pk: 'AAAAAAAA-1111-4111-8111-111111111111' }),
  ]);

  const res = checkTestIds({ rootDir: dir });
  assert.equal(res.passed, false);
  const dup = res.errors.find((e) => e.code === 'DUPLICATE_PRIMARY_KEY');
  assert.ok(dup, 'expected DUPLICATE_PRIMARY_KEY error');
  assert.match(dup.message, /IT-COMMON-0001/);
  assert.match(dup.message, /IT-COMMON-0002/);
});

test('rejects a base primaryKey.ID reused by a different test ID', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: 'AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA' }),
  ]);
  commitAll(dir, 'base commit');

  // Case 1: IT-COMMON-0001 moves to a new PK and IT-COMMON-0099 takes its base PK (no duplicate in working tree).
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: 'BBBBBBBB-BBBB-4BBB-8BBB-BBBBBBBBBBBB' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0099.json', [
    testRecord({ id: 'IT-COMMON-0099', pk: 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa' }),
  ]);

  const resMoved = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(resMoved.passed, false);
  assert.ok(resMoved.errors.some((e) => e.code === 'TEST_ID_REUSED' && e.testId === 'IT-COMMON-0001'));
  assert.ok(resMoved.errors.some((e) => e.code === 'TEST_ID_REUSED' && e.testId === 'IT-COMMON-0099'));

  // Case 2: IT-COMMON-0001 stays on base PK and IT-COMMON-0099 shares that same base PK.
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: 'AAAAAAAA-AAAA-4AAA-8AAA-AAAAAAAAAAAA' }),
  ]);

  const resShared = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(resShared.passed, false);
  assert.ok(resShared.errors.some((e) => e.code === 'DUPLICATE_PRIMARY_KEY' && e.testId === 'IT-COMMON-0099'));
  assert.ok(resShared.errors.some((e) => e.code === 'TEST_ID_REUSED' && e.testId === 'IT-COMMON-0099'));
});

test('skips test-suites directories in both working tree and --base comparisons', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata-optional/integration-test/tests/IT-COMMON-0001.json', [
    testRecord({ id: 'IT-COMMON-0001', pk: '11111111-1111-4111-8111-111111111111' }),
  ]);
  writeJson(dir, 'metadata-optional/integration-test/test-suites/.mj-sync.json', {
    entity: 'MJ: Test Suites',
    filePattern: '**/.*.json',
  });
  writeJson(dir, 'metadata-optional/integration-test/test-suites/.integration-suite.json', [
    {
      primaryKey: { ID: '22222222-2222-4222-8222-222222222222' },
      fields: {
        Name: 'BizApps Common — Integration Tests',
        Status: 'Active',
      },
      relatedEntities: {
        'MJ: Test Suite Tests': [
          {
            primaryKey: { ID: '33333333-3333-4333-8333-333333333333' },
            fields: {
              SuiteID: '@parent:ID',
              TestID: '11111111-1111-4111-8111-111111111111',
              Sequence: 1,
              Status: 'Active',
            },
          },
        ],
      },
    },
  ]);
  writeJson(dir, 'metadata-optional/regression-test/test-suites/.regression-suite.json', [
    {
      primaryKey: { ID: '44444444-4444-4444-8444-444444444444' },
      fields: {
        Name: 'BizApps Common — UI Regression',
        Status: 'Active',
      },
    },
  ]);
  commitAll(dir, 'add tests and suites');

  const res = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(res.passed, true);
  assert.equal(res.uniqueCount, 1);
  assert.equal(res.baseCount, 1);
  assert.deepEqual(res.scannedFiles, ['metadata-optional/integration-test/tests/IT-COMMON-0001.json']);
});

test('skips golden fixture payload directories under metadata/tests while validating test records', (t) => {
  const dir = makeRepo(t);
  writeJson(dir, 'metadata/tests/.mj-sync.json', { entity: 'MJ: Tests', filePattern: '**/.*.json' });
  writeJson(dir, 'metadata/tests/.job-title-golden-set-test.json',
    testRecord({ id: 'EVAL-COMMON-0001', pk: '681DA1BF-7397-416E-99D1-89788FFCCB82' }));
  writeJson(dir, 'metadata/tests/golden/job-title-golden-set.json', {
    Cases: [{ ID: 'g01', Input: { CurrentJobTitle: 'Interim CEO' }, Expected: { SeniorityLevel: ['C-Level'] }, LabelSource: 'human' }],
  });
  commitAll(dir, 'add golden set test and payload');

  const res = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(res.passed, true);
  assert.equal(res.uniqueCount, 1);
  assert.equal(res.baseCount, 1);
  assert.deepEqual(res.scannedFiles, ['metadata/tests/.job-title-golden-set-test.json']);

  // Unrelated golden/ subdirectories under integration-test or regression-test must still be validated.
  writeJson(dir, 'metadata-optional/integration-test/tests/golden/bad.json', [
    testRecord({ id: 'invalid-golden-id', pk: '99999999-9999-4999-8999-999999999999' }),
  ]);
  const resOtherGolden = checkTestIds({ rootDir: dir, baseRef: 'HEAD' });
  assert.equal(resOtherGolden.passed, false);
  assert.ok(resOtherGolden.errors.some((e) => e.code === 'INVALID_TEST_ID_FORMAT' && e.file === 'metadata-optional/integration-test/tests/golden/bad.json'));
});

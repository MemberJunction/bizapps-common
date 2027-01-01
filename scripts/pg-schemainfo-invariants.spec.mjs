// Regression tests for PostgreSQL __mj."SchemaInfo" invariants across migrations-pg/.
//
// Background:
//   - B202602271452 inserts the canonical SchemaInfo row (0a9f0fdd-..., SchemaName='__mj_bizappscommon',
//     EntityNamePrefix='MJ_BizApps_Common: ').
//   - V202607092207 (.pgonly.sql) historically inserted a second mixed-case duplicate row
//     (870e2e72-..., SchemaName='__mj_BizAppsCommon', EntityNamePrefix=NULL).
//   - In v7.0.2, V202608140800 looked up SchemaInfo case-sensitively by '__mj_BizAppsCommon',
//     matched the duplicate 870e2e72 row, and tried to set EntityNamePrefix='MJ_BizApps_Common: ',
//     failing with UQ_SchemaInfo_EntityNamePrefixSuffix (SQLSTATE 23505).
//   - Commit 3ff79de fixed V202608140800 to target the canonical row case-insensitively,
//     avoiding the immediate crash, while a forward PG-only migration must also remove the
//     phantom duplicate row so fresh installs and upgrades end with exactly 1 canonical row.

import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = join(HERE, '..');
const PG_MIGRATIONS_DIR = join(REPO_ROOT, 'migrations-pg');

const CANONICAL_ID = '0a9f0fdd-cd4d-4892-ba45-85722b982032';
const DUPLICATE_ID = '870e2e72-9916-479c-82e0-e4548a7a9d06';

/** Strip SQL -- and block comments while preserving string literals verbatim. */
function stripCommentsOnly(source) {
  let out = '';
  let i = 0;
  const n = source.length;
  while (i < n) {
    const ch = source[i];
    const two = source.slice(i, i + 2);
    if (two === '--') {
      const end = source.indexOf('\n', i);
      if (end === -1) break;
      out += '\n';
      i = end + 1;
      continue;
    }
    if (two === '/*') {
      let depth = 1;
      let j = i + 2;
      while (j < n && depth > 0) {
        const open = source.indexOf('/*', j);
        const close = source.indexOf('*/', j);
        if (close === -1) {
          j = n;
          break;
        }
        if (open !== -1 && open < close) {
          depth++;
          j = open + 2;
        } else {
          depth--;
          j = close + 2;
        }
      }
      out += ' ';
      i = j;
      continue;
    }
    if (ch === "'") {
      let j = i + 1;
      while (j < n) {
        const q = source.indexOf("'", j);
        if (q === -1) {
          j = n;
          break;
        }
        if (source[q + 1] === "'") {
          j = q + 2;
          continue;
        }
        j = q + 1;
        break;
      }
      out += source.slice(i, j);
      i = j;
      continue;
    }
    out += ch;
    i++;
  }
  return out;
}

/**
 * Sort Skyway/Flyway PG migration files in execution order: baselines (B*) first,
 * then versioned migrations (V*) sorted by 12-digit timestamp.
 */
function migrationSortKey(filename) {
  const m = /^([BV])(\d{12})__/.exec(filename);
  if (!m) return `2_${filename}`;
  return `${m[1] === 'B' ? '0' : '1'}_${m[2]}_${filename}`;
}

/**
 * Inspect an ordered list of `{ name, sql }` PG migrations for SchemaInfo invariants:
 *   1. No spUpdateSchemaInfo call may select SchemaInfo with a bare case-sensitive
 *      `WHERE "SchemaName" = ...` (the exact v7.0.2 UQ_SchemaInfo_EntityNamePrefixSuffix collision).
 *   2. Every duplicate SchemaInfo row inserted for __mj_bizappscommon (e.g. 870e2e72-...)
 *      must be cleaned up by a subsequent forward migration that deletes non-canonical
 *      duplicates and normalizes the surviving row.
 */
function analyzeSchemaInfoMigrations(migrations) {
  const errors = [];
  let duplicateInsertedAt = null;
  let duplicateCleanedAt = null;
  let mixedCaseEntityAt = null;
  let entitySchemaNormalizedAt = null;

  for (const { name, sql } of migrations) {
    const body = stripCommentsOnly(sql);
    const touchesSchemaInfo = /"SchemaInfo"/i.test(body) || /spUpdateSchemaInfo/i.test(body);
    const touchesEntity = /"Entity"/i.test(body);
    if (!touchesSchemaInfo && !touchesEntity) continue;

    // Rule 1: Any migration calling spUpdateSchemaInfo with a SELECT lookup on SchemaInfo
    // must match case-insensitively via LOWER("SchemaName") and prioritize the canonical ID.
    if (/spUpdateSchemaInfo/i.test(body) && /SELECT[\s\S]*?FROM[\s\S]*?"SchemaInfo"/i.test(body)) {
      const hasCaseSensitiveLookup =
        /FROM\s+(?:\$\{mjSchema\}|__mj)\."SchemaInfo"\s+WHERE\s+"SchemaName"\s*=/i.test(body);
      const hasCaseInsensitiveCanonicalLookup =
        /FROM\s+(?:\$\{mjSchema\}|__mj)\."SchemaInfo"[\s\S]*?WHERE\s+LOWER\s*\(\s*"SchemaName"\s*\)\s*=\s*LOWER\s*\(\s*'__mj_BizAppsCommon'\s*\)/i.test(body) &&
        new RegExp(`ORDER\\s+BY\\s*\\(\\s*"ID"\\s*=\\s*'${CANONICAL_ID}'::uuid\\s*\\)\\s*DESC`, 'i').test(body);

      if (hasCaseSensitiveLookup || !hasCaseInsensitiveCanonicalLookup) {
        errors.push(
          `${name}: spUpdateSchemaInfo lookup must match LOWER("SchemaName") case-insensitively and prefer canonical ID ${CANONICAL_ID} to prevent UQ_SchemaInfo_EntityNamePrefixSuffix collisions`,
        );
      }
    }

    // Rule 2: Track duplicate mixed-case SchemaInfo inserts vs forward deduplication deletes.
    const insertsDuplicate =
      new RegExp(`INSERT\\s+INTO\\s+(?:\\$\\{mjSchema\\}|__mj)\\."SchemaInfo"[\\s\\S]*?${DUPLICATE_ID}`, 'i').test(body) ||
      /INSERT\s+INTO\s+(?:\$\{mjSchema\}|__mj)\."SchemaInfo"[\s\S]*?VALUES\s*\([^;]*?'__mj_BizAppsCommon'/i.test(body);

    // Exclude fallback inserts guarded inside a canonical-ID-only branch whose SchemaName is lowercase
    const isCanonicalOnlyFallback =
      new RegExp(`INSERT\\s+INTO\\s+(?:\\$\\{mjSchema\\}|__mj)\\."SchemaInfo"[\\s\\S]*?(?:${CANONICAL_ID}|v_canonical_id)[\\s\\S]*?'__mj_bizappscommon'`, 'i').test(body) &&
      !new RegExp(DUPLICATE_ID, 'i').test(body);

    if (insertsDuplicate && !isCanonicalOnlyFallback) {
      duplicateInsertedAt = name;
      duplicateCleanedAt = null;
    }

    const deletesDuplicates =
      /DELETE\s+FROM\s+(?:\$\{mjSchema\}|__mj)\."SchemaInfo"[\s\S]*?WHERE[\s\S]*?LOWER\s*\(\s*"SchemaName"\s*\)\s*=\s*(?:LOWER\s*\(\s*'__mj_BizAppsCommon'\s*\)|'__mj_bizappscommon')[\s\S]*?"ID"\s*(?:<>|!=)/i.test(body);

    if (deletesDuplicates && duplicateInsertedAt !== null) {
      duplicateCleanedAt = name;
    }

    // Rule 3: Track mixed-case Entity.SchemaName inserts ('__mj_BizAppsCommon') vs forward lowercase normalization.
    // Match the schema literal case-sensitively so valid lowercase '__mj_bizappscommon' Entity inserts are NOT flagged.
    const entityInsertMatches = body.matchAll(
      /INSERT\s+INTO\s+(?:(?:"?__mj"?|\$\{mjSchema\})\.)?"Entity"[\s\S]*?;/gi,
    );
    for (const match of entityInsertMatches) {
      const schemaLiterals = match[0].match(/'__mj_bizappscommon'/gi) ?? [];
      if (schemaLiterals.some((lit) => lit !== "'__mj_bizappscommon'")) {
        mixedCaseEntityAt = name;
        entitySchemaNormalizedAt = null;
        break;
      }
    }

    if (
      /UPDATE\s+(?:\$\{mjSchema\}|__mj)\."Entity"[\s\S]*?SET[\s\S]*?"SchemaName"\s*=\s*'__mj_bizappscommon'[\s\S]*?WHERE[\s\S]*?LOWER\s*\(\s*"SchemaName"\s*\)\s*=\s*'__mj_bizappscommon'/i.test(body)
    ) {
      entitySchemaNormalizedAt = name;
    }
  }

  if (duplicateInsertedAt !== null && duplicateCleanedAt === null) {
    errors.push(
      `Duplicate SchemaInfo row inserted in ${duplicateInsertedAt} is never removed by a later forward PG migration; fresh installs and upgrades leave 2 SchemaInfo rows for __mj_bizappscommon.`,
    );
  }

  if (mixedCaseEntityAt !== null && entitySchemaNormalizedAt === null) {
    errors.push(
      `Mixed-case Entity.SchemaName ('__mj_BizAppsCommon') inserted in ${mixedCaseEntityAt} is never normalized to '__mj_bizappscommon', breaking vwEntities SchemaInfo joins and CodeName prefixes on PostgreSQL.`,
    );
  }

  return { errors, duplicateInsertedAt, duplicateCleanedAt, mixedCaseEntityAt, entitySchemaNormalizedAt };
}

test('analyzer catches v7.0.2 case-sensitive SchemaInfo lookup collision', () => {
  const result = analyzeSchemaInfoMigrations([
    {
      name: 'V202608140800__v5.34.x__Metadata_Sync.pg.sql',
      sql: `
        DO $mj$
        BEGIN
          SELECT "ID" INTO p_ID FROM \${mjSchema}."SchemaInfo" WHERE "SchemaName" = p_SchemaName LIMIT 1;
          PERFORM \${mjSchema}."spUpdateSchemaInfo"(p_ID := p_ID);
        END $mj$;
      `,
    },
  ]);

  assert.equal(result.errors.length, 1);
  assert.match(result.errors[0], /UQ_SchemaInfo_EntityNamePrefixSuffix/);
});

test('analyzer catches uncleaned duplicate SchemaInfo row from V202607092207', () => {
  const result = analyzeSchemaInfoMigrations([
    {
      name: 'V202607092207__v5.32.x__CodeGen_Metadata_Backfill.pgonly.sql',
      sql: `
        INSERT INTO __mj."SchemaInfo" ("ID", "SchemaName", "EntityIDMin", "EntityIDMax")
        VALUES ('${DUPLICATE_ID}', '__mj_BizAppsCommon', 1, 999999999)
        ON CONFLICT ("ID") DO NOTHING;
      `,
    },
  ]);

  assert.equal(result.errors.length, 1);
  assert.match(result.errors[0], /never removed by a later forward PG migration/);
});

test('analyzer catches unnormalized mixed-case Entity.SchemaName inserts', () => {
  const result = analyzeSchemaInfoMigrations([
    {
      name: 'V202611061600__v5.61.x__Contact_Method_Consent.pg.sql',
      sql: `
        INSERT INTO __mj."Entity" ("ID", "Name", "SchemaName")
        VALUES ('2fb1367b-6f20-45be-af8d-ab205ddb6452', 'MJ_BizApps_Common: Consent Purposes', '__mj_BizAppsCommon');
      `,
    },
  ]);

  assert.equal(result.errors.length, 1);
  assert.match(result.errors[0], /never normalized to '__mj_bizappscommon'/);
});

test('analyzer accepts already-lowercase Entity.SchemaName inserts without requiring a follow-up UPDATE', () => {
  const result = analyzeSchemaInfoMigrations([
    {
      name: 'V202701010930__v7.2.x__Lowercase_Entity_SchemaName.pg.sql',
      sql: `
        INSERT INTO "__mj"."Entity" ("ID", "Name", "SchemaName")
        VALUES ('d01125ce-0cd2-46ec-bb47-47190c32d31c', 'MJ_BizApps_Common: External Identities', '__mj_bizappscommon');
      `,
    },
  ]);

  assert.deepEqual(result.errors, []);
});

test('migrations-pg/ prevents UQ_SchemaInfo_EntityNamePrefixSuffix collision and leaves exactly one canonical SchemaInfo row', () => {
  const files = readdirSync(PG_MIGRATIONS_DIR)
    .filter((f) => f.endsWith('.sql'))
    .sort((a, b) => migrationSortKey(a).localeCompare(migrationSortKey(b)));

  const migrations = files.map((name) => ({
    name,
    sql: readFileSync(join(PG_MIGRATIONS_DIR, name), 'utf8'),
  }));

  const result = analyzeSchemaInfoMigrations(migrations);
  assert.deepEqual(result.errors, [], `SchemaInfo migration invariant violations:\n${result.errors.join('\n')}`);
  assert.ok(result.duplicateCleanedAt, 'expected a forward PG migration removing the duplicate SchemaInfo row');
});

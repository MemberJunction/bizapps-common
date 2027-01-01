#!/usr/bin/env node
/**
 * check-pg-entity-schemaname-case.mjs
 *
 * Refuse uppercase characters in the SchemaName value of converter-shaped
 * `INSERT INTO ... "Entity" (...) VALUES (...)` statements and `UPDATE ... "Entity" SET "SchemaName" = '...'`
 * statements inside `migrations-pg/*.sql` (note: dynamic `INSERT ... SELECT` projections are out of scope
 * of this static text guard).
 *
 * ── WHY ─────────────────────────────────────────────────────────────────────────
 * PostgreSQL folds unquoted schema DDL (`CREATE SCHEMA IF NOT EXISTS __mj_BizAppsCommon`)
 * to lowercase (`__mj_bizappscommon`). Starting in MJ v6.1.0 (commit 4c14b3f6723),
 * `PostgreSQLDialect.QuoteSchema` double-quotes both the schema and object identifiers.
 * When `__mj."Entity"."SchemaName"` carries mixed case (e.g. `'__mj_BizAppsCommon'`),
 * runtime reads fail with `relation "__mj_BizAppsCommon.vw..." does not exist`, and
 * repeatable `R__RefreshMetadata.pg-only.sql` (`spDeleteUnneededEntityFields`) prunes all
 * `EntityField` rows for those entities because `pg_namespace.nspname` is lowercase.
 *
 * `SchemaInfo` is intentionally exempt: it stores canonical mixed-case schema names for
 * CodeGen class/GraphQL naming.
 *
 * ── GRANDFATHERING ──────────────────────────────────────────────────────────────
 * `V202611061600__v5.61.x__Contact_Method_Consent.pg.sql` already shipped and cannot be
 * edited without breaking Flyway checksums on existing hosts; it is repaired forward by
 * `V202612220100__v7.2.x__Fix_Consent_Entity_SchemaName_Casing.pg-only.sql`. That single
 * filename is grandfathered by default (`--no-grandfather` disables grandfathering).
 *
 * Usage:
 *   node .github/scripts/check-pg-entity-schemaname-case.mjs                # check migrations-pg/
 *   node .github/scripts/check-pg-entity-schemaname-case.mjs --dir <path>   # check custom dir
 *   node .github/scripts/check-pg-entity-schemaname-case.mjs --self-test    # run built-in fixtures
 */
import { mkdtempSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { stripSqlComments } from './strip-sql-comments.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = join(HERE, '..', '..');
const DEFAULT_PG_DIR = join(REPO_ROOT, 'migrations-pg');

/** Shipped, checksum-immutable migration repaired forward by V202612220100__v7.2.x__Fix_Consent_Entity_SchemaName_Casing.pg-only.sql. */
export const GRANDFATHERED_SHIPPED_FILES = Object.freeze(
  new Set(['V202611061600__v5.61.x__Contact_Method_Consent.pg.sql']),
);

/** Matches INSERT INTO (__mj|${mjSchema})."Entity" ( ... ) — never matches EntityField, SchemaInfo, etc. */
const ENTITY_INSERT_RE =
  /INSERT\s+INTO\s+(?:(?:"?__mj"?|\$\{mjSchema\})\.)?(?:"Entity"|Entity)\s*\(/gi;

/** Matches UPDATE (__mj|${mjSchema})."Entity" SET ... "SchemaName" = '...' */
const ENTITY_UPDATE_RE =
  /\bUPDATE\s+(?:(?:"?__mj"?|\$\{mjSchema\})\.)?(?:"Entity"|Entity\b)[\s\S]*?;/gi;
const SET_SCHEMANAME_LITERAL_RE =
  /(?:"SchemaName"|\bSchemaName\b)\s*=\s*'([^']*)'/gi;

/**
 * Parse a balanced parenthesized comma-separated list starting at `open` (`(`).
 * Operates on raw SQL (honoring single-quoted strings with `''` escapes and double-quoted identifiers).
 */
function parseSqlParenList(sql, open) {
  if (sql[open] !== '(') return null;
  const items = [];
  let depth = 0;
  let start = open + 1;
  let i = open;
  while (i < sql.length) {
    const ch = sql[i];
    if (ch === "'") {
      i++;
      while (i < sql.length) {
        if (sql[i] === "'" && sql[i + 1] === "'") {
          i += 2;
        } else if (sql[i] === "'") {
          i++;
          break;
        } else {
          i++;
        }
      }
      continue;
    }
    if (ch === '"') {
      i++;
      while (i < sql.length) {
        if (sql[i] === '"' && sql[i + 1] === '"') {
          i += 2;
        } else if (sql[i] === '"') {
          i++;
          break;
        } else {
          i++;
        }
      }
      continue;
    }
    if (ch === '(') {
      depth++;
      i++;
      continue;
    }
    if (ch === ')') {
      depth--;
      if (depth === 0) {
        const slice = sql.slice(start, i);
        const leadWs = slice.length - slice.trimStart().length;
        items.push({ raw: slice.trim(), offset: start + leadWs });
        return { items, end: i + 1 };
      }
      i++;
      continue;
    }
    if (ch === ',' && depth === 1) {
      const slice = sql.slice(start, i);
      const leadWs = slice.length - slice.trimStart().length;
      items.push({ raw: slice.trim(), offset: start + leadWs });
      start = i + 1;
    }
    i++;
  }
  return null;
}

function lineNumberAt(text, offset) {
  let line = 1;
  for (let i = 0; i < offset && i < text.length; i++) {
    if (text[i] === '\n') line++;
  }
  return line;
}

/**
 * Replace SQL comments (`-- ...` and `/* ... *\/`) with spaces of equal length while preserving
 * string literals intact (unlike stripSqlComments, which blanks string literals too).
 */
function stripCommentsKeepStrings(sql) {
  let out = '';
  let i = 0;
  while (i < sql.length) {
    const ch = sql[i];
    const next = sql[i + 1];
    if (ch === "'") {
      out += ch;
      i++;
      while (i < sql.length) {
        out += sql[i];
        if (sql[i] === "'" && sql[i + 1] === "'") {
          out += sql[i + 1];
          i += 2;
        } else if (sql[i] === "'") {
          i++;
          break;
        } else {
          i++;
        }
      }
      continue;
    }
    if (ch === '-' && next === '-') {
      while (i < sql.length && sql[i] !== '\n') {
        out += ' ';
        i++;
      }
      continue;
    }
    if (ch === '/' && next === '*') {
      let depth = 1;
      out += '  ';
      i += 2;
      while (i < sql.length && depth > 0) {
        if (sql[i] === '/' && sql[i + 1] === '*') {
          depth++;
          out += '  ';
          i += 2;
        } else if (sql[i] === '*' && sql[i + 1] === '/') {
          depth--;
          out += '  ';
          i += 2;
        } else {
          out += sql[i] === '\n' ? '\n' : ' ';
          i++;
        }
      }
      continue;
    }
    out += ch;
    i++;
  }
  return out;
}

/**
 * Scan one SQL file for `INSERT INTO ... "Entity"` statements whose `SchemaName` string literal
 * contains any uppercase ASCII character.
 */
export function scanSqlForMixedCaseEntitySchemaName(sql, filename = '<input>') {
  const masked = stripSqlComments(sql);
  const uncommented = stripCommentsKeepStrings(sql);
  const violations = [];
  ENTITY_INSERT_RE.lastIndex = 0;

  let match;
  while ((match = ENTITY_INSERT_RE.exec(masked)) !== null) {
    const openCol = match.index + match[0].length - 1;
    const cols = parseSqlParenList(uncommented, openCol);
    if (!cols) continue;

    const schemaColIdx = cols.items.findIndex(
      (c) => c.raw.replace(/^"|"$/g, '').toLowerCase() === 'schemaname',
    );
    if (schemaColIdx === -1) continue;

    // Advance past VALUES to the tuple(s)
    const afterCols = uncommented.slice(cols.end);
    const valuesMatch = /^\s*VALUES\s*\(/i.exec(afterCols);
    if (!valuesMatch) continue;

    let tupleStart = cols.end + valuesMatch[0].length - 1;
    while (tupleStart < uncommented.length) {
      const vals = parseSqlParenList(uncommented, tupleStart);
      if (!vals) break;
      const schemaVal = vals.items[schemaColIdx];
      if (schemaVal) {
        const litMatch = /^'([^']*)'(?:::\w+)?$/.exec(schemaVal.raw);
        if (litMatch && /[A-Z]/.test(litMatch[1])) {
          violations.push({
            file: filename,
            line: lineNumberAt(sql, schemaVal.offset),
            schemaName: litMatch[1],
            expected: litMatch[1].toLowerCase(),
          });
        }
      }
      const nextComma = /^\s*,\s*\(/.exec(uncommented.slice(vals.end));
      if (!nextComma) break;
      tupleStart = vals.end + nextComma[0].length - 1;
    }
  }

  // Also flag UPDATE ... "Entity" SET ... "SchemaName" = '<MixedCase>' (ignoring WHERE predicates)
  ENTITY_UPDATE_RE.lastIndex = 0;
  let updMatch;
  while ((updMatch = ENTITY_UPDATE_RE.exec(masked)) !== null) {
    const stmt = uncommented.slice(updMatch.index, updMatch.index + updMatch[0].length);
    const setIdx = stmt.search(/\bSET\b/i);
    if (setIdx === -1) continue;
    const whereIdx = stmt.search(/\bWHERE\b/i);
    const setSlice = whereIdx > setIdx ? stmt.slice(setIdx, whereIdx) : stmt.slice(setIdx);
    SET_SCHEMANAME_LITERAL_RE.lastIndex = 0;
    let assignMatch;
    while ((assignMatch = SET_SCHEMANAME_LITERAL_RE.exec(setSlice)) !== null) {
      if (/[A-Z]/.test(assignMatch[1])) {
        const litOffset = updMatch.index + setIdx + assignMatch.index + assignMatch[0].indexOf("'");
        violations.push({
          file: filename,
          line: lineNumberAt(sql, litOffset),
          schemaName: assignMatch[1],
          expected: assignMatch[1].toLowerCase(),
        });
      }
    }
  }
  return violations;
}

export function scanMigrationsDir(dirPath, { grandfather = true } = {}) {
  const files = readdirSync(dirPath)
    .filter((f) => f.endsWith('.sql'))
    .sort();
  const violations = [];
  let scanned = 0;
  let skippedGrandfathered = 0;

  for (const file of files) {
    if (grandfather && GRANDFATHERED_SHIPPED_FILES.has(file)) {
      skippedGrandfathered++;
      continue;
    }
    scanned++;
    const sql = readFileSync(join(dirPath, file), 'utf8');
    violations.push(...scanSqlForMixedCaseEntitySchemaName(sql, file));
  }
  return { scanned, skippedGrandfathered, violations };
}

function runSelfTest() {
  const dir = mkdtempSync(join(tmpdir(), 'bac-pg-schemaname-selftest-'));
  try {
    // Fixture 1: exact V202611061600 pattern (mixed-case '__mj_BizAppsCommon' in __mj."Entity") -> MUST FAIL
    writeFileSync(
      join(dir, 'V202612220001__v7.1.x__Mixed_Case_Entity.pg.sql'),
      `INSERT INTO __mj."Entity" (
         "ID", "Name", "SchemaName", "BaseTable", "BaseView"
       ) VALUES (
         '2fb1367b-6f20-45be-af8d-ab205ddb6452',
         'MJ_BizApps_Common: Consent Purposes',
         '__mj_BizAppsCommon',
         'ConsentPurpose',
         'vwConsentPurposes'
       );`,
    );

    // Fixture 2: ${mjSchema}."Entity" with mixed case -> MUST FAIL
    writeFileSync(
      join(dir, 'V202612220002__v7.1.x__Placeholder_Mixed_Case.pg.sql'),
      `INSERT INTO \${mjSchema}."Entity" ("ID", "Name", "SchemaName")
       VALUES ('00000000-0000-0000-0000-000000000001', 'Test', '__mj_BizAppsCommon');`,
    );

    // Fixture 3: Lowercase '__mj_bizappscommon' in Entity + mixed-case in SchemaInfo -> MUST PASS
    writeFileSync(
      join(dir, 'V202612220003__v7.1.x__Valid_Lowercase_And_SchemaInfo.pg.sql'),
      `INSERT INTO __mj."Entity" ("ID", "Name", "SchemaName")
       VALUES ('00000000-0000-0000-0000-000000000002', 'Valid', '__mj_bizappscommon');
       INSERT INTO __mj."SchemaInfo" ("ID", "SchemaName", "CanonicalSchemaName")
       VALUES ('00000000-0000-0000-0000-000000000003', '__mj_BizAppsCommon', '__mj_BizAppsCommon');`,
    );

    const res = scanMigrationsDir(dir, { grandfather: false });
    const badFiles = res.violations.map((v) => v.file).sort();
    const expected = [
      'V202612220001__v7.1.x__Mixed_Case_Entity.pg.sql',
      'V202612220002__v7.1.x__Placeholder_Mixed_Case.pg.sql',
    ];
    if (JSON.stringify(badFiles) !== JSON.stringify(expected)) {
      console.error(
        `check-pg-entity-schemaname-case --self-test FAILED: expected violations in ${JSON.stringify(expected)}, got ${JSON.stringify(res.violations)}`,
      );
      process.exit(1);
    }
    console.log('check-pg-entity-schemaname-case --self-test PASSED (2 mixed-case fixtures caught, 1 lowercase + SchemaInfo fixture allowed)');
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

function main() {
  const args = process.argv.slice(2);
  if (args.includes('--self-test')) {
    runSelfTest();
    return;
  }
  const dirIdx = args.indexOf('--dir');
  const dirPath = dirIdx >= 0 && args[dirIdx + 1] ? args[dirIdx + 1] : DEFAULT_PG_DIR;
  const grandfather = !args.includes('--no-grandfather');

  const res = scanMigrationsDir(dirPath, { grandfather });
  if (res.violations.length > 0) {
    console.error('Mixed-case Entity.SchemaName literal(s) found in PostgreSQL migrations:');
    for (const v of res.violations) {
      console.error(
        `  ${v.file}:${v.line}: SchemaName='${v.schemaName}' must be lowercase '${v.expected}' (PostgreSQLDialect.QuoteSchema double-quotes SchemaName in MJ v6.1.0+).`,
      );
    }
    process.exit(1);
  }
  console.log(
    `check-pg-entity-schemaname-case OK — ${res.scanned} PostgreSQL migration file(s) scanned (${res.skippedGrandfathered} shipped file grandfathered), 0 mixed-case Entity.SchemaName literals.`,
  );
}

if (realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url))) {
  main();
}

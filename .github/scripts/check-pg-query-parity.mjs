#!/usr/bin/env node
// ==============================================================================
// PostgreSQL stored-query & filter parity guard (bizapps-common)
//
// Ensures every SQL Server stored query under metadata/queries/ has a matching
// PostgreSQL counterpart (.pg.sql), a wired `MJ: Query SQLs` postgresql record,
// no orphaned .pg.sql files, and no T-SQLisms in PostgreSQL SQL. Also guards
// metadata/record-processes/*.json (ScopeFilter) and
// metadata/row-level-security-filters/*.json (FilterText) against unguarded
// SQL Server brackets or T-SQLisms without a PostgreSQL PlatformVariants entry.
//
// Usage:  node .github/scripts/check-pg-query-parity.mjs [repo-root]
//         node .github/scripts/check-pg-query-parity.mjs --self-test
// ==============================================================================
import { existsSync, mkdtempSync, mkdirSync, readFileSync, readdirSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { basename, join, relative, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { stripSqlComments } from './strip-sql-comments.mjs';

const PG_DIALECT_LOOKUP = '@lookup:MJ: SQL Dialects.PlatformKey=postgresql';
const UUID_RE = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;
const IGNORED_DIRS = new Set(['.backups', 'sql_logging']);

/**
 * Strips SQL comments (-- and /* * /) while preserving single-quoted literals so
 * code-level N'...' prefixes can be detected without matching text inside comments
 * or inside ordinary string literals.
 */
function stripCommentsKeepStrings(source) {
  const out = [];
  let i = 0;
  const n = source.length;
  while (i < n) {
    const ch = source[i];
    const two = source.slice(i, i + 2);
    if (two === '--') {
      const end = source.indexOf('\n', i);
      const stop = end === -1 ? n : end;
      out.push(' '.repeat(stop - i));
      i = stop;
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
      out.push(source.slice(i, j).replace(/[^\n]/g, ' '));
      i = j;
      continue;
    }
    if (ch === "'") {
      // Emit quote marker only so content inside `'...'` cannot trigger N' detection.
      let j = i + 1;
      while (j < n) {
        if (source[j] === "'") {
          if (source[j + 1] === "'") {
            j += 2;
            continue;
          }
          j++;
          break;
        }
        j++;
      }
      out.push("''");
      i = j;
      continue;
    }
    out.push(ch);
    i++;
  }
  return out.join('');
}

const TSQL_PATTERNS = [
  {
    name: 'SQL Server [bracketed] identifier',
    test: (masked) => /(?<![A-Za-z0-9_])\[[A-Za-z_#][A-Za-z0-9_$\s]*\]/.test(masked.replace(/\bARRAY\s*\[/gi, 'ARRAY (')),
  },
  {
    name: 'SELECT TOP (use LIMIT)',
    test: (masked) => /\bSELECT\s+(?:DISTINCT\s+)?TOP\b/i.test(masked),
  },
  {
    name: 'ISNULL(...) (use COALESCE)',
    test: (masked) => /\bISNULL\s*\(/i.test(masked),
  },
  {
    name: 'GETUTCDATE()/GETDATE()/SYSDATETIMEOFFSET() (use NOW())',
    test: (masked) => /\b(?:GETUTCDATE|GETDATE|SYSDATETIMEOFFSET)\s*\(/i.test(masked),
  },
  {
    name: 'DATEADD()/DATEDIFF() (use INTERVAL or date arithmetic)',
    test: (masked) => /\b(?:DATEADD|DATEDIFF)\s*\(/i.test(masked),
  },
  {
    name: 'OUTER/CROSS APPLY (use LEFT/CROSS JOIN LATERAL)',
    test: (masked) => /\b(?:OUTER|CROSS)\s+APPLY\b/i.test(masked),
  },
  {
    name: 'FOR JSON (use json_agg/json_build_object)',
    test: (masked) => /\bFOR\s+JSON\b/i.test(masked),
  },
  {
    name: "N'...' unicode string prefix (use plain '...')",
    test: (_masked, commentsStripped) => /(?<![A-Za-z0-9_])N''/.test(commentsStripped),
  },
  {
    name: 'quoted mixed-case "__mj_BizAppsCommon" schema (PG schema is lowercase __mj_bizappscommon)',
    test: (masked) => /"__mj_BizAppsCommon"/.test(masked),
  },
];

/** Returns human-readable T-SQLism violation descriptions found in PostgreSQL SQL text. */
export function FindTSqlisms(sql) {
  const masked = stripSqlComments(sql);
  const commentsStripped = stripCommentsKeepStrings(sql);
  const hits = [];
  for (const rule of TSQL_PATTERNS) {
    if (rule.test(masked, commentsStripped)) {
      hits.push(rule.name);
    }
  }
  return hits;
}

function collectJsonFiles(dir) {
  if (!existsSync(dir)) return [];
  const files = [];
  for (const entry of readdirSync(dir, { withFileTypes: true }).sort((a, b) => (a.name < b.name ? -1 : 1))) {
    if (IGNORED_DIRS.has(entry.name)) continue;
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      files.push(...collectJsonFiles(full));
    } else if (entry.name.endsWith('.json') && entry.name !== '.mj-sync.json') {
      files.push(full);
    }
  }
  return files;
}

function parseJsonFile(file, root, failures) {
  try {
    return JSON.parse(readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));
  } catch (error) {
    failures.push({ file: rel(root, file), problems: [`failed to parse JSON: ${error.message}`] });
    return null;
  }
}

function rel(root, file) {
  return relative(root, file).split(sep).join('/');
}

function parsePlatformVariants(raw) {
  if (!raw) return null;
  if (typeof raw === 'object') return raw;
  if (typeof raw !== 'string') return null;
  try {
    return JSON.parse(raw);
  } catch {
    return null;
  }
}

/** Validates metadata/queries/ parity between T-SQL, .pg.sql, and MJ: Query SQLs records. */
function checkQueries(root, failures) {
  const queriesDir = join(root, 'metadata', 'queries');
  const sqlDir = join(queriesDir, 'SQL');
  const referencedPgFiles = new Set();

  for (const file of collectJsonFiles(queriesDir)) {
    const records = parseJsonFile(file, root, failures);
    if (!Array.isArray(records)) continue;
    const problems = [];

    for (const record of records) {
      const name = record?.fields?.Name ?? '(unnamed query)';
      const sqlRef = record?.fields?.SQL;
      if (typeof sqlRef !== 'string') continue;

      const match = sqlRef.match(/^@file:SQL\/(.+)\.sql$/);
      if (!match || match[1].endsWith('.pg')) continue;

      const stem = match[1];
      const expectedPgRef = `@file:SQL/${stem}.pg.sql`;
      const expectedPgPath = join(sqlDir, `${stem}.pg.sql`);

      if (!existsSync(expectedPgPath)) {
        problems.push(`query "${name}": missing PostgreSQL counterpart metadata/queries/SQL/${stem}.pg.sql`);
      }

      const querySqls = record?.relatedEntities?.['MJ: Query SQLs'];
      if (!Array.isArray(querySqls)) {
        problems.push(`query "${name}": missing relatedEntities["MJ: Query SQLs"] postgresql entry for ${expectedPgRef}`);
        continue;
      }

      const pgEntry = querySqls.find((item) => item?.fields?.SQLDialectID === PG_DIALECT_LOOKUP);
      if (!pgEntry) {
        problems.push(`query "${name}": relatedEntities["MJ: Query SQLs"] has no entry with SQLDialectID "${PG_DIALECT_LOOKUP}"`);
        continue;
      }

      if (pgEntry.fields?.QueryID !== '@parent:ID') {
        problems.push(`query "${name}": MJ: Query SQLs postgresql entry must set QueryID to "@parent:ID"`);
      }
      if (pgEntry.fields?.SQL !== expectedPgRef) {
        problems.push(`query "${name}": MJ: Query SQLs postgresql entry must set SQL to "${expectedPgRef}" (got ${JSON.stringify(pgEntry.fields?.SQL)})`);
      }
      const pkId = pgEntry.primaryKey?.ID;
      if (typeof pkId !== 'string' || !UUID_RE.test(pkId.trim())) {
        problems.push(`query "${name}": MJ: Query SQLs postgresql entry must declare a valid UUID primaryKey.ID`);
      }
      referencedPgFiles.add(`${stem}.pg.sql`);
    }

    if (problems.length > 0) {
      failures.push({ file: rel(root, file), problems });
    }
  }

  if (!existsSync(sqlDir)) return;

  const entries = readdirSync(sqlDir).sort();
  const baseStems = new Set(
    entries
      .filter((f) => f.endsWith('.sql') && !f.endsWith('.pg.sql'))
      .map((f) => f.slice(0, -'.sql'.length)),
  );
  const pgFiles = entries.filter((f) => f.endsWith('.pg.sql'));

  for (const stem of baseStems) {
    const pgName = `${stem}.pg.sql`;
    if (!pgFiles.includes(pgName)) {
      failures.push({
        file: `metadata/queries/SQL/${stem}.sql`,
        problems: [`missing matching PostgreSQL file metadata/queries/SQL/${pgName}`],
      });
    }
  }

  for (const pgName of pgFiles) {
    const full = join(sqlDir, pgName);
    const stem = pgName.slice(0, -'.pg.sql'.length);
    const problems = [];

    if (!baseStems.has(stem)) {
      problems.push(`orphaned PostgreSQL query file: no matching ${stem}.sql exists`);
    }
    if (!referencedPgFiles.has(pgName)) {
      problems.push(`orphaned PostgreSQL query file: not referenced by any query JSON MJ: Query SQLs entry`);
    }

    const sqlText = readFileSync(full, 'utf8');
    if (stripSqlComments(sqlText).trim() === '') {
      problems.push('PostgreSQL query file contains no SQL statements');
    } else {
      for (const hit of FindTSqlisms(sqlText)) {
        problems.push(`T-SQLism in PostgreSQL query: ${hit}`);
      }
    }

    if (problems.length > 0) {
      failures.push({ file: rel(root, full), problems });
    }
  }
}

/** Checks filter fields in record-processes and row-level-security-filters for PG safety. */
function checkFilterMetadata(root, subdir, fieldName, failures) {
  const dir = join(root, 'metadata', subdir);
  for (const file of collectJsonFiles(dir)) {
    const records = parseJsonFile(file, root, failures);
    if (!Array.isArray(records)) continue;
    const problems = [];

    for (const record of records) {
      const name = record?.fields?.Name ?? basename(file);
      const filterText = record?.fields?.[fieldName];
      if (typeof filterText !== 'string' || filterText.trim() === '') continue;

      const variants = parsePlatformVariants(record?.fields?.PlatformVariants);
      const pgVariant = variants?.[fieldName]?.postgresql;
      const hasPgVariant = typeof pgVariant === 'string' && pgVariant.trim().length > 0;

      if (hasPgVariant) {
        for (const hit of FindTSqlisms(pgVariant)) {
          problems.push(`"${name}" PlatformVariants.${fieldName}.postgresql contains T-SQLism: ${hit}`);
        }
      } else {
        for (const hit of FindTSqlisms(filterText)) {
          problems.push(`"${name}" ${fieldName} contains unguarded T-SQLism (${hit}) with no PlatformVariants.${fieldName}.postgresql`);
        }
      }
    }

    if (problems.length > 0) {
      failures.push({ file: rel(root, file), problems });
    }
  }
}

/** Checks PostgreSQL stored-query and filter parity across `root`; returns `{ file, problems }[]`. */
export function CheckRepo(root) {
  const failures = [];
  checkQueries(root, failures);
  checkFilterMetadata(root, 'record-processes', 'ScopeFilter', failures);
  checkFilterMetadata(root, 'row-level-security-filters', 'FilterText', failures);
  return failures;
}

function report(root) {
  const failures = CheckRepo(root);
  for (const { file, problems } of failures) {
    console.log(`✗ ${file}`);
    for (const problem of problems) {
      console.log(`    ${problem}`);
    }
  }
  if (failures.length > 0) {
    console.log(`\nPG query & filter parity failed: ${failures.reduce((n, f) => n + f.problems.length, 0)} problem(s) in ${failures.length} file(s).`);
    return 1;
  }
  console.log('✓ PG query & filter parity: all stored queries, record-process ScopeFilters, and RLS filters are PostgreSQL-ready.');
  return 0;
}

// ---------------------------------------------------------------------------
// Self-test: each fixture must produce the expected pass/fail result.
// ---------------------------------------------------------------------------

function writeFixtureFiles(root, files) {
  for (const [relPath, content] of Object.entries(files)) {
    const full = join(root, relPath);
    mkdirSync(join(full, '..'), { recursive: true });
    writeFileSync(full, typeof content === 'string' ? content : JSON.stringify(content, null, 2));
  }
}

const VALID_UUID = '11111111-2222-4333-8444-555555555555';
const VALID_PG_UUID = 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee';

function validQueryRecord(stem = 'sample', includePg = true, overrides = {}) {
  const relatedEntities = includePg
    ? {
        'MJ: Query SQLs': [
          {
            fields: {
              QueryID: '@parent:ID',
              SQLDialectID: PG_DIALECT_LOOKUP,
              SQL: `@file:SQL/${stem}.pg.sql`,
              ...overrides.pgFields,
            },
            primaryKey: overrides.pgPrimaryKey ?? { ID: VALID_PG_UUID },
          },
        ],
      }
    : {};
  return [
    {
      fields: {
        Name: `Sample: ${stem}`,
        SQL: `@file:SQL/${stem}.sql`,
      },
      relatedEntities,
      primaryKey: { ID: VALID_UUID },
    },
  ];
}

const SELF_TEST_FIXTURES = [
  {
    name: 'valid query + .pg.sql + clean ScopeFilter + RLS with PG variant passes',
    expectFail: false,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT TOP 10 [ID] FROM [__mj_BizAppsCommon].[Person]',
      'metadata/queries/SQL/sample.pg.sql': [
        '-- Ported from T-SQL: replaced TOP 10, ISNULL, GETUTCDATE(), DATEADD, [brackets], N\'x\'',
        '/* Block comment with OUTER APPLY and FOR JSON */',
        'SELECT p."ID", COALESCE(p."Email", \'N\'\'literal\') AS "Email"',
        'FROM __mj_bizappscommon."Person" AS p',
        'LIMIT 10;',
      ].join('\n'),
      'metadata/record-processes/.proc.json': [
        {
          fields: {
            Name: 'Clean Process',
            ScopeFilter: 'CurrentJobTitle IS NOT NULL AND ID NOT IN (SELECT PersonID FROM __mj_bizappscommon.vwPersonJobFunctions)',
          },
        },
      ],
      'metadata/row-level-security-filters/.rls.json': [
        {
          fields: {
            Name: 'Guarded RLS',
            FilterText: '[ID] IN (SELECT [ID] FROM [__mj].[User] WHERE [CreatedAt] > GETUTCDATE())',
            PlatformVariants: JSON.stringify({
              FilterText: { postgresql: '"ID" IN (SELECT "ID" FROM "__mj"."User" WHERE "CreatedAt" > NOW())' },
            }),
          },
        },
      ],
    },
  },
  {
    name: 'missing .pg.sql file fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
    },
  },
  {
    name: 'missing MJ: Query SQLs postgresql entry fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', false),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT 1;',
    },
  },
  {
    name: 'missing primaryKey.ID on MJ: Query SQLs entry fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true, { pgPrimaryKey: {} }),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT 1;',
    },
  },
  {
    name: 'orphaned .pg.sql with no .sql counterpart fails',
    expectFail: true,
    files: {
      'metadata/queries/SQL/orphan.pg.sql': 'SELECT 1;',
    },
  },
  {
    name: 'T-SQLism [brackets] in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT [ID] FROM [__mj_BizAppsCommon].[Person];',
    },
  },
  {
    name: 'T-SQLism SELECT TOP in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT TOP 5 "ID" FROM __mj_bizappscommon."Person";',
    },
  },
  {
    name: 'T-SQLism ISNULL() in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT ISNULL("Email", \'\') FROM __mj_bizappscommon."Person";',
    },
  },
  {
    name: 'T-SQLism GETUTCDATE() in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT GETUTCDATE();',
    },
  },
  {
    name: 'T-SQLism DATEADD() in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT DATEADD(DAY, -1, NOW());',
    },
  },
  {
    name: "T-SQLism N'...' string prefix in .pg.sql fails",
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': "SELECT 'ok' FROM __mj_bizappscommon.\"Person\" WHERE \"Status\" = N'Active';",
    },
  },
  {
    name: 'T-SQLism OUTER APPLY / FOR JSON in .pg.sql fails',
    expectFail: true,
    files: {
      'metadata/queries/.sample.json': validQueryRecord('sample', true),
      'metadata/queries/SQL/sample.sql': 'SELECT 1',
      'metadata/queries/SQL/sample.pg.sql': 'SELECT * FROM __mj_bizappscommon."Person" p OUTER APPLY (SELECT 1 FOR JSON PATH) x;',
    },
  },
  {
    name: 'unguarded [schema] brackets in record-processes ScopeFilter fails',
    expectFail: true,
    files: {
      'metadata/record-processes/.proc.json': [
        {
          fields: {
            Name: 'Bracketed Scope',
            ScopeFilter: 'ID NOT IN (SELECT PersonID FROM [__mj_BizAppsCommon].[vwPersonJobFunctions])',
          },
        },
      ],
    },
  },
  {
    name: 'unguarded [schema] brackets in RLS FilterText without PG PlatformVariants fails',
    expectFail: true,
    files: {
      'metadata/row-level-security-filters/.rls.json': [
        {
          fields: {
            Name: 'Unguarded RLS',
            FilterText: '[ID] IN (SELECT [ID] FROM [__mj].[User])',
          },
        },
      ],
    },
  },
  {
    name: 'T-SQLism inside RLS PlatformVariants.FilterText.postgresql fails',
    expectFail: true,
    files: {
      'metadata/row-level-security-filters/.rls.json': [
        {
          fields: {
            Name: 'Bad PG Variant RLS',
            FilterText: '[ID] IS NOT NULL',
            PlatformVariants: JSON.stringify({
              FilterText: { postgresql: '"ExpiresAt" > GETUTCDATE()' },
            }),
          },
        },
      ],
    },
  },
];

function selfTest() {
  let failed = 0;
  for (const fixture of SELF_TEST_FIXTURES) {
    const root = mkdtempSync(join(tmpdir(), 'pg-query-parity-'));
    try {
      writeFixtureFiles(root, fixture.files);
      const problems = CheckRepo(root).flatMap((f) => f.problems);
      const didFail = problems.length > 0;
      const ok = didFail === fixture.expectFail;
      failed += ok ? 0 : 1;
      console.log(`${ok ? '✓' : '✗'} ${fixture.name} (expected ${fixture.expectFail ? 'fail' : 'pass'}, got ${didFail ? `fail (${problems.length})` : 'pass'})`);
    } finally {
      rmSync(root, { recursive: true, force: true });
    }
  }
  console.log(
    failed === 0
      ? `\nSelf-test passed: ${SELF_TEST_FIXTURES.length} fixtures.`
      : `\nSelf-test FAILED: ${failed} fixture(s).`,
  );
  return failed === 0 ? 0 : 1;
}

function isDirectlyExecuted() {
  if (process.argv[1] === undefined) {
    return false;
  }
  let invokedPath;
  try {
    invokedPath = realpathSync(process.argv[1]);
  } catch {
    return false;
  }
  return invokedPath === realpathSync(fileURLToPath(import.meta.url));
}

if (isDirectlyExecuted()) {
  const arg = process.argv[2];
  process.exit(arg === '--self-test' ? selfTest() : report(arg ?? process.cwd()));
}

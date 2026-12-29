#!/usr/bin/env node
/**
 * check-entityfield-drift.mjs
 *
 * On a database built from this repo's migration chain, `__mj_BizAppsCommon` must have no
 * EntityField drift in either direction.
 *
 * ── WHY ─────────────────────────────────────────────────────────────────────────
 * A base view ships a column with no matching `__mj.EntityField` row. The view is correct; only
 * the metadata is missing. CodeGen then finds a column with no metadata and registers it — from
 * whichever Open App happens to run CodeGen against the shared database FIRST. The metadata a
 * host ends up with then depends on the order someone ran tooling in, not on what any repo ships.
 * Worse, the documented workflow in a sibling app is to capture CodeGen's output into a migration,
 * so an engineer following that recipe ships THIS app's metadata inside their own migration.
 *
 * The two sibling gates (check-migration-entityfield-sequence.mjs, check-migration-no-prune.mjs)
 * cannot see this: they scan migration TEXT, and this defect is the ABSENCE of text. It is only
 * visible against a built database. See #157, and #127 for the instance that motivated it.
 *
 * ── THE FIVE ASSERTIONS ─────────────────────────────────────────────────────────
 *   MISSING      A base-view column with no EntityField row — what a neighbour's CodeGen would
 *                INSERT. This is the primary detector and the one that reproduces #127.
 *   PHANTOM      An EntityField row with no base-view column — what CodeGen would DELETE.
 *   SEQUENCE     Per entity, sequences must be 1..N, distinct, no gaps. On a real pre-fix build
 *                the gaps ARE the missing fields: the install heal renumbers from the catalog,
 *                which counts the unmetadata'd columns, so the surviving rows take catalog
 *                ordinals and the absent ones leave holes. An independent witness to the same
 *                defect.
 *   BAND         No Sequence >= 100000, the MAX+100000+ordinal placeholder CodeGen emits on the
 *                generating database only.
 *   UNREGISTERED A base table in the app schema with no matching `__mj.Entity` row (by
 *                SchemaName + BaseTable) and not listed in `NON_ENTITY_TABLES` — catches
 *                migrations that ship `CREATE TABLE` without the CodeGen half (Entity row, base
 *                view, procedures), which would throw "Entity not found" on hosts and leave
 *                CodeGen work for a neighbour. See #171 and #323.
 *
 * ── WHAT THE BUILD MUST BE ──────────────────────────────────────────────────────
 * Core `mj migrate -t <tag>`, then `mj migrate --schema __mj_BizAppsCommon --dir ./migrations`.
 * That app migrate ends with the Open App metadata heal, and running the check AFTER the heal is
 * deliberate: it is what a host actually gets, so a finding here is work genuinely left over for a
 * neighbour's CodeGen rather than something the standard install would have fixed. The heal does
 * not insert missing Entity or EntityField rows (spUpdateExistingEntityFieldsFromSchema only
 * UPDATEs), which is why MISSING and UNREGISTERED survive it and stay primary detectors. The heal
 * DOES run spDeleteUnneededEntityFields and does renumber sequences, so PHANTOM, SEQUENCE and BAND
 * are steady-state assertions rather than primary detectors — they fire on drift the heal declines
 * to touch, e.g. anything its schema exclusions put out of scope.
 *
 * ── SCOPE ───────────────────────────────────────────────────────────────────────
 * `__mj_BizAppsCommon` only. Consumer blindness cuts both ways: this repo asserts its own schema
 * and says nothing about a neighbour's.
 *
 * Usage:
 *   node check-entityfield-drift.mjs                  # check DB_DATABASE
 *   node check-entityfield-drift.mjs --database <db>  # check a named database
 *   node check-entityfield-drift.mjs --self-test      # prove the detectors still fire
 *
 * Connection comes from DB_HOST / DB_PORT / DB_DATABASE / DB_USERNAME / DB_PASSWORD. The self-test
 * names its own throwaway fixture database per process; DRIFT_SELFTEST_DB overrides that name.
 * Exit codes: 0 clean, 1 drift found, 2 the check could not run.
 */

import { execFileSync, execSync } from 'node:child_process';
import { realpathSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const RED = '\x1b[0;31m', GREEN = '\x1b[0;32m', YELLOW = '\x1b[0;33m', DIM = '\x1b[2m', NC = '\x1b[0m';

const APP_SCHEMA = argValue('--schema') || '__mj_BizAppsCommon';
const CORE_SCHEMA = argValue('--core-schema') || '__mj';
/** The placeholder band CodeGen writes on the generating database (MAX + 100000 + ordinal). */
const SEQUENCE_BAND = 100000;
/**
 * Base tables in the app schema that are deliberately NOT registered in `[__mj].[Entity]`.
 *
 * - `flyway_schema_history`: Skyway/Flyway migration history table written into the app schema by
 *   `mj migrate --schema __mj_BizAppsCommon`.
 *
 * Add an entry here only for tables intentionally excluded from MemberJunction metadata — never to
 * silence a missing CodeGen pass.
 */
export const NON_ENTITY_TABLES = Object.freeze([
    'flyway_schema_history',
]);
/**
 * Self-test fixture database, CREATEd and DROPped by the self-test. Per-process by default, never
 * a fixed name: two runs against the same server would otherwise drop each other's fixture
 * mid-assertion, and on a shared server a fixed name is somebody else's database. The prefix is
 * stable so an orphan left by a hard kill is still recognisable — the normal exit path drops it.
 * DRIFT_SELFTEST_DB overrides, which is also how an orphan gets cleaned up by name.
 */
const SELF_TEST_DB = process.env.DRIFT_SELFTEST_DB
    || `mj_bizappscommon_drift_selftest_${process.pid}_${Math.random().toString(36).slice(2, 8)}`;

const host = process.env.DB_HOST || 'localhost';
const port = process.env.DB_PORT || '1433';
const user = process.env.DB_USERNAME || 'sa';
const password = process.env.DB_PASSWORD || '';

function argValue(flag) {
    const i = process.argv.indexOf(flag);
    return i === -1 ? undefined : process.argv[i + 1];
}

// ─── SQL text ─────────────────────────────────────────────────────────────────────────────────
// One builder per assertion, used verbatim by BOTH the real run and the self-test. A self-test
// that exercised a paraphrase of the query would prove nothing about the query that ships.

/** `[name]`, with embedded closing brackets doubled. */
function bracket(name) {
    return `[${name.replace(/]/g, ']]')}]`;
}

/** `N'literal'`, with embedded quotes doubled. */
function literal(value) {
    return `N'${value.replace(/'/g, "''")}'`;
}

export function missingSQL(core, app) {
    return `SET NOCOUNT ON;
SELECT e.BaseTable, c.COLUMN_NAME
  FROM ${bracket(core)}.Entity e
  JOIN INFORMATION_SCHEMA.COLUMNS c
    ON c.TABLE_SCHEMA = e.SchemaName AND c.TABLE_NAME = e.BaseView
  LEFT JOIN ${bracket(core)}.EntityField ef
    ON ef.EntityID = e.ID AND ef.Name = c.COLUMN_NAME
 WHERE e.SchemaName = ${literal(app)} AND ef.ID IS NULL
 ORDER BY e.BaseTable, c.ORDINAL_POSITION;`;
}

export function phantomSQL(core, app) {
    return `SET NOCOUNT ON;
SELECT e.BaseTable, ef.Name
  FROM ${bracket(core)}.Entity e
  JOIN ${bracket(core)}.EntityField ef ON ef.EntityID = e.ID
  LEFT JOIN INFORMATION_SCHEMA.COLUMNS c
    ON c.TABLE_SCHEMA = e.SchemaName AND c.TABLE_NAME = e.BaseView
   AND c.COLUMN_NAME = ef.Name
 WHERE e.SchemaName = ${literal(app)} AND c.COLUMN_NAME IS NULL
 ORDER BY e.BaseTable, ef.Name;`;
}

export function sequenceSQL(core, app) {
    return `SET NOCOUNT ON;
SELECT e.BaseTable,
       CAST(COUNT(*) AS varchar(12)),
       CAST(MIN(ef.Sequence) AS varchar(12)),
       CAST(MAX(ef.Sequence) AS varchar(12)),
       CAST(COUNT(DISTINCT ef.Sequence) AS varchar(12))
  FROM ${bracket(core)}.Entity e
  JOIN ${bracket(core)}.EntityField ef ON ef.EntityID = e.ID
 WHERE e.SchemaName = ${literal(app)}
 GROUP BY e.BaseTable
HAVING MIN(ef.Sequence) <> 1
    OR MAX(ef.Sequence) <> COUNT(*)
    OR COUNT(DISTINCT ef.Sequence) <> COUNT(*)
 ORDER BY e.BaseTable;`;
}

export function bandSQL(core, app) {
    return `SET NOCOUNT ON;
SELECT e.BaseTable, ef.Name, CAST(ef.Sequence AS varchar(12))
  FROM ${bracket(core)}.Entity e
  JOIN ${bracket(core)}.EntityField ef ON ef.EntityID = e.ID
 WHERE e.SchemaName = ${literal(app)} AND ef.Sequence >= ${SEQUENCE_BAND}
 ORDER BY e.BaseTable, ef.Name;`;
}

export function unregisteredSQL(core, app, allowList = NON_ENTITY_TABLES) {
    const excludedNames = [...allowList];
    const excluded = excludedNames.length > 0
        ? `\n   AND t.TABLE_NAME NOT IN (${excludedNames.map(literal).join(', ')})`
        : '';
    return `SET NOCOUNT ON;
SELECT t.TABLE_NAME
  FROM INFORMATION_SCHEMA.TABLES t
  LEFT JOIN ${bracket(core)}.Entity e
    ON e.SchemaName = t.TABLE_SCHEMA AND e.BaseTable = t.TABLE_NAME
 WHERE t.TABLE_SCHEMA = ${literal(app)}
   AND t.TABLE_TYPE = N'BASE TABLE'
   AND e.ID IS NULL${excluded}
 ORDER BY t.TABLE_NAME;`;
}

// ─── sqlcmd ───────────────────────────────────────────────────────────────────────────────────

/**
 * Standard sqlcmd install locations to fall back to when 'sqlcmd' isn't on PATH. Exported so
 * parse-migrations.mjs's own candidate list (gh-5) can be compared against this one directly in a
 * test, instead of duplicating it as a second hardcoded literal that could silently drift again.
 */
export const SQLCMD_CANDIDATES = [
    'sqlcmd',
    '/opt/mssql-tools18/bin/sqlcmd',
    '/opt/mssql-tools/bin/sqlcmd',
    '/usr/local/bin/sqlcmd',
    '/opt/homebrew/bin/sqlcmd',
];

function findSqlcmd() {
    for (const candidate of SQLCMD_CANDIDATES) {
        try {
            execSync(`${candidate} -?`, { stdio: 'ignore' });
            return candidate;
        } catch {
            // try the next one
        }
    }
    return null;
}

// Assigned by main(), only when this file runs as the CLI (see isEntryPoint() below) -- never at
// import time, so importing this module (e.g. to read SQLCMD_CANDIDATES from a test) cannot run
// findSqlcmd() or exit the process as a side effect.
let SQLCMD;

/** Run `sql` against `database` and return raw stdout. Throws with the server's message. */
function exec(sql, database) {
    try {
        // Password travels via SQLCMDPASSWORD, not argv: argv is world-readable through /proc
        // on a shared runner.
        return execFileSync(
            SQLCMD,
            ['-S', `${host},${port}`, '-U', user, '-d', database,
             '-C', '-b', '-l', '30', '-h', '-1', '-W', '-s', '|', '-Q', sql],
            { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'], env: { ...process.env, SQLCMDPASSWORD: password } },
        );
    } catch (err) {
        const detail = (err.stdout?.toString() || '') + (err.stderr?.toString() || '') || err.message;
        throw new Error(detail.trim());
    }
}

/**
 * Run a multi-batch script. `sqlcmd -Q` takes a single batch and does NOT honour `GO`, so the
 * separator is applied here — `CREATE SCHEMA` and `CREATE VIEW` each have to start one.
 */
function execScript(sql, database) {
    for (const batch of sql.split(/^[ \t]*GO[ \t]*$/im)) {
        if (batch.trim().length > 0) exec(batch, database);
    }
}

/** Parse sqlcmd `-h -1 -W -s |` stdout into rows of trimmed cell strings. */
export function parseRows(output) {
    return output
        .split('\n')
        .map((line) => line.trimEnd())
        .filter((line) => line.length > 0 && !/^-+(\|-+)*$/.test(line))
        .map((line) => line.split('|').map((cell) => cell.trim()));
}

/** Rows as arrays of column strings. sqlcmd prints nothing for an empty result set. */
function rows(sql, database) {
    return parseRows(exec(sql, database));
}

// ─── The check ────────────────────────────────────────────────────────────────────────────────

/**
 * All five assertions against one database. Returns a flat list of findings; empty means clean.
 * Findings carry `kind` so the self-test can assert on the exact set, not just the count.
 */
export function runChecks(
    database,
    core = CORE_SCHEMA,
    app = APP_SCHEMA,
    { allowList = NON_ENTITY_TABLES, queryRows = rows } = {},
) {
    const findings = [];

    for (const [table, column] of queryRows(missingSQL(core, app), database)) {
        findings.push({
            kind: 'MISSING', table, detail: column,
            message: `${app}.${table}: base view column ${column} has no EntityField row`,
        });
    }
    for (const [table, name] of queryRows(phantomSQL(core, app), database)) {
        findings.push({
            kind: 'PHANTOM', table, detail: name,
            message: `${app}.${table}: EntityField ${name} has no base view column`,
        });
    }
    for (const [table, n, min, max, distinct] of queryRows(sequenceSQL(core, app), database)) {
        findings.push({
            kind: 'SEQUENCE', table, detail: `${n}/${min}/${max}/${distinct}`,
            message: `${app}.${table}: ${n} EntityField rows but sequences run ${min}..${max} `
                + `with ${distinct} distinct values (expected 1..${n}, all distinct)`,
        });
    }
    for (const [table, name, sequence] of queryRows(bandSQL(core, app), database)) {
        findings.push({
            kind: 'BAND', table, detail: name,
            message: `${app}.${table}: EntityField ${name} has Sequence ${sequence} `
                + `(>= ${SEQUENCE_BAND}, a CodeGen placeholder that is only valid on the database that emitted it)`,
        });
    }
    for (const [table] of queryRows(unregisteredSQL(core, app, allowList), database)) {
        findings.push({
            kind: 'UNREGISTERED', table, detail: 'no-entity',
            message: `${app}.${table}: base table has no ${core}.Entity row`,
        });
    }

    return findings;
}

export function report(
    findings,
    database,
    { core = CORE_SCHEMA, app = APP_SCHEMA, log = console.log, error = console.error } = {},
) {
    if (findings.length === 0) {
        log(`${GREEN}✓${NC} ${database}: no EntityField drift in ${app} `
            + `${DIM}(missing, phantom, sequence, band, unregistered all clean)${NC}`);
        return 0;
    }

    error(`\n${RED}✗ ${findings.length} EntityField drift finding(s) in ${app} `
        + `on ${database}:${NC}\n`);
    for (const finding of findings) {
        error(`::error::[${finding.kind}] ${finding.message}`);
    }

    const hasFieldDrift = findings.some((f) => f.kind !== 'UNREGISTERED');
    const hasUnregistered = findings.some((f) => f.kind === 'UNREGISTERED');

    if (hasFieldDrift) {
        error(`
${YELLOW}What this means${NC}
  This repo is shipping metadata work for a neighbouring Open App's CodeGen run to do. Whichever
  app runs CodeGen against a shared host first will write these rows — into ITS migration, in ITS
  release. Ship them from here instead: resolve the entity by natural key (SchemaName + BaseTable,
  never a captured literal), guard each insert on the natural key, evaluate Sequence at apply time
  (never a literal), then assert the end state and THROW rather than report success.
`);
    }
    if (hasUnregistered) {
        error(`
${YELLOW}Unregistered base table(s)${NC}
  A base table in ${app} has no matching ${core}.Entity row. Hosts installing this repo's
  migrations will throw "Entity not found" (and the next Open App to run CodeGen against a shared
  host will register it into ITS migration). Run CodeGen and append the generated Entity row, base
  view, procedures, and EntityField rows to the migration — or, if the table is deliberately not
  an entity, add it to NON_ENTITY_TABLES in check-entityfield-drift.mjs.
`);
    }
    return 1;
}

// ─── Self-test ────────────────────────────────────────────────────────────────────────────────
// A gate nobody has watched fail is indistinguishable from one that returns pass. This builds a
// throwaway database carrying one instance of each defect, runs the SHIPPING queries against it,
// asserts the exact finding set, then repairs each defect and asserts silence.

/**
 * Five defect cases (one per detector), plus an allow-listed non-entity table, a standalone view,
 * and a cross-schema Entity decoy, so a detector that stops firing or over-fires cannot hide.
 */
export const FIXTURE_DIRTY = `
CREATE SCHEMA [__mj];
GO
CREATE SCHEMA [${APP_SCHEMA}];
GO
CREATE TABLE [__mj].[Entity] (
    ID uniqueidentifier NOT NULL PRIMARY KEY,
    SchemaName nvarchar(255) NOT NULL,
    BaseTable nvarchar(255) NOT NULL,
    BaseView nvarchar(255) NOT NULL
);
CREATE TABLE [__mj].[EntityField] (
    ID uniqueidentifier NOT NULL PRIMARY KEY,
    EntityID uniqueidentifier NOT NULL,
    Name nvarchar(255) NOT NULL,
    Sequence int NOT NULL
);
GO
-- MISSING: the view carries a column the metadata never got (the shape of #127).
CREATE TABLE [${APP_SCHEMA}].[Widget] (ID int, Name nvarchar(50), ParentIDPath nvarchar(50));
GO
CREATE VIEW [${APP_SCHEMA}].[vwWidgets] AS SELECT ID, Name, ParentIDPath FROM [${APP_SCHEMA}].[Widget];
GO
-- PHANTOM: the metadata carries a field the view dropped.
CREATE TABLE [${APP_SCHEMA}].[Gadget] (ID int, Name nvarchar(50));
GO
CREATE VIEW [${APP_SCHEMA}].[vwGadgets] AS SELECT ID, Name FROM [${APP_SCHEMA}].[Gadget];
GO
-- SEQUENCE: metadata and view agree, but the numbering has a hole.
CREATE TABLE [${APP_SCHEMA}].[Sprocket] (ID int, Name nvarchar(50), Extra nvarchar(50));
GO
CREATE VIEW [${APP_SCHEMA}].[vwSprockets] AS SELECT ID, Name, Extra FROM [${APP_SCHEMA}].[Sprocket];
GO
-- BAND: a captured MAX+100000 placeholder (which also leaves the numbering non-contiguous).
CREATE TABLE [${APP_SCHEMA}].[Doohickey] (ID int, Name nvarchar(50));
GO
CREATE VIEW [${APP_SCHEMA}].[vwDoohickeys] AS SELECT ID, Name FROM [${APP_SCHEMA}].[Doohickey];
GO
-- UNREGISTERED: a base table with no matching Entity row in this schema (the shape of #171/#323).
CREATE TABLE [${APP_SCHEMA}].[Thingamajig] (ID int, Name nvarchar(50));
GO
-- Allow-listed non-entity table (Skyway/Flyway writes this into the app schema on migrate).
CREATE TABLE [${APP_SCHEMA}].[flyway_schema_history] (installed_rank int);
GO
-- Helper views have TABLE_TYPE = 'VIEW' (e.g. vwPersonReportingChain, vw*Generated) and must not fire.
CREATE VIEW [${APP_SCHEMA}].[vwStandaloneHelper] AS SELECT 1 AS One;
GO
INSERT INTO [__mj].[Entity] (ID, SchemaName, BaseTable, BaseView) VALUES
 ('11111111-1111-1111-1111-111111111111', N'${APP_SCHEMA}', N'Widget',      N'vwWidgets'),
 ('22222222-2222-2222-2222-222222222222', N'${APP_SCHEMA}', N'Gadget',      N'vwGadgets'),
 ('33333333-3333-3333-3333-333333333333', N'${APP_SCHEMA}', N'Sprocket',    N'vwSprockets'),
 ('44444444-4444-4444-4444-444444444444', N'${APP_SCHEMA}', N'Doohickey',   N'vwDoohickeys'),
 -- Cross-schema decoy: an Entity row with the same BaseTable in another schema must not mask UNREGISTERED.
 ('66666666-6666-6666-6666-666666666666', N'__mj',          N'Thingamajig', N'vwThingamajigs');
INSERT INTO [__mj].[EntityField] (ID, EntityID, Name, Sequence) VALUES
 ('aaaaaaa1-0000-0000-0000-000000000001', '11111111-1111-1111-1111-111111111111', N'ID',      1),
 ('aaaaaaa1-0000-0000-0000-000000000002', '11111111-1111-1111-1111-111111111111', N'Name',    2),
 ('bbbbbbb1-0000-0000-0000-000000000001', '22222222-2222-2222-2222-222222222222', N'ID',      1),
 ('bbbbbbb1-0000-0000-0000-000000000002', '22222222-2222-2222-2222-222222222222', N'Name',    2),
 ('bbbbbbb1-0000-0000-0000-000000000003', '22222222-2222-2222-2222-222222222222', N'GoneAway', 3),
 ('ccccccc1-0000-0000-0000-000000000001', '33333333-3333-3333-3333-333333333333', N'ID',      1),
 ('ccccccc1-0000-0000-0000-000000000002', '33333333-3333-3333-3333-333333333333', N'Name',    2),
 ('ccccccc1-0000-0000-0000-000000000003', '33333333-3333-3333-3333-333333333333', N'Extra',   4),
 ('ddddddd1-0000-0000-0000-000000000001', '44444444-4444-4444-4444-444444444444', N'ID',      1),
 ('ddddddd1-0000-0000-0000-000000000002', '44444444-4444-4444-4444-444444444444', N'Name', 100001);
GO
`;

/** Repair every seeded defect. The same queries must now return nothing. */
export const FIXTURE_REPAIR = `
INSERT INTO [__mj].[EntityField] (ID, EntityID, Name, Sequence)
 VALUES ('aaaaaaa1-0000-0000-0000-000000000003', '11111111-1111-1111-1111-111111111111', N'ParentIDPath', 3);
DELETE FROM [__mj].[EntityField] WHERE Name = N'GoneAway';
UPDATE [__mj].[EntityField] SET Sequence = 3 WHERE ID = 'ccccccc1-0000-0000-0000-000000000003';
UPDATE [__mj].[EntityField] SET Sequence = 2 WHERE ID = 'ddddddd1-0000-0000-0000-000000000002';
GO
CREATE VIEW [${APP_SCHEMA}].[vwThingamajigs] AS SELECT ID, Name FROM [${APP_SCHEMA}].[Thingamajig];
GO
INSERT INTO [__mj].[Entity] (ID, SchemaName, BaseTable, BaseView)
 VALUES ('55555555-5555-5555-5555-555555555555', N'${APP_SCHEMA}', N'Thingamajig', N'vwThingamajigs');
INSERT INTO [__mj].[EntityField] (ID, EntityID, Name, Sequence) VALUES
 ('eeeeeee1-0000-0000-0000-000000000001', '55555555-5555-5555-5555-555555555555', N'ID',   1),
 ('eeeeeee1-0000-0000-0000-000000000002', '55555555-5555-5555-5555-555555555555', N'Name', 2);
GO
`;

/** Every finding the dirty fixture must produce, as `KIND table detail`. */
export const EXPECTED_DIRTY = [
    'MISSING Widget ParentIDPath',
    'PHANTOM Gadget GoneAway',
    'SEQUENCE Doohickey 2/1/100001/2',
    'SEQUENCE Sprocket 3/1/4/3',
    'BAND Doohickey Name',
    'UNREGISTERED Thingamajig no-entity',
].sort();

function dropSelfTestDb() {
    exec(`IF DB_ID(${literal(SELF_TEST_DB)}) IS NOT NULL
          BEGIN
              ALTER DATABASE ${bracket(SELF_TEST_DB)} SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
              DROP DATABASE ${bracket(SELF_TEST_DB)};
          END`, 'master');
}

function selfTest() {
    console.log(`Running check-entityfield-drift self-test ${DIM}(via ${SQLCMD}, fixture database `
        + `${SELF_TEST_DB})${NC}...`);

    dropSelfTestDb();
    exec(`CREATE DATABASE ${bracket(SELF_TEST_DB)};`, 'master');

    try {
        execScript(FIXTURE_DIRTY, SELF_TEST_DB);

        const dirty = runChecks(SELF_TEST_DB).map((f) => `${f.kind} ${f.table} ${f.detail}`).sort();
        if (JSON.stringify(dirty) !== JSON.stringify(EXPECTED_DIRTY)) {
            console.error(`${RED}Self-test failed: the detectors did not report the seeded defects.${NC}`);
            console.error(`  expected: ${JSON.stringify(EXPECTED_DIRTY, null, 2)}`);
            console.error(`  actual:   ${JSON.stringify(dirty, null, 2)}`);
            return 1;
        }
        console.log(`${GREEN}✓${NC} all five detectors fired on the seeded defects `
            + `${DIM}(${dirty.length} findings)${NC}`);

        execScript(FIXTURE_REPAIR, SELF_TEST_DB);

        const repaired = runChecks(SELF_TEST_DB);
        if (repaired.length !== 0) {
            console.error(`${RED}Self-test failed: the repaired fixture still reports drift.${NC}`);
            for (const finding of repaired) console.error(`  ${finding.kind}: ${finding.message}`);
            return 1;
        }
        console.log(`${GREEN}✓${NC} all five detectors went quiet once the fixture was repaired`);
    } finally {
        dropSelfTestDb();
    }

    console.log(`${GREEN}✓ check-entityfield-drift self-test passed${NC}`);
    return 0;
}

// ─── Entry point ──────────────────────────────────────────────────────────────────────────────

function main() {
    SQLCMD = findSqlcmd();
    if (!SQLCMD) {
        console.error('::error::sqlcmd was not found in PATH or the standard locations.');
        process.exit(2);
    }

    try {
        if (process.argv.includes('--self-test')) {
            process.exit(selfTest());
        }

        const database = argValue('--database') || process.env.DB_DATABASE;
        if (!database) {
            console.error('::error::No database to check. Pass --database <name> or set DB_DATABASE.');
            process.exit(2);
        }

        console.log(`Checking ${APP_SCHEMA} EntityField drift on ${database} ${DIM}(via ${SQLCMD})${NC}`);
        process.exit(report(runChecks(database), database));
    } catch (err) {
        console.error(`::error::The check could not run: ${err.message}`);
        process.exit(2);
    }
}

/** True when this module is the process entry point, so importing it (e.g. from a test, to read
 *  SQLCMD_CANDIDATES) never runs the CLI -- no sqlcmd detection, no database check, no exit. */
function isEntryPoint() {
    if (!process.argv[1]) return false;
    try {
        return realpathSync(fileURLToPath(import.meta.url)) === realpathSync(process.argv[1]);
    } catch {
        return false;
    }
}

if (isEntryPoint()) {
    main();
}

import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
    NON_ENTITY_TABLES,
    unregisteredSQL,
    missingSQL,
    phantomSQL,
    sequenceSQL,
    bandSQL,
    parseRows,
    runChecks,
    report,
    FIXTURE_DIRTY,
    FIXTURE_REPAIR,
    EXPECTED_DIRTY,
} from '../check-entityfield-drift.mjs';

test('NON_ENTITY_TABLES is frozen and allow-lists flyway_schema_history', () => {
    assert.ok(Object.isFrozen(NON_ENTITY_TABLES));
    assert.ok(NON_ENTITY_TABLES.includes('flyway_schema_history'));
});

test('unregisteredSQL queries INFORMATION_SCHEMA.TABLES for BASE TABLEs with no matching Entity row', () => {
    const sql = unregisteredSQL('__mj', '__mj_BizAppsCommon');
    assert.match(sql, /FROM INFORMATION_SCHEMA\.TABLES t/);
    assert.match(sql, /LEFT JOIN \[__mj\]\.Entity e/);
    assert.match(sql, /ON e\.SchemaName = t\.TABLE_SCHEMA AND e\.BaseTable = t\.TABLE_NAME/);
    assert.match(sql, /t\.TABLE_SCHEMA = N'__mj_BizAppsCommon'/);
    assert.match(sql, /t\.TABLE_TYPE = N'BASE TABLE'/);
    assert.match(sql, /e\.ID IS NULL/);
    assert.match(sql, /t\.TABLE_NAME NOT IN \(N'flyway_schema_history'\)/);
    assert.match(sql, /ORDER BY t\.TABLE_NAME;/);
});

test('unregisteredSQL handles empty allow-list without emitting invalid NOT IN ()', () => {
    const sql = unregisteredSQL('__mj', '__mj_BizAppsCommon', []);
    assert.doesNotMatch(sql, /\bNOT IN\b/i);
    assert.match(sql, /e\.ID IS NULL/);
});

test('unregisteredSQL escapes schema brackets and string literals in custom allow-list', () => {
    const sql = unregisteredSQL('mj]core', "app'schema", ['flyway_schema_history', "temp'table"]);
    assert.match(sql, /LEFT JOIN \[mj\]\]core\]\.Entity e/);
    assert.match(sql, /t\.TABLE_SCHEMA = N'app''schema'/);
    assert.match(sql, /t\.TABLE_NAME NOT IN \(N'flyway_schema_history', N'temp''table'\)/);
});

test('parseRows handles empty output, separator lines, single-column and multi-column rows', () => {
    assert.deepEqual(parseRows(''), []);
    assert.deepEqual(parseRows('\n  \n'), []);
    assert.deepEqual(parseRows('---\nThingamajig\n'), [['Thingamajig']]);
    assert.deepEqual(
        parseRows('---|---\nWidget | ParentIDPath \nGadget|GoneAway\n'),
        [['Widget', 'ParentIDPath'], ['Gadget', 'GoneAway']],
    );
});

test('runChecks reports UNREGISTERED even when all four EntityField checks return no rows (#323)', () => {
    const seenSQL = [];
    const queryRows = (sql) => {
        seenSQL.push(sql);
        if (sql === unregisteredSQL('__mj', '__mj_BizAppsCommon')) {
            return [['JobFunction'], ['PersonJobFunction'], ['SeniorityLevel']];
        }
        return [];
    };

    const findings = runChecks('test_db', '__mj', '__mj_BizAppsCommon', { queryRows });

    assert.equal(seenSQL.length, 5);
    assert.deepEqual(seenSQL, [
        missingSQL('__mj', '__mj_BizAppsCommon'),
        phantomSQL('__mj', '__mj_BizAppsCommon'),
        sequenceSQL('__mj', '__mj_BizAppsCommon'),
        bandSQL('__mj', '__mj_BizAppsCommon'),
        unregisteredSQL('__mj', '__mj_BizAppsCommon'),
    ]);

    assert.deepEqual(findings, [
        {
            kind: 'UNREGISTERED',
            table: 'JobFunction',
            detail: 'no-entity',
            message: '__mj_BizAppsCommon.JobFunction: base table has no __mj.Entity row',
        },
        {
            kind: 'UNREGISTERED',
            table: 'PersonJobFunction',
            detail: 'no-entity',
            message: '__mj_BizAppsCommon.PersonJobFunction: base table has no __mj.Entity row',
        },
        {
            kind: 'UNREGISTERED',
            table: 'SeniorityLevel',
            detail: 'no-entity',
            message: '__mj_BizAppsCommon.SeniorityLevel: base table has no __mj.Entity row',
        },
    ]);
});

test('runChecks forwards custom allowList to unregisteredSQL and returns [] when clean', () => {
    const customAllow = ['flyway_schema_history', 'InternalStaging'];
    const seenSQL = [];
    const findings = runChecks('test_db', '__mj', '__mj_BizAppsCommon', {
        allowList: customAllow,
        queryRows: (sql) => {
            seenSQL.push(sql);
            return [];
        },
    });

    assert.deepEqual(findings, []);
    assert.equal(seenSQL[4], unregisteredSQL('__mj', '__mj_BizAppsCommon', customAllow));
});

test('report returns 0 on clean run and mentions all five checks', () => {
    const out = [];
    const err = [];
    const code = report([], 'test_db', {
        core: '__mj',
        app: '__mj_BizAppsCommon',
        log: (m) => out.push(m),
        error: (m) => err.push(m),
    });

    assert.equal(code, 0);
    assert.equal(err.length, 0);
    assert.match(out.join('\n'), /missing, phantom, sequence, band, unregistered all clean/);
});

test('report returns 1 on UNREGISTERED findings with actionable guidance referencing NON_ENTITY_TABLES', () => {
    const out = [];
    const err = [];
    const code = report(
        [
            {
                kind: 'UNREGISTERED',
                table: 'Widget',
                detail: 'no-entity',
                message: '__mj_BizAppsCommon.Widget: base table has no __mj.Entity row',
            },
        ],
        'test_db',
        {
            core: '__mj',
            app: '__mj_BizAppsCommon',
            log: (m) => out.push(m),
            error: (m) => err.push(m),
        },
    );

    assert.equal(code, 1);
    assert.equal(out.length, 0);
    const stderr = err.join('\n');
    assert.match(stderr, /::error::\[UNREGISTERED\] __mj_BizAppsCommon\.Widget: base table has no __mj\.Entity row/);
    assert.match(stderr, /NON_ENTITY_TABLES/);
    assert.doesNotMatch(stderr, /evaluate Sequence at apply time/);
});

test('report prints both remediation blocks when field drift and UNREGISTERED findings both exist', () => {
    const err = [];
    const code = report(
        [
            {
                kind: 'MISSING',
                table: 'Person',
                detail: 'Nickname',
                message: '__mj_BizAppsCommon.Person: base view column Nickname has no EntityField row',
            },
            {
                kind: 'UNREGISTERED',
                table: 'Widget',
                detail: 'no-entity',
                message: '__mj_BizAppsCommon.Widget: base table has no __mj.Entity row',
            },
        ],
        'test_db',
        {
            core: '__mj',
            app: '__mj_BizAppsCommon',
            log: () => {},
            error: (m) => err.push(m),
        },
    );

    assert.equal(code, 1);
    const stderr = err.join('\n');
    assert.match(stderr, /evaluate Sequence at apply time/);
    assert.match(stderr, /NON_ENTITY_TABLES/);
});

test('self-test fixtures seed an unregistered table, an allow-listed table, a standalone view, and a cross-schema decoy', () => {
    assert.ok(
        EXPECTED_DIRTY.includes('UNREGISTERED Thingamajig no-entity'),
        `expected UNREGISTERED Thingamajig in EXPECTED_DIRTY, got ${JSON.stringify(EXPECTED_DIRTY)}`,
    );
    assert.match(FIXTURE_DIRTY, /CREATE TABLE \[[^\]]+\]\.\[Thingamajig\]/);
    assert.match(FIXTURE_DIRTY, /CREATE TABLE \[[^\]]+\]\.\[flyway_schema_history\]/);
    assert.match(FIXTURE_DIRTY, /CREATE VIEW \[[^\]]+\]\.\[vwStandaloneHelper\]/);
    assert.match(FIXTURE_DIRTY, /N'__mj',\s*N'Thingamajig'/);
    assert.match(FIXTURE_REPAIR, /CREATE VIEW \[[^\]]+\]\.\[vwThingamajigs\]/);
    assert.match(FIXTURE_REPAIR, /N'Thingamajig',\s*N'vwThingamajigs'/);
});

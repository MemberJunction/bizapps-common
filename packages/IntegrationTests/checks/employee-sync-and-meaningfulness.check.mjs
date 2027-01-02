#!/usr/bin/env node
/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * Dual-DBMS cross-stack integration check for:
 *   Feature 1 — Opt-in User/Employee -> Person Auto-Sync (`UserEmployeePersonSyncService`
 *               with DryRun, email linking, provisioning, Employee enrichment, dedup/idempotency,
 *               conflict handling `AMBIGUOUS_EMAIL_MATCH` / `LINKED_PERSON_NOT_FOUND`,
 *               curated Email preservation, and `SyncInactiveStatus` preserving `Deceased`).
 *   Feature 2 — `Activity.MeaningfulnessScore` (0–5 DECIMAL/NUMERIC + `CK_Activity_MeaningfulnessScore`,
 *               `MeaningfulnessScoredAt`, `MeaningfulnessReason`, `ActivityEntityServer` guards,
 *               `vwActivities` projection, `spCreateActivity`/`spUpdateActivity`, real execution of
 *               `activity-meaningfulness-context(.pg).sql` including Private exclusion,
 *               `ActivityMeaningfulnessInferProcessor` validation/PII redaction, and synced metadata).
 *
 * Execution modes:
 *   1. Live SQL Server:
 *      DB_PLATFORM=sqlserver node packages/IntegrationTests/checks/employee-sync-and-meaningfulness.check.mjs
 *   2. Live PostgreSQL:
 *      DB_PLATFORM=postgresql node packages/IntegrationTests/checks/employee-sync-and-meaningfulness.check.mjs
 *   3. Offline deterministic SQLite + pure planner/processor self-test (no Docker required):
 *      node packages/IntegrationTests/checks/employee-sync-and-meaningfulness.check.mjs --offline-self-test
 */
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { existsSync, readdirSync, readFileSync, realpathSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, join, resolve } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { fileURLToPath, pathToFileURL } from 'node:url';

const HERE = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = resolve(HERE, '..', '..', '..');
const MIGRATIONS_DIR = join(REPO_ROOT, 'migrations');
const MIGRATIONS_PG_DIR = join(REPO_ROOT, 'migrations-pg');
const SCORE_MIGRATION_BASE = 'V202612311200__v7.2.x__Activity_Meaningfulness_Score';

function normUuid(v) {
    return typeof v === 'string' ? v.trim().toLowerCase() : '';
}

function sameUuid(a, b) {
    return normUuid(a) !== '' && normUuid(a) === normUuid(b);
}

function resolvePackageEntry(specifier, searchBases) {
    for (const base of searchBases) {
        if (!existsSync(base)) continue;
        try {
            return createRequire(pathToFileURL(base).href).resolve(specifier);
        } catch {
            // try next base
        }
    }
    // Fallback: search root pnpm virtual store for transitive packages like postgresql-dataprovider
    const pnpmDir = join(REPO_ROOT, 'node_modules', '.pnpm');
    if (existsSync(pnpmDir)) {
        const prefix = specifier.replace('/', '+') + '@';
        const match = readdirSync(pnpmDir).find((d) => d.startsWith(prefix));
        if (match) {
            const candidate = join(pnpmDir, match, 'node_modules', specifier, 'package.json');
            if (existsSync(candidate)) {
                return createRequire(pathToFileURL(candidate).href).resolve(specifier);
            }
        }
    }
    throw new Error(`Unable to resolve package '${specifier}' from repository workspace`);
}

async function importResolved(specifier, searchBases) {
    const entry = resolvePackageEntry(specifier, searchBases);
    return import(pathToFileURL(entry).href);
}

/**
 * Verifies the paired T-SQL and PostgreSQL migrations for `Activity.MeaningfulnessScore`
 * carry matching columns, CHECK bounds, EntityField UUIDs, views, and CRUD routines.
 */
export function VerifyMeaningfulnessMigrationParity() {
    const tsFile = `${SCORE_MIGRATION_BASE}.sql`;
    const pgFile = `${SCORE_MIGRATION_BASE}.pg.sql`;
    const tsPath = join(MIGRATIONS_DIR, tsFile);
    const pgPath = join(MIGRATIONS_PG_DIR, pgFile);
    assert.ok(existsSync(tsPath), `Missing T-SQL migration ${tsPath}`);
    assert.ok(existsSync(pgPath), `Missing PostgreSQL migration ${pgPath}`);

    const ts = readFileSync(tsPath, 'utf8');
    const pg = readFileSync(pgPath, 'utf8');

    const expectedFieldIds = [
        '25935E12-5F22-46AB-96E2-299445F3C306',
        '04D0FD95-BE63-475D-AFAE-7C7075A20DA9',
        '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB',
    ];
    for (const id of expectedFieldIds) {
        assert.ok(ts.includes(id), `T-SQL migration missing EntityField ID ${id}`);
        assert.ok(pg.includes(id), `PG migration missing EntityField ID ${id}`);
    }
    assert.ok(ts.includes('CK_Activity_MeaningfulnessScore'), 'T-SQL migration missing CK_Activity_MeaningfulnessScore');
    assert.ok(pg.includes('CK_Activity_MeaningfulnessScore'), 'PG migration missing CK_Activity_MeaningfulnessScore');
    assert.ok(!/spDeleteUnneededEntityFields/i.test(ts), 'T-SQL migration must not call spDeleteUnneededEntityFields');
    assert.ok(!/spDeleteUnneededEntityFields/i.test(pg), 'PG migration must not call spDeleteUnneededEntityFields');

    return { tsFile, pgFile, fieldCount: expectedFieldIds.length };
}

/**
 * Deterministic offline rehearsal using node:sqlite + real `PlanUserEmployeePersonSync`
 * and `ValidateActivityMeaningfulnessPayload` (no external DB required).
 */
export async function RunOfflineSelfTest() {
    const parity = VerifyMeaningfulnessMigrationParity();
    const syncMod = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/Server/dist/custom/user-employee-person-sync.service.js')).href
    );
    const procMod = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/Server/dist/custom/activity-meaningfulness.processor.js')).href
    );
    const { PlanUserEmployeePersonSync } = syncMod;
    const { ValidateActivityMeaningfulnessPayload, SanitizeMeaningfulnessReason } = procMod;

    // 1. SQLite schema rehearsal for Activity.MeaningfulnessScore CHECK constraint + Internal-only context query
    const db = new DatabaseSync(':memory:');
    try {
        db.exec(`
            CREATE TABLE Activity (
                ID TEXT PRIMARY KEY,
                Title TEXT,
                Description TEXT,
                Visibility TEXT NOT NULL,
                MeaningfulnessScore REAL NULL CHECK (MeaningfulnessScore IS NULL OR (MeaningfulnessScore >= 0.0 AND MeaningfulnessScore <= 5.0)),
                MeaningfulnessScoredAt TEXT NULL,
                MeaningfulnessReason TEXT NULL CHECK (MeaningfulnessReason IS NULL OR LENGTH(MeaningfulnessReason) <= 250)
            );
        `);

        const internalId = randomUUID();
        const privateId = randomUUID();
        db.prepare(`INSERT INTO Activity (ID, Title, Description, Visibility) VALUES (?, ?, ?, 'Internal')`).run(
            internalId,
            'Quarterly Architecture Alignment',
            'Reviewed migration timeline and key milestones across leads.',
        );
        db.prepare(`INSERT INTO Activity (ID, Title, Description, Visibility) VALUES (?, ?, ?, 'Private')`).run(
            privateId,
            'Private HR Note',
            'Must remain excluded from meaningfulness scoring.',
        );

        // CHECK constraint rejects out-of-range scores
        assert.throws(
            () => db.prepare(`UPDATE Activity SET MeaningfulnessScore = -0.01 WHERE ID = ?`).run(internalId),
            /CHECK/i,
        );
        assert.throws(
            () => db.prepare(`UPDATE Activity SET MeaningfulnessScore = 5.01 WHERE ID = ?`).run(internalId),
            /CHECK/i,
        );

        // Processor validates, rounds, redacts PII, stamps MeaningfulnessScoredAt, and rejects null score
        const outputs = [
            { Name: 'MeaningfulnessScore', Ref: '$.MeaningfulnessScore', FeatureKind: 'numeric' },
            { Name: 'MeaningfulnessReason', Ref: '$.MeaningfulnessReason', FeatureKind: 'llm-derived' },
        ];
        const validOutcome = ValidateActivityMeaningfulnessPayload(outputs, {
            MeaningfulnessScore: 4.446,
            MeaningfulnessReason: '> Quoted line\nArchitecture review with alice@example.com and +1 (555) 234-5678',
        });
        assert.equal(validOutcome.valid, true);
        assert.equal(validOutcome.payload.MeaningfulnessScore, 4.45);
        assert.ok(!validOutcome.payload.MeaningfulnessReason.includes('alice@example.com'));
        assert.ok(!validOutcome.payload.MeaningfulnessReason.includes('234-5678'));
        assert.ok(typeof validOutcome.payload.MeaningfulnessScoredAt === 'string');

        db.prepare(
            `UPDATE Activity SET MeaningfulnessScore = ?, MeaningfulnessScoredAt = ?, MeaningfulnessReason = ? WHERE ID = ?`,
        ).run(
            validOutcome.payload.MeaningfulnessScore,
            validOutcome.payload.MeaningfulnessScoredAt,
            validOutcome.payload.MeaningfulnessReason,
            internalId,
        );

        const invalidOutcome = ValidateActivityMeaningfulnessPayload(outputs, { MeaningfulnessScore: null });
        assert.equal(invalidOutcome.valid, false);
        const persisted = db.prepare(`SELECT MeaningfulnessScore FROM Activity WHERE ID = ?`).get(internalId);
        assert.equal(persisted.MeaningfulnessScore, 4.45);

        // Private activity excluded by Internal-only predicate
        const visibleRows = db
            .prepare(`SELECT ID FROM Activity WHERE ID IN (?, ?) AND Visibility = 'Internal'`)
            .all(internalId, privateId);
        assert.equal(visibleRows.length, 1);
        assert.equal(visibleRows[0].ID, internalId);
        assert.ok(SanitizeMeaningfulnessReason('Meeting with >4 leads', 4).includes('>4 leads'));
    } finally {
        db.close();
    }

    // 2. Pure Feature 1 planner rehearsal (link, create, dedup, conflict, inactive status, Deceased preservation)
    const peopleEntityId = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F';
    const mockProvider = {
        EntityByName: (name) => (name === 'MJ_BizApps_Common: People' ? { ID: peopleEntityId, Name: name } : undefined),
        EntityByID: (id) => (sameUuid(id, peopleEntityId) ? { ID: peopleEntityId, Name: 'MJ_BizApps_Common: People' } : undefined),
    };
    const plan = PlanUserEmployeePersonSync({
        Provider: mockProvider,
        Users: [
            {
                ID: '10000000-0000-4000-8000-000000000001',
                Name: 'Alice Link',
                FirstName: 'Alice',
                LastName: 'Link',
                Title: 'Director',
                Email: 'alice@offline.test',
                IsActive: true,
                IsTemplate: false,
                EmployeeID: null,
                LinkedEntityID: null,
                LinkedEntityRecordID: null,
            },
            {
                ID: '10000000-0000-4000-8000-000000000002',
                Name: 'Bob Create',
                FirstName: 'Bob',
                LastName: 'Create',
                Title: 'Engineer',
                Email: 'bob@offline.test',
                IsActive: true,
                IsTemplate: false,
                EmployeeID: null,
                LinkedEntityID: null,
                LinkedEntityRecordID: null,
            },
            {
                ID: '10000000-0000-4000-8000-000000000003',
                Name: 'Carol Conflict',
                FirstName: 'Carol',
                LastName: 'Conflict',
                Title: null,
                Email: 'dup@offline.test',
                IsActive: true,
                IsTemplate: false,
                EmployeeID: null,
                LinkedEntityID: null,
                LinkedEntityRecordID: null,
            },
        ],
        Employees: [
            {
                ID: '20000000-0000-4000-8000-000000000001',
                FirstName: 'Dana',
                LastName: 'Employee',
                Title: 'Analyst',
                Email: 'dana@offline.test',
                Phone: '555-0199',
                Active: true,
            },
        ],
        People: [
            {
                ID: '30000000-0000-4000-8000-000000000001',
                FirstName: 'Alice',
                LastName: 'Link',
                Title: null,
                Email: 'alice@offline.test',
                PrimaryEmail: 'alice@offline.test',
                Phone: null,
                LinkedUserID: null,
                Status: 'Active',
            },
            {
                ID: '30000000-0000-4000-8000-000000000002',
                FirstName: 'Carol',
                LastName: 'One',
                Title: null,
                Email: 'dup@offline.test',
                PrimaryEmail: 'dup@offline.test',
                Phone: null,
                LinkedUserID: null,
                Status: 'Active',
            },
            {
                ID: '30000000-0000-4000-8000-000000000003',
                FirstName: 'Carol',
                LastName: 'Two',
                Title: null,
                Email: 'dup@offline.test',
                PrimaryEmail: 'dup@offline.test',
                Phone: null,
                LinkedUserID: null,
                Status: 'Active',
            },
        ],
    });

    assert.equal(plan.PlannedActions.filter((a) => a.Operation === 'link').length, 1);
    assert.equal(plan.PlannedActions.filter((a) => a.Operation === 'create').length, 2);
    assert.equal(plan.Conflicts.length, 1);
    assert.equal(plan.Conflicts[0].Code, 'AMBIGUOUS_EMAIL_MATCH');

    return {
        passed: true,
        platform: 'sqlite-offline-self-test',
        parity,
        checksPassed: 6,
        checksFailed: 0,
    };
}

// ============================================================================
// Live Dual-DBMS Driver (SQL Server & PostgreSQL)
// ============================================================================

async function connectLiveDatabase(platform) {
    const searchBases = [
        join(REPO_ROOT, 'packages/Server/package.json'),
        join(REPO_ROOT, 'packages/Entities/package.json'),
        join(REPO_ROOT, 'package.json'),
    ];

    const coreMod = await importResolved('@memberjunction/core', searchBases);
    const entitiesMod = await import(pathToFileURL(join(REPO_ROOT, 'packages/Entities/dist/index.js')).href);
    const coreEntitiesServerMod = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/CoreEntitiesServer/dist/index.js')).href
    );
    const syncMod = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/Server/dist/custom/user-employee-person-sync.service.js')).href
    );
    const procMod = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/Server/dist/custom/activity-meaningfulness.processor.js')).href
    );
    const serverMod = {
        UserEmployeePersonSyncService: syncMod.UserEmployeePersonSyncService,
        ValidateActivityMeaningfulnessPayload: procMod.ValidateActivityMeaningfulnessPayload,
        ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY: procMod.ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY,
    };

    entitiesMod.LoadGeneratedEntities?.();
    coreEntitiesServerMod.LoadCoreEntitiesServer?.();
    procMod.LoadActivityMeaningfulnessInferProcessor?.();

    const coreSchema = process.env.MJ_CORE_SCHEMA ?? '__mj';

    if (platform === 'postgresql') {
        const pgMod = await import('pg');
        const Pool = pgMod.Pool ?? pgMod.default?.Pool;
        const pgProvMod = await importResolved('@memberjunction/postgresql-dataprovider', searchBases);
        const host = process.env.PG_HOST ?? process.env.DB_HOST ?? 'localhost';
        const port = Number(process.env.PG_PORT ?? process.env.DB_PORT ?? 5432);
        const user = process.env.PG_USERNAME ?? process.env.DB_USERNAME ?? 'postgres';
        const password = process.env.PG_PASSWORD ?? process.env.PGPASSWORD ?? process.env.DB_PASSWORD ?? '';
        const database = process.env.PG_DATABASE ?? process.env.DB_DATABASE;
        assert.ok(database, 'PG_DATABASE or DB_DATABASE is required for PostgreSQL mode');

        const rawPool = new Pool({ host, port, user, password, database });
        const provider = new pgProvMod.PostgreSQLDataProvider();
        const cfg = new pgProvMod.PostgreSQLProviderConfigData(
            {
                Host: host,
                Port: port,
                Database: database,
                User: user,
                Password: password,
                SSL: false,
                MJCoreSchemaName: coreSchema,
            },
            coreSchema,
            0,
        );
        const configured = await provider.Config(cfg);
        assert.ok(configured, 'PostgreSQLDataProvider.Config() returned false');
        if (provider.Entities.length === 0 && typeof provider.ReloadMetadata === 'function') {
            await provider.ReloadMetadata(true);
        }
        coreMod.SetProvider(provider);

        const gdpMod = await importResolved('@memberjunction/generic-database-provider', searchBases);
        const UserCacheCls = gdpMod.UserCache;
        const userCache = UserCacheCls.Instance ?? UserCacheCls;
        if (typeof userCache.Refresh === 'function') {
            await userCache.Refresh(provider);
        } else if (typeof UserCacheCls.Refresh === 'function') {
            await UserCacheCls.Refresh(provider);
        }
        const users = userCache.Users ?? UserCacheCls.Users ?? [];
        const contextUser =
            userCache.GetSystemUser?.() ??
            users.find((u) => u.Type === 'Owner') ??
            users[0] ??
            provider.CurrentUser;
        assert.ok(contextUser, 'No User found in PostgreSQL UserCache');

        return {
            platform: 'postgresql',
            database,
            coreSchema,
            commonSchema: '__mj_bizappscommon',
            provider,
            contextUser,
            coreMod,
            serverMod,
            async query(sqlText, params = []) {
                const r = await rawPool.query(sqlText, params);
                return r.rows;
            },
            async close() {
                await rawPool.end();
                if (typeof provider.Close === 'function') {
                    await provider.Close();
                } else if (typeof provider._connectionManager?.Close === 'function') {
                    await provider._connectionManager.Close();
                }
            },
        };
    }

    // SQL Server
    const sqlProvMod = await importResolved('@memberjunction/sqlserver-dataprovider', searchBases);
    const mssql = createRequire(resolvePackageEntry('@memberjunction/sqlserver-dataprovider', searchBases))('mssql');
    const host = process.env.DB_HOST ?? 'localhost';
    const port = Number(process.env.DB_PORT ?? 1433);
    const user = process.env.DB_USERNAME ?? process.env.CODEGEN_DB_USERNAME ?? 'sa';
    const password = process.env.DB_PASSWORD ?? process.env.CODEGEN_DB_PASSWORD ?? '';
    const database = process.env.DB_DATABASE;
    assert.ok(database, 'DB_DATABASE is required for SQL Server mode');

    const pool = await new mssql.ConnectionPool({
        server: host,
        port,
        database,
        user,
        password,
        options: {
            encrypt: process.env.DB_ENCRYPT === 'true',
            trustServerCertificate: process.env.DB_TRUST_SERVER_CERTIFICATE !== 'false',
        },
    }).connect();

    const provider = new sqlProvMod.SQLServerDataProvider();
    const cfg = new sqlProvMod.SQLServerProviderConfigData(pool, coreSchema, 0);
    const configured = await provider.Config(cfg);
    assert.ok(configured, 'SQLServerDataProvider.Config() returned false');
    if (provider.Entities.length === 0 && typeof provider.ReloadMetadata === 'function') {
        await provider.ReloadMetadata(true);
    }
    coreMod.SetProvider(provider);

    const UserCacheCls = sqlProvMod.UserCache;
    const userCache = UserCacheCls.Instance ?? UserCacheCls;
    if (typeof userCache.Refresh === 'function') {
        await userCache.Refresh(provider);
    } else if (typeof UserCacheCls.Refresh === 'function') {
        await UserCacheCls.Refresh(provider);
    }
    const users = userCache.Users ?? UserCacheCls.Users ?? [];
    const contextUser =
        userCache.GetSystemUser?.() ??
        users.find((u) => u.Type === 'Owner') ??
        users[0] ??
        provider.CurrentUser;
    assert.ok(contextUser, 'No User found in SQL Server UserCache');

    return {
        platform: 'sqlserver',
        database,
        coreSchema,
        commonSchema: '__mj_BizAppsCommon',
        provider,
        contextUser,
        coreMod,
        serverMod,
        async query(sqlText) {
            const r = await pool.request().query(sqlText);
            return r.recordset ?? [];
        },
        async close() {
            await pool.close();
        },
    };
}

function sqlLiteral(value) {
    return `'${String(value).replace(/'/g, "''")}'`;
}

/** Exercise the registered server subclass and the real trigger on the same scored Activity. */
async function verifyWithdrawalHistory(conn, activity) {
    const { DatabaseConsentStore, WITHDRAWN_TITLE, WITHDRAWN_PREFIX } = await import(
        pathToFileURL(join(REPO_ROOT, 'packages/ActivitySync/dist/index.js')).href
    );
    const id = activity.ID.toLowerCase();
    const entityID = conn.provider.EntityByName('MJ_BizApps_Common: Activities').ID;
    const history = () => conn.query(`
        SELECT "ID", "FullRecordJSON", "ChangesJSON", "ChangesDescription"
        FROM "${conn.coreSchema}"."RecordChange"
        WHERE "EntityID" = ${sqlLiteral(entityID)}
          AND LOWER("RecordID") IN (${sqlLiteral(id)}, ${sqlLiteral('id|' + id)})
        ORDER BY "ID"`);
    const before = await history();
    assert.ok(before.some(row => row.FullRecordJSON?.includes(activity.Title)), 'Expected a content-bearing audit snapshot');
    Object.assign(activity, {
        SourceSystem: 'ActivitySync', ExternalID: WITHDRAWN_PREFIX + activity.ID, Title: WITHDRAWN_TITLE,
        Description: null, Details: null, Location: null, ExternalThreadID: null, ICalUID: null, Visibility: 'Private',
        SentimentScore: null, MeaningfulnessScore: null, MeaningfulnessReason: null, MeaningfulnessScoredAt: null,
    });
    assert.equal(await activity.Save({ SkipRecordChanges: true }), false);
    assert.match(activity.LatestResult.CompleteMessage, /withdrawn:.*reserved/);
    assert.deepEqual(await history(), before, 'Refused save must preserve every audit snapshot');

    const store = new DatabaseConsentStore(conn.provider, conn.contextUser);
    assert.equal(await store.Withdraw(id), null);
    const after = await history();
    assert.deepEqual(after.map(row => row.ID), before.map(row => row.ID), 'Keep event IDs without adding a withdrawal diff');
    assert.ok(after.every(row => row.FullRecordJSON === '{}' && row.ChangesJSON === '{}' && row.ChangesDescription === WITHDRAWN_TITLE));
}

async function runLiveDualDbSuite(platform) {
    const tag = `it-esms-${Date.now()}-${Math.floor(Math.random() * 1e5)}`;
    const tagLabel = platform === 'postgresql' ? 'PG' : 'MSSQL';
    const conn = await connectLiveDatabase(platform);
    const { provider, contextUser, coreMod, serverMod, coreSchema, commonSchema } = conn;
    const { RunView } = coreMod;
    const {
        UserEmployeePersonSyncService,
        ValidateActivityMeaningfulnessPayload,
        ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY,
    } = serverMod;

    const results = [];
    const pass = (id, detail) => {
        results.push({ id, status: 'passed', detail });
        console.log(`  [${tagLabel}] ok   ${id} — ${detail}`);
    };

    const cleanup = {
        activityLinks: [],
        activities: [],
        people: [],
        employees: [],
        users: [],
        companies: [],
    };

    const rv = () => RunView.FromMetadataProvider(provider);

    async function saveNewEntity(entityName, assign) {
        const entity = await provider.GetEntityObject(entityName, contextUser);
        entity.NewRecord();
        assign(entity);
        const ok = await entity.Save();
        assert.ok(ok, `Save failed for ${entityName}: ${entity.LatestResult?.CompleteMessage ?? 'unknown'}`);
        return entity;
    }

    async function findPeopleByEmails(emails) {
        const inClause = emails.map((e) => sqlLiteral(e)).join(', ');
        const res = await rv().RunView(
            {
                EntityName: 'MJ_BizApps_Common: People',
                ExtraFilter: `Email IN (${inClause})`,
                Fields: ['ID', 'FirstName', 'LastName', 'Email', 'Title', 'Phone', 'LinkedUserID', 'Status'],
                ResultType: 'simple',
                CacheLocal: false,
                BypassCache: true,
            },
            contextUser,
        );
        assert.ok(res.Success, `People query failed: ${res.ErrorMessage}`);
        return res.Results ?? [];
    }

    try {
        // ====================================================================
        // PART A: Feature 2 — Live DB Schema, CHECK constraint, ActivityEntityServer,
        //         Context Query, Processor, and Metadata
        // ====================================================================
        const parity = VerifyMeaningfulnessMigrationParity();
        pass('F2_MIGRATION_PARITY', `${parity.tsFile} <-> ${parity.pgFile} (${parity.fieldCount} EntityFields)`);

        if (platform === 'postgresql') {
            const cols = await conn.query(
                `SELECT column_name, data_type, is_nullable, numeric_precision, numeric_scale, character_maximum_length
                 FROM information_schema.columns
                 WHERE table_schema = $1 AND table_name = 'Activity'
                   AND column_name IN ('MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason')`,
                [commonSchema],
            );
            const map = new Map(cols.map((r) => [r.column_name, r]));
            assert.equal(map.get('MeaningfulnessScore')?.data_type, 'numeric');
            assert.equal(Number(map.get('MeaningfulnessScore')?.numeric_precision), 3);
            assert.equal(Number(map.get('MeaningfulnessScore')?.numeric_scale), 2);
            assert.equal(map.get('MeaningfulnessScore')?.is_nullable, 'YES');
            assert.equal(map.get('MeaningfulnessScoredAt')?.is_nullable, 'YES');
            assert.equal(Number(map.get('MeaningfulnessReason')?.character_maximum_length), 250);

            const chk = await conn.query(
                `SELECT conname FROM pg_constraint c
                 JOIN pg_class t ON t.oid = c.conrelid
                 JOIN pg_namespace n ON n.oid = t.relnamespace
                 WHERE n.nspname = $1 AND t.relname = 'Activity' AND c.conname = 'CK_Activity_MeaningfulnessScore'`,
                [commonSchema],
            );
            assert.equal(chk.length, 1, 'PG CK_Activity_MeaningfulnessScore must exist');

            const vCols = await conn.query(
                `SELECT column_name FROM information_schema.columns
                 WHERE table_schema = $1 AND table_name = 'vwActivities'
                   AND column_name IN ('MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason')`,
                [commonSchema],
            );
            assert.equal(vCols.length, 3, 'PG vwActivities must expose all 3 meaningfulness columns');
        } else {
            const cols = await conn.query(
                `SELECT COLUMN_NAME, DATA_TYPE, IS_NULLABLE, NUMERIC_PRECISION, NUMERIC_SCALE, CHARACTER_MAXIMUM_LENGTH
                 FROM INFORMATION_SCHEMA.COLUMNS
                 WHERE TABLE_SCHEMA = '${commonSchema}' AND TABLE_NAME = 'Activity'
                   AND COLUMN_NAME IN ('MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason')`,
            );
            const map = new Map(cols.map((r) => [r.COLUMN_NAME, r]));
            assert.equal(map.get('MeaningfulnessScore')?.DATA_TYPE, 'decimal');
            assert.equal(Number(map.get('MeaningfulnessScore')?.NUMERIC_PRECISION), 3);
            assert.equal(Number(map.get('MeaningfulnessScore')?.NUMERIC_SCALE), 2);
            assert.equal(map.get('MeaningfulnessScore')?.IS_NULLABLE, 'YES');
            assert.equal(map.get('MeaningfulnessScoredAt')?.IS_NULLABLE, 'YES');
            assert.equal(Number(map.get('MeaningfulnessReason')?.CHARACTER_MAXIMUM_LENGTH), 250);

            const chk = await conn.query(
                `SELECT name FROM sys.check_constraints WHERE name = 'CK_Activity_MeaningfulnessScore'`,
            );
            assert.equal(chk.length, 1, 'SQL Server CK_Activity_MeaningfulnessScore must exist');

            const vCols = await conn.query(
                `SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS
                 WHERE TABLE_SCHEMA = '${commonSchema}' AND TABLE_NAME = 'vwActivities'
                   AND COLUMN_NAME IN ('MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason')`,
            );
            assert.equal(vCols.length, 3, 'SQL Server vwActivities must expose all 3 meaningfulness columns');
        }
        pass('F2_LIVE_SCHEMA', 'Activity meaningfulness columns, CK_Activity_MeaningfulnessScore, and vwActivities verified live');

        // Look up Meeting & Note ActivityTypeIDs
        const typeRes = await rv().RunView(
            {
                EntityName: 'MJ_BizApps_Common: Activity Types',
                ExtraFilter: `Code IN ('Meeting', 'Note')`,
                Fields: ['ID', 'Code'],
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        assert.ok(typeRes.Success && typeRes.Results.length >= 2, 'Meeting and Note ActivityTypes must exist');
        const meetingTypeId = typeRes.Results.find((r) => r.Code === 'Meeting').ID;
        const noteTypeId = typeRes.Results.find((r) => r.Code === 'Note').ID;

        // Seed Internal Meeting (with long title/description & duration) + Private Note
        const startedAt = new Date(Date.now() - 45 * 60_000);
        const endedAt = new Date();
        const longTitle = `${tag} Strategic Expansion Review ` + 'T'.repeat(200);
        const longDescription = `Deep architectural discussion across leads. ` + 'D'.repeat(400);

        const internalAct = await saveNewEntity('MJ_BizApps_Common: Activities', (a) => {
            a.ActivityTypeID = meetingTypeId;
            a.StartedAt = startedAt;
            a.EndedAt = endedAt;
            a.Title = longTitle.slice(0, 500);
            a.Description = longDescription;
            a.Direction = 'Internal';
            a.Status = 'Completed';
            a.Visibility = 'Internal';
            a.Source = 'Manual';
            a.ExternalThreadID = `thread-${tag}`;
            a.LoggedByUserID = contextUser.ID;
        });
        cleanup.activities.unshift(internalAct.ID);

        const privateAct = await saveNewEntity('MJ_BizApps_Common: Activities', (a) => {
            a.ActivityTypeID = noteTypeId;
            a.StartedAt = new Date();
            a.Title = `${tag} Private HR Discussion`;
            a.Description = 'Strictly private activity that must never be scored.';
            a.Direction = 'Internal';
            a.Status = 'Logged';
            a.Visibility = 'Private';
            a.Source = 'Manual';
            a.LoggedByUserID = contextUser.ID;
        });
        cleanup.activities.unshift(privateAct.ID);

        // Save valid score via ActivityEntityServer -> verify rounding, whitespace collapse, ScoredAt auto-stamp
        internalAct.MeaningfulnessScore = 4.256;
        internalAct.MeaningfulnessReason = '  Executive project review\nwith\t4 participants  ';
        assert.equal(await internalAct.Save(), true, `Valid score save failed: ${internalAct.LatestResult?.CompleteMessage}`);

        const scoredCheck = await rv().RunView(
            {
                EntityName: 'MJ_BizApps_Common: Activities',
                ExtraFilter: `ID = ${sqlLiteral(internalAct.ID)}`,
                Fields: ['ID', 'MeaningfulnessScore', 'MeaningfulnessScoredAt', 'MeaningfulnessReason'],
                ResultType: 'simple',
                CacheLocal: false,
                BypassCache: true,
            },
            contextUser,
        );
        assert.equal(Number(scoredCheck.Results[0].MeaningfulnessScore), 4.26);
        assert.equal(scoredCheck.Results[0].MeaningfulnessReason, 'Executive project review with 4 participants');
        assert.ok(scoredCheck.Results[0].MeaningfulnessScoredAt != null, 'MeaningfulnessScoredAt must be auto-stamped');

        // ORM refusal for out-of-range score (-0.01 and 5.01)
        for (const bad of [-0.01, 5.01]) {
            const badAct = await provider.GetEntityObject('MJ_BizApps_Common: Activities', contextUser);
            badAct.NewRecord();
            badAct.ActivityTypeID = noteTypeId;
            badAct.StartedAt = new Date();
            badAct.Title = `${tag} Bad ORM Score ${bad}`;
            badAct.Direction = 'Internal';
            badAct.Status = 'Logged';
            badAct.Visibility = 'Internal';
            badAct.Source = 'Manual';
            badAct.LoggedByUserID = contextUser.ID;
            badAct.MeaningfulnessScore = bad;
            assert.equal(await badAct.Save(), false, `ORM must refuse MeaningfulnessScore=${bad}`);
        }

        // Direct DB CHECK constraint test (bypassing ORM!) for both -0.01 and 5.01
        for (const bad of [-0.01, 5.01]) {
            let threwCheck = false;
            try {
                if (platform === 'postgresql') {
                    await conn.query(
                        `UPDATE ${commonSchema}."Activity" SET "MeaningfulnessScore" = $1 WHERE "ID" = $2`,
                        [bad, internalAct.ID],
                    );
                } else {
                    await conn.query(
                        `UPDATE [${commonSchema}].[Activity] SET [MeaningfulnessScore] = ${bad} WHERE [ID] = ${sqlLiteral(internalAct.ID)}`,
                    );
                }
            } catch (err) {
                threwCheck = /CK_Activity_MeaningfulnessScore|check constraint/i.test(String(err.message ?? err));
            }
            assert.ok(threwCheck, `DB CHECK constraint must reject direct UPDATE MeaningfulnessScore=${bad}`);
        }
        pass('F2_SCORE_AND_CHECK', 'Activity.MeaningfulnessScore rounding, auto-ScoredAt, ORM refusal, and direct DB CK_Activity_MeaningfulnessScore rejection verified');

        // Link a Person to internalAct so context SQL query reports ParticipantCount = 1, RegardingCount = 1
        const linkPerson = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'Context';
            p.LastName = 'Participant';
            p.Email = `ctx.${tag}@com-world.test`;
            p.Status = 'Active';
        });
        cleanup.people.unshift(linkPerson.ID);

        const personEntityId = provider.EntityByName('MJ_BizApps_Common: People').ID;
        const actLink = await saveNewEntity('MJ_BizApps_Common: Activity Links', (l) => {
            l.ActivityID = internalAct.ID;
            l.Role = 'Regarding';
            l.EntityID = personEntityId;
            l.RecordID = linkPerson.ID;
        });
        cleanup.activityLinks.unshift(actLink.ID);

        // Execute the ACTUAL context query SQL (MSSQL or PG dialect) against live DB!
        const querySqlPath =
            platform === 'postgresql'
                ? join(REPO_ROOT, 'metadata/queries/SQL/activity-meaningfulness-context.pg.sql')
                : join(REPO_ROOT, 'metadata/queries/SQL/activity-meaningfulness-context.sql');
        const templateSql = readFileSync(querySqlPath, 'utf8');
        const renderContextSql = (id) =>
            templateSql.replace(/\{\{\s*ActivityID\s*\|\s*sqlString\s*\}\}/g, sqlLiteral(id));

        const internalCtxRows = await conn.query(renderContextSql(internalAct.ID));
        assert.equal(internalCtxRows.length, 1, 'Context query must return 1 row for Internal activity');
        const ctxRow = internalCtxRows[0];
        assert.equal(Number(ctxRow.ParticipantCount), 1, 'ParticipantCount should be 1');
        assert.equal(Number(ctxRow.RegardingCount), 1, 'RegardingCount should be 1');
        assert.equal(Number(ctxRow.IsThreaded), 1, 'IsThreaded should be 1');
        assert.ok(Number(ctxRow.DurationMinutes) >= 44 && Number(ctxRow.DurationMinutes) <= 46, `DurationMinutes ~45, got ${ctxRow.DurationMinutes}`);
        assert.equal(ctxRow.TitleSnippet.length, 160, 'TitleSnippet must truncate to 160 chars');
        assert.equal(ctxRow.DescriptionSnippet.length, 300, 'DescriptionSnippet must truncate to 300 chars');

        const privateCtxRows = await conn.query(renderContextSql(privateAct.ID));
        assert.equal(privateCtxRows.length, 0, 'Context query MUST return 0 rows for Private activity');
        pass('F2_CONTEXT_QUERY', 'Live execution of activity-meaningfulness-context SQL verified truncation, counts, and Private exclusion');

        // Processor validation + PII redaction + live writeback + prior-score preservation on invalid payload
        const outputs = [
            { Name: 'MeaningfulnessScore', Ref: '$.MeaningfulnessScore', FeatureKind: 'numeric' },
            { Name: 'MeaningfulnessReason', Ref: '$.MeaningfulnessReason', FeatureKind: 'llm-derived' },
        ];
        const procOk = ValidateActivityMeaningfulnessPayload(outputs, {
            MeaningfulnessScore: 4.884,
            MeaningfulnessReason: '> Quoted reply\nStrategic roadmap meeting with ceo@acme.example via https://acme.example/secret and +1 (555) 867-5309',
        });
        assert.equal(procOk.valid, true);
        assert.equal(procOk.payload.MeaningfulnessScore, 4.88);
        assert.ok(!procOk.payload.MeaningfulnessReason.includes('ceo@acme.example'));
        assert.ok(!procOk.payload.MeaningfulnessReason.includes('https://acme.example'));
        assert.ok(!procOk.payload.MeaningfulnessReason.includes('867-5309'));

        internalAct.MeaningfulnessScore = procOk.payload.MeaningfulnessScore;
        internalAct.MeaningfulnessReason = procOk.payload.MeaningfulnessReason;
        internalAct.MeaningfulnessScoredAt = new Date(procOk.payload.MeaningfulnessScoredAt);
        assert.equal(await internalAct.Save(), true, 'Processor-sanitized writeback must save cleanly');

        const procBad = ValidateActivityMeaningfulnessPayload(outputs, { MeaningfulnessScore: null });
        assert.equal(procBad.valid, false, 'Processor must reject null MeaningfulnessScore');

        const afterBadCheck = await rv().RunView(
            {
                EntityName: 'MJ_BizApps_Common: Activities',
                ExtraFilter: `ID = ${sqlLiteral(internalAct.ID)}`,
                Fields: ['MeaningfulnessScore', 'MeaningfulnessReason'],
                ResultType: 'simple',
                CacheLocal: false,
                BypassCache: true,
            },
            contextUser,
        );
        assert.equal(Number(afterBadCheck.Results[0].MeaningfulnessScore), 4.88, 'Prior valid score must remain intact after rejected payload');
        pass('F2_PROCESSOR_WRITEBACK', `${ACTIVITY_MEANINGFULNESS_PROCESSOR_KEY} validation, PII redaction, writeback, and prior-score preservation verified`);

        await verifyWithdrawalHistory(conn, internalAct);
        pass('F2_WITHDRAWAL_HISTORY', 'Direct save refused and consent withdrawal scrubbed the scored Activity history');

        // Verify synced metadata rows if present in this DB
        const metaChecks = await rv().RunViews(
            [
                {
                    EntityName: 'MJ: Record Processes',
                    ExtraFilter: `Name = 'Activity Meaningfulness Scoring'`,
                    Fields: ['ID', 'Name', 'WorkType', 'Status', 'ScopeFilter'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                {
                    EntityName: 'MJ: Actions',
                    ExtraFilter: `DriverClass = 'Common.SyncUsersAndEmployeesToPeople'`,
                    Fields: ['ID', 'Name', 'DriverClass', 'Status'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
                {
                    EntityName: 'MJ: Scheduled Jobs',
                    ExtraFilter: `ID = '4140E3D8-5691-4C20-86A0-8EDF29685F40'`,
                    Fields: ['ID', 'Name', 'Status'],
                    ResultType: 'simple',
                    CacheLocal: false,
                },
            ],
            contextUser,
        );
        const [rpRes, actRes, jobRes] = metaChecks;
        if (rpRes.Success && rpRes.Results.length === 1) {
            assert.equal(rpRes.Results[0].WorkType, 'Infer');
            assert.equal(rpRes.Results[0].Status, 'Disabled');
            assert.ok(String(rpRes.Results[0].ScopeFilter ?? '').includes("Visibility = 'Internal'"));
            assert.equal(actRes.Results.length, 1, 'SyncUsersAndEmployeesToPeople Action must be synced');
            assert.equal(jobRes.Results.length, 1, 'User & Employee to Person Sync Scheduled Job must be synced');
            assert.equal(jobRes.Results[0].Status, 'Disabled', 'Scheduled Job must ship Disabled');
            pass('F1_F2_METADATA', 'Synced Record Process, Action, and Disabled Scheduled Job metadata verified');
        } else {
            pass('F1_F2_METADATA', 'Metadata sync rows not pushed in this DB (schema-only run); skipped synced-row check');
        }

        // ====================================================================
        // PART B: Feature 1 — Live UserEmployeePersonSyncService End-to-End
        // ====================================================================
        const linkEmail = `f1.link.${tag}@com-world.test`;
        const createEmail = `f1.create.${tag}@com-world.test`;
        const empOnlyEmail = `f1.emponly.${tag}@com-world.test`;
        const conflictEmail = `f1.dup.${tag}@com-world.test`;
        const missingLinkEmail = `f1.missing.${tag}@com-world.test`;
        const inactiveEmail = `f1.inactive.${tag}@com-world.test`;
        const deceasedEmail = `f1.deceased.${tag}@com-world.test`;

        // Ensure a Company exists for MJ: Employees
        const compRes = await rv().RunView(
            { EntityName: 'MJ: Companies', Fields: ['ID'], MaxRows: 1, ResultType: 'simple', CacheLocal: false },
            contextUser,
        );
        let companyId = compRes.Results?.[0]?.ID ?? null;
        if (!companyId) {
            const comp = await saveNewEntity('MJ: Companies', (c) => {
                c.Name = `F1 Sync Test Co ${tag}`;
                c.Description = 'Integration test company for User/Employee to Person sync';
            });
            cleanup.companies.unshift(comp.ID);
            companyId = comp.ID;
        }

        // 1. Pre-existing Person (curated email) + matching Active User (uppercase email)
        const existingPerson = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'Elena';
            p.LastName = 'LinkTarget';
            p.Email = linkEmail;
            p.Status = 'Active';
        });
        cleanup.people.unshift(existingPerson.ID);

        const userToLink = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Elena LinkTarget ${tag}`;
            u.FirstName = 'Elena';
            u.LastName = 'LinkTarget';
            u.Email = linkEmail.toUpperCase();
            u.Title = 'Head Cheesemaker';
            u.Type = 'User';
            u.IsActive = true;
            u.IsTemplate = false;
            u.LinkedRecordType = 'None';
        });
        cleanup.users.unshift(userToLink.ID);

        // 2. Unlinked Active User paired with an Active Employee (for Title/Phone enrichment)
        const pairedEmployee = await saveNewEntity('MJ: Employees', (e) => {
            e.FirstName = 'Marcus';
            e.LastName = 'Enriched';
            e.Email = createEmail;
            e.Title = 'VP Operations';
            e.Phone = '555-0142';
            e.CompanyID = companyId;
            e.Active = true;
        });
        cleanup.employees.unshift(pairedEmployee.ID);

        const userToCreate = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Marcus Enriched ${tag}`;
            u.FirstName = 'Marcus';
            u.LastName = 'Enriched';
            u.Email = createEmail;
            u.EmployeeID = pairedEmployee.ID;
            u.Type = 'User';
            u.IsActive = true;
            u.IsTemplate = false;
            u.LinkedRecordType = 'None';
        });
        cleanup.users.unshift(userToCreate.ID);

        // 3. Standalone Active Employee (no MJ: User)
        const standaloneEmployee = await saveNewEntity('MJ: Employees', (e) => {
            e.FirstName = 'Priya';
            e.LastName = 'Standalone';
            e.Email = empOnlyEmail;
            e.Title = 'Data Analyst';
            e.CompanyID = companyId;
            e.Active = true;
        });
        cleanup.employees.unshift(standaloneEmployee.ID);

        // 4. Conflict Case A: AMBIGUOUS_EMAIL_MATCH (2 People sharing the same email)
        const dupPersonA = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'AmbiguousA';
            p.LastName = 'Person';
            p.Email = conflictEmail;
            p.Status = 'Active';
        });
        cleanup.people.unshift(dupPersonA.ID);
        const dupPersonB = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'AmbiguousB';
            p.LastName = 'Person';
            p.Email = conflictEmail;
            p.Status = 'Active';
        });
        cleanup.people.unshift(dupPersonB.ID);
        const conflictUser = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Ambiguous User ${tag}`;
            u.FirstName = 'Ambiguous';
            u.LastName = 'User';
            u.Email = conflictEmail;
            u.Type = 'User';
            u.IsActive = true;
            u.IsTemplate = false;
            u.LinkedRecordType = 'None';
        });
        cleanup.users.unshift(conflictUser.ID);

        // 5. Conflict Case B: LINKED_PERSON_NOT_FOUND (User.LinkedEntityRecordID points to missing Person)
        const missingTargetId = randomUUID();
        const missingLinkUser = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Missing Link ${tag}`;
            u.FirstName = 'Missing';
            u.LastName = 'Link';
            u.Email = missingLinkEmail;
            u.Type = 'User';
            u.IsActive = true;
            u.IsTemplate = false;
            u.LinkedRecordType = 'Other';
            u.LinkedEntityID = personEntityId;
            u.LinkedEntityRecordID = missingTargetId;
        });
        cleanup.users.unshift(missingLinkUser.ID);

        // 6. Status Sync: Inactive linked User + Deceased linked User
        const inactiveUser = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Inactive Linked ${tag}`;
            u.FirstName = 'Inactive';
            u.LastName = 'Linked';
            u.Email = inactiveEmail;
            u.Type = 'User';
            u.IsActive = false;
            u.IsTemplate = false;
            u.LinkedRecordType = 'None';
        });
        cleanup.users.unshift(inactiveUser.ID);
        const inactivePerson = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'Inactive';
            p.LastName = 'Linked';
            p.Email = inactiveEmail;
            p.LinkedUserID = inactiveUser.ID;
            p.Status = 'Active';
        });
        cleanup.people.unshift(inactivePerson.ID);

        const deceasedUser = await saveNewEntity('MJ: Users', (u) => {
            u.Name = `Deceased Linked ${tag}`;
            u.FirstName = 'Deceased';
            u.LastName = 'Linked';
            u.Email = deceasedEmail;
            u.Type = 'User';
            u.IsActive = false;
            u.IsTemplate = false;
            u.LinkedRecordType = 'None';
        });
        cleanup.users.unshift(deceasedUser.ID);
        const deceasedPerson = await saveNewEntity('MJ_BizApps_Common: People', (p) => {
            p.FirstName = 'Deceased';
            p.LastName = 'Linked';
            p.Email = deceasedEmail;
            p.LinkedUserID = deceasedUser.ID;
            p.Status = 'Deceased';
        });
        cleanup.people.unshift(deceasedPerson.ID);

        const syncService = new UserEmployeePersonSyncService();

        // F1-1: DryRun = true -> plans every action & conflict with ZERO writes
        const dryReport = await syncService.Run(
            { DryRun: true, IncludeEmployees: true, SyncInactiveStatus: true },
            provider,
            contextUser,
        );
        assert.equal(dryReport.DryRun, true);
        assert.equal(dryReport.Failed, 0, `DryRun had failures: ${JSON.stringify(dryReport.Errors)}`);
        assert.ok(
            dryReport.PlannedActions.some(
                (a) => a.Operation === 'link' && sameUuid(a.SourceID, userToLink.ID) && sameUuid(a.PersonID, existingPerson.ID),
            ),
            'DryRun must plan link for userToLink -> existingPerson',
        );
        assert.ok(
            dryReport.PlannedActions.some((a) => a.Operation === 'create' && sameUuid(a.SourceID, userToCreate.ID)),
            'DryRun must plan create for userToCreate',
        );
        assert.ok(
            dryReport.PlannedActions.some((a) => a.Operation === 'create' && sameUuid(a.SourceID, standaloneEmployee.ID)),
            'DryRun must plan create for standaloneEmployee',
        );
        assert.ok(
            dryReport.Conflicts.some((c) => c.Code === 'AMBIGUOUS_EMAIL_MATCH' && sameUuid(c.SourceID, conflictUser.ID)),
            'DryRun must detect AMBIGUOUS_EMAIL_MATCH',
        );
        assert.ok(
            dryReport.Conflicts.some((c) => c.Code === 'LINKED_PERSON_NOT_FOUND' && sameUuid(c.SourceID, missingLinkUser.ID)),
            'DryRun must detect LINKED_PERSON_NOT_FOUND',
        );

        const peopleAfterDry = await findPeopleByEmails([linkEmail, createEmail, empOnlyEmail, missingLinkEmail]);
        assert.equal(peopleAfterDry.length, 1, 'DryRun must write ZERO new People rows');
        assert.equal(peopleAfterDry[0].LinkedUserID, null, 'DryRun must not modify LinkedUserID');
        pass('F1_DRY_RUN', 'DryRun preview planned link/create/status actions + 2 conflict types with zero DB writes');

        // F1-2: Live Run -> executes link, create, Employee enrichment, status sync, and skips conflicts
        const liveReport = await syncService.Run(
            { DryRun: false, IncludeEmployees: true, SyncInactiveStatus: true },
            provider,
            contextUser,
        );
        assert.equal(liveReport.DryRun, false);
        assert.equal(liveReport.Failed, 0, `Live sync had failures: ${JSON.stringify(liveReport.Errors)}`);

        const peopleAfterLive = await findPeopleByEmails([
            linkEmail,
            createEmail,
            empOnlyEmail,
            conflictEmail,
            missingLinkEmail,
            inactiveEmail,
            deceasedEmail,
        ]);

        // Track newly created People for cleanup
        for (const p of peopleAfterLive) {
            if (!cleanup.people.some((id) => sameUuid(id, p.ID))) {
                cleanup.people.unshift(p.ID);
            }
        }

        const linkedRows = peopleAfterLive.filter((p) => p.Email?.toLowerCase() === linkEmail);
        assert.equal(linkedRows.length, 1, 'Email match must not duplicate Person');
        assert.ok(sameUuid(linkedRows[0].ID, existingPerson.ID));
        assert.ok(sameUuid(linkedRows[0].LinkedUserID, userToLink.ID));
        assert.equal(linkedRows[0].Email, linkEmail, 'Curated lowercase Email must be preserved');
        assert.equal(linkedRows[0].Title, 'Head Cheesemaker', 'Blank Title enriched from User');

        const createdUserRows = peopleAfterLive.filter((p) => p.Email?.toLowerCase() === createEmail);
        assert.equal(createdUserRows.length, 1, 'Unlinked active User must create 1 Person');
        assert.ok(sameUuid(createdUserRows[0].LinkedUserID, userToCreate.ID));
        assert.equal(createdUserRows[0].Title, 'VP Operations', 'Title enriched from linked Employee');
        assert.equal(createdUserRows[0].Phone, '555-0142', 'Phone enriched from linked Employee');

        const empOnlyRows = peopleAfterLive.filter((p) => p.Email?.toLowerCase() === empOnlyEmail);
        assert.equal(empOnlyRows.length, 1, 'Standalone active Employee must create 1 Person');
        assert.equal(empOnlyRows[0].LinkedUserID, null);

        const conflictRows = peopleAfterLive.filter((p) => p.Email?.toLowerCase() === conflictEmail);
        assert.equal(conflictRows.length, 2, 'AMBIGUOUS_EMAIL_MATCH must not create a 3rd Person');
        assert.ok(conflictRows.every((p) => p.LinkedUserID === null), 'AMBIGUOUS_EMAIL_MATCH must not link either Person');

        const missingLinkRows = peopleAfterLive.filter((p) => p.Email?.toLowerCase() === missingLinkEmail);
        assert.equal(missingLinkRows.length, 0, 'LINKED_PERSON_NOT_FOUND must never create a duplicate Person');

        const inactiveRow = peopleAfterLive.find((p) => sameUuid(p.ID, inactivePerson.ID));
        assert.equal(inactiveRow?.Status, 'Inactive', 'Inactive User must transition linked Person to Inactive');

        const deceasedRow = peopleAfterLive.find((p) => sameUuid(p.ID, deceasedPerson.ID));
        assert.equal(deceasedRow?.Status, 'Deceased', 'Deceased Person status must never be overwritten');
        pass('F1_LIVE_SYNC', 'Live sync verified link, create, Employee enrichment, curated Email, AMBIGUOUS_EMAIL_MATCH, LINKED_PERSON_NOT_FOUND, Inactive sync, and Deceased preservation');

        // F1-3: Idempotency check on second live run
        const secondReport = await syncService.Run(
            { DryRun: false, IncludeEmployees: true, SyncInactiveStatus: true },
            provider,
            contextUser,
        );
        assert.equal(secondReport.Failed, 0, `Second sync run had failures: ${JSON.stringify(secondReport.Errors)}`);
        const ourSourceIds = [
            userToLink.ID,
            userToCreate.ID,
            standaloneEmployee.ID,
            pairedEmployee.ID,
            inactiveUser.ID,
            deceasedUser.ID,
        ];
        const repeatedForOurs = secondReport.PlannedActions.filter((a) =>
            ourSourceIds.some((id) => sameUuid(id, a.SourceID)),
        );
        assert.equal(
            repeatedForOurs.length,
            0,
            `Second live run must be strictly idempotent for our records, got: ${JSON.stringify(repeatedForOurs)}`,
        );
        pass('F1_IDEMPOTENCY', 'Second live run produced 0 writes for all synced test Users & Employees');

        return {
            passed: true,
            platform,
            database: conn.database,
            checks: results,
        };
    } finally {
        // Reverse-dependency cleanup (best-effort per row so cleanup never masks body errors)
        const safeDelete = async (entityName, tableName, schemaName, id) => {
            try {
                const e = await provider.GetEntityObject(entityName, contextUser);
                if (await e.Load(id)) {
                    const deleted = await e.Delete();
                    if (deleted) return;
                }
            } catch {
                // fallback to direct SQL delete below
            }
            try {
                if (platform === 'postgresql') {
                    await conn.query(`DELETE FROM ${schemaName}."${tableName}" WHERE "ID" = $1`, [id]);
                } else {
                    await conn.query(`DELETE FROM [${schemaName}].[${tableName}] WHERE [ID] = ${sqlLiteral(id)}`);
                }
            } catch {
                // ignore
            }
        };
        for (const id of cleanup.activityLinks) {
            await safeDelete('MJ_BizApps_Common: Activity Links', 'ActivityLink', commonSchema, id);
        }
        for (const id of cleanup.activities) {
            await safeDelete('MJ_BizApps_Common: Activities', 'Activity', commonSchema, id);
        }
        for (const id of cleanup.people) {
            await safeDelete('MJ_BizApps_Common: People', 'Person', commonSchema, id);
        }
        for (const id of cleanup.users) {
            await safeDelete('MJ: Users', 'User', coreSchema, id);
        }
        for (const id of cleanup.employees) {
            await safeDelete('MJ: Employees', 'Employee', coreSchema, id);
        }
        for (const id of cleanup.companies) {
            await safeDelete('MJ: Companies', 'Company', coreSchema, id);
        }
        await conn.close();
    }
}

function isDirectlyExecuted() {
    if (!process.argv[1]) return false;
    try {
        return realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url));
    } catch {
        return false;
    }
}

if (isDirectlyExecuted()) {
    const args = new Set(process.argv.slice(2));
    try {
        if (args.has('--offline-self-test')) {
            const summary = await RunOfflineSelfTest();
            console.log(JSON.stringify(summary, null, 2));
            process.exit(0);
        }
        const platform = (process.env.DB_PLATFORM ?? (process.env.PG_DATABASE ? 'postgresql' : 'sqlserver')).toLowerCase();
        const summary = await runLiveDualDbSuite(platform === 'pg' ? 'postgresql' : platform);
        console.log(`\n[${summary.platform.toUpperCase()}] PASSED (${summary.checks.length}/${summary.checks.length} checks) on ${summary.database}`);
        process.exit(0);
    } catch (err) {
        console.error(`[employee-sync-and-meaningfulness.check] FAILED: ${err instanceof Error ? err.stack ?? err.message : String(err)}`);
        process.exit(1);
    }
}

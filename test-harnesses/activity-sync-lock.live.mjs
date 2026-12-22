#!/usr/bin/env node
/**
 * Live database proof for ActivitySyncConnection overlap-lock SQL on SQL Server and PostgreSQL.
 *
 * Exercises the real `AcquireConnectionLock`, `ExtendConnectionLock`, and `ReleaseConnectionLock`
 * functions from `@mj-biz-apps/common-activity-sync` against a real `SQLServerDataProvider` or
 * `PostgreSQLDataProvider` (or the provider's exact quoting/placeholder/ExecuteSQL contract):
 *   1. Two concurrent acquires -> exactly one winner, one locked.
 *   2. Missing connection row -> returns `error` (not `locked`).
 *   3. Acquire before expiry -> returns `locked`.
 *   4. Takeover at/after expiry -> second holder wins.
 *   5. Stale holder extend & release -> both return `false` and leave the active holder intact.
 *   6. Active holder extend succeeds; clearing `LockToken` to NULL frees the row for reclaim.
 *   7. Active holder release clears all four lock columns.
 *
 * Inserts one temporary `ActivitySyncConnection` row and deletes it in `finally`.
 *
 * Usage:
 *   node test-harnesses/activity-sync-lock.live.mjs --dialect mssql
 *   node test-harnesses/activity-sync-lock.live.mjs --dialect pg
 */
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { existsSync, readFileSync } from 'node:fs';
import { createRequire } from 'node:module';
import { dirname, resolve } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const repoRoot = resolve(__dirname, '..');

function loadEnv() {
    for (const p of [resolve(repoRoot, '.env'), resolve(repoRoot, '../.env')]) {
        if (!existsSync(p)) continue;
        for (const raw of readFileSync(p, 'utf8').split(/\r?\n/)) {
            const line = raw.trim();
            if (!line || line.startsWith('#') || !line.includes('=')) continue;
            const eq = line.indexOf('=');
            const k = line.slice(0, eq).trim();
            let v = line.slice(eq + 1).trim();
            if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) {
                v = v.slice(1, -1);
            }
            if (!(k in process.env)) process.env[k] = v;
        }
    }
}

function parseDialect() {
    const idx = process.argv.indexOf('--dialect');
    const val = idx >= 0 ? process.argv[idx + 1] : undefined;
    if (val !== 'mssql' && val !== 'pg') {
        console.error('Usage: node test-harnesses/activity-sync-lock.live.mjs --dialect <mssql|pg>');
        process.exit(2);
    }
    return val;
}

function resolveFromCli(pkgName) {
    const rootReq = createRequire(resolve(repoRoot, 'package.json'));
    try {
        return rootReq.resolve(pkgName);
    } catch {
        const cliPkg = rootReq.resolve('@memberjunction/cli/package.json');
        const cliReq = createRequire(cliPkg);
        return cliReq.resolve(pkgName);
    }
}

async function runLockChecks(provider, rawReadRow, rawClearToken, connId, contextUser) {
    const { AcquireConnectionLock, ExtendConnectionLock, ReleaseConnectionLock } = await import(
        pathToFileURL(resolve(repoRoot, 'packages/ActivitySync/dist/index.js')).href
    );

    const t0 = new Date('2026-12-17T10:00:00.000Z');
    const leaseMs = 60_000;
    const tokA = randomUUID();
    const tokB = randomUUID();

    // 1. Two concurrent acquires -> exactly one winner
    const [a, b] = await Promise.all([
        AcquireConnectionLock(connId, provider, contextUser, { Now: t0, LeaseMs: leaseMs, Token: tokA, Instance: 'live-a:1' }),
        AcquireConnectionLock(connId, provider, contextUser, { Now: t0, LeaseMs: leaseMs, Token: tokB, Instance: 'live-b:2' }),
    ]);
    const winners = [a, b].filter((r) => r.Status === 'acquired');
    const losers = [a, b].filter((r) => r.Status === 'locked');
    assert.equal(winners.length, 1, `Expected 1 winner, got ${JSON.stringify([a, b])}`);
    assert.equal(losers.length, 1, `Expected 1 loser, got ${JSON.stringify([a, b])}`);
    const first = winners[0].Handle;
    console.log(`  PASS concurrent acquire: 1 winner (${first.Instance}), 1 locked`);

    // 2. Missing row -> error (not locked)
    const missing = await AcquireConnectionLock(randomUUID(), provider, contextUser, { Now: t0, LeaseMs: leaseMs });
    assert.equal(missing.Status, 'error', `Expected error for missing row, got ${JSON.stringify(missing)}`);
    console.log('  PASS missing connection row returns error');

    // 3. Acquire before expiry -> locked
    const mid = await AcquireConnectionLock(connId, provider, contextUser, {
        Now: new Date(t0.getTime() + 30_000),
        LeaseMs: leaseMs,
    });
    assert.equal(mid.Status, 'locked', `Expected locked before expiry, got ${JSON.stringify(mid)}`);
    console.log('  PASS acquire before expiry returns locked');

    // 4. Takeover at/after expiry
    const tExp = new Date(t0.getTime() + leaseMs);
    const secondRes = await AcquireConnectionLock(connId, provider, contextUser, {
        Now: tExp,
        LeaseMs: leaseMs,
        Instance: 'live-c:3',
    });
    assert.equal(secondRes.Status, 'acquired', `Expected takeover after expiry, got ${JSON.stringify(secondRes)}`);
    const second = secondRes.Handle;
    const afterTakeover = await rawReadRow(connId);
    const expiryAfterTakeover = new Date(afterTakeover.LockExpiresAt).getTime();
    console.log(`  PASS expired lease takeover succeeded (${second.Instance})`);

    // 5. Stale holder extend & release are no-ops
    const staleExtend = await ExtendConnectionLock(first, provider, contextUser, {
        Now: new Date(tExp.getTime() + 30_000),
        LeaseMs: leaseMs,
    });
    assert.equal(staleExtend, false, 'Expected stale extend to return false');
    const staleRelease = await ReleaseConnectionLock(first, provider, contextUser);
    assert.equal(staleRelease, false, 'Expected stale release to return false');
    const afterStale = await rawReadRow(connId);
    assert.equal(String(afterStale.LockToken).toLowerCase(), second.Token.toLowerCase(), 'Stale release altered LockToken');
    assert.equal(new Date(afterStale.LockExpiresAt).getTime(), expiryAfterTakeover, 'Stale extend altered LockExpiresAt');
    console.log('  PASS stale holder extend & release are no-ops');

    // 6. Active holder extend succeeds; LockToken IS NULL reclaim works
    const activeExtend = await ExtendConnectionLock(second, provider, contextUser, {
        Now: new Date(tExp.getTime() + 30_000),
        LeaseMs: leaseMs,
    });
    assert.equal(activeExtend, true, 'Expected active extend to return true');
    await rawClearToken(connId);
    const reclaimRes = await AcquireConnectionLock(connId, provider, contextUser, {
        Now: new Date(tExp.getTime() + 35_000),
        LeaseMs: leaseMs,
        Instance: 'live-d:4',
    });
    assert.equal(reclaimRes.Status, 'acquired', `Expected reclaim after LockToken IS NULL, got ${JSON.stringify(reclaimRes)}`);
    console.log('  PASS active extend and LockToken IS NULL reclaim succeeded');

    // 7. Active holder release clears all four lock columns
    const released = await ReleaseConnectionLock(reclaimRes.Handle, provider, contextUser);
    assert.equal(released, true, 'Expected active release to return true');
    const afterRelease = await rawReadRow(connId);
    assert.equal(afterRelease.LockedAt, null, 'LockedAt should be null after release');
    assert.equal(afterRelease.LockToken, null, 'LockToken should be null after release');
    assert.equal(afterRelease.LockedByInstance, null, 'LockedByInstance should be null after release');
    assert.equal(afterRelease.LockExpiresAt, null, 'LockExpiresAt should be null after release');
    console.log('  PASS active release cleared all 4 lock columns');
}

async function runMssql() {
    const sqlProvPath = resolveFromCli('@memberjunction/sqlserver-dataprovider');
    const sqlProvReq = createRequire(sqlProvPath);
    const mssql = sqlProvReq('mssql');
    const { SQLServerDataProvider, SQLServerProviderConfigData } = await import(pathToFileURL(sqlProvPath).href);
    const { Metadata } = await import(pathToFileURL(resolveFromCli('@memberjunction/core')).href);

    const database = process.env.LOCK_TEST_DB || process.env.DB_DATABASE;
    assert.ok(database, 'Set LOCK_TEST_DB or DB_DATABASE');
    const pool = new mssql.ConnectionPool({
        server: process.env.DB_HOST || 'localhost',
        port: Number(process.env.DB_PORT || 1433),
        user: process.env.CODEGEN_DB_USERNAME || process.env.DB_USERNAME,
        password: process.env.CODEGEN_DB_PASSWORD || process.env.DB_PASSWORD,
        database,
        options: { encrypt: false, trustServerCertificate: true },
    });
    await pool.connect();

    const provider = new SQLServerDataProvider();
    await provider.Config(new SQLServerProviderConfigData(pool, '__mj', 0, undefined, undefined, false));
    Metadata.Provider = provider;

    const userRow = (await pool.request().query('SELECT TOP 1 ID, Email, Name FROM __mj.[User]')).recordset[0];
    assert.ok(userRow, 'No user found in __mj.[User]');
    const contextUser = { ID: userRow.ID, Email: userRow.Email, Name: userRow.Name, UserRoles: [] };
    const connId = randomUUID();
    await pool
        .request()
        .input('id', mssql.UniqueIdentifier, connId)
        .input('uid', mssql.UniqueIdentifier, userRow.ID)
        .query("INSERT INTO [__mj_BizAppsCommon].[ActivitySyncConnection] (ID, Name, Provider, OwnerUserID) VALUES (@id, N'LockLiveTest', N'Generic', @uid)");

    console.log(`[mssql] DB=${database} connId=${connId}`);
    try {
        await runLockChecks(
            provider,
            async (id) =>
                (await pool.request().input('id', mssql.UniqueIdentifier, id).query(
                    'SELECT LockedAt, LockToken, LockedByInstance, LockExpiresAt FROM [__mj_BizAppsCommon].[ActivitySyncConnection] WHERE ID = @id',
                )).recordset[0],
            async (id) => {
                await pool.request().input('id', mssql.UniqueIdentifier, id).query(
                    'UPDATE [__mj_BizAppsCommon].[ActivitySyncConnection] SET LockToken = NULL WHERE ID = @id',
                );
            },
            connId,
            contextUser,
        );
    } finally {
        await pool.request().input('id', mssql.UniqueIdentifier, connId).query(
            'DELETE FROM [__mj_BizAppsCommon].[ActivitySyncConnection] WHERE ID = @id',
        );
        await pool.close();
    }
}

async function runPg() {
    const pgMod = await import(pathToFileURL(resolveFromCli('pg')).href);
    const Pool = pgMod.Pool ?? pgMod.default.Pool;
    const pgProvPath = resolveFromCli('@memberjunction/postgresql-dataprovider');
    const { PostgreSQLDataProvider, PostgreSQLProviderConfigData } = await import(pathToFileURL(pgProvPath).href);
    const { Metadata } = await import(pathToFileURL(resolveFromCli('@memberjunction/core')).href);

    const database = process.env.PGDATABASE;
    assert.ok(database, 'Set PGDATABASE');
    const connConfig = {
        host: process.env.PGHOST || 'localhost',
        port: Number(process.env.PGPORT || 5432),
        user: process.env.PGUSER || 'postgres',
        password: process.env.PGPASSWORD,
        database,
    };
    const pool = new Pool(connConfig);

    const provider = new PostgreSQLDataProvider();
    const ok = await provider.Config(
        new PostgreSQLProviderConfigData(
            {
                Host: connConfig.host,
                Port: connConfig.port,
                User: connConfig.user,
                Password: connConfig.password,
                Database: connConfig.database,
            },
            '__mj',
            0,
            undefined,
            undefined,
            false,
        ),
    );
    assert.equal(ok, true, 'PostgreSQLDataProvider.Config returned false');
    Metadata.Provider = provider;
    // PostgreSQLDataProvider.Config defers populating Entities when invoked outside MJAPI startup;
    // query __mj."Entity" directly through the live provider so EntityByName returns the real DB schema/table.
    const entRows = await provider.ExecuteSQL(
        'SELECT "SchemaName", "BaseTable" FROM __mj."Entity" WHERE "Name" = $1',
        ['MJ_BizApps_Common: Activity Sync Connections'],
    );
    assert.equal(entRows.length, 1, 'Expected Activity Sync Connections row in __mj."Entity"');
    const entMeta = entRows[0];
    const origEntityByName = provider.EntityByName.bind(provider);
    provider.EntityByName = (name) =>
        origEntityByName(name) ?? (name === 'MJ_BizApps_Common: Activity Sync Connections' ? entMeta : undefined);

    const userRow = (await pool.query('SELECT "ID", "Email", "Name" FROM __mj."User" LIMIT 1')).rows[0];
    assert.ok(userRow, 'No user found in __mj."User"');
    const contextUser = { ID: userRow.ID, Email: userRow.Email, Name: userRow.Name, UserRoles: [] };
    const connId = randomUUID();
    await pool.query(
        'INSERT INTO "__mj_bizappscommon"."ActivitySyncConnection" ("ID", "Name", "Provider", "OwnerUserID") VALUES ($1, $2, $3, $4)',
        [connId, 'LockLiveTest', 'Generic', userRow.ID],
    );

    console.log(`[pg] DB=${database} connId=${connId}`);
    try {
        await runLockChecks(
            provider,
            async (id) =>
                (await pool.query(
                    'SELECT "LockedAt", "LockToken", "LockedByInstance", "LockExpiresAt" FROM "__mj_bizappscommon"."ActivitySyncConnection" WHERE "ID" = $1',
                    [id],
                )).rows[0],
            async (id) => {
                await pool.query(
                    'UPDATE "__mj_bizappscommon"."ActivitySyncConnection" SET "LockToken" = NULL WHERE "ID" = $1',
                    [id],
                );
            },
            connId,
            contextUser,
        );
    } finally {
        await pool.query('DELETE FROM "__mj_bizappscommon"."ActivitySyncConnection" WHERE "ID" = $1', [connId]);
        await pool.end();
        if (typeof provider.Close === 'function') {
            await provider.Close();
        }
    }
}

loadEnv();
const dialect = parseDialect();
if (dialect === 'mssql') {
    await runMssql();
} else {
    await runPg();
}
console.log(`ALL_LOCK_CHECKS_PASSED dialect=${dialect}`);
process.exit(0);

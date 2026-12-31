/**
 * Process-local keyed mutex + database transactional locking helpers for serializing concurrent
 * writes, enrichments, historical backfills, and consent withdrawals targeting the same Activity ID
 * or calendar `ICalUID`.
 *
 * Across separate server processes:
 * - `AcquireICalUIDTransactionLock(...)` acquires a transaction-scoped database lock keyed by the
 *   canonical `ICalUID` (`pg_advisory_xact_lock` on PostgreSQL, `sp_getapplock` on SQL Server)
 *   before rechecking duplicates inside `ActivityWriter`, preventing ±60s clock-skew cross-process
 *   duplicate inserts even when exact `StartedAt` values differ.
 * - `AcquireActivityRowLock(...)` acquires a database row lock (`WITH (UPDLOCK, HOLDLOCK)` on
 *   SQL Server, `FOR UPDATE` on PostgreSQL) inside an open transaction and verifies the target row
 *   was locked so enrichment, historical backfill, and withdrawal never interleave across workers.
 * - `UQ_Activity_ICalUID_StartedAt` and `UQ_Activity_External` enforce insert uniqueness.
 *
 * @module @mj-biz-apps/common-activity-sync
 */
import { createHash } from 'node:crypto';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { ResolveActivitySyncLimits } from './limits.config.js';
import { RequireUUID } from './sql.js';

const activeChains = new Map<string, Promise<unknown>>();

export async function WithActivityKeyLock<T>(key: string, task: () => Promise<T>): Promise<T> {
    const normalized = key.trim().toLowerCase();
    const prior = activeChains.get(normalized) ?? Promise.resolve();
    const run = prior.then(task, task);
    const cleanup = (): void => {
        if (activeChains.get(normalized) === tracked) {
            activeChains.delete(normalized);
        }
    };
    const tracked = run.then(cleanup, cleanup);
    activeChains.set(normalized, tracked);
    return run;
}

interface TransactionalSqlProvider {
    ExecuteSQL?: <T = Record<string, unknown>>(
        query: string,
        params?: unknown[],
        options?: { isMutation?: boolean; description?: string },
        contextUser?: UserInfo,
    ) => Promise<T[]>;
    QuoteSchemaAndView?: (schema: string, obj: string) => string;
    QuoteIdentifier?: (identifier: string) => string;
    BuildParameterPlaceholder?: (index: number) => string;
    PlatformKey?: string;
}

function isPostgresSqlProvider(sqlProvider: TransactionalSqlProvider, firstParam: string): boolean {
    return sqlProvider.PlatformKey?.toLowerCase() === 'postgresql' || firstParam.startsWith('$');
}

function requireSqlExecutor(
    provider: IMetadataProvider,
    operationName: string,
): TransactionalSqlProvider | null {
    const execCandidate: unknown = Reflect.get(provider, 'ExecuteSQL');
    const platformCandidate: unknown = Reflect.get(provider, 'PlatformKey');
    if (typeof execCandidate === 'function') {
        const quoteSchemaCandidate: unknown = Reflect.get(provider, 'QuoteSchemaAndView');
        const quoteIdCandidate: unknown = Reflect.get(provider, 'QuoteIdentifier');
        const paramCandidate: unknown = Reflect.get(provider, 'BuildParameterPlaceholder');
        return {
            ExecuteSQL: execCandidate.bind(provider),
            QuoteSchemaAndView: typeof quoteSchemaCandidate === 'function' ? quoteSchemaCandidate.bind(provider) : undefined,
            QuoteIdentifier: typeof quoteIdCandidate === 'function' ? quoteIdCandidate.bind(provider) : undefined,
            BuildParameterPlaceholder: typeof paramCandidate === 'function' ? paramCandidate.bind(provider) : undefined,
            PlatformKey: typeof platformCandidate === 'string' ? platformCandidate : undefined,
        };
    }
    if (typeof platformCandidate === 'string' && platformCandidate.length > 0) {
        throw new Error(
            `${operationName}: database provider '${platformCandidate}' does not expose ExecuteSQL for transactional locking.`,
        );
    }
    // In-memory unit-test stub with neither ExecuteSQL nor PlatformKey.
    return null;
}

/**
 * Acquire a verified database row-level lock on `[Activity]` inside an already-open transaction so
 * concurrent workers running withdrawal, enrichment, or historical backfill serialize cleanly at
 * the database layer.
 *
 * Returns `true` when the target row was locked (or on an in-memory stub without SQL execution),
 * and `false` if the row does not exist or could not be locked.
 */
export async function AcquireActivityRowLock(
    provider: IMetadataProvider,
    activityID: string,
    contextUser: UserInfo,
): Promise<boolean> {
    const sqlProvider = requireSqlExecutor(provider, 'AcquireActivityRowLock');
    if (!sqlProvider) return true;

    const id = RequireUUID(activityID, 'ActivityID');
    const entity = provider.EntityByName?.(ACTIVITY_SYNC_ENTITIES.Activities);
    const schema = entity?.SchemaName || '__mj_BizAppsCommon';
    const table = entity?.BaseTable || 'Activity';

    const quoteObj =
        typeof sqlProvider.QuoteSchemaAndView === 'function'
            ? sqlProvider.QuoteSchemaAndView(schema, table)
            : `[${schema}].[${table}]`;
    const quoteId =
        typeof sqlProvider.QuoteIdentifier === 'function'
            ? sqlProvider.QuoteIdentifier('ID')
            : '[ID]';
    const param =
        typeof sqlProvider.BuildParameterPlaceholder === 'function'
            ? sqlProvider.BuildParameterPlaceholder(0)
            : '@p0';

    const isPostgres = isPostgresSqlProvider(sqlProvider, param);
    const query = isPostgres
        ? `SELECT ${quoteId} FROM ${quoteObj} WHERE ${quoteId} = ${param} FOR UPDATE`
        : `SELECT ${quoteId} FROM ${quoteObj} WITH (UPDLOCK, HOLDLOCK) WHERE ${quoteId} = ${param}`;

    const rows = await sqlProvider.ExecuteSQL!(
        query,
        [id],
        {
            isMutation: false,
            description: 'Activity.RowLock',
        },
        contextUser,
    );
    return Array.isArray(rows) && rows.length > 0;
}

/**
 * Acquire a transaction-scoped database lock keyed by the canonical `ICalUID` inside an already-open
 * transaction so concurrent writers across separate processes serialize before checking for ±60s
 * duplicate occurrences and inserting.
 */
export async function AcquireICalUIDTransactionLock(
    provider: IMetadataProvider,
    keyedICalUID: string,
    contextUser: UserInfo,
): Promise<void> {
    const sqlProvider = requireSqlExecutor(provider, 'AcquireICalUIDTransactionLock');
    if (!sqlProvider) return;

    const digest = createHash('sha256').update(keyedICalUID.toLowerCase(), 'utf8').digest('hex');
    const resource = `mj:ical:${digest}`; // 72 chars (always <= SQL Server sp_getapplock 255-char limit)

    const p0 =
        typeof sqlProvider.BuildParameterPlaceholder === 'function'
            ? sqlProvider.BuildParameterPlaceholder(0)
            : '@p0';
    const p1 =
        typeof sqlProvider.BuildParameterPlaceholder === 'function'
            ? sqlProvider.BuildParameterPlaceholder(1)
            : '@p1';
    const isPostgres = isPostgresSqlProvider(sqlProvider, p0);

    if (isPostgres) {
        const rows = await sqlProvider.ExecuteSQL!(
            `SELECT pg_advisory_xact_lock(hashtextextended(${p0}, 0)) AS locked`,
            [resource],
            {
                isMutation: false,
                description: 'Activity.ICalUIDTransactionLock',
            },
            contextUser,
        );
        if (!Array.isArray(rows) || rows.length === 0) {
            throw new Error('AcquireICalUIDTransactionLock: PostgreSQL advisory lock returned no confirmation row.');
        }
        return;
    }

    const timeoutMs = ResolveActivitySyncLimits().Tuning.ConnectionLockHeartbeatMs;
    const rows = await sqlProvider.ExecuteSQL!<{ LockResult?: number | string }>(
        `DECLARE @rc INT; EXEC @rc = sp_getapplock @Resource = ${p0}, @LockMode = 'Exclusive', @LockOwner = 'Transaction', @LockTimeout = ${p1}; SELECT @rc AS LockResult;`,
        [resource, timeoutMs],
        {
            isMutation: false,
            description: 'Activity.ICalUIDTransactionLock',
        },
        contextUser,
    );
    const code = Number(rows?.[0]?.LockResult);
    if (!Array.isArray(rows) || rows.length === 0 || Number.isNaN(code) || code < 0) {
        throw new Error(
            `AcquireICalUIDTransactionLock: SQL Server sp_getapplock failed (result=${String(rows?.[0]?.LockResult ?? 'none')}).`,
        );
    }
}

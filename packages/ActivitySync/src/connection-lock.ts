/**
 * Per-connection overlap lock for `ActivitySyncConnection`.
 *
 * Mirrors MJ core's `ScheduledJobEngine` (`tryAcquireLock`, lease extension /
 * heartbeat, `releaseLockIfTokenMatches`) using dialect-neutral conditional SQL
 * via `DatabaseProviderBase` (`ExecuteSQL`, `QuoteSchemaAndView`,
 * `QuoteIdentifier`, `BuildParameterPlaceholder`).
 *
 * Note on clocks: `LockedAt` and `LockExpiresAt` are stamped from the app host's
 * clock. With a 20-minute default lease (`ConnectionLockLeaseMs`), a few seconds
 * of clock skew between replicas is harmless.
 *
 * Note on ORM saves while locked: `ActivitySyncEngine` updates the locked
 * `ActivitySyncConnection` row through MJ's ORM (`stampConnectionHealth`,
 * `stampSurfaceWatermark`, `stampConsentSweep`, `stampCalendarBackfill`). That is
 * safe because MJ `BaseEntity` `DeltaUpdates` is enabled by default, so untouched
 * `LockedAt`/`LockToken`/`LockedByInstance`/`LockExpiresAt` columns are never
 * overwritten by those saves.
 */
import { randomUUID } from 'node:crypto';
import { hostname } from 'node:os';
import { LogError, type DatabaseProviderBase, type IMetadataProvider, type UserInfo } from '@memberjunction/core';
import { UUIDsEqual } from '@memberjunction/global';
import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { DEFAULT_ACTIVITY_SYNC_LIMITS, ResolveActivitySyncLimits } from './limits.config.js';
import { RequireUUID } from './sql.js';

/** Default overlap lock lease duration (ms), sourced from `limits.config.ts` (20 min). */
export const CONNECTION_LOCK_LEASE_MS = DEFAULT_ACTIVITY_SYNC_LIMITS.Tuning.ConnectionLockLeaseMs;

const MAX_INSTANCE_LENGTH = 255;

export interface ConnectionLockHandle {
    ConnectionID: string;
    Token: string;
    Instance: string;
    ExpiresAt: Date;
    LastRenewedAt: Date;
}

export type AcquireLockResult =
    | { Status: 'acquired'; Handle: ConnectionLockHandle }
    | { Status: 'locked' }
    | { Status: 'error'; Issue: string };

export interface LockOptions {
    Now?: Date;
    LeaseMs?: number;
    Token?: string;
    Instance?: string;
}

export interface LockSqlProvider {
    ExecuteSQL<T = Record<string, unknown>>(
        sql: string,
        params?: unknown[],
        options?: { isMutation?: boolean; description?: string },
        contextUser?: UserInfo,
    ): Promise<T[]>;
    QuoteSchemaAndView(schemaName: string, objectName: string): string;
    QuoteIdentifier(identifier: string): string;
    BuildParameterPlaceholder(index: number): string;
}

export function HasLockSqlSupport(provider: IMetadataProvider): provider is IMetadataProvider & LockSqlProvider {
    const candidate = provider as Partial<DatabaseProviderBase>;
    return (
        typeof candidate.ExecuteSQL === 'function' &&
        typeof candidate.QuoteSchemaAndView === 'function' &&
        typeof candidate.QuoteIdentifier === 'function' &&
        typeof candidate.BuildParameterPlaceholder === 'function'
    );
}

function defaultInstanceIdentifier(): string {
    return `${hostname()}:${process.pid}`.slice(0, MAX_INSTANCE_LENGTH);
}

function resolveTableRef(provider: IMetadataProvider & LockSqlProvider): { tableRef: string } | { error: string } {
    const entity = typeof provider.EntityByName === 'function'
        ? provider.EntityByName(ACTIVITY_SYNC_ENTITIES.Connections)
        : undefined;
    if (!entity?.SchemaName || !entity?.BaseTable) {
        return {
            error: `Entity metadata for '${ACTIVITY_SYNC_ENTITIES.Connections}' is unavailable; cannot resolve schema/table for overlap lock.`,
        };
    }
    return { tableRef: provider.QuoteSchemaAndView(entity.SchemaName, entity.BaseTable) };
}

function readTokenFromRow(row: Record<string, unknown> | undefined): string | null {
    if (!row) return null;
    const raw = row['LockToken'] ?? row['locktoken'];
    return typeof raw === 'string' && raw.length > 0 ? raw : null;
}

/** Returns true when at least `heartbeatMs` have elapsed since `handle.LastRenewedAt`. */
export function ShouldRenewConnectionLock(
    handle: ConnectionLockHandle,
    now: Date = new Date(),
    heartbeatMs: number = ResolveActivitySyncLimits().Tuning.ConnectionLockHeartbeatMs,
): boolean {
    return now.getTime() - handle.LastRenewedAt.getTime() >= heartbeatMs;
}

/**
 * Atomically acquires the overlap lock on an `ActivitySyncConnection` if no lock
 * is held (`LockToken IS NULL` or `LockExpiresAt IS NULL`) or the existing lease
 * has expired (`LockExpiresAt <= now`), then verifies the stored `LockToken`
 * matches this caller's token. Returns `error` on missing row, missing metadata,
 * missing `ExecuteSQL`, or any SQL error.
 */
export async function AcquireConnectionLock(
    connectionID: string,
    provider: IMetadataProvider,
    contextUser: UserInfo,
    options?: LockOptions,
): Promise<AcquireLockResult> {
    if (!HasLockSqlSupport(provider)) {
        return {
            Status: 'error',
            Issue: 'ActivitySyncConnection overlap lock requires a database provider supporting ExecuteSQL.',
        };
    }
    const resolved = resolveTableRef(provider);
    if ('error' in resolved) {
        return { Status: 'error', Issue: resolved.error };
    }
    const safeId = RequireUUID(connectionID, 'ActivitySyncConnectionID');
    const now = options?.Now ?? new Date();
    const leaseMs = options?.LeaseMs ?? ResolveActivitySyncLimits().Tuning.ConnectionLockLeaseMs;
    const token = options?.Token ?? randomUUID();
    const instance = (options?.Instance ?? defaultInstanceIdentifier()).slice(0, MAX_INSTANCE_LENGTH);
    const expiresAt = new Date(now.getTime() + leaseMs);

    const col = (name: string) => provider.QuoteIdentifier(name);
    const p = (idx: number) => provider.BuildParameterPlaceholder(idx);

    const updateSql =
        `UPDATE ${resolved.tableRef} ` +
        `SET ${col('LockedAt')} = ${p(0)}, ${col('LockToken')} = ${p(1)}, ` +
        `${col('LockedByInstance')} = ${p(2)}, ${col('LockExpiresAt')} = ${p(3)} ` +
        `WHERE ${col('ID')} = ${p(4)} AND (${col('LockToken')} IS NULL OR ${col('LockExpiresAt')} IS NULL OR ${col('LockExpiresAt')} <= ${p(5)})`;

    const verifySql =
        `SELECT ${col('LockToken')} FROM ${resolved.tableRef} WHERE ${col('ID')} = ${p(0)}`;

    try {
        await provider.ExecuteSQL(
            updateSql,
            [now, token, instance, expiresAt, safeId, now],
            { isMutation: true, description: 'ActivitySyncConnection.AcquireLock' },
            contextUser,
        );
        const rows = await provider.ExecuteSQL<Record<string, unknown>>(
            verifySql,
            [safeId],
            { isMutation: false, description: 'ActivitySyncConnection.VerifyLock' },
            contextUser,
        );
        if (!rows || rows.length === 0) {
            return {
                Status: 'error',
                Issue: `ActivitySyncConnection '${safeId}' not found while verifying overlap lock.`,
            };
        }
        const holderToken = readTokenFromRow(rows[0]);
        if (holderToken && UUIDsEqual(holderToken, token)) {
            return {
                Status: 'acquired',
                Handle: {
                    ConnectionID: safeId,
                    Token: token,
                    Instance: instance,
                    ExpiresAt: expiresAt,
                    LastRenewedAt: now,
                },
            };
        }
        return { Status: 'locked' };
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        LogError(`ActivitySyncConnection.AcquireLock failed for ${safeId}: ${msg}`);
        return { Status: 'error', Issue: `Failed to acquire overlap lock for connection ${safeId}: ${msg}` };
    }
}

/**
 * Extends the lease on an active lock conditional on `LockToken` still matching.
 * Returns `false` if the lock was lost/reclaimed, metadata is missing, or on SQL
 * error (caller must stop immediately without further writes or position stamps).
 */
export async function ExtendConnectionLock(
    handle: ConnectionLockHandle,
    provider: IMetadataProvider,
    contextUser: UserInfo,
    options?: Pick<LockOptions, 'Now' | 'LeaseMs'>,
): Promise<boolean> {
    if (!HasLockSqlSupport(provider)) {
        return false;
    }
    const resolved = resolveTableRef(provider);
    if ('error' in resolved) {
        LogError(resolved.error);
        return false;
    }
    const now = options?.Now ?? new Date();
    const leaseMs = options?.LeaseMs ?? ResolveActivitySyncLimits().Tuning.ConnectionLockLeaseMs;
    const newExpiresAt = new Date(now.getTime() + leaseMs);

    const col = (name: string) => provider.QuoteIdentifier(name);
    const p = (idx: number) => provider.BuildParameterPlaceholder(idx);

    const updateSql =
        `UPDATE ${resolved.tableRef} SET ${col('LockExpiresAt')} = ${p(0)} ` +
        `WHERE ${col('ID')} = ${p(1)} AND ${col('LockToken')} = ${p(2)}`;

    const verifySql =
        `SELECT ${col('LockToken')} FROM ${resolved.tableRef} WHERE ${col('ID')} = ${p(0)}`;

    try {
        await provider.ExecuteSQL(
            updateSql,
            [newExpiresAt, handle.ConnectionID, handle.Token],
            { isMutation: true, description: 'ActivitySyncConnection.ExtendLock' },
            contextUser,
        );
        const rows = await provider.ExecuteSQL<Record<string, unknown>>(
            verifySql,
            [handle.ConnectionID],
            { isMutation: false, description: 'ActivitySyncConnection.VerifyExtendedLock' },
            contextUser,
        );
        if (!rows || rows.length === 0) {
            return false;
        }
        const holderToken = readTokenFromRow(rows[0]);
        if (holderToken && UUIDsEqual(holderToken, handle.Token)) {
            handle.ExpiresAt = newExpiresAt;
            handle.LastRenewedAt = now;
            return true;
        }
        return false;
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        LogError(`ActivitySyncConnection.ExtendLock failed for ${handle.ConnectionID}: ${msg}`);
        return false;
    }
}

/**
 * Releases the overlap lock conditional on `LockToken` still matching.
 * Verifies after the UPDATE and logs a token mismatch via `LogError` if another
 * holder owns the lock. Safe in `finally` — never throws.
 */
export async function ReleaseConnectionLock(
    handle: ConnectionLockHandle,
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<boolean> {
    if (!HasLockSqlSupport(provider)) {
        return false;
    }
    const resolved = resolveTableRef(provider);
    if ('error' in resolved) {
        LogError(resolved.error);
        return false;
    }
    const col = (name: string) => provider.QuoteIdentifier(name);
    const p = (idx: number) => provider.BuildParameterPlaceholder(idx);

    const updateSql =
        `UPDATE ${resolved.tableRef} ` +
        `SET ${col('LockedAt')} = NULL, ${col('LockToken')} = NULL, ` +
        `${col('LockedByInstance')} = NULL, ${col('LockExpiresAt')} = NULL ` +
        `WHERE ${col('ID')} = ${p(0)} AND ${col('LockToken')} = ${p(1)}`;

    const verifySql =
        `SELECT ${col('LockToken')} FROM ${resolved.tableRef} WHERE ${col('ID')} = ${p(0)}`;

    try {
        await provider.ExecuteSQL(
            updateSql,
            [handle.ConnectionID, handle.Token],
            { isMutation: true, description: 'ActivitySyncConnection.ReleaseLock' },
            contextUser,
        );
        const rows = await provider.ExecuteSQL<Record<string, unknown>>(
            verifySql,
            [handle.ConnectionID],
            { isMutation: false, description: 'ActivitySyncConnection.VerifyReleasedLock' },
            contextUser,
        );
        const remaining = readTokenFromRow(rows?.[0]);
        if (remaining !== null && !UUIDsEqual(remaining, handle.Token)) {
            LogError(
                `ActivitySyncConnection.ReleaseLock token mismatch for ${handle.ConnectionID}: ` +
                    'lock was reclaimed by another holder; leaving the current lock intact.',
            );
            return false;
        }
        return remaining === null;
    } catch (err) {
        const msg = err instanceof Error ? err.message : String(err);
        LogError(`ActivitySyncConnection.ReleaseLock failed for ${handle.ConnectionID}: ${msg}`);
        return false;
    }
}

import type { LockSqlProvider } from '../connection-lock.js';

export interface InMemoryLockRow {
    LockedAt: Date | null;
    LockToken: string | null;
    LockedByInstance: string | null;
    LockExpiresAt: Date | null;
}

export interface InMemoryLockState {
    Rows: Map<string, InMemoryLockRow>;
    Calls: Array<{ sql: string; params: unknown[]; description?: string }>;
    /** If set, the next ExecuteSQL call whose description contains this substring throws. */
    FailOnDescription?: string;
    /** If set, transforms returned LockToken casing (e.g. toUpperCase for SQL Server simulation). */
    TokenCase?: 'upper' | 'lower';
    /** Optional set of lowercase connection IDs that do not exist in the table (verify returns []). */
    MissingIds?: Set<string>;
    /** If true, omit EntityByName so tests can exercise missing entity metadata fail-closed handling. */
    OmitEntityMetadata?: boolean;
    /** Optional hook invoked right before ExecuteSQL executes. */
    BeforeExecute?: (description: string | undefined, params: unknown[]) => void;
}

export type InMemoryLockSqlProvider = LockSqlProvider & {
    EntityByName?: (name: string) => { SchemaName: string; BaseTable: string } | undefined;
};

export function createInMemoryLockProvider(initial?: InMemoryLockState): {
    sql: InMemoryLockSqlProvider;
    state: InMemoryLockState;
} {
    const state: InMemoryLockState = initial ?? { Rows: new Map(), Calls: [] };

    const getRow = (id: string): InMemoryLockRow => {
        const key = id.toLowerCase();
        let row = state.Rows.get(key);
        if (!row) {
            row = { LockedAt: null, LockToken: null, LockedByInstance: null, LockExpiresAt: null };
            state.Rows.set(key, row);
        }
        return row;
    };

    const sql: InMemoryLockSqlProvider = {
        ...(state.OmitEntityMetadata
            ? {}
            : {
                  EntityByName: (name: string) =>
                      name === 'MJ_BizApps_Common: Activity Sync Connections'
                          ? { SchemaName: '__mj_BizAppsCommon', BaseTable: 'ActivitySyncConnection' }
                          : undefined,
              }),
        QuoteSchemaAndView: (schema, obj) => `[${schema}].[${obj}]`,
        QuoteIdentifier: (id) => `[${id}]`,
        BuildParameterPlaceholder: (idx) => `@p${idx}`,
        ExecuteSQL: async <T = Record<string, unknown>>(
            query: string,
            params: unknown[] = [],
            options?: { isMutation?: boolean; description?: string },
        ): Promise<T[]> => {
            const desc = options?.description;
            state.Calls.push({ sql: query, params: [...params], description: desc });
            state.BeforeExecute?.(desc, params);
            if (state.FailOnDescription && desc?.includes(state.FailOnDescription)) {
                throw new Error(`Simulated SQL failure in ${desc}`);
            }

            if (desc === 'Activity.RowLock') {
                const [id] = params as [string];
                if (state.MissingIds?.has(id.toLowerCase())) {
                    return [];
                }
                return [{ ID: id } as unknown as T];
            }

            if (desc === 'Activity.ICalUIDTransactionLock') {
                return [{ LockResult: 0, locked: '' } as unknown as T];
            }

            if (desc === 'ActivitySyncConnection.AcquireLock') {
                const [now, token, instance, expiresAt, id, checkNow] = params as [Date, string, string, Date, string, Date];
                if (state.MissingIds?.has(id.toLowerCase())) {
                    return [];
                }
                const row = getRow(id);
                if (
                    row.LockToken === null ||
                    row.LockExpiresAt === null ||
                    row.LockExpiresAt.getTime() <= checkNow.getTime()
                ) {
                    row.LockedAt = now;
                    row.LockToken = token;
                    row.LockedByInstance = instance;
                    row.LockExpiresAt = expiresAt;
                }
                return [];
            }

            if (
                desc === 'ActivitySyncConnection.VerifyLock' ||
                desc === 'ActivitySyncConnection.VerifyExtendedLock' ||
                desc === 'ActivitySyncConnection.VerifyReleasedLock'
            ) {
                const [id] = params as [string];
                if (state.MissingIds?.has(id.toLowerCase())) {
                    return [];
                }
                const row = getRow(id);
                const tok = row.LockToken
                    ? (state.TokenCase === 'upper' ? row.LockToken.toUpperCase() : row.LockToken)
                    : null;
                return [{ LockToken: tok } as unknown as T];
            }

            if (desc === 'ActivitySyncConnection.ExtendLock') {
                const [newExpiresAt, id, token] = params as [Date, string, string];
                if (state.MissingIds?.has(id.toLowerCase())) {
                    return [];
                }
                const row = getRow(id);
                if (row.LockToken && row.LockToken.toLowerCase() === token.toLowerCase()) {
                    row.LockExpiresAt = newExpiresAt;
                }
                return [];
            }

            if (desc === 'ActivitySyncConnection.ReleaseLock') {
                const [id, token] = params as [string, string];
                if (state.MissingIds?.has(id.toLowerCase())) {
                    return [];
                }
                const row = getRow(id);
                if (row.LockToken && row.LockToken.toLowerCase() === token.toLowerCase()) {
                    row.LockedAt = null;
                    row.LockToken = null;
                    row.LockedByInstance = null;
                    row.LockExpiresAt = null;
                }
                return [];
            }

            return [];
        },
    };

    return { sql, state };
}

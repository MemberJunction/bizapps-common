/**
 * Shared provider-capability and transaction-isolation helpers for BizApps Common.
 *
 * `IsDatabaseProvider` is duck-typed rather than `instanceof`: two installed copies of
 * `@memberjunction/core` would make a real server provider fail an `instanceof DatabaseProviderBase`
 * check.
 *
 * `IsInAmbientTransaction` inspects the public `TransactionScopeCacheKey` getter exposed by
 * `DatabaseProviderBase` (non-null only when the calling async scope already owns an active
 * transaction on that provider).
 *
 * `WithIsolatedConsentWriteProvider` ensures consent transactions never open a new transaction on
 * the process-global `Metadata.Provider` (which would capture concurrent callers' queries):
 * - Non-database providers (client / GraphQL / unit-test stubs) run directly.
 * - Distinct per-request or caller-isolated database providers run directly.
 * - If the caller already holds an active ambient transaction on `Metadata.Provider`
 *   (`IsInAmbientTransaction(requestedProvider)`), joins that transaction directly so a second
 *   connection cannot deadlock against the caller's own locks.
 * - Otherwise, acquires an independent instance via `CreateIndependentInstance()` and releases it
 *   in `finally` (logging any release error without masking a committed write).
 */
import {
    LogError,
    Metadata,
    type DatabaseProviderBase,
    type IEntityDataProvider,
    type IMetadataProvider,
} from '@memberjunction/core';

/**
 * True when the provider can open an entity transaction — i.e. it is a server-side database
 * provider. Duck-typed rather than `instanceof` for cross-copy safety.
 */
export function IsDatabaseProvider(
    provider: IMetadataProvider | IEntityDataProvider | null | undefined,
): provider is DatabaseProviderBase {
    return (
        !!provider &&
        typeof provider === 'object' &&
        'BeginEntityTransaction' in provider &&
        typeof (provider as { BeginEntityTransaction?: unknown }).BeginEntityTransaction === 'function'
    );
}

/**
 * True when the calling async scope is already inside an active transaction on `provider`.
 * Reads `DatabaseProviderBase.TransactionScopeCacheKey`, which is public and returns `null`
 * outside an active transaction.
 */
export function IsInAmbientTransaction(
    provider: IMetadataProvider | IEntityDataProvider | null | undefined,
): boolean {
    if (!provider || typeof provider !== 'object') {
        return false;
    }
    const key: unknown = Reflect.get(provider, 'TransactionScopeCacheKey');
    return typeof key === 'string' && key.length > 0;
}

/**
 * Runs `task` on a provider that is safe for transactional consent writes.
 */
export async function WithIsolatedConsentWriteProvider<T>(
    requestedProvider: IMetadataProvider,
    task: (writeProvider: IMetadataProvider) => Promise<T>,
): Promise<T> {
    if (!IsDatabaseProvider(requestedProvider)) {
        return task(requestedProvider);
    }
    if (requestedProvider !== Metadata.Provider || IsInAmbientTransaction(requestedProvider)) {
        return task(requestedProvider);
    }
    const createFn = (requestedProvider as Partial<DatabaseProviderBase>).CreateIndependentInstance;
    if (typeof createFn !== 'function') {
        throw new Error(
            'WithIsolatedConsentWriteProvider: Metadata.Provider is process-global and does not expose CreateIndependentInstance(); refusing to open a transaction on the shared provider.',
        );
    }
    const isolated = await createFn.call(requestedProvider);
    if (!isolated || isolated === Metadata.Provider) {
        throw new Error(
            'WithIsolatedConsentWriteProvider: CreateIndependentInstance() did not return an isolated provider instance.',
        );
    }
    let taskSucceeded = false;
    try {
        const result = await task(isolated);
        taskSucceeded = true;
        return result;
    } finally {
        const releaseFn = (isolated as Partial<DatabaseProviderBase>).ReleaseIndependentInstance;
        if (typeof releaseFn === 'function') {
            try {
                await releaseFn.call(isolated);
            } catch (releaseErr) {
                const msg = releaseErr instanceof Error ? releaseErr.message : String(releaseErr);
                LogError(`WithIsolatedConsentWriteProvider: ReleaseIndependentInstance failed: ${msg}`);
                if (!taskSucceeded) {
                    // Preserve the original task error when task already threw.
                }
            }
        }
    }
}

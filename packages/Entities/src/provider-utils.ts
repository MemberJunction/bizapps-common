/**
 * Shared provider-capability and transaction-isolation helpers for BizApps Common.
 *
 * `IsDatabaseProvider` is duck-typed rather than `instanceof`: two installed copies of
 * `@memberjunction/core` would make a real server provider fail an `instanceof DatabaseProviderBase`
 * check.
 *
 * `WithIsolatedConsentWriteProvider` ensures consent transactions never open on the process-global
 * `Metadata.Provider` (which would capture concurrent callers' queries, #195): when given
 * `Metadata.Provider` and it is a database provider, it acquires an independent instance via
 * `CreateIndependentInstance()` and releases it in `finally`. Per-request providers created by
 * `MJServer` (`context.providers`) are already distinct from `Metadata.Provider` and run directly
 * without double-wrapping.
 */
import {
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
 * Runs `task` on an isolated provider that is safe for opening an entity transaction:
 * - If `requestedProvider` is NOT a database provider (e.g. browser/network provider or unit-test
 *   stub), runs `task(requestedProvider)` directly.
 * - If `requestedProvider` IS a database provider and is distinct from the process-global
 *   `Metadata.Provider` (e.g. an `MJServer` per-request provider or a caller-created independent
 *   instance), runs `task(requestedProvider)` directly.
 * - If `requestedProvider === Metadata.Provider`, acquires an independent instance via
 *   `CreateIndependentInstance()` and releases it in `finally` (never opening a transaction on
 *   shared `Metadata.Provider`; throws if `CreateIndependentInstance` is unavailable).
 */
export async function WithIsolatedConsentWriteProvider<T>(
    requestedProvider: IMetadataProvider,
    task: (writeProvider: IMetadataProvider) => Promise<T>,
): Promise<T> {
    if (!IsDatabaseProvider(requestedProvider)) {
        return task(requestedProvider);
    }
    if (requestedProvider !== Metadata.Provider) {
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
    try {
        return await task(isolated);
    } finally {
        const releaseFn = (isolated as Partial<DatabaseProviderBase>).ReleaseIndependentInstance;
        if (typeof releaseFn === 'function') {
            await releaseFn.call(isolated);
        }
    }
}

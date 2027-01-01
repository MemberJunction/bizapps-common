/**
 * Shared consent locking and reconciliation helpers used by both `ContactPreferenceEngine` and
 * `ContactMethodConsentEntityServer` so direct staff saves and engine/bridge writes enforce the
 * exact same invariants without duplicating logic:
 *
 * 1. **Parent row lock (`AcquireContactMethodRowLock`):** Acquires a database row lock on
 *    `ContactMethod` (`WITH (UPDLOCK, HOLDLOCK)` on SQL Server, `FOR UPDATE` on PostgreSQL) inside
 *    the open entity transaction so concurrent updates/cascades for the same contact method
 *    serialize cleanly across workers. Client / non-database providers (such as
 *    `GraphQLDataProvider`) skip locking cleanly.
 * 2. **Strictly-narrower wide opt-out cascade (`ReconcileWideOptOutCascade`):** On a wide
 *    `'Opted Out'` (`Purpose == null` and/or `RequestingOrganizationID == null`), loads every
 *    strictly narrower row whose status is not already `'Opted Out'` and its latest history in ONE
 *    batched query, moving each row whose latest history is not strictly newer than `At` to
 *    `'Opted Out'`.
 * 3. **Wider opt-out lookup for narrow non-opt-out writes (`FindWiderOptOutAtOrAfter`):** On a
 *    narrow non-`'Opted Out'` write (`Purpose != null` or `RequestingOrganizationID != null`) dated
 *    `at`, inspects ALL strictly wider rows on the same contact method — regardless of their
 *    current status — for any `'Opted Out'` history entry at or after `at` (`t2 >= at`), falling
 *    back to the row's own `__mj_UpdatedAt` when an `'Opted Out'` row has no history entries. This
 *    guarantees arrival order never changes the resulting narrow consent state.
 */
import {
    RunView,
    type IMetadataProvider,
    type IRunViewProvider,
    type UserInfo,
} from '@memberjunction/core';
import { EscapeSQLString, IsValidUUID } from '@memberjunction/global';
import type { mjBizAppsCommonContactMethodConsentHistoryEntity } from './generated/entity_subclasses';
import { ContactMethodConsentEntity, type ContactConsentSource } from './contact-method-consent-entity.js';
import { IsDatabaseProvider } from './provider-utils.js';

const CONTACT_METHODS_ENTITY = 'MJ_BizApps_Common: Contact Methods';
const CONSENTS_ENTITY = 'MJ_BizApps_Common: Contact Method Consents';
const CONSENT_HISTORIES_ENTITY = 'MJ_BizApps_Common: Contact Method Consent Histories';

/**
 * Re-entrancy guard attached to `ContactMethodConsentEntity` instances during reconciliation so
 * `ContactMethodConsentEntityServer.Save` does not recurse. Always cleared in `finally`.
 */
export const SKIP_CONSENT_RECONCILE = Symbol.for('mj.bizapps.common.skipConsentReconcile');

export function MarkSkipConsentReconcile(entity: ContactMethodConsentEntity): void {
    (entity as unknown as Record<symbol, boolean>)[SKIP_CONSENT_RECONCILE] = true;
}

export function ClearSkipConsentReconcile(entity: ContactMethodConsentEntity): void {
    delete (entity as unknown as Record<symbol, boolean>)[SKIP_CONSENT_RECONCILE];
}

export function ShouldSkipConsentReconcile(entity: ContactMethodConsentEntity): boolean {
    return Boolean((entity as unknown as Record<symbol, boolean>)[SKIP_CONSENT_RECONCILE]);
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
    // Client providers (such as GraphQLDataProvider, whose inherited ProviderBase.PlatformKey
    // defaults to 'sqlserver') and non-transactional unit-test stubs are not database providers
    // and do not acquire SQL row locks.
    if (!IsDatabaseProvider(provider)) {
        return null;
    }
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
    throw new Error(
        `${operationName}: database provider '${typeof platformCandidate === 'string' ? platformCandidate : 'unknown'}' does not expose ExecuteSQL for transactional locking.`,
    );
}

/**
 * Acquires a database row lock on `ContactMethod` inside an already-open transaction so concurrent
 * consent writes and cascades for the same contact method serialize cleanly across processes.
 *
 * Returns `true` when the row was locked (or on a non-database client provider / unit-test stub),
 * and `false` if the contact method row does not exist.
 */
export async function AcquireContactMethodRowLock(
    provider: IMetadataProvider,
    contactMethodID: string,
    contextUser?: UserInfo,
): Promise<boolean> {
    const sqlProvider = requireSqlExecutor(provider, 'AcquireContactMethodRowLock');
    if (!sqlProvider) return true;

    const trimmed = contactMethodID?.trim() ?? '';
    if (!IsValidUUID(trimmed)) {
        throw new Error(`AcquireContactMethodRowLock: invalid ContactMethodID '${contactMethodID}'.`);
    }

    const entity = provider.EntityByName?.(CONTACT_METHODS_ENTITY);
    const schema = entity?.SchemaName || '__mj_BizAppsCommon';
    const table = entity?.BaseTable || 'ContactMethod';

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
        [trimmed],
        {
            isMutation: false,
            description: 'ContactMethod.RowLock',
        },
        contextUser,
    );
    return Array.isArray(rows) && rows.length > 0;
}

type HistorySummaryRow = Pick<
    mjBizAppsCommonContactMethodConsentHistoryEntity,
    'ContactMethodConsentID' | 'ConsentStatusAt' | 'ConsentSource' | 'ConsentDetails' | 'RecordedByUserID' | 'NewConsentStatus'
>;

export interface LatestConsentHistorySummary {
    At: Date;
    Source: ContactConsentSource;
    Details: string | null;
    RecordedByUserID: string | null;
    NewConsentStatus?: string;
}

function parseHistoryDate(value: Date | string | null | undefined): Date | null {
    if (!value) return null;
    const d = value instanceof Date ? value : new Date(value);
    return Number.isNaN(d.getTime()) ? null : d;
}

/**
 * Loads the latest history entry for every consent ID in ONE batched `RunView` query
 * (`CacheLocal: false`). Returns a Map keyed by lowercased `ContactMethodConsentID`.
 */
export async function LoadLatestHistorySummariesByConsentID(
    provider: IMetadataProvider,
    consentIDs: ReadonlyArray<string>,
    contextUser?: UserInfo,
): Promise<Map<string, LatestConsentHistorySummary>> {
    const result = new Map<string, LatestConsentHistorySummary>();
    const uniqueIDs = Array.from(new Set(consentIDs.filter((id) => typeof id === 'string' && id.trim().length > 0)));
    if (uniqueIDs.length === 0) {
        return result;
    }

    const rv = new RunView(provider as unknown as IRunViewProvider);
    const idList = uniqueIDs.map((id) => `'${EscapeSQLString(id)}'`).join(',');
    const res = await rv.RunView<HistorySummaryRow>(
        {
            EntityName: CONSENT_HISTORIES_ENTITY,
            ExtraFilter: `ContactMethodConsentID IN (${idList})`,
            Fields: ['ContactMethodConsentID', 'ConsentStatusAt', 'ConsentSource', 'ConsentDetails', 'RecordedByUserID', 'NewConsentStatus'],
            OrderBy: 'ConsentStatusAt DESC',
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!res.Success) {
        throw new Error(`LoadLatestHistorySummariesByConsentID: failed reading consent histories: ${res.ErrorMessage}`);
    }

    for (const row of res.Results ?? []) {
        const key = row.ContactMethodConsentID.toLowerCase();
        const at = parseHistoryDate(row.ConsentStatusAt);
        if (!at) continue;
        const prev = result.get(key);
        if (!prev || at.getTime() > prev.At.getTime()) {
            result.set(key, {
                At: at,
                Source: row.ConsentSource,
                Details: row.ConsentDetails ?? null,
                RecordedByUserID: row.RecordedByUserID ?? null,
                NewConsentStatus: row.NewConsentStatus,
            });
        }
    }
    return result;
}

export interface WiderOptOutMatch {
    WiderConsentID: string;
    At: Date;
    Source: ContactConsentSource;
    Details: string | null;
    RecordedByUserID: string | null;
}

/** @deprecated Prefer {@link WiderOptOutMatch}. */
export type NewerWiderOptOutMatch = WiderOptOutMatch;

type WiderConsentRow = {
    ID: string;
    ConsentStatus: string;
    __mj_UpdatedAt?: Date | string | null;
};

/**
 * For a narrow non-`'Opted Out'` write (`purposeID != null || requestingOrganizationID != null`)
 * dated `at`, inspects ALL strictly wider rows on the same contact method (regardless of their
 * current status):
 * - `(purpose, org)` -> `(purpose, null)`, `(null, org)`, `(null, null)`
 * - `(purpose, null)` -> `(null, null)`
 * - `(null, org)` -> `(null, null)`
 *
 * Returns the newest strictly wider `'Opted Out'` **history entry** whose `ConsentStatusAt >= at`
 * (covering ties and wider rows that later moved back to `'Opted In'` / `'Not Specified'`). For
 * an `'Opted Out'` wider row with no `'Opted Out'` history entries, falls back to its own
 * `__mj_UpdatedAt` timestamp so a genuinely later opt-in still succeeds while earlier/tied writes
 * respect the opt-out. Returns `null` when no matching wider opt-out exists.
 */
export async function FindWiderOptOutAtOrAfter(
    provider: IMetadataProvider,
    contactMethodID: string,
    purposeID: string | null,
    requestingOrganizationID: string | null,
    at: Date,
    contextUser?: UserInfo,
): Promise<WiderOptOutMatch | null> {
    if (purposeID === null && requestingOrganizationID === null) {
        return null;
    }

    const clauses: string[] = ['(ConsentPurposeID IS NULL AND RequestingOrganizationID IS NULL)'];
    if (purposeID !== null && requestingOrganizationID !== null) {
        clauses.push(`(ConsentPurposeID='${EscapeSQLString(purposeID)}' AND RequestingOrganizationID IS NULL)`);
        clauses.push(`(ConsentPurposeID IS NULL AND RequestingOrganizationID='${EscapeSQLString(requestingOrganizationID)}')`);
    }

    const rv = new RunView(provider as unknown as IRunViewProvider);
    const widerRes = await rv.RunView<WiderConsentRow>(
        {
            EntityName: CONSENTS_ENTITY,
            ExtraFilter: `ContactMethodID='${EscapeSQLString(contactMethodID)}' AND (${clauses.join(' OR ')})`,
            Fields: ['ID', 'ConsentStatus', '__mj_UpdatedAt'],
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!widerRes.Success) {
        throw new Error(`FindWiderOptOutAtOrAfter: could not read wider consents: ${widerRes.ErrorMessage}`);
    }
    const widerRows = widerRes.Results ?? [];
    if (widerRows.length === 0) {
        return null;
    }

    const idList = widerRows.map((r) => `'${EscapeSQLString(r.ID)}'`).join(',');
    const histRes = await rv.RunView<HistorySummaryRow>(
        {
            EntityName: CONSENT_HISTORIES_ENTITY,
            ExtraFilter: `ContactMethodConsentID IN (${idList}) AND NewConsentStatus='Opted Out'`,
            Fields: ['ContactMethodConsentID', 'ConsentStatusAt', 'ConsentSource', 'ConsentDetails', 'RecordedByUserID', 'NewConsentStatus'],
            OrderBy: 'ConsentStatusAt DESC',
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!histRes.Success) {
        throw new Error(`FindWiderOptOutAtOrAfter: could not read wider consent histories: ${histRes.ErrorMessage}`);
    }

    const rowsWithOptOutHistory = new Set<string>();
    let newest: WiderOptOutMatch | null = null;

    for (const h of histRes.Results ?? []) {
        const cidKey = h.ContactMethodConsentID.toLowerCase();
        rowsWithOptOutHistory.add(cidKey);
        const histAt = parseHistoryDate(h.ConsentStatusAt);
        if (!histAt) continue;
        if (histAt.getTime() >= at.getTime()) {
            if (!newest || histAt.getTime() > newest.At.getTime()) {
                newest = {
                    WiderConsentID: h.ContactMethodConsentID,
                    At: histAt,
                    Source: h.ConsentSource,
                    Details: h.ConsentDetails ?? null,
                    RecordedByUserID: h.RecordedByUserID ?? null,
                };
            }
        }
    }

    // Undated Opted Out wider rows (no 'Opted Out' history entry): use the row's own __mj_UpdatedAt
    // as its effective timestamp so earlier/tied narrow opt-ins remain blocked while a genuinely
    // later narrow opt-in still succeeds.
    for (const row of widerRows) {
        if (row.ConsentStatus !== 'Opted Out') continue;
        if (rowsWithOptOutHistory.has(row.ID.toLowerCase())) continue;
        const updatedAt = parseHistoryDate(row.__mj_UpdatedAt);
        if (!updatedAt) continue;
        if (updatedAt.getTime() >= at.getTime()) {
            if (!newest || updatedAt.getTime() > newest.At.getTime()) {
                newest = {
                    WiderConsentID: row.ID,
                    At: updatedAt,
                    Source: 'Staff',
                    Details: null,
                    RecordedByUserID: null,
                };
            }
        }
    }

    return newest;
}

/** Alias retained for callers importing the previous helper name. */
export const FindNewerWiderOptOut = FindWiderOptOutAtOrAfter;

export interface ReconcileWideOptOutParams {
    ContactMethodID: string;
    PurposeID: string | null;
    RequestingOrganizationID: string | null;
    At: Date;
    Source: ContactConsentSource | null;
    Details: string | null;
    RecordedByUserID?: string | null;
    ContextUser?: UserInfo;
}

/**
 * Cascades a wide `'Opted Out'` (`PurposeID == null` and/or `RequestingOrganizationID == null`) to
 * every strictly narrower row on the same contact method whose status is not already `'Opted Out'`
 * and whose latest history timestamp is not strictly newer than `At`.
 *
 * Uses ONE batched history query across all narrower rows and wraps each cascaded save with
 * `SKIP_CONSENT_RECONCILE` (cleared in `finally`) so `ContactMethodConsentEntityServer.Save` does
 * not recurse. Throws if any cascaded save fails so an enclosing entity transaction rolls back
 * atomically.
 */
export async function ReconcileWideOptOutCascade(
    provider: IMetadataProvider,
    params: ReconcileWideOptOutParams,
): Promise<{ CascadedCount: number }> {
    const {
        ContactMethodID,
        PurposeID,
        RequestingOrganizationID,
        At,
        Source,
        Details,
        RecordedByUserID,
        ContextUser,
    } = params;

    if (PurposeID !== null && RequestingOrganizationID !== null) {
        return { CascadedCount: 0 };
    }

    let scopeClause: string;
    if (PurposeID === null && RequestingOrganizationID === null) {
        scopeClause = '(ConsentPurposeID IS NOT NULL OR RequestingOrganizationID IS NOT NULL)';
    } else if (PurposeID === null) {
        scopeClause = `ConsentPurposeID IS NOT NULL AND RequestingOrganizationID='${EscapeSQLString(RequestingOrganizationID!)}'`;
    } else {
        scopeClause = `ConsentPurposeID='${EscapeSQLString(PurposeID)}' AND RequestingOrganizationID IS NOT NULL`;
    }

    const rv = new RunView(provider as unknown as IRunViewProvider);
    const res = await rv.RunView<ContactMethodConsentEntity>(
        {
            EntityName: CONSENTS_ENTITY,
            ExtraFilter: `ContactMethodID='${EscapeSQLString(ContactMethodID)}' AND ConsentStatus <> 'Opted Out' AND ${scopeClause}`,
            ResultType: 'entity_object',
            CacheLocal: false,
        },
        ContextUser,
    );
    if (!res.Success) {
        throw new Error(`ReconcileWideOptOutCascade: could not read narrower consents: ${res.ErrorMessage}`);
    }
    const narrower = res.Results ?? [];
    if (narrower.length === 0) {
        return { CascadedCount: 0 };
    }

    // One batched history read across all narrower rows (no N+1 per-row History.Load()).
    const latestByConsent = await LoadLatestHistorySummariesByConsentID(
        provider,
        narrower.map((r) => r.ID),
        ContextUser,
    );

    let cascadedCount = 0;
    const cascadeErrors: string[] = [];

    for (const row of narrower) {
        const latest = latestByConsent.get(row.ID.toLowerCase());
        if (latest && latest.At.getTime() > At.getTime()) {
            continue;
        }
        row.ConsentStatus = 'Opted Out';
        const hist = await row.RecordConsentChange(Source, At, Details);
        hist.NewConsentStatus = 'Opted Out';
        if (RecordedByUserID !== undefined) {
            hist.RecordedByUserID = RecordedByUserID;
        }
        MarkSkipConsentReconcile(row);
        let saved = false;
        try {
            saved = await row.Save();
        } finally {
            ClearSkipConsentReconcile(row);
        }
        if (!saved) {
            cascadeErrors.push(
                `narrowerConsent=${row.ID}: ${row.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
        } else {
            cascadedCount++;
        }
    }

    if (cascadeErrors.length > 0) {
        throw new Error(
            `ReconcileWideOptOutCascade: failed cascading wide opt-out on contactMethod=${ContactMethodID}: ${cascadeErrors.join('; ')}`,
        );
    }

    return { CascadedCount: cascadedCount };
}

/**
 * Shared consent locking and reconciliation helpers used by both `ContactPreferenceEngine` and
 * `ContactMethodConsentEntityServer` so direct staff saves and engine/bridge writes enforce the
 * exact same invariants without duplicating logic:
 *
 * 1. **Parent row lock (`AcquireContactMethodRowLock`):** Acquires a database row lock on
 *    `ContactMethod` (`WITH (UPDLOCK, HOLDLOCK)` on SQL Server, `FOR UPDATE` on PostgreSQL) inside
 *    the open entity transaction so concurrent updates/cascades for the same contact method
 *    serialize cleanly across workers (mirrors `AcquireActivityRowLock` in `activity-lock.ts`).
 * 2. **Strictly-narrower wide opt-out cascade (`ReconcileWideOptOutCascade`):** On a wide
 *    `'Opted Out'` (`Purpose == null` and/or `RequestingOrganizationID == null`), loads strictly
 *    narrower `'Opted In'` rows and their latest history timestamps in ONE batched query, moving
 *    each row whose latest history is not newer than `At` to `'Opted Out'`.
 * 3. **Older narrow opt-in reconciliation (`FindNewerWiderOptOut`):** On a narrow `'Opted In'`
 *    (`Purpose != null` or `RequestingOrganizationID != null`), checks strictly wider `'Opted Out'`
 *    rows and their latest history timestamps in ONE batched query. If a strictly wider `'Opted Out'`
 *    has a strictly newer timestamp `t2 > at`, the caller preserves the `'Opted Out'` effective
 *    status while recording full history (`t1` opt-in + `t2` cascaded opt-out when absent).
 *
 * Under Option R (`ResolveConsentForScope` read-time rule for rung 2 vs rung 3), no `(Purpose, Org)`
 * row materialization is needed or performed here.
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

const CONTACT_METHODS_ENTITY = 'MJ_BizApps_Common: Contact Methods';
const CONSENTS_ENTITY = 'MJ_BizApps_Common: Contact Method Consents';
const CONSENT_HISTORIES_ENTITY = 'MJ_BizApps_Common: Contact Method Consent Histories';

/**
 * Re-entrancy guard attached to cascaded child `ContactMethodConsentEntity` instances during
 * reconciliation so `ContactMethodConsentEntityServer.Save` does not re-enter reconciliation.
 */
export const SKIP_CONSENT_RECONCILE = Symbol.for('mj.bizapps.common.skipConsentReconcile');

export function MarkSkipConsentReconcile(entity: ContactMethodConsentEntity): void {
    (entity as unknown as Record<symbol, boolean>)[SKIP_CONSENT_RECONCILE] = true;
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
 * Acquires a database row lock on `ContactMethod` inside an already-open transaction so concurrent
 * consent writes and cascades for the same contact method serialize cleanly across processes.
 *
 * Returns `true` when the row was locked (or on an in-memory stub without SQL execution), and
 * `false` if the contact method row does not exist.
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
    'ContactMethodConsentID' | 'ConsentStatusAt' | 'ConsentSource' | 'ConsentDetails' | 'RecordedByUserID'
>;

export interface LatestConsentHistorySummary {
    At: Date;
    Source: ContactConsentSource;
    Details: string | null;
    RecordedByUserID: string | null;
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
            Fields: ['ContactMethodConsentID', 'ConsentStatusAt', 'ConsentSource', 'ConsentDetails', 'RecordedByUserID'],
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
            });
        }
    }
    return result;
}

export interface NewerWiderOptOutMatch {
    WiderConsentID: string;
    At: Date;
    Source: ContactConsentSource;
    Details: string | null;
    RecordedByUserID: string | null;
}

/**
 * For a narrow `'Opted In'` (`purposeID != null || requestingOrganizationID != null`) dated `at`,
 * checks strictly wider `'Opted Out'` rows on the same contact method:
 * - `(purpose, org)` -> `(purpose, null)`, `(null, org)`, `(null, null)`
 * - `(purpose, null)` -> `(null, null)`
 * - `(null, org)` -> `(null, null)`
 *
 * Returns the newest strictly wider `'Opted Out'` whose latest `ConsentStatusAt` is strictly
 * newer than `at` (`t2 > at`), or `null` if none exists.
 */
export async function FindNewerWiderOptOut(
    provider: IMetadataProvider,
    contactMethodID: string,
    purposeID: string | null,
    requestingOrganizationID: string | null,
    at: Date,
    contextUser?: UserInfo,
): Promise<NewerWiderOptOutMatch | null> {
    if (purposeID === null && requestingOrganizationID === null) {
        return null;
    }

    const clauses: string[] = ['(ConsentPurposeID IS NULL AND RequestingOrganizationID IS NULL)'];
    if (purposeID !== null && requestingOrganizationID !== null) {
        clauses.push(`(ConsentPurposeID='${EscapeSQLString(purposeID)}' AND RequestingOrganizationID IS NULL)`);
        clauses.push(`(ConsentPurposeID IS NULL AND RequestingOrganizationID='${EscapeSQLString(requestingOrganizationID)}')`);
    }

    const rv = new RunView(provider as unknown as IRunViewProvider);
    const widerRes = await rv.RunView<{ ID: string }>(
        {
            EntityName: CONSENTS_ENTITY,
            ExtraFilter: `ContactMethodID='${EscapeSQLString(contactMethodID)}' AND ConsentStatus='Opted Out' AND (${clauses.join(' OR ')})`,
            Fields: ['ID'],
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!widerRes.Success) {
        throw new Error(`FindNewerWiderOptOut: could not read wider consents: ${widerRes.ErrorMessage}`);
    }
    const widerRows = widerRes.Results ?? [];
    if (widerRows.length === 0) {
        return null;
    }

    const latestByConsent = await LoadLatestHistorySummariesByConsentID(
        provider,
        widerRows.map((r) => r.ID),
        contextUser,
    );

    let newest: NewerWiderOptOutMatch | null = null;
    for (const row of widerRows) {
        const hist = latestByConsent.get(row.ID.toLowerCase());
        if (!hist) continue;
        if (hist.At.getTime() > at.getTime()) {
            if (!newest || hist.At.getTime() > newest.At.getTime()) {
                newest = {
                    WiderConsentID: row.ID,
                    At: hist.At,
                    Source: hist.Source,
                    Details: hist.Details,
                    RecordedByUserID: hist.RecordedByUserID,
                };
            }
        }
    }
    return newest;
}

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
 * every strictly narrower `'Opted In'` row on the same contact method whose latest history
 * timestamp is not newer than `At`.
 *
 * Uses ONE batched history query across all narrower rows and marks every cascaded child row with
 * `SKIP_CONSENT_RECONCILE` so `ContactMethodConsentEntityServer.Save` does not recurse.
 * Throws if any cascaded save fails so an enclosing entity transaction rolls back atomically.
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
            ExtraFilter: `ContactMethodID='${EscapeSQLString(ContactMethodID)}' AND ConsentStatus='Opted In' AND ${scopeClause}`,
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
        const saved = await row.Save();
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

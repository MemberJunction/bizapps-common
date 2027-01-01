/**
 * @fileoverview Strongly-typed `CommonExternalIdentityStore` implementation backed by
 * `MJ_BizApps_Common: External Identity Types` and `MJ_BizApps_Common: External Identities`.
 *
 * Bridges `CommonApolloMoverSyncAdapter` (and any future enrichment sync engine) to the
 * normalized `ExternalIdentity` + `ExternalIdentityType` tables without dynamic entity access
 * or vendor-specific schema coupling.
 */

import {
    LogError,
    RunView,
    type RunViewParams,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    IsValidUUID,
    NormalizeUUID,
    UUIDsEqual,
} from '@memberjunction/global';
import {
    ResolveExternalIdentityDriver,
    type mjBizAppsCommonExternalIdentityEntity,
    type mjBizAppsCommonExternalIdentityTypeEntity,
} from '@mj-biz-apps/common-entities';
import type {
    CommonExternalIdentityRecord,
    CommonExternalIdentityStore,
    CommonMoverSyncProvider,
} from './apollo-mover-sync-adapter.js';

export const EXTERNAL_IDENTITY_ENTITIES = {
    ExternalIdentityType: 'MJ_BizApps_Common: External Identity Types',
    ExternalIdentity: 'MJ_BizApps_Common: External Identities',
} as const;

interface ExternalIdentityTypeRow {
    ID: string;
    Code: string;
    Name: string;
    DriverClass: string | null;
    BaseURL: string | null;
    IsActive: boolean;
}

interface ExternalIdentityRow {
    ID: string;
    ExternalIdentityTypeID: string;
    PersonID: string | null;
    OrganizationID: string | null;
    ExternalID: string;
    ExternalURL: string | null;
    MatchStatus: string;
    MatchConfidence: number | null;
    LastEnrichedAt: string | Date | null;
}

const IN_CHUNK_SIZE = 200;

function parseDate(value: string | Date | null | undefined): Date | null {
    if (!value) {
        return null;
    }
    if (value instanceof Date) {
        return Number.isNaN(value.getTime()) ? null : value;
    }
    const parsed = new Date(value);
    return Number.isNaN(parsed.getTime()) ? null : parsed;
}

function chunk<T>(items: ReadonlyArray<T>, size: number): T[][] {
    const out: T[][] = [];
    for (let i = 0; i < items.length; i += size) {
        out.push(items.slice(i, i + size));
    }
    return out;
}

/**
 * Strongly-typed `ExternalIdentity` store backed by `__mj_BizAppsCommon.ExternalIdentity`
 * and `__mj_BizAppsCommon.ExternalIdentityType`.
 */
export class CommonExternalIdentityEntityStore implements CommonExternalIdentityStore {
    private readonly provider: CommonMoverSyncProvider;
    private readonly contextUser: UserInfo;
    private readonly typeCacheByCode = new Map<string, ExternalIdentityTypeRow>();

    public constructor(provider: CommonMoverSyncProvider, contextUser: UserInfo) {
        this.provider = provider;
        this.contextUser = contextUser;
    }

    /** Clears cached `ExternalIdentityType` lookups. */
    public ClearTypeCache(): void {
        this.typeCacheByCode.clear();
    }

    /** Resolves an active `ExternalIdentityType` row by its `Code` (case-insensitive). */
    public async ResolveIdentityTypeByCode(code: string): Promise<ExternalIdentityTypeRow | null> {
        const key = code.trim().toLowerCase();
        if (!key) {
            return null;
        }
        if (this.typeCacheByCode.has(key)) {
            return this.typeCacheByCode.get(key) ?? null;
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<ExternalIdentityTypeRow>(
            {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentityType,
                Fields: ['ID', 'Code', 'Name', 'DriverClass', 'BaseURL', 'IsActive'],
                ExtraFilter: `LOWER(Code) = '${EscapeSQLString(key)}' AND IsActive = 1`,
                MaxRows: 1,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        if (!res.Success) {
            LogError(`CommonExternalIdentityEntityStore.ResolveIdentityTypeByCode failed: ${res.ErrorMessage}`);
            return null;
        }
        const found = res.Results[0] ?? null;
        if (found) {
            this.typeCacheByCode.set(key, found);
        }
        return found;
    }

    public async FindPersonIDsByExternalID(externalID: string, sourceSystem: string): Promise<string[]> {
        const idType = await this.ResolveIdentityTypeByCode(sourceSystem);
        if (!idType) {
            return [];
        }
        const normalizedExtId = this.normalizeExternalID(idType, externalID, 'Person');
        if (!normalizedExtId) {
            return [];
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<ExternalIdentityRow>(
            {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                Fields: ['ID', 'PersonID', 'ExternalID', 'MatchStatus'],
                ExtraFilter:
                    `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                    `AND ExternalID = '${EscapeSQLString(normalizedExtId)}' ` +
                    `AND PersonID IS NOT NULL AND MatchStatus = 'Matched'`,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        if (!res.Success) {
            throw new Error(`FindPersonIDsByExternalID failed: ${res.ErrorMessage}`);
        }

        const seen = new Set<string>();
        const personIDs: string[] = [];
        for (const row of res.Results) {
            if (row.PersonID && IsValidUUID(row.PersonID)) {
                const norm = NormalizeUUID(row.PersonID);
                if (!seen.has(norm)) {
                    seen.add(norm);
                    personIDs.push(row.PersonID);
                }
            }
        }
        return personIDs;
    }

    public async FindRecentMatches(
        externalIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]> {
        const idType = await this.ResolveIdentityTypeByCode(sourceSystem);
        if (!idType || externalIDs.length === 0) {
            return [];
        }

        const normalizedIDs = Array.from(
            new Set(
                externalIDs
                    .map((id) => this.normalizeExternalID(idType, id, 'Person'))
                    .filter((id): id is string => id !== null),
            ),
        );
        if (normalizedIDs.length === 0) {
            return [];
        }

        const queries: RunViewParams[] = chunk(normalizedIDs, IN_CHUNK_SIZE).map((batch) => {
            const list = batch.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
            return {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                Fields: ['ID', 'ExternalIdentityTypeID', 'PersonID', 'ExternalID', 'MatchStatus', 'LastEnrichedAt'],
                ExtraFilter:
                    `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                    `AND ExternalID IN (${list}) ` +
                    `AND PersonID IS NOT NULL AND MatchStatus = 'Matched'`,
                CacheLocal: false,
                ResultType: 'simple',
            };
        });

        const rv = RunView.FromMetadataProvider(this.provider);
        const results = await rv.RunViews<ExternalIdentityRow>(queries, this.contextUser);
        return this.mapToRecords(results.flatMap((r) => (r.Success ? r.Results : [])), idType.Code);
    }

    public async LoadByPersonIDs(
        personIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]> {
        const idType = await this.ResolveIdentityTypeByCode(sourceSystem);
        const validIds = personIDs.filter((id) => IsValidUUID(id));
        if (!idType || validIds.length === 0) {
            return [];
        }

        const queries: RunViewParams[] = chunk(validIds, IN_CHUNK_SIZE).map((batch) => {
            const list = batch.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
            return {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                Fields: ['ID', 'ExternalIdentityTypeID', 'PersonID', 'ExternalID', 'MatchStatus', 'LastEnrichedAt'],
                ExtraFilter:
                    `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                    `AND PersonID IN (${list}) AND MatchStatus = 'Matched'`,
                CacheLocal: false,
                ResultType: 'simple',
            };
        });

        const rv = RunView.FromMetadataProvider(this.provider);
        const results = await rv.RunViews<ExternalIdentityRow>(queries, this.contextUser);
        return this.mapToRecords(results.flatMap((r) => (r.Success ? r.Results : [])), idType.Code);
    }

    public async UpsertMatchedIdentity(input: {
        PersonID: string;
        ExternalID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean> {
        if (!IsValidUUID(input.PersonID)) {
            return false;
        }
        const idType = await this.ResolveIdentityTypeByCode(input.SourceSystem);
        if (!idType) {
            return false;
        }
        const normalizedExtId = this.normalizeExternalID(idType, input.ExternalID, 'Person');
        if (!normalizedExtId) {
            return false;
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const [byExternal, byPerson] = await rv.RunViews<ExternalIdentityRow>(
            [
                {
                    EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                    Fields: ['ID', 'PersonID', 'ExternalID', 'MatchStatus'],
                    ExtraFilter:
                        `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                        `AND ExternalID = '${EscapeSQLString(normalizedExtId)}' ` +
                        `AND PersonID IS NOT NULL`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                    Fields: ['ID', 'PersonID', 'ExternalID', 'MatchStatus'],
                    ExtraFilter:
                        `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                        `AND PersonID = '${EscapeSQLString(input.PersonID)}'`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
            ],
            this.contextUser,
        );

        if (!byExternal.Success || !byPerson.Success) {
            return false;
        }

        // Refuse to hijack an external ID already matched to a different person.
        const conflictingOwner = byExternal.Results.find(
            (row) => row.MatchStatus === 'Matched' && row.PersonID && !UUIDsEqual(row.PersonID, input.PersonID),
        );
        if (conflictingOwner) {
            return false;
        }

        // Refuse to override an explicit human Rejection or NeedsReview decision for this person + external ID.
        const blockedPriorDecision = [...byExternal.Results, ...byPerson.Results].find(
            (row) =>
                UUIDsEqual(row.PersonID, input.PersonID) &&
                row.ExternalID === normalizedExtId && // uuid-compare-ok: ExternalID is an external provider identifier, not a UUID
                (row.MatchStatus === 'Rejected' || row.MatchStatus === 'NeedsReview'),
        );
        if (blockedPriorDecision) {
            return false;
        }

        const existingMatch =
            byExternal.Results.find((row) => row.MatchStatus === 'Matched' && UUIDsEqual(row.PersonID, input.PersonID)) ??
            byPerson.Results.find((row) => row.MatchStatus === 'Matched' && row.ExternalID === normalizedExtId); // uuid-compare-ok: ExternalID is an external provider identifier, not a UUID

        const entity = await this.provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
            EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
            this.contextUser,
        );
        if (existingMatch) {
            const loaded = await entity.Load(existingMatch.ID);
            if (!loaded) {
                return false;
            }
        } else {
            entity.NewRecord();
            entity.ExternalIdentityTypeID = idType.ID;
            entity.PersonID = input.PersonID;
            entity.OrganizationID = null;
            entity.ExternalID = normalizedExtId;
            entity.MatchStatus = 'Matched';
        }

        const driver = ResolveExternalIdentityDriver(idType);
        const canonicalUrl = driver?.BuildProfileURL({
            ExternalID: normalizedExtId,
            PartyKind: 'Person',
            BaseURL: idType.BaseURL,
            ExternalURL: entity.ExternalURL,
        });
        if (canonicalUrl && !entity.ExternalURL) {
            entity.ExternalURL = canonicalUrl;
        }
        entity.LastEnrichedAt = input.ObservedAt;

        const saved = await entity.Save();
        if (!saved) {
            LogError(`UpsertMatchedIdentity save failed: ${entity.LatestResult?.CompleteMessage ?? 'unknown error'}`);
        }
        return saved;
    }

    public async TouchLastMatchedAt(input: {
        PersonID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean> {
        if (!IsValidUUID(input.PersonID)) {
            return false;
        }
        const idType = await this.ResolveIdentityTypeByCode(input.SourceSystem);
        if (!idType) {
            return false;
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<ExternalIdentityRow>(
            {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                Fields: ['ID'],
                ExtraFilter:
                    `ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}' ` +
                    `AND PersonID = '${EscapeSQLString(input.PersonID)}' AND MatchStatus = 'Matched'`,
                MaxRows: 1,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        if (!res.Success || res.Results.length === 0) {
            return false;
        }

        const entity = await this.provider.GetEntityObject<mjBizAppsCommonExternalIdentityEntity>(
            EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
            this.contextUser,
        );
        const loaded = await entity.Load(res.Results[0].ID);
        if (!loaded) {
            return false;
        }
        entity.LastEnrichedAt = input.ObservedAt;
        return entity.Save();
    }

    /**
     * Resolves the first matched `ExternalIdentity.ID` for a Person (optionally filtered by provider Code).
     * Used by `PositionChangeEvaluator` to populate `PersonPositionChangeEvent.ExternalIdentityID`.
     */
    public async FindMatchedIdentityIDForPerson(
        personID: string,
        providerCode?: string | null,
    ): Promise<string | null> {
        if (!IsValidUUID(personID)) {
            return null;
        }
        let typeFilter = '';
        if (providerCode && providerCode.trim().length > 0) {
            const idType = await this.ResolveIdentityTypeByCode(providerCode);
            if (!idType) {
                return null;
            }
            typeFilter = ` AND ExternalIdentityTypeID = '${EscapeSQLString(idType.ID)}'`;
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<{ ID: string; LastEnrichedAt: string | Date | null }>(
            {
                EntityName: EXTERNAL_IDENTITY_ENTITIES.ExternalIdentity,
                Fields: ['ID', 'LastEnrichedAt'],
                ExtraFilter: `PersonID = '${EscapeSQLString(personID)}' AND MatchStatus = 'Matched'${typeFilter}`,
                OrderBy: '__mj_UpdatedAt DESC',
                MaxRows: 25,
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );
        if (!res.Success || res.Results.length === 0) {
            return null;
        }
        // Sort in JS so NULL LastEnrichedAt always ranks AFTER populated timestamps on both SQL Server and PostgreSQL.
        const sorted = [...res.Results].sort((a, b) => {
            const ta = parseDate(a.LastEnrichedAt)?.getTime() ?? -1;
            const tb = parseDate(b.LastEnrichedAt)?.getTime() ?? -1;
            return tb - ta;
        });
        return sorted[0].ID;
    }

    private normalizeExternalID(
        idType: ExternalIdentityTypeRow,
        rawExternalID: string,
        partyKind: 'Person' | 'Organization',
    ): string | null {
        const driver = ResolveExternalIdentityDriver(idType);
        if (driver) {
            return driver.NormalizeExternalID(rawExternalID, partyKind);
        }
        const trimmed = rawExternalID.trim();
        return trimmed.length > 0 ? trimmed : null;
    }

    private mapToRecords(rows: ReadonlyArray<ExternalIdentityRow>, sourceSystem: string): CommonExternalIdentityRecord[] {
        const out: CommonExternalIdentityRecord[] = [];
        for (const row of rows) {
            if (!row.PersonID) {
                continue;
            }
            const enrichedAt = parseDate(row.LastEnrichedAt);
            out.push({
                PersonID: row.PersonID,
                ExternalID: row.ExternalID,
                SourceSystem: sourceSystem,
                MatchStatus: row.MatchStatus,
                LastCheckedAt: enrichedAt,
                LastMatchedAt: enrichedAt,
            });
        }
        return out;
    }
}

export type ExternalIdentityTypeEntityLike = mjBizAppsCommonExternalIdentityTypeEntity;

import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { EntityInfo, IMetadataProvider, UserInfo } from '@memberjunction/core';
import { RunView } from '@memberjunction/core';
import { BaseSingleton, GetGlobalObjectStore, IsValidUUID, NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonPersonJobFunctionEntity,
} from '@mj-biz-apps/common-entities';
import {
    BuildDigestAudiencePrincipal,
    COMMON_DIGEST_OWNER_APP,
    COMMON_DIGEST_PROVIDER_KEYS,
    COMMON_DIGEST_TYPE_KEYS,
    CommonOrgPeopleDigestProvider,
    CommonOrgRelationshipsDigestProvider,
    CommonPartyActivitiesDigestProvider,
    CommonPersonRelationshipsDigestProvider,
    CreateCommonRecordDigestProviders,
    EntityHasReadRLSOrUnloadedPermissions,
    ProjectDigestRowForBuildAndAudience,
    RegisterCommonRecordDigestProviders,
    SanitizeDigestEvidenceText,
    type RecordDigestCollectionContextLike,
    type RecordDigestSourceProviderContract,
    type RecordDigestTypeSourceLike,
} from '../custom/record-digest-providers.js';

const __dirname = dirname(fileURLToPath(import.meta.url));
const REPO_ROOT = join(__dirname, '..', '..', '..', '..');

const PERSON_ELENA_ID = 'CCFA1913-AF56-545A-B63A-3916FFA4318B';
const ORG_CROWFEATHER_ID = 'E6EF686F-D8D8-5E9A-807D-54C3B7D215B1';
const ORG_ALPINE_VAT_ID = 'B2608766-48B5-5EBB-9832-DDEF8D204B45';
const REL_ELENA_EMP_ID = '6B3D2FF3-B8B8-5E42-A200-40F3A2E66918';
const REL_ORG_PARTNER_ID = 'A1B2C3D4-5E6F-4A7B-8C9D-0E1F2A3B4C5D';
const ACT_LINK_1_ID = '75310F27-133D-5456-A900-D10C67667AEB';
const ACT_PUBLIC_ID = '47BAF709-A876-5007-9F17-FD2B491F87A8';
const ACT_PRIVATE_ID = '99999999-A876-5007-9F17-FD2B491F87A8';
const ACT_FUTURE_ID = '88888888-A876-5007-9F17-FD2B491F87A8';
const ACT_STALE_ID = '77777777-A876-5007-9F17-FD2B491F87A8';
const JF_CHEESEMAKING_ID = '11111111-2222-4333-8444-555555555555';
const CM_EMAIL_ID = '22222222-3333-4444-8555-666666666666';

const ENTITY_IDS: Record<string, string> = {
    'MJ_BizApps_Common: People': 'E1000000-0000-4000-8000-000000000001',
    'MJ_BizApps_Common: Organizations': 'E1000000-0000-4000-8000-000000000002',
    'MJ_BizApps_Common: Relationships': 'E1000000-0000-4000-8000-000000000003',
    'MJ_BizApps_Common: Activities': 'E1000000-0000-4000-8000-000000000004',
    'MJ_BizApps_Common: Activity Links': 'E1000000-0000-4000-8000-000000000005',
    'MJ_BizApps_Common: Person Job Functions': 'E1000000-0000-4000-8000-000000000006',
    'MJ_BizApps_Common: Contact Methods': 'E1000000-0000-4000-8000-000000000007',
};

function makeMockUser(id = 'U1000000-0000-4000-8000-000000000001'): UserInfo {
    const user: Partial<UserInfo> = {
        ID: id,
        Name: 'ICF Member Analyst',
        Email: 'analyst@morecheese.example',
        Type: 'User',
        IsActive: true,
        UserRoles: [{ RoleID: 'R1000000-0000-4000-8000-000000000001', Role: 'UI' } as UserInfo['UserRoles'][number]],
    };
    return user as UserInfo;
}

const UI_ROLE_ID = 'R1000000-0000-4000-8000-000000000001';

/**
 * Faithful EntityInfo fixture implementing the FLS & permissions hooks consumed by
 * `@memberjunction/core`'s `ProjectEntityValuesForUser` and the digest audience checks.
 */
function makeMockEntity(
    name: string,
    opts?: {
        canRead?: boolean;
        canReadForUser?: (user: UserInfo) => boolean;
        deniedReadFields?: string[];
        readRLSFilterID?: string | null;
        permissions?: Array<{ RoleID: string; CanRead: boolean; ReadRLSFilterID?: string | null }>;
    },
): EntityInfo {
    const canRead = opts?.canRead ?? true;
    const deniedSet = new Set((opts?.deniedReadFields ?? []).map((f) => f.toLowerCase()));
    const hasDenied = deniedSet.size > 0;
    const perms = opts?.permissions ?? [{ RoleID: UI_ROLE_ID, CanRead: canRead, ReadRLSFilterID: opts?.readRLSFilterID ?? null }];
    const stub = {
        ID: ENTITY_IDS[name] ?? 'E9999999-0000-4000-8000-000000000000',
        Name: name,
        Fields: [],
        Permissions: perms,
        FieldLevelSecurityApplies: hasDenied,
        GetDeniedReadFields: () => deniedSet,
        EffectiveReadFieldSecurityApplies: hasDenied,
        GetEffectiveDeniedReadFields: () => deniedSet,
        GetUserPermisions: (u: UserInfo) => ({
            CanRead: opts?.canReadForUser ? opts.canReadForUser(u) : canRead,
            CanCreate: false,
            CanUpdate: false,
            CanDelete: false,
        }),
    };
    return stub as unknown as EntityInfo;
}

function makeMockProvider(
    entities: Record<string, EntityInfo>,
    roles: Array<{ ID: string; Name: string }> = [{ ID: UI_ROLE_ID, Name: 'UI' }],
): IMetadataProvider {
    const list = Object.values(entities);
    const byName = new Map(Object.entries(entities).map(([k, v]) => [k.toLowerCase(), v]));
    const stub = {
        Entities: list,
        Roles: roles,
        EntityByName: (name: string) => byName.get(name.toLowerCase()),
        EntityByID: (id: string) => list.find((e) => UUIDsEqual(e.ID, id)),
    };
    return stub as unknown as IMetadataProvider;
}

function makeContext(overrides: Partial<RecordDigestCollectionContextLike> & {
    Source: RecordDigestTypeSourceLike;
    Provider: IMetadataProvider;
}): RecordDigestCollectionContextLike {
    const targetEntityName = overrides.TargetEntityName ?? 'MJ_BizApps_Common: People';
    return {
        DigestType: {
            ID: '49A96E4D-F633-41F8-A0C3-ACA8FD58D679',
            TypeKey: COMMON_DIGEST_TYPE_KEYS.PERSON_PROFESSIONAL,
            Name: 'Person Professional Dossier',
            Purpose: 'ICF professional dossier',
            OwnerApp: COMMON_DIGEST_OWNER_APP,
        },
        TargetEntityID: ENTITY_IDS[targetEntityName] ?? ENTITY_IDS['MJ_BizApps_Common: People'],
        TargetEntityName: targetEntityName,
        TargetRecordID: PERSON_ELENA_ID,
        TargetRecordFields: { DisplayName: 'Elena Rodriguez', Title: 'Head Cheesemaker' },
        BuildUser: makeMockUser(),
        ReaderRoleID: 'R1000000-0000-4000-8000-000000000001',
        Limits: {
            MaxCostUSD: 0.35,
            MaxDurationSeconds: 45,
            MaxDepth: 2,
            MaxRecords: 50,
            IdentityMatchThreshold: 0.85,
        },
        RemainingCostUSD: 0.35,
        RemainingRecords: 50,
        DeadlineEpochMs: Date.now() + 30_000,
        Profile: {
            Purpose: 'ICF professional dossier',
            ReaderRoleID: 'R1000000-0000-4000-8000-000000000001',
        },
        AllowedFields: [],
        ...overrides,
    };
}

/**
 * Mirrors MJ core's ES2022 `RecordDigestSourceProviderRegistry extends BaseSingleton` where
 * `super()` publishes `this` to `GetGlobalObjectStore()` BEFORE `private readonly providersByKey`
 * field initializers execute.
 */
class RecordDigestSourceProviderRegistry extends BaseSingleton<RecordDigestSourceProviderRegistry> {
    private readonly providersByKey = new Map<string, RecordDigestSourceProviderContract>();

    protected constructor() {
        super();
    }

    public static get Instance(): RecordDigestSourceProviderRegistry {
        return super.getInstance<RecordDigestSourceProviderRegistry>();
    }

    public Register(provider: RecordDigestSourceProviderContract): void {
        this.providersByKey.set(provider.ProviderKey.trim().toLowerCase(), provider);
    }

    public Get(providerKey: string): RecordDigestSourceProviderContract | undefined {
        return this.providersByKey.get(providerKey.trim().toLowerCase());
    }

    public Has(providerKey: string): boolean {
        return this.providersByKey.has(providerKey.trim().toLowerCase());
    }

    public List(): RecordDigestSourceProviderContract[] {
        return Array.from(this.providersByKey.values()).sort((a, b) => a.ProviderKey.localeCompare(b.ProviderKey));
    }

    public ResolveForSource(source: RecordDigestTypeSourceLike): RecordDigestSourceProviderContract | undefined {
        const key = source.ProviderKey?.trim();
        return key ? this.Get(key) : undefined;
    }
}

describe('BizApps Common Record Digest metadata & source providers', () => {
    let runViewMock: ReturnType<typeof vi.fn>;

    beforeEach(() => {
        runViewMock = vi.fn();
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
            RunView: runViewMock,
        } as unknown as RunView);
    });

    afterEach(() => {
        vi.useRealTimers();
        vi.restoreAllMocks();
        const store = GetGlobalObjectStore();
        if (store) {
            delete store['___SINGLETON__RecordDigestSourceProviderRegistry'];
            delete store['___MJ_RECORD_DIGEST_PENDING_PROVIDERS__'];
            delete store['___MJ_RECORD_DIGEST_REGISTRY_HOOK_INSTALLED__'];
        }
    });

    it('declares valid canonical Digest Types and Source metadata with unique UUIDs, explicit type IDs, and sync ordering', () => {
        const syncConfig = JSON.parse(readFileSync(join(REPO_ROOT, 'metadata', '.mj-sync.json'), 'utf8')) as {
            directoryOrder: string[];
        };
        const typesIdx = syncConfig.directoryOrder.indexOf('record-digest-types');
        const sourcesIdx = syncConfig.directoryOrder.indexOf('record-digest-type-sources');
        expect(typesIdx).toBeGreaterThan(-1);
        expect(sourcesIdx).toBeGreaterThan(typesIdx);

        const types = JSON.parse(
            readFileSync(join(REPO_ROOT, 'metadata', 'record-digest-types', '.common-record-digest-types.json'), 'utf8'),
        ) as Array<{ fields: Record<string, unknown>; primaryKey: { ID: string } }>;
        expect(types).toHaveLength(2);
        const typeKeys = types.map((t) => t.fields['TypeKey']);
        expect(typeKeys).toEqual([
            COMMON_DIGEST_TYPE_KEYS.PERSON_PROFESSIONAL,
            COMMON_DIGEST_TYPE_KEYS.ORGANIZATION_PROFILE,
        ]);
        const declaredTypeIds = new Set(types.map((t) => NormalizeUUID(t.primaryKey.ID)));

        const sources = JSON.parse(
            readFileSync(join(REPO_ROOT, 'metadata', 'record-digest-type-sources', '.common-record-digest-sources.json'), 'utf8'),
        ) as Array<{ fields: Record<string, unknown>; primaryKey: { ID: string } }>;
        expect(sources).toHaveLength(5);

        const normalizedIds = [...types, ...sources].map((r) => NormalizeUUID(r.primaryKey.ID));
        expect(new Set(normalizedIds).size).toBe(normalizedIds.length);
        for (const row of [...types, ...sources]) {
            expect(IsValidUUID(row.primaryKey.ID)).toBe(true);
        }

        const providersByKey = new Map(
            CreateCommonRecordDigestProviders().map((p) => [p.ProviderKey, p]),
        );
        for (const row of sources) {
            const typeId = String(row.fields['RecordDigestTypeID']);
            expect(IsValidUUID(typeId)).toBe(true);
            expect(declaredTypeIds.has(NormalizeUUID(typeId))).toBe(true);

            const pKey = String(row.fields['ProviderKey']);
            const provider = providersByKey.get(pKey);
            expect(provider, `Missing provider for ${pKey}`).toBeDefined();
            const validation = provider!.ValidateConfiguration({
                SourceKey: String(row.fields['SourceKey']),
                OwnerApp: String(row.fields['OwnerApp']),
                Kind: row.fields['Kind'] as 'Plugin',
                ProviderKey: pKey,
                TrustTier: row.fields['TrustTier'] as 'High',
                ConfigurationJSON: String(row.fields['ConfigurationJSON'] ?? '{}'),
                Enabled: Boolean(row.fields['Enabled']),
            });
            expect(validation.Valid, validation.Errors.join('; ')).toBe(true);
        }
    });

    it('rejects malformed or unsupported configuration shapes in ValidateConfiguration', () => {
        const personProv = new CommonPersonRelationshipsDigestProvider();
        expect(personProv.ValidateConfiguration({
            SourceKey: 's1', OwnerApp: COMMON_DIGEST_OWNER_APP, Kind: 'Plugin', TrustTier: 'High', Enabled: true,
            ConfigurationJSON: '{"includeJobFunctions":"yes"}',
        }).Valid).toBe(false);

        const actProv = new CommonPartyActivitiesDigestProvider();
        expect(actProv.ValidateConfiguration({
            SourceKey: 's2', OwnerApp: COMMON_DIGEST_OWNER_APP, Kind: 'Plugin', TrustTier: 'High', Enabled: true,
            ConfigurationJSON: '{"lookbackDays":-5}',
        }).Valid).toBe(false);

        const orgPeopleProv = new CommonOrgPeopleDigestProvider();
        expect(orgPeopleProv.ValidateConfiguration({
            SourceKey: 's3', OwnerApp: COMMON_DIGEST_OWNER_APP, Kind: 'Plugin', TrustTier: 'High', Enabled: true,
            ConfigurationJSON: '{"unknownFlag":true}',
        }).Valid).toBe(false);
    });

    it('enforces real ProjectEntityValuesForUser FLS stripping and AllowedFields on ICF Person data', async () => {
        const provider = makeMockProvider({
            'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
            'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
            // FLS denies reading `Title` on Relationships for this restricted user
            'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships', {
                deniedReadFields: ['Title'],
            }),
            'MJ_BizApps_Common: Person Job Functions': makeMockEntity('MJ_BizApps_Common: Person Job Functions'),
            // FLS denies reading `Value` on Contact Methods for this restricted user
            'MJ_BizApps_Common: Contact Methods': makeMockEntity('MJ_BizApps_Common: Contact Methods', {
                deniedReadFields: ['Value'],
            }),
        });

        const jfSource: mjBizAppsCommonPersonJobFunctionEntity['Source'] = 'Manual';
        runViewMock.mockImplementation(async (params: { EntityName: string; CacheLocal?: boolean; Fields?: string[] }) => {
            expect(params.CacheLocal).toBe(false);
            expect(Array.isArray(params.Fields) && params.Fields.length > 0).toBe(true);
            if (params.EntityName === 'MJ_BizApps_Common: Relationships') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: REL_ELENA_EMP_ID,
                            RelationshipType: 'Employment',
                            FromPersonID: PERSON_ELENA_ID,
                            FromPerson: 'Elena Rodriguez',
                            ToOrganizationID: ORG_CROWFEATHER_ID,
                            ToOrganization: 'Crowfeather Creamery',
                            Title: 'RESTRICTED_FLS_TITLE',
                            StartDate: '2022-03-15',
                            Status: 'Active',
                            JobFunction: 'Production & Aging',
                            SeniorityLevel: 'Director',
                            Notes: 'UNALLOWED_FIELD_NOTE',
                            __mj_UpdatedAt: '2026-10-12T10:00:00Z',
                        },
                    ],
                };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Person Job Functions') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: JF_CHEESEMAKING_ID,
                            JobFunction: 'Artisan Cheesemaking',
                            Sequence: 1,
                            Source: jfSource,
                            Confidence: 0.96,
                            __mj_UpdatedAt: '2026-10-01T00:00:00Z',
                        },
                    ],
                };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Contact Methods') {
                return {
                    Success: true,
                    Results: [
                        {
                            ID: CM_EMAIL_ID,
                            ContactType: 'Work Email',
                            Value: 'elena.rodriguez.000101@lakemail.example',
                            Label: 'Primary',
                            IsPrimary: true,
                            __mj_UpdatedAt: '2026-10-01T00:00:00Z',
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const srcProvider = new CommonPersonRelationshipsDigestProvider();
        const result = await srcProvider.Collect(makeContext({
            Provider: provider,
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                TrustTier: 'High',
                MaxRecords: 15,
                MaxDepth: 1,
                MaxCostUSD: 0,
                ConfigurationJSON: '{"includeJobFunctions":true,"includePrimaryContactMethods":true}',
                Enabled: true,
            },
            AllowedFields: [
                'ID', 'RelationshipType', 'FromPersonID', 'ToOrganization', 'Title',
                'StartDate', 'Status', 'JobFunction', 'SeniorityLevel', '__mj_UpdatedAt',
            ],
        }));

        expect(result.CostUSD).toBe(0);
        expect(result.LimitHit).toBeNull();
        // Contact Method row omitted because FLS stripped its `Value` field!
        expect(result.Evidence).toHaveLength(2);
        expect(result.Evidence[0].ExcerptText).toContain('Crowfeather Creamery');
        expect(result.Evidence[0].ExcerptText).not.toContain('RESTRICTED_FLS_TITLE');
        expect(result.Evidence[0].ExcerptText).not.toContain('UNALLOWED_FIELD_NOTE');
        expect(result.Evidence[1].ExcerptText).toContain('Artisan Cheesemaking');
        expect(result.RecordsExamined).toBe(3);
    });

    it('filters Private, post-cutoff, and stale activities, queries RecordUUID, and sanitizes HTML', async () => {
        const provider = makeMockProvider({
            'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
            'MJ_BizApps_Common: Activity Links': makeMockEntity('MJ_BizApps_Common: Activity Links'),
            'MJ_BizApps_Common: Activities': makeMockEntity('MJ_BizApps_Common: Activities'),
        });

        const publicVis: mjBizAppsCommonActivityEntity['Visibility'] = 'Internal';
        const privateVis: mjBizAppsCommonActivityEntity['Visibility'] = 'Private';
        const completedOutcome: mjBizAppsCommonActivityEntity['Outcome'] = 'Connected';

        runViewMock.mockImplementation(async (params: { EntityName: string; ExtraFilter?: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Activity Links') {
                expect(params.ExtraFilter).toContain('RecordUUID');
                return {
                    Success: true,
                    Results: [
                        { ID: ACT_LINK_1_ID, ActivityID: ACT_PUBLIC_ID, Role: 'To' },
                        { ID: '75310F27-133D-5456-A900-D10C67667AEC', ActivityID: ACT_PRIVATE_ID, Role: 'To' },
                        { ID: '75310F27-133D-5456-A900-D10C67667AED', ActivityID: ACT_FUTURE_ID, Role: 'To' },
                        { ID: '75310F27-133D-5456-A900-D10C67667AEE', ActivityID: ACT_STALE_ID, Role: 'To' },
                    ],
                };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Activities') {
                expect(params.ExtraFilter).toContain('StartedAt >=');
                expect(params.ExtraFilter).toContain('StartedAt <=');
                return {
                    Success: true,
                    Results: [
                        {
                            ID: ACT_PUBLIC_ID,
                            ActivityType: 'Meeting',
                            StartedAt: '2026-10-18T14:00:00Z',
                            Title: 'ICF Standards Tasting Panel <script>alert(1)</script>',
                            Description: 'Reviewed <b>aged sheep-milk</b> scoring rubric with committee.',
                            Direction: 'Outbound',
                            Status: 'Completed',
                            Outcome: completedOutcome,
                            Visibility: publicVis,
                        },
                        {
                            ID: ACT_PRIVATE_ID,
                            ActivityType: 'Note',
                            StartedAt: '2026-10-19T14:00:00Z',
                            Title: 'Private HR note',
                            Description: 'MUST NOT LEAK',
                            Visibility: privateVis,
                        },
                        {
                            ID: ACT_FUTURE_ID,
                            ActivityType: 'Call',
                            StartedAt: '2026-12-15T14:00:00Z',
                            Title: 'Post-cutoff future call',
                            Description: 'AFTER CUTOFF',
                            Visibility: publicVis,
                        },
                        {
                            ID: ACT_STALE_ID,
                            ActivityType: 'Email',
                            StartedAt: '2020-01-01T14:00:00Z',
                            Title: 'Old 2020 email',
                            Description: 'OUTSIDE LOOKBACK',
                            Visibility: publicVis,
                        },
                    ],
                };
            }
            return { Success: true, Results: [] };
        });

        const srcProvider = new CommonPartyActivitiesDigestProvider();
        const result = await srcProvider.Collect(makeContext({
            Provider: provider,
            Profile: {
                Purpose: 'ICF professional dossier',
                ReaderRoleID: 'R1000000-0000-4000-8000-000000000001',
                KnowledgeCutoffISO: '2026-11-01T00:00:00Z',
            },
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
                TrustTier: 'High',
                MaxRecords: 10,
                MaxDepth: 1,
                MaxCostUSD: 0,
                ConfigurationJSON: '{"partyEntityName":"MJ_BizApps_Common: People","lookbackDays":365,"excludePrivateVisibility":true}',
                Enabled: true,
            },
            AllowedFields: ['ID', 'ActivityType', 'StartedAt', 'Title', 'Description', 'Direction', 'Status', 'Outcome', 'Visibility'],
        }));

        expect(result.Evidence).toHaveLength(1);
        expect(result.Evidence[0].Title).toBe('ICF Standards Tasting Panel');
        expect(result.Evidence[0].ExcerptText).toContain('aged sheep-milk');
        expect(result.Evidence[0].ExcerptText).not.toContain('MUST NOT LEAK');
        expect(result.Evidence[0].ExcerptText).not.toContain('AFTER CUTOFF');
        expect(result.Evidence[0].ExcerptText).not.toContain('OUTSIDE LOOKBACK');
        // 4 Activity Links + 4 Activities examined cumulatively within SourceCap (10)
        expect(result.RecordsExamined).toBe(8);
    });

    it('H2/H3/H4 on CommonPartyActivitiesDigestProvider: enforces cumulative link+activity budget and deadline expiry', async () => {
        const provider = makeMockProvider({
            'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
            'MJ_BizApps_Common: Activity Links': makeMockEntity('MJ_BizApps_Common: Activity Links'),
            'MJ_BizApps_Common: Activities': makeMockEntity('MJ_BizApps_Common: Activities'),
        });
        const actProv = new CommonPartyActivitiesDigestProvider();
        const baseSource: RecordDigestTypeSourceLike = {
            SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
            OwnerApp: COMMON_DIGEST_OWNER_APP,
            Kind: 'Plugin',
            ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
            TrustTier: 'High',
            MaxRecords: 15,
            MaxDepth: 1,
            ConfigurationJSON: '{"partyEntityName":"MJ_BizApps_Common: People","lookbackDays":365,"excludePrivateVisibility":true}',
            Enabled: true,
        };

        // H2 + H4: RemainingRecords = 1 with 1 excluded Activity Link -> stops before Activities query, RecordsExamined=1, LimitHit='Record Limit'
        runViewMock.mockResolvedValueOnce({
            Success: true,
            Results: [{ ID: ACT_LINK_1_ID, ActivityID: ACT_PUBLIC_ID, Role: 'To' }],
        });
        const oneRecRes = await actProv.Collect(makeContext({
            Provider: provider,
            RemainingRecords: 1,
            Profile: {
                Purpose: 'ICF dossier',
                ReaderRoleID: 'R1000000-0000-4000-8000-000000000001',
                ExcludedRecordIDs: [ACT_PUBLIC_ID],
            },
            Source: baseSource,
        }));
        expect(runViewMock).toHaveBeenCalledTimes(1);
        expect(oneRecRes.RecordsExamined).toBe(1);
        expect(oneRecRes.Evidence).toHaveLength(0);
        expect(oneRecRes.LimitHit).toBe('Record Limit');

        // H3: Deadline expires during Activity Links query -> returns Time Limit without issuing Activities query
        vi.useFakeTimers();
        vi.setSystemTime(new Date('2026-10-20T12:00:00.000Z'));
        runViewMock.mockReset();
        runViewMock.mockImplementationOnce(async () => {
            vi.advanceTimersByTime(2_000);
            return {
                Success: true,
                Results: [{ ID: ACT_LINK_1_ID, ActivityID: ACT_PUBLIC_ID, Role: 'To' }],
            };
        });
        const expiredRes = await actProv.Collect(makeContext({
            Provider: provider,
            RemainingRecords: 10,
            DeadlineEpochMs: Date.now() + 500,
            Source: baseSource,
        }));
        expect(runViewMock).toHaveBeenCalledTimes(1);
        expect(expiredRes.LimitHit).toBe('Time Limit');
        expect(expiredRes.Evidence).toHaveLength(0);
    });

    it('H2 & H4: enforces cumulative examined-record budget across queries and separates local cap from global Record Limit', async () => {
        const provider = makeMockProvider({
            'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
            'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
            'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
            'MJ_BizApps_Common: Person Job Functions': makeMockEntity('MJ_BizApps_Common: Person Job Functions'),
            'MJ_BizApps_Common: Contact Methods': makeMockEntity('MJ_BizApps_Common: Contact Methods'),
        });

        // H2: RemainingRecords = 1, Relationship returns 1 excluded row -> cumulative budget exhausted, NO secondary queries issued!
        runViewMock.mockResolvedValueOnce({
            Success: true,
            Results: [{ ID: REL_ELENA_EMP_ID, RelationshipType: 'Employment', FromPersonID: PERSON_ELENA_ID, ToOrganizationID: ORG_CROWFEATHER_ID }],
        });
        const personProv = new CommonPersonRelationshipsDigestProvider();
        const h2Res = await personProv.Collect(makeContext({
            Provider: provider,
            RemainingRecords: 1,
            Profile: {
                Purpose: 'ICF dossier',
                ReaderRoleID: 'R1000000-0000-4000-8000-000000000001',
                ExcludedRecordIDs: [REL_ELENA_EMP_ID.toLowerCase()],
            },
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                TrustTier: 'High',
                MaxRecords: 15,
                MaxDepth: 1,
                Enabled: true,
            },
        }));
        expect(runViewMock).toHaveBeenCalledTimes(1);
        expect(h2Res.RecordsExamined).toBe(1);
        expect(h2Res.Evidence).toHaveLength(0);
        expect(h2Res.LimitHit).toBe('Record Limit');

        // H4: Local Source.MaxRecords = 1 with Global RemainingRecords = 50 -> local truncation returns LimitHit: null so sibling sources run!
        runViewMock.mockReset();
        runViewMock.mockResolvedValueOnce({
            Success: true,
            Results: [{
                ID: REL_ELENA_EMP_ID,
                RelationshipType: 'Employment',
                FromPersonID: PERSON_ELENA_ID,
                FromPerson: 'Elena Rodriguez',
                ToOrganizationID: ORG_CROWFEATHER_ID,
                Status: 'Active',
            }],
        });
        const orgPeopleProv = new CommonOrgPeopleDigestProvider();
        const h4Res = await orgPeopleProv.Collect(makeContext({
            Provider: provider,
            TargetEntityName: 'MJ_BizApps_Common: Organizations',
            TargetRecordID: ORG_CROWFEATHER_ID,
            RemainingRecords: 50,
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE,
                TrustTier: 'High',
                MaxRecords: 1,
                MaxDepth: 1,
                ConfigurationJSON: '{"activeFirst":false}',
                Enabled: true,
            },
        }));
        expect(h4Res.Evidence).toHaveLength(1);
        expect(h4Res.RecordsExamined).toBe(1);
        expect(h4Res.LimitHit).toBeNull();
        expect(runViewMock.mock.calls[0][0].OrderBy).toBe('StartDate DESC, __mj_UpdatedAt DESC');
    });

    it('H3: returns Time Limit immediately when deadline expires during an awaited query', async () => {
        vi.useFakeTimers();
        vi.setSystemTime(new Date('2026-10-20T12:00:00.000Z'));

        const provider = makeMockProvider({
            'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
            'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
            'MJ_BizApps_Common: Person Job Functions': makeMockEntity('MJ_BizApps_Common: Person Job Functions'),
            'MJ_BizApps_Common: Contact Methods': makeMockEntity('MJ_BizApps_Common: Contact Methods'),
        });

        runViewMock.mockImplementation(async (params: { EntityName: string }) => {
            if (params.EntityName === 'MJ_BizApps_Common: Relationships') {
                return { Success: true, Results: [] };
            }
            if (params.EntityName === 'MJ_BizApps_Common: Person Job Functions') {
                return { Success: true, Results: [] };
            }
            // Advance clock past deadline while Contact Methods query is in flight
            vi.advanceTimersByTime(5_000);
            return {
                Success: true,
                Results: [{ ID: CM_EMAIL_ID, ContactType: 'Work Email', Value: 'late@example.com', IsPrimary: true }],
            };
        });

        const srcProvider = new CommonPersonRelationshipsDigestProvider();
        const result = await srcProvider.Collect(makeContext({
            Provider: provider,
            DeadlineEpochMs: Date.now() + 1_000,
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                TrustTier: 'High',
                MaxRecords: 15,
                MaxDepth: 1,
                ConfigurationJSON: '{"includeJobFunctions":true,"includePrimaryContactMethods":true}',
                Enabled: true,
            },
        }));

        expect(result.LimitHit).toBe('Time Limit');
        expect(result.Evidence).toHaveLength(0);
    });

    it('M1: propagates RunView failures explicitly rather than silently returning empty evidence', async () => {
        const provider = makeMockProvider({
            'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
            'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
        });
        runViewMock.mockResolvedValueOnce({ Success: false, ErrorMessage: 'Transient database timeout' });

        const orgRels = new CommonOrgRelationshipsDigestProvider();
        await expect(orgRels.Collect(makeContext({
            Provider: provider,
            TargetEntityName: 'MJ_BizApps_Common: Organizations',
            TargetRecordID: ORG_CROWFEATHER_ID,
            Source: {
                SourceKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
                OwnerApp: COMMON_DIGEST_OWNER_APP,
                Kind: 'Plugin',
                ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
                TrustTier: 'High',
                Enabled: true,
            },
        }))).rejects.toThrow(/Transient database timeout/);
    });

    it('fails closed on unreadable entities, malformed IDs, and zero depth', async () => {
        const restrictedProvider = makeMockProvider({
            'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
            'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships', { canRead: false }),
        });
        const orgRels = new CommonOrgRelationshipsDigestProvider();
        const baseSource: RecordDigestTypeSourceLike = {
            SourceKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
            OwnerApp: COMMON_DIGEST_OWNER_APP,
            Kind: 'Plugin',
            ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
            TrustTier: 'High',
            Enabled: true,
        };

        const denied = await orgRels.Collect(makeContext({
            Provider: restrictedProvider,
            TargetEntityName: 'MJ_BizApps_Common: Organizations',
            TargetRecordID: ORG_CROWFEATHER_ID,
            Source: baseSource,
        }));
        expect(denied.Evidence).toHaveLength(0);
        expect(runViewMock).not.toHaveBeenCalled();

        const badId = await orgRels.Collect(makeContext({
            Provider: restrictedProvider,
            TargetEntityName: 'MJ_BizApps_Common: Organizations',
            TargetRecordID: "' OR 1=1 --",
            Source: baseSource,
        }));
        expect(badId.Evidence).toHaveLength(0);

        const zeroDepth = await orgRels.Collect(makeContext({
            Provider: restrictedProvider,
            TargetEntityName: 'MJ_BizApps_Common: Organizations',
            TargetRecordID: ORG_ALPINE_VAT_ID,
            Source: { ...baseSource, MaxDepth: 0 },
        }));
        expect(zeroDepth.LimitHit).toBe('Depth Limit');
    });

    it('H1: registers all 4 providers regardless of startup order (Common before OR after ES2022 registry construction)', () => {
        // Order A: Common bootstraps BEFORE RecordDigestSourceProviderRegistry.Instance is created
        RegisterCommonRecordDigestProviders();
        const lateRegistry = RecordDigestSourceProviderRegistry.Instance;
        expect(lateRegistry.List().map((p) => p.ProviderKey)).toEqual([
            COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE,
            COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
            COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
            COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
        ]);
        expect(lateRegistry.Get(COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS)).toBeDefined();

        // Reset global store and test Order B: Registry created FIRST, Common bootstraps SECOND
        const store = GetGlobalObjectStore();
        if (store) {
            delete store['___SINGLETON__RecordDigestSourceProviderRegistry'];
            delete store['___MJ_RECORD_DIGEST_PENDING_PROVIDERS__'];
            delete store['___MJ_RECORD_DIGEST_REGISTRY_HOOK_INSTALLED__'];
        }
        const earlyRegistry = RecordDigestSourceProviderRegistry.Instance;
        expect(earlyRegistry.List()).toHaveLength(0);
        RegisterCommonRecordDigestProviders();
        expect(earlyRegistry.List()).toHaveLength(4);
    });

    it('strips scripts, styles, iframes, and control chars linearly in SanitizeDigestEvidenceText', () => {
        const dirty = 'Hello <script type="text/javascript">evil()</script><style>body{}</style><b>ICF</b>\u0007 world';
        expect(SanitizeDigestEvidenceText(dirty)).toBe('Hello ICF world');
    });

    describe('MJ shared-digest audience rule parity, RLS-before-query gate, and counterpart entity checks', () => {
        it('mirrors MJ RecordDigestSecurityService helper parity (BuildAudiencePrincipal, EntityHasReadRLS fail-closed, Deny-wins, Encrypt, IS-A ParentEntityInfo walk)', () => {
            const readerRoleId = '11111111-1111-4111-8111-111111111111';
            const denyRoleId = '22222222-2222-4222-8222-222222222222';
            const mockProvider = {
                Roles: [
                    { ID: readerRoleId, Name: 'UI' },
                    { ID: denyRoleId, Name: 'RestrictedReader' },
                ],
            } as unknown as IMetadataProvider;

            expect(BuildDigestAudiencePrincipal('', mockProvider)).toBeNull();
            expect(BuildDigestAudiencePrincipal('99999999-9999-4999-8999-999999999999', mockProvider)).toBeNull();
            const audienceUser = BuildDigestAudiencePrincipal(readerRoleId, mockProvider);
            expect(audienceUser).not.toBeNull();
            expect(audienceUser?.Type).toBe('User');
            expect(audienceUser?.UserRoles?.length).toBe(1);

            // Missing entity or unloaded/empty Permissions fails closed
            expect(EntityHasReadRLSOrUnloadedPermissions(null)).toBe(true);
            expect(EntityHasReadRLSOrUnloadedPermissions(makeMockEntity('MJ_BizApps_Common: Activities', { permissions: [] }))).toBe(true);
            expect(EntityHasReadRLSOrUnloadedPermissions(makeMockEntity('MJ_BizApps_Common: Relationships', { readRLSFilterID: null }))).toBe(false);
            expect(EntityHasReadRLSOrUnloadedPermissions(makeMockEntity('MJ_BizApps_Common: Activities', { readRLSFilterID: 'A1111111-1111-4111-8111-111111111111' }))).toBe(true);

            // Audience lacks CanRead even when BuildUser is Owner -> returns null
            const ownerUser = { ID: 'owner-1', Type: 'Owner', UserRoles: [] } as unknown as UserInfo;
            const ownerOnlyEntity = makeMockEntity('MJ_BizApps_Common: Relationships', {
                canReadForUser: (u) => u.Type === 'Owner',
            });
            expect(
                ProjectDigestRowForBuildAndAudience(mockProvider, ownerOnlyEntity, { ID: 'r-1', Title: 'Secret' }, ownerUser, audienceUser),
            ).toBeNull();

            // Multi-role Deny-wins (case-insensitive 'deny'), Encrypt: true, and IS-A ParentEntityInfo walk (cycle-guarded)
            const multiRoleBuildUser = {
                ID: 'user-multi',
                Type: 'User',
                UserRoles: [
                    { RoleID: readerRoleId, Role: 'UI' },
                    { RoleID: denyRoleId, Role: 'RestrictedReader' },
                ],
            } as unknown as UserInfo;

            const parentEntity: Record<string, unknown> = {
                ID: 'E0000000-0000-4000-8000-000000000001',
                Name: 'ParentContacts',
                Fields: [
                    { Name: 'ParentTaxID', CodeName: 'ParentTaxID', Encrypt: true, FieldPermissions: [] },
                    {
                        Name: 'ParentSecretNote',
                        CodeName: 'ParentSecretNote',
                        Encrypt: false,
                        FieldPermissions: [{ RoleID: denyRoleId, ReadAccess: 'DENY' }],
                    },
                ],
                ParentEntityInfo: null,
            };
            const childEntity = {
                ID: 'E0000000-0000-4000-8000-000000000002',
                Name: 'Contacts',
                EnableFieldLevelSecurity: true,
                Fields: [
                    { Name: 'ID', CodeName: 'ID', Encrypt: false, FieldPermissions: [] },
                    { Name: 'FullName', CodeName: 'FullName', Encrypt: false, FieldPermissions: [] },
                    { Name: 'SSN', CodeName: 'SSN', Encrypt: true, FieldPermissions: [] },
                    {
                        Name: 'Compensation',
                        CodeName: 'Compensation',
                        Encrypt: false,
                        FieldPermissions: [
                            { RoleID: readerRoleId, ReadAccess: 'Allow' },
                            { RoleID: denyRoleId, ReadAccess: 'deny' },
                        ],
                    },
                ],
                ParentEntityInfo: parentEntity,
                GetUserPermisions: () => ({ CanRead: true }),
            } as unknown as EntityInfo;
            parentEntity['ParentEntityInfo'] = childEntity;

            const projected = ProjectDigestRowForBuildAndAudience(
                mockProvider,
                childEntity,
                {
                    ID: 'c-1',
                    FullName: 'Amelie Laurent',
                    SSN: '123-45-6789',
                    Compensation: 250000,
                    ParentTaxID: 'TAX-99',
                    ParentSecretNote: 'Private parent note',
                },
                multiRoleBuildUser,
                audienceUser,
            );
            expect(projected).not.toBeNull();
            expect(projected?.['FullName']).toBe('Amelie Laurent');
            expect(projected).not.toHaveProperty('SSN');
            expect(projected).not.toHaveProperty('Compensation');
            expect(projected).not.toHaveProperty('ParentTaxID');
            expect(projected).not.toHaveProperty('ParentSecretNote');
        });

        it('skips Activities before issuing any RunView query when Activities or Activity Links carry ReadRLSFilterID or unloaded permissions', async () => {
            for (const caseEntities of [
                {
                    'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
                    'MJ_BizApps_Common: Activities': makeMockEntity('MJ_BizApps_Common: Activities', { readRLSFilterID: 'F1111111-1111-4111-8111-111111111111' }),
                    'MJ_BizApps_Common: Activity Links': makeMockEntity('MJ_BizApps_Common: Activity Links'),
                },
                {
                    'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
                    'MJ_BizApps_Common: Activities': makeMockEntity('MJ_BizApps_Common: Activities'),
                    'MJ_BizApps_Common: Activity Links': makeMockEntity('MJ_BizApps_Common: Activity Links', { readRLSFilterID: 'F2222222-2222-4222-8222-222222222222' }),
                },
                {
                    'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
                    'MJ_BizApps_Common: Activities': makeMockEntity('MJ_BizApps_Common: Activities', { permissions: [] }),
                    'MJ_BizApps_Common: Activity Links': makeMockEntity('MJ_BizApps_Common: Activity Links'),
                },
            ]) {
                runViewMock.mockClear();
                const res = await new CommonPartyActivitiesDigestProvider().Collect(
                    makeContext({
                        TargetEntityName: 'MJ_BizApps_Common: Organizations',
                        TargetRecordID: ORG_CROWFEATHER_ID,
                        Provider: makeMockProvider(caseEntities),
                        Source: {
                            SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
                            OwnerApp: COMMON_DIGEST_OWNER_APP,
                            Kind: 'Plugin',
                            ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES,
                            TrustTier: 'High',
                            Enabled: true,
                        },
                    }),
                );
                expect(res.Evidence).toEqual([]);
                expect(res.RecordsExamined).toBe(0);
                expect(runViewMock).not.toHaveBeenCalled();
            }
        });

        it('enforces counterpart entity read/RLS checks on common.org.people, common.org.relationships, and common.person.relationships', async () => {
            // 1. common.org.people skips with 0 queries when People has ReadRLSFilterID
            runViewMock.mockClear();
            const orgPeopleRes = await new CommonOrgPeopleDigestProvider().Collect(
                makeContext({
                    TargetEntityName: 'MJ_BizApps_Common: Organizations',
                    TargetRecordID: ORG_CROWFEATHER_ID,
                    Provider: makeMockProvider({
                        'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations'),
                        'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
                        'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People', { readRLSFilterID: 'F3333333-3333-4333-8333-333333333333' }),
                    }),
                    Source: {
                        SourceKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE,
                        OwnerApp: COMMON_DIGEST_OWNER_APP,
                        Kind: 'Plugin',
                        ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE,
                        TrustTier: 'High',
                        Enabled: true,
                    },
                }),
            );
            expect(orgPeopleRes.Evidence).toEqual([]);
            expect(runViewMock).not.toHaveBeenCalled();

            // 2. common.org.relationships skips with 0 queries when Organizations has ReadRLSFilterID
            runViewMock.mockClear();
            const orgRelsRes = await new CommonOrgRelationshipsDigestProvider().Collect(
                makeContext({
                    TargetEntityName: 'MJ_BizApps_Common: Organizations',
                    TargetRecordID: ORG_CROWFEATHER_ID,
                    Provider: makeMockProvider({
                        'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations', { readRLSFilterID: 'F4444444-4444-4444-8444-444444444444' }),
                        'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
                    }),
                    Source: {
                        SourceKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
                        OwnerApp: COMMON_DIGEST_OWNER_APP,
                        Kind: 'Plugin',
                        ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS,
                        TrustTier: 'High',
                        Enabled: true,
                    },
                }),
            );
            expect(orgRelsRes.Evidence).toEqual([]);
            expect(runViewMock).not.toHaveBeenCalled();

            // 3. common.person.relationships drops Organization-counterpart rows when Organizations has ReadRLSFilterID
            runViewMock.mockReset();
            runViewMock.mockResolvedValueOnce({
                Success: true,
                Results: [
                    {
                        ID: REL_ELENA_EMP_ID,
                        RelationshipType: 'Employment',
                        FromPersonID: PERSON_ELENA_ID,
                        ToOrganizationID: ORG_CROWFEATHER_ID,
                        ToOrganization: 'Hidden Org Name',
                        Status: 'Active',
                        __mj_UpdatedAt: '2026-04-12T16:30:00Z',
                    },
                ],
                RowCount: 1,
                TotalRowCount: 1,
                ExecutionTime: 1,
                ErrorMessage: '',
            });
            const personRelRes = await new CommonPersonRelationshipsDigestProvider().Collect(
                makeContext({
                    TargetEntityName: 'MJ_BizApps_Common: People',
                    TargetRecordID: PERSON_ELENA_ID,
                    Provider: makeMockProvider({
                        'MJ_BizApps_Common: People': makeMockEntity('MJ_BizApps_Common: People'),
                        'MJ_BizApps_Common: Organizations': makeMockEntity('MJ_BizApps_Common: Organizations', { readRLSFilterID: 'F5555555-5555-4555-8555-555555555555' }),
                        'MJ_BizApps_Common: Relationships': makeMockEntity('MJ_BizApps_Common: Relationships'),
                    }),
                    Source: {
                        SourceKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                        OwnerApp: COMMON_DIGEST_OWNER_APP,
                        Kind: 'Plugin',
                        ProviderKey: COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS,
                        TrustTier: 'High',
                        ConfigurationJSON: JSON.stringify({ includeJobFunctions: false, includePrimaryContactMethods: false }),
                        Enabled: true,
                    },
                }),
            );
            expect(personRelRes.Evidence).toEqual([]);
        });
    });
});

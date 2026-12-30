/**
 * @fileoverview Core BizApps Common Record Digest source providers (`common.person.relationships`,
 * `common.party.activities`, `common.org.people`, `common.org.relationships`) with strict
 * builder ∩ audience RLS/FLS framing, cumulative examined-record budgets, centralized deadline
 * enforcement, local-vs-global limit separation, knowledge-cutoff filtering, linear-time
 * untrusted text sanitization, and startup-order-independent registry wiring.
 * @module @mj-biz-apps/common-server
 */

import { createHash } from 'node:crypto';
import {
    ProjectEntityValuesForUser,
    RunView,
    type EntityInfo,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    GetGlobalObjectStore,
    IsValidUUID,
    NormalizeUUID,
    SafeJSONParse,
    UUIDsEqual,
} from '@memberjunction/global';

export type RecordDigestSourceKindLike = 'ForeignKey' | 'Graph' | 'Semantic' | 'Web' | 'Plugin';
export type RecordDigestTrustTierLike = 'High' | 'Medium' | 'Low' | 'External' | 'First Person';
export type RecordDigestIdentityStatusLike = 'Internal' | 'Confirmed' | 'User Confirmed' | 'Held' | 'Rejected';
export type RecordDigestLimitReasonLike = 'None' | 'Cost Cap' | 'Time Limit' | 'Depth Limit' | 'Record Limit';
export type RecordDigestEpochScopeKindLike =
    | 'Global'
    | 'Entity'
    | 'Role'
    | 'App'
    | 'Source'
    | 'Subject'
    | 'Consent'
    | 'License'
    | 'Purpose';

export interface RecordDigestBuildLimitsLike {
    MaxCostUSD: number;
    MaxDurationSeconds: number;
    MaxDepth: number;
    MaxRecords: number;
    IdentityMatchThreshold: number;
}

export interface RecordDigestProfileInputLike {
    Purpose: string;
    ReaderRoleID: string;
    ExcludedEntityNames?: readonly string[];
    ExcludedRecordIDs?: readonly string[];
    ExcludedSourceKeys?: readonly string[];
    KnowledgeCutoffISO?: string | null;
    SecurityPartition?: string | null;
}

export interface RecordDigestTypeSourceLike {
    SourceKey: string;
    OwnerApp: string;
    Kind: RecordDigestSourceKindLike;
    ProviderKey?: string | null;
    ProviderVersion?: string | null;
    SourceEntityID?: string | null;
    PathExpression?: string | null;
    FilterExpression?: string | null;
    AllowedFieldsJSON?: string | null;
    TrustTier: RecordDigestTrustTierLike;
    IdentityThreshold?: number | null;
    MaxRecords?: number | null;
    MaxDepth?: number | null;
    MaxCostUSD?: number | null;
    ConfigurationJSON?: string | null;
    Enabled: boolean;
}

export interface RecordDigestTypeLike {
    ID: string;
    TypeKey: string;
    Name: string;
    Purpose: string;
    OwnerApp: string;
}

export interface RecordDigestEvidenceItemLike {
    EvidenceID: string;
    SourceKey: string;
    SourceKind: RecordDigestSourceKindLike;
    OwnerApp: string;
    SourceEntityID?: string | null;
    SourceEntityName?: string | null;
    SourceRecordID?: string | null;
    SourceURI?: string | null;
    EvidenceLocator: string;
    Title: string;
    ExcerptText: string;
    SourceDateISO?: string | null;
    ObservedAtISO: string;
    TrustTier: RecordDigestTrustTierLike;
    IdentityStatus: RecordDigestIdentityStatusLike;
    ConfidenceScore: number;
    AccessRuleLabel: string;
    ContentFingerprint: string;
    ConflictGroup?: string | null;
    Metadata?: Record<string, unknown>;
}

export interface RecordDigestDisambiguationCandidateLike {
    CandidateID: string;
    DisplayName: string;
    SourceKey: string;
    SourceURI?: string | null;
    MatchScore: number;
    Threshold: number;
    Reason: string;
    ExcerptPreview: string;
    Status: 'Pending' | 'ConfirmedSame' | 'ConfirmedDifferent';
    ResolvedByUserID?: string | null;
    ResolvedAtISO?: string | null;
    ResolutionNotes?: string | null;
}

export interface RecordDigestRevocationDependencyLike {
    ScopeKind: RecordDigestEpochScopeKindLike;
    ScopeKey: string;
}

export interface RecordDigestSourceEstimateLike {
    EstimatedCostUSD: number;
    EstimatedRecords: number;
    MaxPossibleCostUSD: number;
}

export interface RecordDigestSourceValidationResultLike {
    Valid: boolean;
    Errors: string[];
}

export interface RecordDigestCollectionContextLike {
    DigestType: RecordDigestTypeLike;
    Source: RecordDigestTypeSourceLike;
    TargetEntityID: string;
    TargetEntityName: string;
    TargetRecordID: string;
    TargetRecordFields: Record<string, unknown>;
    BuildUser: UserInfo;
    ReaderRoleID: string;
    Provider: IMetadataProvider;
    Limits: RecordDigestBuildLimitsLike;
    RemainingCostUSD: number;
    RemainingRecords: number;
    DeadlineEpochMs: number;
    Profile: RecordDigestProfileInputLike;
    AllowedFields: readonly string[];
}

export interface RecordDigestCollectionResultLike {
    Evidence: RecordDigestEvidenceItemLike[];
    HeldCandidates: RecordDigestDisambiguationCandidateLike[];
    CostUSD: number;
    RecordsExamined: number;
    LimitHit?: RecordDigestLimitReasonLike | null;
    RevocationDependencies?: RecordDigestRevocationDependencyLike[];
    Checkpoint?: Record<string, unknown> | null;
}

/**
 * Structural contract identical to `@memberjunction/record-digests-base`'s
 * `IRecordDigestSourceProvider`, enabling OpenApps to compile cleanly against published MJ
 * while registering directly into live `RecordDigestSourceProviderRegistry` instances.
 */
export interface RecordDigestSourceProviderContract {
    readonly ProviderKey: string;
    readonly ProviderVersion: string;
    readonly SupportedKinds: readonly RecordDigestSourceKindLike[];

    ValidateConfiguration(source: RecordDigestTypeSourceLike): RecordDigestSourceValidationResultLike;
    Estimate?(context: RecordDigestCollectionContextLike): Promise<RecordDigestSourceEstimateLike>;
    Collect(context: RecordDigestCollectionContextLike): Promise<RecordDigestCollectionResultLike>;
}

export interface RecordDigestSourceProviderRegistryLike {
    Register(
        provider: RecordDigestSourceProviderContract,
        options?: { IsDefaultForKinds?: boolean },
    ): void;
    Get?(providerKey: string): RecordDigestSourceProviderContract | undefined;
    Has?(providerKey: string): boolean;
    List?(): RecordDigestSourceProviderContract[];
    ResolveForSource?(source: RecordDigestTypeSourceLike): RecordDigestSourceProviderContract | undefined;
}

export const COMMON_DIGEST_OWNER_APP = 'BizApps Common';
export const COMMON_DIGEST_TYPE_KEYS = Object.freeze({
    PERSON_PROFESSIONAL: 'common.person.professional',
    ORGANIZATION_PROFILE: 'common.organization.profile',
} as const);

export const COMMON_DIGEST_PROVIDER_KEYS = Object.freeze({
    PERSON_RELATIONSHIPS: 'common.person.relationships',
    PARTY_ACTIVITIES: 'common.party.activities',
    ORG_PEOPLE: 'common.org.people',
    ORG_RELATIONSHIPS: 'common.org.relationships',
} as const);

const REGISTRY_SINGLETON_GLOBAL_KEY = '___SINGLETON__RecordDigestSourceProviderRegistry';
const PENDING_PROVIDERS_GLOBAL_KEY = '___MJ_RECORD_DIGEST_PENDING_PROVIDERS__';
const REGISTRY_HOOK_GLOBAL_KEY = '___MJ_RECORD_DIGEST_REGISTRY_HOOK_INSTALLED__';

const ENTITY_PEOPLE = 'MJ_BizApps_Common: People';
const ENTITY_ORGANIZATIONS = 'MJ_BizApps_Common: Organizations';
const ENTITY_RELATIONSHIPS = 'MJ_BizApps_Common: Relationships';
const ENTITY_ACTIVITIES = 'MJ_BizApps_Common: Activities';
const ENTITY_ACTIVITY_LINKS = 'MJ_BizApps_Common: Activity Links';
const ENTITY_PERSON_JOB_FUNCTIONS = 'MJ_BizApps_Common: Person Job Functions';
const ENTITY_CONTACT_METHODS = 'MJ_BizApps_Common: Contact Methods';

const HARD_SOURCE_ROW_CAP = 50;
const DEFAULT_MAX_EXCERPT_CHARS = 1_200;
const DEFAULT_ACTIVITY_LOOKBACK_DAYS = 365;
const MAX_ACTIVITY_LOOKBACK_DAYS = 3_650;
const MS_PER_DAY = 86_400_000;
const MAX_CONTACT_METHODS_PER_PERSON = 3;
const MAX_JOB_FUNCTIONS_PER_PERSON = 5;

const RELATIONSHIP_SELECT_FIELDS: readonly string[] = [
    'ID',
    'RelationshipType',
    'FromPersonID',
    'FromPerson',
    'FromOrganizationID',
    'FromOrganization',
    'ToPersonID',
    'ToPerson',
    'ToOrganizationID',
    'ToOrganization',
    'Title',
    'StartDate',
    'EndDate',
    'Status',
    'JobFunction',
    'SeniorityLevel',
    'DisplayName',
    '__mj_UpdatedAt',
];

const ACTIVITY_SELECT_FIELDS: readonly string[] = [
    'ID',
    'ActivityType',
    'StartedAt',
    'EndedAt',
    'Title',
    'Description',
    'Direction',
    'Status',
    'Outcome',
    'Visibility',
    'Source',
    'SentimentScore',
    '__mj_UpdatedAt',
];

const JOB_FUNCTION_SAFE_FIELDS: readonly string[] = [
    'ID',
    'JobFunction',
    'Sequence',
    'Source',
    'Confidence',
    '__mj_UpdatedAt',
];

const CONTACT_METHOD_SAFE_FIELDS: readonly string[] = [
    'ID',
    'ContactType',
    'Value',
    'Label',
    'IsPrimary',
    '__mj_UpdatedAt',
];

interface PersonRelationshipsConfig {
    includeJobFunctions?: boolean;
    includePrimaryContactMethods?: boolean;
}

interface PartyActivitiesConfig {
    partyEntityName?: string;
    lookbackDays?: number;
    excludePrivateVisibility?: boolean;
}

interface OrgPeopleConfig {
    activeFirst?: boolean;
}

interface EffectiveBudget {
    SourceCap: number;
    GlobalRemaining: number;
    MaxDepth: number;
    LimitHit: RecordDigestLimitReasonLike | null;
}

function stripHtmlBlock(input: string, tagName: string): string {
    const lower = input.toLowerCase();
    const openPrefix = `<${tagName}`;
    const closePrefix = `</${tagName}`;
    let out = '';
    let cursor = 0;
    while (cursor < input.length) {
        const start = lower.indexOf(openPrefix, cursor);
        if (start === -1) {
            out += input.slice(cursor);
            break;
        }
        const afterOpen = lower[start + openPrefix.length] ?? '';
        const isBoundary = afterOpen === '' || afterOpen === '>' || afterOpen === '/' || /\s/.test(afterOpen);
        if (!isBoundary) {
            out += input.slice(cursor, start + openPrefix.length);
            cursor = start + openPrefix.length;
            continue;
        }
        out += input.slice(cursor, start) + ' ';
        const openEnd = lower.indexOf('>', start + openPrefix.length);
        if (openEnd === -1) {
            break;
        }
        let searchFrom = openEnd + 1;
        let closeEnd = -1;
        while (searchFrom < lower.length) {
            const closeStart = lower.indexOf(closePrefix, searchFrom);
            if (closeStart === -1) {
                break;
            }
            const nextCh = lower[closeStart + closePrefix.length] ?? '';
            if (nextCh === '>' || /\s/.test(nextCh)) {
                const gt = lower.indexOf('>', closeStart + closePrefix.length);
                closeEnd = gt === -1 ? lower.length : gt + 1;
                break;
            }
            searchFrom = closeStart + closePrefix.length;
        }
        if (closeEnd === -1) {
            break;
        }
        cursor = closeEnd;
    }
    return out;
}

function stripHtmlTagsLinear(input: string): string {
    let out = '';
    let insideTag = false;
    for (let i = 0; i < input.length; i++) {
        const ch = input[i];
        if (!insideTag && ch === '<') {
            insideTag = true;
            out += ' ';
        } else if (insideTag && ch === '>') {
            insideTag = false;
        } else if (!insideTag) {
            out += ch;
        }
    }
    return out;
}

/** Linear-time, ReDoS-safe untrusted evidence text sanitizer matching core Record Digests. */
export function SanitizeDigestEvidenceText(
    rawText: string,
    maxChars: number = DEFAULT_MAX_EXCERPT_CHARS,
): string {
    if (!rawText) {
        return '';
    }
    const withoutBlocks = stripHtmlBlock(stripHtmlBlock(stripHtmlBlock(rawText, 'script'), 'style'), 'iframe');
    const stripped = stripHtmlTagsLinear(withoutBlocks)
        .replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F\u007F]/g, '')
        .replace(/\s+/g, ' ')
        .trim();
    if (stripped.length <= maxChars) {
        return stripped;
    }
    return stripped.slice(0, Math.max(0, maxChars - 1)).trimEnd() + '…';
}

function computeContentFingerprint(locator: string, excerpt: string, sourceDateISO?: string | null): string {
    return createHash('sha256')
        .update(`${locator}\n${excerpt}\n${sourceDateISO ?? ''}`, 'utf8')
        .digest('hex');
}

function parseDateISO(value: unknown): string | null {
    if (value == null) {
        return null;
    }
    const d = value instanceof Date ? value : new Date(String(value));
    return Number.isNaN(d.getTime()) ? null : d.toISOString();
}

function isAfterCutoff(dateISO: string | null, cutoffISO: string | null | undefined): boolean {
    if (!dateISO || !cutoffISO) {
        return false;
    }
    const d = Date.parse(dateISO);
    const cutoff = Date.parse(cutoffISO);
    if (Number.isNaN(d) || Number.isNaN(cutoff)) {
        return false;
    }
    return d > cutoff;
}

function isDeadlineExpired(context: RecordDigestCollectionContextLike): boolean {
    return Date.now() > context.DeadlineEpochMs;
}

function resolveEffectiveBudget(context: RecordDigestCollectionContextLike): EffectiveBudget {
    if (isDeadlineExpired(context)) {
        return { SourceCap: 0, GlobalRemaining: 0, MaxDepth: 0, LimitHit: 'Time Limit' };
    }
    const maxDepth = Math.min(
        context.Source.MaxDepth ?? context.Limits.MaxDepth,
        context.Limits.MaxDepth,
    );
    if (maxDepth < 1) {
        return { SourceCap: 0, GlobalRemaining: 0, MaxDepth: 0, LimitHit: 'Depth Limit' };
    }
    const globalRemaining = Math.max(0, Math.floor(context.RemainingRecords));
    if (globalRemaining <= 0) {
        return { SourceCap: 0, GlobalRemaining: 0, MaxDepth: maxDepth, LimitHit: 'Record Limit' };
    }
    const sourceMax = context.Source.MaxRecords != null
        ? Math.max(0, Math.floor(context.Source.MaxRecords))
        : globalRemaining;
    const sourceCap = Math.min(sourceMax, globalRemaining, HARD_SOURCE_ROW_CAP);
    // Local source MaxRecords === 0 skips this source without aborting sibling sources (H4).
    return { SourceCap: sourceCap, GlobalRemaining: globalRemaining, MaxDepth: maxDepth, LimitHit: null };
}

/**
 * Only signal global `'Record Limit'` when the shared build allowance (`GlobalRemaining`)
 * has been exhausted — hitting a smaller per-source `Source.MaxRecords` cap MUST return
 * `null` so `RecordDigestEngine` continues executing sibling sources (H4).
 */
function resolvePostCollectionLimitHit(
    timeExpired: boolean,
    examined: number,
    budget: EffectiveBudget,
): RecordDigestLimitReasonLike | null {
    if (timeExpired) {
        return 'Time Limit';
    }
    if (examined >= budget.GlobalRemaining) {
        return 'Record Limit';
    }
    return null;
}

function isEntityExcluded(entityName: string, context: RecordDigestCollectionContextLike): boolean {
    const normalized = entityName.trim().toLowerCase();
    return Boolean(
        context.Profile.ExcludedEntityNames?.some((e) => e.trim().toLowerCase() === normalized),
    );
}

function isRecordExcluded(recordId: string | null | undefined, context: RecordDigestCollectionContextLike): boolean {
    if (!recordId) {
        return false;
    }
    return Boolean(
        context.Profile.ExcludedRecordIDs?.some((excluded) => UUIDsEqual(excluded, recordId)),
    );
}

function resolveReadableEntity(
    provider: IMetadataProvider,
    entityName: string,
    buildUser: UserInfo,
): EntityInfo | null {
    const entity = provider.EntityByName(entityName);
    if (!entity) {
        return null;
    }
    if (!entity.GetUserPermisions(buildUser).CanRead) {
        return null;
    }
    return entity;
}

function projectAllowedFields(
    provider: IMetadataProvider,
    entity: EntityInfo,
    rawRow: Record<string, unknown>,
    buildUser: UserInfo,
    allowedFields: readonly string[],
): Record<string, unknown> {
    const flsProjected = ProjectEntityValuesForUser(provider, entity, rawRow, buildUser) ?? {};
    if (!allowedFields || allowedFields.length === 0) {
        return flsProjected;
    }
    const allowSet = new Set(allowedFields.map((f) => f.trim().toLowerCase()));
    const filtered: Record<string, unknown> = {};
    for (const [key, value] of Object.entries(flsProjected)) {
        if (allowSet.has(key.toLowerCase())) {
            filtered[key] = value;
        }
    }
    return filtered;
}

function nonEmptyString(value: unknown): string | null {
    if (value == null) {
        return null;
    }
    const s = String(value).trim();
    return s.length > 0 ? s : null;
}

function formatDateSpan(start: unknown, end: unknown): string | null {
    const s = parseDateISO(start)?.slice(0, 10) ?? null;
    const e = parseDateISO(end)?.slice(0, 10) ?? null;
    if (s && e) {
        return `${s} to ${e}`;
    }
    if (s) {
        return `since ${s}`;
    }
    if (e) {
        return `through ${e}`;
    }
    return null;
}

function buildRevocationDependencies(
    source: RecordDigestTypeSourceLike,
    entities: ReadonlyArray<EntityInfo | null>,
): RecordDigestRevocationDependencyLike[] {
    const deps: RecordDigestRevocationDependencyLike[] = [
        { ScopeKind: 'App', ScopeKey: source.OwnerApp || COMMON_DIGEST_OWNER_APP },
        { ScopeKind: 'Source', ScopeKey: source.SourceKey },
    ];
    const seenEntityKeys = new Set<string>();
    for (const entity of entities) {
        if (!entity) {
            continue;
        }
        const normalizedKey = NormalizeUUID(entity.ID);
        if (seenEntityKeys.has(normalizedKey)) {
            continue;
        }
        seenEntityKeys.add(normalizedKey);
        deps.push({ ScopeKind: 'Entity', ScopeKey: entity.ID });
    }
    return deps;
}

function parsePlainObjectConfig(rawJson: string | null | undefined): Record<string, unknown> | null {
    if (!rawJson?.trim()) {
        return {};
    }
    const parsed = SafeJSONParse<unknown>(rawJson);
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
        return null;
    }
    return parsed as Record<string, unknown>;
}

function isSupportedTargetEntity(targetEntityName: string, expectedEntityName: string): boolean {
    return targetEntityName.trim().toLowerCase() === expectedEntityName.trim().toLowerCase();
}

function assertRunViewSuccess(
    res: { Success: boolean; ErrorMessage?: string },
    entityName: string,
    sourceKey: string,
): void {
    if (!res.Success) {
        throw new Error(
            `Record Digest source '${sourceKey}' failed querying '${entityName}': ${res.ErrorMessage ?? 'unknown error'}`,
        );
    }
}

function toSqlIsoTimestamp(epochMs: number): string {
    return new Date(epochMs).toISOString();
}

/**
 * Collects verified professional relationships, job functions, and primary contact methods
 * for a `MJ_BizApps_Common: People` record under strict RLS/FLS, cumulative examined-record
 * accounting, and centralized deadline checks.
 */
export class CommonPersonRelationshipsDigestProvider implements RecordDigestSourceProviderContract {
    public readonly ProviderKey = COMMON_DIGEST_PROVIDER_KEYS.PERSON_RELATIONSHIPS;
    public readonly ProviderVersion = '1.0.0';
    public readonly SupportedKinds = ['Plugin'] as const;

    public ValidateConfiguration(source: RecordDigestTypeSourceLike): RecordDigestSourceValidationResultLike {
        const errors: string[] = [];
        const obj = parsePlainObjectConfig(source.ConfigurationJSON);
        if (!obj) {
            errors.push(`Source '${source.SourceKey}' ConfigurationJSON must be a JSON object.`);
            return { Valid: false, Errors: errors };
        }
        const allowedKeys = new Set(['includeJobFunctions', 'includePrimaryContactMethods']);
        for (const [k, v] of Object.entries(obj)) {
            if (!allowedKeys.has(k)) {
                errors.push(`Source '${source.SourceKey}' has unsupported configuration key '${k}'.`);
            } else if (typeof v !== 'boolean') {
                errors.push(`Source '${source.SourceKey}' configuration '${k}' must be a boolean.`);
            }
        }
        return { Valid: errors.length === 0, Errors: errors };
    }

    public async Estimate(context: RecordDigestCollectionContextLike): Promise<RecordDigestSourceEstimateLike> {
        const budget = resolveEffectiveBudget(context);
        return { EstimatedCostUSD: 0, EstimatedRecords: budget.SourceCap, MaxPossibleCostUSD: 0 };
    }

    public async Collect(context: RecordDigestCollectionContextLike): Promise<RecordDigestCollectionResultLike> {
        if (!isSupportedTargetEntity(context.TargetEntityName, ENTITY_PEOPLE)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        if (!IsValidUUID(context.TargetRecordID) || isRecordExcluded(context.TargetRecordID, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const budget = resolveEffectiveBudget(context);
        if (budget.LimitHit || budget.SourceCap <= 0) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: budget.LimitHit };
        }

        const config = (parsePlainObjectConfig(context.Source.ConfigurationJSON) ?? {}) as PersonRelationshipsConfig;
        const relEntity = isEntityExcluded(ENTITY_RELATIONSHIPS, context)
            ? null
            : resolveReadableEntity(context.Provider, ENTITY_RELATIONSHIPS, context.BuildUser);
        const jfEntity = config.includeJobFunctions !== false && !isEntityExcluded(ENTITY_PERSON_JOB_FUNCTIONS, context)
            ? resolveReadableEntity(context.Provider, ENTITY_PERSON_JOB_FUNCTIONS, context.BuildUser)
            : null;
        const cmEntity = config.includePrimaryContactMethods !== false && !isEntityExcluded(ENTITY_CONTACT_METHODS, context)
            ? resolveReadableEntity(context.Provider, ENTITY_CONTACT_METHODS, context.BuildUser)
            : null;

        const rv = RunView.FromMetadataProvider(context.Provider);
        const safeTargetId = EscapeSQLString(context.TargetRecordID);
        const observedAtISO = new Date().toISOString();
        const evidence: RecordDigestEvidenceItemLike[] = [];
        const revDeps = buildRevocationDependencies(context.Source, [relEntity, jfEntity, cmEntity]);
        let examined = 0;
        let timeExpired = false;

        if (relEntity && examined < budget.SourceCap) {
            if (isDeadlineExpired(context)) {
                timeExpired = true;
            } else {
                const remainingAllowance = budget.SourceCap - examined;
                const res = await rv.RunView<Record<string, unknown>>(
                    {
                        EntityName: ENTITY_RELATIONSHIPS,
                        Fields: [...RELATIONSHIP_SELECT_FIELDS],
                        ExtraFilter: `(FromPersonID = '${safeTargetId}' OR ToPersonID = '${safeTargetId}')`,
                        OrderBy: 'Status ASC, StartDate DESC, __mj_UpdatedAt DESC',
                        MaxRows: remainingAllowance,
                        CacheLocal: false,
                        ResultType: 'simple',
                    },
                    context.BuildUser,
                );
                if (isDeadlineExpired(context)) {
                    timeExpired = true;
                } else {
                    assertRunViewSuccess(res, ENTITY_RELATIONSHIPS, context.Source.SourceKey);
                    for (const raw of res.Results ?? []) {
                        if (isDeadlineExpired(context)) {
                            timeExpired = true;
                            break;
                        }
                        if (examined >= budget.SourceCap) {
                            break;
                        }
                        examined += 1;
                        const rowId = nonEmptyString(raw['ID']);
                        if (!rowId || isRecordExcluded(rowId, context)) {
                            continue;
                        }
                        if (
                            isRecordExcluded(nonEmptyString(raw['FromOrganizationID']), context) ||
                            isRecordExcluded(nonEmptyString(raw['ToOrganizationID']), context) ||
                            (nonEmptyString(raw['FromPersonID']) && !UUIDsEqual(String(raw['FromPersonID']), context.TargetRecordID) && isRecordExcluded(nonEmptyString(raw['FromPersonID']), context)) ||
                            (nonEmptyString(raw['ToPersonID']) && !UUIDsEqual(String(raw['ToPersonID']), context.TargetRecordID) && isRecordExcluded(nonEmptyString(raw['ToPersonID']), context))
                        ) {
                            continue;
                        }
                        const fields = projectAllowedFields(context.Provider, relEntity, raw, context.BuildUser, context.AllowedFields);
                        const sourceDateISO = parseDateISO(fields['__mj_UpdatedAt'] ?? fields['StartDate']);
                        if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                            continue;
                        }
                        const counterpart = resolvePersonRelationshipCounterpart(fields, context.TargetRecordID);
                        const relType = nonEmptyString(fields['RelationshipType']) ?? 'Relationship';
                        const title = nonEmptyString(fields['Title']);
                        const status = nonEmptyString(fields['Status']) ?? 'Active';
                        const jobFn = nonEmptyString(fields['JobFunction']);
                        const seniority = nonEmptyString(fields['SeniorityLevel']);
                        const span = formatDateSpan(fields['StartDate'], fields['EndDate']);

                        const parts: string[] = [
                            `${relType} with ${counterpart}`,
                            `status: ${status}`,
                        ];
                        if (title) parts.push(`title: ${title}`);
                        if (jobFn) parts.push(`function: ${jobFn}`);
                        if (seniority) parts.push(`seniority: ${seniority}`);
                        if (span) parts.push(`period: ${span}`);

                        const excerpt = SanitizeDigestEvidenceText(parts.join('; '));
                        if (!excerpt) {
                            continue;
                        }
                        const locator = `${ENTITY_RELATIONSHIPS}:${rowId}`;
                        evidence.push({
                            EvidenceID: `${context.Source.SourceKey}:rel:${rowId}`,
                            SourceKey: context.Source.SourceKey,
                            SourceKind: context.Source.Kind,
                            OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                            SourceEntityID: relEntity.ID,
                            SourceEntityName: relEntity.Name,
                            SourceRecordID: rowId,
                            EvidenceLocator: locator,
                            Title: SanitizeDigestEvidenceText(`${relType} — ${counterpart}`, 200),
                            ExcerptText: excerpt,
                            SourceDateISO: sourceDateISO,
                            ObservedAtISO: observedAtISO,
                            TrustTier: context.Source.TrustTier,
                            IdentityStatus: 'Internal',
                            ConfidenceScore: 1.0,
                            AccessRuleLabel: 'BizApps Common Relationship (RLS + FLS)',
                            ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
                        });
                    }
                }
            }
        }

        if (jfEntity && !timeExpired && examined < budget.SourceCap) {
            const remainingForJf = Math.min(MAX_JOB_FUNCTIONS_PER_PERSON, budget.SourceCap - examined);
            if (isDeadlineExpired(context)) {
                timeExpired = true;
            } else if (remainingForJf > 0) {
                const jfRes = await rv.RunView<Record<string, unknown>>(
                    {
                        EntityName: ENTITY_PERSON_JOB_FUNCTIONS,
                        Fields: [...JOB_FUNCTION_SAFE_FIELDS],
                        ExtraFilter: `PersonID = '${safeTargetId}'`,
                        OrderBy: 'Sequence ASC',
                        MaxRows: remainingForJf,
                        CacheLocal: false,
                        ResultType: 'simple',
                    },
                    context.BuildUser,
                );
                if (isDeadlineExpired(context)) {
                    timeExpired = true;
                } else {
                    assertRunViewSuccess(jfRes, ENTITY_PERSON_JOB_FUNCTIONS, context.Source.SourceKey);
                    for (const raw of jfRes.Results ?? []) {
                        if (isDeadlineExpired(context)) {
                            timeExpired = true;
                            break;
                        }
                        if (examined >= budget.SourceCap) {
                            break;
                        }
                        examined += 1;
                        const rowId = nonEmptyString(raw['ID']);
                        if (!rowId || isRecordExcluded(rowId, context)) {
                            continue;
                        }
                        const fields = projectAllowedFields(context.Provider, jfEntity, raw, context.BuildUser, JOB_FUNCTION_SAFE_FIELDS);
                        const sourceDateISO = parseDateISO(fields['__mj_UpdatedAt']);
                        if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                            continue;
                        }
                        const jobFn = nonEmptyString(fields['JobFunction']);
                        if (!jobFn) {
                            continue;
                        }
                        const sourceLabel = nonEmptyString(fields['Source']);
                        const confidence = fields['Confidence'] != null ? Number(fields['Confidence']) : null;
                        const parts = [`Job function: ${jobFn}`];
                        if (sourceLabel) parts.push(`source: ${sourceLabel}`);
                        if (confidence != null && Number.isFinite(confidence)) parts.push(`confidence: ${confidence.toFixed(2)}`);
                        const excerpt = SanitizeDigestEvidenceText(parts.join('; '));
                        const locator = `${ENTITY_PERSON_JOB_FUNCTIONS}:${rowId}`;
                        evidence.push({
                            EvidenceID: `${context.Source.SourceKey}:jf:${rowId}`,
                            SourceKey: context.Source.SourceKey,
                            SourceKind: context.Source.Kind,
                            OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                            SourceEntityID: jfEntity.ID,
                            SourceEntityName: jfEntity.Name,
                            SourceRecordID: rowId,
                            EvidenceLocator: locator,
                            Title: SanitizeDigestEvidenceText(`Job Function — ${jobFn}`, 200),
                            ExcerptText: excerpt,
                            SourceDateISO: sourceDateISO,
                            ObservedAtISO: observedAtISO,
                            TrustTier: context.Source.TrustTier,
                            IdentityStatus: 'Internal',
                            ConfidenceScore: 1.0,
                            AccessRuleLabel: 'BizApps Common Job Function (RLS + FLS)',
                            ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
                        });
                    }
                }
            }
        }

        if (cmEntity && !timeExpired && examined < budget.SourceCap) {
            const remainingForCm = Math.min(MAX_CONTACT_METHODS_PER_PERSON, budget.SourceCap - examined);
            if (isDeadlineExpired(context)) {
                timeExpired = true;
            } else if (remainingForCm > 0) {
                const cmRes = await rv.RunView<Record<string, unknown>>(
                    {
                        EntityName: ENTITY_CONTACT_METHODS,
                        Fields: [...CONTACT_METHOD_SAFE_FIELDS],
                        ExtraFilter: `PersonID = '${safeTargetId}' AND IsPrimary = 1`,
                        OrderBy: 'IsPrimary DESC, __mj_UpdatedAt DESC',
                        MaxRows: remainingForCm,
                        CacheLocal: false,
                        ResultType: 'simple',
                    },
                    context.BuildUser,
                );
                if (isDeadlineExpired(context)) {
                    timeExpired = true;
                } else {
                    assertRunViewSuccess(cmRes, ENTITY_CONTACT_METHODS, context.Source.SourceKey);
                    for (const raw of cmRes.Results ?? []) {
                        if (isDeadlineExpired(context)) {
                            timeExpired = true;
                            break;
                        }
                        if (examined >= budget.SourceCap) {
                            break;
                        }
                        examined += 1;
                        const rowId = nonEmptyString(raw['ID']);
                        if (!rowId || isRecordExcluded(rowId, context)) {
                            continue;
                        }
                        const fields = projectAllowedFields(context.Provider, cmEntity, raw, context.BuildUser, CONTACT_METHOD_SAFE_FIELDS);
                        const sourceDateISO = parseDateISO(fields['__mj_UpdatedAt']);
                        if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                            continue;
                        }
                        const contactType = nonEmptyString(fields['ContactType']) ?? 'Contact';
                        const value = nonEmptyString(fields['Value']);
                        if (!value) {
                            continue;
                        }
                        const label = nonEmptyString(fields['Label']);
                        const excerpt = SanitizeDigestEvidenceText(
                            `Primary ${contactType}${label ? ` (${label})` : ''}: ${value}`,
                        );
                        const locator = `${ENTITY_CONTACT_METHODS}:${rowId}`;
                        evidence.push({
                            EvidenceID: `${context.Source.SourceKey}:cm:${rowId}`,
                            SourceKey: context.Source.SourceKey,
                            SourceKind: context.Source.Kind,
                            OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                            SourceEntityID: cmEntity.ID,
                            SourceEntityName: cmEntity.Name,
                            SourceRecordID: rowId,
                            EvidenceLocator: locator,
                            Title: SanitizeDigestEvidenceText(`Primary ${contactType}`, 200),
                            ExcerptText: excerpt,
                            SourceDateISO: sourceDateISO,
                            ObservedAtISO: observedAtISO,
                            TrustTier: context.Source.TrustTier,
                            IdentityStatus: 'Internal',
                            ConfidenceScore: 1.0,
                            AccessRuleLabel: 'BizApps Common Contact Method (RLS + FLS)',
                            ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
                        });
                    }
                }
            }
        }

        return {
            Evidence: evidence,
            HeldCandidates: [],
            CostUSD: 0,
            RecordsExamined: examined,
            LimitHit: resolvePostCollectionLimitHit(timeExpired, examined, budget),
            RevocationDependencies: revDeps,
        };
    }
}

function resolvePersonRelationshipCounterpart(fields: Record<string, unknown>, targetPersonId: string): string {
    const fromOrg = nonEmptyString(fields['FromOrganization']);
    const toOrg = nonEmptyString(fields['ToOrganization']);
    if (toOrg) return toOrg;
    if (fromOrg) return fromOrg;

    const fromPersonId = nonEmptyString(fields['FromPersonID']);
    const toPersonId = nonEmptyString(fields['ToPersonID']);
    if (fromPersonId && UUIDsEqual(fromPersonId, targetPersonId)) {
        return nonEmptyString(fields['ToPerson']) ?? nonEmptyString(fields['DisplayName']) ?? 'Affiliated Party';
    }
    if (toPersonId && UUIDsEqual(toPersonId, targetPersonId)) {
        return nonEmptyString(fields['FromPerson']) ?? nonEmptyString(fields['DisplayName']) ?? 'Affiliated Party';
    }
    return nonEmptyString(fields['DisplayName']) ?? 'Affiliated Party';
}

/**
 * Collects recent non-private `MJ_BizApps_Common: Activities` linked to a target Person or
 * Organization via `MJ_BizApps_Common: Activity Links` (matching both `RecordUUID` and `RecordID`),
 * applying SQL date-window predicates, cumulative examined-record budgets, and strict deadline checks.
 */
export class CommonPartyActivitiesDigestProvider implements RecordDigestSourceProviderContract {
    public readonly ProviderKey = COMMON_DIGEST_PROVIDER_KEYS.PARTY_ACTIVITIES;
    public readonly ProviderVersion = '1.0.0';
    public readonly SupportedKinds = ['Plugin'] as const;

    public ValidateConfiguration(source: RecordDigestTypeSourceLike): RecordDigestSourceValidationResultLike {
        const errors: string[] = [];
        const obj = parsePlainObjectConfig(source.ConfigurationJSON);
        if (!obj) {
            errors.push(`Source '${source.SourceKey}' ConfigurationJSON must be a JSON object.`);
            return { Valid: false, Errors: errors };
        }
        const allowedKeys = new Set(['partyEntityName', 'lookbackDays', 'excludePrivateVisibility']);
        for (const [k, v] of Object.entries(obj)) {
            if (!allowedKeys.has(k)) {
                errors.push(`Source '${source.SourceKey}' has unsupported configuration key '${k}'.`);
                continue;
            }
            if (k === 'partyEntityName' && (typeof v !== 'string' || v.trim().length === 0)) {
                errors.push(`Source '${source.SourceKey}' partyEntityName must be a non-empty string.`);
            } else if (k === 'lookbackDays' && (typeof v !== 'number' || !Number.isFinite(v) || v <= 0 || v > MAX_ACTIVITY_LOOKBACK_DAYS)) {
                errors.push(`Source '${source.SourceKey}' lookbackDays must be a number in (0, ${MAX_ACTIVITY_LOOKBACK_DAYS}].`);
            } else if (k === 'excludePrivateVisibility' && typeof v !== 'boolean') {
                errors.push(`Source '${source.SourceKey}' excludePrivateVisibility must be a boolean.`);
            }
        }
        return { Valid: errors.length === 0, Errors: errors };
    }

    public async Estimate(context: RecordDigestCollectionContextLike): Promise<RecordDigestSourceEstimateLike> {
        const budget = resolveEffectiveBudget(context);
        return { EstimatedCostUSD: 0, EstimatedRecords: budget.SourceCap, MaxPossibleCostUSD: 0 };
    }

    public async Collect(context: RecordDigestCollectionContextLike): Promise<RecordDigestCollectionResultLike> {
        if (!IsValidUUID(context.TargetRecordID) || isRecordExcluded(context.TargetRecordID, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const config = (parsePlainObjectConfig(context.Source.ConfigurationJSON) ?? {}) as PartyActivitiesConfig;
        const expectedEntity = config.partyEntityName?.trim() || context.TargetEntityName;
        if (!isSupportedTargetEntity(context.TargetEntityName, expectedEntity)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const budget = resolveEffectiveBudget(context);
        if (budget.LimitHit || budget.SourceCap <= 0) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: budget.LimitHit };
        }

        if (isEntityExcluded(ENTITY_ACTIVITIES, context) || isEntityExcluded(ENTITY_ACTIVITY_LINKS, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const linkEntity = resolveReadableEntity(context.Provider, ENTITY_ACTIVITY_LINKS, context.BuildUser);
        const actEntity = resolveReadableEntity(context.Provider, ENTITY_ACTIVITIES, context.BuildUser);
        const targetEntity = context.Provider.EntityByName(context.TargetEntityName);
        if (!linkEntity || !actEntity || !targetEntity) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }

        const revDeps = buildRevocationDependencies(context.Source, [linkEntity, actEntity]);
        const rv = RunView.FromMetadataProvider(context.Provider);
        const safeEntityId = EscapeSQLString(targetEntity.ID);
        const safeRecordId = EscapeSQLString(context.TargetRecordID);

        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }

        // H2: Reserve half of SourceCap for Activity Links (min 1) so link + activity reads share
        // one cumulative examined-record budget and never exceed SourceCap or GlobalRemaining.
        const linkMaxRows = Math.max(1, Math.floor(budget.SourceCap / 2));
        const linkRes = await rv.RunView<Record<string, unknown>>(
            {
                EntityName: ENTITY_ACTIVITY_LINKS,
                Fields: ['ID', 'ActivityID', 'Role'],
                ExtraFilter: `EntityID = '${safeEntityId}' AND (RecordUUID = '${safeRecordId}' OR RecordID = '${safeRecordId}')`,
                OrderBy: '__mj_UpdatedAt DESC, __mj_CreatedAt DESC',
                MaxRows: linkMaxRows,
                CacheLocal: false,
                ResultType: 'simple',
            },
            context.BuildUser,
        );
        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }
        assertRunViewSuccess(linkRes, ENTITY_ACTIVITY_LINKS, context.Source.SourceKey);

        const linkRows = linkRes.Results ?? [];
        let examined = 0;
        let timeExpired = false;
        const roleByActivityKey = new Map<string, string>();
        const uniqueActivityIds: string[] = [];

        for (const link of linkRows) {
            if (isDeadlineExpired(context)) {
                timeExpired = true;
                break;
            }
            if (examined >= budget.SourceCap) {
                break;
            }
            examined += 1;
            const actId = nonEmptyString(link['ActivityID']);
            if (!actId || !IsValidUUID(actId) || isRecordExcluded(actId, context)) {
                continue;
            }
            const norm = NormalizeUUID(actId);
            if (!roleByActivityKey.has(norm)) {
                roleByActivityKey.set(norm, nonEmptyString(link['Role']) ?? 'Linked');
                uniqueActivityIds.push(actId);
            }
        }

        const remainingForActivities = budget.SourceCap - examined;
        if (timeExpired || uniqueActivityIds.length === 0 || remainingForActivities <= 0) {
            return {
                Evidence: [],
                HeldCandidates: [],
                CostUSD: 0,
                RecordsExamined: examined,
                LimitHit: resolvePostCollectionLimitHit(timeExpired, examined, budget),
                RevocationDependencies: revDeps,
            };
        }

        if (isDeadlineExpired(context)) {
            return {
                Evidence: [],
                HeldCandidates: [],
                CostUSD: 0,
                RecordsExamined: examined,
                LimitHit: 'Time Limit',
                RevocationDependencies: revDeps,
            };
        }

        const lookbackDays = Math.min(
            MAX_ACTIVITY_LOOKBACK_DAYS,
            Math.max(1, Math.floor(config.lookbackDays ?? DEFAULT_ACTIVITY_LOOKBACK_DAYS)),
        );
        const cutoffAnchorMs = context.Profile.KnowledgeCutoffISO
            ? Date.parse(context.Profile.KnowledgeCutoffISO)
            : Date.now();
        const anchorMs = Number.isNaN(cutoffAnchorMs) ? Date.now() : cutoffAnchorMs;
        const lookbackFloorMs = anchorMs - lookbackDays * MS_PER_DAY;
        const excludePrivate = config.excludePrivateVisibility !== false;

        const boundedActivityIds = uniqueActivityIds.slice(0, remainingForActivities);
        const inClause = boundedActivityIds.map((id) => `'${EscapeSQLString(id)}'`).join(',');
        const filterClauses: string[] = [
            `ID IN (${inClause})`,
            `(StartedAt IS NULL OR StartedAt >= '${EscapeSQLString(toSqlIsoTimestamp(lookbackFloorMs))}')`,
        ];
        if (context.Profile.KnowledgeCutoffISO && !Number.isNaN(Date.parse(context.Profile.KnowledgeCutoffISO))) {
            filterClauses.push(
                `(StartedAt IS NULL OR StartedAt <= '${EscapeSQLString(toSqlIsoTimestamp(anchorMs))}')`,
            );
        }
        if (excludePrivate) {
            filterClauses.push(`(Visibility IS NULL OR Visibility <> 'Private')`);
        }

        const actRes = await rv.RunView<Record<string, unknown>>(
            {
                EntityName: ENTITY_ACTIVITIES,
                Fields: [...ACTIVITY_SELECT_FIELDS],
                ExtraFilter: filterClauses.join(' AND '),
                OrderBy: 'StartedAt DESC, __mj_UpdatedAt DESC',
                MaxRows: remainingForActivities,
                CacheLocal: false,
                ResultType: 'simple',
            },
            context.BuildUser,
        );
        if (isDeadlineExpired(context)) {
            return {
                Evidence: [],
                HeldCandidates: [],
                CostUSD: 0,
                RecordsExamined: examined,
                LimitHit: 'Time Limit',
                RevocationDependencies: revDeps,
            };
        }
        assertRunViewSuccess(actRes, ENTITY_ACTIVITIES, context.Source.SourceKey);

        const observedAtISO = new Date().toISOString();
        const evidence: RecordDigestEvidenceItemLike[] = [];

        for (const raw of actRes.Results ?? []) {
            if (isDeadlineExpired(context)) {
                timeExpired = true;
                break;
            }
            if (examined >= budget.SourceCap) {
                break;
            }
            examined += 1;
            const actId = nonEmptyString(raw['ID']);
            if (!actId || isRecordExcluded(actId, context)) {
                continue;
            }
            if (excludePrivate && nonEmptyString(raw['Visibility'])?.toLowerCase() === 'private') {
                continue;
            }
            const fields = projectAllowedFields(context.Provider, actEntity, raw, context.BuildUser, context.AllowedFields);
            const sourceDateISO = parseDateISO(fields['StartedAt'] ?? fields['__mj_UpdatedAt']);
            if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                continue;
            }
            if (sourceDateISO) {
                const ts = Date.parse(sourceDateISO);
                if (!Number.isNaN(ts) && ts < lookbackFloorMs) {
                    continue;
                }
            }
            const actType = nonEmptyString(fields['ActivityType']) ?? 'Activity';
            const title = nonEmptyString(fields['Title']) ?? actType;
            const direction = nonEmptyString(fields['Direction']);
            const outcome = nonEmptyString(fields['Outcome']);
            const status = nonEmptyString(fields['Status']);
            const description = nonEmptyString(fields['Description']);
            const role = roleByActivityKey.get(NormalizeUUID(actId)) ?? 'Linked';

            const parts: string[] = [
                `${actType} (${role}${direction ? `, ${direction}` : ''})`,
            ];
            if (sourceDateISO) parts.push(`date: ${sourceDateISO.slice(0, 10)}`);
            if (status) parts.push(`status: ${status}`);
            if (outcome) parts.push(`outcome: ${outcome}`);
            if (description) parts.push(`summary: ${description}`);

            const excerpt = SanitizeDigestEvidenceText(parts.join('; '));
            if (!excerpt) {
                continue;
            }
            const locator = `${ENTITY_ACTIVITIES}:${actId}`;
            evidence.push({
                EvidenceID: `${context.Source.SourceKey}:${actId}`,
                SourceKey: context.Source.SourceKey,
                SourceKind: context.Source.Kind,
                OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                SourceEntityID: actEntity.ID,
                SourceEntityName: actEntity.Name,
                SourceRecordID: actId,
                EvidenceLocator: locator,
                Title: SanitizeDigestEvidenceText(title, 200),
                ExcerptText: excerpt,
                SourceDateISO: sourceDateISO,
                ObservedAtISO: observedAtISO,
                TrustTier: context.Source.TrustTier,
                IdentityStatus: 'Internal',
                ConfidenceScore: 1.0,
                AccessRuleLabel: 'BizApps Common Activity (Non-Private, RLS + FLS)',
                ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
            });
        }

        return {
            Evidence: evidence,
            HeldCandidates: [],
            CostUSD: 0,
            RecordsExamined: examined,
            LimitHit: resolvePostCollectionLimitHit(timeExpired, examined, budget),
            RevocationDependencies: revDeps,
        };
    }
}

/**
 * Collects key affiliated People for a `MJ_BizApps_Common: Organizations` record via
 * `MJ_BizApps_Common: Relationships` under strict RLS/FLS, honoring `activeFirst` ordering.
 */
export class CommonOrgPeopleDigestProvider implements RecordDigestSourceProviderContract {
    public readonly ProviderKey = COMMON_DIGEST_PROVIDER_KEYS.ORG_PEOPLE;
    public readonly ProviderVersion = '1.0.0';
    public readonly SupportedKinds = ['Plugin'] as const;

    public ValidateConfiguration(source: RecordDigestTypeSourceLike): RecordDigestSourceValidationResultLike {
        const errors: string[] = [];
        const obj = parsePlainObjectConfig(source.ConfigurationJSON);
        if (!obj) {
            errors.push(`Source '${source.SourceKey}' ConfigurationJSON must be a JSON object.`);
            return { Valid: false, Errors: errors };
        }
        for (const [k, v] of Object.entries(obj)) {
            if (k !== 'activeFirst') {
                errors.push(`Source '${source.SourceKey}' has unsupported configuration key '${k}'.`);
            } else if (typeof v !== 'boolean') {
                errors.push(`Source '${source.SourceKey}' configuration 'activeFirst' must be a boolean.`);
            }
        }
        return { Valid: errors.length === 0, Errors: errors };
    }

    public async Estimate(context: RecordDigestCollectionContextLike): Promise<RecordDigestSourceEstimateLike> {
        const budget = resolveEffectiveBudget(context);
        return { EstimatedCostUSD: 0, EstimatedRecords: budget.SourceCap, MaxPossibleCostUSD: 0 };
    }

    public async Collect(context: RecordDigestCollectionContextLike): Promise<RecordDigestCollectionResultLike> {
        if (!isSupportedTargetEntity(context.TargetEntityName, ENTITY_ORGANIZATIONS)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        if (!IsValidUUID(context.TargetRecordID) || isRecordExcluded(context.TargetRecordID, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const budget = resolveEffectiveBudget(context);
        if (budget.LimitHit || budget.SourceCap <= 0) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: budget.LimitHit };
        }
        if (isEntityExcluded(ENTITY_RELATIONSHIPS, context) || isEntityExcluded(ENTITY_PEOPLE, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const relEntity = resolveReadableEntity(context.Provider, ENTITY_RELATIONSHIPS, context.BuildUser);
        if (!relEntity) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }

        const config = (parsePlainObjectConfig(context.Source.ConfigurationJSON) ?? {}) as OrgPeopleConfig;
        const activeFirst = config.activeFirst !== false;
        const revDeps = buildRevocationDependencies(context.Source, [relEntity]);
        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }

        const rv = RunView.FromMetadataProvider(context.Provider);
        const safeOrgId = EscapeSQLString(context.TargetRecordID);
        const res = await rv.RunView<Record<string, unknown>>(
            {
                EntityName: ENTITY_RELATIONSHIPS,
                Fields: [...RELATIONSHIP_SELECT_FIELDS],
                ExtraFilter: `((ToOrganizationID = '${safeOrgId}' AND FromPersonID IS NOT NULL) OR (FromOrganizationID = '${safeOrgId}' AND ToPersonID IS NOT NULL))`,
                OrderBy: activeFirst ? 'Status ASC, StartDate DESC, __mj_UpdatedAt DESC' : 'StartDate DESC, __mj_UpdatedAt DESC',
                MaxRows: budget.SourceCap,
                CacheLocal: false,
                ResultType: 'simple',
            },
            context.BuildUser,
        );
        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }
        assertRunViewSuccess(res, ENTITY_RELATIONSHIPS, context.Source.SourceKey);

        const observedAtISO = new Date().toISOString();
        const evidence: RecordDigestEvidenceItemLike[] = [];
        let examined = 0;
        let timeExpired = false;

        for (const raw of res.Results ?? []) {
            if (isDeadlineExpired(context)) {
                timeExpired = true;
                break;
            }
            if (examined >= budget.SourceCap) {
                break;
            }
            examined += 1;
            const rowId = nonEmptyString(raw['ID']);
            const personId = nonEmptyString(raw['FromPersonID']) ?? nonEmptyString(raw['ToPersonID']);
            if (!rowId || isRecordExcluded(rowId, context) || isRecordExcluded(personId, context)) {
                continue;
            }
            const fields = projectAllowedFields(context.Provider, relEntity, raw, context.BuildUser, context.AllowedFields);
            const sourceDateISO = parseDateISO(fields['__mj_UpdatedAt'] ?? fields['StartDate']);
            if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                continue;
            }
            const personName = nonEmptyString(fields['FromPerson'])
                ?? nonEmptyString(fields['ToPerson'])
                ?? nonEmptyString(fields['DisplayName'])
                ?? 'Affiliated Person';
            const relType = nonEmptyString(fields['RelationshipType']) ?? 'Affiliation';
            const title = nonEmptyString(fields['Title']);
            const status = nonEmptyString(fields['Status']) ?? 'Active';
            const jobFn = nonEmptyString(fields['JobFunction']);
            const seniority = nonEmptyString(fields['SeniorityLevel']);
            const span = formatDateSpan(fields['StartDate'], fields['EndDate']);

            const parts: string[] = [
                `${personName} — ${relType}`,
                `status: ${status}`,
            ];
            if (title) parts.push(`title: ${title}`);
            if (jobFn) parts.push(`function: ${jobFn}`);
            if (seniority) parts.push(`seniority: ${seniority}`);
            if (span) parts.push(`period: ${span}`);

            const excerpt = SanitizeDigestEvidenceText(parts.join('; '));
            if (!excerpt) {
                continue;
            }
            const locator = `${ENTITY_RELATIONSHIPS}:${rowId}`;
            evidence.push({
                EvidenceID: `${context.Source.SourceKey}:${rowId}`,
                SourceKey: context.Source.SourceKey,
                SourceKind: context.Source.Kind,
                OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                SourceEntityID: relEntity.ID,
                SourceEntityName: relEntity.Name,
                SourceRecordID: rowId,
                EvidenceLocator: locator,
                Title: SanitizeDigestEvidenceText(`${personName}${title ? ` (${title})` : ''}`, 200),
                ExcerptText: excerpt,
                SourceDateISO: sourceDateISO,
                ObservedAtISO: observedAtISO,
                TrustTier: context.Source.TrustTier,
                IdentityStatus: 'Internal',
                ConfidenceScore: 1.0,
                AccessRuleLabel: 'BizApps Common Organization People (RLS + FLS)',
                ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
            });
        }

        return {
            Evidence: evidence,
            HeldCandidates: [],
            CostUSD: 0,
            RecordsExamined: examined,
            LimitHit: resolvePostCollectionLimitHit(timeExpired, examined, budget),
            RevocationDependencies: revDeps,
        };
    }
}

/**
 * Collects organization-to-organization relationships (parent, subsidiary, partner, vendor)
 * for a `MJ_BizApps_Common: Organizations` record under strict RLS/FLS and hard budgets.
 */
export class CommonOrgRelationshipsDigestProvider implements RecordDigestSourceProviderContract {
    public readonly ProviderKey = COMMON_DIGEST_PROVIDER_KEYS.ORG_RELATIONSHIPS;
    public readonly ProviderVersion = '1.0.0';
    public readonly SupportedKinds = ['Plugin'] as const;

    public ValidateConfiguration(source: RecordDigestTypeSourceLike): RecordDigestSourceValidationResultLike {
        const errors: string[] = [];
        const obj = parsePlainObjectConfig(source.ConfigurationJSON);
        if (!obj) {
            errors.push(`Source '${source.SourceKey}' ConfigurationJSON must be a JSON object.`);
            return { Valid: false, Errors: errors };
        }
        const unsupported = Object.keys(obj);
        if (unsupported.length > 0) {
            errors.push(`Source '${source.SourceKey}' has unsupported configuration key(s): ${unsupported.join(', ')}.`);
        }
        return { Valid: errors.length === 0, Errors: errors };
    }

    public async Estimate(context: RecordDigestCollectionContextLike): Promise<RecordDigestSourceEstimateLike> {
        const budget = resolveEffectiveBudget(context);
        return { EstimatedCostUSD: 0, EstimatedRecords: budget.SourceCap, MaxPossibleCostUSD: 0 };
    }

    public async Collect(context: RecordDigestCollectionContextLike): Promise<RecordDigestCollectionResultLike> {
        if (!isSupportedTargetEntity(context.TargetEntityName, ENTITY_ORGANIZATIONS)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        if (!IsValidUUID(context.TargetRecordID) || isRecordExcluded(context.TargetRecordID, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const budget = resolveEffectiveBudget(context);
        if (budget.LimitHit || budget.SourceCap <= 0) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: budget.LimitHit };
        }
        if (isEntityExcluded(ENTITY_RELATIONSHIPS, context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }
        const relEntity = resolveReadableEntity(context.Provider, ENTITY_RELATIONSHIPS, context.BuildUser);
        if (!relEntity) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0 };
        }

        const revDeps = buildRevocationDependencies(context.Source, [relEntity]);
        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }

        const rv = RunView.FromMetadataProvider(context.Provider);
        const safeOrgId = EscapeSQLString(context.TargetRecordID);
        const res = await rv.RunView<Record<string, unknown>>(
            {
                EntityName: ENTITY_RELATIONSHIPS,
                Fields: [...RELATIONSHIP_SELECT_FIELDS],
                ExtraFilter: `((FromOrganizationID = '${safeOrgId}' AND ToOrganizationID IS NOT NULL) OR (ToOrganizationID = '${safeOrgId}' AND FromOrganizationID IS NOT NULL))`,
                OrderBy: 'Status ASC, StartDate DESC, __mj_UpdatedAt DESC',
                MaxRows: budget.SourceCap,
                CacheLocal: false,
                ResultType: 'simple',
            },
            context.BuildUser,
        );
        if (isDeadlineExpired(context)) {
            return { Evidence: [], HeldCandidates: [], CostUSD: 0, RecordsExamined: 0, LimitHit: 'Time Limit', RevocationDependencies: revDeps };
        }
        assertRunViewSuccess(res, ENTITY_RELATIONSHIPS, context.Source.SourceKey);

        const observedAtISO = new Date().toISOString();
        const evidence: RecordDigestEvidenceItemLike[] = [];
        let examined = 0;
        let timeExpired = false;

        for (const raw of res.Results ?? []) {
            if (isDeadlineExpired(context)) {
                timeExpired = true;
                break;
            }
            if (examined >= budget.SourceCap) {
                break;
            }
            examined += 1;
            const rowId = nonEmptyString(raw['ID']);
            const fromOrgId = nonEmptyString(raw['FromOrganizationID']);
            const toOrgId = nonEmptyString(raw['ToOrganizationID']);
            const otherOrgId = fromOrgId && UUIDsEqual(fromOrgId, context.TargetRecordID) ? toOrgId : fromOrgId;
            if (!rowId || isRecordExcluded(rowId, context) || isRecordExcluded(otherOrgId, context)) {
                continue;
            }
            const fields = projectAllowedFields(context.Provider, relEntity, raw, context.BuildUser, context.AllowedFields);
            const sourceDateISO = parseDateISO(fields['__mj_UpdatedAt'] ?? fields['StartDate']);
            if (isAfterCutoff(sourceDateISO, context.Profile.KnowledgeCutoffISO)) {
                continue;
            }
            const counterpartName = fromOrgId && UUIDsEqual(fromOrgId, context.TargetRecordID)
                ? (nonEmptyString(fields['ToOrganization']) ?? nonEmptyString(fields['DisplayName']) ?? 'Related Organization')
                : (nonEmptyString(fields['FromOrganization']) ?? nonEmptyString(fields['DisplayName']) ?? 'Related Organization');
            const relType = nonEmptyString(fields['RelationshipType']) ?? 'Organizational Relationship';
            const status = nonEmptyString(fields['Status']) ?? 'Active';
            const title = nonEmptyString(fields['Title']);
            const span = formatDateSpan(fields['StartDate'], fields['EndDate']);

            const parts: string[] = [
                `${relType} with ${counterpartName}`,
                `status: ${status}`,
            ];
            if (title) parts.push(`role: ${title}`);
            if (span) parts.push(`period: ${span}`);

            const excerpt = SanitizeDigestEvidenceText(parts.join('; '));
            if (!excerpt) {
                continue;
            }
            const locator = `${ENTITY_RELATIONSHIPS}:${rowId}`;
            evidence.push({
                EvidenceID: `${context.Source.SourceKey}:${rowId}`,
                SourceKey: context.Source.SourceKey,
                SourceKind: context.Source.Kind,
                OwnerApp: context.Source.OwnerApp || COMMON_DIGEST_OWNER_APP,
                SourceEntityID: relEntity.ID,
                SourceEntityName: relEntity.Name,
                SourceRecordID: rowId,
                EvidenceLocator: locator,
                Title: SanitizeDigestEvidenceText(`${relType} — ${counterpartName}`, 200),
                ExcerptText: excerpt,
                SourceDateISO: sourceDateISO,
                ObservedAtISO: observedAtISO,
                TrustTier: context.Source.TrustTier,
                IdentityStatus: 'Internal',
                ConfidenceScore: 1.0,
                AccessRuleLabel: 'BizApps Common Organization Relationship (RLS + FLS)',
                ContentFingerprint: computeContentFingerprint(locator, excerpt, sourceDateISO),
            });
        }

        return {
            Evidence: evidence,
            HeldCandidates: [],
            CostUSD: 0,
            RecordsExamined: examined,
            LimitHit: resolvePostCollectionLimitHit(timeExpired, examined, budget),
            RevocationDependencies: revDeps,
        };
    }
}

/** Instantiates all four BizApps Common Record Digest source providers. */
export function CreateCommonRecordDigestProviders(): readonly RecordDigestSourceProviderContract[] {
    return [
        new CommonPersonRelationshipsDigestProvider(),
        new CommonPartyActivitiesDigestProvider(),
        new CommonOrgPeopleDigestProvider(),
        new CommonOrgRelationshipsDigestProvider(),
    ];
}

function isRegistryLike(candidate: unknown): candidate is RecordDigestSourceProviderRegistryLike {
    return (
        typeof candidate === 'object' &&
        candidate !== null &&
        'Register' in candidate &&
        typeof (candidate as { Register: unknown }).Register === 'function'
    );
}

function getPendingProviderMap(store: Record<string, unknown>): Map<string, RecordDigestSourceProviderContract> {
    const existing = store[PENDING_PROVIDERS_GLOBAL_KEY];
    if (existing instanceof Map) {
        return existing as Map<string, RecordDigestSourceProviderContract>;
    }
    const created = new Map<string, RecordDigestSourceProviderContract>();
    store[PENDING_PROVIDERS_GLOBAL_KEY] = created;
    return created;
}

function drainPendingProviders(
    store: Record<string, unknown>,
    registry: RecordDigestSourceProviderRegistryLike,
): void {
    const pending = store[PENDING_PROVIDERS_GLOBAL_KEY];
    if (!(pending instanceof Map) || pending.size === 0) {
        return;
    }
    const snapshot = Array.from(pending.entries());
    for (const [key, provider] of snapshot) {
        registry.Register(provider);
        pending.delete(key);
    }
}

/**
 * Installs a transparent, ES2022-class-field-safe hook on the global singleton store so
 * OpenApp providers registered BEFORE `RecordDigestSourceProviderRegistry.Instance` is first
 * constructed are drained automatically on the first lookup or microtask (H1).
 */
function attachDeferredRegistryDrain(
    store: Record<string, unknown>,
    registry: RecordDigestSourceProviderRegistryLike,
): void {
    const drain = (): void => {
        drainPendingProviders(store, registry);
    };
    const origGet = registry.Get?.bind(registry);
    const origHas = registry.Has?.bind(registry);
    const origList = registry.List?.bind(registry);
    const origResolve = registry.ResolveForSource?.bind(registry);

    if (origGet) {
        registry.Get = (providerKey: string) => {
            drain();
            return origGet(providerKey);
        };
    }
    if (origHas) {
        registry.Has = (providerKey: string) => {
            drain();
            return origHas(providerKey);
        };
    }
    if (origList) {
        registry.List = () => {
            drain();
            return origList();
        };
    }
    if (origResolve) {
        registry.ResolveForSource = (source: RecordDigestTypeSourceLike) => {
            drain();
            return origResolve(source);
        };
    }
    queueMicrotask(drain);
}

function installLateRegistryHook(store: Record<string, unknown>): void {
    if (store[REGISTRY_HOOK_GLOBAL_KEY]) {
        return;
    }
    const descriptor = Object.getOwnPropertyDescriptor(store, REGISTRY_SINGLETON_GLOBAL_KEY);
    if (descriptor && descriptor.configurable === false) {
        return;
    }
    let currentValue: unknown = store[REGISTRY_SINGLETON_GLOBAL_KEY];
    Object.defineProperty(store, REGISTRY_SINGLETON_GLOBAL_KEY, {
        configurable: true,
        enumerable: true,
        get(): unknown {
            return currentValue;
        },
        set(nextValue: unknown): void {
            currentValue = nextValue;
            if (isRegistryLike(nextValue)) {
                Object.defineProperty(store, REGISTRY_SINGLETON_GLOBAL_KEY, {
                    value: nextValue,
                    writable: true,
                    enumerable: true,
                    configurable: true,
                });
                delete store[REGISTRY_HOOK_GLOBAL_KEY];
                attachDeferredRegistryDrain(store, nextValue);
            }
        },
    });
    store[REGISTRY_HOOK_GLOBAL_KEY] = true;
}

/**
 * Registers all BizApps Common Record Digest providers into the provided registry or the live
 * `RecordDigestSourceProviderRegistry` singleton in `GetGlobalObjectStore()`. When invoked
 * before the core registry initializes, queues the providers and hooks registry creation so
 * all four providers drain automatically without startup-order sensitivity (H1).
 */
export function RegisterCommonRecordDigestProviders(
    registry?: RecordDigestSourceProviderRegistryLike,
): readonly RecordDigestSourceProviderContract[] {
    const providers = CreateCommonRecordDigestProviders();
    if (registry) {
        for (const provider of providers) {
            registry.Register(provider);
        }
        return providers;
    }

    const store = GetGlobalObjectStore();
    if (!store) {
        return providers;
    }

    const liveRegistry = store[REGISTRY_SINGLETON_GLOBAL_KEY];
    if (isRegistryLike(liveRegistry)) {
        drainPendingProviders(store, liveRegistry);
        for (const provider of providers) {
            liveRegistry.Register(provider);
        }
        return providers;
    }

    const pending = getPendingProviderMap(store);
    for (const provider of providers) {
        pending.set(provider.ProviderKey.trim().toLowerCase(), provider);
    }
    installLateRegistryHook(store);
    return providers;
}

/** Server bootstrap entrypoint invoked by `LoadBizAppsCommonServer()`. */
export function LoadCommonRecordDigestProviders(): void {
    RegisterCommonRecordDigestProviders();
}

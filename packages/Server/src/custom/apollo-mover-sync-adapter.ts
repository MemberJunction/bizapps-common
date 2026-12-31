/**
 * @fileoverview Generic mover-safe enrichment store adapter bridging MemberJunction's
 * `ApolloPersonSyncEngine` (`IApolloPersonStoreAdapter` contract from `MJ#8528`) to
 * BizApps Common's normalized `Person` / `Organization` / `Relationship` / `ContactMethod`
 * entities.
 *
 * Key guarantees:
 * - **One Person = One Record For Life:** cross-organization identity lookups across external IDs,
 *   canonical LinkedIn profile paths (hostname-validated, percent-decoded), ALL current &
 *   historical email `ContactMethod` rows (plus `Person.Email`), and normalized names (never
 *   auto-merged on name alone) with deterministic keyset pagination and distinct-ID verification.
 * - **Atomic transactional writes:** defaults to MJ's `RunInEntityTransaction` and rejects
 *   providers that lack transaction support unless an explicit atomic `TransactionRunner` is passed.
 * - **Mover-safe end-dating regardless of provenance:** validates person ownership, active status,
 *   employment relationship type, and organization target before mutating any row, then ends
 *   ALL validated active employment `Relationship` rows (`Status = 'Ended'`, `EndDate`),
 *   including rows created manually or via imports.
 * - **Ownership-guarded title updates & classification invalidation:** `UpdateActiveRelationshipTitle`
 *   verifies person ownership (explicit or transaction-hydrated) and resets stale derived
 *   classification (`JobFunctionID`, `SeniorityLevelID`, `IsTopExecutive`) on title changes unless
 *   a caller-provided provenance guard marks the classification manually maintained.
 * - **Historical email preservation:** preserves every distinct prior email (both `Person.Email`
 *   and all existing primary `ContactMethod` rows) as non-primary `'Former Work'` rows, promotes
 *   a single canonical primary row (`IsPrimary = true`, `Label = 'Work'`), demotes duplicates,
 *   and synchronizes `Person.Email`.
 * - **Multi-provider external-ID resolution:** supports a strongly-typed
 *   {@link CommonExternalIdentityStore} integration contract and a fail-closed `#282`-compatible
 *   metadata fallback (`SourceSystem`, `LastCheckedAt`, `LastMatchedAt`, `(PersonID, SourceSystem)`
 *   & `(SourceSystem, ExternalID)` uniqueness reconciliation, and timestamp-only refreshes).
 * - **Structured `OnPersonEmployerMoved` hook:** always verifies relationship ownership & destination,
 *   distinguishes `'Classified'` vs `'Pending'` (`isTopExecutive: boolean | null`, never masking
 *   withheld or default values as confirmed negatives), supports inline `ClassifyRelationship`
 *   callbacks, and executes all listeners independently while aggregating listener errors.
 *
 * @module @mj-biz-apps/common-server
 */

import { AsyncLocalStorage } from 'node:async_hooks';
import { createRequire } from 'node:module';
import {
    BaseEntity,
    CompositeKey,
    EntityInfo,
    LogError,
    RunInEntityTransaction,
    RunView,
    type EntityTransactionScope,
    type IEntityDataProvider,
    type IMetadataProvider,
    type IRunViewProvider,
    type RunViewParams,
    type RunViewResult,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    IsValidUUID,
    NormalizeUUID,
    UUIDsEqual,
    UUIDSet,
} from '@memberjunction/global';
import type {
    mjBizAppsCommonContactMethodEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonRelationshipEntity,
} from '@mj-biz-apps/common-entities';

/** Canonical BizApps Common entity names. */
export const COMMON_MOVER_ENTITIES = {
    Person: 'MJ_BizApps_Common: People',
    Organization: 'MJ_BizApps_Common: Organizations',
    Relationship: 'MJ_BizApps_Common: Relationships',
    ContactMethod: 'MJ_BizApps_Common: Contact Methods',
    PersonExternalIdentity: 'MJ_BizApps_Common: Person External Identities',
} as const;

/** Canonical BizApps Common `RelationshipType` ID for `Employee`. */
export const COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID = '27CFD031-5663-4000-A7AB-8AC87DB88C1D';

/** Canonical BizApps Common `ContactType` ID for `Email`. */
export const COMMON_EMAIL_CONTACT_TYPE_ID = 'FB4D3737-8479-44E5-AF91-2DB63311D293';

/** Canonical BizApps Common `ContactType` ID for `LinkedIn`. */
export const COMMON_LINKEDIN_CONTACT_TYPE_ID = 'FDBFF502-CE06-456B-BCC3-8A2C23D16D45';

/** Default enrichment provider key used for external-identity lookups. */
export const DEFAULT_MOVER_SYNC_PROVIDER = 'Apollo';

/** Deterministic keyset pagination page size for complete `RunView` scans. */
const COMPLETE_VIEW_PAGE_SIZE = 500;

/** Maximum page iterations per complete view scan (fails closed if exceeded). */
const MAX_COMPLETE_VIEW_PAGES = 200;

/** Chunk size for SQL `IN (...)` batch queries to avoid parameter/filter overflow. */
const IN_BATCH_CHUNK_SIZE = 200;

/** Which identity channel resolved an existing person record (matches `MJ#8528` `PersonMatchChannel`). */
export type CommonPersonMatchChannel = 'ApolloPersonID' | 'LinkedInURL' | 'Email' | 'HistoricalEmail' | 'None';

/** Active employment relationship snapshot matching `MJ#8528` `StoredEmploymentRelationship`. */
export interface CommonStoredEmploymentRelationship {
    RelationshipID: string;
    PersonID: string;
    OrganizationID: string | null;
    OrganizationName: string | null;
    OrganizationDomain?: string | null;
    Title: string | null;
    StartDate: Date | null;
    EndDate: Date | null;
    Status: string;
    Source?: string | null;
}

/** Hydrated person snapshot matching `MJ#8528` `StoredPersonRecord`. */
export interface CommonStoredPersonRecord {
    PersonID: string;
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    PrimaryEmail: string | null;
    PrimaryEmailInHistory?: boolean;
    HistoricalEmails: string[];
    ApolloPersonID?: string | null;
    ConflictingApolloPersonIDs?: string[];
    LinkedInURL?: string | null;
    /** Non-empty when multiple conflicting primary LinkedIn profiles exist on this person. */
    ConflictingLinkedInURLs?: string[];
    PhotoURL?: string | null;
    ActiveRelationships: CommonStoredEmploymentRelationship[];
    EnrichedAt?: Date | null;
}

/** Hydrated organization snapshot matching `MJ#8528` `StoredOrganizationRecord`. */
export interface CommonStoredOrganizationRecord {
    OrganizationID: string;
    Domain: string | null;
    Name?: string | null;
    Description?: string | null;
    PhoneNumber?: string | null;
    LogoURL?: string | null;
}

/** Scalar patch matching `MJ#8528` `PersonFieldPatch`. */
export interface CommonPersonFieldPatch {
    FirstName?: string | null;
    LastName?: string | null;
    Title?: string | null;
    ApolloPersonID?: string | null;
    LinkedInURL?: string | null;
    TwitterURL?: string | null;
    FacebookURL?: string | null;
    PhotoURL?: string | null;
    AccountName?: string | null;
    EnrichedAt?: Date;
}

/** Scalar patch matching `MJ#8528` `OrganizationFieldPatch`. */
export interface CommonOrganizationFieldPatch {
    Address?: string | null;
    City?: string | null;
    StateProvince?: string | null;
    PostalCode?: string | null;
    Country?: string | null;
    Description?: string | null;
    PhoneNumber?: string | null;
    LinkedInURL?: string | null;
    LogoURL?: string | null;
    FacebookURL?: string | null;
    TwitterURL?: string | null;
    EnrichedAt?: Date;
}

/** Input matching `MJ#8528` `CreatePersonStoreInput`. */
export interface CommonCreatePersonInput {
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    PrimaryEmail: string | null;
    ApolloPersonID: string | null;
    LinkedInURL: string | null;
    TwitterURL: string | null;
    FacebookURL: string | null;
    PhotoURL: string | null;
    OrganizationID: string | number | null;
    OrganizationName: string | null;
    StartDate: Date | null;
    EnrichedAt: Date;
}

/** Result matching `MJ#8528` `CreatePersonStoreResult`. */
export interface CommonCreatePersonResult {
    PersonID: string;
    RelationshipID?: string | null;
}

/** Input matching `MJ#8528` `RotatePrimaryEmailInput`. */
export interface CommonRotatePrimaryEmailInput {
    PersonID: string | number;
    PreviousEmail: string | null;
    NewEmail: string;
    RecordedAt: Date;
}

/** Input matching `MJ#8528` `EndEmploymentRelationshipsInput`. */
export interface CommonEndEmploymentRelationshipsInput {
    PersonID: string | number;
    RelationshipIDs: ReadonlyArray<string | number>;
    EndDate: Date;
    NewOrganizationID?: string | number | null;
}

/** Input matching `MJ#8528` `CreateEmploymentRelationshipInput`. */
export interface CommonCreateEmploymentRelationshipInput {
    PersonID: string | number;
    OrganizationID: string | number;
    OrganizationName: string | null;
    Title: string | null;
    StartDate: Date;
}

/** Recent external match metadata matching `MJ#8528` `RecentExternalMatchInfo`. */
export interface CommonRecentExternalMatchInfo {
    ApolloPersonID: string;
    PersonID: string;
    ActiveOrganizationID: string | null;
    Title: string | null;
    LastEnrichedAt: Date | null;
}

/** Incoming move event matching `MJ#8528` `PersonMoveEvent`. */
export interface CommonRawPersonMoveEvent {
    PersonID: string | number;
    PreviousOrganizationID: string | number | null;
    PreviousOrganizationName: string | null;
    NewOrganizationID: string | number | null;
    NewOrganizationName: string | null;
    PreviousTitle: string | null;
    NewTitle: string | null;
    PreviousEmail: string | null;
    NewEmail: string | null;
    EmailChanged: boolean;
    EndedRelationshipIDs: ReadonlyArray<string | number>;
    CreatedRelationshipID: string | number | null;
    EffectiveDate: Date;
    MatchedBy: CommonPersonMatchChannel;
}

/** Indicates whether a move event's top-executive classification has completed or is still pending. */
export type EmployerMoveClassificationStatus = 'Classified' | 'Pending';

/**
 * Structured `OnPersonEmployerMoved` event emitted after a mover-safe employer transition commits.
 * Consumers can trigger workflows directly on `jobFunctionCode`, `seniorityLevelCode`, and
 * `isTopExecutive` without brittle title regexes, and distinguish `'Pending'` from confirmed `false`.
 */
export interface PersonEmployerMovedEvent {
    personId: string;
    originOrganizationId: string | null;
    destinationOrganizationId: string | null;
    newRelationshipId: string | null;
    endedRelationshipIds: string[];
    previousTitle: string | null;
    newTitle: string | null;
    previousEmail: string | null;
    newEmail: string | null;
    emailChanged: boolean;
    effectiveDate: Date;
    matchedBy: CommonPersonMatchChannel;
    classificationStatus: EmployerMoveClassificationStatus;
    jobFunctionId: string | null;
    jobFunctionCode: string | null;
    seniorityLevelId: string | null;
    seniorityLevelCode: string | null;
    /** `true`/`false` when `classificationStatus === 'Classified'`; `null` when `'Pending'`. */
    isTopExecutive: boolean | null;
}

/** Listener invoked when a person moves employers and `OnPersonEmployerMoved` is emitted. */
export type PersonEmployerMovedListener = (event: PersonEmployerMovedEvent) => void | Promise<void>;

/** Optional classification override supplied when the caller classifies the relationship inline. */
export interface RelationshipClassificationOverride {
    JobFunctionID?: string | null;
    JobFunctionCode?: string | null;
    SeniorityLevelID?: string | null;
    SeniorityLevelCode?: string | null;
    IsTopExecutive?: boolean | null;
}

/** Optional callback invoked before dispatching `OnPersonEmployerMoved` to classify the relationship inline. */
export type RelationshipClassificationCallback = (
    relationshipId: string,
    rawEvent: CommonRawPersonMoveEvent,
) => Promise<RelationshipClassificationOverride | null | undefined>;

/** Optional provenance predicate returning true when existing classification fields were manually maintained. */
export type RelationshipClassificationPreservationGuard = (
    relationship: mjBizAppsCommonRelationshipEntity,
) => boolean | Promise<boolean>;

/** Transaction runner signature compatible with `MJ#8528` `SyncTransactionRunner`. */
export type CommonSyncTransactionRunner = <T>(work: () => Promise<T>) => Promise<T>;

/** Factory allowing hosts to emit `MJ#8528`'s exact `AmbiguousOrganizationError` class for `instanceof` parity. */
export type AmbiguousOrganizationErrorFactory = (message: string, candidateOrganizationIDs: string[]) => Error;

/** Typed external-identity record aligned with `#282`'s `PersonExternalIdentity` schema. */
export interface CommonExternalIdentityRecord {
    PersonID: string;
    ExternalID: string;
    SourceSystem: string;
    MatchStatus: string;
    LastCheckedAt: Date | null;
    LastMatchedAt: Date | null;
}

/**
 * Typed integration contract for multi-provider external identity storage (compatible with `#282`/`#283`).
 * Packages owning the generated `PersonExternalIdentity` entity can supply a strongly-typed
 * implementation directly, avoiding dynamic entity access altogether.
 */
export interface CommonExternalIdentityStore {
    FindPersonIDsByExternalID(externalID: string, sourceSystem: string): Promise<string[]>;
    FindRecentMatches(
        externalIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]>;
    LoadByPersonIDs(
        personIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]>;
    UpsertMatchedIdentity(input: {
        PersonID: string;
        ExternalID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean>;
    TouchLastMatchedAt(input: {
        PersonID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean>;
}

/** Optional multi-provider external-identity metadata mapping aligned with `#282` / `#283`. */
export interface CommonExternalIdentityMapping {
    EntityName?: string;
    PersonIDField?: string;
    ExternalIDField?: string;
    SourceSystemField?: string;
    SourceSystemValue?: string;
    MatchStatusField?: string;
    MatchedStatusValue?: string;
    LastCheckedAtField?: string;
    LastMatchedAtField?: string;
}

/** Provider surface required by {@link CommonApolloMoverSyncAdapter}. */
export type CommonMoverSyncProvider = IEntityDataProvider &
    IMetadataProvider &
    IRunViewProvider & {
        SupportsEntityTransactions?: boolean;
        BeginEntityTransaction?(): Promise<EntityTransactionScope>;
    };

/** Configuration for {@link CommonApolloMoverSyncAdapter}. */
export interface CommonApolloMoverSyncAdapterConfig {
    Provider: CommonMoverSyncProvider;
    ContextUser: UserInfo;
    /** Override employment `RelationshipTypeID` (defaults to canonical `Employee`). */
    EmployeeRelationshipTypeID?: string;
    /** Additional active employment `RelationshipTypeID`s considered employer affiliations. */
    EmploymentRelationshipTypeIDs?: ReadonlyArray<string>;
    /** Override `Email` `ContactTypeID` (defaults to canonical `Email`). */
    EmailContactTypeID?: string;
    /** Override `LinkedIn` `ContactTypeID` (defaults to canonical `LinkedIn`). */
    LinkedInContactTypeID?: string;
    /** Provider/source-system identifier for multi-provider external-ID resolution (default: `'Apollo'`). */
    ProviderName?: string;
    /**
     * Strongly-typed external-identity store delegate (preferred when integrating with `#282`/`#283`).
     * Pass `null` to disable external-identity lookups/writes explicitly.
     */
    ExternalIdentityStore?: CommonExternalIdentityStore | null;
    /**
     * Optional metadata-validated external-identity mapping used when `ExternalIdentityStore` is omitted.
     * Pass `null` to disable auto-detection of `MJ_BizApps_Common: Person External Identities`.
     */
    ExternalIdentity?: CommonExternalIdentityMapping | null;
    /**
     * Optional atomic transaction runner. When omitted, defaults to MJ's `RunInEntityTransaction`
     * and requires `Provider.SupportsEntityTransactions === true`.
     */
    TransactionRunner?: CommonSyncTransactionRunner;
    /**
     * Optional factory for organization ambiguity errors. When omitted, auto-resolves
     * `@memberjunction/actions-apollo`'s `AmbiguousOrganizationError` if installed in the host
     * workspace, falling back to {@link CommonAmbiguousOrganizationError}.
     */
    AmbiguousOrganizationErrorFactory?: AmbiguousOrganizationErrorFactory;
    /**
     * Optional provenance guard consulted during {@link UpdateActiveRelationshipTitle}; when it
     * returns `true`, manually maintained `JobFunctionID` / `SeniorityLevelID` / `IsTopExecutive`
     * values are preserved instead of invalidated.
     */
    ShouldPreserveClassification?: RelationshipClassificationPreservationGuard;
    /**
     * Optional inline relationship classifier invoked by {@link BuildEmployerMoveEvent} /
     * {@link CreateOnMoveHook} before dispatching `OnPersonEmployerMoved`.
     */
    ClassifyRelationship?: RelationshipClassificationCallback;
    /** Optional structured `OnPersonEmployerMoved` listeners invoked via {@link DispatchEmployerMoveEvent}. */
    OnPersonEmployerMoved?: PersonEmployerMovedListener | ReadonlyArray<PersonEmployerMovedListener>;
}

/** Error thrown when an organization lookup matches multiple ambiguous organizations or conflicting domains. */
export class CommonAmbiguousOrganizationError extends Error {
    public readonly CandidateOrganizationIDs: string[];

    public constructor(message: string, candidateIDs: string[]) {
        super(message);
        this.name = 'AmbiguousOrganizationError';
        this.CandidateOrganizationIDs = candidateIDs;
    }
}

type AmbiguousOrgErrorCtor = new (message: string, candidateOrganizationIDs: string[]) => Error;

let cachedMjAmbiguousOrgCtor: AmbiguousOrgErrorCtor | null | undefined;

function resolveHostAmbiguousOrgErrorCtor(): AmbiguousOrgErrorCtor | null {
    if (cachedMjAmbiguousOrgCtor !== undefined) {
        return cachedMjAmbiguousOrgCtor;
    }
    try {
        const req = createRequire(import.meta.url);
        const mod = req('@memberjunction/actions-apollo') as Partial<{
            AmbiguousOrganizationError?: AmbiguousOrgErrorCtor;
        }>;
        cachedMjAmbiguousOrgCtor =
            typeof mod?.AmbiguousOrganizationError === 'function' ? mod.AmbiguousOrganizationError : null;
    } catch {
        cachedMjAmbiguousOrgCtor = null;
    }
    return cachedMjAmbiguousOrgCtor;
}

function createDefaultAmbiguousOrgErrorFactory(): AmbiguousOrganizationErrorFactory {
    return (message: string, candidateOrganizationIDs: string[]): Error => {
        const HostCtor = resolveHostAmbiguousOrgErrorCtor();
        if (HostCtor) {
            return new HostCtor(message, candidateOrganizationIDs);
        }
        return new CommonAmbiguousOrganizationError(message, candidateOrganizationIDs);
    };
}

interface PersonRow {
    ID: string;
    FirstName: string | null;
    LastName: string | null;
    Title: string | null;
    Email: string | null;
    PhotoURL: string | null;
}

interface ContactMethodRow {
    ID: string;
    PersonID: string | null;
    ContactTypeID: string;
    Value: string;
    Label: string | null;
    IsPrimary: boolean;
}

interface RelationshipRow {
    ID: string;
    RelationshipTypeID: string;
    FromPersonID: string | null;
    ToOrganizationID: string | null;
    ToOrganization: string | null;
    Title: string | null;
    StartDate: string | Date | null;
    EndDate: string | Date | null;
    Status: string;
    JobFunctionID: string | null;
    JobFunction: string | null;
    SeniorityLevelID: string | null;
    SeniorityLevel: string | null;
    IsTopExecutive?: boolean | null;
}

interface OrganizationRow {
    ID: string;
    Name: string | null;
    Website: string | null;
    Description: string | null;
    Phone: string | null;
    LogoURL: string | null;
}

interface IdentifiableRow {
    ID?: string | number | null;
}

type DynamicExternalRow = Record<string, string | number | boolean | Date | null | undefined>;

interface ActiveTransactionContext {
    /** Maps normalized RelationshipID -> normalized FromPersonID hydrated or created inside this transaction. */
    readonly hydratedRelOwners: Map<string, string>;
}

const activeSyncTxStorage = new AsyncLocalStorage<ActiveTransactionContext>();

/** Trims, lowercases, and validates an email address (matches `MJ#8528` `NormalizeEmail`). */
export function NormalizeEmailAddress(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') {
        return null;
    }
    const normalized = raw.trim().toLowerCase();
    if (!normalized || /\s/.test(normalized)) {
        return null;
    }
    const atIndex = normalized.indexOf('@');
    if (atIndex <= 0 || atIndex !== normalized.lastIndexOf('@')) {
        return null;
    }
    const domain = normalized.slice(atIndex + 1);
    if (!domain || !domain.includes('.') || domain.startsWith('.') || domain.endsWith('.')) {
        return null;
    }
    return normalized;
}

function safeDecodeURIComponent(value: string): string {
    try {
        return decodeURIComponent(value);
    } catch {
        return value;
    }
}

function extractLinkedInPathname(trimmed: string): string | null {
    if (trimmed.startsWith('/')) {
        return trimmed.split(/[?#]/)[0];
    }
    const withScheme = /^[a-z][a-z0-9+.-]*:\/\//i.test(trimmed) ? trimmed : `https://${trimmed}`;
    let parsed: URL;
    try {
        parsed = new URL(withScheme);
    } catch {
        return null;
    }
    const host = parsed.hostname.toLowerCase();
    if (host !== 'linkedin.com' && !host.endsWith('.linkedin.com')) {
        return null;
    }
    return parsed.pathname;
}

/**
 * Canonicalizes a LinkedIn personal profile URL to `/in/<slug>` (hostname-validated, lowercase,
 * percent-decoded Unicode slug, stripped of scheme/subdomain/query/fragment/subpaths).
 * Matches `MJ#8528` `NormalizeLinkedInURL` semantics exactly.
 */
export function NormalizeLinkedInProfilePath(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') {
        return null;
    }
    const trimmed = raw.trim();
    if (!trimmed) {
        return null;
    }

    const pathname = extractLinkedInPathname(trimmed);
    if (!pathname) {
        return null;
    }

    const segments = pathname.split('/').filter((segment) => segment.length > 0);
    if (segments.length < 2 || segments[0].toLowerCase() !== 'in') {
        return null;
    }

    const decodedSlug = safeDecodeURIComponent(segments[1]).trim().toLowerCase();
    if (!decodedSlug || decodedSlug.includes('/')) {
        return null;
    }

    return `/in/${decodedSlug}`;
}

/** Normalizes a website or domain value to a bare lowercase host (stripping scheme, `www.`, path, query, port). */
export function NormalizeOrganizationDomain(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') {
        return null;
    }
    let cleaned = raw.trim().toLowerCase();
    if (!cleaned) {
        return null;
    }
    cleaned = cleaned.replace(/^https?:\/\//, '');
    cleaned = cleaned.replace(/^www\./, '');
    const slashIdx = cleaned.indexOf('/');
    if (slashIdx >= 0) {
        cleaned = cleaned.slice(0, slashIdx);
    }
    const queryIdx = cleaned.indexOf('?');
    if (queryIdx >= 0) {
        cleaned = cleaned.slice(0, queryIdx);
    }
    const portIdx = cleaned.indexOf(':');
    if (portIdx >= 0) {
        cleaned = cleaned.slice(0, portIdx);
    }
    return cleaned.length > 0 ? cleaned : null;
}

/** Escapes SQL string quotes and `LIKE` wildcards (`!`, `%`, `_`, `[`) for `ESCAPE '!'` predicates. */
function escapeLikeLiteral(value: string): string {
    const escapedLike = value
        .replace(/!/g, '!!')
        .replace(/%/g, '!%')
        .replace(/_/g, '!_')
        .replace(/\[/g, '![');
    return EscapeSQLString(escapedLike);
}

function normalizeWhitespaceToken(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') {
        return null;
    }
    const cleaned = raw.trim().replace(/\s+/g, ' ').toLowerCase();
    return cleaned.length > 0 ? cleaned : null;
}

function buildNormalizedNameFilter(fieldName: string, normalizedLowerName: string): string {
    const tokens = normalizedLowerName.split(' ').filter((t) => t.length > 0);
    if (tokens.length <= 1) {
        return `LOWER(LTRIM(RTRIM(${fieldName}))) = '${EscapeSQLString(normalizedLowerName)}'`;
    }
    const pattern = tokens.map(escapeLikeLiteral).join('%');
    return `LOWER(LTRIM(RTRIM(${fieldName}))) LIKE '${pattern}' ESCAPE '!'`;
}

function buildLinkedInPrefilter(fieldName: string, normalizedLinkedInPath: string): string {
    const slug = normalizedLinkedInPath.replace(/^\/in\//, '');
    return `(LOWER(${fieldName}) LIKE '%/in/${escapeLikeLiteral(slug)}%' ESCAPE '!' OR LOWER(${fieldName}) LIKE '%/in/%!%%' ESCAPE '!')`;
}

function appendKeysetCursor(baseFilter: string | undefined, lastId: string | null): string | undefined {
    if (!lastId) {
        return baseFilter;
    }
    const cursorClause = `ID > '${EscapeSQLString(lastId)}'`;
    if (!baseFilter || baseFilter.trim().length === 0) {
        return cursorClause;
    }
    return `(${baseFilter}) AND ${cursorClause}`;
}

function extractCanonicalRowKey(row: IdentifiableRow): { canonicalKey: string; rawId: string } | null {
    if (row?.ID === null || row?.ID === undefined) {
        return null;
    }
    const rawId = String(row.ID).trim();
    if (!rawId) {
        return null;
    }
    return {
        canonicalKey: IsValidUUID(rawId) ? NormalizeUUID(rawId) : rawId,
        rawId,
    };
}

function parseOptionalDate(value: string | Date | null | undefined): Date | null {
    if (!value) {
        return null;
    }
    if (value instanceof Date) {
        return Number.isNaN(value.getTime()) ? null : value;
    }
    const d = new Date(value);
    return Number.isNaN(d.getTime()) ? null : d;
}

function toUuidString(value: string | number | null | undefined): string | null {
    if (value === null || value === undefined) {
        return null;
    }
    const str = String(value).trim();
    return str.length > 0 ? str : null;
}

function chunkArray<T>(items: ReadonlyArray<T>, chunkSize: number): T[][] {
    const chunks: T[][] = [];
    for (let i = 0; i < items.length; i += chunkSize) {
        chunks.push(items.slice(i, i + chunkSize));
    }
    return chunks;
}

function sqlGuidList(ids: ReadonlyArray<string>): string {
    const valid = ids.filter((id) => IsValidUUID(id));
    return valid.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
}

function requireValidEntityField(entityInfo: EntityInfo, fieldName: string, roleLabel: string): string {
    const matched = (entityInfo.Fields ?? []).find((f) => f.Name.toLowerCase() === fieldName.toLowerCase());
    if (!matched) {
        throw new Error(
            `External identity mapping field '${fieldName}' (${roleLabel}) does not exist on entity '${entityInfo.Name}'.`,
        );
    }
    return matched.Name;
}

interface ResolvedMetadataExternalIdentityConfig {
    EntityInfo: EntityInfo;
    EntityName: string;
    PersonIDField: string;
    ExternalIDField: string;
    SourceSystemField: string;
    ExplicitSourceSystemValue: string | null;
    MatchStatusField: string | null;
    MatchedStatusValue: string;
    LastCheckedAtField: string | null;
    LastMatchedAtField: string | null;
}

type RunCompleteViewFn = <T extends IdentifiableRow>(params: RunViewParams, label: string) => Promise<T[]>;
type RunCompleteViewsFn = <T extends IdentifiableRow[]>(
    queries: { [K in keyof T]: RunViewParams },
    label: string,
) => Promise<{ [K in keyof T]: T[K][] }>;

/**
 * Isolated `#282`-compatible metadata-validated fallback implementation of
 * {@link CommonExternalIdentityStore}, used only when no typed `ExternalIdentityStore` delegate is
 * provided and `MJ_BizApps_Common: Person External Identities` is installed and readable.
 *
 * Security & correctness invariants:
 * - Fail-closed permissions: null/undefined permission results are treated as denied.
 * - Explicit `SourceSystemValue` override is honored across every read and write path.
 * - Batches independent ownership and person lookups in a single `RunViews` call.
 */
class MetadataExternalIdentityStore implements CommonExternalIdentityStore {
    private readonly provider: CommonMoverSyncProvider;
    private readonly user: UserInfo;
    private readonly cfg: ResolvedMetadataExternalIdentityConfig;
    private readonly runCompleteView: RunCompleteViewFn;
    private readonly runCompleteViews: RunCompleteViewsFn;

    public constructor(
        provider: CommonMoverSyncProvider,
        user: UserInfo,
        cfg: ResolvedMetadataExternalIdentityConfig,
        runCompleteView: RunCompleteViewFn,
        runCompleteViews: RunCompleteViewsFn,
    ) {
        this.provider = provider;
        this.user = user;
        this.cfg = cfg;
        this.runCompleteView = runCompleteView;
        this.runCompleteViews = runCompleteViews;
    }

    private effectiveSourceSystem(callerSourceSystem: string): string {
        return this.cfg.ExplicitSourceSystemValue ?? callerSourceSystem;
    }

    private ensureReadPermission(): boolean {
        const perms = this.cfg.EntityInfo.GetUserPermisions?.(this.user);
        return perms !== null && perms !== undefined && perms.CanRead === true;
    }

    private ensureWritePermission(isCreate: boolean): boolean {
        const perms = this.cfg.EntityInfo.GetUserPermisions?.(this.user);
        if (perms === null || perms === undefined) {
            return false;
        }
        return isCreate ? perms.CanCreate === true : perms.CanUpdate === true;
    }

    private baseSourceFilter(sourceSystem: string): string {
        return `${this.cfg.SourceSystemField} = '${EscapeSQLString(this.effectiveSourceSystem(sourceSystem))}'`;
    }

    private matchedFilter(): string[] {
        return this.cfg.MatchStatusField
            ? [`${this.cfg.MatchStatusField} = '${EscapeSQLString(this.cfg.MatchedStatusValue)}'`]
            : [];
    }

    private projectionFields(): string[] {
        const fields = ['ID', this.cfg.PersonIDField, this.cfg.ExternalIDField, this.cfg.SourceSystemField];
        if (this.cfg.MatchStatusField) fields.push(this.cfg.MatchStatusField);
        if (this.cfg.LastCheckedAtField) fields.push(this.cfg.LastCheckedAtField);
        if (this.cfg.LastMatchedAtField) fields.push(this.cfg.LastMatchedAtField);
        return fields;
    }

    /** Builds a `RunViewParams` entry for single-batch inclusion inside `hydratePeopleByIDs` (M13). */
    public BuildPersonBatchViewParams(personIDs: ReadonlyArray<string>, sourceSystem: string): RunViewParams | null {
        if (!this.ensureReadPermission() || personIDs.length === 0) {
            return null;
        }
        const inPeople = sqlGuidList(personIDs);
        if (!inPeople) {
            return null;
        }
        const filters = [
            `${this.cfg.PersonIDField} IN (${inPeople})`,
            this.baseSourceFilter(sourceSystem),
            ...this.matchedFilter(),
        ];
        return {
            EntityName: this.cfg.EntityName,
            ExtraFilter: filters.join(' AND '),
            Fields: this.projectionFields(),
            OrderBy: 'ID ASC',
            ResultType: 'simple',
            BypassCache: true,
            CacheLocal: false,
        };
    }

    public ParseRows(rows: ReadonlyArray<DynamicExternalRow>, sourceSystem: string): CommonExternalIdentityRecord[] {
        const resolvedSource = this.effectiveSourceSystem(sourceSystem);
        const records: CommonExternalIdentityRecord[] = [];
        for (const row of rows) {
            const parsed = this.toRecord(row, resolvedSource);
            if (parsed) {
                records.push(parsed);
            }
        }
        return records;
    }

    public async FindPersonIDsByExternalID(externalID: string, sourceSystem: string): Promise<string[]> {
        if (!this.ensureReadPermission()) {
            return [];
        }
        const filters = [
            `${this.cfg.ExternalIDField} = '${EscapeSQLString(externalID)}'`,
            this.baseSourceFilter(sourceSystem),
            ...this.matchedFilter(),
        ];
        const rows = await this.runCompleteView<DynamicExternalRow>(
            {
                EntityName: this.cfg.EntityName,
                ExtraFilter: filters.join(' AND '),
                Fields: ['ID', this.cfg.PersonIDField, this.cfg.ExternalIDField],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            `query ${this.cfg.EntityName} by external ID`,
        );
        const ids = new UUIDSet();
        for (const row of rows) {
            const pid = toUuidString(row[this.cfg.PersonIDField] as string | null | undefined);
            if (pid && IsValidUUID(pid)) {
                ids.Add(pid);
            }
        }
        return Array.from(ids);
    }

    public async FindRecentMatches(
        externalIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]> {
        if (!this.ensureReadPermission() || externalIDs.length === 0) {
            return [];
        }
        const resolvedSource = this.effectiveSourceSystem(sourceSystem);
        const batches = chunkArray(externalIDs, IN_BATCH_CHUNK_SIZE);
        const queries: RunViewParams[] = batches.map((batch) => {
            const inClause = batch.map((id) => `'${EscapeSQLString(id)}'`).join(', ');
            const filters = [
                `${this.cfg.ExternalIDField} IN (${inClause})`,
                this.baseSourceFilter(resolvedSource),
                ...this.matchedFilter(),
            ];
            return {
                EntityName: this.cfg.EntityName,
                ExtraFilter: filters.join(' AND '),
                Fields: this.projectionFields(),
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            };
        });

        const batchedResults = await this.runCompleteViews<DynamicExternalRow[]>(queries, `query recent matches in ${this.cfg.EntityName}`);
        const records: CommonExternalIdentityRecord[] = [];
        for (const page of batchedResults) {
            records.push(...this.ParseRows(page, resolvedSource));
        }
        return records;
    }

    public async LoadByPersonIDs(
        personIDs: ReadonlyArray<string>,
        sourceSystem: string,
    ): Promise<CommonExternalIdentityRecord[]> {
        if (!this.ensureReadPermission() || personIDs.length === 0) {
            return [];
        }
        const resolvedSource = this.effectiveSourceSystem(sourceSystem);
        const queries: RunViewParams[] = [];
        for (const batch of chunkArray(personIDs, IN_BATCH_CHUNK_SIZE)) {
            const params = this.BuildPersonBatchViewParams(batch, resolvedSource);
            if (params) {
                queries.push(params);
            }
        }
        if (queries.length === 0) {
            return [];
        }
        const batchedResults = await this.runCompleteViews<DynamicExternalRow[]>(
            queries,
            `hydrate ${this.cfg.EntityName} by person IDs`,
        );
        const records: CommonExternalIdentityRecord[] = [];
        for (const page of batchedResults) {
            records.push(...this.ParseRows(page, resolvedSource));
        }
        return records;
    }

    public async UpsertMatchedIdentity(input: {
        PersonID: string;
        ExternalID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean> {
        if (!this.ensureReadPermission()) {
            return false;
        }
        const trimmedExternalID = input.ExternalID.trim();
        if (!trimmedExternalID || !IsValidUUID(input.PersonID)) {
            return false;
        }
        const resolvedSource = this.effectiveSourceSystem(input.SourceSystem);

        // M13 + H4: Batch ownership check (SourceSystem, ExternalID) and person lookup (PersonID, SourceSystem) in ONE RunViews call.
        const [ownerRows, personRows] = await this.runCompleteViews<[DynamicExternalRow, DynamicExternalRow]>(
            [
                {
                    EntityName: this.cfg.EntityName,
                    ExtraFilter: `${this.baseSourceFilter(resolvedSource)} AND ${this.cfg.ExternalIDField} = '${EscapeSQLString(trimmedExternalID)}'`,
                    Fields: ['ID', this.cfg.PersonIDField, this.cfg.ExternalIDField],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
                {
                    EntityName: this.cfg.EntityName,
                    ExtraFilter: `${this.cfg.PersonIDField} = '${EscapeSQLString(input.PersonID)}' AND ${this.baseSourceFilter(resolvedSource)}`,
                    Fields: ['ID', this.cfg.PersonIDField, this.cfg.ExternalIDField],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
            ],
            `reconcile external identity in ${this.cfg.EntityName}`,
        );

        for (const ownerRow of ownerRows) {
            const ownerPersonId = toUuidString(ownerRow[this.cfg.PersonIDField] as string | null | undefined);
            if (ownerPersonId && !UUIDsEqual(ownerPersonId, input.PersonID)) {
                LogError(
                    `CommonApolloMoverSyncAdapter: external ID '${trimmedExternalID}' (${resolvedSource}) is already owned by another person (${ownerPersonId}).`,
                );
                return false;
            }
        }

        const existingId = toUuidString(personRows[0]?.['ID'] as string | null | undefined);
        const isCreate = !existingId;
        if (!this.ensureWritePermission(isCreate)) {
            return false;
        }

        const entity = await this.provider.GetEntityObject<BaseEntity>(this.cfg.EntityName, this.user);
        if (existingId) {
            const loaded = await entity.InnerLoad(new CompositeKey([{ FieldName: 'ID', Value: existingId }]));
            if (!loaded) {
                return false;
            }
            this.assignMetadataFields(entity, {
                [this.cfg.ExternalIDField]: trimmedExternalID,
                ...(this.cfg.MatchStatusField ? { [this.cfg.MatchStatusField]: this.cfg.MatchedStatusValue } : {}),
                ...(this.cfg.LastCheckedAtField ? { [this.cfg.LastCheckedAtField]: input.ObservedAt } : {}),
                ...(this.cfg.LastMatchedAtField ? { [this.cfg.LastMatchedAtField]: input.ObservedAt } : {}),
            });
            return entity.Save();
        }

        entity.NewRecord();
        this.assignMetadataFields(entity, {
            [this.cfg.PersonIDField]: input.PersonID,
            [this.cfg.SourceSystemField]: resolvedSource,
            [this.cfg.ExternalIDField]: trimmedExternalID,
            ...(this.cfg.MatchStatusField ? { [this.cfg.MatchStatusField]: this.cfg.MatchedStatusValue } : {}),
            ...(this.cfg.LastCheckedAtField ? { [this.cfg.LastCheckedAtField]: input.ObservedAt } : {}),
            ...(this.cfg.LastMatchedAtField ? { [this.cfg.LastMatchedAtField]: input.ObservedAt } : {}),
        });
        return entity.Save();
    }

    public async TouchLastMatchedAt(input: {
        PersonID: string;
        SourceSystem: string;
        ObservedAt: Date;
    }): Promise<boolean> {
        if (!this.ensureReadPermission() || !this.ensureWritePermission(false)) {
            return false;
        }
        if (!this.cfg.LastCheckedAtField && !this.cfg.LastMatchedAtField) {
            return true;
        }
        const resolvedSource = this.effectiveSourceSystem(input.SourceSystem);
        const filters = [
            `${this.cfg.PersonIDField} = '${EscapeSQLString(input.PersonID)}'`,
            this.baseSourceFilter(resolvedSource),
            ...this.matchedFilter(),
        ];
        const rows = await this.runCompleteView<DynamicExternalRow>(
            {
                EntityName: this.cfg.EntityName,
                ExtraFilter: filters.join(' AND '),
                Fields: ['ID'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            `touch external identity timestamp in ${this.cfg.EntityName}`,
        );
        if (rows.length === 0) {
            return true;
        }

        for (const row of rows) {
            const rowId = toUuidString(row['ID'] as string | null | undefined);
            if (!rowId) continue;
            const entity = await this.provider.GetEntityObject<BaseEntity>(this.cfg.EntityName, this.user);
            const loaded = await entity.InnerLoad(new CompositeKey([{ FieldName: 'ID', Value: rowId }]));
            if (!loaded) {
                return false;
            }
            this.assignMetadataFields(entity, {
                ...(this.cfg.LastCheckedAtField ? { [this.cfg.LastCheckedAtField]: input.ObservedAt } : {}),
                ...(this.cfg.LastMatchedAtField ? { [this.cfg.LastMatchedAtField]: input.ObservedAt } : {}),
            });
            if (!(await entity.Save())) {
                return false;
            }
        }
        return true;
    }

    /** Applies pre-validated field updates via `BaseEntity.SetMany` (used only by the optional metadata fallback). */
    private assignMetadataFields(entity: BaseEntity, values: Record<string, string | Date>): void {
        if (typeof entity.SetMany === 'function') {
            entity.SetMany(values, true);
            return;
        }
        for (const [field, value] of Object.entries(values)) {
            entity.Set(field, value);
        }
    }

    private toRecord(row: DynamicExternalRow, fallbackSource: string): CommonExternalIdentityRecord | null {
        const pid = toUuidString(row[this.cfg.PersonIDField] as string | null | undefined);
        const extId = toUuidString(row[this.cfg.ExternalIDField] as string | null | undefined);
        if (!pid || !IsValidUUID(pid) || !extId) {
            return null;
        }
        const source =
            toUuidString(row[this.cfg.SourceSystemField] as string | null | undefined) ?? fallbackSource;
        const status = this.cfg.MatchStatusField
            ? (toUuidString(row[this.cfg.MatchStatusField] as string | null | undefined) ?? this.cfg.MatchedStatusValue)
            : this.cfg.MatchedStatusValue;
        const lastCheckedAt = this.cfg.LastCheckedAtField
            ? parseOptionalDate(row[this.cfg.LastCheckedAtField] as string | Date | null | undefined)
            : null;
        const lastMatchedAt = this.cfg.LastMatchedAtField
            ? parseOptionalDate(row[this.cfg.LastMatchedAtField] as string | Date | null | undefined)
            : null;
        return {
            PersonID: pid,
            ExternalID: extId,
            SourceSystem: source,
            MatchStatus: status,
            LastCheckedAt: lastCheckedAt,
            LastMatchedAt: lastMatchedAt,
        };
    }
}

/**
 * BizApps Common storage adapter structurally implementing `MJ#8528`'s `IApolloPersonStoreAdapter`
 * contract over `Person`, `Organization`, `Relationship`, `ContactMethod`, and optional
 * multi-provider `PersonExternalIdentity`.
 */
export class CommonApolloMoverSyncAdapter {
    private readonly provider: CommonMoverSyncProvider;
    private readonly user: UserInfo;
    private readonly employeeTypeID: string;
    private readonly employmentTypeIDs: string[];
    private readonly employmentTypeIDSet: UUIDSet;
    private readonly emailContactTypeID: string;
    private readonly linkedInContactTypeID: string;
    private readonly providerName: string;
    private readonly externalIdentityStoreOverride: CommonExternalIdentityStore | null | undefined;
    private readonly externalIdentityMappingOverride: CommonExternalIdentityMapping | null | undefined;
    private readonly txRunner: CommonSyncTransactionRunner;
    private readonly ambiguousOrgErrorFactory: AmbiguousOrganizationErrorFactory;
    private readonly shouldPreserveClassification?: RelationshipClassificationPreservationGuard;
    private readonly classifyRelationshipCallback?: RelationshipClassificationCallback;
    private readonly moveListeners: PersonEmployerMovedListener[];

    public constructor(config: CommonApolloMoverSyncAdapterConfig) {
        if (!config.Provider) {
            throw new Error('CommonApolloMoverSyncAdapter requires an explicit Provider.');
        }
        if (!config.ContextUser) {
            throw new Error('CommonApolloMoverSyncAdapter requires an explicit ContextUser.');
        }
        this.provider = config.Provider;
        this.user = config.ContextUser;
        this.employeeTypeID = config.EmployeeRelationshipTypeID ?? COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID;
        if (!IsValidUUID(this.employeeTypeID)) {
            throw new Error(`Invalid EmployeeRelationshipTypeID '${this.employeeTypeID}'.`);
        }

        const typeSet = new UUIDSet();
        typeSet.Add(this.employeeTypeID);
        for (const extraId of config.EmploymentRelationshipTypeIDs ?? []) {
            if (IsValidUUID(extraId)) {
                typeSet.Add(extraId);
            }
        }
        this.employmentTypeIDSet = typeSet;
        this.employmentTypeIDs = Array.from(typeSet);
        this.emailContactTypeID = config.EmailContactTypeID ?? COMMON_EMAIL_CONTACT_TYPE_ID;
        this.linkedInContactTypeID = config.LinkedInContactTypeID ?? COMMON_LINKEDIN_CONTACT_TYPE_ID;
        this.providerName =
            (config.ProviderName ?? DEFAULT_MOVER_SYNC_PROVIDER).trim() || DEFAULT_MOVER_SYNC_PROVIDER;
        this.externalIdentityStoreOverride = config.ExternalIdentityStore;
        this.externalIdentityMappingOverride = config.ExternalIdentity;
        this.ambiguousOrgErrorFactory =
            config.AmbiguousOrganizationErrorFactory ?? createDefaultAmbiguousOrgErrorFactory();
        this.shouldPreserveClassification = config.ShouldPreserveClassification;
        this.classifyRelationshipCallback = config.ClassifyRelationship;

        if (config.TransactionRunner) {
            this.txRunner = config.TransactionRunner;
        } else {
            if (
                this.provider.SupportsEntityTransactions !== true ||
                typeof this.provider.BeginEntityTransaction !== 'function'
            ) {
                throw new Error(
                    'CommonApolloMoverSyncAdapter requires a transaction-capable Provider (SupportsEntityTransactions === true) or an explicit atomic TransactionRunner.',
                );
            }
            this.txRunner = <T>(work: () => Promise<T>): Promise<T> => RunInEntityTransaction(this.provider, work);
        }

        this.moveListeners = Array.isArray(config.OnPersonEmployerMoved)
            ? [...config.OnPersonEmployerMoved]
            : config.OnPersonEmployerMoved
              ? [config.OnPersonEmployerMoved]
              : [];

        // Eagerly validate explicit external-identity mapping if provided so misconfigurations fail fast.
        if (this.externalIdentityStoreOverride === undefined && this.externalIdentityMappingOverride) {
            this.resolveExternalIdentityStore();
        }
    }

    public get LockScope(): object {
        return this.provider;
    }

    public get SupportsOrganizationAffiliation(): boolean {
        return true;
    }

    public RunInTransaction<T>(work: () => Promise<T>): Promise<T> {
        const existingTx = activeSyncTxStorage.getStore();
        const txCtx: ActiveTransactionContext = existingTx ?? { hydratedRelOwners: new Map<string, string>() };
        return activeSyncTxStorage.run(txCtx, () => this.txRunner(work));
    }

    /** Registers an additional `OnPersonEmployerMoved` listener on this adapter instance. */
    public RegisterEmployerMoveListener(listener: PersonEmployerMovedListener): () => void {
        this.moveListeners.push(listener);
        return () => {
            const idx = this.moveListeners.indexOf(listener);
            if (idx >= 0) {
                this.moveListeners.splice(idx, 1);
            }
        };
    }

    /**
     * Returns an `OnMove` callback compatible with `ApolloPersonSyncEngine`'s `PersonSyncOptions.OnMove`
     * that optionally classifies the created `Relationship` inline, verifies relationship ownership,
     * hydrates its derived classification, and dispatches a structured {@link PersonEmployerMovedEvent}.
     */
    public CreateOnMoveHook(
        extraListener?: PersonEmployerMovedListener,
        inlineClassifier?: RelationshipClassificationCallback,
    ): (event: CommonRawPersonMoveEvent) => Promise<void> {
        return async (rawEvent: CommonRawPersonMoveEvent): Promise<void> => {
            const classifier = inlineClassifier ?? this.classifyRelationshipCallback;
            let inlineOverride: RelationshipClassificationOverride | undefined;
            const newRelationshipId = toUuidString(rawEvent.CreatedRelationshipID);
            if (classifier && newRelationshipId && IsValidUUID(newRelationshipId)) {
                const classified = await classifier(newRelationshipId, rawEvent);
                if (classified) {
                    inlineOverride = classified;
                }
            }
            await this.DispatchEmployerMoveEvent(rawEvent, inlineOverride, extraListener);
        };
    }

    /**
     * Hydrates a raw `PersonMoveEvent` with the destination `Relationship`'s derived classification
     * (`JobFunction`, `SeniorityLevel`, `IsTopExecutive`) from BizApps Common:
     * - ALWAYS verifies that `CreatedRelationshipID` exists and matches `PersonID` and
     *   `NewOrganizationID` (even when a full classification override is supplied — M11).
     * - Distinguishes `'Classified'` from `'Pending'` (`isTopExecutive: null`); partial FK
     *   population (`JobFunctionID`/`SeniorityLevelID` without an explicit `IsTopExecutive` decision)
     *   stays `'Pending'` so withheld executive classifications never masquerade as `false` (H8).
     */
    public async BuildEmployerMoveEvent(
        rawEvent: CommonRawPersonMoveEvent,
        override?: RelationshipClassificationOverride,
    ): Promise<PersonEmployerMovedEvent> {
        const personId = toUuidString(rawEvent.PersonID) ?? '';
        const originOrganizationId = toUuidString(rawEvent.PreviousOrganizationID);
        const destinationOrganizationId = toUuidString(rawEvent.NewOrganizationID);
        const newRelationshipId = toUuidString(rawEvent.CreatedRelationshipID);

        let jobFunctionId: string | null = null;
        let jobFunctionCode: string | null = null;
        let seniorityLevelId: string | null = null;
        let seniorityLevelCode: string | null = null;
        let isTopExecutive: boolean | null = null;
        let classificationStatus: EmployerMoveClassificationStatus = 'Pending';

        // M11: Fail closed — require a valid PersonID and valid CreatedRelationshipID verified against DB ownership/destination.
        let relationshipVerified = false;
        let relRow: RelationshipRow | null = null;
        if (IsValidUUID(personId) && newRelationshipId && IsValidUUID(newRelationshipId)) {
            relRow = await this.loadVerifiedRelationshipSummary(
                newRelationshipId,
                personId,
                destinationOrganizationId,
            );
            relationshipVerified = relRow !== null;
        }

        if (relationshipVerified) {
            if (relRow) {
                jobFunctionId = relRow.JobFunctionID ?? null;
                jobFunctionCode = relRow.JobFunction ?? null;
                seniorityLevelId = relRow.SeniorityLevelID ?? null;
                seniorityLevelCode = relRow.SeniorityLevel ?? null;
                // H8: Default false cannot distinguish unclassified/withheld from confirmed negative;
                // only treat DB IsTopExecutive === true as confirmed unless explicit override supplies true/false.
                if (relRow.IsTopExecutive === true) {
                    classificationStatus = 'Classified';
                    isTopExecutive = true;
                }
            }

            if (override) {
                if (override.JobFunctionID !== undefined) {
                    jobFunctionId = override.JobFunctionID;
                }
                if (override.JobFunctionCode !== undefined) {
                    jobFunctionCode = override.JobFunctionCode;
                }
                if (override.SeniorityLevelID !== undefined) {
                    seniorityLevelId = override.SeniorityLevelID;
                }
                if (override.SeniorityLevelCode !== undefined) {
                    seniorityLevelCode = override.SeniorityLevelCode;
                }
                if (override.IsTopExecutive !== undefined) {
                    isTopExecutive = override.IsTopExecutive;
                    classificationStatus = override.IsTopExecutive !== null ? 'Classified' : 'Pending';
                }
            }
        }

        const endedRelationshipIds = rawEvent.EndedRelationshipIDs
            .map((id) => toUuidString(id))
            .filter((id): id is string => id !== null);

        return {
            personId,
            originOrganizationId,
            destinationOrganizationId,
            newRelationshipId,
            endedRelationshipIds,
            previousTitle: rawEvent.PreviousTitle ?? null,
            newTitle: rawEvent.NewTitle ?? null,
            previousEmail: rawEvent.PreviousEmail ?? null,
            newEmail: rawEvent.NewEmail ?? null,
            emailChanged: rawEvent.EmailChanged,
            effectiveDate: rawEvent.EffectiveDate,
            matchedBy: rawEvent.MatchedBy,
            classificationStatus,
            jobFunctionId,
            jobFunctionCode,
            seniorityLevelId,
            seniorityLevelCode,
            isTopExecutive,
        };
    }

    /**
     * Builds and dispatches a structured {@link PersonEmployerMovedEvent} to all registered
     * `OnPersonEmployerMoved` listeners (and any per-call listener). Every listener runs
     * independently; if one or more throw, an aggregated error is thrown after all listeners finish.
     */
    public async DispatchEmployerMoveEvent(
        rawEvent: CommonRawPersonMoveEvent,
        override?: RelationshipClassificationOverride,
        extraListener?: PersonEmployerMovedListener,
    ): Promise<PersonEmployerMovedEvent> {
        const structured = await this.BuildEmployerMoveEvent(rawEvent, override);
        const listeners = extraListener ? [...this.moveListeners, extraListener] : [...this.moveListeners];
        const listenerErrors: string[] = [];
        for (const listener of listeners) {
            try {
                await listener(structured);
            } catch (err: unknown) {
                const msg = err instanceof Error ? err.message : String(err);
                listenerErrors.push(msg);
                LogError(`CommonApolloMoverSyncAdapter: OnPersonEmployerMoved listener failed: ${msg}`);
            }
        }
        if (listenerErrors.length > 0) {
            throw new Error(
                `${listenerErrors.length} OnPersonEmployerMoved listener(s) failed: ${listenerErrors.join('; ')}`,
            );
        }
        return structured;
    }

    // ─── Cross-Org Identity Lookups ──────────────────────────────────────────

    public async FindByApolloPersonID(apolloPersonID: string): Promise<CommonStoredPersonRecord[]> {
        const trimmed = apolloPersonID.trim();
        if (!trimmed) {
            return [];
        }
        const store = this.resolveExternalIdentityStore();
        if (!store) {
            return [];
        }

        const personIDs = await store.FindPersonIDsByExternalID(trimmed, this.providerName);
        return this.hydratePeopleByIDs(personIDs);
    }

    public async FindByNormalizedLinkedInURL(normalizedLinkedInPath: string): Promise<CommonStoredPersonRecord[]> {
        const target = NormalizeLinkedInProfilePath(normalizedLinkedInPath);
        if (!target) {
            return [];
        }

        const rows = await this.runCompleteView<ContactMethodRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                ExtraFilter: `ContactTypeID = '${EscapeSQLString(this.linkedInContactTypeID)}' AND ${buildLinkedInPrefilter('Value', target)}`,
                Fields: ['ID', 'PersonID', 'ContactTypeID', 'Value', 'Label', 'IsPrimary'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            'query LinkedIn ContactMethods',
        );

        const ids = new UUIDSet();
        for (const row of rows) {
            if (!row.PersonID || !IsValidUUID(row.PersonID)) {
                continue;
            }
            if (NormalizeLinkedInProfilePath(row.Value) === target) {
                ids.Add(row.PersonID);
            }
        }
        const people = await this.hydratePeopleByIDs(Array.from(ids));

        // M8: If a matched person holds multiple conflicting primary LinkedIn profiles, surface a
        // conflicting primary LinkedInURL so MJ#8528's conflict detector holds the record for review.
        for (const person of people) {
            if (person.ConflictingLinkedInURLs && person.ConflictingLinkedInURLs.length > 1) {
                const conflictingOther = person.ConflictingLinkedInURLs.find(
                    (url) => NormalizeLinkedInProfilePath(url) !== target,
                );
                if (conflictingOther) {
                    person.LinkedInURL = conflictingOther;
                }
            }
        }

        return people;
    }

    public async FindByEmail(normalizedEmail: string): Promise<CommonStoredPersonRecord[]> {
        const target = NormalizeEmailAddress(normalizedEmail);
        if (!target) {
            return [];
        }

        const escaped = EscapeSQLString(target);
        const [cmRows, personRows] = await this.runCompleteViews<[ContactMethodRow, PersonRow]>(
            [
                {
                    EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                    ExtraFilter: `ContactTypeID = '${EscapeSQLString(this.emailContactTypeID)}' AND LOWER(LTRIM(RTRIM(Value))) = '${escaped}'`,
                    Fields: ['ID', 'PersonID', 'Value'],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
                {
                    EntityName: COMMON_MOVER_ENTITIES.Person,
                    ExtraFilter: `LOWER(LTRIM(RTRIM(Email))) = '${escaped}'`,
                    Fields: ['ID', 'Email'],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
            ],
            'query People and ContactMethods by email',
        );

        const ids = new UUIDSet();
        for (const row of cmRows) {
            if (row.PersonID && IsValidUUID(row.PersonID) && NormalizeEmailAddress(row.Value) === target) {
                ids.Add(row.PersonID);
            }
        }
        for (const row of personRows) {
            if (row.ID && IsValidUUID(row.ID) && NormalizeEmailAddress(row.Email) === target) {
                ids.Add(row.ID);
            }
        }
        return this.hydratePeopleByIDs(Array.from(ids));
    }

    public async FindByNormalizedName(
        normalizedFirstName: string,
        normalizedLastName: string,
    ): Promise<CommonStoredPersonRecord[]> {
        const first = normalizeWhitespaceToken(normalizedFirstName);
        const last = normalizeWhitespaceToken(normalizedLastName);
        if (!first || !last) {
            return [];
        }

        const rows = await this.runCompleteView<PersonRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.Person,
                ExtraFilter: `${buildNormalizedNameFilter('FirstName', first)} AND ${buildNormalizedNameFilter('LastName', last)}`,
                Fields: ['ID', 'FirstName', 'LastName'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            'query People by normalized name',
        );

        const ids = new UUIDSet();
        for (const row of rows) {
            if (
                row.ID &&
                IsValidUUID(row.ID) &&
                normalizeWhitespaceToken(row.FirstName) === first &&
                normalizeWhitespaceToken(row.LastName) === last
            ) {
                ids.Add(row.ID);
            }
        }
        return this.hydratePeopleByIDs(Array.from(ids));
    }

    public async LoadPersonByID(personID: string | number): Promise<CommonStoredPersonRecord | null> {
        const id = toUuidString(personID);
        if (!id || !IsValidUUID(id)) {
            return null;
        }
        const rows = await this.hydratePeopleByIDs([id]);
        return rows[0] ?? null;
    }

    // ─── Person, Email & Employment Relationship Mutations ───────────────────

    public async CreatePerson(input: CommonCreatePersonInput): Promise<CommonCreatePersonResult> {
        const person = await this.provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
            COMMON_MOVER_ENTITIES.Person,
            this.user,
        );
        person.NewRecord();
        person.FirstName = input.FirstName ?? '';
        person.LastName = input.LastName ?? '';
        person.Title = input.Title;
        person.Email = input.PrimaryEmail;
        person.PhotoURL = input.PhotoURL;
        person.Status = 'Active';

        const saved = await person.Save();
        if (!saved) {
            throw new Error(`Failed to create Person: ${person.LatestResult?.CompleteMessage ?? 'unknown error'}`);
        }

        const personID = person.ID;

        if (input.PrimaryEmail) {
            const emailOk = await this.upsertSingleEmailContactMethod(personID, input.PrimaryEmail, true, 'Work');
            if (!emailOk) {
                throw new Error(`Failed to create primary email ContactMethod for person '${personID}'.`);
            }
        }

        if (input.LinkedInURL) {
            const linkedInOk = await this.upsertLinkedInContactMethod(personID, input.LinkedInURL);
            if (!linkedInOk) {
                throw new Error(`Failed to create LinkedIn ContactMethod for person '${personID}'.`);
            }
        }

        if (input.ApolloPersonID) {
            const store = this.resolveExternalIdentityStore();
            if (store) {
                const extOk = await store.UpsertMatchedIdentity({
                    PersonID: personID,
                    ExternalID: input.ApolloPersonID,
                    SourceSystem: this.providerName,
                    ObservedAt: input.EnrichedAt,
                });
                if (!extOk) {
                    throw new Error(`Failed to create ExternalIdentity for person '${personID}'.`);
                }
            }
        }

        let relationshipID: string | null = null;
        const orgId = toUuidString(input.OrganizationID);
        if (orgId && IsValidUUID(orgId)) {
            relationshipID = await this.CreateEmploymentRelationship({
                PersonID: personID,
                OrganizationID: orgId,
                OrganizationName: input.OrganizationName,
                Title: input.Title,
                StartDate: input.StartDate ?? input.EnrichedAt,
            });
        }

        return { PersonID: personID, RelationshipID: relationshipID };
    }

    public async UpdatePersonFields(personID: string | number, fields: CommonPersonFieldPatch): Promise<boolean> {
        const id = toUuidString(personID);
        if (!id || !IsValidUUID(id)) {
            return false;
        }

        const person = await this.provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
            COMMON_MOVER_ENTITIES.Person,
            this.user,
        );
        if (!(await person.Load(id))) {
            return false;
        }

        let touched = false;
        if (fields.FirstName !== undefined && fields.FirstName !== null) {
            person.FirstName = fields.FirstName;
            touched = true;
        }
        if (fields.LastName !== undefined && fields.LastName !== null) {
            person.LastName = fields.LastName;
            touched = true;
        }
        if (fields.Title !== undefined) {
            person.Title = fields.Title;
            touched = true;
        }
        if (fields.PhotoURL !== undefined) {
            person.PhotoURL = fields.PhotoURL;
            touched = true;
        }

        if (touched) {
            const saved = await person.Save();
            if (!saved) {
                LogError(
                    `CommonApolloMoverSyncAdapter: failed to update Person ${id}: ${person.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                );
                return false;
            }
        }

        if (fields.LinkedInURL) {
            const ok = await this.upsertLinkedInContactMethod(id, fields.LinkedInURL);
            if (!ok) {
                return false;
            }
        }

        const store = this.resolveExternalIdentityStore();
        if (store) {
            if (fields.ApolloPersonID) {
                const ok = await store.UpsertMatchedIdentity({
                    PersonID: id,
                    ExternalID: fields.ApolloPersonID,
                    SourceSystem: this.providerName,
                    ObservedAt: fields.EnrichedAt ?? new Date(),
                });
                if (!ok) {
                    return false;
                }
            } else if (fields.EnrichedAt) {
                const ok = await store.TouchLastMatchedAt({
                    PersonID: id,
                    SourceSystem: this.providerName,
                    ObservedAt: fields.EnrichedAt,
                });
                if (!ok) {
                    return false;
                }
            }
        }

        return true;
    }

    /**
     * Rotates a person's primary work email while preserving EVERY distinct prior email (both
     * `Person.Email` and all existing primary `ContactMethod` rows plus `input.PreviousEmail`) in
     * `ContactMethod` (`IsPrimary = false`, `Label = 'Former Work'`), promoting a single canonical
     * primary row for `NewEmail`, demoting duplicate primaries, and keeping `Person.Email` in sync.
     */
    public async RotatePrimaryEmail(input: CommonRotatePrimaryEmailInput): Promise<boolean> {
        const personID = toUuidString(input.PersonID);
        const normNew = NormalizeEmailAddress(input.NewEmail);
        if (!personID || !IsValidUUID(personID) || !normNew) {
            return false;
        }
        const trimmedNew = input.NewEmail.trim();

        const person = await this.provider.GetEntityObject<mjBizAppsCommonPersonEntity>(
            COMMON_MOVER_ENTITIES.Person,
            this.user,
        );
        if (!(await person.Load(personID))) {
            return false;
        }

        const emailRows = await this.runCompleteView<ContactMethodRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                ExtraFilter: `PersonID = '${EscapeSQLString(personID)}' AND ContactTypeID = '${EscapeSQLString(this.emailContactTypeID)}'`,
                Fields: ['ID', 'PersonID', 'ContactTypeID', 'Value', 'Label', 'IsPrimary'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            'load all email ContactMethods for rotation',
        );

        const existingByNormalized = new Map<string, ContactMethodRow[]>();
        for (const row of emailRows) {
            const norm = NormalizeEmailAddress(row.Value);
            if (!norm) continue;
            const list = existingByNormalized.get(norm) ?? [];
            list.push(row);
            existingByNormalized.set(norm, list);
        }

        const historicalToEnsure = new Map<string, string>();
        for (const candidate of [person.Email, input.PreviousEmail]) {
            const norm = NormalizeEmailAddress(candidate);
            if (norm && norm !== normNew && candidate) {
                historicalToEnsure.set(norm, candidate.trim());
            }
        }

        const matchingNewRows = existingByNormalized.get(normNew) ?? [];
        const canonicalNewRow = matchingNewRows.find((r) => r.IsPrimary) ?? matchingNewRows[0] ?? null;

        for (const row of emailRows) {
            const isCanonicalNew = canonicalNewRow !== null && UUIDsEqual(row.ID, canonicalNewRow.ID);
            if (isCanonicalNew) {
                continue;
            }
            if (row.IsPrimary) {
                const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_MOVER_ENTITIES.ContactMethod,
                    this.user,
                );
                if (!(await cm.Load(row.ID))) {
                    return false;
                }
                cm.IsPrimary = false;
                if (!cm.Label || cm.Label.trim().toLowerCase() === 'work') {
                    cm.Label = 'Former Work';
                }
                if (!(await cm.Save())) {
                    return false;
                }
            }
        }

        for (const [normHist, rawHist] of historicalToEnsure.entries()) {
            if (!existingByNormalized.has(normHist)) {
                const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_MOVER_ENTITIES.ContactMethod,
                    this.user,
                );
                cm.NewRecord();
                cm.PersonID = personID;
                cm.ContactTypeID = this.emailContactTypeID;
                cm.Value = rawHist;
                cm.Label = 'Former Work';
                cm.IsPrimary = false;
                if (!(await cm.Save())) {
                    return false;
                }
            }
        }

        if (canonicalNewRow) {
            if (!canonicalNewRow.IsPrimary || (canonicalNewRow.Label ?? '').trim().toLowerCase() === 'former work') {
                const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_MOVER_ENTITIES.ContactMethod,
                    this.user,
                );
                if (!(await cm.Load(canonicalNewRow.ID))) {
                    return false;
                }
                cm.IsPrimary = true;
                cm.Label = 'Work';
                if (!(await cm.Save())) {
                    return false;
                }
            }
        } else {
            const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                COMMON_MOVER_ENTITIES.ContactMethod,
                this.user,
            );
            cm.NewRecord();
            cm.PersonID = personID;
            cm.ContactTypeID = this.emailContactTypeID;
            cm.Value = trimmedNew;
            cm.Label = 'Work';
            cm.IsPrimary = true;
            if (!(await cm.Save())) {
                return false;
            }
        }

        if (NormalizeEmailAddress(person.Email) !== normNew) {
            person.Email = trimmedNew;
            const saved = await person.Save();
            if (!saved) {
                LogError(
                    `CommonApolloMoverSyncAdapter: failed to sync Person.Email for ${personID}: ${person.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                );
                return false;
            }
        }

        return true;
    }

    /**
     * End-dates active employer relationships (regardless of whether they were originally created
     * via `Manual`, `Import`, or `Enrichment`) by setting `Status = 'Ended'` and `EndDate`.
     * Fails closed: validates every requested relationship's person ownership, active status,
     * employment type, and organization destination BEFORE mutating any row.
     */
    public async EndEmploymentRelationships(input: CommonEndEmploymentRelationshipsInput): Promise<boolean> {
        const expectedPersonID = toUuidString(input.PersonID);
        if (!expectedPersonID || !IsValidUUID(expectedPersonID)) {
            LogError('CommonApolloMoverSyncAdapter: EndEmploymentRelationships requires a valid PersonID UUID.');
            return false;
        }
        if (input.RelationshipIDs.length === 0) {
            return true;
        }

        const validatedEntities: mjBizAppsCommonRelationshipEntity[] = [];
        for (const rawRelID of input.RelationshipIDs) {
            const relID = toUuidString(rawRelID);
            if (!relID || !IsValidUUID(relID)) {
                return false;
            }

            const rel = await this.provider.GetEntityObject<mjBizAppsCommonRelationshipEntity>(
                COMMON_MOVER_ENTITIES.Relationship,
                this.user,
            );
            if (!(await rel.Load(relID))) {
                return false;
            }
            if (!this.isValidActiveEmploymentRelationship(rel, expectedPersonID)) {
                return false;
            }
            validatedEntities.push(rel);
        }

        for (const rel of validatedEntities) {
            rel.EndDate = input.EndDate;
            rel.Status = 'Ended';
            const saved = await rel.Save();
            if (!saved) {
                LogError(
                    `CommonApolloMoverSyncAdapter: failed to end Relationship ${rel.ID}: ${rel.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                );
                return false;
            }
        }
        return true;
    }

    /**
     * Creates a new active `Employee` `Relationship` linking `PersonID` to `OrganizationID`.
     */
    public async CreateEmploymentRelationship(
        input: CommonCreateEmploymentRelationshipInput,
    ): Promise<string | null> {
        const personID = toUuidString(input.PersonID);
        const orgID = toUuidString(input.OrganizationID);
        if (!personID || !IsValidUUID(personID) || !orgID || !IsValidUUID(orgID)) {
            throw new Error('CreateEmploymentRelationship requires valid PersonID and OrganizationID UUIDs.');
        }

        const rel = await this.provider.GetEntityObject<mjBizAppsCommonRelationshipEntity>(
            COMMON_MOVER_ENTITIES.Relationship,
            this.user,
        );
        rel.NewRecord();
        rel.RelationshipTypeID = this.employeeTypeID;
        rel.FromPersonID = personID;
        rel.ToOrganizationID = orgID;
        rel.Title = input.Title;
        rel.StartDate = input.StartDate;
        rel.EndDate = null;
        rel.Status = 'Active';
        rel.IsTopExecutive = false;

        const saved = await rel.Save();
        if (!saved) {
            throw new Error(
                `Failed to create employment Relationship for person '${personID}': ${rel.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
        }

        const activeTx = activeSyncTxStorage.getStore();
        if (activeTx && IsValidUUID(rel.ID)) {
            activeTx.hydratedRelOwners.set(NormalizeUUID(rel.ID), NormalizeUUID(personID));
        }

        return rel.ID;
    }

    /**
     * Updates the title on an active employment relationship.
     *
     * Ownership enforcement (H5): requires EITHER an explicit `expectedPersonID` argument OR that
     * `relationshipID` was hydrated/created inside the active {@link RunInTransaction} scope for
     * its owner, rejecting arbitrary unverified cross-person relationship mutations.
     *
     * Classification invalidation (H9): resets derived `JobFunctionID`, `SeniorityLevelID`, and
     * `IsTopExecutive` whenever the normalized title changes unless `ShouldPreserveClassification`
     * indicates the classification is manually maintained.
     */
    public async UpdateActiveRelationshipTitle(
        relationshipID: string | number,
        newTitle: string | null,
        expectedPersonID?: string | number,
    ): Promise<boolean> {
        const relID = toUuidString(relationshipID);
        if (!relID || !IsValidUUID(relID)) {
            return false;
        }

        let resolvedExpectedOwner: string | null = null;
        if (expectedPersonID !== undefined) {
            const parsed = toUuidString(expectedPersonID);
            if (!parsed || !IsValidUUID(parsed)) {
                LogError('CommonApolloMoverSyncAdapter: invalid expectedPersonID supplied to UpdateActiveRelationshipTitle.');
                return false;
            }
            resolvedExpectedOwner = parsed;
        } else {
            const txCtx = activeSyncTxStorage.getStore();
            resolvedExpectedOwner = txCtx?.hydratedRelOwners.get(NormalizeUUID(relID)) ?? null;
        }

        if (!resolvedExpectedOwner) {
            LogError(
                `CommonApolloMoverSyncAdapter: refusing UpdateActiveRelationshipTitle on Relationship ${relID} without verified person ownership (pass expectedPersonID or hydrate within RunInTransaction).`,
            );
            return false;
        }

        const rel = await this.provider.GetEntityObject<mjBizAppsCommonRelationshipEntity>(
            COMMON_MOVER_ENTITIES.Relationship,
            this.user,
        );
        if (!(await rel.Load(relID))) {
            return false;
        }
        if (!this.isValidActiveEmploymentRelationship(rel, resolvedExpectedOwner)) {
            return false;
        }

        const prevNorm = normalizeWhitespaceToken(rel.Title);
        const nextNorm = normalizeWhitespaceToken(newTitle);
        rel.Title = newTitle;

        // H9: Invalidate title-derived classification whenever the source title changes (including blanking),
        // while respecting manually maintained classifications when a provenance guard is supplied.
        if (prevNorm !== nextNorm) {
            const preserveManual = this.shouldPreserveClassification
                ? await this.shouldPreserveClassification(rel)
                : false;
            if (!preserveManual) {
                rel.JobFunctionID = null;
                rel.SeniorityLevelID = null;
                rel.IsTopExecutive = false;
            }
        }

        const saved = await rel.Save();
        if (!saved) {
            LogError(
                `CommonApolloMoverSyncAdapter: failed to update title on Relationship ${relID}: ${rel.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
            return false;
        }
        return true;
    }

    // ─── Organization Resolution & Enrichment ────────────────────────────────

    public async ResolveOrganizationID(organization: {
        ApolloOrganizationID: string | null;
        Name: string | null;
        Domain: string | null;
    }): Promise<string | null> {
        const normDomain = NormalizeOrganizationDomain(organization.Domain);

        if (normDomain) {
            const domainRows = await this.runCompleteView<OrganizationRow>(
                {
                    EntityName: COMMON_MOVER_ENTITIES.Organization,
                    ExtraFilter: `LOWER(Website) LIKE '%${escapeLikeLiteral(normDomain)}%' ESCAPE '!'`,
                    Fields: ['ID', 'Name', 'Website'],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
                'resolve Organization by domain',
            );
            const exact = domainRows.filter((r) => NormalizeOrganizationDomain(r.Website) === normDomain);
            if (exact.length > 1) {
                throw this.ambiguousOrgErrorFactory(
                    `Multiple organizations match domain '${normDomain}'`,
                    exact.map((r) => r.ID),
                );
            }
            if (exact.length === 1) {
                return exact[0].ID;
            }
        }

        const normName = normalizeWhitespaceToken(organization.Name);
        if (normName) {
            const nameRows = await this.runCompleteView<OrganizationRow>(
                {
                    EntityName: COMMON_MOVER_ENTITIES.Organization,
                    ExtraFilter: buildNormalizedNameFilter('Name', normName),
                    Fields: ['ID', 'Name', 'Website'],
                    OrderBy: 'ID ASC',
                    ResultType: 'simple',
                    BypassCache: true,
                    CacheLocal: false,
                },
                'resolve Organization by name',
            );
            const exact = nameRows.filter((r) => normalizeWhitespaceToken(r.Name) === normName);
            if (exact.length > 1) {
                throw this.ambiguousOrgErrorFactory(
                    `Multiple organizations match name '${organization.Name}'`,
                    exact.map((r) => r.ID),
                );
            }
            if (exact.length === 1) {
                const matchedDomain = NormalizeOrganizationDomain(exact[0].Website);
                if (normDomain && matchedDomain && matchedDomain !== normDomain) {
                    throw this.ambiguousOrgErrorFactory(
                        `Organization '${organization.Name}' has conflicting domain '${matchedDomain}' (expected '${normDomain}')`,
                        [exact[0].ID],
                    );
                }
                return exact[0].ID;
            }
        }

        return null;
    }

    public async LoadOrganization(organizationID: string | number): Promise<CommonStoredOrganizationRecord | null> {
        const id = toUuidString(organizationID);
        if (!id || !IsValidUUID(id)) {
            return null;
        }
        const org = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(
            COMMON_MOVER_ENTITIES.Organization,
            this.user,
        );
        if (!(await org.Load(id))) {
            return null;
        }
        return {
            OrganizationID: org.ID,
            Domain: NormalizeOrganizationDomain(org.Website),
            Name: org.Name,
            Description: org.Description,
            PhoneNumber: org.Phone,
            LogoURL: org.LogoURL,
        };
    }

    public async UpdateOrganizationFields(
        organizationID: string | number,
        fields: CommonOrganizationFieldPatch,
    ): Promise<boolean> {
        const id = toUuidString(organizationID);
        if (!id || !IsValidUUID(id)) {
            return false;
        }
        const org = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationEntity>(
            COMMON_MOVER_ENTITIES.Organization,
            this.user,
        );
        if (!(await org.Load(id))) {
            return false;
        }

        let touched = false;
        if (fields.Description !== undefined) {
            org.Description = fields.Description;
            touched = true;
        }
        if (fields.PhoneNumber !== undefined) {
            org.Phone = fields.PhoneNumber;
            touched = true;
        }
        if (fields.LogoURL !== undefined) {
            org.LogoURL = fields.LogoURL;
            touched = true;
        }

        if (!touched) {
            return true;
        }
        const saved = await org.Save();
        if (!saved) {
            LogError(
                `CommonApolloMoverSyncAdapter: failed to update Organization ${id}: ${org.LatestResult?.CompleteMessage ?? 'unknown error'}`,
            );
            return false;
        }
        return true;
    }

    public async FindRecentExternalMatches(
        apolloPersonIDs: ReadonlyArray<string>,
    ): Promise<CommonRecentExternalMatchInfo[]> {
        const store = this.resolveExternalIdentityStore();
        if (!store || apolloPersonIDs.length === 0) {
            return [];
        }

        const uniqueIds = Array.from(new Set(apolloPersonIDs.map((id) => id.trim()).filter((id) => id.length > 0)));
        if (uniqueIds.length === 0) {
            return [];
        }

        const extRecords = await store.FindRecentMatches(uniqueIds, this.providerName);
        if (extRecords.length === 0) {
            return [];
        }

        const personIds = new UUIDSet();
        for (const r of extRecords) {
            if (IsValidUUID(r.PersonID)) {
                personIds.Add(r.PersonID);
            }
        }
        const people = await this.hydratePeopleByIDs(Array.from(personIds));
        const byPersonId = new Map<string, CommonStoredPersonRecord>();
        for (const p of people) {
            byPersonId.set(NormalizeUUID(p.PersonID), p);
        }

        const results: CommonRecentExternalMatchInfo[] = [];
        for (const r of extRecords) {
            const person = byPersonId.get(NormalizeUUID(r.PersonID));
            const primaryRel = person?.ActiveRelationships[0] ?? null;
            results.push({
                ApolloPersonID: r.ExternalID,
                PersonID: r.PersonID,
                ActiveOrganizationID: primaryRel?.OrganizationID ?? null,
                Title: primaryRel?.Title ?? person?.Title ?? null,
                LastEnrichedAt: r.LastMatchedAt ?? null,
            });
        }

        return results;
    }

    // ─── Internal Helpers ────────────────────────────────────────────────────

    private isValidActiveEmploymentRelationship(
        rel: mjBizAppsCommonRelationshipEntity,
        expectedPersonID: string,
    ): boolean {
        if (!rel.FromPersonID || !IsValidUUID(rel.FromPersonID)) {
            LogError(`CommonApolloMoverSyncAdapter: refusing mutation on Relationship ${rel.ID} without FromPersonID.`);
            return false;
        }
        if (!UUIDsEqual(rel.FromPersonID, expectedPersonID)) {
            LogError(
                `CommonApolloMoverSyncAdapter: refusing mutation on Relationship ${rel.ID} belonging to a different Person.`,
            );
            return false;
        }
        if (!rel.ToOrganizationID || !IsValidUUID(rel.ToOrganizationID)) {
            LogError(`CommonApolloMoverSyncAdapter: refusing mutation on Relationship ${rel.ID} without ToOrganizationID.`);
            return false;
        }
        if (!rel.RelationshipTypeID || !this.employmentTypeIDSet.Has(rel.RelationshipTypeID)) {
            LogError(
                `CommonApolloMoverSyncAdapter: refusing mutation on non-employment Relationship ${rel.ID} (type ${rel.RelationshipTypeID}).`,
            );
            return false;
        }
        if (rel.Status !== 'Active') {
            LogError(
                `CommonApolloMoverSyncAdapter: refusing mutation on non-Active Relationship ${rel.ID} (status '${rel.Status}').`,
            );
            return false;
        }
        return true;
    }

    private resolveExternalIdentityStore(): CommonExternalIdentityStore | null {
        if (this.externalIdentityStoreOverride === null) {
            return null;
        }
        if (this.externalIdentityStoreOverride) {
            return this.externalIdentityStoreOverride;
        }
        if (this.externalIdentityMappingOverride === null) {
            return null;
        }

        const mapping = this.externalIdentityMappingOverride;
        const entityName = mapping?.EntityName ?? COMMON_MOVER_ENTITIES.PersonExternalIdentity;
        const entityInfo = this.provider.EntityByName?.(entityName);
        if (!entityInfo) {
            if (mapping?.EntityName) {
                throw new Error(`Configured external identity entity '${entityName}' not found in metadata.`);
            }
            return null;
        }

        const fields = entityInfo.Fields ?? [];
        const findOptionalField = (candidates: ReadonlyArray<string>): string | null => {
            for (const candidate of candidates) {
                const match = fields.find((f) => f.Name.toLowerCase() === candidate.toLowerCase());
                if (match) {
                    return match.Name;
                }
            }
            return null;
        };

        const personIDField = requireValidEntityField(
            entityInfo,
            mapping?.PersonIDField ?? 'PersonID',
            'PersonIDField',
        );
        const externalIDField = requireValidEntityField(
            entityInfo,
            mapping?.ExternalIDField ?? 'ExternalID',
            'ExternalIDField',
        );

        const sourceSystemField = mapping?.SourceSystemField
            ? requireValidEntityField(entityInfo, mapping.SourceSystemField, 'SourceSystemField')
            : findOptionalField(['SourceSystem', 'ProviderName', 'ProviderCode']);
        if (!sourceSystemField) {
            throw new Error(
                `External identity entity '${entityName}' must define 'SourceSystem' (or configured SourceSystemField) for provider scoping.`,
            );
        }

        const matchStatusField = mapping?.MatchStatusField
            ? requireValidEntityField(entityInfo, mapping.MatchStatusField, 'MatchStatusField')
            : findOptionalField(['MatchStatus']);

        const lastCheckedAtField = mapping?.LastCheckedAtField
            ? requireValidEntityField(entityInfo, mapping.LastCheckedAtField, 'LastCheckedAtField')
            : findOptionalField(['LastCheckedAt']);

        const lastMatchedAtField = mapping?.LastMatchedAtField
            ? requireValidEntityField(entityInfo, mapping.LastMatchedAtField, 'LastMatchedAtField')
            : findOptionalField(['LastMatchedAt', 'LastEnrichedAt', 'LastSyncedAt']);

        const explicitSource = mapping?.SourceSystemValue?.trim();
        const cfg: ResolvedMetadataExternalIdentityConfig = {
            EntityInfo: entityInfo,
            EntityName: entityInfo.Name,
            PersonIDField: personIDField,
            ExternalIDField: externalIDField,
            SourceSystemField: sourceSystemField,
            ExplicitSourceSystemValue: explicitSource && explicitSource.length > 0 ? explicitSource : null,
            MatchStatusField: matchStatusField,
            MatchedStatusValue: mapping?.MatchedStatusValue ?? 'Matched',
            LastCheckedAtField: lastCheckedAtField,
            LastMatchedAtField: lastMatchedAtField,
        };

        return new MetadataExternalIdentityStore(
            this.provider,
            this.user,
            cfg,
            <T extends IdentifiableRow>(params: RunViewParams, label: string) => this.runCompleteView<T>(params, label),
            <T extends IdentifiableRow[]>(queries: { [K in keyof T]: RunViewParams }, label: string) =>
                this.runCompleteViews<T>(queries, label),
        );
    }

    /**
     * Executes a deterministic keyset-paginated `RunView` through `RunView.FromMetadataProvider(this.provider)`
     * with `BypassCache: true` and `CacheLocal: false`, tracking distinct row IDs across pages and
     * failing closed if duplicate/overlapping pages or truncation conceal missing rows (H6).
     */
    private async runCompleteView<T extends IdentifiableRow>(params: RunViewParams, label: string): Promise<T[]> {
        const [rows] = await this.runCompleteViews<[T]>([params], label);
        return rows;
    }

    /**
     * Executes independent `RunView` queries in batched `RunViews` calls across ALL keyset pagination
     * rounds (`OrderBy: 'ID ASC'`, `ID > lastID`), tracking distinct row IDs per stream and failing
     * closed on truncation or non-progressing duplicate pages (H6 + M13).
     */
    private async runCompleteViews<T extends IdentifiableRow[]>(
        queries: { [K in keyof T]: RunViewParams },
        label: string,
    ): Promise<{ [K in keyof T]: T[K][] }> {
        if (queries.length === 0) {
            return [] as unknown as { [K in keyof T]: T[K][] };
        }

        const rv = RunView.FromMetadataProvider(this.provider);
        interface StreamState {
            readonly baseParams: RunViewParams;
            readonly baseFilter: string | undefined;
            readonly distinctRows: IdentifiableRow[];
            readonly seenKeys: Set<string>;
            lastRawId: string | null;
            expectedTotal: number;
            expectedTotalIsLowerBound: boolean;
            done: boolean;
        }

        const streams: StreamState[] = queries.map((q) => ({
            baseParams: q,
            baseFilter: typeof q.ExtraFilter === 'string' ? q.ExtraFilter : undefined,
            distinctRows: [],
            seenKeys: new Set<string>(),
            lastRawId: null,
            expectedTotal: -1,
            expectedTotalIsLowerBound: false,
            done: false,
        }));

        for (let round = 0; round < MAX_COMPLETE_VIEW_PAGES; round++) {
            const pendingIndices: number[] = [];
            const batchParams: RunViewParams[] = [];

            for (let i = 0; i < streams.length; i++) {
                const s = streams[i];
                if (s.done) continue;
                pendingIndices.push(i);
                batchParams.push({
                    ...s.baseParams,
                    ExtraFilter: appendKeysetCursor(s.baseFilter, s.lastRawId),
                    OrderBy: s.baseParams.OrderBy ?? 'ID ASC',
                    BypassCache: true,
                    CacheLocal: false,
                    MaxRows: COMPLETE_VIEW_PAGE_SIZE,
                    StartRow: 0,
                });
            }

            if (pendingIndices.length === 0) {
                return streams.map((s) => s.distinctRows) as { [K in keyof T]: T[K][] };
            }

            const results: RunViewResult[] = await rv.RunViews(batchParams, this.user);
            if (!Array.isArray(results) || results.length !== pendingIndices.length) {
                throw new Error(`Failed to ${label}: RunViews returned unexpected result count.`);
            }

            for (let k = 0; k < pendingIndices.length; k++) {
                const s = streams[pendingIndices[k]];
                const res = results[k];
                if (!res?.Success) {
                    throw new Error(`Failed to ${label}: ${res?.ErrorMessage ?? 'unknown error'}`);
                }

                const pageRows = (res.Results ?? []) as IdentifiableRow[];
                const pageTotal = typeof res.TotalRowCount === 'number' ? res.TotalRowCount : -1;
                const isLowerBound = Boolean(
                    (res as Partial<{ TotalRowCountIsLowerBound?: boolean }>).TotalRowCountIsLowerBound,
                );
                if (round === 0 && pageTotal >= 0) {
                    s.expectedTotal = pageTotal;
                    s.expectedTotalIsLowerBound = isLowerBound;
                } else if (isLowerBound) {
                    s.expectedTotalIsLowerBound = true;
                }

                let addedCount = 0;
                let duplicateCount = 0;
                let pageLastRawId: string | null = null;
                for (const row of pageRows) {
                    const keyInfo = extractCanonicalRowKey(row);
                    if (!keyInfo) {
                        s.distinctRows.push(row);
                        addedCount++;
                        continue;
                    }
                    pageLastRawId = keyInfo.rawId;
                    if (s.seenKeys.has(keyInfo.canonicalKey)) {
                        duplicateCount++;
                        continue;
                    }
                    s.seenKeys.add(keyInfo.canonicalKey);
                    s.distinctRows.push(row);
                    addedCount++;
                }

                if (pageRows.length > 0 && addedCount === 0) {
                    throw new Error(
                        `Non-progressing paginated result while attempting to ${label}: page returned ${duplicateCount} duplicate row(s).`,
                    );
                }

                if (pageRows.length < COMPLETE_VIEW_PAGE_SIZE) {
                    if (s.expectedTotal >= 0 && s.distinctRows.length < s.expectedTotal) {
                        throw new Error(
                            `Truncated or overlapping paginated result while attempting to ${label}: collected ${s.distinctRows.length} distinct of ${s.expectedTotal} expected rows.`,
                        );
                    }
                    s.done = true;
                } else if (
                    !s.expectedTotalIsLowerBound &&
                    s.expectedTotal >= 0 &&
                    s.distinctRows.length >= s.expectedTotal
                ) {
                    s.done = true;
                } else {
                    if (!pageLastRawId) {
                        throw new Error(
                            `Cannot advance keyset pagination while attempting to ${label}: rows lack an ID column.`,
                        );
                    }
                    s.lastRawId = pageLastRawId;
                }
            }
        }

        throw new Error(
            `Exceeded maximum page limit (${MAX_COMPLETE_VIEW_PAGES} pages) while attempting to ${label}.`,
        );
    }

    private async hydratePeopleByIDs(personIDs: ReadonlyArray<string>): Promise<CommonStoredPersonRecord[]> {
        const uniqueIds = new UUIDSet();
        for (const id of personIDs) {
            if (IsValidUUID(id)) {
                uniqueIds.Add(id);
            }
        }
        const idList = Array.from(uniqueIds);
        if (idList.length === 0) {
            return [];
        }

        const inRelTypes = sqlGuidList(this.employmentTypeIDs);
        const store = this.resolveExternalIdentityStore();
        const metadataStore = store instanceof MetadataExternalIdentityStore ? store : null;

        const peopleRows: PersonRow[] = [];
        const contactRows: ContactMethodRow[] = [];
        const relRows: RelationshipRow[] = [];
        const extRecords: CommonExternalIdentityRecord[] = [];

        for (const batch of chunkArray(idList, IN_BATCH_CHUNK_SIZE)) {
            const inPeople = sqlGuidList(batch);
            if (!inPeople) continue;

            const extBatchParams = metadataStore?.BuildPersonBatchViewParams(batch, this.providerName) ?? null;

            if (extBatchParams) {
                // M13: All 4 independent hydration reads batched into ONE RunViews call!
                const [batchPeople, batchContacts, batchRels, batchExt] = await this.runCompleteViews<
                    [PersonRow, ContactMethodRow, RelationshipRow, DynamicExternalRow]
                >(
                    [
                        {
                            EntityName: COMMON_MOVER_ENTITIES.Person,
                            ExtraFilter: `ID IN (${inPeople})`,
                            Fields: ['ID', 'FirstName', 'LastName', 'Title', 'Email', 'PhotoURL'],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                        {
                            EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                            ExtraFilter: `PersonID IN (${inPeople}) AND ContactTypeID IN ('${EscapeSQLString(this.emailContactTypeID)}', '${EscapeSQLString(this.linkedInContactTypeID)}')`,
                            Fields: ['ID', 'PersonID', 'ContactTypeID', 'Value', 'Label', 'IsPrimary'],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                        {
                            EntityName: COMMON_MOVER_ENTITIES.Relationship,
                            ExtraFilter: `FromPersonID IN (${inPeople}) AND Status = 'Active' AND RelationshipTypeID IN (${inRelTypes})`,
                            Fields: [
                                'ID',
                                'RelationshipTypeID',
                                'FromPersonID',
                                'ToOrganizationID',
                                'ToOrganization',
                                'Title',
                                'StartDate',
                                'EndDate',
                                'Status',
                            ],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                        extBatchParams,
                    ],
                    'hydrate people, contact methods, active relationships, and external identities',
                );
                peopleRows.push(...batchPeople);
                contactRows.push(...batchContacts);
                relRows.push(...batchRels);
                extRecords.push(...metadataStore!.ParseRows(batchExt, this.providerName));
            } else {
                const [batchPeople, batchContacts, batchRels] = await this.runCompleteViews<
                    [PersonRow, ContactMethodRow, RelationshipRow]
                >(
                    [
                        {
                            EntityName: COMMON_MOVER_ENTITIES.Person,
                            ExtraFilter: `ID IN (${inPeople})`,
                            Fields: ['ID', 'FirstName', 'LastName', 'Title', 'Email', 'PhotoURL'],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                        {
                            EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                            ExtraFilter: `PersonID IN (${inPeople}) AND ContactTypeID IN ('${EscapeSQLString(this.emailContactTypeID)}', '${EscapeSQLString(this.linkedInContactTypeID)}')`,
                            Fields: ['ID', 'PersonID', 'ContactTypeID', 'Value', 'Label', 'IsPrimary'],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                        {
                            EntityName: COMMON_MOVER_ENTITIES.Relationship,
                            ExtraFilter: `FromPersonID IN (${inPeople}) AND Status = 'Active' AND RelationshipTypeID IN (${inRelTypes})`,
                            Fields: [
                                'ID',
                                'RelationshipTypeID',
                                'FromPersonID',
                                'ToOrganizationID',
                                'ToOrganization',
                                'Title',
                                'StartDate',
                                'EndDate',
                                'Status',
                            ],
                            OrderBy: 'ID ASC',
                            ResultType: 'simple',
                            BypassCache: true,
                            CacheLocal: false,
                        },
                    ],
                    'hydrate people, contact methods, and active relationships',
                );
                peopleRows.push(...batchPeople);
                contactRows.push(...batchContacts);
                relRows.push(...batchRels);
            }
        }

        if (store && !metadataStore) {
            extRecords.push(...(await store.LoadByPersonIDs(idList, this.providerName)));
        }

        const contactsByPerson = new Map<string, ContactMethodRow[]>();
        for (const cm of contactRows) {
            if (!cm.PersonID) continue;
            const key = NormalizeUUID(cm.PersonID);
            const list = contactsByPerson.get(key) ?? [];
            list.push(cm);
            contactsByPerson.set(key, list);
        }

        const activeTx = activeSyncTxStorage.getStore();
        const relsByPerson = new Map<string, CommonStoredEmploymentRelationship[]>();
        for (const rel of relRows) {
            if (!rel.FromPersonID) continue;
            const key = NormalizeUUID(rel.FromPersonID);
            if (activeTx && IsValidUUID(rel.ID)) {
                activeTx.hydratedRelOwners.set(NormalizeUUID(rel.ID), key);
            }
            const list = relsByPerson.get(key) ?? [];
            list.push({
                RelationshipID: rel.ID,
                PersonID: rel.FromPersonID,
                OrganizationID: rel.ToOrganizationID ?? null,
                OrganizationName: rel.ToOrganization ?? null,
                Title: rel.Title ?? null,
                StartDate: parseOptionalDate(rel.StartDate),
                EndDate: parseOptionalDate(rel.EndDate),
                Status: rel.Status,
            });
            relsByPerson.set(key, list);
        }

        const extByPerson = new Map<string, { ids: string[]; seen: Set<string>; lastMatchedAt: Date | null }>();
        for (const rec of extRecords) {
            const key = NormalizeUUID(rec.PersonID);
            const bucket = extByPerson.get(key) ?? { ids: [], seen: new Set<string>(), lastMatchedAt: null };
            const vendorKey = rec.ExternalID;
            if (!bucket.seen.has(vendorKey)) {
                bucket.seen.add(vendorKey);
                bucket.ids.push(vendorKey);
            }
            if (
                rec.LastMatchedAt &&
                (!bucket.lastMatchedAt || rec.LastMatchedAt.getTime() > bucket.lastMatchedAt.getTime())
            ) {
                bucket.lastMatchedAt = rec.LastMatchedAt;
            }
            extByPerson.set(key, bucket);
        }

        const hydrated: CommonStoredPersonRecord[] = [];
        for (const p of peopleRows) {
            const key = NormalizeUUID(p.ID);
            const cms = contactsByPerson.get(key) ?? [];
            let primaryEmail: string | null = null;
            let primaryEmailInHistory = false;
            const historicalEmails: string[] = [];
            const linkedInRows: ContactMethodRow[] = [];

            for (const cm of cms) {
                if (UUIDsEqual(cm.ContactTypeID, this.emailContactTypeID)) {
                    const trimmed = cm.Value?.trim();
                    if (!trimmed) continue;
                    if (cm.IsPrimary && !primaryEmail) {
                        primaryEmail = trimmed;
                        primaryEmailInHistory = true;
                    } else if (
                        !historicalEmails.some((e) => NormalizeEmailAddress(e) === NormalizeEmailAddress(trimmed))
                    ) {
                        historicalEmails.push(trimmed);
                    }
                } else if (UUIDsEqual(cm.ContactTypeID, this.linkedInContactTypeID)) {
                    if (cm.Value?.trim()) {
                        linkedInRows.push(cm);
                    }
                }
            }

            const scalarEmail = p.Email?.trim() || null;
            if (!primaryEmail && scalarEmail) {
                primaryEmail = scalarEmail;
                primaryEmailInHistory = false;
            } else if (
                primaryEmail &&
                scalarEmail &&
                NormalizeEmailAddress(scalarEmail) !== NormalizeEmailAddress(primaryEmail) &&
                !historicalEmails.some((e) => NormalizeEmailAddress(e) === NormalizeEmailAddress(scalarEmail))
            ) {
                historicalEmails.push(scalarEmail);
            }

            // M8: Detect distinct conflicting primary LinkedIn profiles deterministically.
            const primaryLinkedInByPath = new Map<string, string>();
            for (const row of linkedInRows) {
                if (!row.IsPrimary) continue;
                const trimmed = row.Value.trim();
                const normPath = NormalizeLinkedInProfilePath(trimmed) ?? trimmed.toLowerCase();
                if (!primaryLinkedInByPath.has(normPath)) {
                    primaryLinkedInByPath.set(normPath, trimmed);
                }
            }
            const distinctPrimaryLinkedIns = Array.from(primaryLinkedInByPath.values());
            const canonicalLinkedIn =
                distinctPrimaryLinkedIns[0] ?? linkedInRows[0]?.Value.trim() ?? null;

            const extBucket = extByPerson.get(key);
            const record: CommonStoredPersonRecord = {
                PersonID: p.ID,
                FirstName: p.FirstName ?? null,
                LastName: p.LastName ?? null,
                Title: p.Title ?? null,
                PrimaryEmail: primaryEmail,
                PrimaryEmailInHistory: primaryEmailInHistory,
                HistoricalEmails: historicalEmails,
                LinkedInURL: canonicalLinkedIn,
                ...(distinctPrimaryLinkedIns.length > 1
                    ? { ConflictingLinkedInURLs: distinctPrimaryLinkedIns }
                    : {}),
                PhotoURL: p.PhotoURL ?? null,
                ActiveRelationships: relsByPerson.get(key) ?? [],
            };

            if (store) {
                record.ApolloPersonID = extBucket && extBucket.ids.length === 1 ? extBucket.ids[0] : null;
                if (extBucket && extBucket.ids.length > 1) {
                    record.ConflictingApolloPersonIDs = [...extBucket.ids];
                }
                record.EnrichedAt = extBucket?.lastMatchedAt ?? null;
            }

            hydrated.push(record);
        }

        return hydrated;
    }

    private async loadVerifiedRelationshipSummary(
        relationshipId: string,
        expectedPersonId: string,
        expectedDestinationOrgId: string | null,
    ): Promise<RelationshipRow | null> {
        const rv = RunView.FromMetadataProvider(this.provider);
        const res = await rv.RunView<RelationshipRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.Relationship,
                ExtraFilter: `ID = '${EscapeSQLString(relationshipId)}'`,
                Fields: [
                    'ID',
                    'RelationshipTypeID',
                    'FromPersonID',
                    'ToOrganizationID',
                    'ToOrganization',
                    'Title',
                    'StartDate',
                    'EndDate',
                    'Status',
                    'JobFunctionID',
                    'JobFunction',
                    'SeniorityLevelID',
                    'SeniorityLevel',
                    'IsTopExecutive',
                ],
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
                MaxRows: 1,
            },
            this.user,
        );
        if (!res?.Success) {
            LogError(
                `CommonApolloMoverSyncAdapter: failed to load Relationship ${relationshipId}: ${res?.ErrorMessage ?? 'unknown error'}`,
            );
            return null;
        }
        const row = res.Results?.[0] ?? null;
        if (!row) {
            return null;
        }
        if (!expectedPersonId || !IsValidUUID(expectedPersonId)) {
            LogError(`CommonApolloMoverSyncAdapter: refusing Relationship ${relationshipId} verification without valid expected PersonID.`);
            return null;
        }
        if (!row.FromPersonID || !UUIDsEqual(row.FromPersonID, expectedPersonId)) {
            LogError(
                `CommonApolloMoverSyncAdapter: hydrated Relationship ${relationshipId} does not match expected PersonID ${expectedPersonId}.`,
            );
            return null;
        }
        if (
            expectedDestinationOrgId &&
            (!row.ToOrganizationID || !UUIDsEqual(row.ToOrganizationID, expectedDestinationOrgId))
        ) {
            LogError(
                `CommonApolloMoverSyncAdapter: hydrated Relationship ${relationshipId} does not match expected destination OrganizationID ${expectedDestinationOrgId}.`,
            );
            return null;
        }
        return row;
    }

    private async upsertSingleEmailContactMethod(
        personID: string,
        email: string,
        isPrimary: boolean,
        defaultLabel: string,
    ): Promise<boolean> {
        const normEmail = NormalizeEmailAddress(email);
        if (!normEmail) {
            return false;
        }

        const existingRows = await this.runCompleteView<ContactMethodRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                ExtraFilter: `PersonID = '${EscapeSQLString(personID)}' AND ContactTypeID = '${EscapeSQLString(this.emailContactTypeID)}' AND LOWER(LTRIM(RTRIM(Value))) = '${EscapeSQLString(normEmail)}'`,
                Fields: ['ID', 'Value', 'Label', 'IsPrimary'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            'lookup existing email ContactMethod',
        );

        const existing = existingRows[0];
        if (existing) {
            const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                COMMON_MOVER_ENTITIES.ContactMethod,
                this.user,
            );
            if (!(await cm.Load(existing.ID))) {
                return false;
            }
            if (cm.IsPrimary === isPrimary) {
                return true;
            }
            cm.IsPrimary = isPrimary;
            if (isPrimary) {
                cm.Label = defaultLabel;
            } else if (!cm.Label || cm.Label.trim().toLowerCase() === 'work') {
                cm.Label = defaultLabel;
            }
            return cm.Save();
        }

        const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
            COMMON_MOVER_ENTITIES.ContactMethod,
            this.user,
        );
        cm.NewRecord();
        cm.PersonID = personID;
        cm.ContactTypeID = this.emailContactTypeID;
        cm.Value = email.trim();
        cm.Label = defaultLabel;
        cm.IsPrimary = isPrimary;
        return cm.Save();
    }

    /**
     * Deterministically promotes the canonical LinkedIn profile row to `IsPrimary = true` and
     * demotes competing primary LinkedIn rows, while refusing silent overwrites if the person
     * already holds multiple conflicting primary LinkedIn profiles (M8).
     */
    private async upsertLinkedInContactMethod(personID: string, linkedInURL: string): Promise<boolean> {
        const normPath = NormalizeLinkedInProfilePath(linkedInURL);
        if (!normPath) {
            return true;
        }
        const rows = await this.runCompleteView<ContactMethodRow>(
            {
                EntityName: COMMON_MOVER_ENTITIES.ContactMethod,
                ExtraFilter: `PersonID = '${EscapeSQLString(personID)}' AND ContactTypeID = '${EscapeSQLString(this.linkedInContactTypeID)}'`,
                Fields: ['ID', 'Value', 'IsPrimary'],
                OrderBy: 'ID ASC',
                ResultType: 'simple',
                BypassCache: true,
                CacheLocal: false,
            },
            'load LinkedIn ContactMethods',
        );

        // M8: Refuse silent overwrite when multiple distinct conflicting primary LinkedIn profiles already exist.
        const distinctPrimaryPaths = new Set<string>();
        for (const row of rows) {
            if (!row.IsPrimary) continue;
            const p = NormalizeLinkedInProfilePath(row.Value);
            if (p) distinctPrimaryPaths.add(p);
        }
        if (distinctPrimaryPaths.size > 1) {
            LogError(
                `CommonApolloMoverSyncAdapter: person ${personID} holds multiple conflicting primary LinkedIn profiles (${Array.from(distinctPrimaryPaths).join(', ')}); manual review required.`,
            );
            return false;
        }

        const matchingRow = rows.find((row) => NormalizeLinkedInProfilePath(row.Value) === normPath) ?? null;

        for (const row of rows) {
            if (matchingRow && UUIDsEqual(row.ID, matchingRow.ID)) {
                continue;
            }
            if (row.IsPrimary) {
                const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                    COMMON_MOVER_ENTITIES.ContactMethod,
                    this.user,
                );
                if (!(await cm.Load(row.ID))) {
                    return false;
                }
                cm.IsPrimary = false;
                if (!(await cm.Save())) {
                    return false;
                }
            }
        }

        if (matchingRow) {
            if (matchingRow.IsPrimary) {
                return true;
            }
            const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
                COMMON_MOVER_ENTITIES.ContactMethod,
                this.user,
            );
            if (!(await cm.Load(matchingRow.ID))) {
                return false;
            }
            cm.IsPrimary = true;
            return cm.Save();
        }

        const cm = await this.provider.GetEntityObject<mjBizAppsCommonContactMethodEntity>(
            COMMON_MOVER_ENTITIES.ContactMethod,
            this.user,
        );
        cm.NewRecord();
        cm.PersonID = personID;
        cm.ContactTypeID = this.linkedInContactTypeID;
        cm.Value = linkedInURL.trim();
        cm.Label = 'LinkedIn';
        cm.IsPrimary = true;
        return cm.Save();
    }
}

/**
 * Deterministic `world-manifest.common.json` emitter conforming to the
 * MemberJunction `WorldManifest` v1 contract (`@memberjunction/testing-engine`).
 *
 * Enforces strict RFC-4122 UUID validation on every identity and record ID:
 * fails closed if any ID is missing, malformed, nil, or duplicated within the
 * same entity.
 */
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync, mkdirSync, realpathSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import { COMMON_ENTITIES } from '../entity-names.js';
import {
    CANONICAL_ADDRESSES,
    CANONICAL_ORGANIZATIONS,
    CANONICAL_PEOPLE,
    CANONICAL_RELATIONSHIPS,
    COMMON_WORLD_APP_SLUG,
    COMMON_WORLD_SEED_TEST_ID,
} from './canonical-ids.js';

export const WORLD_MANIFEST_SCHEMA_VERSION = 1;
export const NIL_UUID = '00000000-0000-0000-0000-000000000000';
export const RFC4122_UUID_REGEX =
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
export const GIT_SHA_REGEX = /^[0-9a-fA-F]{40}$/;
export const ZERO_GIT_SHA = '0'.repeat(40);
export const APP_SLUG_REGEX = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;

export type CommonWorldSecurityOperation = 'read' | 'create' | 'update' | 'delete' | 'execute';

export interface CommonWorldManifestLayer {
    AppSlug: string;
    Version: string;
    GitSha: string;
    HasNewCommitsSincePriorEdge: boolean;
    DependsOn: string[];
}

export interface CommonWorldManifestIdentity {
    UserId: string;
    Email: string;
    AppSlug: string;
    Description?: string;
    RoleNames?: string[];
    TenantKey?: string;
}

export interface CommonWorldManifestRecord {
    Entity: string;
    Id: string;
    AppSlug: string;
    KeyFields?: Record<string, string | number | boolean | null>;
    CreatedByTestId?: string;
    Scratch?: boolean;
}

export interface CommonWorldManifestSecurityExpectation {
    Identity: string;
    Entity: string;
    Field?: string;
    Operation: CommonWorldSecurityOperation;
    Expect: 'allow' | 'deny';
}

export interface CommonWorldManifestUiCoverageEntry {
    AppName: string;
    DashboardOrResource?: string;
    RequiredTestIds: string[];
}

export interface CommonWorldManifest {
    SchemaVersion: 1;
    Layer: CommonWorldManifestLayer;
    Identities: Record<string, CommonWorldManifestIdentity>;
    Records: Record<string, CommonWorldManifestRecord>;
    SecurityExpectations: CommonWorldManifestSecurityExpectation[];
    UiCoverageMap: CommonWorldManifestUiCoverageEntry[];
    Layers?: CommonWorldManifestLayer[];
    GeneratedAt: string;
}

export interface BuildCommonWorldManifestOptions {
    Version: string;
    GitSha: string;
    HasNewCommitsSincePriorEdge: boolean;
    GeneratedAt?: string;
    UpstreamManifest?: CommonWorldManifest;
}

export interface ManifestValidationResult {
    Valid: boolean;
    Errors: string[];
}

/**
 * Checks whether a value is a non-nil RFC-4122 UUID (versions 1-5, RFC variant).
 */
export function IsStrictRFC4122UUID(value: string | null | undefined): boolean {
    if (typeof value !== 'string') {
        return false;
    }
    const trimmed = value.trim();
    if (trimmed.length === 0) {
        return false;
    }
    if (UUIDsEqual(trimmed, NIL_UUID)) {
        return false;
    }
    return RFC4122_UUID_REGEX.test(trimmed);
}

/**
 * Checks whether a value is a strict, non-zero 40-character hexadecimal git commit SHA.
 */
export function IsStrictGitSha(value: string | null | undefined): boolean {
    if (typeof value !== 'string') {
        return false;
    }
    if (!GIT_SHA_REGEX.test(value)) {
        return false;
    }
    return value !== ZERO_GIT_SHA;
}

const DEFAULT_REPO_ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..', '..', '..', '..');

export interface ResolveGitShaOptions {
    ExplicitSha?: string | null;
    RepoRoot?: string;
}

/**
 * Resolves a strict, non-zero 40-character git commit SHA from:
 *   1. `options.ExplicitSha` (fails closed if set and invalid),
 *   2. `process.env.GIT_SHA` (fails closed if set and invalid),
 *   3. `git rev-parse --verify HEAD` in `options.RepoRoot` (defaults to this repo root).
 * Throws if no valid commit SHA can be resolved.
 */
export function ResolveGitSha(options: ResolveGitShaOptions = {}): string {
    const explicit = typeof options.ExplicitSha === 'string' ? options.ExplicitSha.trim() : '';
    if (explicit.length > 0) {
        if (!IsStrictGitSha(explicit)) {
            throw new Error(
                `Invalid explicit GitSha '${explicit}': must be a non-zero 40-character hexadecimal git commit SHA`,
            );
        }
        return explicit;
    }

    const envSha = typeof process.env.GIT_SHA === 'string' ? process.env.GIT_SHA.trim() : '';
    if (envSha.length > 0) {
        if (!IsStrictGitSha(envSha)) {
            throw new Error(
                `Invalid GIT_SHA '${envSha}': must be a non-zero 40-character hexadecimal git commit SHA`,
            );
        }
        return envSha;
    }

    const repoRoot = options.RepoRoot ?? DEFAULT_REPO_ROOT;
    let headSha = '';
    try {
        headSha = execFileSync('git', ['rev-parse', '--verify', 'HEAD'], {
            cwd: repoRoot,
            encoding: 'utf8',
            stdio: ['ignore', 'pipe', 'pipe'],
        }).trim();
    } catch (err) {
        const detail = err instanceof Error ? err.message : String(err);
        throw new Error(
            `Could not resolve GitSha from explicit config, GIT_SHA, or 'git rev-parse --verify HEAD' in '${repoRoot}': ${detail}`,
        );
    }

    if (!IsStrictGitSha(headSha)) {
        throw new Error(
            `Resolved HEAD SHA '${headSha}' in '${repoRoot}' is not a valid non-zero 40-character hexadecimal git commit SHA`,
        );
    }
    return headSha;
}

/**
 * Checks whether a value is a canonical lowercase kebab-case app slug.
 */
export function IsCanonicalAppSlug(value: string | null | undefined): boolean {
    if (typeof value !== 'string') {
        return false;
    }
    return APP_SLUG_REGEX.test(value);
}

function buildCanonicalRecords(): Record<string, CommonWorldManifestRecord> {
    const records: Record<string, CommonWorldManifestRecord> = {};

    for (const org of CANONICAL_ORGANIZATIONS) {
        const key = `${COMMON_WORLD_APP_SLUG}.organizations.${org.Code.toLowerCase()}`;
        records[key] = {
            Entity: COMMON_ENTITIES.Organization,
            Id: org.ID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                Code: org.Code,
                Name: org.Name,
                Email: org.Email,
                OrganizationType: org.Type,
                ParentCode: org.Parent ?? null,
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };
    }

    for (const person of CANONICAL_PEOPLE) {
        const key = `${COMMON_WORLD_APP_SLUG}.people.${person.Slug}`;
        records[key] = {
            Entity: COMMON_ENTITIES.Person,
            Id: person.ID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                Email: person.Email,
                FirstName: person.First,
                LastName: person.Last,
                Title: person.Title,
                OrgCode: person.Org ?? null,
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };

        const contactKey = `${COMMON_WORLD_APP_SLUG}.contactMethods.${person.Slug}-email`;
        records[contactKey] = {
            Entity: COMMON_ENTITIES.ContactMethod,
            Id: person.ContactMethodID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                PersonEmail: person.Email,
                Value: person.Email,
                IsPrimary: true,
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };
    }

    for (const addr of CANONICAL_ADDRESSES) {
        const slug = addr.Key.toLowerCase();
        records[`${COMMON_WORLD_APP_SLUG}.addresses.${slug}`] = {
            Entity: COMMON_ENTITIES.Address,
            Id: addr.ID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                Key: addr.Key,
                Line1: addr.Line1,
                City: addr.City,
                StateProvince: addr.State,
                PostalCode: addr.Postal,
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };

        records[`${COMMON_WORLD_APP_SLUG}.addressLinks.${slug}`] = {
            Entity: COMMON_ENTITIES.AddressLink,
            Id: addr.LinkID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                AddressKey: addr.Key,
                OrgCode: addr.Org,
                IsPrimary: true,
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };
    }

    for (const rel of CANONICAL_RELATIONSHIPS) {
        records[`${COMMON_WORLD_APP_SLUG}.relationships.${rel.Key}`] = {
            Entity: COMMON_ENTITIES.Relationship,
            Id: rel.ID,
            AppSlug: COMMON_WORLD_APP_SLUG,
            KeyFields: {
                FromPersonEmail: rel.Email,
                ToOrgCode: rel.Org,
                Title: rel.Title,
                Status: 'Active',
            },
            CreatedByTestId: COMMON_WORLD_SEED_TEST_ID,
            Scratch: false,
        };
    }

    return records;
}

function buildSecurityExpectations(): CommonWorldManifestSecurityExpectation[] {
    return [
        { Identity: 'noGrant', Entity: COMMON_ENTITIES.Person, Operation: 'read', Expect: 'deny' },
        { Identity: 'noGrant', Entity: COMMON_ENTITIES.Organization, Operation: 'read', Expect: 'deny' },
        { Identity: 'noGrant', Entity: COMMON_ENTITIES.Activity, Operation: 'read', Expect: 'deny' },
        { Identity: 'noGrant', Entity: COMMON_ENTITIES.ActivityLink, Operation: 'read', Expect: 'deny' },
        { Identity: 'noGrant', Entity: COMMON_ENTITIES.Person, Operation: 'create', Expect: 'deny' },
        { Identity: 'viewer', Entity: COMMON_ENTITIES.Person, Operation: 'read', Expect: 'allow' },
        { Identity: 'viewer', Entity: COMMON_ENTITIES.Organization, Operation: 'read', Expect: 'allow' },
        { Identity: 'viewer', Entity: COMMON_ENTITIES.Activity, Operation: 'create', Expect: 'deny' },
    ];
}

function buildUiCoverageMap(): CommonWorldManifestUiCoverageEntry[] {
    return [
        {
            AppName: 'Common',
            DashboardOrResource: 'CommonPeopleResource',
            RequiredTestIds: ['REG-COMMON-0001'],
        },
        {
            AppName: 'Common',
            DashboardOrResource: 'CommonOrganizationsResource',
            RequiredTestIds: ['REG-COMMON-0001'],
        },
        {
            AppName: 'Common',
            DashboardOrResource: 'CommonRelationshipGraphResource',
            RequiredTestIds: ['REG-COMMON-0002'],
        },
        {
            AppName: 'Common',
            DashboardOrResource: 'CommonActivitiesResource',
            RequiredTestIds: ['REG-COMMON-0002'],
        },
    ];
}

function validateManifestLayer(layer: CommonWorldManifestLayer, label: string, errors: string[]): void {
    if (!IsCanonicalAppSlug(layer.AppSlug)) {
        errors.push(`${label}.AppSlug '${layer.AppSlug}' must be a canonical lowercase slug matching ${APP_SLUG_REGEX.source}`);
    }
    if (!layer.Version || layer.Version.trim().length === 0) {
        errors.push(`${label}.Version must be a non-empty string`);
    }
    if (!IsStrictGitSha(layer.GitSha)) {
        errors.push(`${label}.GitSha '${layer.GitSha}' must be a 40-character hexadecimal git commit SHA`);
    }
    if (typeof layer.HasNewCommitsSincePriorEdge !== 'boolean') {
        errors.push(`${label}.HasNewCommitsSincePriorEdge must be a boolean`);
    }
    if (!Array.isArray(layer.DependsOn) || !layer.DependsOn.every((dep) => IsCanonicalAppSlug(dep))) {
        errors.push(`${label}.DependsOn must be an array of canonical lowercase slugs matching ${APP_SLUG_REGEX.source}`);
    }
}

function validateManifestIdentities(
    identities: Record<string, CommonWorldManifestIdentity>,
    errors: string[],
): void {
    const seenUserIds = new Set<string>();
    for (const [key, identity] of Object.entries(identities)) {
        const prefix = `Identities.${key}`;
        if (!IsStrictRFC4122UUID(identity.UserId)) {
            errors.push(`${prefix}.UserId '${identity.UserId}' must be a non-nil RFC-4122 UUID`);
            continue;
        }
        const normalized = NormalizeUUID(identity.UserId);
        if (seenUserIds.has(normalized)) {
            errors.push(`${prefix}.UserId '${identity.UserId}' duplicates another identity UUID`);
        }
        seenUserIds.add(normalized);
        if (!identity.Email || identity.Email.trim().length === 0) {
            errors.push(`${prefix}.Email must be a non-empty string`);
        }
        if (!IsCanonicalAppSlug(identity.AppSlug)) {
            errors.push(`${prefix}.AppSlug '${identity.AppSlug}' must be a canonical lowercase slug matching ${APP_SLUG_REGEX.source}`);
        }
    }
}

function validateManifestRecords(
    records: Record<string, CommonWorldManifestRecord>,
    errors: string[],
): void {
    const idsByEntity = new Map<string, Map<string, string>>();
    for (const [key, record] of Object.entries(records)) {
        const prefix = `Records.${key}`;
        if (!record.Entity || record.Entity.trim().length === 0) {
            errors.push(`${prefix}.Entity must be a non-empty string`);
            continue;
        }
        if (!IsStrictRFC4122UUID(record.Id)) {
            errors.push(`${prefix}.Id '${record.Id}' must be a non-nil RFC-4122 UUID`);
            continue;
        }
        if (!IsCanonicalAppSlug(record.AppSlug)) {
            errors.push(`${prefix}.AppSlug '${record.AppSlug}' must be a canonical lowercase slug matching ${APP_SLUG_REGEX.source}`);
        }
        const normalizedId = NormalizeUUID(record.Id);
        const entityMap = idsByEntity.get(record.Entity) ?? new Map<string, string>();
        const existingKey = entityMap.get(normalizedId);
        if (existingKey !== undefined) {
            errors.push(
                `${prefix}.Id '${record.Id}' duplicates '${existingKey}' within entity '${record.Entity}'`,
            );
        } else {
            entityMap.set(normalizedId, key);
            idsByEntity.set(record.Entity, entityMap);
        }
    }
}

/**
 * Validates a `CommonWorldManifest` structure, enforcing strict non-nil
 * RFC-4122 UUIDs and per-entity ID uniqueness.
 */
export function ValidateCommonWorldManifest(manifest: CommonWorldManifest): ManifestValidationResult {
    const errors: string[] = [];
    if (manifest.SchemaVersion !== WORLD_MANIFEST_SCHEMA_VERSION) {
        errors.push(`SchemaVersion must be ${WORLD_MANIFEST_SCHEMA_VERSION}`);
    }
    validateManifestLayer(manifest.Layer, 'Layer', errors);
    validateManifestIdentities(manifest.Identities, errors);
    validateManifestRecords(manifest.Records, errors);
    if (manifest.Layers) {
        manifest.Layers.forEach((layer, idx) => validateManifestLayer(layer, `Layers[${idx}]`, errors));
    }
    if (!manifest.GeneratedAt || Number.isNaN(Date.parse(manifest.GeneratedAt))) {
        errors.push('GeneratedAt must be a valid ISO-8601 timestamp');
    }
    return {
        Valid: errors.length === 0,
        Errors: errors,
    };
}

function mergeUpstreamLayers(
    upstream: CommonWorldManifest,
    currentLayer: CommonWorldManifestLayer,
): CommonWorldManifestLayer[] {
    const layers: CommonWorldManifestLayer[] = [];
    const seen = new Set<string>();
    const source = upstream.Layers ?? [upstream.Layer];
    for (const layer of source) {
        if (!seen.has(layer.AppSlug)) {
            layers.push({ ...layer, DependsOn: [...layer.DependsOn] });
            seen.add(layer.AppSlug);
        }
    }
    if (!seen.has(currentLayer.AppSlug)) {
        layers.push({ ...currentLayer, DependsOn: [...currentLayer.DependsOn] });
    }
    return layers;
}

/**
 * Builds and validates the canonical `world-manifest.common.json` document,
 * optionally composing on top of an upstream `world-manifest.core-mj.json`.
 */
export function BuildCommonWorldManifest(options: BuildCommonWorldManifestOptions): CommonWorldManifest {
    const layer: CommonWorldManifestLayer = {
        AppSlug: COMMON_WORLD_APP_SLUG,
        Version: options.Version,
        GitSha: options.GitSha,
        HasNewCommitsSincePriorEdge: options.HasNewCommitsSincePriorEdge,
        DependsOn: ['core-mj'],
    };

    const ownRecords = buildCanonicalRecords();
    const ownSecurity = buildSecurityExpectations();
    const ownUiCoverage = buildUiCoverageMap();
    const upstream = options.UpstreamManifest;

    const identities: Record<string, CommonWorldManifestIdentity> = upstream
        ? { ...upstream.Identities }
        : {};
    const records: Record<string, CommonWorldManifestRecord> = upstream
        ? { ...upstream.Records, ...ownRecords }
        : ownRecords;
    const securityExpectations: CommonWorldManifestSecurityExpectation[] = upstream
        ? [...upstream.SecurityExpectations, ...ownSecurity]
        : ownSecurity;
    const uiCoverageMap: CommonWorldManifestUiCoverageEntry[] = upstream
        ? [...upstream.UiCoverageMap, ...ownUiCoverage]
        : ownUiCoverage;
    const layers: CommonWorldManifestLayer[] | undefined = upstream
        ? mergeUpstreamLayers(upstream, layer)
        : [layer];

    const manifest: CommonWorldManifest = {
        SchemaVersion: WORLD_MANIFEST_SCHEMA_VERSION,
        Layer: layer,
        Identities: identities,
        Records: records,
        SecurityExpectations: securityExpectations,
        UiCoverageMap: uiCoverageMap,
        Layers: layers,
        GeneratedAt: options.GeneratedAt ?? new Date().toISOString(),
    };

    const validation = ValidateCommonWorldManifest(manifest);
    if (!validation.Valid) {
        throw new Error(`Invalid CommonWorldManifest: ${validation.Errors.join('; ')}`);
    }
    return manifest;
}

/**
 * Loads and validates an upstream `world-manifest.core-mj.json` file.
 */
export function LoadUpstreamManifest(filePath: string): CommonWorldManifest {
    const parsed = JSON.parse(readFileSync(filePath, 'utf8')) as CommonWorldManifest;
    const validation = ValidateCommonWorldManifest(parsed);
    if (!validation.Valid) {
        throw new Error(`Invalid upstream manifest at '${filePath}': ${validation.Errors.join('; ')}`);
    }
    return parsed;
}

/**
 * Serializes a manifest deterministically with sorted object keys.
 */
export function SerializeWorldManifest(manifest: CommonWorldManifest): string {
    const sortedIdentities: Record<string, CommonWorldManifestIdentity> = {};
    for (const key of Object.keys(manifest.Identities).sort()) {
        sortedIdentities[key] = manifest.Identities[key];
    }
    const sortedRecords: Record<string, CommonWorldManifestRecord> = {};
    for (const key of Object.keys(manifest.Records).sort()) {
        sortedRecords[key] = manifest.Records[key];
    }
    const normalized: CommonWorldManifest = {
        ...manifest,
        Identities: sortedIdentities,
        Records: sortedRecords,
    };
    return `${JSON.stringify(normalized, null, 2)}\n`;
}

/**
 * Writes the serialized `world-manifest.common.json` document to disk.
 */
export function WriteCommonWorldManifest(outputPath: string, manifest: CommonWorldManifest): void {
    const absPath = resolve(outputPath);
    mkdirSync(dirname(absPath), { recursive: true });
    writeFileSync(absPath, SerializeWorldManifest(manifest), 'utf8');
}

interface CliArgs {
    OutPath: string;
    UpstreamPath: string | null;
    Version: string;
    GitSha: string | null;
    HasNewCommits: boolean;
    GeneratedAt: string | null;
}

function parseCliArgs(argv: string[]): CliArgs {
    let outPath = 'world-manifest.common.json';
    let upstreamPath: string | null = null;
    let version = process.env.APP_VERSION ?? '7.1.0';
    let gitSha: string | null = null;
    let hasNewCommits = process.env.HAS_NEW_COMMITS_SINCE_PRIOR_EDGE !== 'false';
    let generatedAt: string | null = null;

    for (let i = 0; i < argv.length; i += 1) {
        const arg = argv[i];
        if (arg === '--out' && argv[i + 1]) {
            outPath = argv[++i];
        } else if (arg === '--upstream' && argv[i + 1]) {
            upstreamPath = argv[++i];
        } else if (arg === '--version' && argv[i + 1]) {
            version = argv[++i];
        } else if (arg === '--git-sha' && argv[i + 1]) {
            gitSha = argv[++i];
        } else if (arg === '--generated-at' && argv[i + 1]) {
            generatedAt = argv[++i];
        } else if (arg === '--no-new-commits') {
            hasNewCommits = false;
        } else {
            throw new Error(`Unknown or incomplete argument: ${arg}`);
        }
    }
    return {
        OutPath: outPath,
        UpstreamPath: upstreamPath,
        Version: version,
        GitSha: gitSha,
        HasNewCommits: hasNewCommits,
        GeneratedAt: generatedAt,
    };
}

function isCliEntry(): boolean {
    try {
        return realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url));
    } catch {
        return false;
    }
}

if (isCliEntry()) {
    const args = parseCliArgs(process.argv.slice(2));
    const gitSha = ResolveGitSha({ ExplicitSha: args.GitSha });
    const upstream = args.UpstreamPath ? LoadUpstreamManifest(args.UpstreamPath) : undefined;
    const manifest = BuildCommonWorldManifest({
        Version: args.Version,
        GitSha: gitSha,
        HasNewCommitsSincePriorEdge: args.HasNewCommits,
        GeneratedAt: args.GeneratedAt ?? undefined,
        UpstreamManifest: upstream,
    });
    WriteCommonWorldManifest(args.OutPath, manifest);
    process.stdout.write(
        `Wrote ${args.OutPath} (${Object.keys(manifest.Records).length} records, ${Object.keys(manifest.Identities).length} identities)\n`,
    );
}

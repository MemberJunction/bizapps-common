/**
 * @fileoverview Metadata-driven External Identity driver hierarchy (`BaseExternalIdentity`,
 * `ApolloExternalIdentityDriver`, `LinkedInExternalIdentityDriver`) registered via
 * `@RegisterClass` on `MJGlobal.Instance.ClassFactory`.
 *
 * `ExternalIdentityType.DriverClass` names the registered subclass key so new providers can be
 * added via metadata + a `@RegisterClass(BaseExternalIdentity, '<DriverClass>')` subclass without
 * modifying core Common code.
 */

import { MJGlobal, RegisterClass } from '@memberjunction/global';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';

/** Party kind for an `ExternalIdentity` record (matches `CK_ExternalIdentity_SingleParty`). */
export type ExternalIdentityPartyKind = 'Person' | 'Organization';

/** Driver class registration keys matching seeded `ExternalIdentityType.DriverClass` rows. */
export const EXTERNAL_IDENTITY_DRIVER_KEYS = {
    Apollo: 'ApolloExternalIdentityDriver',
    LinkedIn: 'LinkedInExternalIdentityDriver',
} as const;

/** Canonical provider codes matching seeded `ExternalIdentityType.Code` rows. */
export const EXTERNAL_IDENTITY_TYPE_CODES = {
    Apollo: 'Apollo',
    LinkedIn: 'LinkedIn',
} as const;

/** Minimal shape of an `ExternalIdentityType` record accepted by drivers and resolvers. */
export interface ExternalIdentityTypeDescriptor {
    Code?: string | null;
    Name?: string | null;
    DriverClass?: string | null;
    BaseURL?: string | null;
    IconClass?: string | null;
    IsActive?: boolean | null;
}

/** Input for building an external profile URL. */
export interface ExternalIdentityURLInput {
    ExternalID: string;
    PartyKind: ExternalIdentityPartyKind;
    ExternalURL?: string | null;
    BaseURL?: string | null;
}

/** Input for opening an external record target. */
export interface ExternalIdentityOpenInput extends ExternalIdentityURLInput {
    DisplayName?: string | null;
}

/** Resolved target returned when opening an external identity record. */
export interface ExternalIdentityOpenTarget {
    URL: string;
    ProviderCode: string;
    PartyKind: ExternalIdentityPartyKind;
    ExternalID: string;
    OpenInNewTab: boolean;
    Label: string;
}

/** Optional URL opener callback (e.g., `window.open` wrapper in UI environments). */
export type ExternalIdentityURLOpener = (target: ExternalIdentityOpenTarget) => void | Promise<void>;

/** Optional enrichment/refresh delegate supplied by host services or actions. */
export type ExternalIdentityRefreshHandler = (
    input: ExternalIdentityRefreshInput,
) => Promise<ExternalIdentityRefreshHandlerOutput>;

/** Output returned by a host-supplied refresh/enrichment handler. */
export interface ExternalIdentityRefreshHandlerOutput {
    Success: boolean;
    ExternalID?: string | null;
    ExternalURL?: string | null;
    MatchConfidence?: number | null;
    RawMetadata?: Record<string, string | number | boolean | null | undefined | object> | null;
    RawMetadataJSON?: string | null;
    EnrichedAt?: Date;
    ErrorMessage?: string | null;
}

/** Input passed to `BaseExternalIdentity.Refresh`. */
export interface ExternalIdentityRefreshInput {
    ExternalIdentityID?: string;
    ExternalID: string;
    PartyKind: ExternalIdentityPartyKind;
    PersonID?: string | null;
    OrganizationID?: string | null;
    ExternalURL?: string | null;
    BaseURL?: string | null;
    Provider?: IMetadataProvider;
    ContextUser?: UserInfo;
    /** Optional host/action enrichment callback invoked by the driver. */
    RefreshHandler?: ExternalIdentityRefreshHandler;
}

/** Structured result returned by `BaseExternalIdentity.Refresh`. */
export interface ExternalIdentityRefreshResult {
    Success: boolean;
    ProviderCode: string;
    ExternalID: string;
    ExternalURL: string | null;
    MatchConfidence: number | null;
    LastEnrichedAt: Date | null;
    RawMetadataJSON: string | null;
    SkippedReason?: string;
    ErrorMessage?: string;
}

/** Validates that a URL uses an explicit `http:` or `https:` scheme with a non-empty host. */
export function SanitizeExternalHttpURL(raw: string | null | undefined): string | null {
    if (typeof raw !== 'string') {
        return null;
    }
    const trimmed = raw.trim();
    if (trimmed.length === 0) {
        return null;
    }
    let parsed: URL;
    try {
        parsed = new URL(trimmed);
    } catch {
        return null;
    }
    if (parsed.protocol !== 'https:' && parsed.protocol !== 'http:') {
        return null;
    }
    if (!parsed.hostname) {
        return null;
    }
    return parsed.toString();
}

function stripTrailingSlashes(url: string): string {
    return url.replace(/\/+$/, '');
}

function safeDecode(value: string): string {
    try {
        return decodeURIComponent(value);
    } catch {
        return value;
    }
}

function clampConfidence(value: number | null | undefined): number | null {
    if (typeof value !== 'number' || !Number.isFinite(value)) {
        return null;
    }
    const clamped = Math.min(1, Math.max(0, value));
    return Math.round(clamped * 10000) / 10000;
}

function serializeMetadataJSON(output: ExternalIdentityRefreshHandlerOutput): {
    valid: boolean;
    json: string | null;
    errorMessage?: string;
} {
    if (typeof output.RawMetadataJSON === 'string') {
        const trimmed = output.RawMetadataJSON.trim();
        if (trimmed.length === 0) {
            return { valid: true, json: null };
        }
        try {
            JSON.parse(trimmed);
            return { valid: true, json: trimmed };
        } catch {
            return {
                valid: false,
                json: null,
                errorMessage: 'Refresh handler returned malformed RawMetadataJSON.',
            };
        }
    }
    if (output.RawMetadata !== null && output.RawMetadata !== undefined) {
        try {
            return { valid: true, json: JSON.stringify(output.RawMetadata) };
        } catch {
            return {
                valid: false,
                json: null,
                errorMessage: 'Refresh handler returned non-serializable RawMetadata.',
            };
        }
    }
    return { valid: true, json: null };
}

/**
 * Abstract base class for external identity provider drivers.
 * Subclasses register themselves with `@RegisterClass(BaseExternalIdentity, '<DriverClass>')`.
 */
export abstract class BaseExternalIdentity {
    /** Stable provider code matching `ExternalIdentityType.Code`. */
    public abstract readonly ProviderCode: string;

    /** Default base URL used when `ExternalIdentityType.BaseURL` is not supplied. */
    public abstract readonly DefaultBaseURL: string;

    /**
     * Normalizes a raw provider identifier or profile URL into the canonical `ExternalID`
     * stored on `ExternalIdentity.ExternalID`. Returns `null` when invalid or empty.
     */
    public NormalizeExternalID(raw: string | null | undefined, _partyKind: ExternalIdentityPartyKind): string | null {
        if (typeof raw !== 'string') {
            return null;
        }
        const trimmed = raw.trim();
        return trimmed.length > 0 ? trimmed : null;
    }

    /**
     * Builds the canonical web profile URL for an external identity.
     * Prefers an explicitly stored safe `http(s)` `ExternalURL` when present, otherwise
     * delegates to provider-specific URL construction using `BaseURL ?? DefaultBaseURL`.
     */
    public BuildProfileURL(input: ExternalIdentityURLInput): string | null {
        const explicit = SanitizeExternalHttpURL(input.ExternalURL);
        if (explicit) {
            return explicit;
        }
        const normalizedId = this.NormalizeExternalID(input.ExternalID, input.PartyKind);
        if (!normalizedId) {
            return null;
        }
        const base = SanitizeExternalHttpURL(input.BaseURL) ?? this.DefaultBaseURL;
        return this.buildCanonicalURL(stripTrailingSlashes(base), normalizedId, input.PartyKind);
    }

    /**
     * Constructs a safe record-opening target descriptor for UI navigation or API responses.
     */
    public BuildOpenRecordTarget(input: ExternalIdentityOpenInput): ExternalIdentityOpenTarget | null {
        const url = this.BuildProfileURL(input);
        const normalizedId = this.NormalizeExternalID(input.ExternalID, input.PartyKind) ?? input.ExternalID.trim();
        if (!url || !normalizedId) {
            return null;
        }
        const label =
            input.DisplayName && input.DisplayName.trim().length > 0
                ? `${input.DisplayName.trim()} (${this.ProviderCode})`
                : `Open in ${this.ProviderCode}`;
        return {
            URL: url,
            ProviderCode: this.ProviderCode,
            PartyKind: input.PartyKind,
            ExternalID: normalizedId,
            OpenInNewTab: true,
            Label: label,
        };
    }

    /**
     * Resolves the external record target and optionally invokes a caller-supplied URL opener.
     */
    public async OpenRecord(
        input: ExternalIdentityOpenInput,
        opener?: ExternalIdentityURLOpener,
    ): Promise<ExternalIdentityOpenTarget | null> {
        const target = this.BuildOpenRecordTarget(input);
        if (target && opener) {
            await opener(target);
        }
        return target;
    }

    /**
     * Executes a refresh/enrichment hook for an external identity.
     * Subclasses may override `executeRefresh` to call provider-specific actions or APIs;
     * by default, delegates to `input.RefreshHandler` when provided and otherwise returns
     * a structured non-throwing skip result.
     */
    public async Refresh(input: ExternalIdentityRefreshInput): Promise<ExternalIdentityRefreshResult> {
        const normalizedId = this.NormalizeExternalID(input.ExternalID, input.PartyKind);
        if (!normalizedId) {
            return {
                Success: false,
                ProviderCode: this.ProviderCode,
                ExternalID: input.ExternalID,
                ExternalURL: null,
                MatchConfidence: null,
                LastEnrichedAt: null,
                RawMetadataJSON: null,
                ErrorMessage: `Invalid ${this.ProviderCode} external identifier for ${input.PartyKind}.`,
            };
        }

        const canonicalInput: ExternalIdentityRefreshInput = {
            ...input,
            ExternalID: normalizedId,
        };

        try {
            return await this.executeRefresh(canonicalInput);
        } catch (err) {
            const message = err instanceof Error ? err.message : String(err);
            return {
                Success: false,
                ProviderCode: this.ProviderCode,
                ExternalID: normalizedId,
                ExternalURL: this.BuildProfileURL(canonicalInput),
                MatchConfidence: null,
                LastEnrichedAt: null,
                RawMetadataJSON: null,
                ErrorMessage: message,
            };
        }
    }

    protected abstract buildCanonicalURL(
        baseURL: string,
        normalizedExternalID: string,
        partyKind: ExternalIdentityPartyKind,
    ): string | null;

    protected async executeRefresh(input: ExternalIdentityRefreshInput): Promise<ExternalIdentityRefreshResult> {
        if (!input.RefreshHandler) {
            return {
                Success: false,
                ProviderCode: this.ProviderCode,
                ExternalID: input.ExternalID,
                ExternalURL: this.BuildProfileURL(input),
                MatchConfidence: null,
                LastEnrichedAt: null,
                RawMetadataJSON: null,
                SkippedReason: `No refresh handler configured for ${this.ProviderCode} external identity driver.`,
            };
        }

        const outcome = await input.RefreshHandler(input);
        const resolvedId =
            this.NormalizeExternalID(outcome.ExternalID ?? input.ExternalID, input.PartyKind) ?? input.ExternalID;
        const resolvedUrl = this.BuildProfileURL({
            ExternalID: resolvedId,
            PartyKind: input.PartyKind,
            ExternalURL: outcome.ExternalURL ?? input.ExternalURL,
            BaseURL: input.BaseURL,
        });

        if (!outcome.Success) {
            return {
                Success: false,
                ProviderCode: this.ProviderCode,
                ExternalID: resolvedId,
                ExternalURL: resolvedUrl,
                MatchConfidence: clampConfidence(outcome.MatchConfidence),
                LastEnrichedAt: null,
                RawMetadataJSON: null,
                ErrorMessage: outcome.ErrorMessage ?? `${this.ProviderCode} refresh failed.`,
            };
        }

        const serialized = serializeMetadataJSON(outcome);
        if (!serialized.valid) {
            return {
                Success: false,
                ProviderCode: this.ProviderCode,
                ExternalID: resolvedId,
                ExternalURL: resolvedUrl,
                MatchConfidence: clampConfidence(outcome.MatchConfidence),
                LastEnrichedAt: null,
                RawMetadataJSON: null,
                ErrorMessage: serialized.errorMessage,
            };
        }

        return {
            Success: true,
            ProviderCode: this.ProviderCode,
            ExternalID: resolvedId,
            ExternalURL: resolvedUrl,
            MatchConfidence: clampConfidence(outcome.MatchConfidence),
            LastEnrichedAt: outcome.EnrichedAt ?? new Date(),
            RawMetadataJSON: serialized.json,
        };
    }
}

/**
 * Apollo.io external identity driver supporting both People and Organizations.
 */
@RegisterClass(BaseExternalIdentity, EXTERNAL_IDENTITY_DRIVER_KEYS.Apollo)
export class ApolloExternalIdentityDriver extends BaseExternalIdentity {
    public readonly ProviderCode = EXTERNAL_IDENTITY_TYPE_CODES.Apollo;
    public readonly DefaultBaseURL = 'https://app.apollo.io';

    public override NormalizeExternalID(
        raw: string | null | undefined,
        _partyKind: ExternalIdentityPartyKind,
    ): string | null {
        if (typeof raw !== 'string') {
            return null;
        }
        const trimmed = raw.trim();
        if (trimmed.length === 0) {
            return null;
        }

        // Extract Apollo ID when given an app.apollo.io profile URL
        if (/^https?:\/\//i.test(trimmed)) {
            let parsed: URL;
            try {
                parsed = new URL(trimmed);
            } catch {
                return null;
            }
            const host = parsed.hostname.toLowerCase();
            if (host !== 'apollo.io' && !host.endsWith('.apollo.io')) {
                return null;
            }
            const combined = `${parsed.pathname}${parsed.hash}`;
            const match = combined.match(/\/(?:people|contacts|organizations|accounts)\/([A-Za-z0-9_-]+)/i);
            return match ? match[1] : null;
        }

        if (!/^[A-Za-z0-9_-]{3,255}$/.test(trimmed)) {
            return null;
        }
        return trimmed;
    }

    protected override buildCanonicalURL(
        baseURL: string,
        normalizedExternalID: string,
        partyKind: ExternalIdentityPartyKind,
    ): string | null {
        const segment = partyKind === 'Person' ? 'people' : 'organizations';
        return `${baseURL}/#/${segment}/${encodeURIComponent(normalizedExternalID)}`;
    }
}

/**
 * LinkedIn external identity driver supporting both personal (`/in/<slug>`) and
 * organization (`/company/<slug>` or `/school/<slug>`) profiles.
 */
@RegisterClass(BaseExternalIdentity, EXTERNAL_IDENTITY_DRIVER_KEYS.LinkedIn)
export class LinkedInExternalIdentityDriver extends BaseExternalIdentity {
    public readonly ProviderCode = EXTERNAL_IDENTITY_TYPE_CODES.LinkedIn;
    public readonly DefaultBaseURL = 'https://www.linkedin.com';

    public override NormalizeExternalID(
        raw: string | null | undefined,
        partyKind: ExternalIdentityPartyKind,
    ): string | null {
        if (typeof raw !== 'string') {
            return null;
        }
        const trimmed = raw.trim();
        if (trimmed.length === 0) {
            return null;
        }

        let pathname: string;
        if (trimmed.startsWith('/')) {
            pathname = trimmed.split(/[?#]/)[0];
        } else if (trimmed.includes('linkedin.com')) {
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
            pathname = parsed.pathname;
        } else if (/^[a-z][a-z0-9+.-]*:\/\//i.test(trimmed)) {
            // Non-LinkedIn absolute URL must be rejected.
            return null;
        } else {
            // Bare slug or relative "in/slug" / "company/slug"
            const cleaned = trimmed.split(/[?#]/)[0].replace(/^\/+|\/+$/g, '');
            const defaultPrefix = partyKind === 'Person' ? 'in' : 'company';
            pathname = cleaned.includes('/') ? `/${cleaned}` : `/${defaultPrefix}/${cleaned}`;
        }

        const segments = pathname.split('/').filter((s) => s.length > 0);
        if (segments.length < 2) {
            return null;
        }

        const prefix = segments[0].toLowerCase();
        const allowedPrefixes = partyKind === 'Person' ? ['in'] : ['company', 'school'];
        if (!allowedPrefixes.includes(prefix)) {
            return null;
        }

        const slug = safeDecode(segments[1]).trim().toLowerCase();
        if (!slug || slug.includes('/') || /\s/.test(slug)) {
            return null;
        }

        return `/${prefix}/${slug}`;
    }

    protected override buildCanonicalURL(
        baseURL: string,
        normalizedExternalID: string,
        _partyKind: ExternalIdentityPartyKind,
    ): string | null {
        const cleanPath = normalizedExternalID.startsWith('/') ? normalizedExternalID : `/${normalizedExternalID}`;
        const encodedSegments = cleanPath
            .split('/')
            .filter((s) => s.length > 0)
            .map((s) => encodeURIComponent(s));
        if (encodedSegments.length < 2) {
            return null;
        }
        return `${baseURL}/${encodedSegments.join('/')}`;
    }
}

/**
 * Resolves a registered {@link BaseExternalIdentity} driver instance from `MJGlobal.Instance.ClassFactory`
 * using either an explicit driver class key or an {@link ExternalIdentityTypeDescriptor}.
 */
export function ResolveExternalIdentityDriver(
    driverClassOrType: string | ExternalIdentityTypeDescriptor | null | undefined,
): BaseExternalIdentity | null {
    if (!driverClassOrType) {
        return null;
    }

    let key: string | null = null;
    if (typeof driverClassOrType === 'string') {
        key = driverClassOrType.trim();
    } else if (typeof driverClassOrType.DriverClass === 'string' && driverClassOrType.DriverClass.trim().length > 0) {
        key = driverClassOrType.DriverClass.trim();
    } else if (typeof driverClassOrType.Code === 'string' && driverClassOrType.Code.trim().length > 0) {
        const code = driverClassOrType.Code.trim().toLowerCase();
        if (code === 'apollo') {
            key = EXTERNAL_IDENTITY_DRIVER_KEYS.Apollo;
        } else if (code === 'linkedin') {
            key = EXTERNAL_IDENTITY_DRIVER_KEYS.LinkedIn;
        }
    }

    if (!key) {
        return null;
    }

    const registration = MJGlobal.Instance.ClassFactory.GetRegistration(BaseExternalIdentity, key);
    if (!registration) {
        return null;
    }

    const instance = MJGlobal.Instance.ClassFactory.CreateInstance<BaseExternalIdentity>(BaseExternalIdentity, key);
    if (!instance || instance.constructor === BaseExternalIdentity || !(instance instanceof BaseExternalIdentity)) {
        return null;
    }
    return instance;
}

/** Ensures built-in external identity drivers are evaluated and registered with `ClassFactory`. */
export function LoadExternalIdentityDrivers(): void {
    void ApolloExternalIdentityDriver;
    void LinkedInExternalIdentityDriver;
}

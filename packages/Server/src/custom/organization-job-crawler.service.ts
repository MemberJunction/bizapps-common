/**
 * @fileoverview Association / Organization Job Posting Crawler Service for `__mj_BizAppsCommon`.
 *
 * Implements:
 * 1. **3-layer Member Job Board filter**:
 *    - Layer 1: URL host/vendor/path classification distinguishing org careers & single-org ATS
 *      portals (Greenhouse, Lever, Workday, iCIMS, Ashby, BambooHR, etc.) from known multi-employer
 *      association/member job board platforms (YourMembership/YMCareers, Boxwood, WebScribble,
 *      Naylor, Madgex, JobTarget, etc.).
 *    - Layer 2: Page-level multi-employer CTA & employer-diversity detector that quarantines
 *      member job board pages (`PageClassification = 'MemberJobBoard'`,
 *      `CrawlStatus = 'QuarantinedMemberBoard'`).
 *    - Layer 3: Per-posting employer verification comparing `EmployerNameExtracted` & URL host
 *      against target `Organization.Name` / `LegalName` / `Website` domain, scoring
 *      `MemberJobBoardConfidence` and rejecting third-party member postings.
 * 2. **2-miss close guard**:
 *    - Only eligible when the crawl run completes cleanly (`EligibleForMissIncrement = true`).
 *    - 1st unobserved run increments `ConsecutiveMissCount` to `1` while keeping `Status = 'Open'`.
 *    - 2nd consecutive unobserved run transitions to `Status = 'Closed'`, stamps `ClosedAt`,
 *      and sets `CloseReason = 'TwoConsecutiveMisses'` (matching `CK_OrganizationJobPosting_ClosedInvariants`).
 * 3. **180-day Repost Linking**:
 *    - Computes SHA-256 `ContentHash` and `SignalFingerprint`.
 *    - Links a newly observed posting to a previously `Closed` posting for the same `OrganizationID`
 *      matching `SignalFingerprint` (or `ExternalPostingKey`) closed within 180 days, setting
 *      `RepostOfJobPostingID` (never self-referencing) and `RepostCount = prior.RepostCount + 1`.
 * 4. **Job-title classification** aligned with BizApps Common's `JobFunction` & `SeniorityLevel`
 *    Feature Pipeline taxonomies and `IsTopExecutive` / `IsExecutiveRole` rubric.
 */

import { createHash, randomUUID } from 'node:crypto';
import {
    LogError,
    RunView,
    type IEntityDataProvider,
    type IMetadataProvider,
    type IRunViewProvider,
    type UserInfo,
} from '@memberjunction/core';
import {
    EscapeSQLString,
    IsValidUUID,
    NormalizeUUID,
    UUIDsEqual,
} from '@memberjunction/global';
import type {
    mjBizAppsCommonOrganizationJobCrawlRunEntity,
    mjBizAppsCommonOrganizationJobPostingEntity,
    mjBizAppsCommonOrganizationJobsPageEntity,
} from '@mj-biz-apps/common-entities';
import { NormalizeOrganizationDomain } from './apollo-mover-sync-adapter.js';

/** Entity names used by the Organization Job Posting Crawler. */
export const ORGANIZATION_JOB_CRAWLER_ENTITIES = {
    Organization: 'MJ_BizApps_Common: Organizations',
    OrganizationJobsPage: 'MJ_BizApps_Common: Organization Jobs Pages',
    OrganizationJobPosting: 'MJ_BizApps_Common: Organization Job Postings',
    OrganizationJobCrawlRun: 'MJ_BizApps_Common: Organization Job Crawl Runs',
    JobFunction: 'MJ_BizApps_Common: Job Functions',
    SeniorityLevel: 'MJ_BizApps_Common: Seniority Levels',
} as const;

/** Maximum age (in days) of a prior closed posting eligible for repost linking. */
export const REPOST_LINKING_WINDOW_DAYS = 180;

/** Consecutive eligible misses required before auto-closing an open posting. */
export const CONSECUTIVE_MISSES_TO_CLOSE = 2;

/** Default confidence threshold at which Layer 3 rejects a posting as a member job board listing. */
export const DEFAULT_MEMBER_BOARD_REJECT_THRESHOLD = 0.75;

/** Provider interface required by {@link OrganizationJobCrawlerService}. */
export type OrganizationJobCrawlerProvider = IEntityDataProvider & IMetadataProvider & IRunViewProvider;

export type JobWorkMode = 'OnSite' | 'Hybrid' | 'Remote' | 'Unknown';
export type RobotsPolicyStatus = 'Unknown' | 'Allowed' | 'Disallowed' | 'ServerError' | 'Unreachable';
export type JobsPageClassification =
    | 'Unclassified'
    | 'OrgCareers'
    | 'OffSiteATS'
    | 'MemberJobBoard'
    | 'NotCareers'
    | 'NoCareersPage';

/** Target organization metadata used for Layer 2 & Layer 3 employer verification. */
export interface TargetOrganizationProfile {
    ID: string;
    Name: string;
    LegalName?: string | null;
    Website?: string | null;
}

/** Raw job posting extracted by a page fetcher or ATS parser. */
export interface ObservedJobPostingInput {
    ExternalPostingKey?: string | null;
    CanonicalURL: string;
    Title: string;
    Department?: string | null;
    LocationText?: string | null;
    WorkMode?: JobWorkMode;
    EmploymentType?: string | null;
    SalaryMin?: number | null;
    SalaryMax?: number | null;
    SalaryCurrency?: string | null;
    DescriptionExcerpt?: string | null;
    EmployerNameExtracted?: string | null;
    RawMetadata?: Record<string, string | number | boolean | null | undefined | object> | null;
}

/** Page fetch outcome supplied by an injectable crawler/HTTP transport (e.g. MJ WebsiteCrawler). */
export interface JobsPageFetchResult {
    Success: boolean;
    RobotsPolicyStatus: RobotsPolicyStatus;
    CrawlDelayMs?: number | null;
    ResolvedURL?: string | null;
    ExternalATSURL?: string | null;
    ExternalHopsUsed?: number;
    PagesFetched?: number;
    RobotsBlockedCount?: number;
    PageTextSample?: string | null;
    Postings: ObservedJobPostingInput[];
    IsPartial?: boolean;
    ErrorMessage?: string | null;
}

/** Pluggable transport fetching a careers page (and optional single-org ATS hop). */
export type JobsPageFetcher = (
    page: {
        ID: string;
        OrganizationID: string;
        SeedURL: string;
        ResolvedCareersURL: string | null;
        ExternalATSURL: string | null;
    },
    org: TargetOrganizationProfile,
) => Promise<JobsPageFetchResult>;

/** Classification result aligned with BizApps Common's `JobFunction` and `SeniorityLevel` taxonomies. */
export interface JobPostingTitleClassification {
    JobFunctionName: string | null;
    JobFunctionID?: string | null;
    SeniorityLevelName: string | null;
    SeniorityLevelID?: string | null;
    IsExecutiveRole: boolean;
    IsTopExecutiveRole: boolean;
    ClassificationNotes: string | null;
}

/** Optional async title classifier hook (can invoke the Feature Pipeline LLM prompt or a cached runner). */
export type JobPostingTitleClassifier = (
    posting: Pick<ObservedJobPostingInput, 'Title' | 'Department'>,
    taxonomy: JobClassificationTaxonomyLookup,
) => Promise<JobPostingTitleClassification>;

/** Active taxonomy lookup maps passed into title classifiers. */
export interface JobClassificationTaxonomyLookup {
    JobFunctionsByLowerName: ReadonlyMap<string, string>;
    SeniorityLevelsByLowerName: ReadonlyMap<string, string>;
}

/** Result of Layer 1 URL & vendor analysis. */
export interface URLMemberBoardAssessment {
    Classification: JobsPageClassification;
    ATSVendor: string | null;
    IsMemberJobBoard: boolean;
    Confidence: number;
    Reason: string;
}

/** Result of Layer 2 page-level multi-employer analysis. */
export interface PageMemberBoardAssessment {
    IsMemberJobBoard: boolean;
    Confidence: number;
    DistinctThirdPartyEmployers: string[];
    MatchedSignals: string[];
    Reason: string;
}

/** Result of Layer 3 per-posting employer verification. */
export interface PostingMemberBoardAssessment {
    IsSuspect: boolean;
    ShouldReject: boolean;
    Confidence: number;
    Reason: string;
}

/** Snapshot of an existing posting passed into pure reconciliation. */
export interface ExistingPostingSnapshot {
    ID: string;
    OrganizationID: string;
    OrganizationJobsPageID: string;
    ExternalPostingKey: string | null;
    CanonicalURL: string;
    NormalizedTitle: string;
    ContentHash: string;
    SignalFingerprint: string;
    Status: 'Open' | 'Closed' | 'RejectedMemberBoard' | 'Archived';
    LastSeenAt: Date;
    ClosedAt: Date | null;
    ConsecutiveMissCount: number;
    RepostCount: number;
}

/** Planned database operations returned by {@link ReconcileObservedPostings}. */
export interface PostingReconciliationPlan {
    ToOpen: Array<{
        Input: ObservedJobPostingInput;
        NormalizedTitle: string;
        ContentHash: string;
        SignalFingerprint: string;
        RepostOfJobPostingID: string | null;
        RepostCount: number;
        MemberBoardAssessment: PostingMemberBoardAssessment;
    }>;
    ToUpdateOpen: Array<{
        ExistingID: string;
        Input: ObservedJobPostingInput;
        NormalizedTitle: string;
        ContentHash: string;
        SignalFingerprint: string;
        ContentChanged: boolean;
        MemberBoardAssessment: PostingMemberBoardAssessment;
    }>;
    ToIncrementMiss: Array<{
        ExistingID: string;
        NextMissCount: number;
        ShouldClose: boolean;
    }>;
    RejectedMemberBoard: Array<{
        Input: ObservedJobPostingInput;
        NormalizedTitle: string;
        ContentHash: string;
        SignalFingerprint: string;
        MemberBoardAssessment: PostingMemberBoardAssessment;
    }>;
}

/** Summary returned from crawling one `OrganizationJobsPage`. */
export interface CrawlPageOutcome {
    CrawlRunID: string;
    BatchID: string;
    OrganizationID: string;
    OrganizationJobsPageID: string;
    Status: 'Completed' | 'Partial' | 'RobotsBlocked' | 'QuarantinedMemberBoard' | 'Failed';
    EligibleForMissIncrement: boolean;
    PagesFetched: number;
    RobotsBlockedCount: number;
    ExternalHopsUsed: number;
    PostingsObserved: number;
    PostingsOpened: number;
    PostingsReposted: number;
    PostingsClosed: number;
    MemberBoardFilteredCount: number;
    ErrorSummary: string | null;
}

/** Configuration for {@link OrganizationJobCrawlerService}. */
export interface OrganizationJobCrawlerConfig {
    Provider: OrganizationJobCrawlerProvider;
    ContextUser: UserInfo;
    Fetcher: JobsPageFetcher;
    /** Optional custom title classifier (defaults to deterministic rubric-aligned classifier). */
    TitleClassifier?: JobPostingTitleClassifier;
    /** Layer 3 rejection threshold (default `0.75`). */
    MemberBoardRejectThreshold?: number;
    /** Whether Layer 3 rejected postings are persisted with `Status = 'RejectedMemberBoard'` (default `false`). */
    PersistRejectedMemberBoardPostings?: boolean;
    /** Minimum hours between crawls for a successful page (default `24`). */
    DefaultRecrawlIntervalHours?: number;
    /** Clock override for deterministic testing. */
    Now?: () => Date;
}

// -----------------------------------------------------------------------------
// Known ATS Vendors vs. Member Job Board Platforms (Layer 1)
// -----------------------------------------------------------------------------

const SINGLE_ORG_ATS_PATTERNS: ReadonlyArray<{ vendor: string; pattern: RegExp }> = [
    { vendor: 'Greenhouse', pattern: /(?:^|\.)(?:boards|job-boards)\.greenhouse\.io$/i },
    { vendor: 'Lever', pattern: /(?:^|\.)jobs\.lever\.co$/i },
    { vendor: 'Workday', pattern: /(?:^|\.)myworkdayjobs\.com$/i },
    { vendor: 'iCIMS', pattern: /(?:^|\.)icims\.com$/i },
    { vendor: 'Ashby', pattern: /(?:^|\.)jobs\.ashbyhq\.com$/i },
    { vendor: 'BambooHR', pattern: /(?:^|\.)bamboohr\.com$/i },
    { vendor: 'SmartRecruiters', pattern: /(?:^|\.)(?:jobs|careers)\.smartrecruiters\.com$/i },
    { vendor: 'Paycom', pattern: /(?:^|\.)paycomonline\.net$/i },
    { vendor: 'Paylocity', pattern: /(?:^|\.)recruiting\.paylocity\.com$/i },
    { vendor: 'UKG', pattern: /(?:^|\.)ultipro\.com$/i },
    { vendor: 'JazzHR', pattern: /(?:^|\.)applytojob\.com$/i },
    { vendor: 'Breezy', pattern: /(?:^|\.)breezy\.hr$/i },
    { vendor: 'Jobvite', pattern: /(?:^|\.)jobs\.jobvite\.com$/i },
    { vendor: 'Rippling', pattern: /(?:^|\.)ats\.rippling\.com$/i },
    { vendor: 'ADP', pattern: /(?:^|\.)workforcenow\.adp\.com$/i },
];

const MEMBER_JOB_BOARD_HOST_PATTERNS: ReadonlyArray<RegExp> = [
    /(?:^|\.)yourmembership\.com$/i,
    /(?:^|\.)ymcareers\.com$/i,
    /(?:^|\.)boxwoodtech\.com$/i,
    /(?:^|\.)webscribble\.com$/i,
    /(?:^|\.)naylornetwork\.com$/i,
    /(?:^|\.)madgexjb\.com$/i,
    /(?:^|\.)jobtarget\.com$/i,
    /(?:^|\.)careerhq\.org$/i,
    /(?:^|\.)careerbank\.com$/i,
    /(?:^|\.)associationcareer[a-z0-9-]*\./i,
];

const MEMBER_JOB_BOARD_PATH_PATTERNS: ReadonlyArray<RegExp> = [
    /\/(?:member-?jobs?|job-?board|career-?center|post-?a-?job|employers?\/post|find-?a-?job|browse-?jobs|industry-?jobs)\b/i,
];

const LAYER2_MEMBER_BOARD_PHRASES: ReadonlyArray<{ label: string; pattern: RegExp }> = [
    { label: 'post-a-job-cta', pattern: /\bpost\s+a\s+job\b/i },
    { label: 'employer-login', pattern: /\bemployer\s+(?:login|sign\s*in|account|portal)\b/i },
    { label: 'job-board-pricing', pattern: /\b(?:job\s+board|posting)\s+(?:pricing|packages?|rates?|credits?)\b/i },
    { label: 'member-job-board', pattern: /\bmember\s+(?:job\s+board|career\s+center|employers?)\b/i },
    { label: 'featured-employers', pattern: /\bfeatured\s+(?:member\s+)?employers?\b/i },
    { label: 'browse-member-jobs', pattern: /\b(?:search|browse)\s+(?:jobs?\s+)?(?:across|from)\s+(?:our\s+)?members?\b/i },
];

const ORG_STOP_WORDS = new Set([
    'the',
    'of',
    'for',
    'and',
    'inc',
    'incorporated',
    'llc',
    'ltd',
    'corp',
    'corporation',
    'company',
    'co',
    'association',
    'society',
    'institute',
    'foundation',
    'council',
    'federation',
    'organization',
    'national',
    'american',
    'international',
]);

// -----------------------------------------------------------------------------
// Pure Normalization, Hashing, and 3-Layer Filtering Functions
// -----------------------------------------------------------------------------

/** Normalizes a job title to lowercase collapsed whitespace for matching & fingerprinting. */
export function NormalizeJobTitle(title: string): string {
    return title
        .trim()
        .toLowerCase()
        .replace(/[^\p{L}\p{N}\s/&+-]/gu, ' ')
        .replace(/\s+/g, ' ')
        .trim();
}

/** Computes a deterministic 64-char SHA-256 hex content hash for change detection. */
export function ComputeJobPostingContentHash(input: ObservedJobPostingInput): string {
    const payload = JSON.stringify({
        url: input.CanonicalURL.trim(),
        title: input.Title.trim(),
        dept: input.Department?.trim() ?? '',
        loc: input.LocationText?.trim() ?? '',
        mode: input.WorkMode ?? 'Unknown',
        empType: input.EmploymentType?.trim() ?? '',
        salMin: input.SalaryMin ?? null,
        salMax: input.SalaryMax ?? null,
        salCur: input.SalaryCurrency?.trim() ?? '',
        desc: input.DescriptionExcerpt?.trim() ?? '',
    });
    return createHash('sha256').update(payload).digest('hex');
}

/** Computes a deterministic 64-char SHA-256 role fingerprint for 180-day repost linking. */
export function ComputeJobPostingSignalFingerprint(
    organizationID: string,
    input: Pick<ObservedJobPostingInput, 'Title' | 'Department' | 'LocationText'>,
): string {
    const canonical = [
        NormalizeUUID(organizationID),
        NormalizeJobTitle(input.Title),
        (input.Department ?? '').trim().toLowerCase().replace(/\s+/g, ' '),
        (input.LocationText ?? '').trim().toLowerCase().replace(/\s+/g, ' '),
    ].join('|');
    return createHash('sha256').update(canonical).digest('hex');
}

function parseHostname(rawUrl: string | null | undefined): string | null {
    if (!rawUrl || !rawUrl.trim()) {
        return null;
    }
    try {
        const parsed = new URL(rawUrl.trim());
        return parsed.hostname.toLowerCase().replace(/^www\./, '');
    } catch {
        return null;
    }
}

function parsePathname(rawUrl: string | null | undefined): string {
    if (!rawUrl || !rawUrl.trim()) {
        return '';
    }
    try {
        return new URL(rawUrl.trim()).pathname.toLowerCase();
    } catch {
        return '';
    }
}

function normalizeOrgTokens(rawName: string | null | undefined): string[] {
    if (!rawName) {
        return [];
    }
    return rawName
        .toLowerCase()
        .replace(/[^a-z0-9\s]/g, ' ')
        .split(/\s+/)
        .filter((token) => token.length > 1 && !ORG_STOP_WORDS.has(token));
}

function buildOrgAcronym(rawName: string | null | undefined): string {
    if (!rawName) {
        return '';
    }
    return rawName
        .replace(/[^A-Za-z\s]/g, ' ')
        .split(/\s+/)
        .filter((w) => w.length > 0 && !['of', 'for', 'and', 'the', 'in', 'to'].includes(w.toLowerCase()))
        .map((w) => w[0].toLowerCase())
        .join('');
}

function escapeRegex(raw: string): string {
    return raw.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function containsWholePhrase(haystack: string, needle: string): boolean {
    const trimmed = needle.trim();
    if (!trimmed) {
        return false;
    }
    const pattern = new RegExp(`(?:^|[^a-z0-9])${escapeRegex(trimmed)}(?=$|[^a-z0-9])`, 'i');
    return pattern.test(haystack);
}

/** Returns true when `extractedEmployer` reasonably matches the target organization's name, legal name, acronym, or domain. */
export function EmployerMatchesTargetOrganization(
    extractedEmployer: string | null | undefined,
    org: TargetOrganizationProfile,
): boolean {
    if (!extractedEmployer || !extractedEmployer.trim()) {
        return true;
    }
    const candidateLower = extractedEmployer.trim().toLowerCase();
    const orgNames = [org.Name, org.LegalName ?? ''].filter((n) => n.trim().length > 0);

    for (const orgName of orgNames) {
        const orgLower = orgName.trim().toLowerCase();
        if (
            candidateLower === orgLower ||
            (orgLower.length >= 4 && containsWholePhrase(candidateLower, orgLower)) ||
            (candidateLower.length >= 4 && containsWholePhrase(orgLower, candidateLower))
        ) {
            return true;
        }
        const acronym = buildOrgAcronym(orgName);
        if (acronym.length >= 2 && candidateLower.replace(/[^a-z0-9]/g, '') === acronym) {
            return true;
        }
        const orgTokens = normalizeOrgTokens(orgName);
        const candTokens = normalizeOrgTokens(extractedEmployer);
        if (orgTokens.length > 0 && candTokens.length > 0) {
            const overlap = candTokens.filter((t) => orgTokens.includes(t)).length;
            const ratio = overlap / Math.min(orgTokens.length, candTokens.length);
            if (ratio >= 0.6) {
                return true;
            }
        }
    }

    const orgDomain = NormalizeOrganizationDomain(org.Website);
    if (orgDomain) {
        const rootLabel = orgDomain.split('.')[0];
        if (rootLabel.length >= 4 && containsWholePhrase(candidateLower.replace(/[^a-z0-9\s]/g, ' '), rootLabel)) {
            return true;
        }
    }

    return false;
}

/** Detects a known single-org ATS vendor name from a URL, or returns `null`. */
export function DetectATSVendor(url: string | null | undefined): string | null {
    const host = parseHostname(url);
    if (!host) {
        return null;
    }
    for (const entry of SINGLE_ORG_ATS_PATTERNS) {
        if (entry.pattern.test(host)) {
            return entry.vendor;
        }
    }
    return null;
}

/**
 * **Layer 1 Member Job Board Filter:** Evaluates URL host, ATS vendor, and path patterns.
 */
export function EvaluateURLMemberJobBoardRisk(
    targetUrl: string,
    org: TargetOrganizationProfile,
): URLMemberBoardAssessment {
    const host = parseHostname(targetUrl);
    const pathname = parsePathname(targetUrl);

    if (!host) {
        return {
            Classification: 'Unclassified',
            ATSVendor: null,
            IsMemberJobBoard: false,
            Confidence: 0,
            Reason: 'Invalid URL format.',
        };
    }

    for (const pattern of MEMBER_JOB_BOARD_HOST_PATTERNS) {
        if (pattern.test(host)) {
            return {
                Classification: 'MemberJobBoard',
                ATSVendor: null,
                IsMemberJobBoard: true,
                Confidence: 0.98,
                Reason: `Host '${host}' matches known association/member job board vendor.`,
            };
        }
    }

    const atsVendor = DetectATSVendor(targetUrl);
    if (atsVendor) {
        return {
            Classification: 'OffSiteATS',
            ATSVendor: atsVendor,
            IsMemberJobBoard: false,
            Confidence: 0.05,
            Reason: `Host '${host}' matched single-org ATS vendor '${atsVendor}'.`,
        };
    }

    for (const pathPattern of MEMBER_JOB_BOARD_PATH_PATTERNS) {
        if (pathPattern.test(pathname)) {
            return {
                Classification: 'MemberJobBoard',
                ATSVendor: null,
                IsMemberJobBoard: true,
                Confidence: 0.85,
                Reason: `Path '${pathname}' matches member job board pattern.`,
            };
        }
    }

    const orgDomain = NormalizeOrganizationDomain(org.Website);
    if (orgDomain && (host === orgDomain || host.endsWith(`.${orgDomain}`))) {
        return {
            Classification: 'OrgCareers',
            ATSVendor: null,
            IsMemberJobBoard: false,
            Confidence: 0.05,
            Reason: `Host '${host}' is first-party to organization domain '${orgDomain}'.`,
        };
    }

    return {
        Classification: 'OrgCareers',
        ATSVendor: null,
        IsMemberJobBoard: false,
        Confidence: 0.2,
        Reason: `No member job board URL indicators detected on '${host}'.`,
    };
}

/**
 * **Layer 2 Member Job Board Filter:** Inspects page-level text CTAs and cross-posting employer
 * diversity to detect and quarantine multi-employer member job boards.
 */
export function EvaluatePageMemberJobBoardRisk(
    pageTextSample: string | null | undefined,
    postings: ReadonlyArray<ObservedJobPostingInput>,
    org: TargetOrganizationProfile,
): PageMemberBoardAssessment {
    const matchedSignals: string[] = [];
    const text = pageTextSample ?? '';
    for (const phrase of LAYER2_MEMBER_BOARD_PHRASES) {
        if (phrase.pattern.test(text)) {
            matchedSignals.push(phrase.label);
        }
    }

    const thirdPartyMap = new Map<string, string>();
    let postingsWithThirdPartyEmployer = 0;
    for (const p of postings) {
        const extracted = p.EmployerNameExtracted?.trim();
        if (!extracted) {
            continue;
        }
        if (!EmployerMatchesTargetOrganization(extracted, org)) {
            postingsWithThirdPartyEmployer += 1;
            const key = extracted.toLowerCase();
            if (!thirdPartyMap.has(key)) {
                thirdPartyMap.set(key, extracted);
            }
        }
    }

    const distinctThirdParty = Array.from(thirdPartyMap.values());
    const thirdPartyRatio = postings.length > 0 ? postingsWithThirdPartyEmployer / postings.length : 0;

    let confidence = 0;
    if (matchedSignals.length >= 2) {
        confidence = Math.max(confidence, 0.9);
    } else if (matchedSignals.length === 1) {
        confidence = Math.max(confidence, 0.55);
    }

    if (distinctThirdParty.length >= 3 || (distinctThirdParty.length >= 2 && thirdPartyRatio >= 0.4)) {
        confidence = Math.max(confidence, 0.95);
    } else if (distinctThirdParty.length >= 1 && matchedSignals.length >= 1) {
        confidence = Math.max(confidence, 0.85);
    }

    const isMemberBoard = confidence >= 0.8;
    const reasonParts: string[] = [];
    if (matchedSignals.length > 0) {
        reasonParts.push(`signals=[${matchedSignals.join(', ')}]`);
    }
    if (distinctThirdParty.length > 0) {
        reasonParts.push(`thirdPartyEmployers=${distinctThirdParty.length}`);
    }

    return {
        IsMemberJobBoard: isMemberBoard,
        Confidence: Math.round(confidence * 10000) / 10000,
        DistinctThirdPartyEmployers: distinctThirdParty,
        MatchedSignals: matchedSignals,
        Reason:
            reasonParts.length > 0
                ? `Page member-board analysis: ${reasonParts.join('; ')}.`
                : 'No page-level member job board signals detected.',
    };
}

/**
 * **Layer 3 Member Job Board Filter:** Verifies an individual posting's extracted employer and
 * canonical URL domain against the target organization.
 */
export function EvaluatePostingMemberJobBoardRisk(
    posting: ObservedJobPostingInput,
    org: TargetOrganizationProfile,
    rejectThreshold: number = DEFAULT_MEMBER_BOARD_REJECT_THRESHOLD,
): PostingMemberBoardAssessment {
    const urlCheck = EvaluateURLMemberJobBoardRisk(posting.CanonicalURL, org);
    let confidence = urlCheck.IsMemberJobBoard ? urlCheck.Confidence : 0;
    const reasons: string[] = [];
    if (urlCheck.IsMemberJobBoard) {
        reasons.push(urlCheck.Reason);
    }

    const extracted = posting.EmployerNameExtracted?.trim();
    if (extracted && !EmployerMatchesTargetOrganization(extracted, org)) {
        confidence = Math.max(confidence, 0.9);
        reasons.push(`Extracted employer '${extracted}' does not match target organization '${org.Name}'.`);
    }

    const postingHost = parseHostname(posting.CanonicalURL);
    const orgDomain = NormalizeOrganizationDomain(org.Website);
    const isKnownATS = DetectATSVendor(posting.CanonicalURL) !== null;
    if (
        postingHost &&
        orgDomain &&
        !isKnownATS &&
        postingHost !== orgDomain &&
        !postingHost.endsWith(`.${orgDomain}`) &&
        !urlCheck.IsMemberJobBoard
    ) {
        confidence = Math.max(confidence, extracted && !EmployerMatchesTargetOrganization(extracted, org) ? 0.95 : 0.45);
        reasons.push(`Posting host '${postingHost}' differs from organization domain '${orgDomain}'.`);
    }

    const rounded = Math.round(Math.min(1, Math.max(0, confidence)) * 10000) / 10000;
    return {
        IsSuspect: rounded >= 0.45,
        ShouldReject: rounded >= rejectThreshold,
        Confidence: rounded,
        Reason: reasons.length > 0 ? reasons.join(' ') : 'Posting matches target organization.',
    };
}

// -----------------------------------------------------------------------------
// Deterministic Rubric-Aligned Job Title Classifier (mirrors Feature Pipeline)
// -----------------------------------------------------------------------------

const TOP_EXECUTIVE_INCLUDE_PATTERN =
    /\b(?:chief\s+executive(?:\s+officer)?|ceo|executive\s+director|president\s*(?:&|and)\s*ceo|chief\s+staff\s+executive|managing\s+director|managing\s+partner)\b/i;
const TOP_EXECUTIVE_DISQUALIFIER_PATTERN =
    /\b(?:deputy|associate|assistant|vice\s+president|\bvp\b|\bsvp\b|\bevp\b|division|regional|north\s+america|subsidiary|board\s+(?:member|chair|director|trustee)|trustee)\b/i;
const STANDALONE_PRESIDENT_PATTERN = /^(?:interim\s+|acting\s+)?president(?:\s*(?:&|and)\s*(?:chief\s+executive(?:\s+officer)?|ceo))?$/i;

const SENIORITY_RULES: ReadonlyArray<{ name: string; pattern: RegExp }> = [
    { name: 'Board Member', pattern: /\b(?:board\s+(?:member|director|chair|of\s+directors)|trustee)\b/i },
    {
        name: 'C-Level',
        pattern: /\b(?:chief\s+[a-z]+\s+officer|ceo|cfo|coo|cto|cio|cmo|chro|cpo|ciso|cro|executive\s+director|chief\s+staff\s+executive|general\s+counsel|founder|co-founder|owner|president)\b/i,
    },
    { name: 'Senior Vice President', pattern: /\b(?:senior\s+vice\s+president|executive\s+vice\s+president|\bsvp\b|\bevp\b)\b/i },
    { name: 'Vice President', pattern: /\b(?:vice\s+president|assistant\s+vp|associate\s+vp|\bvp\b|\bavp\b)\b/i },
    { name: 'Director', pattern: /\b(?:senior\s+director|associate\s+director|assistant\s+director|director|head\s+of)\b/i },
    { name: 'Manager', pattern: /\b(?:senior\s+manager|manager|supervisor)\b/i },
    { name: 'Team Lead', pattern: /\b(?:team\s+lead|tech\s+lead|technical\s+lead|lead\s+[a-z]+|scrum\s+master)\b/i },
    {
        name: 'Individual Contributor',
        pattern: /\b(?:engineer|developer|analyst|specialist|coordinator|associate|architect|designer|accountant|attorney|counsel|consultant|administrator|representative|recruiter|writer|editor|instructor|trainer)\b/i,
    },
];

const JOB_FUNCTION_RULES: ReadonlyArray<{ name: string; pattern: RegExp }> = [
    { name: 'Executive', pattern: /\b(?:chief\s+executive|ceo|executive\s+director|chief\s+staff\s+executive|president\s*(?:&|and)\s*ceo|^president$)\b/i },
    { name: 'Finance', pattern: /\b(?:cfo|finance|financial|accounting|accountant|controller|treasury|payroll|audit|tax|fp&a|bookkeeper)\b/i },
    { name: 'Legal', pattern: /\b(?:general\s+counsel|legal|attorney|lawyer|paralegal|compliance|regulatory|policy|government\s+affairs|advocacy)\b/i },
    { name: 'Human Resources', pattern: /\b(?:chro|human\s+resources|\bhr\b|people\s+ops|talent\s+acquisition|recruiting|recruiter|compensation|benefits)\b/i },
    { name: 'Information Technology', pattern: /\b(?:cio|ciso|information\s+technology|\bit\b|systems?\s+administrator|help\s*desk|network|cybersecurity|security\s+engineer|erp|crm\s+admin)\b/i },
    { name: 'Engineering', pattern: /\b(?:cto|software|engineer|developer|devops|sre|qa|quality\s+assurance|architect|data\s+engineer|platform)\b/i },
    { name: 'Product', pattern: /\b(?:cpo|product\s+manager|product\s+management|product\s+owner|program\s+manager|product\s+strategy)\b/i },
    { name: 'Design', pattern: /\b(?:design|designer|ux|ui|creative\s+director|graphic|brand\s+design)\b/i },
    { name: 'Marketing', pattern: /\b(?:cmo|marketing|communications|public\s+relations|\bpr\b|brand|content|social\s+media|demand\s+gen|events?|editorial)\b/i },
    { name: 'Sales', pattern: /\b(?:cro|sales|account\s+executive|business\s+development|sponsorship|partnerships|revenue)\b/i },
    { name: 'Customer Success', pattern: /\b(?:customer\s+success|member\s+services|membership|client\s+services|onboarding|support|implementation)\b/i },
    { name: 'Education & Training', pattern: /\b(?:education|training|learning|curriculum|certification|credentialing|instructor|continuing\s+education|lms)\b/i },
    { name: 'Operations', pattern: /\b(?:coo|operations|operating|facilities|supply\s+chain|logistics|office\s+manager|project\s+manager|chief\s+of\s+staff)\b/i },
];

const EXECUTIVE_SENIORITY_NAMES = new Set(['c-level', 'senior vice president', 'vice president']);

/**
 * Deterministic job-title classifier aligned with `metadata/prompts/templates/organization-job-posting-classification.template.md`
 * and `JobFunctionSeniorityInferProcessor`. Maps resolved names to active `JobFunctionID` and
 * `SeniorityLevelID` UUIDs from the provided taxonomy lookup.
 */
export function ClassifyJobPostingTitleDeterministic(
    posting: Pick<ObservedJobPostingInput, 'Title' | 'Department'>,
    taxonomy: JobClassificationTaxonomyLookup,
): JobPostingTitleClassification {
    const title = (posting.Title ?? '').trim();
    if (!title || title.length < 2) {
        const unknownId = taxonomy.SeniorityLevelsByLowerName.get('unknown') ?? null;
        return {
            JobFunctionName: null,
            JobFunctionID: null,
            SeniorityLevelName: 'Unknown',
            SeniorityLevelID: unknownId,
            IsExecutiveRole: false,
            IsTopExecutiveRole: false,
            ClassificationNotes: 'Abstained: empty or invalid title.',
        };
    }

    const combined = posting.Department ? `${title} ${posting.Department}` : title;

    const isTopExecutive =
        !TOP_EXECUTIVE_DISQUALIFIER_PATTERN.test(title) &&
        (TOP_EXECUTIVE_INCLUDE_PATTERN.test(title) || STANDALONE_PRESIDENT_PATTERN.test(title));

    let seniorityName: string | null = null;
    if (isTopExecutive) {
        seniorityName = 'C-Level';
    } else {
        for (const rule of SENIORITY_RULES) {
            if (rule.pattern.test(title)) {
                seniorityName = rule.name;
                break;
            }
        }
    }
    if (!seniorityName) {
        seniorityName = 'Individual Contributor';
    }

    let jobFunctionName: string | null = null;
    if (isTopExecutive) {
        jobFunctionName = 'Executive';
    } else {
        for (const rule of JOB_FUNCTION_RULES) {
            if (rule.pattern.test(title)) {
                jobFunctionName = rule.name;
                break;
            }
        }
        if (!jobFunctionName && posting.Department) {
            for (const rule of JOB_FUNCTION_RULES) {
                if (rule.pattern.test(combined)) {
                    jobFunctionName = rule.name;
                    break;
                }
            }
        }
    }

    const isExecutiveRole = isTopExecutive || EXECUTIVE_SENIORITY_NAMES.has(seniorityName.toLowerCase());
    const jobFunctionId = jobFunctionName ? (taxonomy.JobFunctionsByLowerName.get(jobFunctionName.toLowerCase()) ?? null) : null;
    const seniorityLevelId = taxonomy.SeniorityLevelsByLowerName.get(seniorityName.toLowerCase()) ?? null;

    return {
        JobFunctionName: jobFunctionName,
        JobFunctionID: jobFunctionId,
        SeniorityLevelName: seniorityName,
        SeniorityLevelID: seniorityLevelId,
        IsExecutiveRole: isExecutiveRole,
        IsTopExecutiveRole: isTopExecutive,
        ClassificationNotes: `Classified via BizApps Common taxonomy rules (Function=${jobFunctionName ?? 'Unmatched'}, Seniority=${seniorityName}, TopExec=${String(isTopExecutive)}).`,
    };
}

// -----------------------------------------------------------------------------
// Pure Reconciliation (Layer 3 + 2-Miss Close Guard + 180-Day Repost Linking)
// -----------------------------------------------------------------------------

function daysBetween(earlier: Date, later: Date): number {
    const msPerDay = 24 * 60 * 60 * 1000;
    return (later.getTime() - earlier.getTime()) / msPerDay;
}

/**
 * Pure deterministic reconciliation engine applying:
 * - Layer 3 per-posting member job board filtering
 * - Deduplication of observed postings against currently `Open` postings
 * - 180-day repost linking against previously `Closed` postings for the same `OrganizationID`
 * - 2-miss close guard when `eligibleForMissIncrement === true`
 */
export function ReconcileObservedPostings(params: {
    Organization: TargetOrganizationProfile;
    ObservedPostings: ReadonlyArray<ObservedJobPostingInput>;
    ExistingPagePostings: ReadonlyArray<ExistingPostingSnapshot>;
    RecentClosedOrgPostings: ReadonlyArray<ExistingPostingSnapshot>;
    EligibleForMissIncrement: boolean;
    ObservedAt: Date;
    RejectThreshold?: number;
    RepostWindowDays?: number;
}): PostingReconciliationPlan {
    const rejectThreshold = params.RejectThreshold ?? DEFAULT_MEMBER_BOARD_REJECT_THRESHOLD;
    const repostWindowDays = params.RepostWindowDays ?? REPOST_LINKING_WINDOW_DAYS;

    const openByKey = new Map<string, ExistingPostingSnapshot>();
    const openByUrl = new Map<string, ExistingPostingSnapshot>();
    const openByFingerprint = new Map<string, ExistingPostingSnapshot>();
    const allOpen: ExistingPostingSnapshot[] = [];

    for (const existing of params.ExistingPagePostings) {
        if (existing.Status !== 'Open') {
            continue;
        }
        allOpen.push(existing);
        if (existing.ExternalPostingKey) {
            openByKey.set(existing.ExternalPostingKey.trim().toLowerCase(), existing);
        }
        openByUrl.set(existing.CanonicalURL.trim().toLowerCase(), existing);
        if (!openByFingerprint.has(existing.SignalFingerprint)) {
            openByFingerprint.set(existing.SignalFingerprint, existing);
        }
    }

    // Index eligible closed postings (within 180 days) by ExternalPostingKey & SignalFingerprint, newest first.
    const eligibleClosed = params.RecentClosedOrgPostings
        .filter((p) => {
            if (p.Status !== 'Closed') {
                return false;
            }
            const refDate = p.ClosedAt ?? p.LastSeenAt;
            const ageDays = daysBetween(refDate, params.ObservedAt);
            return ageDays >= 0 && ageDays <= repostWindowDays;
        })
        .sort((a, b) => (b.ClosedAt ?? b.LastSeenAt).getTime() - (a.ClosedAt ?? a.LastSeenAt).getTime());

    const closedByKey = new Map<string, ExistingPostingSnapshot>();
    const closedByFingerprint = new Map<string, ExistingPostingSnapshot>();
    for (const closed of eligibleClosed) {
        if (closed.ExternalPostingKey) {
            const k = closed.ExternalPostingKey.trim().toLowerCase();
            if (!closedByKey.has(k)) {
                closedByKey.set(k, closed);
            }
        }
        if (!closedByFingerprint.has(closed.SignalFingerprint)) {
            closedByFingerprint.set(closed.SignalFingerprint, closed);
        }
    }

    const plan: PostingReconciliationPlan = {
        ToOpen: [],
        ToUpdateOpen: [],
        ToIncrementMiss: [],
        RejectedMemberBoard: [],
    };

    const matchedOpenIds = new Set<string>();
    const seenObservedKeys = new Set<string>();

    for (const input of params.ObservedPostings) {
        const canonicalUrlLower = input.CanonicalURL.trim().toLowerCase();
        const extKeyLower = input.ExternalPostingKey?.trim().toLowerCase() ?? null;
        const dedupKey = extKeyLower ? `key:${extKeyLower}` : `url:${canonicalUrlLower}`;
        if (seenObservedKeys.has(dedupKey)) {
            continue;
        }
        seenObservedKeys.add(dedupKey);

        const normalizedTitle = NormalizeJobTitle(input.Title);
        const contentHash = ComputeJobPostingContentHash(input);
        const signalFingerprint = ComputeJobPostingSignalFingerprint(params.Organization.ID, input);
        const assessment = EvaluatePostingMemberJobBoardRisk(input, params.Organization, rejectThreshold);

        if (assessment.ShouldReject) {
            plan.RejectedMemberBoard.push({
                Input: input,
                NormalizedTitle: normalizedTitle,
                ContentHash: contentHash,
                SignalFingerprint: signalFingerprint,
                MemberBoardAssessment: assessment,
            });
            continue;
        }

        let matchedOpen =
            (extKeyLower ? openByKey.get(extKeyLower) : undefined) ??
            openByUrl.get(canonicalUrlLower);

        if (!matchedOpen) {
            const fpCandidate = openByFingerprint.get(signalFingerprint);
            // Do not merge two distinct requisitions that carry different non-null ExternalPostingKeys.
            const hasConflictingExternalKeys =
                Boolean(extKeyLower) &&
                Boolean(fpCandidate?.ExternalPostingKey) &&
                fpCandidate!.ExternalPostingKey!.trim().toLowerCase() !== extKeyLower;
            if (fpCandidate && !hasConflictingExternalKeys) {
                matchedOpen = fpCandidate;
            }
        }

        if (matchedOpen) {
            matchedOpenIds.add(NormalizeUUID(matchedOpen.ID));
            plan.ToUpdateOpen.push({
                ExistingID: matchedOpen.ID,
                Input: input,
                NormalizedTitle: normalizedTitle,
                ContentHash: contentHash,
                SignalFingerprint: signalFingerprint,
                ContentChanged: matchedOpen.ContentHash !== contentHash,
                MemberBoardAssessment: assessment,
            });
            continue;
        }

        const priorClosed =
            (extKeyLower ? closedByKey.get(extKeyLower) : undefined) ??
            closedByFingerprint.get(signalFingerprint) ??
            null;

        plan.ToOpen.push({
            Input: input,
            NormalizedTitle: normalizedTitle,
            ContentHash: contentHash,
            SignalFingerprint: signalFingerprint,
            RepostOfJobPostingID: priorClosed ? priorClosed.ID : null,
            RepostCount: priorClosed ? priorClosed.RepostCount + 1 : 0,
            MemberBoardAssessment: assessment,
        });
    }

    if (params.EligibleForMissIncrement) {
        for (const existing of allOpen) {
            if (matchedOpenIds.has(NormalizeUUID(existing.ID))) {
                continue;
            }
            const nextMissCount = existing.ConsecutiveMissCount + 1;
            plan.ToIncrementMiss.push({
                ExistingID: existing.ID,
                NextMissCount: nextMissCount,
                ShouldClose: nextMissCount >= CONSECUTIVE_MISSES_TO_CLOSE,
            });
        }
    }

    return plan;
}

// -----------------------------------------------------------------------------
// Database-Backed OrganizationJobCrawlerService
// -----------------------------------------------------------------------------

interface TaxonomyRow {
    ID: string;
    Name: string;
}

interface OrganizationLookupRow {
    ID: string;
    Name: string;
    LegalName: string | null;
    Website: string | null;
}

interface ExistingPostingRow {
    ID: string;
    OrganizationID: string;
    OrganizationJobsPageID: string;
    ExternalPostingKey: string | null;
    CanonicalURL: string;
    NormalizedTitle: string;
    ContentHash: string;
    SignalFingerprint: string;
    Status: 'Open' | 'Closed' | 'RejectedMemberBoard' | 'Archived';
    LastSeenAt: string | Date;
    ClosedAt: string | Date | null;
    ConsecutiveMissCount: number;
    RepostCount: number;
}

interface JobsPageRow {
    ID: string;
    OrganizationID: string;
    Priority: number;
    SeedURL: string;
    ResolvedCareersURL: string | null;
    ExternalATSURL: string | null;
    CrawlStatus: string;
    IsActive: boolean;
}

function toDate(value: string | Date | null | undefined, fallback: Date): Date {
    if (!value) {
        return fallback;
    }
    const d = value instanceof Date ? value : new Date(value);
    return Number.isNaN(d.getTime()) ? fallback : d;
}

/**
 * Orchestrates crawling of prioritized `OrganizationJobsPage` records, persisting
 * `OrganizationJobCrawlRun` audit records and reconciled `OrganizationJobPosting` rows.
 */
export class OrganizationJobCrawlerService {
    private readonly provider: OrganizationJobCrawlerProvider;
    private readonly contextUser: UserInfo;
    private readonly fetcher: JobsPageFetcher;
    private readonly titleClassifier: JobPostingTitleClassifier;
    private readonly rejectThreshold: number;
    private readonly persistRejected: boolean;
    private readonly recrawlIntervalHours: number;
    private readonly nowFn: () => Date;

    public constructor(config: OrganizationJobCrawlerConfig) {
        this.provider = config.Provider;
        this.contextUser = config.ContextUser;
        this.fetcher = config.Fetcher;
        this.titleClassifier = config.TitleClassifier ?? (async (p, tax) => ClassifyJobPostingTitleDeterministic(p, tax));
        this.rejectThreshold = config.MemberBoardRejectThreshold ?? DEFAULT_MEMBER_BOARD_REJECT_THRESHOLD;
        this.persistRejected = config.PersistRejectedMemberBoardPostings ?? false;
        this.recrawlIntervalHours = config.DefaultRecrawlIntervalHours ?? 24;
        this.nowFn = config.Now ?? (() => new Date());
    }

    /**
     * Loads due active `OrganizationJobsPage` records ordered by `Priority ASC, NextCrawlAfter ASC`
     * and crawls up to `maxPages` pages under a single correlated `BatchID`.
     */
    public async CrawlDuePages(maxPages: number = 25, batchID: string = randomUUID()): Promise<CrawlPageOutcome[]> {
        const now = this.nowFn();
        const safeNowIso = EscapeSQLString(now.toISOString());
        const rv = RunView.FromMetadataProvider(this.provider);
        const pageRes = await rv.RunView<JobsPageRow>(
            {
                EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobsPage,
                Fields: ['ID', 'OrganizationID', 'Priority', 'SeedURL', 'ResolvedCareersURL', 'ExternalATSURL', 'CrawlStatus', 'IsActive'],
                ExtraFilter:
                    `IsActive = 1 AND CrawlStatus IN ('Pending', 'Active', 'Failing') ` +
                    `AND (NextCrawlAfter IS NULL OR NextCrawlAfter <= '${safeNowIso}')`,
                OrderBy: 'Priority ASC, NextCrawlAfter ASC',
                MaxRows: Math.max(1, maxPages),
                CacheLocal: false,
                ResultType: 'simple',
            },
            this.contextUser,
        );

        if (!pageRes.Success) {
            throw new Error(`CrawlDuePages failed to load pages: ${pageRes.ErrorMessage}`);
        }

        const outcomes: CrawlPageOutcome[] = [];
        for (const page of pageRes.Results) {
            try {
                outcomes.push(await this.CrawlPage(page.ID, batchID));
            } catch (err) {
                const message = err instanceof Error ? err.message : String(err);
                LogError(`CrawlDuePages page ${page.ID} failed: ${message}`);
                outcomes.push({
                    CrawlRunID: '',
                    BatchID: batchID,
                    OrganizationID: page.OrganizationID,
                    OrganizationJobsPageID: page.ID,
                    Status: 'Failed',
                    EligibleForMissIncrement: false,
                    PagesFetched: 0,
                    RobotsBlockedCount: 0,
                    ExternalHopsUsed: 0,
                    PostingsObserved: 0,
                    PostingsOpened: 0,
                    PostingsReposted: 0,
                    PostingsClosed: 0,
                    MemberBoardFilteredCount: 0,
                    ErrorSummary: message.slice(0, 2000),
                });
            }
        }
        return outcomes;
    }

    /**
     * Crawls a single `OrganizationJobsPage` end-to-end:
     * Layer 1 URL check -> fetch -> Layer 2 page quarantine check -> Layer 3 + 2-miss + 180-day repost reconciliation.
     */
    public async CrawlPage(organizationJobsPageID: string, batchID: string = randomUUID()): Promise<CrawlPageOutcome> {
        if (!IsValidUUID(organizationJobsPageID)) {
            throw new Error(`Invalid OrganizationJobsPageID: '${organizationJobsPageID}'.`);
        }

        const now = this.nowFn();
        const pageEntity = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobsPageEntity>(
            ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobsPage,
            this.contextUser,
        );
        if (!(await pageEntity.Load(organizationJobsPageID))) {
            throw new Error(`OrganizationJobsPage '${organizationJobsPageID}' not found.`);
        }

        const { org, taxonomy, existingPagePostings, recentClosedOrgPostings } = await this.loadCrawlContext(
            pageEntity.OrganizationID,
            pageEntity.ID,
            now,
        );

        const runEntity = await this.createCrawlRun(batchID, pageEntity.OrganizationID, pageEntity.ID, now);

        try {
            // Layer 1: URL & vendor classification
            const targetUrl = pageEntity.ExternalATSURL ?? pageEntity.ResolvedCareersURL ?? pageEntity.SeedURL;
            const urlAssessment = EvaluateURLMemberJobBoardRisk(targetUrl, org);
            if (urlAssessment.IsMemberJobBoard) {
                return await this.quarantinePage(pageEntity, runEntity, urlAssessment.Reason, now, 0);
            }

            const fetchResult = await this.fetcher(
                {
                    ID: pageEntity.ID,
                    OrganizationID: pageEntity.OrganizationID,
                    SeedURL: pageEntity.SeedURL,
                    ResolvedCareersURL: pageEntity.ResolvedCareersURL,
                    ExternalATSURL: pageEntity.ExternalATSURL,
                },
                org,
            );

            pageEntity.LastCrawledAt = now;
            pageEntity.RobotsPolicyStatus = fetchResult.RobotsPolicyStatus;
            pageEntity.RobotsLastCheckedAt = now;
            if (fetchResult.CrawlDelayMs !== undefined) {
                pageEntity.CrawlDelayMs = fetchResult.CrawlDelayMs;
            }
            if (fetchResult.ResolvedURL) {
                pageEntity.ResolvedCareersURL = fetchResult.ResolvedURL;
            }
            if (fetchResult.ExternalATSURL) {
                pageEntity.ExternalATSURL = fetchResult.ExternalATSURL;
            }

            const finalUrl = fetchResult.ExternalATSURL ?? fetchResult.ResolvedURL ?? targetUrl;
            const postFetchUrlCheck = EvaluateURLMemberJobBoardRisk(finalUrl, org);
            if (postFetchUrlCheck.ATSVendor) {
                pageEntity.ATSVendor = postFetchUrlCheck.ATSVendor;
            }
            if (postFetchUrlCheck.IsMemberJobBoard) {
                return await this.quarantinePage(pageEntity, runEntity, postFetchUrlCheck.Reason, now, fetchResult.PagesFetched ?? 1);
            }

            // RFC 9309 robots.txt disallow guard
            if (fetchResult.RobotsPolicyStatus === 'Disallowed') {
                pageEntity.CrawlStatus = 'RobotsBlocked';
                pageEntity.LastError = fetchResult.ErrorMessage ?? 'Blocked by robots.txt policy.';
                pageEntity.NextCrawlAfter = new Date(now.getTime() + 7 * 24 * 60 * 60 * 1000);
                await this.saveOrThrow(pageEntity, 'OrganizationJobsPage');
                return await this.finalizeCrawlRun(runEntity, {
                    Status: 'RobotsBlocked',
                    EligibleForMissIncrement: false,
                    PagesFetched: fetchResult.PagesFetched ?? 0,
                    RobotsBlockedCount: Math.max(1, fetchResult.RobotsBlockedCount ?? 1),
                    ExternalHopsUsed: fetchResult.ExternalHopsUsed ?? 0,
                    PostingsObserved: 0,
                    PostingsOpened: 0,
                    PostingsReposted: 0,
                    PostingsClosed: 0,
                    MemberBoardFilteredCount: 0,
                    ErrorSummary: pageEntity.LastError,
                    CompletedAt: now,
                });
            }

            if (!fetchResult.Success) {
                pageEntity.ConsecutiveFailureCount = (pageEntity.ConsecutiveFailureCount ?? 0) + 1;
                pageEntity.CrawlStatus = 'Failing';
                pageEntity.LastError = fetchResult.ErrorMessage ?? 'Crawl fetch failed.';
                pageEntity.NextCrawlAfter = this.computeNextCrawl(now, pageEntity.ConsecutiveFailureCount);
                await this.saveOrThrow(pageEntity, 'OrganizationJobsPage');
                return await this.finalizeCrawlRun(runEntity, {
                    Status: 'Failed',
                    EligibleForMissIncrement: false,
                    PagesFetched: fetchResult.PagesFetched ?? 0,
                    RobotsBlockedCount: fetchResult.RobotsBlockedCount ?? 0,
                    ExternalHopsUsed: fetchResult.ExternalHopsUsed ?? 0,
                    PostingsObserved: 0,
                    PostingsOpened: 0,
                    PostingsReposted: 0,
                    PostingsClosed: 0,
                    MemberBoardFilteredCount: 0,
                    ErrorSummary: pageEntity.LastError,
                    CompletedAt: now,
                });
            }

            // Layer 2: Page-level multi-employer member job board check
            const layer2 = EvaluatePageMemberJobBoardRisk(fetchResult.PageTextSample, fetchResult.Postings, org);
            if (layer2.IsMemberJobBoard) {
                return await this.quarantinePage(pageEntity, runEntity, layer2.Reason, now, fetchResult.PagesFetched ?? 1);
            }

            const hadRobotsBlocks = (fetchResult.RobotsBlockedCount ?? 0) > 0;
            const isPartialRun = Boolean(fetchResult.IsPartial) || hadRobotsBlocks;
            const eligibleForMissIncrement = !isPartialRun && fetchResult.RobotsPolicyStatus === 'Allowed';
            const plan = ReconcileObservedPostings({
                Organization: org,
                ObservedPostings: fetchResult.Postings,
                ExistingPagePostings: existingPagePostings,
                RecentClosedOrgPostings: recentClosedOrgPostings,
                EligibleForMissIncrement: eligibleForMissIncrement,
                ObservedAt: now,
                RejectThreshold: this.rejectThreshold,
            });

            const counts = await this.applyReconciliationPlan(pageEntity, plan, taxonomy, now);

            pageEntity.PageClassification = postFetchUrlCheck.Classification;
            pageEntity.CrawlStatus = 'Active';
            pageEntity.ConsecutiveFailureCount = 0;
            pageEntity.LastSuccessfulCrawlAt = now;
            pageEntity.LastError = isPartialRun
                ? (fetchResult.ErrorMessage ?? (hadRobotsBlocks ? 'Partial crawl: one or more sub-pages blocked by robots.txt' : 'Partial crawl'))
                : null;
            pageEntity.NextCrawlAfter = this.computeNextCrawl(now, 0);
            await this.saveOrThrow(pageEntity, 'OrganizationJobsPage');

            return await this.finalizeCrawlRun(runEntity, {
                Status: isPartialRun ? 'Partial' : 'Completed',
                EligibleForMissIncrement: eligibleForMissIncrement,
                PagesFetched: fetchResult.PagesFetched ?? 1,
                RobotsBlockedCount: fetchResult.RobotsBlockedCount ?? 0,
                ExternalHopsUsed: fetchResult.ExternalHopsUsed ?? 0,
                PostingsObserved: plan.ToOpen.length + plan.ToUpdateOpen.length,
                PostingsOpened: counts.opened,
                PostingsReposted: counts.reposted,
                PostingsClosed: counts.closed,
                MemberBoardFilteredCount: plan.RejectedMemberBoard.length,
                ErrorSummary: isPartialRun ? pageEntity.LastError : null,
                CompletedAt: now,
            });
        } catch (err) {
            const message = err instanceof Error ? err.message : String(err);
            LogError(`OrganizationJobCrawlerService.CrawlPage failed: ${message}`);
            pageEntity.LastCrawledAt = now;
            pageEntity.ConsecutiveFailureCount = (pageEntity.ConsecutiveFailureCount ?? 0) + 1;
            pageEntity.CrawlStatus = 'Failing';
            pageEntity.LastError = message.slice(0, 1000);
            pageEntity.NextCrawlAfter = this.computeNextCrawl(now, pageEntity.ConsecutiveFailureCount);
            if (!(await pageEntity.Save())) {
                LogError(
                    `OrganizationJobCrawlerService failed to persist failure state on page ${pageEntity.ID}: ${pageEntity.LatestResult?.CompleteMessage ?? 'unknown error'}`,
                );
            }
            return await this.finalizeCrawlRun(runEntity, {
                Status: 'Failed',
                EligibleForMissIncrement: false,
                PagesFetched: 0,
                RobotsBlockedCount: 0,
                ExternalHopsUsed: 0,
                PostingsObserved: 0,
                PostingsOpened: 0,
                PostingsReposted: 0,
                PostingsClosed: 0,
                MemberBoardFilteredCount: 0,
                ErrorSummary: message.slice(0, 2000),
                CompletedAt: now,
            });
        }
    }

    private async loadCrawlContext(
        organizationID: string,
        pageID: string,
        now: Date,
    ): Promise<{
        org: TargetOrganizationProfile;
        taxonomy: JobClassificationTaxonomyLookup;
        existingPagePostings: ExistingPostingSnapshot[];
        recentClosedOrgPostings: ExistingPostingSnapshot[];
    }> {
        const safeOrgId = EscapeSQLString(organizationID);
        const safePageId = EscapeSQLString(pageID);
        const repostCutoff = new Date(now.getTime() - REPOST_LINKING_WINDOW_DAYS * 24 * 60 * 60 * 1000);
        const safeCutoffIso = EscapeSQLString(repostCutoff.toISOString());

        const rv = RunView.FromMetadataProvider(this.provider);
        const [orgRes, jfRes, slRes, pagePostingsRes, closedPostingsRes] = await rv.RunViews(
            [
                {
                    EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.Organization,
                    Fields: ['ID', 'Name', 'LegalName', 'Website'],
                    ExtraFilter: `ID = '${safeOrgId}'`,
                    MaxRows: 1,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.JobFunction,
                    Fields: ['ID', 'Name'],
                    ExtraFilter: `Status = 'Active'`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.SeniorityLevel,
                    Fields: ['ID', 'Name'],
                    ExtraFilter: `Status = 'Active'`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                    Fields: [
                        'ID',
                        'OrganizationID',
                        'OrganizationJobsPageID',
                        'ExternalPostingKey',
                        'CanonicalURL',
                        'NormalizedTitle',
                        'ContentHash',
                        'SignalFingerprint',
                        'Status',
                        'LastSeenAt',
                        'ClosedAt',
                        'ConsecutiveMissCount',
                        'RepostCount',
                    ],
                    ExtraFilter: `OrganizationJobsPageID = '${safePageId}' AND Status = 'Open'`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
                {
                    EntityName: ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                    Fields: [
                        'ID',
                        'OrganizationID',
                        'OrganizationJobsPageID',
                        'ExternalPostingKey',
                        'CanonicalURL',
                        'NormalizedTitle',
                        'ContentHash',
                        'SignalFingerprint',
                        'Status',
                        'LastSeenAt',
                        'ClosedAt',
                        'ConsecutiveMissCount',
                        'RepostCount',
                    ],
                    ExtraFilter: `OrganizationID = '${safeOrgId}' AND Status = 'Closed' AND ClosedAt >= '${safeCutoffIso}'`,
                    CacheLocal: false,
                    ResultType: 'simple',
                },
            ],
            this.contextUser,
        );

        const orgRow = (orgRes.Results as OrganizationLookupRow[])[0];
        if (!orgRes.Success || !orgRow) {
            throw new Error(`Organization '${organizationID}' could not be loaded for job crawl: ${orgRes.ErrorMessage ?? 'not found'}`);
        }
        if (!jfRes.Success) {
            throw new Error(`Failed to load active Job Functions for job crawl: ${jfRes.ErrorMessage ?? 'unknown error'}`);
        }
        if (!slRes.Success) {
            throw new Error(`Failed to load active Seniority Levels for job crawl: ${slRes.ErrorMessage ?? 'unknown error'}`);
        }
        if (!pagePostingsRes.Success) {
            throw new Error(`Failed to load existing open postings for page '${pageID}': ${pagePostingsRes.ErrorMessage ?? 'unknown error'}`);
        }
        if (!closedPostingsRes.Success) {
            throw new Error(`Failed to load recent closed postings for organization '${organizationID}': ${closedPostingsRes.ErrorMessage ?? 'unknown error'}`);
        }

        const jfMap = new Map<string, string>();
        for (const row of jfRes.Results as TaxonomyRow[]) {
            jfMap.set(row.Name.trim().toLowerCase(), row.ID);
        }
        const slMap = new Map<string, string>();
        for (const row of slRes.Results as TaxonomyRow[]) {
            slMap.set(row.Name.trim().toLowerCase(), row.ID);
        }

        const mapSnapshot = (r: ExistingPostingRow): ExistingPostingSnapshot => ({
            ID: r.ID,
            OrganizationID: r.OrganizationID,
            OrganizationJobsPageID: r.OrganizationJobsPageID,
            ExternalPostingKey: r.ExternalPostingKey,
            CanonicalURL: r.CanonicalURL,
            NormalizedTitle: r.NormalizedTitle,
            ContentHash: r.ContentHash,
            SignalFingerprint: r.SignalFingerprint,
            Status: r.Status,
            LastSeenAt: toDate(r.LastSeenAt, now),
            ClosedAt: r.ClosedAt ? toDate(r.ClosedAt, now) : null,
            ConsecutiveMissCount: r.ConsecutiveMissCount ?? 0,
            RepostCount: r.RepostCount ?? 0,
        });

        return {
            org: { ID: orgRow.ID, Name: orgRow.Name, LegalName: orgRow.LegalName, Website: orgRow.Website },
            taxonomy: { JobFunctionsByLowerName: jfMap, SeniorityLevelsByLowerName: slMap },
            existingPagePostings: (pagePostingsRes.Results as ExistingPostingRow[]).map(mapSnapshot),
            recentClosedOrgPostings: (closedPostingsRes.Results as ExistingPostingRow[]).map(mapSnapshot),
        };
    }

    private async applyReconciliationPlan(
        pageEntity: mjBizAppsCommonOrganizationJobsPageEntity,
        plan: PostingReconciliationPlan,
        taxonomy: JobClassificationTaxonomyLookup,
        now: Date,
    ): Promise<{ opened: number; reposted: number; closed: number }> {
        let opened = 0;
        let reposted = 0;
        let closed = 0;

        for (const item of plan.ToOpen) {
            const classification = await this.titleClassifier(item.Input, taxonomy);
            const posting = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                this.contextUser,
            );
            posting.NewRecord();
            this.populatePostingFields(posting, pageEntity, item.Input, item.NormalizedTitle, item.ContentHash, item.SignalFingerprint, classification, item.MemberBoardAssessment);
            posting.Status = 'Open';
            posting.FirstSeenAt = now;
            posting.LastSeenAt = now;
            posting.ConsecutiveMissCount = 0;
            if (item.RepostOfJobPostingID && !UUIDsEqual(item.RepostOfJobPostingID, posting.ID)) {
                posting.RepostOfJobPostingID = item.RepostOfJobPostingID;
                posting.RepostCount = item.RepostCount;
                reposted += 1;
            } else {
                posting.RepostOfJobPostingID = null;
                posting.RepostCount = 0;
            }
            await this.saveOrThrow(posting, 'OrganizationJobPosting');
            opened += 1;
        }

        for (const item of plan.ToUpdateOpen) {
            const posting = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                this.contextUser,
            );
            if (!(await posting.Load(item.ExistingID))) {
                continue;
            }
            posting.LastSeenAt = now;
            posting.ConsecutiveMissCount = 0;
            if (item.ContentChanged) {
                const classification = await this.titleClassifier(item.Input, taxonomy);
                this.populatePostingFields(posting, pageEntity, item.Input, item.NormalizedTitle, item.ContentHash, item.SignalFingerprint, classification, item.MemberBoardAssessment);
            }
            await this.saveOrThrow(posting, 'OrganizationJobPosting');
        }

        for (const miss of plan.ToIncrementMiss) {
            const posting = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                this.contextUser,
            );
            if (!(await posting.Load(miss.ExistingID))) {
                continue;
            }
            posting.ConsecutiveMissCount = miss.NextMissCount;
            if (miss.ShouldClose) {
                posting.Status = 'Closed';
                posting.ClosedAt = now;
                posting.CloseReason = 'TwoConsecutiveMisses';
                closed += 1;
            }
            await this.saveOrThrow(posting, 'OrganizationJobPosting');
        }

        if (this.persistRejected) {
            for (const rej of plan.RejectedMemberBoard) {
                const classification = await this.titleClassifier(rej.Input, taxonomy);
                const posting = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobPostingEntity>(
                    ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobPosting,
                    this.contextUser,
                );
                posting.NewRecord();
                this.populatePostingFields(posting, pageEntity, rej.Input, rej.NormalizedTitle, rej.ContentHash, rej.SignalFingerprint, classification, rej.MemberBoardAssessment);
                posting.Status = 'RejectedMemberBoard';
                posting.CloseReason = 'MemberBoardRejected';
                posting.ClosedAt = now;
                posting.FirstSeenAt = now;
                posting.LastSeenAt = now;
                await this.saveOrThrow(posting, 'OrganizationJobPosting');
            }
        }

        return { opened, reposted, closed };
    }

    private populatePostingFields(
        posting: mjBizAppsCommonOrganizationJobPostingEntity,
        pageEntity: mjBizAppsCommonOrganizationJobsPageEntity,
        input: ObservedJobPostingInput,
        normalizedTitle: string,
        contentHash: string,
        signalFingerprint: string,
        classification: JobPostingTitleClassification,
        memberBoard: PostingMemberBoardAssessment,
    ): void {
        posting.OrganizationID = pageEntity.OrganizationID;
        posting.OrganizationJobsPageID = pageEntity.ID;
        posting.ExternalPostingKey = input.ExternalPostingKey?.slice(0, 255) ?? null;
        posting.CanonicalURL = input.CanonicalURL.slice(0, 1000);
        posting.Title = input.Title.slice(0, 300);
        posting.NormalizedTitle = normalizedTitle.slice(0, 300);
        posting.Department = input.Department?.slice(0, 150) ?? null;
        posting.JobFunctionID = classification.JobFunctionID ?? null;
        posting.SeniorityLevelID = classification.SeniorityLevelID ?? null;
        posting.IsExecutiveRole = classification.IsExecutiveRole;
        posting.IsTopExecutiveRole = classification.IsTopExecutiveRole;
        posting.LocationText = input.LocationText?.slice(0, 250) ?? null;
        posting.WorkMode = input.WorkMode ?? 'Unknown';
        posting.EmploymentType = input.EmploymentType?.slice(0, 30) ?? null;
        posting.SalaryMin = input.SalaryMin ?? null;
        posting.SalaryMax = input.SalaryMax ?? null;
        posting.SalaryCurrency = input.SalaryCurrency?.slice(0, 10) ?? null;
        posting.DescriptionExcerpt = input.DescriptionExcerpt?.slice(0, 2000) ?? null;
        posting.ContentHash = contentHash;
        posting.SignalFingerprint = signalFingerprint;
        posting.IsMemberJobBoardSuspect = memberBoard.IsSuspect;
        posting.MemberJobBoardConfidence = memberBoard.Confidence;
        posting.EmployerNameExtracted = input.EmployerNameExtracted?.slice(0, 250) ?? null;
        const notes = [classification.ClassificationNotes, memberBoard.IsSuspect ? memberBoard.Reason : null]
            .filter((s): s is string => Boolean(s))
            .join(' | ');
        posting.ClassificationNotes = notes ? notes.slice(0, 500) : null;
        posting.RawMetadataJSON = input.RawMetadata ? JSON.stringify(input.RawMetadata) : null;
    }

    private async createCrawlRun(
        batchID: string,
        organizationID: string,
        pageID: string,
        startedAt: Date,
    ): Promise<mjBizAppsCommonOrganizationJobCrawlRunEntity> {
        const run = await this.provider.GetEntityObject<mjBizAppsCommonOrganizationJobCrawlRunEntity>(
            ORGANIZATION_JOB_CRAWLER_ENTITIES.OrganizationJobCrawlRun,
            this.contextUser,
        );
        run.NewRecord();
        run.BatchID = batchID;
        run.OrganizationID = organizationID;
        run.OrganizationJobsPageID = pageID;
        run.StartedAt = startedAt;
        run.Status = 'Running';
        await this.saveOrThrow(run, 'OrganizationJobCrawlRun');
        return run;
    }

    private async quarantinePage(
        pageEntity: mjBizAppsCommonOrganizationJobsPageEntity,
        runEntity: mjBizAppsCommonOrganizationJobCrawlRunEntity,
        reason: string,
        now: Date,
        pagesFetched: number,
    ): Promise<CrawlPageOutcome> {
        pageEntity.PageClassification = 'MemberJobBoard';
        pageEntity.CrawlStatus = 'QuarantinedMemberBoard';
        pageEntity.LastCrawledAt = now;
        pageEntity.LastError = reason.slice(0, 1000);
        await this.saveOrThrow(pageEntity, 'OrganizationJobsPage');

        return await this.finalizeCrawlRun(runEntity, {
            Status: 'QuarantinedMemberBoard',
            EligibleForMissIncrement: false,
            PagesFetched: pagesFetched,
            RobotsBlockedCount: 0,
            ExternalHopsUsed: 0,
            PostingsObserved: 0,
            PostingsOpened: 0,
            PostingsReposted: 0,
            PostingsClosed: 0,
            MemberBoardFilteredCount: 0,
            ErrorSummary: reason.slice(0, 2000),
            CompletedAt: now,
        });
    }

    private async finalizeCrawlRun(
        runEntity: mjBizAppsCommonOrganizationJobCrawlRunEntity,
        summary: {
            Status: 'Completed' | 'Partial' | 'RobotsBlocked' | 'QuarantinedMemberBoard' | 'Failed';
            EligibleForMissIncrement: boolean;
            PagesFetched: number;
            RobotsBlockedCount: number;
            ExternalHopsUsed: number;
            PostingsObserved: number;
            PostingsOpened: number;
            PostingsReposted: number;
            PostingsClosed: number;
            MemberBoardFilteredCount: number;
            ErrorSummary: string | null;
            CompletedAt: Date;
        },
    ): Promise<CrawlPageOutcome> {
        runEntity.Status = summary.Status;
        runEntity.CompletedAt = summary.CompletedAt;
        runEntity.EligibleForMissIncrement = summary.EligibleForMissIncrement;
        runEntity.PagesFetched = summary.PagesFetched;
        runEntity.RobotsBlockedCount = summary.RobotsBlockedCount;
        runEntity.ExternalHopsUsed = summary.ExternalHopsUsed;
        runEntity.PostingsObserved = summary.PostingsObserved;
        runEntity.PostingsOpened = summary.PostingsOpened;
        runEntity.PostingsReposted = summary.PostingsReposted;
        runEntity.PostingsClosed = summary.PostingsClosed;
        runEntity.MemberBoardFilteredCount = summary.MemberBoardFilteredCount;
        runEntity.ErrorSummary = summary.ErrorSummary;
        await this.saveOrThrow(runEntity, 'OrganizationJobCrawlRun');

        return {
            CrawlRunID: runEntity.ID,
            BatchID: runEntity.BatchID,
            OrganizationID: runEntity.OrganizationID,
            OrganizationJobsPageID: runEntity.OrganizationJobsPageID,
            Status: summary.Status,
            EligibleForMissIncrement: summary.EligibleForMissIncrement,
            PagesFetched: summary.PagesFetched,
            RobotsBlockedCount: summary.RobotsBlockedCount,
            ExternalHopsUsed: summary.ExternalHopsUsed,
            PostingsObserved: summary.PostingsObserved,
            PostingsOpened: summary.PostingsOpened,
            PostingsReposted: summary.PostingsReposted,
            PostingsClosed: summary.PostingsClosed,
            MemberBoardFilteredCount: summary.MemberBoardFilteredCount,
            ErrorSummary: summary.ErrorSummary,
        };
    }

    private computeNextCrawl(now: Date, consecutiveFailures: number): Date {
        const backoffMultiplier = Math.min(7, Math.pow(2, Math.max(0, consecutiveFailures)));
        const hours = this.recrawlIntervalHours * backoffMultiplier;
        return new Date(now.getTime() + hours * 60 * 60 * 1000);
    }

    private async saveOrThrow(
        entity:
            | mjBizAppsCommonOrganizationJobsPageEntity
            | mjBizAppsCommonOrganizationJobPostingEntity
            | mjBizAppsCommonOrganizationJobCrawlRunEntity,
        label: string,
    ): Promise<void> {
        const ok = await entity.Save();
        if (!ok) {
            throw new Error(`Failed to save ${label}: ${entity.LatestResult?.CompleteMessage ?? 'unknown save error'}`);
        }
    }
}

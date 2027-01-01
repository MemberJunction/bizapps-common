-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202701010930__v7.2.x__External_Identities_Hiring_Signals_And_Position_Changes.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

-- None required: UUID defaults use the built-in gen_random_uuid() (PostgreSQL 13+).
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

/* ============================================================================= */
/* Migration: V202701010930__v7.2.x__External_Identities_Hiring_Signals_And_Position_Changes.sql */
/* Description: Add External Identity registry (ExternalIdentityType, ExternalIdentity), */
/*              Association / Organization Job Posting Crawler tables */
/*              (OrganizationJobsPage, OrganizationJobPosting, OrganizationJobCrawlRun), */
/*              and Position Change Alert tables (PositionChangeEventType, */
/*              PositionChangeMatchMethod, PersonPositionChangeEvent) in __mj_BizAppsCommon. */
/* Notes: */
/*   - __mj_CreatedAt and __mj_UpdatedAt are omitted from hand-written DDL; MJ CodeGen */
/*     owns and adds system audit columns automatically. */
/*   - Foreign-key indexes (IDX_AUTO_MJ_FKEY_*) are added automatically by MJ CodeGen. */
/*   - Lookup seed rows ship declaratively under metadata/ (external-identity-types, */
/*     position-change-event-types, position-change-match-methods). */
/* ============================================================================= */
/* ------------------------------------------------------------------------------ */
/* 1. ExternalIdentityType */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."ExternalIdentityType" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "Name" VARCHAR(100) NOT NULL,
  "Code" VARCHAR(50) NOT NULL,
  "Description" VARCHAR(500) NULL,
  "DriverClass" VARCHAR(200) NULL,
  "BaseURL" VARCHAR(500) NULL,
  "IconClass" VARCHAR(100) NULL,
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT "PK_ExternalIdentityType" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ExternalIdentityType_Name" UNIQUE NULLS NOT DISTINCT (
    "Name"
  ),
  CONSTRAINT "UQ_ExternalIdentityType_Code" UNIQUE NULLS NOT DISTINCT (
    "Code"
  )
);

COMMENT ON TABLE __mj_bizappscommon."ExternalIdentityType" IS 'Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."ID" IS 'Unique identifier for the external identity provider type.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."Name" IS 'Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."Code" IS 'Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."Description" IS 'Optional description of the external identity system and how identifiers are resolved.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."DriverClass" IS 'Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."BaseURL" IS 'Base web URL for constructing external profile links when ExternalURL is not explicitly populated.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."IconClass" IS 'Font Awesome icon class displayed alongside identities of this provider type.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentityType"."IsActive" IS 'Indicates whether this external identity provider type is currently active for matching and enrichment.';

/* ------------------------------------------------------------------------------ */
/* 2. ExternalIdentity */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."ExternalIdentity" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "ExternalIdentityTypeID" UUID NOT NULL,
  "PersonID" UUID NULL,
  "OrganizationID" UUID NULL,
  "ExternalID" VARCHAR(255) NOT NULL,
  "ExternalURL" VARCHAR(1000) NULL,
  "MatchStatus" VARCHAR(30) NOT NULL DEFAULT (
    'Matched'
  ),
  "MatchConfidence" DECIMAL(5, 4) NULL,
  "LastEnrichedAt" TIMESTAMPTZ NULL,
  "RawMetadataJSON" TEXT NULL,
  CONSTRAINT "PK_ExternalIdentity" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ExternalIdentity_Type" FOREIGN KEY ("ExternalIdentityTypeID") REFERENCES __mj_bizappscommon."ExternalIdentityType" (
    "ID"
  ),
  CONSTRAINT "FK_ExternalIdentity_Person" FOREIGN KEY ("PersonID") REFERENCES __mj_bizappscommon."Person" (
    "ID"
  ),
  CONSTRAINT "FK_ExternalIdentity_Organization" FOREIGN KEY ("OrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "CK_ExternalIdentity_SingleParty" CHECK ((
    NOT "PersonID" IS NULL AND "OrganizationID" IS NULL
  )
  OR (
    "PersonID" IS NULL AND NOT "OrganizationID" IS NULL
  )),
  CONSTRAINT "CK_ExternalIdentity_MatchStatus" CHECK ("MatchStatus" IN ('Matched', 'NeedsReview', 'Rejected')),
  CONSTRAINT "CK_ExternalIdentity_MatchConfidence" CHECK ("MatchConfidence" IS NULL
  OR (
    "MatchConfidence" >= 0.0000 AND "MatchConfidence" <= 1.0000
  )),
  CONSTRAINT "CK_ExternalIdentity_RawMetadataJSON" CHECK ("RawMetadataJSON" IS NULL OR "RawMetadataJSON" IS JSON)
);

CREATE UNIQUE INDEX "UQ_ExternalIdentity_Matched_Person" ON __mj_bizappscommon."ExternalIdentity"("ExternalIdentityTypeID", "ExternalID") NULLS NOT DISTINCT
WHERE
  NOT "PersonID" IS NULL AND "MatchStatus" = 'Matched';

CREATE UNIQUE INDEX "UQ_ExternalIdentity_Matched_Organization" ON __mj_bizappscommon."ExternalIdentity"("ExternalIdentityTypeID", "ExternalID") NULLS NOT DISTINCT
WHERE
  NOT "OrganizationID" IS NULL AND "MatchStatus" = 'Matched';

CREATE INDEX "IX_ExternalIdentity_PersonID" ON __mj_bizappscommon."ExternalIdentity"("PersonID", "ExternalIdentityTypeID", "MatchStatus") INCLUDE ("ExternalID", "LastEnrichedAt")
WHERE
  NOT "PersonID" IS NULL;

CREATE INDEX "IX_ExternalIdentity_OrganizationID" ON __mj_bizappscommon."ExternalIdentity"("OrganizationID", "ExternalIdentityTypeID", "MatchStatus") INCLUDE ("ExternalID", "LastEnrichedAt")
WHERE
  NOT "OrganizationID" IS NULL;

COMMENT ON TABLE __mj_bizappscommon."ExternalIdentity" IS 'Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."ID" IS 'Unique identifier for the external identity link.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."ExternalIdentityTypeID" IS 'Foreign key to ExternalIdentityType identifying the external provider system.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."PersonID" IS 'Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."OrganizationID" IS 'Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."ExternalID" IS 'Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug).';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."ExternalURL" IS 'Optional direct web URL to the profile or record in the external provider system.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."MatchStatus" IS 'Resolution status of this external identity link: Matched, NeedsReview, or Rejected.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."MatchConfidence" IS 'Optional match confidence score on a 0.0000 to 1.0000 scale.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."LastEnrichedAt" IS 'UTC timestamp when this external identity was last refreshed or enriched from the provider.';

COMMENT ON COLUMN __mj_bizappscommon."ExternalIdentity"."RawMetadataJSON" IS 'Optional JSON payload storing provider-specific metadata or enrichment attributes.';

/* ------------------------------------------------------------------------------ */
/* 3. OrganizationJobsPage */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."OrganizationJobsPage" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "OrganizationID" UUID NOT NULL,
  "Priority" INT NOT NULL DEFAULT (
    100
  ),
  "SeedURL" VARCHAR(1000) NOT NULL,
  "ResolvedCareersURL" VARCHAR(1000) NULL,
  "ExternalATSURL" VARCHAR(1000) NULL,
  "ATSVendor" VARCHAR(60) NULL,
  "PageClassification" VARCHAR(30) NOT NULL DEFAULT (
    'Unclassified'
  ),
  "DiscoveryMethod" VARCHAR(30) NOT NULL DEFAULT (
    'AutoDiscovered'
  ),
  "RobotsPolicyStatus" VARCHAR(30) NOT NULL DEFAULT (
    'Unknown'
  ),
  "RobotsLastCheckedAt" TIMESTAMPTZ NULL,
  "CrawlDelayMs" INT NULL,
  "CrawlStatus" VARCHAR(30) NOT NULL DEFAULT (
    'Pending'
  ),
  "ConsecutiveFailureCount" INT NOT NULL DEFAULT (
    0
  ),
  "LastCrawledAt" TIMESTAMPTZ NULL,
  "LastSuccessfulCrawlAt" TIMESTAMPTZ NULL,
  "NextCrawlAfter" TIMESTAMPTZ NULL,
  "LastError" VARCHAR(1000) NULL,
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  "Notes" TEXT NULL,
  CONSTRAINT "PK_OrganizationJobsPage" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_OrganizationJobsPage_Organization" FOREIGN KEY ("OrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "UQ_OrganizationJobsPage_Org_SeedURL" UNIQUE NULLS NOT DISTINCT (
    "OrganizationID",
    "SeedURL"
  ),
  CONSTRAINT "CK_OrganizationJobsPage_Classification" CHECK ("PageClassification" IN (
    'Unclassified',
    'OrgCareers',
    'OffSiteATS',
    'MemberJobBoard',
    'NotCareers',
    'NoCareersPage'
  )),
  CONSTRAINT "CK_OrganizationJobsPage_DiscoveryMethod" CHECK ("DiscoveryMethod" IN ('AutoDiscovered', 'Manual', 'Sitemap', 'ExternalDirectory')),
  CONSTRAINT "CK_OrganizationJobsPage_RobotsStatus" CHECK ("RobotsPolicyStatus" IN ('Unknown', 'Allowed', 'Disallowed', 'ServerError', 'Unreachable')),
  CONSTRAINT "CK_OrganizationJobsPage_CrawlStatus" CHECK ("CrawlStatus" IN (
    'Pending',
    'Active',
    'RobotsBlocked',
    'QuarantinedMemberBoard',
    'Failing',
    'Paused'
  )),
  CONSTRAINT "CK_OrganizationJobsPage_Counts" CHECK ("Priority" >= 0
  AND "ConsecutiveFailureCount" >= 0
  AND (
    "CrawlDelayMs" IS NULL OR "CrawlDelayMs" >= 0
  ))
);

COMMENT ON TABLE __mj_bizappscommon."OrganizationJobsPage" IS 'Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."ID" IS 'Unique identifier for the monitored organization jobs page.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."OrganizationID" IS 'Foreign key to the Organization whose careers page is being monitored.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."Priority" IS 'Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."SeedURL" IS 'Initial seed URL configured or discovered for this organization careers page.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."ResolvedCareersURL" IS 'Final resolved careers landing URL after redirects or discovery.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."ExternalATSURL" IS 'Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."ATSVendor" IS 'Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."PageClassification" IS 'Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."DiscoveryMethod" IS 'How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."RobotsPolicyStatus" IS 'Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."RobotsLastCheckedAt" IS 'UTC timestamp when robots.txt was last evaluated for this page.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."CrawlDelayMs" IS 'Optional per-page crawl delay in milliseconds derived from robots.txt or site policy.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."CrawlStatus" IS 'Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."ConsecutiveFailureCount" IS 'Count of consecutive failed crawl attempts for backoff and alerting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."LastCrawledAt" IS 'UTC timestamp of the most recent crawl attempt regardless of outcome.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."LastSuccessfulCrawlAt" IS 'UTC timestamp of the most recent successful crawl run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."NextCrawlAfter" IS 'Earliest UTC timestamp when this page is eligible for its next scheduled crawl.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."LastError" IS 'Summary of the most recent error encountered while crawling this page.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."IsActive" IS 'Indicates whether this organization jobs page is active for monitoring.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobsPage"."Notes" IS 'Optional administrative or classification notes about this careers page.';

/* ------------------------------------------------------------------------------ */
/* 4. OrganizationJobPosting */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."OrganizationJobPosting" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "OrganizationID" UUID NOT NULL,
  "OrganizationJobsPageID" UUID NOT NULL,
  "ExternalPostingKey" VARCHAR(255) NULL,
  "CanonicalURL" VARCHAR(1000) NOT NULL,
  "Title" VARCHAR(300) NOT NULL,
  "NormalizedTitle" VARCHAR(300) NOT NULL,
  "Department" VARCHAR(150) NULL,
  "JobFunctionID" UUID NULL,
  "SeniorityLevelID" UUID NULL,
  "IsExecutiveRole" BOOLEAN NOT NULL DEFAULT FALSE,
  "IsTopExecutiveRole" BOOLEAN NOT NULL DEFAULT FALSE,
  "LocationText" VARCHAR(250) NULL,
  "WorkMode" VARCHAR(20) NOT NULL DEFAULT (
    'Unknown'
  ),
  "EmploymentType" VARCHAR(30) NULL,
  "SalaryMin" DECIMAL(14, 2) NULL,
  "SalaryMax" DECIMAL(14, 2) NULL,
  "SalaryCurrency" VARCHAR(10) NULL,
  "DescriptionExcerpt" VARCHAR(2000) NULL,
  "ContentHash" CHAR(64) NOT NULL,
  "SignalFingerprint" CHAR(64) NOT NULL,
  "Status" VARCHAR(30) NOT NULL DEFAULT (
    'Open'
  ),
  "FirstSeenAt" TIMESTAMPTZ NOT NULL DEFAULT (
    NOW()
  ),
  "LastSeenAt" TIMESTAMPTZ NOT NULL DEFAULT (
    NOW()
  ),
  "ClosedAt" TIMESTAMPTZ NULL,
  "CloseReason" VARCHAR(40) NULL,
  "ConsecutiveMissCount" INT NOT NULL DEFAULT (
    0
  ),
  "RepostOfJobPostingID" UUID NULL,
  "RepostCount" INT NOT NULL DEFAULT (
    0
  ),
  "IsMemberJobBoardSuspect" BOOLEAN NOT NULL DEFAULT FALSE,
  "MemberJobBoardConfidence" DECIMAL(5, 4) NULL,
  "EmployerNameExtracted" VARCHAR(250) NULL,
  "ClassificationNotes" VARCHAR(500) NULL,
  "RawMetadataJSON" TEXT NULL,
  CONSTRAINT "PK_OrganizationJobPosting" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_OrganizationJobPosting_Organization" FOREIGN KEY ("OrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "FK_OrganizationJobPosting_JobsPage" FOREIGN KEY ("OrganizationJobsPageID") REFERENCES __mj_bizappscommon."OrganizationJobsPage" (
    "ID"
  ),
  CONSTRAINT "FK_OrganizationJobPosting_JobFunction" FOREIGN KEY ("JobFunctionID") REFERENCES __mj_bizappscommon."JobFunction" (
    "ID"
  ),
  CONSTRAINT "FK_OrganizationJobPosting_SeniorityLevel" FOREIGN KEY ("SeniorityLevelID") REFERENCES __mj_bizappscommon."SeniorityLevel" (
    "ID"
  ),
  CONSTRAINT "FK_OrganizationJobPosting_RepostOf" FOREIGN KEY ("RepostOfJobPostingID") REFERENCES __mj_bizappscommon."OrganizationJobPosting" (
    "ID"
  ),
  CONSTRAINT "CK_OrganizationJobPosting_Status" CHECK ("Status" IN ('Open', 'Closed', 'RejectedMemberBoard', 'Archived')),
  CONSTRAINT "CK_OrganizationJobPosting_WorkMode" CHECK ("WorkMode" IN ('OnSite', 'Hybrid', 'Remote', 'Unknown')),
  CONSTRAINT "CK_OrganizationJobPosting_CloseReason" CHECK ("CloseReason" IS NULL
  OR "CloseReason" IN (
    'TwoConsecutiveMisses',
    'ExplicitFilledNotice',
    'PageRemoved',
    'ManualClose',
    'MemberBoardRejected'
  )),
  CONSTRAINT "CK_OrganizationJobPosting_ClosedInvariants" CHECK ("Status" <> 'Closed'
  OR (
    NOT "ClosedAt" IS NULL
    AND NOT "CloseReason" IS NULL
    AND (
      "CloseReason" <> 'TwoConsecutiveMisses' OR "ConsecutiveMissCount" >= 2
    )
  )),
  CONSTRAINT "CK_OrganizationJobPosting_NoSelfRepost" CHECK ("RepostOfJobPostingID" IS NULL OR "RepostOfJobPostingID" <> "ID"),
  CONSTRAINT "CK_OrganizationJobPosting_Counts" CHECK ("ConsecutiveMissCount" >= 0 AND "RepostCount" >= 0),
  CONSTRAINT "CK_OrganizationJobPosting_Salary" CHECK ((
    "SalaryMin" IS NULL OR "SalaryMin" >= 0
  )
  AND (
    "SalaryMax" IS NULL OR "SalaryMax" >= 0
  )
  AND (
    "SalaryMin" IS NULL OR "SalaryMax" IS NULL OR "SalaryMax" >= "SalaryMin"
  )),
  CONSTRAINT "CK_OrganizationJobPosting_MemberConfidence" CHECK ("MemberJobBoardConfidence" IS NULL
  OR (
    "MemberJobBoardConfidence" >= 0.0000 AND "MemberJobBoardConfidence" <= 1.0000
  )),
  CONSTRAINT "CK_OrganizationJobPosting_RawMetadataJSON" CHECK ("RawMetadataJSON" IS NULL OR "RawMetadataJSON" IS JSON)
);

COMMENT ON TABLE __mj_bizappscommon."OrganizationJobPosting" IS 'Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ID" IS 'Unique identifier for the organization job posting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."OrganizationID" IS 'Foreign key to the hiring Organization.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."OrganizationJobsPageID" IS 'Foreign key to the OrganizationJobsPage from which this posting was observed.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ExternalPostingKey" IS 'Optional ATS or site-specific posting identifier used for stable deduplication.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."CanonicalURL" IS 'Canonical URL of the job posting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."Title" IS 'Raw job title as extracted from the careers page or ATS.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."NormalizedTitle" IS 'Normalized lowercase/trimmed job title used for matching and repost fingerprinting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."Department" IS 'Optional department or team label extracted from the posting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."JobFunctionID" IS 'Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."SeniorityLevelID" IS 'Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."IsExecutiveRole" IS 'True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."IsTopExecutiveRole" IS 'True strictly when the posting is for the organization''s top staff executive role (e.g., CEO, Executive Director, President & CEO).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."LocationText" IS 'Location text extracted from the posting.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."WorkMode" IS 'Work location mode: OnSite, Hybrid, Remote, or Unknown.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."EmploymentType" IS 'Optional employment type label (e.g., Full-Time, Part-Time, Contract).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."SalaryMin" IS 'Optional minimum stated compensation amount.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."SalaryMax" IS 'Optional maximum stated compensation amount.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."SalaryCurrency" IS 'Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."DescriptionExcerpt" IS 'Short sanitized excerpt of the job posting description (up to 2000 characters).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ContentHash" IS '64-character SHA-256 hex hash of the normalized posting content for change detection.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."SignalFingerprint" IS '64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."Status" IS 'Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."FirstSeenAt" IS 'UTC timestamp when this posting was first observed.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."LastSeenAt" IS 'UTC timestamp when this posting was most recently observed.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ClosedAt" IS 'UTC timestamp when this posting was closed (required when Status = Closed).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."CloseReason" IS 'Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ConsecutiveMissCount" IS 'Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2).';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."RepostOfJobPostingID" IS 'Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."RepostCount" IS 'Cumulative count of repost generations linked to this role.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."IsMemberJobBoardSuspect" IS 'True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."MemberJobBoardConfidence" IS 'Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization''s own careers page.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."EmployerNameExtracted" IS 'Employer name extracted from the posting content for cross-checking against the target Organization.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."ClassificationNotes" IS 'Brief notes describing job-title classification or member job board filtering rationale.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobPosting"."RawMetadataJSON" IS 'Optional JSON payload containing raw structured fields extracted from the posting.';

/* ------------------------------------------------------------------------------ */
/* 5. OrganizationJobCrawlRun */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."OrganizationJobCrawlRun" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "BatchID" UUID NOT NULL,
  "OrganizationID" UUID NOT NULL,
  "OrganizationJobsPageID" UUID NOT NULL,
  "StartedAt" TIMESTAMPTZ NOT NULL DEFAULT (
    NOW()
  ),
  "CompletedAt" TIMESTAMPTZ NULL,
  "Status" VARCHAR(30) NOT NULL DEFAULT (
    'Running'
  ),
  "PagesFetched" INT NOT NULL DEFAULT (
    0
  ),
  "RobotsBlockedCount" INT NOT NULL DEFAULT (
    0
  ),
  "ExternalHopsUsed" INT NOT NULL DEFAULT (
    0
  ),
  "PostingsObserved" INT NOT NULL DEFAULT (
    0
  ),
  "PostingsOpened" INT NOT NULL DEFAULT (
    0
  ),
  "PostingsReposted" INT NOT NULL DEFAULT (
    0
  ),
  "PostingsClosed" INT NOT NULL DEFAULT (
    0
  ),
  "MemberBoardFilteredCount" INT NOT NULL DEFAULT (
    0
  ),
  "EligibleForMissIncrement" BOOLEAN NOT NULL DEFAULT FALSE,
  "ErrorSummary" VARCHAR(2000) NULL,
  CONSTRAINT "PK_OrganizationJobCrawlRun" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_OrganizationJobCrawlRun_Organization" FOREIGN KEY ("OrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "FK_OrganizationJobCrawlRun_JobsPage" FOREIGN KEY ("OrganizationJobsPageID") REFERENCES __mj_bizappscommon."OrganizationJobsPage" (
    "ID"
  ),
  CONSTRAINT "CK_OrganizationJobCrawlRun_Status" CHECK ("Status" IN (
    'Running',
    'Completed',
    'Partial',
    'RobotsBlocked',
    'QuarantinedMemberBoard',
    'Failed'
  )),
  CONSTRAINT "CK_OrganizationJobCrawlRun_Counts" CHECK ("PagesFetched" >= 0
  AND "RobotsBlockedCount" >= 0
  AND "ExternalHopsUsed" >= 0
  AND "PostingsObserved" >= 0
  AND "PostingsOpened" >= 0
  AND "PostingsReposted" >= 0
  AND "PostingsClosed" >= 0
  AND "MemberBoardFilteredCount" >= 0)
);

COMMENT ON TABLE __mj_bizappscommon."OrganizationJobCrawlRun" IS 'Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."ID" IS 'Unique identifier for the job crawl run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."BatchID" IS 'Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."OrganizationID" IS 'Foreign key to the Organization crawled.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."OrganizationJobsPageID" IS 'Foreign key to the OrganizationJobsPage crawled.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."StartedAt" IS 'UTC timestamp when the crawl run started.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."CompletedAt" IS 'UTC timestamp when the crawl run finished.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."Status" IS 'Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."PagesFetched" IS 'Total HTTP pages fetched during this crawl run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."RobotsBlockedCount" IS 'Number of URLs skipped due to RFC 9309 robots.txt disallow rules.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."ExternalHopsUsed" IS 'Number of off-site single-organization ATS hops followed during this crawl run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."PostingsObserved" IS 'Total valid postings observed on the page during this run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."PostingsOpened" IS 'Number of newly opened postings created during this run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."PostingsReposted" IS 'Number of newly observed postings linked as 180-day reposts during this run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."PostingsClosed" IS 'Number of previously open postings closed during this run.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."MemberBoardFilteredCount" IS 'Number of candidate postings rejected or filtered by the 3-layer member job board filter.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."EligibleForMissIncrement" IS 'True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings.';

COMMENT ON COLUMN __mj_bizappscommon."OrganizationJobCrawlRun"."ErrorSummary" IS 'Optional error summary if the crawl run encountered warnings or failed.';

/* ------------------------------------------------------------------------------ */
/* 6. PositionChangeEventType */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."PositionChangeEventType" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "Name" VARCHAR(100) NOT NULL,
  "Code" VARCHAR(50) NOT NULL,
  "Description" VARCHAR(500) NULL,
  "IconClass" VARCHAR(100) NULL,
  "DefaultPriority" VARCHAR(20) NOT NULL DEFAULT (
    'Medium'
  ),
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT "PK_PositionChangeEventType" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_PositionChangeEventType_Name" UNIQUE NULLS NOT DISTINCT (
    "Name"
  ),
  CONSTRAINT "UQ_PositionChangeEventType_Code" UNIQUE NULLS NOT DISTINCT (
    "Code"
  ),
  CONSTRAINT "CK_PositionChangeEventType_DefaultPriority" CHECK ("DefaultPriority" IN ('Critical', 'High', 'Medium', 'Low'))
);

COMMENT ON TABLE __mj_bizappscommon."PositionChangeEventType" IS 'Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."ID" IS 'Unique identifier for the position change event type.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."Name" IS 'Human-readable display name for the position change event type.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."Code" IS 'Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive).';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."Description" IS 'Optional description of when this position change event type is emitted.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."IconClass" IS 'Font Awesome icon class displayed alongside events of this type.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."DefaultPriority" IS 'Default alert priority for events of this type: Critical, High, Medium, or Low.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeEventType"."IsActive" IS 'Indicates whether this event type is active.';

/* ------------------------------------------------------------------------------ */
/* 7. PositionChangeMatchMethod */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."PositionChangeMatchMethod" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "Name" VARCHAR(100) NOT NULL,
  "Code" VARCHAR(50) NOT NULL,
  "Description" VARCHAR(500) NULL,
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT "PK_PositionChangeMatchMethod" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_PositionChangeMatchMethod_Name" UNIQUE NULLS NOT DISTINCT (
    "Name"
  ),
  CONSTRAINT "UQ_PositionChangeMatchMethod_Code" UNIQUE NULLS NOT DISTINCT (
    "Code"
  )
);

COMMENT ON TABLE __mj_bizappscommon."PositionChangeMatchMethod" IS 'Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual).';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeMatchMethod"."ID" IS 'Unique identifier for the position change match method.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeMatchMethod"."Name" IS 'Human-readable name for the match method.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeMatchMethod"."Code" IS 'Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual).';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeMatchMethod"."Description" IS 'Optional description of how this match method resolves a person record.';

COMMENT ON COLUMN __mj_bizappscommon."PositionChangeMatchMethod"."IsActive" IS 'Indicates whether this match method is active.';

/* ------------------------------------------------------------------------------ */
/* 8. PersonPositionChangeEvent */
/* ------------------------------------------------------------------------------ */
CREATE TABLE __mj_bizappscommon."PersonPositionChangeEvent" (
  "ID" UUID NOT NULL DEFAULT (
    GEN_RANDOM_UUID()
  ),
  "IdempotencyKey" VARCHAR(150) NOT NULL,
  "PositionChangeEventTypeID" UUID NOT NULL,
  "PositionChangeMatchMethodID" UUID NOT NULL,
  "ExternalIdentityID" UUID NULL,
  "PersonID" UUID NOT NULL,
  "PreviousOrganizationID" UUID NULL,
  "NewOrganizationID" UUID NULL,
  "PreviousTitle" VARCHAR(255) NULL,
  "NewTitle" VARCHAR(255) NULL,
  "IsNewTopExecutive" BOOLEAN NOT NULL DEFAULT FALSE,
  "EffectiveDate" DATE NOT NULL,
  "MaxMeaningfulnessScore" DECIMAL(3, 2) NULL,
  "MeaningfulActivityCount" INT NOT NULL DEFAULT (
    0
  ),
  "Priority" VARCHAR(20) NOT NULL DEFAULT (
    'Medium'
  ),
  "AlertStatus" VARCHAR(30) NOT NULL DEFAULT (
    'Pending'
  ),
  "TaskID" UUID NULL,
  "StandingOrderSignalID" VARCHAR(150) NULL,
  "DetectedAt" TIMESTAMPTZ NOT NULL DEFAULT (
    NOW()
  ),
  CONSTRAINT "PK_PersonPositionChangeEvent" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_PersonPositionChangeEvent_IdempotencyKey" UNIQUE NULLS NOT DISTINCT (
    "IdempotencyKey"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_EventType" FOREIGN KEY ("PositionChangeEventTypeID") REFERENCES __mj_bizappscommon."PositionChangeEventType" (
    "ID"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_MatchMethod" FOREIGN KEY ("PositionChangeMatchMethodID") REFERENCES __mj_bizappscommon."PositionChangeMatchMethod" (
    "ID"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_ExternalIdentity" FOREIGN KEY ("ExternalIdentityID") REFERENCES __mj_bizappscommon."ExternalIdentity" (
    "ID"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_Person" FOREIGN KEY ("PersonID") REFERENCES __mj_bizappscommon."Person" (
    "ID"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_PrevOrg" FOREIGN KEY ("PreviousOrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "FK_PersonPositionChangeEvent_NewOrg" FOREIGN KEY ("NewOrganizationID") REFERENCES __mj_bizappscommon."Organization" (
    "ID"
  ),
  CONSTRAINT "CK_PersonPositionChangeEvent_Priority" CHECK ("Priority" IN ('Critical', 'High', 'Medium', 'Low')),
  CONSTRAINT "CK_PersonPositionChangeEvent_AlertStatus" CHECK ("AlertStatus" IN ('Pending', 'TaskCreated', 'Suppressed', 'Dismissed', 'Actioned')),
  CONSTRAINT "CK_PersonPositionChangeEvent_Score" CHECK ("MaxMeaningfulnessScore" IS NULL
  OR (
    "MaxMeaningfulnessScore" >= 0.00 AND "MaxMeaningfulnessScore" <= 5.00
  )),
  CONSTRAINT "CK_PersonPositionChangeEvent_ActivityCount" CHECK ("MeaningfulActivityCount" >= 0)
);

COMMENT ON TABLE __mj_bizappscommon."PersonPositionChangeEvent" IS 'Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."ID" IS 'Unique identifier for the person position change event.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."IdempotencyKey" IS 'Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."PositionChangeEventTypeID" IS 'Foreign key to PositionChangeEventType identifying the kind of transition.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."PositionChangeMatchMethodID" IS 'Foreign key to PositionChangeMatchMethod indicating how the Person record was matched.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."ExternalIdentityID" IS 'Optional foreign key to ExternalIdentity when the person was matched through an external identity link.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."PersonID" IS 'Foreign key to the Person whose position changed.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."PreviousOrganizationID" IS 'Optional foreign key to the Person''s previous Organization.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."NewOrganizationID" IS 'Optional foreign key to the Person''s new Organization.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."PreviousTitle" IS 'Person''s previous role title prior to this change.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."NewTitle" IS 'Person''s new role title after this change.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."IsNewTopExecutive" IS 'True when the new position represents the destination organization''s top staff executive role.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."EffectiveDate" IS 'Effective date of the position or employer change.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."MaxMeaningfulnessScore" IS 'Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."MeaningfulActivityCount" IS 'Count of activities meeting the meaningfulness threshold within the warmth lookback window.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."Priority" IS 'Evaluated alert priority: Critical, High, Medium, or Low.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."AlertStatus" IS 'Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."TaskID" IS 'Optional soft reference UUID to a downstream Task created for this position change alert.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."StandingOrderSignalID" IS 'Optional correlation identifier for downstream standing-order or workflow signal dispatch.';

COMMENT ON COLUMN __mj_bizappscommon."PersonPositionChangeEvent"."DetectedAt" IS 'UTC timestamp when this position change event was detected and recorded.';

/* ============================================================================= */
/* CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND. */
/* ============================================================================= */
/* SQL generated to create new entity MJ_BizApps_Common: External Identities */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd01125ce-0cd2-46ec-bb47-47190c32d31c',
    'MJ_BizApps_Common: External Identities',
    'External Identities',
    'Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata.',
    NULL,
    'ExternalIdentity',
    'vwExternalIdentities',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: External Identities to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    'd01125ce-0cd2-46ec-bb47-47190c32d31c',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Organization Jobs Pages */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a7f61b5a-d95a-46cd-a56f-e42938910805',
    'MJ_BizApps_Common: Organization Jobs Pages',
    'Organization Jobs Pages',
    'Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling.',
    NULL,
    'OrganizationJobsPage',
    'vwOrganizationJobsPages',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Organization Jobs Pages to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    'a7f61b5a-d95a-46cd-a56f-e42938910805',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Organization Job Postings */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'e79de5f8-655a-4677-8ae9-457ea641c54f',
    'MJ_BizApps_Common: Organization Job Postings',
    'Organization Job Postings',
    'Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata.',
    NULL,
    'OrganizationJobPosting',
    'vwOrganizationJobPostings',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Organization Job Postings to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    'e79de5f8-655a-4677-8ae9-457ea641c54f',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Organization Job Crawl Runs */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b354a808-15a3-4a7a-b58a-51b48bf1a37a',
    'MJ_BizApps_Common: Organization Job Crawl Runs',
    'Organization Job Crawl Runs',
    'Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility.',
    NULL,
    'OrganizationJobCrawlRun',
    'vwOrganizationJobCrawlRuns',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Organization Job Crawl Runs to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    'b354a808-15a3-4a7a-b58a-51b48bf1a37a',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Position Change Event Types */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'c0bf7e4a-6f09-48be-b53c-25569acf978d',
    'MJ_BizApps_Common: Position Change Event Types',
    'Position Change Event Types',
    'Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities.',
    NULL,
    'PositionChangeEventType',
    'vwPositionChangeEventTypes',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Position Change Event Types to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    'c0bf7e4a-6f09-48be-b53c-25569acf978d',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Position Change Match Methods */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '31eef129-d563-4be6-b3b7-d60001e3e563',
    'MJ_BizApps_Common: Position Change Match Methods',
    'Position Change Match Methods',
    'Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual).',
    NULL,
    'PositionChangeMatchMethod',
    'vwPositionChangeMatchMethods',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Position Change Match Methods to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    '31eef129-d563-4be6-b3b7-d60001e3e563',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: Person Position Change Events */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '3f3067ae-81f8-4d1c-8eeb-e8665e156c42',
    'MJ_BizApps_Common: Person Position Change Events',
    'Person Position Change Events',
    'Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal.',
    NULL,
    'PersonPositionChangeEvent',
    'vwPersonPositionChangeEvents',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: Person Position Change Events to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    '3f3067ae-81f8-4d1c-8eeb-e8665e156c42',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to create new entity MJ_BizApps_Common: External Identity Types */
INSERT INTO "__mj"."Entity" (
  "ID",
  "Name",
  "DisplayName",
  "Description",
  "NameSuffix",
  "BaseTable",
  "BaseView",
  "SchemaName",
  "IncludeInAPI",
  "AllowUserSearchAPI",
  "AllowCaching",
  "TrackRecordChanges",
  "AuditRecordAccess",
  "AuditViewRuns",
  "AllowAllRowsAPI",
  "AllowCreateAPI",
  "AllowUpdateAPI",
  "AllowDeleteAPI",
  "UserViewMaxRows",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '6d5fa2eb-f06e-4117-aa0a-1705fb34d316',
    'MJ_BizApps_Common: External Identity Types',
    'External Identity Types',
    'Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems.',
    NULL,
    'ExternalIdentityType',
    'vwExternalIdentityTypes',
    '__mj_bizappscommon',
    TRUE,
    TRUE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    TRUE,
    TRUE,
    TRUE,
    1000,
    NOW(),
    NOW()
  );
/* SQL generated to add entity MJ_BizApps_Common: External Identity Types to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO "__mj"."ApplicationEntity" (
  "ApplicationID",
  "EntityID",
  "Sequence",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'B479EB79-1260-40AF-A5EA-F8AA0B71384F',
    '6d5fa2eb-f06e-4117-aa0a-1705fb34d316',
    (
      SELECT
        COALESCE(MAX("Sequence"), 0) + 1
      FROM "__mj"."ApplicationEntity"
      WHERE
        "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'
    ),
    NOW(),
    NOW()
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role UI */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID),
  CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  FALSE,
  FALSE,
  FALSE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID)
      AND "RoleID" = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role Developer */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID),
  CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID)
      AND "RoleID" = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role Integration */
INSERT INTO "__mj"."EntityPermission" (
  "EntityID",
  "RoleID",
  "Type",
  "CanRead",
  "CanCreate",
  "CanUpdate",
  "CanDelete",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
SELECT
  CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID),
  CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID),
  'Allow',
  TRUE,
  TRUE,
  TRUE,
  TRUE,
  NOW(),
  NOW()
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityPermission"
    WHERE
      "EntityID" = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS UUID)
      AND "RoleID" = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS UUID)
      AND "Type" = 'Allow'
  );
ALTER TABLE __mj_bizappscommon."ExternalIdentityType"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.ExternalIdentityType */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.ExternalIdentityType */
UPDATE __mj_bizappscommon."ExternalIdentityType" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ExternalIdentityType' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ExternalIdentityType" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."ExternalIdentityType" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ExternalIdentityType"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.ExternalIdentityType */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.ExternalIdentityType */
UPDATE __mj_bizappscommon."ExternalIdentityType" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ExternalIdentityType' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ExternalIdentityType" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."ExternalIdentityType" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PositionChangeEventType"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PositionChangeEventType */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PositionChangeEventType */
UPDATE __mj_bizappscommon."PositionChangeEventType" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PositionChangeEventType' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PositionChangeEventType" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PositionChangeEventType" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PositionChangeEventType"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PositionChangeEventType */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PositionChangeEventType */
UPDATE __mj_bizappscommon."PositionChangeEventType" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PositionChangeEventType' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PositionChangeEventType" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PositionChangeEventType" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobPosting"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobPosting */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobPosting */
UPDATE __mj_bizappscommon."OrganizationJobPosting" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobPosting' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobPosting" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobPosting" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobPosting"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobPosting */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobPosting */
UPDATE __mj_bizappscommon."OrganizationJobPosting" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobPosting' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobPosting" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobPosting" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ExternalIdentity"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.ExternalIdentity */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.ExternalIdentity */
UPDATE __mj_bizappscommon."ExternalIdentity" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ExternalIdentity' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ExternalIdentity" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."ExternalIdentity" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ExternalIdentity"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.ExternalIdentity */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.ExternalIdentity */
UPDATE __mj_bizappscommon."ExternalIdentity" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ExternalIdentity' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ExternalIdentity" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."ExternalIdentity" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobCrawlRun */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobCrawlRun */
UPDATE __mj_bizappscommon."OrganizationJobCrawlRun" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobCrawlRun' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobCrawlRun */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobCrawlRun */
UPDATE __mj_bizappscommon."OrganizationJobCrawlRun" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobCrawlRun' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobCrawlRun" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PositionChangeMatchMethod */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PositionChangeMatchMethod */
UPDATE __mj_bizappscommon."PositionChangeMatchMethod" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PositionChangeMatchMethod' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PositionChangeMatchMethod */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PositionChangeMatchMethod */
UPDATE __mj_bizappscommon."PositionChangeMatchMethod" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PositionChangeMatchMethod' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PositionChangeMatchMethod" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobsPage"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobsPage */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.OrganizationJobsPage */
UPDATE __mj_bizappscommon."OrganizationJobsPage" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobsPage' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobsPage" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobsPage" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."OrganizationJobsPage"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobsPage */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.OrganizationJobsPage */
UPDATE __mj_bizappscommon."OrganizationJobsPage" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'OrganizationJobsPage' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."OrganizationJobsPage" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."OrganizationJobsPage" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PersonPositionChangeEvent */;

/* SQL text to add special date field __mj_CreatedAt to entity __mj_bizappscommon.PersonPositionChangeEvent */
UPDATE __mj_bizappscommon."PersonPositionChangeEvent" SET "__mj_CreatedAt" = NOW()
WHERE
  "__mj_CreatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PersonPositionChangeEvent' AND a.attname = '__mj_CreatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent" ALTER COLUMN "__mj_CreatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_CreatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent" ALTER COLUMN "__mj_CreatedAt" SET DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NULL /* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PersonPositionChangeEvent */;

/* SQL text to add special date field __mj_UpdatedAt to entity __mj_bizappscommon.PersonPositionChangeEvent */
UPDATE __mj_bizappscommon."PersonPositionChangeEvent" SET "__mj_UpdatedAt" = NOW()
WHERE
  "__mj_UpdatedAt" IS NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'PersonPositionChangeEvent' AND a.attname = '__mj_UpdatedAt'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent" ALTER COLUMN "__mj_UpdatedAt" TYPE TIMESTAMPTZ, ALTER COLUMN "__mj_UpdatedAt" SET NOT NULL;

ALTER TABLE __mj_bizappscommon."PersonPositionChangeEvent" ALTER COLUMN "__mj_UpdatedAt" SET DEFAULT NOW();

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b1eaa008-1318-46c3-8b41-ee5aacd3931e' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b1eaa008-1318-46c3-8b41-ee5aacd3931e', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'ID', 'ID', 'Unique identifier for the external identity provider type.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6b4e7476-b37e-451e-b72d-f4dd5dde7c59' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6b4e7476-b37e-451e-b72d-f4dd5dde7c59', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'Name', 'Name', 'Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn).', 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '330a006d-41f9-41df-983d-0a384be103a1' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'Code')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('330a006d-41f9-41df-983d-0a384be103a1', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'Code', 'Code', 'Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn).', 'nvarchar', 100, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0c414c5b-253a-4d91-af09-0395ae535fd1' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0c414c5b-253a-4d91-af09-0395ae535fd1', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'Description', 'Description', 'Optional description of the external identity system and how identifiers are resolved.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b2595643-125b-418c-9de4-3b6a2e2dd4ac' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'DriverClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b2595643-125b-418c-9de4-3b6a2e2dd4ac', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'DriverClass', 'Driver Class', 'Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver).', 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'cf10c743-f724-4031-9d59-78083d695644' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'BaseURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cf10c743-f724-4031-9d59-78083d695644', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'BaseURL', 'Base URL', 'Base web URL for constructing external profile links when ExternalURL is not explicitly populated.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b7256861-971c-4fa0-b978-821be9419f33' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'IconClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b7256861-971c-4fa0-b978-821be9419f33', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'IconClass', 'Icon Class', 'Font Awesome icon class displayed alongside identities of this provider type.', 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '06193c1a-eab6-4da3-97e7-c8d8c5cbaaa1' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('06193c1a-eab6-4da3-97e7-c8d8c5cbaaa1', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), 'IsActive', 'Is Active', 'Indicates whether this external identity provider type is currently active for matching and enrichment.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd09f23cd-0826-4655-bfbf-c39a86a36773' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d09f23cd-0826-4655-bfbf-c39a86a36773', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b82c724e-aca4-4be1-9391-76a0e9d56cb2' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b82c724e-aca4-4be1-9391-76a0e9d56cb2', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' /* Entity: MJ_BizApps_Common: External Identity Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c13c7947-6d2a-49c8-bee9-64623f4d8efd' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c13c7947-6d2a-49c8-bee9-64623f4d8efd', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'ID', 'ID', 'Unique identifier for the position change event type.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f0330bb1-cf07-404c-85e9-66655ff0fe71' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f0330bb1-cf07-404c-85e9-66655ff0fe71', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'Name', 'Name', 'Human-readable display name for the position change event type.', 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '05b057a4-166c-46ac-a07f-bd80eb757370' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'Code')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('05b057a4-166c-46ac-a07f-bd80eb757370', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'Code', 'Code', 'Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive).', 'nvarchar', 100, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '09e7f4da-cc50-478e-9c5b-034c48460b3e' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('09e7f4da-cc50-478e-9c5b-034c48460b3e', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'Description', 'Description', 'Optional description of when this position change event type is emitted.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '17d325f8-1fb0-44e0-a608-c78571edd62b' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'IconClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('17d325f8-1fb0-44e0-a608-c78571edd62b', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'IconClass', 'Icon Class', 'Font Awesome icon class displayed alongside events of this type.', 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e243e81e-a0ad-4311-bc07-8bc19ba5b1d9' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'DefaultPriority')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e243e81e-a0ad-4311-bc07-8bc19ba5b1d9', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'DefaultPriority', 'Default Priority', 'Default alert priority for events of this type: Critical, High, Medium, or Low.', 'nvarchar', 40, 0, 0, FALSE, 'Medium', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dfa2a018-9066-4f07-af79-297523836245' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dfa2a018-9066-4f07-af79-297523836245', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), 'IsActive', 'Is Active', 'Indicates whether this event type is active.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '72129721-4bab-46bd-9461-ee2743add77e' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('72129721-4bab-46bd-9461-ee2743add77e', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'edbf3b14-97bf-42ad-93c4-716e19c3c092' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('edbf3b14-97bf-42ad-93c4-716e19c3c092', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' /* Entity: MJ_BizApps_Common: Position Change Event Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '477ee5df-b262-47b3-9e74-0d693b07818f' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('477ee5df-b262-47b3-9e74-0d693b07818f', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ID', 'ID', 'Unique identifier for the organization job posting.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '736e1e54-c329-4385-add8-1c146d2320e5' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('736e1e54-c329-4385-add8-1c146d2320e5', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'OrganizationID', 'Organization ID', 'Foreign key to the hiring Organization.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd1932d59-301b-416f-8a29-733392e80c5e' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'OrganizationJobsPageID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d1932d59-301b-416f-8a29-733392e80c5e', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'OrganizationJobsPageID', 'Organization Jobs Page ID', 'Foreign key to the OrganizationJobsPage from which this posting was observed.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dc975b0d-0068-4c5a-8b28-a841f2fb7eb8' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ExternalPostingKey')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dc975b0d-0068-4c5a-8b28-a841f2fb7eb8', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ExternalPostingKey', 'External Posting Key', 'Optional ATS or site-specific posting identifier used for stable deduplication.', 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0c37cc92-907c-447c-b8ba-a5b2bd34b8e2' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'CanonicalURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0c37cc92-907c-447c-b8ba-a5b2bd34b8e2', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'CanonicalURL', 'Canonical URL', 'Canonical URL of the job posting.', 'nvarchar', 2000, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '48d080a1-609d-40ba-90fc-9464a5d0af28' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'Title')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('48d080a1-609d-40ba-90fc-9464a5d0af28', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'Title', 'Title', 'Raw job title as extracted from the careers page or ATS.', 'nvarchar', 600, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a0fec178-695e-426e-9106-367581efd117' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'NormalizedTitle')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a0fec178-695e-426e-9106-367581efd117', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'NormalizedTitle', 'Normalized Title', 'Normalized lowercase/trimmed job title used for matching and repost fingerprinting.', 'nvarchar', 600, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8f78a767-723c-4c7a-8bb2-cfe06415a003' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'Department')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8f78a767-723c-4c7a-8bb2-cfe06415a003', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'Department', 'Department', 'Optional department or team label extracted from the posting.', 'nvarchar', 300, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '9295048e-a131-4e3d-a5f3-5de19b8836ea' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'JobFunctionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9295048e-a131-4e3d-a5f3-5de19b8836ea', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'JobFunctionID', 'Job Function ID', 'Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '04be38a3-6ab7-4fcd-942b-1be8db00dbcc' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SeniorityLevelID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('04be38a3-6ab7-4fcd-942b-1be8db00dbcc', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SeniorityLevelID', 'Seniority Level ID', 'Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'cc5e2124-5d84-4ee9-834b-9f9711188017' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'IsExecutiveRole')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cc5e2124-5d84-4ee9-834b-9f9711188017', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'IsExecutiveRole', 'Is Executive Role', 'True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level).', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '863b4396-776c-4f23-9fa2-f3ecc9cc1fca' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'IsTopExecutiveRole')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('863b4396-776c-4f23-9fa2-f3ecc9cc1fca', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'IsTopExecutiveRole', 'Is Top Executive Role', 'True strictly when the posting is for the organization''s top staff executive role (e.g., CEO, Executive Director, President & CEO).', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'bb1e73ce-7a02-4f27-8a6b-a1f037b504e7' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'LocationText')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('bb1e73ce-7a02-4f27-8a6b-a1f037b504e7', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'LocationText', 'Location Text', 'Location text extracted from the posting.', 'nvarchar', 500, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '97ea1988-baaf-437a-bd1f-005e371203c2' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'WorkMode')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('97ea1988-baaf-437a-bd1f-005e371203c2', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'WorkMode', 'Work Mode', 'Work location mode: OnSite, Hybrid, Remote, or Unknown.', 'nvarchar', 40, 0, 0, FALSE, 'Unknown', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '052b3f9e-1714-47b6-b45d-ec869b3a8d37' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'EmploymentType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('052b3f9e-1714-47b6-b45d-ec869b3a8d37', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'EmploymentType', 'Employment Type', 'Optional employment type label (e.g., Full-Time, Part-Time, Contract).', 'nvarchar', 60, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '67cb53b8-4bda-4643-b79f-9787491cf6a6' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SalaryMin')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('67cb53b8-4bda-4643-b79f-9787491cf6a6', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SalaryMin', 'Salary Min', 'Optional minimum stated compensation amount.', 'decimal', 9, 14, 2, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'df6fbb7e-3c87-4315-9a0a-c7055b5e61e8' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SalaryMax')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('df6fbb7e-3c87-4315-9a0a-c7055b5e61e8', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SalaryMax', 'Salary Max', 'Optional maximum stated compensation amount.', 'decimal', 9, 14, 2, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a411a974-1992-48f8-a6bd-1a21b3f15b9a' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SalaryCurrency')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a411a974-1992-48f8-a6bd-1a21b3f15b9a', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SalaryCurrency', 'Salary Currency', 'Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD).', 'nvarchar', 20, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c6af6c81-4d1c-4d40-ad32-78219a141b25' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'DescriptionExcerpt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c6af6c81-4d1c-4d40-ad32-78219a141b25', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'DescriptionExcerpt', 'Description Excerpt', 'Short sanitized excerpt of the job posting description (up to 2000 characters).', 'nvarchar', 4000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3ffd80e6-45d0-428c-8828-bd0b287e80ea' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ContentHash')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3ffd80e6-45d0-428c-8828-bd0b287e80ea', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ContentHash', 'Content Hash', '64-character SHA-256 hex hash of the normalized posting content for change detection.', 'char', 64, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '827332b1-4f9c-4a78-9a48-46934259ac9c' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SignalFingerprint')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('827332b1-4f9c-4a78-9a48-46934259ac9c', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SignalFingerprint', 'Signal Fingerprint', '64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking.', 'char', 64, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f71156b9-7863-4858-8cbd-6211ec2ff592' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'Status')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f71156b9-7863-4858-8cbd-6211ec2ff592', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'Status', 'Status', 'Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived.', 'nvarchar', 60, 0, 0, FALSE, 'Open', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f128763b-5233-4bc9-88ac-eca974330739' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'FirstSeenAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f128763b-5233-4bc9-88ac-eca974330739', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'FirstSeenAt', 'First Seen At', 'UTC timestamp when this posting was first observed.', 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '83f18a5e-074e-4400-ba02-b9d5f6bcac0f' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'LastSeenAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('83f18a5e-074e-4400-ba02-b9d5f6bcac0f', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'LastSeenAt', 'Last Seen At', 'UTC timestamp when this posting was most recently observed.', 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'eef29c92-03d5-4f6c-9376-73001bbfc7d9' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ClosedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('eef29c92-03d5-4f6c-9376-73001bbfc7d9', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ClosedAt', 'Closed At', 'UTC timestamp when this posting was closed (required when Status = Closed).', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c17da461-a97a-4691-a5c8-72d059a141f3' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'CloseReason')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c17da461-a97a-4691-a5c8-72d059a141f3', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'CloseReason', 'Close Reason', 'Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected.', 'nvarchar', 80, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e2a500d5-86ac-4792-9073-ed42e22c742c' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ConsecutiveMissCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e2a500d5-86ac-4792-9073-ed42e22c742c', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ConsecutiveMissCount', 'Consecutive Miss Count', 'Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2).', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '23eca1d9-5699-4ced-a631-e6382d57391f' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'RepostOfJobPostingID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('23eca1d9-5699-4ced-a631-e6382d57391f', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'RepostOfJobPostingID', 'Repost Of Job Posting ID', 'Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '705b12b9-3d5d-427c-bfdd-01ec986dd7cd' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'RepostCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('705b12b9-3d5d-427c-bfdd-01ec986dd7cd', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'RepostCount', 'Repost Count', 'Cumulative count of repost generations linked to this role.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c5702dd9-a3d3-4889-a916-ce44e64a5a6d' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'IsMemberJobBoardSuspect')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c5702dd9-a3d3-4889-a916-ce44e64a5a6d', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'IsMemberJobBoardSuspect', 'Is Member Job Board Suspect', 'True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer.', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '98c509e2-0592-4694-93e8-785d747923b4' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'MemberJobBoardConfidence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('98c509e2-0592-4694-93e8-785d747923b4', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'MemberJobBoardConfidence', 'Member Job Board Confidence', 'Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization''s own careers page.', 'decimal', 5, 5, 4, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '218ddc2e-0690-421c-9fef-372b24f11319' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'EmployerNameExtracted')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('218ddc2e-0690-421c-9fef-372b24f11319', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'EmployerNameExtracted', 'Employer Name Extracted', 'Employer name extracted from the posting content for cross-checking against the target Organization.', 'nvarchar', 500, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '29500460-01fb-4fc0-8593-7472c2701e7d' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'ClassificationNotes')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('29500460-01fb-4fc0-8593-7472c2701e7d', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'ClassificationNotes', 'Classification Notes', 'Brief notes describing job-title classification or member job board filtering rationale.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8cb05ed3-8763-4f2f-bc07-012993605628' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'RawMetadataJSON')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8cb05ed3-8763-4f2f-bc07-012993605628', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'RawMetadataJSON', 'Raw Metadata JSON', 'Optional JSON payload containing raw structured fields extracted from the posting.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e0980f52-81d8-47c0-863b-0d95bcc0a7b8' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e0980f52-81d8-47c0-863b-0d95bcc0a7b8', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7063edae-c2f5-4e2c-a693-d247b4c4555c' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7063edae-c2f5-4e2c-a693-d247b4c4555c', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '334bfff2-f6ea-45f6-b090-47fb4303fee0' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('334bfff2-f6ea-45f6-b090-47fb4303fee0', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'ID', 'ID', 'Unique identifier for the external identity link.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '358c05c8-c3e0-42d4-966c-9747ca51bf89' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'ExternalIdentityTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('358c05c8-c3e0-42d4-966c-9747ca51bf89', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'ExternalIdentityTypeID', 'External Identity Type ID', 'Foreign key to ExternalIdentityType identifying the external provider system.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '57c69789-38ce-4985-be0a-6c67b45e1c85' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'PersonID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('57c69789-38ce-4985-be0a-6c67b45e1c85', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'PersonID', 'Person ID', 'Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID).', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '214f3f69-2cb6-4abc-9344-f0d94820243e' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('214f3f69-2cb6-4abc-9344-f0d94820243e', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'OrganizationID', 'Organization ID', 'Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID).', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '81c5504d-d6d5-4218-99e1-d1567547b240' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'ExternalID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('81c5504d-d6d5-4218-99e1-d1567547b240', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'ExternalID', 'External ID', 'Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug).', 'nvarchar', 510, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c8f207ab-1b97-4e87-82cb-b76098f8ac56' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'ExternalURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c8f207ab-1b97-4e87-82cb-b76098f8ac56', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'ExternalURL', 'External URL', 'Optional direct web URL to the profile or record in the external provider system.', 'nvarchar', 2000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '75dd007e-fefe-4344-8d24-9f7d23aedf56' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'MatchStatus')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('75dd007e-fefe-4344-8d24-9f7d23aedf56', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'MatchStatus', 'Match Status', 'Resolution status of this external identity link: Matched, NeedsReview, or Rejected.', 'nvarchar', 60, 0, 0, FALSE, 'Matched', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5db0a5f3-51ff-4286-8d9f-982b2d01dec2' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'MatchConfidence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5db0a5f3-51ff-4286-8d9f-982b2d01dec2', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'MatchConfidence', 'Match Confidence', 'Optional match confidence score on a 0.0000 to 1.0000 scale.', 'decimal', 5, 5, 4, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7a9b2927-bdc8-4bb9-8241-e3a2b8830e94' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'LastEnrichedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7a9b2927-bdc8-4bb9-8241-e3a2b8830e94', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'LastEnrichedAt', 'Last Enriched At', 'UTC timestamp when this external identity was last refreshed or enriched from the provider.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '800e5313-dc7e-4b80-b460-4b916eb55ea6' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'RawMetadataJSON')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('800e5313-dc7e-4b80-b460-4b916eb55ea6', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'RawMetadataJSON', 'Raw Metadata JSON', 'Optional JSON payload storing provider-specific metadata or enrichment attributes.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '475ae054-7d59-4ae6-adb8-f1369a2c8f6e' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('475ae054-7d59-4ae6-adb8-f1369a2c8f6e', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c1005223-7b38-4b7f-9863-15dd59d10efc' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c1005223-7b38-4b7f-9863-15dd59d10efc', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2ed3fc37-eee7-4f2f-84ed-3ca3a7666209' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2ed3fc37-eee7-4f2f-84ed-3ca3a7666209', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'ID', 'ID', 'Unique identifier for the job crawl run.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'cc99d493-5308-4d79-acf1-eba4c0d57c77' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'BatchID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cc99d493-5308-4d79-acf1-eba4c0d57c77', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'BatchID', 'Batch ID', 'Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4472887b-8bc9-42ea-849c-105af98dd6f4' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4472887b-8bc9-42ea-849c-105af98dd6f4', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'OrganizationID', 'Organization ID', 'Foreign key to the Organization crawled.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '33a9b9c0-9470-4085-ba52-fdf5ffd4b8e4' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'OrganizationJobsPageID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('33a9b9c0-9470-4085-ba52-fdf5ffd4b8e4', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'OrganizationJobsPageID', 'Organization Jobs Page ID', 'Foreign key to the OrganizationJobsPage crawled.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0169849a-4cb7-4bc0-a4bf-b81e5e88f39b' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'StartedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0169849a-4cb7-4bc0-a4bf-b81e5e88f39b', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'StartedAt', 'Started At', 'UTC timestamp when the crawl run started.', 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3a9f5dc8-675f-4b8f-83b8-91346b18ec89' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'CompletedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3a9f5dc8-675f-4b8f-83b8-91346b18ec89', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'CompletedAt', 'Completed At', 'UTC timestamp when the crawl run finished.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f7196f94-5bce-4bab-b57f-c699cd865b4b' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'Status')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f7196f94-5bce-4bab-b57f-c699cd865b4b', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'Status', 'Status', 'Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed.', 'nvarchar', 60, 0, 0, FALSE, 'Running', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '325c34c1-17c6-4c06-b3f5-0cca5c5ffb8c' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'PagesFetched')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('325c34c1-17c6-4c06-b3f5-0cca5c5ffb8c', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'PagesFetched', 'Pages Fetched', 'Total HTTP pages fetched during this crawl run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '21143bd7-84a1-49fb-a5e1-f84596dc9d67' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'RobotsBlockedCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21143bd7-84a1-49fb-a5e1-f84596dc9d67', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'RobotsBlockedCount', 'Robots Blocked Count', 'Number of URLs skipped due to RFC 9309 robots.txt disallow rules.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7750fc94-68a2-4280-8d3b-1200e22944a5' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'ExternalHopsUsed')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7750fc94-68a2-4280-8d3b-1200e22944a5', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'ExternalHopsUsed', 'External Hops Used', 'Number of off-site single-organization ATS hops followed during this crawl run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ab0571d8-de45-46ae-b881-936adc935601' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'PostingsObserved')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ab0571d8-de45-46ae-b881-936adc935601', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'PostingsObserved', 'Postings Observed', 'Total valid postings observed on the page during this run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dedf521a-61fc-4480-901b-261e9bd83162' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'PostingsOpened')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dedf521a-61fc-4480-901b-261e9bd83162', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'PostingsOpened', 'Postings Opened', 'Number of newly opened postings created during this run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '156fb326-a697-4363-bf02-a27e80060aa0' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'PostingsReposted')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('156fb326-a697-4363-bf02-a27e80060aa0', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'PostingsReposted', 'Postings Reposted', 'Number of newly observed postings linked as 180-day reposts during this run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'bc2ec82c-2587-4020-aa9f-70fbebbc2928' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'PostingsClosed')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('bc2ec82c-2587-4020-aa9f-70fbebbc2928', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'PostingsClosed', 'Postings Closed', 'Number of previously open postings closed during this run.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b1e45a64-8376-4ca2-8920-a1f21d1be53c' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'MemberBoardFilteredCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b1e45a64-8376-4ca2-8920-a1f21d1be53c', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'MemberBoardFilteredCount', 'Member Board Filtered Count', 'Number of candidate postings rejected or filtered by the 3-layer member job board filter.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4b957c6f-16c7-45f6-b35e-a3de493f5f35' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'EligibleForMissIncrement')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4b957c6f-16c7-45f6-b35e-a3de493f5f35', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'EligibleForMissIncrement', 'Eligible For Miss Increment', 'True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings.', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '46f54662-4ada-433b-b58a-89036abc1eaf' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'ErrorSummary')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('46f54662-4ada-433b-b58a-89036abc1eaf', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'ErrorSummary', 'Error Summary', 'Optional error summary if the crawl run encountered warnings or failed.', 'nvarchar', 4000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1230cfe6-6461-4f39-a859-6aeda5bba3fd' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1230cfe6-6461-4f39-a859-6aeda5bba3fd', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0a020114-102d-46cf-8be1-5f8404e24648' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0a020114-102d-46cf-8be1-5f8404e24648', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3aab22e0-f955-4276-b2a2-ccf68f4b64a8' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3aab22e0-f955-4276-b2a2-ccf68f4b64a8', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), 'ID', 'ID', 'Unique identifier for the position change match method.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a75152b4-e537-499c-b8e8-752f61e5ae0a' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a75152b4-e537-499c-b8e8-752f61e5ae0a', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), 'Name', 'Name', 'Human-readable name for the match method.', 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2df7dcfc-bd59-4db4-a5ad-4e41bed6a22f' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = 'Code')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2df7dcfc-bd59-4db4-a5ad-4e41bed6a22f', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), 'Code', 'Code', 'Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual).', 'nvarchar', 100, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4d6ebea4-e75f-454d-b2ce-13a755a705b5' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4d6ebea4-e75f-454d-b2ce-13a755a705b5', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), 'Description', 'Description', 'Optional description of how this match method resolves a person record.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dfdd2998-1034-482b-9690-4e081cd5c2d9' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dfdd2998-1034-482b-9690-4e081cd5c2d9', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), 'IsActive', 'Is Active', 'Indicates whether this match method is active.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '79e0b8bf-6d93-40ea-b3c8-01434c0cf2cc' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('79e0b8bf-6d93-40ea-b3c8-01434c0cf2cc', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4cbdffaa-b079-4367-9609-5a6cd5711497' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4cbdffaa-b079-4367-9609-5a6cd5711497', '31EEF129-D563-4BE6-B3B7-D60001E3E563' /* Entity: MJ_BizApps_Common: Position Change Match Methods */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '33a2c20d-7193-4a2c-b293-fd2340a12dff' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('33a2c20d-7193-4a2c-b293-fd2340a12dff', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'ID', 'ID', 'Unique identifier for the monitored organization jobs page.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5c3f0b35-c082-4136-9795-fc585b9c7c18' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5c3f0b35-c082-4136-9795-fc585b9c7c18', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'OrganizationID', 'Organization ID', 'Foreign key to the Organization whose careers page is being monitored.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e572a42b-036f-4d45-9233-33c15e503cbb' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'Priority')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e572a42b-036f-4d45-9233-33c15e503cbb', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'Priority', 'Priority', 'Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100).', 'int', 4, 10, 0, FALSE, '(100)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c5f2d770-b7e2-4362-b9c1-f60af6a9cc1e' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'SeedURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c5f2d770-b7e2-4362-b9c1-f60af6a9cc1e', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'SeedURL', 'Seed URL', 'Initial seed URL configured or discovered for this organization careers page.', 'nvarchar', 2000, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c9c42449-807b-4498-9aef-ba8b3abb00da' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'ResolvedCareersURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c9c42449-807b-4498-9aef-ba8b3abb00da', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'ResolvedCareersURL', 'Resolved Careers URL', 'Final resolved careers landing URL after redirects or discovery.', 'nvarchar', 2000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e321e1e6-0ad6-4a14-9871-dcd0b5dab250' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'ExternalATSURL')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e321e1e6-0ad6-4a14-9871-dcd0b5dab250', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'ExternalATSURL', 'External ATSURL', 'Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor.', 'nvarchar', 2000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'bfcb2fe3-2c2c-403d-8087-3c3785c982d5' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'ATSVendor')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('bfcb2fe3-2c2c-403d-8087-3c3785c982d5', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'ATSVendor', 'ATS Vendor', 'Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS).', 'nvarchar', 120, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '68308d78-4228-4201-a455-7a666b3c0725' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'PageClassification')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('68308d78-4228-4201-a455-7a666b3c0725', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'PageClassification', 'Page Classification', 'Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage.', 'nvarchar', 60, 0, 0, FALSE, 'Unclassified', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fdbe1491-ebc1-4391-9c11-190386dda326' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'DiscoveryMethod')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fdbe1491-ebc1-4391-9c11-190386dda326', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'DiscoveryMethod', 'Discovery Method', 'How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory.', 'nvarchar', 60, 0, 0, FALSE, 'AutoDiscovered', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '28e0fc4b-e33f-4a79-9063-25fe50f35b5e' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'RobotsPolicyStatus')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('28e0fc4b-e33f-4a79-9063-25fe50f35b5e', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'RobotsPolicyStatus', 'Robots Policy Status', 'Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable.', 'nvarchar', 60, 0, 0, FALSE, 'Unknown', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fa9e74df-6ef4-4781-b9a1-69ec8603beb0' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'RobotsLastCheckedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fa9e74df-6ef4-4781-b9a1-69ec8603beb0', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'RobotsLastCheckedAt', 'Robots Last Checked At', 'UTC timestamp when robots.txt was last evaluated for this page.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dfb27878-2fa9-4a50-9bed-c38dc19af944' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'CrawlDelayMs')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dfb27878-2fa9-4a50-9bed-c38dc19af944', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'CrawlDelayMs', 'Crawl Delay Ms', 'Optional per-page crawl delay in milliseconds derived from robots.txt or site policy.', 'int', 4, 10, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4cd2bd47-8c49-4749-9d97-37247a80c90f' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'CrawlStatus')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4cd2bd47-8c49-4749-9d97-37247a80c90f', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'CrawlStatus', 'Crawl Status', 'Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused.', 'nvarchar', 60, 0, 0, FALSE, 'Pending', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '91c65a4a-363c-4556-8ae8-8cbf01213636' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'ConsecutiveFailureCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('91c65a4a-363c-4556-8ae8-8cbf01213636', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'ConsecutiveFailureCount', 'Consecutive Failure Count', 'Count of consecutive failed crawl attempts for backoff and alerting.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3d427fc2-7835-43eb-98c9-f8daac911630' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'LastCrawledAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3d427fc2-7835-43eb-98c9-f8daac911630', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'LastCrawledAt', 'Last Crawled At', 'UTC timestamp of the most recent crawl attempt regardless of outcome.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b2d50090-7464-4415-ba34-a8516bf69bb9' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'LastSuccessfulCrawlAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b2d50090-7464-4415-ba34-a8516bf69bb9', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'LastSuccessfulCrawlAt', 'Last Successful Crawl At', 'UTC timestamp of the most recent successful crawl run.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8b626db3-e432-4b53-b29c-7cd9f3126511' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'NextCrawlAfter')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b626db3-e432-4b53-b29c-7cd9f3126511', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'NextCrawlAfter', 'Next Crawl After', 'Earliest UTC timestamp when this page is eligible for its next scheduled crawl.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5ddce858-728b-4705-885d-fb45e994b812' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'LastError')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5ddce858-728b-4705-885d-fb45e994b812', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'LastError', 'Last Error', 'Summary of the most recent error encountered while crawling this page.', 'nvarchar', 2000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7ab66698-e96a-4120-a1d4-94bb6af7f492' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7ab66698-e96a-4120-a1d4-94bb6af7f492', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'IsActive', 'Is Active', 'Indicates whether this organization jobs page is active for monitoring.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '65c7cff0-a83a-4aa1-96f5-ed300116de75' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'Notes')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('65c7cff0-a83a-4aa1-96f5-ed300116de75', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'Notes', 'Notes', 'Optional administrative or classification notes about this careers page.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '46098e78-0118-43ce-80fa-d1fc9369dc6f' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('46098e78-0118-43ce-80fa-d1fc9369dc6f', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8ebdd766-1de3-4170-8e6f-3b555cbc82a3' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8ebdd766-1de3-4170-8e6f-3b555cbc82a3', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5cec7493-39c0-4acc-9bb2-b7b886541292' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5cec7493-39c0-4acc-9bb2-b7b886541292', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'ID', 'ID', 'Unique identifier for the person position change event.', 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ef9019c2-89e8-4aec-afa5-812160eb3811' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'IdempotencyKey')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ef9019c2-89e8-4aec-afa5-812160eb3811', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'IdempotencyKey', 'Idempotency Key', 'Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events.', 'nvarchar', 300, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '22cd19d2-6dd7-4f09-80fe-4fcbd6fbd2a7' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PositionChangeEventTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('22cd19d2-6dd7-4f09-80fe-4fcbd6fbd2a7', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PositionChangeEventTypeID', 'Position Change Event Type ID', 'Foreign key to PositionChangeEventType identifying the kind of transition.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '73662da5-ea8a-4a00-b351-fe2247f4ec59' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PositionChangeMatchMethodID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('73662da5-ea8a-4a00-b351-fe2247f4ec59', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PositionChangeMatchMethodID', 'Position Change Match Method ID', 'Foreign key to PositionChangeMatchMethod indicating how the Person record was matched.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fe7be02a-e984-4219-8d46-a4e04d5145dc' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'ExternalIdentityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fe7be02a-e984-4219-8d46-a4e04d5145dc', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'ExternalIdentityID', 'External Identity ID', 'Optional foreign key to ExternalIdentity when the person was matched through an external identity link.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd4d4d7d9-883a-451b-bfaf-58f59bac409c' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PersonID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d4d4d7d9-883a-451b-bfaf-58f59bac409c', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PersonID', 'Person ID', 'Foreign key to the Person whose position changed.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e960aa2c-9639-4e7c-a993-3bca25b10960' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PreviousOrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e960aa2c-9639-4e7c-a993-3bca25b10960', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PreviousOrganizationID', 'Previous Organization ID', 'Optional foreign key to the Person''s previous Organization.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '99142215-a964-415a-9fa1-516ed848eb36' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'NewOrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('99142215-a964-415a-9fa1-516ed848eb36', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'NewOrganizationID', 'New Organization ID', 'Optional foreign key to the Person''s new Organization.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'C70448F9-9792-41D7-A82C-784B66429D54', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f176fc85-7d8c-453f-ac17-a36d714be234' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PreviousTitle')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f176fc85-7d8c-453f-ac17-a36d714be234', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PreviousTitle', 'Previous Title', 'Person''s previous role title prior to this change.', 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ea7d1e56-ea7e-415b-976f-1c885e66bbf7' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'NewTitle')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ea7d1e56-ea7e-415b-976f-1c885e66bbf7', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'NewTitle', 'New Title', 'Person''s new role title after this change.', 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b419d67d-88a6-4935-aff7-5217b7814aa5' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'IsNewTopExecutive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b419d67d-88a6-4935-aff7-5217b7814aa5', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'IsNewTopExecutive', 'Is New Top Executive', 'True when the new position represents the destination organization''s top staff executive role.', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c284dfcd-bd1c-49a3-870c-38d47033b29d' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'EffectiveDate')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c284dfcd-bd1c-49a3-870c-38d47033b29d', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'EffectiveDate', 'Effective Date', 'Effective date of the position or employer change.', 'date', 3, 10, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '205ebae0-523a-46ab-82cd-f94cf888f6c6' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'MaxMeaningfulnessScore')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('205ebae0-523a-46ab-82cd-f94cf888f6c6', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'MaxMeaningfulnessScore', 'Max Meaningfulness Score', 'Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window.', 'decimal', 5, 3, 2, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ddeb770d-b471-41cf-8f5d-bd00ddd68571' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'MeaningfulActivityCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ddeb770d-b471-41cf-8f5d-bd00ddd68571', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'MeaningfulActivityCount', 'Meaningful Activity Count', 'Count of activities meeting the meaningfulness threshold within the warmth lookback window.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '12daa356-e9e6-454a-a7be-eb55ab3c5146' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'Priority')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('12daa356-e9e6-454a-a7be-eb55ab3c5146', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'Priority', 'Priority', 'Evaluated alert priority: Critical, High, Medium, or Low.', 'nvarchar', 40, 0, 0, FALSE, 'Medium', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ce691d69-b970-4ef5-bfc0-dd6c61304144' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'AlertStatus')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ce691d69-b970-4ef5-bfc0-dd6c61304144', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'AlertStatus', 'Alert Status', 'Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned.', 'nvarchar', 60, 0, 0, FALSE, 'Pending', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3e47cbc7-e8fd-4aea-a923-a053339d809e' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'TaskID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3e47cbc7-e8fd-4aea-a923-a053339d809e', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'TaskID', 'Task ID', 'Optional soft reference UUID to a downstream Task created for this position change alert.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f5dedc4a-8130-4342-a3a2-1bd7879ed4ab' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'StandingOrderSignalID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f5dedc4a-8130-4342-a3a2-1bd7879ed4ab', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'StandingOrderSignalID', 'Standing Order Signal ID', 'Optional correlation identifier for downstream standing-order or workflow signal dispatch.', 'nvarchar', 300, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '02b3ed3e-7294-4fb1-8e8b-6096406d3a99' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'DetectedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('02b3ed3e-7294-4fb1-8e8b-6096406d3a99', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'DetectedAt', 'Detected At', 'UTC timestamp when this position change event was detected and recorded.', 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f1427c60-782f-4d90-8b75-80eb42343a94' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f1427c60-782f-4d90-8b75-80eb42343a94', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8c9da16c-3947-4689-a25e-b306ded5a529' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8c9da16c-3947-4689-a25e-b306ded5a529', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

/* SQL text to sync entity unique keys (10 added, 0 updated, 0 removed) */
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    'f61861ff-53c0-43d5-8d05-b88b9f1459e4',
    '31EEF129-D563-4BE6-B3B7-D60001E3E563',
    'UQ_PositionChangeMatchMethod_Code',
    'Code',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '063b8af8-e62a-4078-ab0c-c42c5b0870b8',
    '31EEF129-D563-4BE6-B3B7-D60001E3E563',
    'UQ_PositionChangeMatchMethod_Name',
    'Name',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '8d250eaf-1596-4b4c-996e-d277ad342bd1',
    '3F3067AE-81F8-4D1C-8EEB-E8665E156C42',
    'UQ_PersonPositionChangeEvent_IdempotencyKey',
    'IdempotencyKey',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    'af2d1978-9ded-4c21-af33-eb26029d352f',
    '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
    'UQ_ExternalIdentityType_Code',
    'Code',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    'a231d45a-603e-4b72-87f7-2d2041ba57e0',
    '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
    'UQ_ExternalIdentityType_Name',
    'Name',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '0b93f82b-e04a-4e5a-8a32-26ed17dae6af',
    'A7F61B5A-D95A-46CD-A56F-E42938910805',
    'UQ_OrganizationJobsPage_Org_SeedURL',
    'OrganizationID,SeedURL',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '5375c9d4-de8e-4dda-a54e-19eddb612a91',
    'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
    'UQ_PositionChangeEventType_Code',
    'Code',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '96889213-dc3f-41a0-a4c2-c1f491a3053d',
    'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
    'UQ_PositionChangeEventType_Name',
    'Name',
    NULL
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    'c46c7aa3-5aba-4e8f-a123-a1d250b81cf1',
    'D01125CE-0CD2-46EC-BB47-47190C32D31C',
    'UQ_ExternalIdentity_Matched_Organization',
    'ExternalIdentityTypeID,ExternalID',
    '([OrganizationID] IS NOT NULL AND [MatchStatus]=N''Matched'')'
  );
INSERT INTO "__mj"."EntityUniqueKey" (
  "ID",
  "EntityID",
  "Name",
  "FieldNames",
  "FilterDefinition"
)
VALUES
  (
    '172e779f-a420-4359-8c40-02d61059edfb',
    'D01125CE-0CD2-46EC-BB47-47190C32D31C',
    'UQ_ExternalIdentity_Matched_Person',
    'ExternalIdentityTypeID,ExternalID',
    '([PersonID] IS NOT NULL AND [MatchStatus]=N''Matched'')'
  );
/* SQL text to sync entity indexes (20 added, 0 updated, 0 removed) */
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '5c0a2e1c-6990-496c-85ce-e9ab59c3397c',
  '31EEF129-D563-4BE6-B3B7-D60001E3E563',
  'PK_PositionChangeMatchMethod',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
      AND "existing"."Name" = 'PK_PositionChangeMatchMethod'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'bb460860-5ea8-414b-b2ff-63073d8553d6',
  "ei"."ID",
  '3AAB22E0-F955-4276-B2A2-CCF68F4B64A8',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
  AND "ei"."Name" = 'PK_PositionChangeMatchMethod'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '506ad5bb-6c48-438f-8270-758da8f23dbc',
  '31EEF129-D563-4BE6-B3B7-D60001E3E563',
  'UQ_PositionChangeMatchMethod_Code',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
      AND "existing"."Name" = 'UQ_PositionChangeMatchMethod_Code'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '223358fb-f9e8-4122-a831-28fb9fdd2f9b',
  "ei"."ID",
  '2DF7DCFC-BD59-4DB4-A5AD-4E41BED6A22F',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
  AND "ei"."Name" = 'UQ_PositionChangeMatchMethod_Code'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '6a008a1d-ceef-4720-89e6-75d240580469',
  '31EEF129-D563-4BE6-B3B7-D60001E3E563',
  'UQ_PositionChangeMatchMethod_Name',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
      AND "existing"."Name" = 'UQ_PositionChangeMatchMethod_Name'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '8684f9d2-6766-4a70-8d4a-e6ed06efdd35',
  "ei"."ID",
  'A75152B4-E537-499C-B8E8-752F61E5AE0A',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563'
  AND "ei"."Name" = 'UQ_PositionChangeMatchMethod_Name'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '44c94c4c-ff40-475a-8e6c-f29b09fd4f4e',
  '3F3067AE-81F8-4D1C-8EEB-E8665E156C42',
  'PK_PersonPositionChangeEvent',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'
      AND "existing"."Name" = 'PK_PersonPositionChangeEvent'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '3c288d78-e364-4483-a951-3d071df162bd',
  "ei"."ID",
  '5CEC7493-39C0-4ACC-9BB2-B7B886541292',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'
  AND "ei"."Name" = 'PK_PersonPositionChangeEvent'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '1a852962-bbc7-4a05-91d7-6e8404d7ed56',
  '3F3067AE-81F8-4D1C-8EEB-E8665E156C42',
  'UQ_PersonPositionChangeEvent_IdempotencyKey',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'
      AND "existing"."Name" = 'UQ_PersonPositionChangeEvent_IdempotencyKey'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '0dd92103-c5ed-43ab-98c1-5d5d9a26d910',
  "ei"."ID",
  'EF9019C2-89E8-4AEC-AFA5-812160EB3811',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'
  AND "ei"."Name" = 'UQ_PersonPositionChangeEvent_IdempotencyKey'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '7c83216c-ef6f-43e6-84e6-f91240f96b9b',
  '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
  'PK_ExternalIdentityType',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
      AND "existing"."Name" = 'PK_ExternalIdentityType'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'c506cd2d-7004-480b-b877-537584913d05',
  "ei"."ID",
  'B1EAA008-1318-46C3-8B41-EE5AACD3931E',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
  AND "ei"."Name" = 'PK_ExternalIdentityType'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'd822afde-6db0-4887-9950-239168a765ad',
  '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
  'UQ_ExternalIdentityType_Code',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
      AND "existing"."Name" = 'UQ_ExternalIdentityType_Code'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '4002f4ab-ae70-42f9-ace3-00f84b8dc467',
  "ei"."ID",
  '330A006D-41F9-41DF-983D-0A384BE103A1',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
  AND "ei"."Name" = 'UQ_ExternalIdentityType_Code'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '52a48f9c-61a0-4018-ad16-ca0140bd91ff',
  '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
  'UQ_ExternalIdentityType_Name',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
      AND "existing"."Name" = 'UQ_ExternalIdentityType_Name'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '3b56639d-f421-4a25-9a5c-1d3da6bcbfea',
  "ei"."ID",
  '6B4E7476-B37E-451E-B72D-F4DD5DDE7C59',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'
  AND "ei"."Name" = 'UQ_ExternalIdentityType_Name'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'c46a43a1-5e37-4e90-b8ad-89349dc9d0f0',
  'A7F61B5A-D95A-46CD-A56F-E42938910805',
  'PK_OrganizationJobsPage',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'
      AND "existing"."Name" = 'PK_OrganizationJobsPage'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'a5df008f-c981-458b-9512-a177ed83861b',
  "ei"."ID",
  '33A2C20D-7193-4A2C-B293-FD2340A12DFF',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'
  AND "ei"."Name" = 'PK_OrganizationJobsPage'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'c7c231c7-2536-448e-bb73-8d481183ae62',
  'A7F61B5A-D95A-46CD-A56F-E42938910805',
  'UQ_OrganizationJobsPage_Org_SeedURL',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'
      AND "existing"."Name" = 'UQ_OrganizationJobsPage_Org_SeedURL'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '1e6af4a4-b6f9-45fe-a575-d7c43b40f16f',
  "ei"."ID",
  '5C3F0B35-C082-4136-9795-FC585B9C7C18',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'
  AND "ei"."Name" = 'UQ_OrganizationJobsPage_Org_SeedURL'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '0ec7ff39-7d1d-4f13-8f61-dfc8abe92e50',
  "ei"."ID",
  'C5F2D770-B7E2-4362-B9C1-F60AF6A9CC1E',
  NULL,
  2,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'
  AND "ei"."Name" = 'UQ_OrganizationJobsPage_Org_SeedURL'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 2
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '141308b1-9551-4af5-914b-9959c403fdfd',
  'B354A808-15A3-4A7A-B58A-51B48BF1A37A',
  'PK_OrganizationJobCrawlRun',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'
      AND "existing"."Name" = 'PK_OrganizationJobCrawlRun'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '5a3a4645-4022-45e6-8ae9-7b4510250e2d',
  "ei"."ID",
  '2ED3FC37-EEE7-4F2F-84ED-3CA3A7666209',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'
  AND "ei"."Name" = 'PK_OrganizationJobCrawlRun'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '5dc4827c-a233-45dd-81ed-f71a98a67fb3',
  'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
  'PK_PositionChangeEventType',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
      AND "existing"."Name" = 'PK_PositionChangeEventType'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'd9cb06c1-700e-4661-b2b1-4460ddd300b4',
  "ei"."ID",
  'C13C7947-6D2A-49C8-BEE9-64623F4D8EFD',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
  AND "ei"."Name" = 'PK_PositionChangeEventType'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '629765ac-2f9c-4bac-8826-1260fe6606be',
  'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
  'UQ_PositionChangeEventType_Code',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
      AND "existing"."Name" = 'UQ_PositionChangeEventType_Code'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '4ba69bf0-057e-4ebd-b07f-eb90bdb466b3',
  "ei"."ID",
  '05B057A4-166C-46AC-A07F-BD80EB757370',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
  AND "ei"."Name" = 'UQ_PositionChangeEventType_Code'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'a1447ce7-dc9c-4a42-ace7-ab99c2de98d8',
  'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
  'UQ_PositionChangeEventType_Name',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
      AND "existing"."Name" = 'UQ_PositionChangeEventType_Name'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'b246d03d-c109-44bd-8a22-23ad8f33ed11',
  "ei"."ID",
  'F0330BB1-CF07-404C-85E9-66655FF0FE71',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'
  AND "ei"."Name" = 'UQ_PositionChangeEventType_Name'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  '99d2f2cc-8408-4eb8-9aec-901ab73db2ce',
  'D01125CE-0CD2-46EC-BB47-47190C32D31C',
  'IX_ExternalIdentity_OrganizationID',
  'BTree',
  'NONCLUSTERED',
  FALSE,
  FALSE,
  FALSE,
  '([OrganizationID] IS NOT NULL)',
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
      AND "existing"."Name" = 'IX_ExternalIdentity_OrganizationID'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '2774fa57-814d-45ac-8200-0d7c38be9389',
  "ei"."ID",
  '214F3F69-2CB6-4ABC-9344-F0D94820243E',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_OrganizationID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '75e4ef76-b63d-4f4b-8de6-ce91a592a07e',
  "ei"."ID",
  '358C05C8-C3E0-42D4-966C-9747CA51BF89',
  NULL,
  2,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_OrganizationID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 2
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '27ee753b-f43b-46d8-a317-fdd94f6674b2',
  "ei"."ID",
  '75DD007E-FEFE-4344-8D24-9F7D23AEDF56',
  NULL,
  3,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_OrganizationID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 3
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'b855707e-3c2b-49b5-8c7e-59813910ad7f',
  "ei"."ID",
  '81C5504D-D6D5-4218-99E1-D1567547B240',
  NULL,
  4,
  'Include',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_OrganizationID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 4
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '2cd9f0e0-8fbe-4591-90d8-0b0c55f53c8a',
  "ei"."ID",
  '7A9B2927-BDC8-4BB9-8241-E3A2B8830E94',
  NULL,
  5,
  'Include',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_OrganizationID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 5
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'ac6f4304-e77a-416e-be9f-9dfdba8d0919',
  'D01125CE-0CD2-46EC-BB47-47190C32D31C',
  'IX_ExternalIdentity_PersonID',
  'BTree',
  'NONCLUSTERED',
  FALSE,
  FALSE,
  FALSE,
  '([PersonID] IS NOT NULL)',
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
      AND "existing"."Name" = 'IX_ExternalIdentity_PersonID'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '6481031e-a6dc-43ad-b664-83a87dde64f5',
  "ei"."ID",
  '57C69789-38CE-4985-BE0A-6C67B45E1C85',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_PersonID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'a37fb70e-1b57-4851-912f-48ff1997a64a',
  "ei"."ID",
  '358C05C8-C3E0-42D4-966C-9747CA51BF89',
  NULL,
  2,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_PersonID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 2
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'b33c0e3b-e012-4f4c-ac34-9b28361c856f',
  "ei"."ID",
  '75DD007E-FEFE-4344-8D24-9F7D23AEDF56',
  NULL,
  3,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_PersonID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 3
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '40ae40d6-d1fe-426f-9e4d-c7cb635526b0',
  "ei"."ID",
  '81C5504D-D6D5-4218-99E1-D1567547B240',
  NULL,
  4,
  'Include',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_PersonID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 4
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '6e9a2086-ff80-47b9-a2e1-d44e7e69ec13',
  "ei"."ID",
  '7A9B2927-BDC8-4BB9-8241-E3A2B8830E94',
  NULL,
  5,
  'Include',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'IX_ExternalIdentity_PersonID'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 5
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'c8b1aa7e-62e8-4e75-a8f0-b986915b3059',
  'D01125CE-0CD2-46EC-BB47-47190C32D31C',
  'PK_ExternalIdentity',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
      AND "existing"."Name" = 'PK_ExternalIdentity'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'ee3f0e1a-da21-46bc-bb50-8b8572525685',
  "ei"."ID",
  '334BFFF2-F6EA-45F6-B090-47FB4303FEE0',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'PK_ExternalIdentity'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'e7c2a088-8266-405d-ace8-e8f035effd89',
  'D01125CE-0CD2-46EC-BB47-47190C32D31C',
  'UQ_ExternalIdentity_Matched_Organization',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  '([OrganizationID] IS NOT NULL AND [MatchStatus]=N''Matched'')',
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
      AND "existing"."Name" = 'UQ_ExternalIdentity_Matched_Organization'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '86cd6048-7548-4cdf-ad3d-fbf4e2159dd3',
  "ei"."ID",
  '358C05C8-C3E0-42D4-966C-9747CA51BF89',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'UQ_ExternalIdentity_Matched_Organization'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '362282f0-e42f-47c1-9b51-4c0133bd28e7',
  "ei"."ID",
  '81C5504D-D6D5-4218-99E1-D1567547B240',
  NULL,
  2,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'UQ_ExternalIdentity_Matched_Organization'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 2
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'b737930b-773f-4f9d-ae1c-8d148c0525c3',
  'D01125CE-0CD2-46EC-BB47-47190C32D31C',
  'UQ_ExternalIdentity_Matched_Person',
  'BTree',
  'NONCLUSTERED',
  TRUE,
  FALSE,
  FALSE,
  '([PersonID] IS NOT NULL AND [MatchStatus]=N''Matched'')',
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
      AND "existing"."Name" = 'UQ_ExternalIdentity_Matched_Person'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'a5bb0e1c-88ce-4386-9e5f-fbfa7fd7ca74',
  "ei"."ID",
  '358C05C8-C3E0-42D4-966C-9747CA51BF89',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'UQ_ExternalIdentity_Matched_Person'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  'c62fbc9b-3a73-497b-93d8-286585070c80',
  "ei"."ID",
  '81C5504D-D6D5-4218-99E1-D1567547B240',
  NULL,
  2,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'
  AND "ei"."Name" = 'UQ_ExternalIdentity_Matched_Person'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 2
  );
INSERT INTO "__mj"."EntityIndex" (
  "ID",
  "EntityID",
  "Name",
  "IndexType",
  "NativeType",
  "IsUnique",
  "IsPrimaryKey",
  "IsClustered",
  "FilterDefinition",
  "HasExpressions",
  "Source",
  "Status",
  "Description"
)
SELECT
  'afbcf703-2552-4c82-8792-cec1580da48b',
  'E79DE5F8-655A-4677-8AE9-457EA641C54F',
  'PK_OrganizationJobPosting',
  'BTree',
  'CLUSTERED',
  TRUE,
  TRUE,
  TRUE,
  NULL,
  FALSE,
  'Database',
  'Active',
  NULL
WHERE
  NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndex" AS "existing"
    WHERE
      "existing"."EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'
      AND "existing"."Name" = 'PK_OrganizationJobPosting'
  );
INSERT INTO "__mj"."EntityIndexField" (
  "ID",
  "EntityIndexID",
  "EntityFieldID",
  "Expression",
  "Sequence",
  "Role",
  "SortDirection"
)
SELECT
  '06c646dc-f3d9-4256-be01-f8994a24b738',
  "ei"."ID",
  '477EE5DF-B262-47B3-9E74-0D693B07818F',
  NULL,
  1,
  'Key',
  'ASC'
FROM "__mj"."EntityIndex" AS "ei"
WHERE
  "ei"."EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'
  AND "ei"."Name" = 'PK_OrganizationJobPosting'
  AND "ei"."Status" = 'Active'
  AND NOT EXISTS(
    SELECT
      1
    FROM "__mj"."EntityIndexField" AS "existingField"
    WHERE
      "existingField"."EntityIndexID" = "ei"."ID" AND "existingField"."Sequence" = 1
  );
/* SQL text to sync 3 entity field value row(s) for entity field ID 75DD007E-FEFE-4344-8D24-9F7D23AEDF56 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '2f76d5fd-36b7-4d0f-9cb5-99c7bf0467b8',
    '75DD007E-FEFE-4344-8D24-9F7D23AEDF56',
    1,
    'Matched',
    'Matched',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'f5e5566c-9837-4de4-acab-dc9b059b27fa',
    '75DD007E-FEFE-4344-8D24-9F7D23AEDF56',
    2,
    'NeedsReview',
    'NeedsReview',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '33c50a2c-e397-4a1a-9458-30ece767419e',
    '75DD007E-FEFE-4344-8D24-9F7D23AEDF56',
    3,
    'Rejected',
    'Rejected',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 75DD007E-FEFE-4344-8D24-9F7D23AEDF56 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '75DD007E-FEFE-4344-8D24-9F7D23AEDF56';
/* SQL text to sync 6 entity field value row(s) for entity field ID 68308D78-4228-4201-A455-7A666B3C0725 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '4f676cbe-e9c4-4c20-8fa7-fe3a70f507b5',
    '68308D78-4228-4201-A455-7A666B3C0725',
    1,
    'MemberJobBoard',
    'MemberJobBoard',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '2e4776f3-e09e-4411-978d-de065ade48cc',
    '68308D78-4228-4201-A455-7A666B3C0725',
    2,
    'NoCareersPage',
    'NoCareersPage',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'dc8d501c-be58-4e1e-b7d7-4511bc309e3a',
    '68308D78-4228-4201-A455-7A666B3C0725',
    3,
    'NotCareers',
    'NotCareers',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '45151de5-a346-4cc7-9330-aed9eddab99b',
    '68308D78-4228-4201-A455-7A666B3C0725',
    4,
    'OffSiteATS',
    'OffSiteATS',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd8caba32-b833-41e7-a7bc-6169cd63aba0',
    '68308D78-4228-4201-A455-7A666B3C0725',
    5,
    'OrgCareers',
    'OrgCareers',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a28c33de-3dc4-4806-bc6a-d687b3ba2f94',
    '68308D78-4228-4201-A455-7A666B3C0725',
    6,
    'Unclassified',
    'Unclassified',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 68308D78-4228-4201-A455-7A666B3C0725 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '68308D78-4228-4201-A455-7A666B3C0725';
/* SQL text to sync 4 entity field value row(s) for entity field ID FDBE1491-EBC1-4391-9C11-190386DDA326 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '00c96bac-0ab2-4e78-975e-b7fcac02bc1d',
    'FDBE1491-EBC1-4391-9C11-190386DDA326',
    1,
    'AutoDiscovered',
    'AutoDiscovered',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'f13e08dc-063b-4e66-ae4b-a4ad5b677498',
    'FDBE1491-EBC1-4391-9C11-190386DDA326',
    2,
    'ExternalDirectory',
    'ExternalDirectory',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '8a950d01-281c-48f1-9edb-fe90340e55c1',
    'FDBE1491-EBC1-4391-9C11-190386DDA326',
    3,
    'Manual',
    'Manual',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '86de8232-95ba-4fea-b78e-9bf298cbdc12',
    'FDBE1491-EBC1-4391-9C11-190386DDA326',
    4,
    'Sitemap',
    'Sitemap',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID FDBE1491-EBC1-4391-9C11-190386DDA326 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'FDBE1491-EBC1-4391-9C11-190386DDA326';
/* SQL text to sync 5 entity field value row(s) for entity field ID 28E0FC4B-E33F-4A79-9063-25FE50F35B5E */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '51b91427-1ecf-4663-a347-f15254351264',
    '28E0FC4B-E33F-4A79-9063-25FE50F35B5E',
    1,
    'Allowed',
    'Allowed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '742bdfd7-2145-44a2-82b4-c4cd07354bc0',
    '28E0FC4B-E33F-4A79-9063-25FE50F35B5E',
    2,
    'Disallowed',
    'Disallowed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '3e01ca30-be2b-4e21-a08f-3473955e08fb',
    '28E0FC4B-E33F-4A79-9063-25FE50F35B5E',
    3,
    'ServerError',
    'ServerError',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '255ce8f1-0297-4f1f-88dc-9d3ab13f54b1',
    '28E0FC4B-E33F-4A79-9063-25FE50F35B5E',
    4,
    'Unknown',
    'Unknown',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a1dfc7f9-4f50-4319-a67d-9de1238446db',
    '28E0FC4B-E33F-4A79-9063-25FE50F35B5E',
    5,
    'Unreachable',
    'Unreachable',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 28E0FC4B-E33F-4A79-9063-25FE50F35B5E */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '28E0FC4B-E33F-4A79-9063-25FE50F35B5E';
/* SQL text to sync 6 entity field value row(s) for entity field ID 4CD2BD47-8C49-4749-9D97-37247A80C90F */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'bc1c8679-cf05-4504-b06c-bb291e341899',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    1,
    'Active',
    'Active',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '4690c6b8-881e-46f6-b3c8-81fc9b9de398',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    2,
    'Failing',
    'Failing',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd1edaca8-68fb-4c25-b041-f2cd418f5550',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    3,
    'Paused',
    'Paused',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '332b766f-0604-4219-b972-007dce9d7407',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    4,
    'Pending',
    'Pending',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'f16d868f-f7e4-4fd0-a387-1c5be5b2663d',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    5,
    'QuarantinedMemberBoard',
    'QuarantinedMemberBoard',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b43c3248-60e1-4b8b-b355-e10f1f57a6a4',
    '4CD2BD47-8C49-4749-9D97-37247A80C90F',
    6,
    'RobotsBlocked',
    'RobotsBlocked',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 4CD2BD47-8C49-4749-9D97-37247A80C90F */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '4CD2BD47-8C49-4749-9D97-37247A80C90F';
/* SQL text to sync 4 entity field value row(s) for entity field ID F71156B9-7863-4858-8CBD-6211EC2FF592 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '6cb6ce61-fafd-431e-b842-fd8c01b047ab',
    'F71156B9-7863-4858-8CBD-6211EC2FF592',
    1,
    'Archived',
    'Archived',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '1f3a0532-e911-4563-9f2d-d03d83869420',
    'F71156B9-7863-4858-8CBD-6211EC2FF592',
    2,
    'Closed',
    'Closed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd0c6bbef-4bb4-4953-acbb-fc8ee6044409',
    'F71156B9-7863-4858-8CBD-6211EC2FF592',
    3,
    'Open',
    'Open',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'e94200c0-9cd2-48b4-b6f9-04c98ecc1624',
    'F71156B9-7863-4858-8CBD-6211EC2FF592',
    4,
    'RejectedMemberBoard',
    'RejectedMemberBoard',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID F71156B9-7863-4858-8CBD-6211EC2FF592 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'F71156B9-7863-4858-8CBD-6211EC2FF592';
/* SQL text to sync 4 entity field value row(s) for entity field ID 97EA1988-BAAF-437A-BD1F-005E371203C2 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '0c7408f7-73ac-4c06-98b5-5679286fbe9e',
    '97EA1988-BAAF-437A-BD1F-005E371203C2',
    1,
    'Hybrid',
    'Hybrid',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '33b87760-8857-41dd-97ad-1e9626026b1e',
    '97EA1988-BAAF-437A-BD1F-005E371203C2',
    2,
    'OnSite',
    'OnSite',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '24f4c1c9-56fa-4484-a896-8528c9910f94',
    '97EA1988-BAAF-437A-BD1F-005E371203C2',
    3,
    'Remote',
    'Remote',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'fcfa7868-c641-4001-92a1-6a3b9fc75318',
    '97EA1988-BAAF-437A-BD1F-005E371203C2',
    4,
    'Unknown',
    'Unknown',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 97EA1988-BAAF-437A-BD1F-005E371203C2 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '97EA1988-BAAF-437A-BD1F-005E371203C2';
/* SQL text to sync 5 entity field value row(s) for entity field ID C17DA461-A97A-4691-A5C8-72D059A141F3 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd5a0cc53-1b8f-4e33-a460-b8d4ae4277f8',
    'C17DA461-A97A-4691-A5C8-72D059A141F3',
    1,
    'ExplicitFilledNotice',
    'ExplicitFilledNotice',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'c2bdfff7-8e01-4c5b-8449-e29546ebc18d',
    'C17DA461-A97A-4691-A5C8-72D059A141F3',
    2,
    'ManualClose',
    'ManualClose',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'ff77e156-8756-4229-9b39-700ad5296f70',
    'C17DA461-A97A-4691-A5C8-72D059A141F3',
    3,
    'MemberBoardRejected',
    'MemberBoardRejected',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '03048e61-2a0b-4375-a5ff-963be37891c4',
    'C17DA461-A97A-4691-A5C8-72D059A141F3',
    4,
    'PageRemoved',
    'PageRemoved',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd09dbd9b-535b-48aa-b4a2-508404368902',
    'C17DA461-A97A-4691-A5C8-72D059A141F3',
    5,
    'TwoConsecutiveMisses',
    'TwoConsecutiveMisses',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID C17DA461-A97A-4691-A5C8-72D059A141F3 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'C17DA461-A97A-4691-A5C8-72D059A141F3';
/* SQL text to sync 6 entity field value row(s) for entity field ID F7196F94-5BCE-4BAB-B57F-C699CD865B4B */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '999ae788-0cf1-4882-9f0f-016ede82864d',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    1,
    'Completed',
    'Completed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a6e740f5-ef78-44e1-9d09-f580fe723971',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    2,
    'Failed',
    'Failed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '117acf12-1543-4ea0-ab2d-0ad643d14f94',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    3,
    'Partial',
    'Partial',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '98a8f839-5b45-4491-837b-8ff2a079be61',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    4,
    'QuarantinedMemberBoard',
    'QuarantinedMemberBoard',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '6329f3e7-c239-44c2-800c-dbafdf756720',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    5,
    'RobotsBlocked',
    'RobotsBlocked',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '4c5b2313-2767-48e0-9d77-314b486e88c3',
    'F7196F94-5BCE-4BAB-B57F-C699CD865B4B',
    6,
    'Running',
    'Running',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID F7196F94-5BCE-4BAB-B57F-C699CD865B4B */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B';
/* SQL text to sync 4 entity field value row(s) for entity field ID E243E81E-A0AD-4311-BC07-8BC19BA5B1D9 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'c79f75e7-dc0b-4811-83c4-afe252b9cef6',
    'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9',
    1,
    'Critical',
    'Critical',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '86a4238a-6961-4eba-aa63-07aa3e9ee808',
    'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9',
    2,
    'High',
    'High',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b0f3496d-441b-4d76-ad0b-b5c7ac210264',
    'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9',
    3,
    'Low',
    'Low',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '76d8e008-ecf7-4c8e-9eb5-2cdd5da4d6f8',
    'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9',
    4,
    'Medium',
    'Medium',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID E243E81E-A0AD-4311-BC07-8BC19BA5B1D9 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9';
/* SQL text to sync 4 entity field value row(s) for entity field ID 12DAA356-E9E6-454A-A7BE-EB55AB3C5146 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'e736b920-838e-4684-ae09-2bea4d4fefaf',
    '12DAA356-E9E6-454A-A7BE-EB55AB3C5146',
    1,
    'Critical',
    'Critical',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '79780b72-cebd-4690-85e9-53c411e229d4',
    '12DAA356-E9E6-454A-A7BE-EB55AB3C5146',
    2,
    'High',
    'High',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '38cfeb8e-1837-4351-8e36-d71890e82d5c',
    '12DAA356-E9E6-454A-A7BE-EB55AB3C5146',
    3,
    'Low',
    'Low',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '996fa27e-f9bb-424f-876d-50c5e42c75e8',
    '12DAA356-E9E6-454A-A7BE-EB55AB3C5146',
    4,
    'Medium',
    'Medium',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 12DAA356-E9E6-454A-A7BE-EB55AB3C5146 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '12DAA356-E9E6-454A-A7BE-EB55AB3C5146';
/* SQL text to sync 5 entity field value row(s) for entity field ID CE691D69-B970-4EF5-BFC0-DD6C61304144 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '20e44596-a581-4bb0-b121-f969de4855b4',
    'CE691D69-B970-4EF5-BFC0-DD6C61304144',
    1,
    'Actioned',
    'Actioned',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '0be26560-abd2-4855-b84b-a7d18fd37618',
    'CE691D69-B970-4EF5-BFC0-DD6C61304144',
    2,
    'Dismissed',
    'Dismissed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '538a104e-f3fd-4e57-93f9-d48c9a74058f',
    'CE691D69-B970-4EF5-BFC0-DD6C61304144',
    3,
    'Pending',
    'Pending',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '4c1892a1-e314-4c1e-8a96-5e1c5b963f64',
    'CE691D69-B970-4EF5-BFC0-DD6C61304144',
    4,
    'Suppressed',
    'Suppressed',
    'Check',
    NOW(),
    NOW()
  );
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "Source",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '692ff1b4-6934-4360-8ebb-c2de58923446',
    'CE691D69-B970-4EF5-BFC0-DD6C61304144',
    5,
    'TaskCreated',
    'TaskCreated',
    'Check',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID CE691D69-B970-4EF5-BFC0-DD6C61304144 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'CE691D69-B970-4EF5-BFC0-DD6C61304144';
/* Deterministic search-flag hygiene — seed name fields */
UPDATE "__mj"."EntityField" SET "IncludeInUserSearchAPI" = TRUE, "UserSearchPredicateAPI" = 'BeginsWith'
WHERE
  "ID" IN (
    SELECT
      "ranked"."ID"
    FROM (
      SELECT
        "f"."ID",
        ROW_NUMBER() OVER (PARTITION BY "f"."EntityID" ORDER BY "f"."Sequence", "f"."Name") AS "rn"
      FROM "__mj"."EntityField" AS "f"
      INNER JOIN "__mj"."Entity" AS "e"
        ON "e"."ID" = "f"."EntityID"
      WHERE
        LOWER("f"."Name") IN (
          'name',
          'title',
          'firstname',
          'lastname',
          'middlename',
          'displayname',
          'fullname',
          'label'
        )
        AND "f"."AutoUpdateIncludeInUserSearchAPI" = TRUE
        AND "f"."IncludeInUserSearchAPI" = FALSE
        AND COALESCE("f"."IsPrimaryKey", FALSE) = FALSE
        AND COALESCE("f"."IsVirtual", FALSE) = FALSE
        AND LOWER("f"."Type") IN ('nvarchar', 'varchar', 'char', 'nchar')
        AND COALESCE("f"."Length", 0) <> -1
        AND "e"."VirtualEntity" = FALSE
        AND "e"."AllowUserSearchAPI" = TRUE
        AND COALESCE("e"."FullTextSearchEnabled", FALSE) = FALSE
        AND NOT (
          (
            "e"."Name" = 'Logs' OR "e"."Name" LIKE '% Logs'
          )
          OR (
            "e"."Name" = 'Log' OR "e"."Name" LIKE '% Log'
          )
          OR (
            "e"."Name" = 'Runs' OR "e"."Name" LIKE '% Runs'
          )
          OR (
            "e"."Name" = 'Run' OR "e"."Name" LIKE '% Run'
          )
          OR (
            "e"."Name" = 'Run History' OR "e"."Name" LIKE '% Run History'
          )
          OR (
            "e"."Name" = 'Run Steps' OR "e"."Name" LIKE '% Run Steps'
          )
          OR (
            "e"."Name" = 'Run Messages' OR "e"."Name" LIKE '% Run Messages'
          )
          OR (
            "e"."Name" = 'Execution Logs' OR "e"."Name" LIKE '% Execution Logs'
          )
          OR (
            "e"."Name" = 'Details' OR "e"."Name" LIKE '% Details'
          )
          OR (
            "e"."Name" = 'Detail' OR "e"."Name" LIKE '% Detail'
          )
          OR (
            "e"."Name" = 'Lines' OR "e"."Name" LIKE '% Lines'
          )
          OR (
            "e"."Name" = 'Line' OR "e"."Name" LIKE '% Line'
          )
          OR (
            "e"."Name" = 'Items' OR "e"."Name" LIKE '% Items'
          )
          OR (
            "e"."Name" = 'Item' OR "e"."Name" LIKE '% Item'
          )
          OR (
            "e"."Name" = 'Steps' OR "e"."Name" LIKE '% Steps'
          )
          OR (
            "e"."Name" = 'Step' OR "e"."Name" LIKE '% Step'
          )
          OR (
            "e"."Name" = 'Params' OR "e"."Name" LIKE '% Params'
          )
          OR (
            "e"."Name" = 'Param' OR "e"."Name" LIKE '% Param'
          )
          OR (
            "e"."Name" = 'Mappings' OR "e"."Name" LIKE '% Mappings'
          )
          OR (
            "e"."Name" = 'Mapping' OR "e"."Name" LIKE '% Mapping'
          )
          OR (
            "e"."Name" = 'Audit'
            OR "e"."Name" LIKE 'Audit %'
            OR "e"."Name" LIKE '% Audit'
            OR "e"."Name" LIKE '% Audit %'
          )
          OR (
            "e"."Name" = 'Record Change'
            OR "e"."Name" LIKE 'Record Change %'
            OR "e"."Name" LIKE '% Record Change'
            OR "e"."Name" LIKE '% Record Change %'
          )
        )
        AND "e"."SchemaName" IN ('__mj_bizappscommon')
        AND NOT EXISTS(
          SELECT
            1
          FROM "__mj"."EntityField" AS "f2"
          WHERE
            "f2"."EntityID" = "e"."ID" AND "f2"."IncludeInUserSearchAPI" = TRUE
        )
    ) AS "ranked"
    WHERE
      "ranked"."rn" <= 3
  );
/* Deterministic search-flag hygiene — clear AllowUserSearchAPI */
UPDATE "__mj"."Entity" SET "AllowUserSearchAPI" = FALSE
WHERE
  "ID" IN (
    SELECT
      "e"."ID"
    FROM "__mj"."Entity" AS "e"
    WHERE
      "e"."AllowUserSearchAPI" = TRUE
      AND "e"."AutoUpdateAllowUserSearchAPI" = TRUE
      AND "e"."VirtualEntity" = FALSE
      AND COALESCE("e"."FullTextSearchEnabled", FALSE) = FALSE
      AND "e"."SchemaName" IN ('__mj_bizappscommon')
      AND NOT EXISTS(
        SELECT
          1
        FROM "__mj"."EntityField" AS "f2"
        WHERE
          "f2"."EntityID" = "e"."ID" AND "f2"."IncludeInUserSearchAPI" = TRUE
      )
  );
/* Create Entity Relationship: MJ_BizApps_Common: External Identity Types -> MJ_BizApps_Common: External Identities (One To Many via ExternalIdentityTypeID) */;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'dac5e1c5-85d7-4bbc-9762-c9ae1f82abc7' OR ("EntityID" = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND "RelatedEntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "RelatedEntityJoinField" = 'ExternalIdentityTypeID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dac5e1c5-85d7-4bbc-9762-c9ae1f82abc7', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'ExternalIdentityTypeID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'd0a7be61-48a6-4e20-8726-f3ee5df818ed' OR ("EntityID" = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND "RelatedEntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityJoinField" = 'JobFunctionID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d0a7be61-48a6-4e20-8726-f3ee5df818ed', 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'JobFunctionID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'cb203635-3eec-4137-8f7f-8bcefb4ab0b6' OR ("EntityID" = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'PositionChangeEventTypeID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cb203635-3eec-4137-8f7f-8bcefb4ab0b6', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PositionChangeEventTypeID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '64671e9d-bd85-4848-b8de-936edd49943d' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityJoinField" = 'RepostOfJobPostingID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('64671e9d-bd85-4848-b8de-936edd49943d', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'RepostOfJobPostingID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'ac2407d3-6618-4db1-90a5-4b5a21458ae4' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'ExternalIdentityID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ac2407d3-6618-4db1-90a5-4b5a21458ae4', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'ExternalIdentityID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '1c0d5854-dc30-46ee-9ca6-68289a6f2c5f' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityJoinField" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1c0d5854-dc30-46ee-9ca6-68289a6f2c5f', 'C70448F9-9792-41D7-A82C-784B66429D54', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'OrganizationID', 'One To Many', TRUE, TRUE, 6, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'cc0f5970-72d1-4c96-a91b-98b72366c397' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "RelatedEntityJoinField" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cc0f5970-72d1-4c96-a91b-98b72366c397', 'C70448F9-9792-41D7-A82C-784B66429D54', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'OrganizationID', 'One To Many', TRUE, TRUE, 7, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '011384af-443b-4cdc-9c72-70ad9a59450a' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "RelatedEntityJoinField" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('011384af-443b-4cdc-9c72-70ad9a59450a', 'C70448F9-9792-41D7-A82C-784B66429D54', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'OrganizationID', 'One To Many', TRUE, TRUE, 8, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'a3e73a53-b1a5-4927-8c3f-9a23e86e5ded' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "RelatedEntityJoinField" = 'OrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a3e73a53-b1a5-4927-8c3f-9a23e86e5ded', 'C70448F9-9792-41D7-A82C-784B66429D54', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'OrganizationID', 'One To Many', TRUE, TRUE, 9, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'c83591eb-09ec-4149-b30b-a94e953aef9e' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'PreviousOrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c83591eb-09ec-4149-b30b-a94e953aef9e', 'C70448F9-9792-41D7-A82C-784B66429D54', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PreviousOrganizationID', 'One To Many', TRUE, TRUE, 10, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'c1795e01-fcd7-4e58-8a63-956089448a56' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'NewOrganizationID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c1795e01-fcd7-4e58-8a63-956089448a56', 'C70448F9-9792-41D7-A82C-784B66429D54', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'NewOrganizationID', 'One To Many', TRUE, TRUE, 11, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '08c928fe-bc3d-40ef-af36-c26c2467305a' OR ("EntityID" = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND "RelatedEntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityJoinField" = 'SeniorityLevelID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('08c928fe-bc3d-40ef-af36-c26c2467305a', 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'SeniorityLevelID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'e5b0b858-2d32-4f65-b998-264c80b15c5c' OR ("EntityID" = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'PositionChangeMatchMethodID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e5b0b858-2d32-4f65-b998-264c80b15c5c', '31EEF129-D563-4BE6-B3B7-D60001E3E563', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PositionChangeMatchMethodID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '44396695-4bda-4dff-b5d3-ceab1a4e2561' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "RelatedEntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "RelatedEntityJoinField" = 'PersonID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('44396695-4bda-4dff-b5d3-ceab1a4e2561', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'PersonID', 'One To Many', TRUE, TRUE, 7, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'e6e696c7-edb8-4d07-9e88-b82276ebc9c1' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "RelatedEntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "RelatedEntityJoinField" = 'PersonID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e6e696c7-edb8-4d07-9e88-b82276ebc9c1', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PersonID', 'One To Many', TRUE, TRUE, 8, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '22f6e024-d406-4ea0-9da9-ac53c0964a8f' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "RelatedEntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "RelatedEntityJoinField" = 'OrganizationJobsPageID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('22f6e024-d406-4ea0-9da9-ac53c0964a8f', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'OrganizationJobsPageID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '5acc3938-2241-4f38-a106-6d697576a40b' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "RelatedEntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "RelatedEntityJoinField" = 'OrganizationJobsPageID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5acc3938-2241-4f38-a106-6d697576a40b', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'OrganizationJobsPageID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6e62241d-a177-453c-9f80-9b71d14d8875' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'Organization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6e62241d-a177-453c-9f80-9b71d14d8875', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'Organization', 'Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd814dc5a-2cc3-4fdf-b91f-84ccf681b01a' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'JobFunction')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d814dc5a-2cc3-4fdf-b91f-84ccf681b01a', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'JobFunction', 'Job Function', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c0a2db9d-cd2e-44d0-84c8-f92ca9778ec4' OR ("EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND "Name" = 'SeniorityLevel')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c0a2db9d-cd2e-44d0-84c8-f92ca9778ec4', 'E79DE5F8-655A-4677-8AE9-457EA641C54F' /* Entity: MJ_BizApps_Common: Organization Job Postings */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'), 'SeniorityLevel', 'Seniority Level', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '192e9939-3389-40f6-a5a5-d0d7e9087ae2' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'ExternalIdentityType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('192e9939-3389-40f6-a5a5-d0d7e9087ae2', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'ExternalIdentityType', 'External Identity Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '017d83b7-6e74-4d22-a13f-4d16156526b3' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'Person')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('017d83b7-6e74-4d22-a13f-4d16156526b3', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'Person', 'Person', NULL, 'nvarchar', 500, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6f9777d1-cb7c-4786-bfa7-36dca605645a' OR ("EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND "Name" = 'Organization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6f9777d1-cb7c-4786-bfa7-36dca605645a', 'D01125CE-0CD2-46EC-BB47-47190C32D31C' /* Entity: MJ_BizApps_Common: External Identities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'), 'Organization', 'Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8811dfcf-1576-4e91-b40c-cb0a79147cdb' OR ("EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND "Name" = 'Organization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8811dfcf-1576-4e91-b40c-cb0a79147cdb', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' /* Entity: MJ_BizApps_Common: Organization Job Crawl Runs */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'), 'Organization', 'Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'bdb133e8-1fb0-4927-a41b-b9c55d951b3b' OR ("EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND "Name" = 'Organization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('bdb133e8-1fb0-4927-a41b-b9c55d951b3b', 'A7F61B5A-D95A-46CD-A56F-E42938910805' /* Entity: MJ_BizApps_Common: Organization Jobs Pages */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'A7F61B5A-D95A-46CD-A56F-E42938910805'), 'Organization', 'Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a44c3e70-6243-4237-96c5-166b1fbb9110' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PositionChangeEventType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a44c3e70-6243-4237-96c5-166b1fbb9110', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PositionChangeEventType', 'Position Change Event Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'daa2f103-582f-4648-bee1-c901548e6444' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PositionChangeMatchMethod')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('daa2f103-582f-4648-bee1-c901548e6444', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PositionChangeMatchMethod', 'Position Change Match Method', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '39c42515-8925-4097-a732-38cada9b4fc0' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'Person')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('39c42515-8925-4097-a732-38cada9b4fc0', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'Person', 'Person', NULL, 'nvarchar', 500, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7f09994b-fc69-46d4-85aa-5c395ac7eace' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'PreviousOrganization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7f09994b-fc69-46d4-85aa-5c395ac7eace', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'PreviousOrganization', 'Previous Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3d14f729-35fd-4aa3-978f-bc59f740fb2d' OR ("EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND "Name" = 'NewOrganization')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3d14f729-35fd-4aa3-978f-bc59f740fb2d', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' /* Entity: MJ_BizApps_Common: Person Position Change Events */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'), 'NewOrganization', 'New Organization', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- ===================== CodeGen (native PG, baked) =====================

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivityTypeID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_type_id"
            ON "__mj_bizappscommon"."Activity" ("ActivityTypeID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ParentActivityID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_parent_activity_id"
            ON "__mj_bizappscommon"."Activity" ("ParentActivityID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'LoggedByUserID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_logged_by_user_id"
            ON "__mj_bizappscommon"."Activity" ("LoggedByUserID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'AddressID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_address_id"
            ON "__mj_bizappscommon"."Activity" ("AddressID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivitySyncConnectionID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_sync_connection_id"
            ON "__mj_bizappscommon"."Activity" ("ActivitySyncConnectionID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ArtifactID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_artifact_id"
            ON "__mj_bizappscommon"."Activity" ("ArtifactID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_hierarchy_meta
-- ============================================================

------------------------------------------------------------
----- HIERARCHY METADATA FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_hierarchy_meta"(
    p_record_id UUID,
    p_parent_id UUID
) RETURNS TABLE (
    "RootID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
) AS $$
    WITH RECURSIVE cte_ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS depth,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_record_id

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c.depth + 1 AS depth,
            '/' || p."ID"::TEXT || c.path AS path
        FROM
            "__mj_bizappscommon"."Activity" p
        INNER JOIN
            cte_ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c.depth < 100
    )
    SELECT
        a."ID" AS "RootID",
        a.depth::INTEGER AS "Depth",
        a.path::TEXT AS "Path",
        (ch.child_count = 0)::BOOLEAN AS "IsLeaf",
        ch.child_count AS "ChildCount"
    FROM
        cte_ancestors a
    CROSS JOIN LATERAL (
        SELECT COUNT(1)::INTEGER AS child_count
        FROM "__mj_bizappscommon"."Activity"
        WHERE "ParentActivityID" = p_record_id
    ) ch
    WHERE
        a."ParentActivityID" IS NULL OR p_parent_id IS NULL
    ORDER BY
        a.depth DESC
    LIMIT 1;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_descendants
-- ============================================================

------------------------------------------------------------
----- DESCENDANTS FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_descendants"(
    p_root_id UUID,
    p_max_depth INTEGER DEFAULT NULL
) RETURNS TABLE (
    "ID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
) AS $$
    WITH RECURSIVE cte_descendants AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS relative_depth,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_root_id

        UNION ALL

        SELECT
            c."ID",
            c."ParentActivityID",
            p.relative_depth + 1 AS relative_depth,
            p.path || c."ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity" c
        INNER JOIN
            cte_descendants p ON c."ParentActivityID" = p."ID"
        WHERE
            (p_max_depth IS NULL OR p.relative_depth < p_max_depth)
            AND p.relative_depth < 100
    )
    SELECT
        d."ID" AS "ID",
        d.relative_depth AS "Depth",
        d.path AS "Path",
        (NOT EXISTS (SELECT 1 FROM "__mj_bizappscommon"."Activity" WHERE "ParentActivityID" = d."ID"))::BOOLEAN AS "IsLeaf",
        (SELECT COUNT(1)::INTEGER FROM "__mj_bizappscommon"."Activity" WHERE "ParentActivityID" = d."ID") AS "ChildCount"
    FROM
        cte_descendants d;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_ancestors
-- ============================================================

------------------------------------------------------------
----- ANCESTORS FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_ancestors"(
    p_record_id UUID
) RETURNS TABLE (
    "ID" UUID,
    "LevelUp" INTEGER,
    "Path" TEXT
) AS $$
    WITH RECURSIVE cte_ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS level_up,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_record_id

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c.level_up + 1 AS level_up,
            '/' || p."ID"::TEXT || c.path AS path
        FROM
            "__mj_bizappscommon"."Activity" p
        INNER JOIN
            cte_ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c.level_up < 100
    )
    SELECT
        a."ID" AS "ID",
        a.level_up AS "LevelUp",
        a.path AS "Path"
    FROM
        cte_ancestors a;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_root_id
-- ============================================================

------------------------------------------------------------
----- ROOT ID FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_root_id"(
    p_record_id UUID,
    p_parent_id UUID
) RETURNS UUID AS $$
    WITH RECURSIVE cte_root_parent AS (
        -- Anchor: Start from p_parent_id if not null, otherwise start from p_record_id
        SELECT
            "ID",
            "ParentActivityID",
            "ID" AS root_parent_id,
            0 AS depth
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = COALESCE(p_parent_id, p_record_id)

        UNION ALL

        -- Recursive: Keep going up the hierarchy
        SELECT
            c."ID",
            c."ParentActivityID",
            c."ID" AS root_parent_id,
            p.depth + 1 AS depth
        FROM
            "__mj_bizappscommon"."Activity" c
        INNER JOIN
            cte_root_parent p ON c."ID" = p."ParentActivityID"
        WHERE
            p.depth < 100  -- Prevent infinite loops
    )
    SELECT root_parent_id
    FROM cte_root_parent
    WHERE "ParentActivityID" IS NULL
    ORDER BY root_parent_id
    LIMIT 1;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: vwActivities
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activities
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Activity
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivities"
AS
SELECT
    a.*,
    mjBizAppsCommonActivityType_ActivityTypeID."Name" AS "ActivityType",
    MJUser_LoggedByUserID."Name" AS "LoggedByUser",
    mjBizAppsCommonAddress_AddressID."DisplayName" AS "Address",
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    MJArtifact_ArtifactID."Name" AS "Artifact",
    hier_ParentActivityID."RootID" AS "RootParentActivityID",
    hier_ParentActivityID."Depth" AS "ParentActivityIDDepth",
    hier_ParentActivityID."Path" AS "ParentActivityIDPath",
    hier_ParentActivityID."IsLeaf" AS "ParentActivityIDIsLeaf",
    hier_ParentActivityID."ChildCount" AS "ParentActivityIDChildCount"
FROM
    "__mj_bizappscommon"."Activity" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    "a"."ActivityTypeID" = mjBizAppsCommonActivityType_ActivityTypeID."ID"
LEFT OUTER JOIN
    "__mj"."User" AS MJUser_LoggedByUserID
  ON
    "a"."LoggedByUserID" = MJUser_LoggedByUserID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Address" AS mjBizAppsCommonAddress_AddressID
  ON
    "a"."AddressID" = mjBizAppsCommonAddress_AddressID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
LEFT OUTER JOIN
    "__mj"."Artifact" AS MJArtifact_ArtifactID
  ON
    "a"."ArtifactID" = MJArtifact_ArtifactID."ID"

LEFT JOIN LATERAL "__mj_bizappscommon"."fn_activity_parent_activity_id_get_hierarchy_meta"(a."ID", a."ParentActivityID") AS hier_ParentActivityID ON true
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwActivities'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwActivities', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwActivities'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwActivities');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivities'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivities'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivities" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwActivities', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwActivities'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwActivities');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivities" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivities" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivities" FROM "cdp_Integration"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivities" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Integration"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_UI"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."Activity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwActivities'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_UI"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivity"(
    p_id UUID DEFAULT NULL,
    p_activitytypeid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore decimal(4, 3) DEFAULT NULL,
    p_artifactid_clear boolean DEFAULT false,
    p_artifactid UUID DEFAULT NULL,
    p_isautoreply BOOLEAN DEFAULT NULL,
    p_icaluid_clear boolean DEFAULT false,
    p_icaluid varchar(255) DEFAULT NULL,
    p_meaningfulnessscore_clear boolean DEFAULT false,
    p_meaningfulnessscore decimal(3, 2) DEFAULT NULL,
    p_meaningfulnessscoredat_clear boolean DEFAULT false,
    p_meaningfulnessscoredat TIMESTAMPTZ DEFAULT NULL,
    p_meaningfulnessreason_clear boolean DEFAULT false,
    p_meaningfulnessreason varchar(250) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Activity"
        (
            "ID",
            "ActivityTypeID",
                "StartedAt",
                "EndedAt",
                "Title",
                "Description",
                "Direction",
                "Status",
                "Outcome",
                "Visibility",
                "Source",
                "SourceSystem",
                "ExternalID",
                "ExternalThreadID",
                "ParentActivityID",
                "LoggedByUserID",
                "Location",
                "AddressID",
                "ActivitySyncConnectionID",
                "Details",
                "SentimentScore",
                "ArtifactID",
                "IsAutoReply",
                "ICalUID",
                "MeaningfulnessScore",
                "MeaningfulnessScoredAt",
                "MeaningfulnessReason"
        )
    VALUES
        (
            v_new_id,
            p_activitytypeid,
                p_startedat,
                CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, NULL) END,
                p_title,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                p_direction,
                COALESCE(p_status, 'Logged'),
                CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, NULL) END,
                COALESCE(p_visibility, 'Internal'),
                COALESCE(p_source, 'Manual'),
                CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, NULL) END,
                CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, NULL) END,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, NULL) END,
                p_loggedbyuserid,
                CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, NULL) END,
                CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, NULL) END,
                CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, NULL) END,
                CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, NULL) END,
                CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, NULL) END,
                CASE WHEN p_artifactid_clear = true THEN NULL ELSE COALESCE(p_artifactid, NULL) END,
                COALESCE(p_isautoreply, FALSE),
                CASE WHEN p_icaluid_clear = true THEN NULL ELSE COALESCE(p_icaluid, NULL) END,
                CASE WHEN p_meaningfulnessscore_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessscore, NULL) END,
                CASE WHEN p_meaningfulnessscoredat_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessscoredat, NULL) END,
                CASE WHEN p_meaningfulnessreason_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessreason, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateActivity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."Activity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_UI"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_UI"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_UI"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivity"(
    p_id UUID,
    p_activitytypeid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore decimal(4, 3) DEFAULT NULL,
    p_artifactid_clear boolean DEFAULT false,
    p_artifactid UUID DEFAULT NULL,
    p_isautoreply BOOLEAN DEFAULT NULL,
    p_icaluid_clear boolean DEFAULT false,
    p_icaluid varchar(255) DEFAULT NULL,
    p_meaningfulnessscore_clear boolean DEFAULT false,
    p_meaningfulnessscore decimal(3, 2) DEFAULT NULL,
    p_meaningfulnessscoredat_clear boolean DEFAULT false,
    p_meaningfulnessscoredat TIMESTAMPTZ DEFAULT NULL,
    p_meaningfulnessreason_clear boolean DEFAULT false,
    p_meaningfulnessreason varchar(250) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Activity"
    SET
        "ActivityTypeID" = COALESCE(p_activitytypeid, "ActivityTypeID"),
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "EndedAt" = CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, "EndedAt") END,
        "Title" = COALESCE(p_title, "Title"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Direction" = COALESCE(p_direction, "Direction"),
        "Status" = COALESCE(p_status, "Status"),
        "Outcome" = CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, "Outcome") END,
        "Visibility" = COALESCE(p_visibility, "Visibility"),
        "Source" = COALESCE(p_source, "Source"),
        "SourceSystem" = CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, "SourceSystem") END,
        "ExternalID" = CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, "ExternalID") END,
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "ParentActivityID" = CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, "ParentActivityID") END,
        "LoggedByUserID" = COALESCE(p_loggedbyuserid, "LoggedByUserID"),
        "Location" = CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, "Location") END,
        "AddressID" = CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, "AddressID") END,
        "ActivitySyncConnectionID" = CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID") END,
        "Details" = CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, "Details") END,
        "SentimentScore" = CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, "SentimentScore") END,
        "ArtifactID" = CASE WHEN p_artifactid_clear = true THEN NULL ELSE COALESCE(p_artifactid, "ArtifactID") END,
        "IsAutoReply" = COALESCE(p_isautoreply, "IsAutoReply"),
        "ICalUID" = CASE WHEN p_icaluid_clear = true THEN NULL ELSE COALESCE(p_icaluid, "ICalUID") END,
        "MeaningfulnessScore" = CASE WHEN p_meaningfulnessscore_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessscore, "MeaningfulnessScore") END,
        "MeaningfulnessScoredAt" = CASE WHEN p_meaningfulnessscoredat_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessscoredat, "MeaningfulnessScoredAt") END,
        "MeaningfulnessReason" = CASE WHEN p_meaningfulnessreason_clear = true THEN NULL ELSE COALESCE(p_meaningfulnessreason, "MeaningfulnessReason") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateActivity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."Activity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."Activity" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "ActivityTypeID", "StartedAt", "EndedAt", "Title", "Description", "Direction", "Status", "Outcome", "Visibility", "Source", "SourceSystem", "ExternalID", "ExternalThreadID", "ParentActivityID", "LoggedByUserID", "Location", "AddressID", "ActivitySyncConnectionID", "Details", "SentimentScore", "ArtifactID", "IsAutoReply", "ICalUID", "MeaningfulnessScore", "MeaningfulnessScoredAt", "MeaningfulnessReason") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "ActivityTypeID", "StartedAt", "EndedAt", "Title", "Description", "Direction", "Status", "Outcome", "Visibility", "Source", "SourceSystem", "ExternalID", "ExternalThreadID", "ParentActivityID", "LoggedByUserID", "Location", "AddressID", "ActivitySyncConnectionID", "Details", "SentimentScore", "ArtifactID", "IsAutoReply", "ICalUID", "MeaningfulnessScore", "MeaningfulnessScoredAt", "MeaningfulnessReason") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity" ON "__mj_bizappscommon"."Activity";

CREATE TRIGGER "trg_update_activity"
BEFORE UPDATE ON "__mj_bizappscommon"."Activity"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivity"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."Activity"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteActivity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."Activity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."Activity" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Activity" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ActivitySyncRunDetail'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivitySyncRunID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_run_id"
            ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRunID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ActivitySyncRunDetail'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivitySyncRuleID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_rule_id"
            ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRuleID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ActivitySyncRunDetail'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivitySyncExclusionID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_exclusi"
            ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncExclusionID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ActivitySyncRunDetail'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivityID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_id"
            ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivityID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ActivitySyncRunDetail'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'EncryptionKeyID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_encryption_key_id"
            ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("EncryptionKeyID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: vwActivitySyncRunDetails
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Run Details
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRunDetail
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRunDetails"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."Name" AS "ActivitySyncRule",
    MJEncryptionKey_EncryptionKeyID."Name" AS "EncryptionKey"
FROM
    "__mj_bizappscommon"."ActivitySyncRunDetail" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncRule" AS mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID
  ON
    "a"."ActivitySyncRuleID" = mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."ID"
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_EncryptionKeyID
  ON
    "a"."EncryptionKeyID" = MJEncryptionKey_EncryptionKeyID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwActivitySyncRunDetails'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwActivitySyncRunDetails', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwActivitySyncRunDetails'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwActivitySyncRunDetails');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRunDetails'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRunDetails'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRunDetails" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwActivitySyncRunDetails', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwActivitySyncRunDetails'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwActivitySyncRunDetails');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivitySyncRunDetails" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivitySyncRunDetails" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivitySyncRunDetails" FROM "cdp_Integration"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwActivitySyncRunDetails" FROM "cdp_Developer"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_Developer"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE SELECT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE SELECT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "__mj_CreatedAt", "__mj_UpdatedAt") ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwActivitySyncRunDetails'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spCreateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail"(
    p_id UUID DEFAULT NULL,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL,
    p_icaluid_clear boolean DEFAULT false,
    p_icaluid varchar(255) DEFAULT NULL
) RETURNS TABLE("ID" UUID, "__mj_CreatedAt" TIMESTAMPTZ, "__mj_UpdatedAt" TIMESTAMPTZ) AS $$
#variable_conflict use_column
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRunDetail"
        (
            "ID",
            "ActivitySyncRunID",
                "ExternalID",
                "ExternalThreadID",
                "OccurredAt",
                "Decision",
                "DecidedByStage",
                "ActivitySyncRuleID",
                "ActivitySyncExclusionID",
                "Reason",
                "Confidence",
                "AIPromptRunID",
                "ActivityID",
                "CapturedContent",
                "EncryptionKeyID",
                "ICalUID"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncrunid,
                p_externalid,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, NULL) END,
                p_decision,
                CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, NULL) END,
                CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, NULL) END,
                CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, NULL) END,
                CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, NULL) END,
                CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, NULL) END,
                CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, NULL) END,
                CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, NULL) END,
                CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, NULL) END,
                CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, NULL) END,
                CASE WHEN p_icaluid_clear = true THEN NULL ELSE COALESCE(p_icaluid, NULL) END
        )
    ;

    RETURN QUERY
    SELECT "ID", "__mj_CreatedAt", "__mj_UpdatedAt" FROM "__mj_bizappscommon"."ActivitySyncRunDetail"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateActivitySyncRunDetail'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "__mj_CreatedAt", "__mj_UpdatedAt") ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "__mj_CreatedAt", "__mj_UpdatedAt") ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spUpdateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail"(
    p_id UUID,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL,
    p_icaluid_clear boolean DEFAULT false,
    p_icaluid varchar(255) DEFAULT NULL
) RETURNS TABLE("ID" UUID, "__mj_CreatedAt" TIMESTAMPTZ, "__mj_UpdatedAt" TIMESTAMPTZ) AS $$
#variable_conflict use_column
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRunDetail"
    SET
        "ActivitySyncRunID" = COALESCE(p_activitysyncrunid, "ActivitySyncRunID"),
        "ExternalID" = COALESCE(p_externalid, "ExternalID"),
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "OccurredAt" = CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, "OccurredAt") END,
        "Decision" = COALESCE(p_decision, "Decision"),
        "DecidedByStage" = CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, "DecidedByStage") END,
        "ActivitySyncRuleID" = CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, "ActivitySyncRuleID") END,
        "ActivitySyncExclusionID" = CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, "ActivitySyncExclusionID") END,
        "Reason" = CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, "Reason") END,
        "Confidence" = CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, "Confidence") END,
        "AIPromptRunID" = CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, "AIPromptRunID") END,
        "ActivityID" = CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, "ActivityID") END,
        "CapturedContent" = CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, "CapturedContent") END,
        "EncryptionKeyID" = CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, "EncryptionKeyID") END,
        "ICalUID" = CASE WHEN p_icaluid_clear = true THEN NULL ELSE COALESCE(p_icaluid, "ICalUID") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT "ID", "__mj_CreatedAt", "__mj_UpdatedAt" FROM "__mj_bizappscommon"."ActivitySyncRunDetail"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateActivitySyncRunDetail'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_Integration');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "__mj_CreatedAt", "__mj_UpdatedAt", "ActivitySyncRunID", "ExternalID", "ExternalThreadID", "OccurredAt", "Decision", "DecidedByStage", "ActivitySyncRuleID", "ActivitySyncExclusionID", "Reason", "Confidence", "AIPromptRunID", "ActivityID", "CapturedContent", "EncryptionKeyID", "ICalUID") ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRunDetail table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_run_detail" ON "__mj_bizappscommon"."ActivitySyncRunDetail";

CREATE TRIGGER "trg_update_activity_sync_run_detail"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRunDetail"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spDeleteActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRunDetail"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteActivitySyncRunDetail'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_Integration');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ActivitySyncRunDetail" TO "cdp_Developer"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identities
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ExternalIdentity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ExternalIdentityTypeID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_external_identity_external_identity_type_id"
            ON "__mj_bizappscommon"."ExternalIdentity" ("ExternalIdentityTypeID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ExternalIdentity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'PersonID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_external_identity_person_id"
            ON "__mj_bizappscommon"."ExternalIdentity" ("PersonID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'ExternalIdentity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_external_identity_organization_id"
            ON "__mj_bizappscommon"."ExternalIdentity" ("OrganizationID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identities
-- Item: vwExternalIdentities
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: External Identities
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ExternalIdentity
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwExternalIdentities"
AS
SELECT
    e.*,
    mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID."Name" AS "ExternalIdentityType",
    mjBizAppsCommonPerson_PersonID."DisplayName" AS "Person",
    mjBizAppsCommonOrganization_OrganizationID."Name" AS "Organization"
FROM
    "__mj_bizappscommon"."ExternalIdentity" AS e
LEFT OUTER JOIN
    "__mj_bizappscommon"."ExternalIdentityType" AS mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID
  ON
    "e"."ExternalIdentityTypeID" = mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_PersonID
  ON
    "e"."PersonID" = mjBizAppsCommonPerson_PersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_OrganizationID
  ON
    "e"."OrganizationID" = mjBizAppsCommonOrganization_OrganizationID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwExternalIdentities'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwExternalIdentities', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwExternalIdentities'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwExternalIdentities');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwExternalIdentities'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwExternalIdentities'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwExternalIdentities" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwExternalIdentities', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwExternalIdentities'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwExternalIdentities');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentities" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentities" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentities" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentities" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentities" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentities" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentities" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwExternalIdentities'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identities
-- Item: spCreateExternalIdentity
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ExternalIdentity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateExternalIdentity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateExternalIdentity"(
    p_id UUID DEFAULT NULL,
    p_externalidentitytypeid UUID DEFAULT NULL,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_organizationid_clear boolean DEFAULT false,
    p_organizationid UUID DEFAULT NULL,
    p_externalid varchar(255) DEFAULT NULL,
    p_externalurl_clear boolean DEFAULT false,
    p_externalurl varchar(1000) DEFAULT NULL,
    p_matchstatus varchar(30) DEFAULT NULL,
    p_matchconfidence_clear boolean DEFAULT false,
    p_matchconfidence decimal(5, 4) DEFAULT NULL,
    p_lastenrichedat_clear boolean DEFAULT false,
    p_lastenrichedat TIMESTAMPTZ DEFAULT NULL,
    p_rawmetadatajson_clear boolean DEFAULT false,
    p_rawmetadatajson TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwExternalIdentities" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ExternalIdentity"
        (
            "ID",
            "ExternalIdentityTypeID",
                "PersonID",
                "OrganizationID",
                "ExternalID",
                "ExternalURL",
                "MatchStatus",
                "MatchConfidence",
                "LastEnrichedAt",
                "RawMetadataJSON"
        )
    VALUES
        (
            v_new_id,
            p_externalidentitytypeid,
                CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, NULL) END,
                CASE WHEN p_organizationid_clear = true THEN NULL ELSE COALESCE(p_organizationid, NULL) END,
                p_externalid,
                CASE WHEN p_externalurl_clear = true THEN NULL ELSE COALESCE(p_externalurl, NULL) END,
                COALESCE(p_matchstatus, 'Matched'),
                CASE WHEN p_matchconfidence_clear = true THEN NULL ELSE COALESCE(p_matchconfidence, NULL) END,
                CASE WHEN p_lastenrichedat_clear = true THEN NULL ELSE COALESCE(p_lastenrichedat, NULL) END,
                CASE WHEN p_rawmetadatajson_clear = true THEN NULL ELSE COALESCE(p_rawmetadatajson, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwExternalIdentities"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateExternalIdentity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identities
-- Item: spUpdateExternalIdentity
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ExternalIdentity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateExternalIdentity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentity"(
    p_id UUID,
    p_externalidentitytypeid UUID DEFAULT NULL,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_organizationid_clear boolean DEFAULT false,
    p_organizationid UUID DEFAULT NULL,
    p_externalid varchar(255) DEFAULT NULL,
    p_externalurl_clear boolean DEFAULT false,
    p_externalurl varchar(1000) DEFAULT NULL,
    p_matchstatus varchar(30) DEFAULT NULL,
    p_matchconfidence_clear boolean DEFAULT false,
    p_matchconfidence decimal(5, 4) DEFAULT NULL,
    p_lastenrichedat_clear boolean DEFAULT false,
    p_lastenrichedat TIMESTAMPTZ DEFAULT NULL,
    p_rawmetadatajson_clear boolean DEFAULT false,
    p_rawmetadatajson TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwExternalIdentities" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ExternalIdentity"
    SET
        "ExternalIdentityTypeID" = COALESCE(p_externalidentitytypeid, "ExternalIdentityTypeID"),
        "PersonID" = CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, "PersonID") END,
        "OrganizationID" = CASE WHEN p_organizationid_clear = true THEN NULL ELSE COALESCE(p_organizationid, "OrganizationID") END,
        "ExternalID" = COALESCE(p_externalid, "ExternalID"),
        "ExternalURL" = CASE WHEN p_externalurl_clear = true THEN NULL ELSE COALESCE(p_externalurl, "ExternalURL") END,
        "MatchStatus" = COALESCE(p_matchstatus, "MatchStatus"),
        "MatchConfidence" = CASE WHEN p_matchconfidence_clear = true THEN NULL ELSE COALESCE(p_matchconfidence, "MatchConfidence") END,
        "LastEnrichedAt" = CASE WHEN p_lastenrichedat_clear = true THEN NULL ELSE COALESCE(p_lastenrichedat, "LastEnrichedAt") END,
        "RawMetadataJSON" = CASE WHEN p_rawmetadatajson_clear = true THEN NULL ELSE COALESCE(p_rawmetadatajson, "RawMetadataJSON") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwExternalIdentities"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateExternalIdentity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "ExternalIdentityTypeID", "PersonID", "OrganizationID", "ExternalID", "ExternalURL", "MatchStatus", "MatchConfidence", "LastEnrichedAt", "RawMetadataJSON") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "ExternalIdentityTypeID", "PersonID", "OrganizationID", "ExternalID", "ExternalURL", "MatchStatus", "MatchConfidence", "LastEnrichedAt", "RawMetadataJSON") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ExternalIdentity table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_external_identity"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_external_identity" ON "__mj_bizappscommon"."ExternalIdentity";

CREATE TRIGGER "trg_update_external_identity"
BEFORE UPDATE ON "__mj_bizappscommon"."ExternalIdentity"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_external_identity"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identities
-- Item: spDeleteExternalIdentity
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ExternalIdentity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteExternalIdentity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentity"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ExternalIdentity"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteExternalIdentity'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentity" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentity" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identity Types
-- Item: Index for Foreign Keys
-- ============================================================


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identity Types
-- Item: vwExternalIdentityTypes
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: External Identity Types
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ExternalIdentityType
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwExternalIdentityTypes"
AS
SELECT
    e.*
FROM
    "__mj_bizappscommon"."ExternalIdentityType" AS e
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwExternalIdentityTypes'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwExternalIdentityTypes', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwExternalIdentityTypes'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwExternalIdentityTypes');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwExternalIdentityTypes'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwExternalIdentityTypes'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwExternalIdentityTypes" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwExternalIdentityTypes', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwExternalIdentityTypes'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwExternalIdentityTypes');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentityTypes" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentityTypes" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentityTypes" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwExternalIdentityTypes" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentityTypes" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentityTypes" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwExternalIdentityTypes" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwExternalIdentityTypes'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identity Types
-- Item: spCreateExternalIdentityType
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ExternalIdentityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateExternalIdentityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateExternalIdentityType"(
    p_id UUID DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_baseurl_clear boolean DEFAULT false,
    p_baseurl varchar(500) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwExternalIdentityTypes" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ExternalIdentityType"
        (
            "ID",
            "Name",
                "Code",
                "Description",
                "DriverClass",
                "BaseURL",
                "IconClass",
                "IsActive"
        )
    VALUES
        (
            v_new_id,
            p_name,
                p_code,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, NULL) END,
                CASE WHEN p_baseurl_clear = true THEN NULL ELSE COALESCE(p_baseurl, NULL) END,
                CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, NULL) END,
                COALESCE(p_isactive, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwExternalIdentityTypes"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateExternalIdentityType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identity Types
-- Item: spUpdateExternalIdentityType
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ExternalIdentityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateExternalIdentityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentityType"(
    p_id UUID,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_baseurl_clear boolean DEFAULT false,
    p_baseurl varchar(500) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwExternalIdentityTypes" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ExternalIdentityType"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "Code" = COALESCE(p_code, "Code"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "DriverClass" = CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, "DriverClass") END,
        "BaseURL" = CASE WHEN p_baseurl_clear = true THEN NULL ELSE COALESCE(p_baseurl, "BaseURL") END,
        "IconClass" = CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, "IconClass") END,
        "IsActive" = COALESCE(p_isactive, "IsActive"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwExternalIdentityTypes"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateExternalIdentityType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "DriverClass", "BaseURL", "IconClass", "IsActive") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "DriverClass", "BaseURL", "IconClass", "IsActive") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ExternalIdentityType table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_external_identity_type"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_external_identity_type" ON "__mj_bizappscommon"."ExternalIdentityType";

CREATE TRIGGER "trg_update_external_identity_type"
BEFORE UPDATE ON "__mj_bizappscommon"."ExternalIdentityType"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_external_identity_type"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: External Identity Types
-- Item: spDeleteExternalIdentityType
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ExternalIdentityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteExternalIdentityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentityType"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ExternalIdentityType"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteExternalIdentityType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."ExternalIdentityType" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobCrawlRun'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_crawl_run_organization_id"
            ON "__mj_bizappscommon"."OrganizationJobCrawlRun" ("OrganizationID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobCrawlRun'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationJobsPageID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_crawl_run_organization_jobs_p"
            ON "__mj_bizappscommon"."OrganizationJobCrawlRun" ("OrganizationJobsPageID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: vwOrganizationJobCrawlRuns
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Job Crawl Runs
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  OrganizationJobCrawlRun
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwOrganizationJobCrawlRuns"
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID."Name" AS "Organization"
FROM
    "__mj_bizappscommon"."OrganizationJobCrawlRun" AS o
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_OrganizationID
  ON
    "o"."OrganizationID" = mjBizAppsCommonOrganization_OrganizationID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwOrganizationJobCrawlRuns'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobCrawlRuns', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobCrawlRuns'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobCrawlRuns');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwOrganizationJobCrawlRuns'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwOrganizationJobCrawlRuns'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobCrawlRuns', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobCrawlRuns'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobCrawlRuns');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwOrganizationJobCrawlRuns'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spCreateOrganizationJobCrawlRun
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR OrganizationJobCrawlRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateOrganizationJobCrawlRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobCrawlRun"(
    p_id UUID DEFAULT NULL,
    p_batchid UUID DEFAULT NULL,
    p_organizationid UUID DEFAULT NULL,
    p_organizationjobspageid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_completedat_clear boolean DEFAULT false,
    p_completedat TIMESTAMPTZ DEFAULT NULL,
    p_status varchar(30) DEFAULT NULL,
    p_pagesfetched int DEFAULT NULL,
    p_robotsblockedcount int DEFAULT NULL,
    p_externalhopsused int DEFAULT NULL,
    p_postingsobserved int DEFAULT NULL,
    p_postingsopened int DEFAULT NULL,
    p_postingsreposted int DEFAULT NULL,
    p_postingsclosed int DEFAULT NULL,
    p_memberboardfilteredcount int DEFAULT NULL,
    p_eligibleformissincrement BOOLEAN DEFAULT NULL,
    p_errorsummary_clear boolean DEFAULT false,
    p_errorsummary varchar(2000) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."OrganizationJobCrawlRun"
        (
            "ID",
            "BatchID",
                "OrganizationID",
                "OrganizationJobsPageID",
                "StartedAt",
                "CompletedAt",
                "Status",
                "PagesFetched",
                "RobotsBlockedCount",
                "ExternalHopsUsed",
                "PostingsObserved",
                "PostingsOpened",
                "PostingsReposted",
                "PostingsClosed",
                "MemberBoardFilteredCount",
                "EligibleForMissIncrement",
                "ErrorSummary"
        )
    VALUES
        (
            v_new_id,
            p_batchid,
                p_organizationid,
                p_organizationjobspageid,
                COALESCE(p_startedat, NOW()),
                CASE WHEN p_completedat_clear = true THEN NULL ELSE COALESCE(p_completedat, NULL) END,
                COALESCE(p_status, 'Running'),
                COALESCE(p_pagesfetched, 0),
                COALESCE(p_robotsblockedcount, 0),
                COALESCE(p_externalhopsused, 0),
                COALESCE(p_postingsobserved, 0),
                COALESCE(p_postingsopened, 0),
                COALESCE(p_postingsreposted, 0),
                COALESCE(p_postingsclosed, 0),
                COALESCE(p_memberboardfilteredcount, 0),
                COALESCE(p_eligibleformissincrement, FALSE),
                CASE WHEN p_errorsummary_clear = true THEN NULL ELSE COALESCE(p_errorsummary, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobCrawlRuns"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateOrganizationJobCrawlRun'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spUpdateOrganizationJobCrawlRun
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR OrganizationJobCrawlRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateOrganizationJobCrawlRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobCrawlRun"(
    p_id UUID,
    p_batchid UUID DEFAULT NULL,
    p_organizationid UUID DEFAULT NULL,
    p_organizationjobspageid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_completedat_clear boolean DEFAULT false,
    p_completedat TIMESTAMPTZ DEFAULT NULL,
    p_status varchar(30) DEFAULT NULL,
    p_pagesfetched int DEFAULT NULL,
    p_robotsblockedcount int DEFAULT NULL,
    p_externalhopsused int DEFAULT NULL,
    p_postingsobserved int DEFAULT NULL,
    p_postingsopened int DEFAULT NULL,
    p_postingsreposted int DEFAULT NULL,
    p_postingsclosed int DEFAULT NULL,
    p_memberboardfilteredcount int DEFAULT NULL,
    p_eligibleformissincrement BOOLEAN DEFAULT NULL,
    p_errorsummary_clear boolean DEFAULT false,
    p_errorsummary varchar(2000) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobCrawlRuns" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."OrganizationJobCrawlRun"
    SET
        "BatchID" = COALESCE(p_batchid, "BatchID"),
        "OrganizationID" = COALESCE(p_organizationid, "OrganizationID"),
        "OrganizationJobsPageID" = COALESCE(p_organizationjobspageid, "OrganizationJobsPageID"),
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "CompletedAt" = CASE WHEN p_completedat_clear = true THEN NULL ELSE COALESCE(p_completedat, "CompletedAt") END,
        "Status" = COALESCE(p_status, "Status"),
        "PagesFetched" = COALESCE(p_pagesfetched, "PagesFetched"),
        "RobotsBlockedCount" = COALESCE(p_robotsblockedcount, "RobotsBlockedCount"),
        "ExternalHopsUsed" = COALESCE(p_externalhopsused, "ExternalHopsUsed"),
        "PostingsObserved" = COALESCE(p_postingsobserved, "PostingsObserved"),
        "PostingsOpened" = COALESCE(p_postingsopened, "PostingsOpened"),
        "PostingsReposted" = COALESCE(p_postingsreposted, "PostingsReposted"),
        "PostingsClosed" = COALESCE(p_postingsclosed, "PostingsClosed"),
        "MemberBoardFilteredCount" = COALESCE(p_memberboardfilteredcount, "MemberBoardFilteredCount"),
        "EligibleForMissIncrement" = COALESCE(p_eligibleformissincrement, "EligibleForMissIncrement"),
        "ErrorSummary" = CASE WHEN p_errorsummary_clear = true THEN NULL ELSE COALESCE(p_errorsummary, "ErrorSummary") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobCrawlRuns"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateOrganizationJobCrawlRun'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "BatchID", "OrganizationID", "OrganizationJobsPageID", "StartedAt", "CompletedAt", "Status", "PagesFetched", "RobotsBlockedCount", "ExternalHopsUsed", "PostingsObserved", "PostingsOpened", "PostingsReposted", "PostingsClosed", "MemberBoardFilteredCount", "EligibleForMissIncrement", "ErrorSummary") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "BatchID", "OrganizationID", "OrganizationJobsPageID", "StartedAt", "CompletedAt", "Status", "PagesFetched", "RobotsBlockedCount", "ExternalHopsUsed", "PostingsObserved", "PostingsOpened", "PostingsReposted", "PostingsClosed", "MemberBoardFilteredCount", "EligibleForMissIncrement", "ErrorSummary") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobCrawlRun table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_job_crawl_run"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_organization_job_crawl_run" ON "__mj_bizappscommon"."OrganizationJobCrawlRun";

CREATE TRIGGER "trg_update_organization_job_crawl_run"
BEFORE UPDATE ON "__mj_bizappscommon"."OrganizationJobCrawlRun"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_job_crawl_run"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spDeleteOrganizationJobCrawlRun
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR OrganizationJobCrawlRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteOrganizationJobCrawlRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobCrawlRun"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."OrganizationJobCrawlRun"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteOrganizationJobCrawlRun'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobCrawlRun" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobPosting'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_posting_organization_id"
            ON "__mj_bizappscommon"."OrganizationJobPosting" ("OrganizationID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobPosting'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationJobsPageID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_posting_organization_jobs_pag"
            ON "__mj_bizappscommon"."OrganizationJobPosting" ("OrganizationJobsPageID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobPosting'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'JobFunctionID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_posting_job_function_id"
            ON "__mj_bizappscommon"."OrganizationJobPosting" ("JobFunctionID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobPosting'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'SeniorityLevelID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_posting_seniority_level_id"
            ON "__mj_bizappscommon"."OrganizationJobPosting" ("SeniorityLevelID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobPosting'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'RepostOfJobPostingID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_job_posting_repost_of_job_posting"
            ON "__mj_bizappscommon"."OrganizationJobPosting" ("RepostOfJobPostingID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: vwOrganizationJobPostings
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Job Postings
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  OrganizationJobPosting
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwOrganizationJobPostings"
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID."Name" AS "Organization",
    mjBizAppsCommonJobFunction_JobFunctionID."Name" AS "JobFunction",
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID."Name" AS "SeniorityLevel"
FROM
    "__mj_bizappscommon"."OrganizationJobPosting" AS o
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_OrganizationID
  ON
    "o"."OrganizationID" = mjBizAppsCommonOrganization_OrganizationID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."JobFunction" AS mjBizAppsCommonJobFunction_JobFunctionID
  ON
    "o"."JobFunctionID" = mjBizAppsCommonJobFunction_JobFunctionID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."SeniorityLevel" AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    "o"."SeniorityLevelID" = mjBizAppsCommonSeniorityLevel_SeniorityLevelID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwOrganizationJobPostings'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobPostings', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobPostings'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobPostings');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwOrganizationJobPostings'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwOrganizationJobPostings'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwOrganizationJobPostings" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobPostings', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobPostings'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobPostings');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobPostings" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobPostings" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobPostings" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobPostings" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobPostings" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobPostings" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobPostings" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwOrganizationJobPostings'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spCreateOrganizationJobPosting
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR OrganizationJobPosting
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateOrganizationJobPosting'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobPosting"(
    p_id UUID DEFAULT NULL,
    p_organizationid UUID DEFAULT NULL,
    p_organizationjobspageid UUID DEFAULT NULL,
    p_externalpostingkey_clear boolean DEFAULT false,
    p_externalpostingkey varchar(255) DEFAULT NULL,
    p_canonicalurl varchar(1000) DEFAULT NULL,
    p_title varchar(300) DEFAULT NULL,
    p_normalizedtitle varchar(300) DEFAULT NULL,
    p_department_clear boolean DEFAULT false,
    p_department varchar(150) DEFAULT NULL,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid UUID DEFAULT NULL,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid UUID DEFAULT NULL,
    p_isexecutiverole BOOLEAN DEFAULT NULL,
    p_istopexecutiverole BOOLEAN DEFAULT NULL,
    p_locationtext_clear boolean DEFAULT false,
    p_locationtext varchar(250) DEFAULT NULL,
    p_workmode varchar(20) DEFAULT NULL,
    p_employmenttype_clear boolean DEFAULT false,
    p_employmenttype varchar(30) DEFAULT NULL,
    p_salarymin_clear boolean DEFAULT false,
    p_salarymin decimal(14, 2) DEFAULT NULL,
    p_salarymax_clear boolean DEFAULT false,
    p_salarymax decimal(14, 2) DEFAULT NULL,
    p_salarycurrency_clear boolean DEFAULT false,
    p_salarycurrency varchar(10) DEFAULT NULL,
    p_descriptionexcerpt_clear boolean DEFAULT false,
    p_descriptionexcerpt varchar(2000) DEFAULT NULL,
    p_contenthash char(64) DEFAULT NULL,
    p_signalfingerprint char(64) DEFAULT NULL,
    p_status varchar(30) DEFAULT NULL,
    p_firstseenat TIMESTAMPTZ DEFAULT NULL,
    p_lastseenat TIMESTAMPTZ DEFAULT NULL,
    p_closedat_clear boolean DEFAULT false,
    p_closedat TIMESTAMPTZ DEFAULT NULL,
    p_closereason_clear boolean DEFAULT false,
    p_closereason varchar(40) DEFAULT NULL,
    p_consecutivemisscount int DEFAULT NULL,
    p_repostofjobpostingid_clear boolean DEFAULT false,
    p_repostofjobpostingid UUID DEFAULT NULL,
    p_repostcount int DEFAULT NULL,
    p_ismemberjobboardsuspect BOOLEAN DEFAULT NULL,
    p_memberjobboardconfidence_clear boolean DEFAULT false,
    p_memberjobboardconfidence decimal(5, 4) DEFAULT NULL,
    p_employernameextracted_clear boolean DEFAULT false,
    p_employernameextracted varchar(250) DEFAULT NULL,
    p_classificationnotes_clear boolean DEFAULT false,
    p_classificationnotes varchar(500) DEFAULT NULL,
    p_rawmetadatajson_clear boolean DEFAULT false,
    p_rawmetadatajson TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobPostings" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."OrganizationJobPosting"
        (
            "ID",
            "OrganizationID",
                "OrganizationJobsPageID",
                "ExternalPostingKey",
                "CanonicalURL",
                "Title",
                "NormalizedTitle",
                "Department",
                "JobFunctionID",
                "SeniorityLevelID",
                "IsExecutiveRole",
                "IsTopExecutiveRole",
                "LocationText",
                "WorkMode",
                "EmploymentType",
                "SalaryMin",
                "SalaryMax",
                "SalaryCurrency",
                "DescriptionExcerpt",
                "ContentHash",
                "SignalFingerprint",
                "Status",
                "FirstSeenAt",
                "LastSeenAt",
                "ClosedAt",
                "CloseReason",
                "ConsecutiveMissCount",
                "RepostOfJobPostingID",
                "RepostCount",
                "IsMemberJobBoardSuspect",
                "MemberJobBoardConfidence",
                "EmployerNameExtracted",
                "ClassificationNotes",
                "RawMetadataJSON"
        )
    VALUES
        (
            v_new_id,
            p_organizationid,
                p_organizationjobspageid,
                CASE WHEN p_externalpostingkey_clear = true THEN NULL ELSE COALESCE(p_externalpostingkey, NULL) END,
                p_canonicalurl,
                p_title,
                p_normalizedtitle,
                CASE WHEN p_department_clear = true THEN NULL ELSE COALESCE(p_department, NULL) END,
                CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, NULL) END,
                CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, NULL) END,
                COALESCE(p_isexecutiverole, FALSE),
                COALESCE(p_istopexecutiverole, FALSE),
                CASE WHEN p_locationtext_clear = true THEN NULL ELSE COALESCE(p_locationtext, NULL) END,
                COALESCE(p_workmode, 'Unknown'),
                CASE WHEN p_employmenttype_clear = true THEN NULL ELSE COALESCE(p_employmenttype, NULL) END,
                CASE WHEN p_salarymin_clear = true THEN NULL ELSE COALESCE(p_salarymin, NULL) END,
                CASE WHEN p_salarymax_clear = true THEN NULL ELSE COALESCE(p_salarymax, NULL) END,
                CASE WHEN p_salarycurrency_clear = true THEN NULL ELSE COALESCE(p_salarycurrency, NULL) END,
                CASE WHEN p_descriptionexcerpt_clear = true THEN NULL ELSE COALESCE(p_descriptionexcerpt, NULL) END,
                p_contenthash,
                p_signalfingerprint,
                COALESCE(p_status, 'Open'),
                COALESCE(p_firstseenat, NOW()),
                COALESCE(p_lastseenat, NOW()),
                CASE WHEN p_closedat_clear = true THEN NULL ELSE COALESCE(p_closedat, NULL) END,
                CASE WHEN p_closereason_clear = true THEN NULL ELSE COALESCE(p_closereason, NULL) END,
                COALESCE(p_consecutivemisscount, 0),
                CASE WHEN p_repostofjobpostingid_clear = true THEN NULL ELSE COALESCE(p_repostofjobpostingid, NULL) END,
                COALESCE(p_repostcount, 0),
                COALESCE(p_ismemberjobboardsuspect, FALSE),
                CASE WHEN p_memberjobboardconfidence_clear = true THEN NULL ELSE COALESCE(p_memberjobboardconfidence, NULL) END,
                CASE WHEN p_employernameextracted_clear = true THEN NULL ELSE COALESCE(p_employernameextracted, NULL) END,
                CASE WHEN p_classificationnotes_clear = true THEN NULL ELSE COALESCE(p_classificationnotes, NULL) END,
                CASE WHEN p_rawmetadatajson_clear = true THEN NULL ELSE COALESCE(p_rawmetadatajson, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobPostings"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateOrganizationJobPosting'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spUpdateOrganizationJobPosting
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR OrganizationJobPosting
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateOrganizationJobPosting'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobPosting"(
    p_id UUID,
    p_organizationid UUID DEFAULT NULL,
    p_organizationjobspageid UUID DEFAULT NULL,
    p_externalpostingkey_clear boolean DEFAULT false,
    p_externalpostingkey varchar(255) DEFAULT NULL,
    p_canonicalurl varchar(1000) DEFAULT NULL,
    p_title varchar(300) DEFAULT NULL,
    p_normalizedtitle varchar(300) DEFAULT NULL,
    p_department_clear boolean DEFAULT false,
    p_department varchar(150) DEFAULT NULL,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid UUID DEFAULT NULL,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid UUID DEFAULT NULL,
    p_isexecutiverole BOOLEAN DEFAULT NULL,
    p_istopexecutiverole BOOLEAN DEFAULT NULL,
    p_locationtext_clear boolean DEFAULT false,
    p_locationtext varchar(250) DEFAULT NULL,
    p_workmode varchar(20) DEFAULT NULL,
    p_employmenttype_clear boolean DEFAULT false,
    p_employmenttype varchar(30) DEFAULT NULL,
    p_salarymin_clear boolean DEFAULT false,
    p_salarymin decimal(14, 2) DEFAULT NULL,
    p_salarymax_clear boolean DEFAULT false,
    p_salarymax decimal(14, 2) DEFAULT NULL,
    p_salarycurrency_clear boolean DEFAULT false,
    p_salarycurrency varchar(10) DEFAULT NULL,
    p_descriptionexcerpt_clear boolean DEFAULT false,
    p_descriptionexcerpt varchar(2000) DEFAULT NULL,
    p_contenthash char(64) DEFAULT NULL,
    p_signalfingerprint char(64) DEFAULT NULL,
    p_status varchar(30) DEFAULT NULL,
    p_firstseenat TIMESTAMPTZ DEFAULT NULL,
    p_lastseenat TIMESTAMPTZ DEFAULT NULL,
    p_closedat_clear boolean DEFAULT false,
    p_closedat TIMESTAMPTZ DEFAULT NULL,
    p_closereason_clear boolean DEFAULT false,
    p_closereason varchar(40) DEFAULT NULL,
    p_consecutivemisscount int DEFAULT NULL,
    p_repostofjobpostingid_clear boolean DEFAULT false,
    p_repostofjobpostingid UUID DEFAULT NULL,
    p_repostcount int DEFAULT NULL,
    p_ismemberjobboardsuspect BOOLEAN DEFAULT NULL,
    p_memberjobboardconfidence_clear boolean DEFAULT false,
    p_memberjobboardconfidence decimal(5, 4) DEFAULT NULL,
    p_employernameextracted_clear boolean DEFAULT false,
    p_employernameextracted varchar(250) DEFAULT NULL,
    p_classificationnotes_clear boolean DEFAULT false,
    p_classificationnotes varchar(500) DEFAULT NULL,
    p_rawmetadatajson_clear boolean DEFAULT false,
    p_rawmetadatajson TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobPostings" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."OrganizationJobPosting"
    SET
        "OrganizationID" = COALESCE(p_organizationid, "OrganizationID"),
        "OrganizationJobsPageID" = COALESCE(p_organizationjobspageid, "OrganizationJobsPageID"),
        "ExternalPostingKey" = CASE WHEN p_externalpostingkey_clear = true THEN NULL ELSE COALESCE(p_externalpostingkey, "ExternalPostingKey") END,
        "CanonicalURL" = COALESCE(p_canonicalurl, "CanonicalURL"),
        "Title" = COALESCE(p_title, "Title"),
        "NormalizedTitle" = COALESCE(p_normalizedtitle, "NormalizedTitle"),
        "Department" = CASE WHEN p_department_clear = true THEN NULL ELSE COALESCE(p_department, "Department") END,
        "JobFunctionID" = CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, "JobFunctionID") END,
        "SeniorityLevelID" = CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, "SeniorityLevelID") END,
        "IsExecutiveRole" = COALESCE(p_isexecutiverole, "IsExecutiveRole"),
        "IsTopExecutiveRole" = COALESCE(p_istopexecutiverole, "IsTopExecutiveRole"),
        "LocationText" = CASE WHEN p_locationtext_clear = true THEN NULL ELSE COALESCE(p_locationtext, "LocationText") END,
        "WorkMode" = COALESCE(p_workmode, "WorkMode"),
        "EmploymentType" = CASE WHEN p_employmenttype_clear = true THEN NULL ELSE COALESCE(p_employmenttype, "EmploymentType") END,
        "SalaryMin" = CASE WHEN p_salarymin_clear = true THEN NULL ELSE COALESCE(p_salarymin, "SalaryMin") END,
        "SalaryMax" = CASE WHEN p_salarymax_clear = true THEN NULL ELSE COALESCE(p_salarymax, "SalaryMax") END,
        "SalaryCurrency" = CASE WHEN p_salarycurrency_clear = true THEN NULL ELSE COALESCE(p_salarycurrency, "SalaryCurrency") END,
        "DescriptionExcerpt" = CASE WHEN p_descriptionexcerpt_clear = true THEN NULL ELSE COALESCE(p_descriptionexcerpt, "DescriptionExcerpt") END,
        "ContentHash" = COALESCE(p_contenthash, "ContentHash"),
        "SignalFingerprint" = COALESCE(p_signalfingerprint, "SignalFingerprint"),
        "Status" = COALESCE(p_status, "Status"),
        "FirstSeenAt" = COALESCE(p_firstseenat, "FirstSeenAt"),
        "LastSeenAt" = COALESCE(p_lastseenat, "LastSeenAt"),
        "ClosedAt" = CASE WHEN p_closedat_clear = true THEN NULL ELSE COALESCE(p_closedat, "ClosedAt") END,
        "CloseReason" = CASE WHEN p_closereason_clear = true THEN NULL ELSE COALESCE(p_closereason, "CloseReason") END,
        "ConsecutiveMissCount" = COALESCE(p_consecutivemisscount, "ConsecutiveMissCount"),
        "RepostOfJobPostingID" = CASE WHEN p_repostofjobpostingid_clear = true THEN NULL ELSE COALESCE(p_repostofjobpostingid, "RepostOfJobPostingID") END,
        "RepostCount" = COALESCE(p_repostcount, "RepostCount"),
        "IsMemberJobBoardSuspect" = COALESCE(p_ismemberjobboardsuspect, "IsMemberJobBoardSuspect"),
        "MemberJobBoardConfidence" = CASE WHEN p_memberjobboardconfidence_clear = true THEN NULL ELSE COALESCE(p_memberjobboardconfidence, "MemberJobBoardConfidence") END,
        "EmployerNameExtracted" = CASE WHEN p_employernameextracted_clear = true THEN NULL ELSE COALESCE(p_employernameextracted, "EmployerNameExtracted") END,
        "ClassificationNotes" = CASE WHEN p_classificationnotes_clear = true THEN NULL ELSE COALESCE(p_classificationnotes, "ClassificationNotes") END,
        "RawMetadataJSON" = CASE WHEN p_rawmetadatajson_clear = true THEN NULL ELSE COALESCE(p_rawmetadatajson, "RawMetadataJSON") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobPostings"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateOrganizationJobPosting'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "OrganizationID", "OrganizationJobsPageID", "ExternalPostingKey", "CanonicalURL", "Title", "NormalizedTitle", "Department", "JobFunctionID", "SeniorityLevelID", "IsExecutiveRole", "IsTopExecutiveRole", "LocationText", "WorkMode", "EmploymentType", "SalaryMin", "SalaryMax", "SalaryCurrency", "DescriptionExcerpt", "ContentHash", "SignalFingerprint", "Status", "FirstSeenAt", "LastSeenAt", "ClosedAt", "CloseReason", "ConsecutiveMissCount", "RepostOfJobPostingID", "RepostCount", "IsMemberJobBoardSuspect", "MemberJobBoardConfidence", "EmployerNameExtracted", "ClassificationNotes", "RawMetadataJSON") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "OrganizationID", "OrganizationJobsPageID", "ExternalPostingKey", "CanonicalURL", "Title", "NormalizedTitle", "Department", "JobFunctionID", "SeniorityLevelID", "IsExecutiveRole", "IsTopExecutiveRole", "LocationText", "WorkMode", "EmploymentType", "SalaryMin", "SalaryMax", "SalaryCurrency", "DescriptionExcerpt", "ContentHash", "SignalFingerprint", "Status", "FirstSeenAt", "LastSeenAt", "ClosedAt", "CloseReason", "ConsecutiveMissCount", "RepostOfJobPostingID", "RepostCount", "IsMemberJobBoardSuspect", "MemberJobBoardConfidence", "EmployerNameExtracted", "ClassificationNotes", "RawMetadataJSON") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobPosting table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_job_posting"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_organization_job_posting" ON "__mj_bizappscommon"."OrganizationJobPosting";

CREATE TRIGGER "trg_update_organization_job_posting"
BEFORE UPDATE ON "__mj_bizappscommon"."OrganizationJobPosting"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_job_posting"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spDeleteOrganizationJobPosting
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR OrganizationJobPosting
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteOrganizationJobPosting'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobPosting"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."OrganizationJobPosting"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteOrganizationJobPosting'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobPosting" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'OrganizationJobsPage'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'OrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_jobs_page_organization_id"
            ON "__mj_bizappscommon"."OrganizationJobsPage" ("OrganizationID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: vwOrganizationJobsPages
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Jobs Pages
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  OrganizationJobsPage
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwOrganizationJobsPages"
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID."Name" AS "Organization"
FROM
    "__mj_bizappscommon"."OrganizationJobsPage" AS o
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_OrganizationID
  ON
    "o"."OrganizationID" = mjBizAppsCommonOrganization_OrganizationID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwOrganizationJobsPages'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobsPages', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobsPages'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobsPages');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwOrganizationJobsPages'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwOrganizationJobsPages'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwOrganizationJobsPages" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwOrganizationJobsPages', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwOrganizationJobsPages'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwOrganizationJobsPages');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobsPages" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobsPages" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobsPages" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwOrganizationJobsPages" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobsPages" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobsPages" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizationJobsPages" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwOrganizationJobsPages'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spCreateOrganizationJobsPage
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR OrganizationJobsPage
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateOrganizationJobsPage'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobsPage"(
    p_id UUID DEFAULT NULL,
    p_organizationid UUID DEFAULT NULL,
    p_priority int DEFAULT NULL,
    p_seedurl varchar(1000) DEFAULT NULL,
    p_resolvedcareersurl_clear boolean DEFAULT false,
    p_resolvedcareersurl varchar(1000) DEFAULT NULL,
    p_externalatsurl_clear boolean DEFAULT false,
    p_externalatsurl varchar(1000) DEFAULT NULL,
    p_atsvendor_clear boolean DEFAULT false,
    p_atsvendor varchar(60) DEFAULT NULL,
    p_pageclassification varchar(30) DEFAULT NULL,
    p_discoverymethod varchar(30) DEFAULT NULL,
    p_robotspolicystatus varchar(30) DEFAULT NULL,
    p_robotslastcheckedat_clear boolean DEFAULT false,
    p_robotslastcheckedat TIMESTAMPTZ DEFAULT NULL,
    p_crawldelayms_clear boolean DEFAULT false,
    p_crawldelayms int DEFAULT NULL,
    p_crawlstatus varchar(30) DEFAULT NULL,
    p_consecutivefailurecount int DEFAULT NULL,
    p_lastcrawledat_clear boolean DEFAULT false,
    p_lastcrawledat TIMESTAMPTZ DEFAULT NULL,
    p_lastsuccessfulcrawlat_clear boolean DEFAULT false,
    p_lastsuccessfulcrawlat TIMESTAMPTZ DEFAULT NULL,
    p_nextcrawlafter_clear boolean DEFAULT false,
    p_nextcrawlafter TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror varchar(1000) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobsPages" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."OrganizationJobsPage"
        (
            "ID",
            "OrganizationID",
                "Priority",
                "SeedURL",
                "ResolvedCareersURL",
                "ExternalATSURL",
                "ATSVendor",
                "PageClassification",
                "DiscoveryMethod",
                "RobotsPolicyStatus",
                "RobotsLastCheckedAt",
                "CrawlDelayMs",
                "CrawlStatus",
                "ConsecutiveFailureCount",
                "LastCrawledAt",
                "LastSuccessfulCrawlAt",
                "NextCrawlAfter",
                "LastError",
                "IsActive",
                "Notes"
        )
    VALUES
        (
            v_new_id,
            p_organizationid,
                COALESCE(p_priority, 100),
                p_seedurl,
                CASE WHEN p_resolvedcareersurl_clear = true THEN NULL ELSE COALESCE(p_resolvedcareersurl, NULL) END,
                CASE WHEN p_externalatsurl_clear = true THEN NULL ELSE COALESCE(p_externalatsurl, NULL) END,
                CASE WHEN p_atsvendor_clear = true THEN NULL ELSE COALESCE(p_atsvendor, NULL) END,
                COALESCE(p_pageclassification, 'Unclassified'),
                COALESCE(p_discoverymethod, 'AutoDiscovered'),
                COALESCE(p_robotspolicystatus, 'Unknown'),
                CASE WHEN p_robotslastcheckedat_clear = true THEN NULL ELSE COALESCE(p_robotslastcheckedat, NULL) END,
                CASE WHEN p_crawldelayms_clear = true THEN NULL ELSE COALESCE(p_crawldelayms, NULL) END,
                COALESCE(p_crawlstatus, 'Pending'),
                COALESCE(p_consecutivefailurecount, 0),
                CASE WHEN p_lastcrawledat_clear = true THEN NULL ELSE COALESCE(p_lastcrawledat, NULL) END,
                CASE WHEN p_lastsuccessfulcrawlat_clear = true THEN NULL ELSE COALESCE(p_lastsuccessfulcrawlat, NULL) END,
                CASE WHEN p_nextcrawlafter_clear = true THEN NULL ELSE COALESCE(p_nextcrawlafter, NULL) END,
                CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, NULL) END,
                COALESCE(p_isactive, TRUE),
                CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobsPages"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateOrganizationJobsPage'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spUpdateOrganizationJobsPage
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR OrganizationJobsPage
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateOrganizationJobsPage'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobsPage"(
    p_id UUID,
    p_organizationid UUID DEFAULT NULL,
    p_priority int DEFAULT NULL,
    p_seedurl varchar(1000) DEFAULT NULL,
    p_resolvedcareersurl_clear boolean DEFAULT false,
    p_resolvedcareersurl varchar(1000) DEFAULT NULL,
    p_externalatsurl_clear boolean DEFAULT false,
    p_externalatsurl varchar(1000) DEFAULT NULL,
    p_atsvendor_clear boolean DEFAULT false,
    p_atsvendor varchar(60) DEFAULT NULL,
    p_pageclassification varchar(30) DEFAULT NULL,
    p_discoverymethod varchar(30) DEFAULT NULL,
    p_robotspolicystatus varchar(30) DEFAULT NULL,
    p_robotslastcheckedat_clear boolean DEFAULT false,
    p_robotslastcheckedat TIMESTAMPTZ DEFAULT NULL,
    p_crawldelayms_clear boolean DEFAULT false,
    p_crawldelayms int DEFAULT NULL,
    p_crawlstatus varchar(30) DEFAULT NULL,
    p_consecutivefailurecount int DEFAULT NULL,
    p_lastcrawledat_clear boolean DEFAULT false,
    p_lastcrawledat TIMESTAMPTZ DEFAULT NULL,
    p_lastsuccessfulcrawlat_clear boolean DEFAULT false,
    p_lastsuccessfulcrawlat TIMESTAMPTZ DEFAULT NULL,
    p_nextcrawlafter_clear boolean DEFAULT false,
    p_nextcrawlafter TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror varchar(1000) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizationJobsPages" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."OrganizationJobsPage"
    SET
        "OrganizationID" = COALESCE(p_organizationid, "OrganizationID"),
        "Priority" = COALESCE(p_priority, "Priority"),
        "SeedURL" = COALESCE(p_seedurl, "SeedURL"),
        "ResolvedCareersURL" = CASE WHEN p_resolvedcareersurl_clear = true THEN NULL ELSE COALESCE(p_resolvedcareersurl, "ResolvedCareersURL") END,
        "ExternalATSURL" = CASE WHEN p_externalatsurl_clear = true THEN NULL ELSE COALESCE(p_externalatsurl, "ExternalATSURL") END,
        "ATSVendor" = CASE WHEN p_atsvendor_clear = true THEN NULL ELSE COALESCE(p_atsvendor, "ATSVendor") END,
        "PageClassification" = COALESCE(p_pageclassification, "PageClassification"),
        "DiscoveryMethod" = COALESCE(p_discoverymethod, "DiscoveryMethod"),
        "RobotsPolicyStatus" = COALESCE(p_robotspolicystatus, "RobotsPolicyStatus"),
        "RobotsLastCheckedAt" = CASE WHEN p_robotslastcheckedat_clear = true THEN NULL ELSE COALESCE(p_robotslastcheckedat, "RobotsLastCheckedAt") END,
        "CrawlDelayMs" = CASE WHEN p_crawldelayms_clear = true THEN NULL ELSE COALESCE(p_crawldelayms, "CrawlDelayMs") END,
        "CrawlStatus" = COALESCE(p_crawlstatus, "CrawlStatus"),
        "ConsecutiveFailureCount" = COALESCE(p_consecutivefailurecount, "ConsecutiveFailureCount"),
        "LastCrawledAt" = CASE WHEN p_lastcrawledat_clear = true THEN NULL ELSE COALESCE(p_lastcrawledat, "LastCrawledAt") END,
        "LastSuccessfulCrawlAt" = CASE WHEN p_lastsuccessfulcrawlat_clear = true THEN NULL ELSE COALESCE(p_lastsuccessfulcrawlat, "LastSuccessfulCrawlAt") END,
        "NextCrawlAfter" = CASE WHEN p_nextcrawlafter_clear = true THEN NULL ELSE COALESCE(p_nextcrawlafter, "NextCrawlAfter") END,
        "LastError" = CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, "LastError") END,
        "IsActive" = COALESCE(p_isactive, "IsActive"),
        "Notes" = CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, "Notes") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizationJobsPages"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateOrganizationJobsPage'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "OrganizationID", "Priority", "SeedURL", "ResolvedCareersURL", "ExternalATSURL", "ATSVendor", "PageClassification", "DiscoveryMethod", "RobotsPolicyStatus", "RobotsLastCheckedAt", "CrawlDelayMs", "CrawlStatus", "ConsecutiveFailureCount", "LastCrawledAt", "LastSuccessfulCrawlAt", "NextCrawlAfter", "LastError", "IsActive", "Notes") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "OrganizationID", "Priority", "SeedURL", "ResolvedCareersURL", "ExternalATSURL", "ATSVendor", "PageClassification", "DiscoveryMethod", "RobotsPolicyStatus", "RobotsLastCheckedAt", "CrawlDelayMs", "CrawlStatus", "ConsecutiveFailureCount", "LastCrawledAt", "LastSuccessfulCrawlAt", "NextCrawlAfter", "LastError", "IsActive", "Notes") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobsPage table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_jobs_page"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_organization_jobs_page" ON "__mj_bizappscommon"."OrganizationJobsPage";

CREATE TRIGGER "trg_update_organization_jobs_page"
BEFORE UPDATE ON "__mj_bizappscommon"."OrganizationJobsPage"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization_jobs_page"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spDeleteOrganizationJobsPage
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR OrganizationJobsPage
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteOrganizationJobsPage'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobsPage"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."OrganizationJobsPage"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteOrganizationJobsPage'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."OrganizationJobsPage" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'PositionChangeEventTypeID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_position_change_e"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("PositionChangeEventTypeID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'PositionChangeMatchMethodID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_position_change_m"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("PositionChangeMatchMethodID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ExternalIdentityID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_external_identity"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("ExternalIdentityID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'PersonID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_person_id"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("PersonID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'PreviousOrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_previous_organiza"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("PreviousOrganizationID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'PersonPositionChangeEvent'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'NewOrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_person_position_change_event_new_organization_"
            ON "__mj_bizappscommon"."PersonPositionChangeEvent" ("NewOrganizationID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: vwPersonPositionChangeEvents
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Person Position Change Events
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  PersonPositionChangeEvent
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwPersonPositionChangeEvents"
AS
SELECT
    p.*,
    mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID."Name" AS "PositionChangeEventType",
    mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID."Name" AS "PositionChangeMatchMethod",
    mjBizAppsCommonPerson_PersonID."DisplayName" AS "Person",
    mjBizAppsCommonOrganization_PreviousOrganizationID."Name" AS "PreviousOrganization",
    mjBizAppsCommonOrganization_NewOrganizationID."Name" AS "NewOrganization"
FROM
    "__mj_bizappscommon"."PersonPositionChangeEvent" AS p
LEFT OUTER JOIN
    "__mj_bizappscommon"."PositionChangeEventType" AS mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID
  ON
    "p"."PositionChangeEventTypeID" = mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."PositionChangeMatchMethod" AS mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID
  ON
    "p"."PositionChangeMatchMethodID" = mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_PersonID
  ON
    "p"."PersonID" = mjBizAppsCommonPerson_PersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_PreviousOrganizationID
  ON
    "p"."PreviousOrganizationID" = mjBizAppsCommonOrganization_PreviousOrganizationID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_NewOrganizationID
  ON
    "p"."NewOrganizationID" = mjBizAppsCommonOrganization_NewOrganizationID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwPersonPositionChangeEvents'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPersonPositionChangeEvents', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPersonPositionChangeEvents'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPersonPositionChangeEvents');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwPersonPositionChangeEvents'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwPersonPositionChangeEvents'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwPersonPositionChangeEvents" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPersonPositionChangeEvents', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPersonPositionChangeEvents'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPersonPositionChangeEvents');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPersonPositionChangeEvents" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwPersonPositionChangeEvents'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spCreatePersonPositionChangeEvent
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR PersonPositionChangeEvent
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreatePersonPositionChangeEvent'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreatePersonPositionChangeEvent"(
    p_id UUID DEFAULT NULL,
    p_idempotencykey varchar(150) DEFAULT NULL,
    p_positionchangeeventtypeid UUID DEFAULT NULL,
    p_positionchangematchmethodid UUID DEFAULT NULL,
    p_externalidentityid_clear boolean DEFAULT false,
    p_externalidentityid UUID DEFAULT NULL,
    p_personid UUID DEFAULT NULL,
    p_previousorganizationid_clear boolean DEFAULT false,
    p_previousorganizationid UUID DEFAULT NULL,
    p_neworganizationid_clear boolean DEFAULT false,
    p_neworganizationid UUID DEFAULT NULL,
    p_previoustitle_clear boolean DEFAULT false,
    p_previoustitle varchar(255) DEFAULT NULL,
    p_newtitle_clear boolean DEFAULT false,
    p_newtitle varchar(255) DEFAULT NULL,
    p_isnewtopexecutive BOOLEAN DEFAULT NULL,
    p_effectivedate date DEFAULT NULL,
    p_maxmeaningfulnessscore_clear boolean DEFAULT false,
    p_maxmeaningfulnessscore decimal(3, 2) DEFAULT NULL,
    p_meaningfulactivitycount int DEFAULT NULL,
    p_priority varchar(20) DEFAULT NULL,
    p_alertstatus varchar(30) DEFAULT NULL,
    p_taskid_clear boolean DEFAULT false,
    p_taskid UUID DEFAULT NULL,
    p_standingordersignalid_clear boolean DEFAULT false,
    p_standingordersignalid varchar(150) DEFAULT NULL,
    p_detectedat TIMESTAMPTZ DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPersonPositionChangeEvents" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."PersonPositionChangeEvent"
        (
            "ID",
            "IdempotencyKey",
                "PositionChangeEventTypeID",
                "PositionChangeMatchMethodID",
                "ExternalIdentityID",
                "PersonID",
                "PreviousOrganizationID",
                "NewOrganizationID",
                "PreviousTitle",
                "NewTitle",
                "IsNewTopExecutive",
                "EffectiveDate",
                "MaxMeaningfulnessScore",
                "MeaningfulActivityCount",
                "Priority",
                "AlertStatus",
                "TaskID",
                "StandingOrderSignalID",
                "DetectedAt"
        )
    VALUES
        (
            v_new_id,
            p_idempotencykey,
                p_positionchangeeventtypeid,
                p_positionchangematchmethodid,
                CASE WHEN p_externalidentityid_clear = true THEN NULL ELSE COALESCE(p_externalidentityid, NULL) END,
                p_personid,
                CASE WHEN p_previousorganizationid_clear = true THEN NULL ELSE COALESCE(p_previousorganizationid, NULL) END,
                CASE WHEN p_neworganizationid_clear = true THEN NULL ELSE COALESCE(p_neworganizationid, NULL) END,
                CASE WHEN p_previoustitle_clear = true THEN NULL ELSE COALESCE(p_previoustitle, NULL) END,
                CASE WHEN p_newtitle_clear = true THEN NULL ELSE COALESCE(p_newtitle, NULL) END,
                COALESCE(p_isnewtopexecutive, FALSE),
                p_effectivedate,
                CASE WHEN p_maxmeaningfulnessscore_clear = true THEN NULL ELSE COALESCE(p_maxmeaningfulnessscore, NULL) END,
                COALESCE(p_meaningfulactivitycount, 0),
                COALESCE(p_priority, 'Medium'),
                COALESCE(p_alertstatus, 'Pending'),
                CASE WHEN p_taskid_clear = true THEN NULL ELSE COALESCE(p_taskid, NULL) END,
                CASE WHEN p_standingordersignalid_clear = true THEN NULL ELSE COALESCE(p_standingordersignalid, NULL) END,
                COALESCE(p_detectedat, NOW())
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPersonPositionChangeEvents"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreatePersonPositionChangeEvent'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spUpdatePersonPositionChangeEvent
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR PersonPositionChangeEvent
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdatePersonPositionChangeEvent'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdatePersonPositionChangeEvent"(
    p_id UUID,
    p_idempotencykey varchar(150) DEFAULT NULL,
    p_positionchangeeventtypeid UUID DEFAULT NULL,
    p_positionchangematchmethodid UUID DEFAULT NULL,
    p_externalidentityid_clear boolean DEFAULT false,
    p_externalidentityid UUID DEFAULT NULL,
    p_personid UUID DEFAULT NULL,
    p_previousorganizationid_clear boolean DEFAULT false,
    p_previousorganizationid UUID DEFAULT NULL,
    p_neworganizationid_clear boolean DEFAULT false,
    p_neworganizationid UUID DEFAULT NULL,
    p_previoustitle_clear boolean DEFAULT false,
    p_previoustitle varchar(255) DEFAULT NULL,
    p_newtitle_clear boolean DEFAULT false,
    p_newtitle varchar(255) DEFAULT NULL,
    p_isnewtopexecutive BOOLEAN DEFAULT NULL,
    p_effectivedate date DEFAULT NULL,
    p_maxmeaningfulnessscore_clear boolean DEFAULT false,
    p_maxmeaningfulnessscore decimal(3, 2) DEFAULT NULL,
    p_meaningfulactivitycount int DEFAULT NULL,
    p_priority varchar(20) DEFAULT NULL,
    p_alertstatus varchar(30) DEFAULT NULL,
    p_taskid_clear boolean DEFAULT false,
    p_taskid UUID DEFAULT NULL,
    p_standingordersignalid_clear boolean DEFAULT false,
    p_standingordersignalid varchar(150) DEFAULT NULL,
    p_detectedat TIMESTAMPTZ DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPersonPositionChangeEvents" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."PersonPositionChangeEvent"
    SET
        "IdempotencyKey" = COALESCE(p_idempotencykey, "IdempotencyKey"),
        "PositionChangeEventTypeID" = COALESCE(p_positionchangeeventtypeid, "PositionChangeEventTypeID"),
        "PositionChangeMatchMethodID" = COALESCE(p_positionchangematchmethodid, "PositionChangeMatchMethodID"),
        "ExternalIdentityID" = CASE WHEN p_externalidentityid_clear = true THEN NULL ELSE COALESCE(p_externalidentityid, "ExternalIdentityID") END,
        "PersonID" = COALESCE(p_personid, "PersonID"),
        "PreviousOrganizationID" = CASE WHEN p_previousorganizationid_clear = true THEN NULL ELSE COALESCE(p_previousorganizationid, "PreviousOrganizationID") END,
        "NewOrganizationID" = CASE WHEN p_neworganizationid_clear = true THEN NULL ELSE COALESCE(p_neworganizationid, "NewOrganizationID") END,
        "PreviousTitle" = CASE WHEN p_previoustitle_clear = true THEN NULL ELSE COALESCE(p_previoustitle, "PreviousTitle") END,
        "NewTitle" = CASE WHEN p_newtitle_clear = true THEN NULL ELSE COALESCE(p_newtitle, "NewTitle") END,
        "IsNewTopExecutive" = COALESCE(p_isnewtopexecutive, "IsNewTopExecutive"),
        "EffectiveDate" = COALESCE(p_effectivedate, "EffectiveDate"),
        "MaxMeaningfulnessScore" = CASE WHEN p_maxmeaningfulnessscore_clear = true THEN NULL ELSE COALESCE(p_maxmeaningfulnessscore, "MaxMeaningfulnessScore") END,
        "MeaningfulActivityCount" = COALESCE(p_meaningfulactivitycount, "MeaningfulActivityCount"),
        "Priority" = COALESCE(p_priority, "Priority"),
        "AlertStatus" = COALESCE(p_alertstatus, "AlertStatus"),
        "TaskID" = CASE WHEN p_taskid_clear = true THEN NULL ELSE COALESCE(p_taskid, "TaskID") END,
        "StandingOrderSignalID" = CASE WHEN p_standingordersignalid_clear = true THEN NULL ELSE COALESCE(p_standingordersignalid, "StandingOrderSignalID") END,
        "DetectedAt" = COALESCE(p_detectedat, "DetectedAt"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPersonPositionChangeEvents"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdatePersonPositionChangeEvent'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "IdempotencyKey", "PositionChangeEventTypeID", "PositionChangeMatchMethodID", "ExternalIdentityID", "PersonID", "PreviousOrganizationID", "NewOrganizationID", "PreviousTitle", "NewTitle", "IsNewTopExecutive", "EffectiveDate", "MaxMeaningfulnessScore", "MeaningfulActivityCount", "Priority", "AlertStatus", "TaskID", "StandingOrderSignalID", "DetectedAt") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "IdempotencyKey", "PositionChangeEventTypeID", "PositionChangeMatchMethodID", "ExternalIdentityID", "PersonID", "PreviousOrganizationID", "NewOrganizationID", "PreviousTitle", "NewTitle", "IsNewTopExecutive", "EffectiveDate", "MaxMeaningfulnessScore", "MeaningfulActivityCount", "Priority", "AlertStatus", "TaskID", "StandingOrderSignalID", "DetectedAt") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PersonPositionChangeEvent table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_person_position_change_event"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_person_position_change_event" ON "__mj_bizappscommon"."PersonPositionChangeEvent";

CREATE TRIGGER "trg_update_person_position_change_event"
BEFORE UPDATE ON "__mj_bizappscommon"."PersonPositionChangeEvent"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_person_position_change_event"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spDeletePersonPositionChangeEvent
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR PersonPositionChangeEvent
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeletePersonPositionChangeEvent'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeletePersonPositionChangeEvent"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."PersonPositionChangeEvent"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeletePersonPositionChangeEvent'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PersonPositionChangeEvent" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: Index for Foreign Keys
-- ============================================================


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: vwPositionChangeEventTypes
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Position Change Event Types
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  PositionChangeEventType
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwPositionChangeEventTypes"
AS
SELECT
    p.*
FROM
    "__mj_bizappscommon"."PositionChangeEventType" AS p
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwPositionChangeEventTypes'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPositionChangeEventTypes', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPositionChangeEventTypes'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPositionChangeEventTypes');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwPositionChangeEventTypes'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwPositionChangeEventTypes'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwPositionChangeEventTypes" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPositionChangeEventTypes', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPositionChangeEventTypes'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPositionChangeEventTypes');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeEventTypes" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeEventTypes" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeEventTypes" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeEventTypes" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeEventTypes" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeEventTypes" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeEventTypes" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwPositionChangeEventTypes'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spCreatePositionChangeEventType
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR PositionChangeEventType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreatePositionChangeEventType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreatePositionChangeEventType"(
    p_id UUID DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_defaultpriority varchar(20) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPositionChangeEventTypes" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."PositionChangeEventType"
        (
            "ID",
            "Name",
                "Code",
                "Description",
                "IconClass",
                "DefaultPriority",
                "IsActive"
        )
    VALUES
        (
            v_new_id,
            p_name,
                p_code,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, NULL) END,
                COALESCE(p_defaultpriority, 'Medium'),
                COALESCE(p_isactive, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPositionChangeEventTypes"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreatePositionChangeEventType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spUpdatePositionChangeEventType
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR PositionChangeEventType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdatePositionChangeEventType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeEventType"(
    p_id UUID,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_defaultpriority varchar(20) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPositionChangeEventTypes" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."PositionChangeEventType"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "Code" = COALESCE(p_code, "Code"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "IconClass" = CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, "IconClass") END,
        "DefaultPriority" = COALESCE(p_defaultpriority, "DefaultPriority"),
        "IsActive" = COALESCE(p_isactive, "IsActive"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPositionChangeEventTypes"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdatePositionChangeEventType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "IconClass", "DefaultPriority", "IsActive") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "IconClass", "DefaultPriority", "IsActive") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PositionChangeEventType table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_position_change_event_type"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_position_change_event_type" ON "__mj_bizappscommon"."PositionChangeEventType";

CREATE TRIGGER "trg_update_position_change_event_type"
BEFORE UPDATE ON "__mj_bizappscommon"."PositionChangeEventType"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_position_change_event_type"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spDeletePositionChangeEventType
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR PositionChangeEventType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeletePositionChangeEventType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeletePositionChangeEventType"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."PositionChangeEventType"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeletePositionChangeEventType'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeEventType" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: Index for Foreign Keys
-- ============================================================


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: vwPositionChangeMatchMethods
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Position Change Match Methods
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  PositionChangeMatchMethod
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwPositionChangeMatchMethods"
AS
SELECT
    p.*
FROM
    "__mj_bizappscommon"."PositionChangeMatchMethod" AS p
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwPositionChangeMatchMethods'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPositionChangeMatchMethods', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPositionChangeMatchMethods'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPositionChangeMatchMethods');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwPositionChangeMatchMethods'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwPositionChangeMatchMethods'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwPositionChangeMatchMethods" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwPositionChangeMatchMethods', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwPositionChangeMatchMethods'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwPositionChangeMatchMethods');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" FROM "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" FROM "cdp_Integration"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" TO "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwPositionChangeMatchMethods" TO "cdp_Integration"';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = '__mj_bizappscommon'
          AND vc.relname = 'vwPositionChangeMatchMethods'
          AND vc.relkind = 'v'
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN ('security_invoker=true', 'security_invoker=on', 'security_invoker=1')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_UI"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
            EXECUTE 'GRANT SELECT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
        END IF;
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spCreatePositionChangeMatchMethod
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR PositionChangeMatchMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreatePositionChangeMatchMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreatePositionChangeMatchMethod"(
    p_id UUID DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPositionChangeMatchMethods" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."PositionChangeMatchMethod"
        (
            "ID",
            "Name",
                "Code",
                "Description",
                "IsActive"
        )
    VALUES
        (
            v_new_id,
            p_name,
                p_code,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                COALESCE(p_isactive, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPositionChangeMatchMethods"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreatePositionChangeMatchMethod'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreatePositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spUpdatePositionChangeMatchMethod
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR PositionChangeMatchMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdatePositionChangeMatchMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeMatchMethod"(
    p_id UUID,
    p_name varchar(100) DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description varchar(500) DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwPositionChangeMatchMethods" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."PositionChangeMatchMethod"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "Code" = COALESCE(p_code, "Code"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "IsActive" = COALESCE(p_isactive, "IsActive"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwPositionChangeMatchMethods"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdatePositionChangeMatchMethod'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "IsActive") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdatePositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "Name", "Code", "Description", "IsActive") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PositionChangeMatchMethod table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_position_change_match_method"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_position_change_match_method" ON "__mj_bizappscommon"."PositionChangeMatchMethod";

CREATE TRIGGER "trg_update_position_change_match_method"
BEFORE UPDATE ON "__mj_bizappscommon"."PositionChangeMatchMethod"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_position_change_match_method"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spDeletePositionChangeMatchMethod
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR PositionChangeMatchMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeletePositionChangeMatchMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeletePositionChangeMatchMethod"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."PositionChangeMatchMethod"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeletePositionChangeMatchMethod'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeletePositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."PositionChangeMatchMethod" TO "cdp_Integration"';
    END IF;
END $$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'RelationshipTypeID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_relationship_type_id"
            ON "__mj_bizappscommon"."Relationship" ("RelationshipTypeID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'FromPersonID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_from_person_id"
            ON "__mj_bizappscommon"."Relationship" ("FromPersonID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'FromOrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_from_organization_id"
            ON "__mj_bizappscommon"."Relationship" ("FromOrganizationID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ToPersonID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_to_person_id"
            ON "__mj_bizappscommon"."Relationship" ("ToPersonID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ToOrganizationID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_to_organization_id"
            ON "__mj_bizappscommon"."Relationship" ("ToOrganizationID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'JobFunctionID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_job_function_id"
            ON "__mj_bizappscommon"."Relationship" ("JobFunctionID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Relationship'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'SeniorityLevelID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_seniority_level_id"
            ON "__mj_bizappscommon"."Relationship" ("SeniorityLevelID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: vwRelationshipsGenerated
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Relationships
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Relationship
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwRelationshipsGenerated"
AS
SELECT
    r.*,
    mjBizAppsCommonRelationshipType_RelationshipTypeID."Name" AS "RelationshipType",
    mjBizAppsCommonPerson_FromPersonID."DisplayName" AS "FromPerson",
    mjBizAppsCommonOrganization_FromOrganizationID."Name" AS "FromOrganization",
    mjBizAppsCommonPerson_ToPersonID."DisplayName" AS "ToPerson",
    mjBizAppsCommonOrganization_ToOrganizationID."Name" AS "ToOrganization",
    mjBizAppsCommonJobFunction_JobFunctionID."Name" AS "JobFunction",
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID."Name" AS "SeniorityLevel"
FROM
    "__mj_bizappscommon"."Relationship" AS r
LEFT OUTER JOIN
    "__mj_bizappscommon"."RelationshipType" AS mjBizAppsCommonRelationshipType_RelationshipTypeID
  ON
    "r"."RelationshipTypeID" = mjBizAppsCommonRelationshipType_RelationshipTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_FromPersonID
  ON
    "r"."FromPersonID" = mjBizAppsCommonPerson_FromPersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_FromOrganizationID
  ON
    "r"."FromOrganizationID" = mjBizAppsCommonOrganization_FromOrganizationID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_ToPersonID
  ON
    "r"."ToPersonID" = mjBizAppsCommonPerson_ToPersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_ToOrganizationID
  ON
    "r"."ToOrganizationID" = mjBizAppsCommonOrganization_ToOrganizationID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."JobFunction" AS mjBizAppsCommonJobFunction_JobFunctionID
  ON
    "r"."JobFunctionID" = mjBizAppsCommonJobFunction_JobFunctionID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."SeniorityLevel" AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    "r"."SeniorityLevelID" = mjBizAppsCommonSeniorityLevel_SeniorityLevelID."ID"
$vsql$;
  v_target_reloptions TEXT[];
  v_needs_rls_opts BOOLEAN := FALSE;
  rec RECORD;
BEGIN
  SELECT c.reloptions INTO v_target_reloptions
  FROM pg_catalog.pg_class c
  JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = '__mj_bizappscommon'
    AND c.relname = 'vwRelationshipsGenerated'
    AND c.relkind = 'v';

  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwRelationshipsGenerated', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwRelationshipsGenerated'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwRelationshipsGenerated');
  END IF;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants + reloptions BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    reloptions  TEXT[],
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwRelationshipsGenerated'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, reloptions, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      dc.reloptions,
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwRelationshipsGenerated'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwRelationshipsGenerated" CASCADE;
  EXECUTE vsql;
  IF v_target_reloptions IS NOT NULL AND array_length(v_target_reloptions, 1) > 0 THEN
    EXECUTE format('ALTER VIEW %I.%I SET (%s)', '__mj_bizappscommon', 'vwRelationshipsGenerated', array_to_string(v_target_reloptions, ', '));
  END IF;
  SELECT EXISTS (
    WITH RECURSIVE ref_objs(obj_oid) AS (
      SELECT DISTINCT d.refobjid
      FROM pg_catalog.pg_class vc
      JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = vc.oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE vn.nspname = '__mj_bizappscommon'
        AND vc.relname = 'vwRelationshipsGenerated'
        AND vc.relkind = 'v'
        AND d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> vc.oid
      UNION
      SELECT DISTINCT d.refobjid
      FROM ref_objs ro
      JOIN pg_catalog.pg_rewrite rw ON rw.ev_class = ro.obj_oid
      JOIN pg_catalog.pg_depend d ON d.objid = rw.oid
      WHERE d.classid = 'pg_catalog.pg_rewrite'::regclass
        AND d.refclassid = 'pg_catalog.pg_class'::regclass
        AND d.deptype = 'n'
        AND d.refobjid <> ro.obj_oid
    )
    SELECT 1
    FROM ref_objs ro
    JOIN pg_catalog.pg_class tc ON tc.oid = ro.obj_oid
    WHERE tc.relkind IN ('r', 'p')
      AND tc.relrowsecurity = TRUE
      AND EXISTS (
        SELECT 1 FROM pg_catalog.pg_policy p
        WHERE p.polrelid = tc.oid
          AND p.polname LIKE 'pol_rls_%'
          AND p.polcmd = 'r'
          AND COALESCE(pg_catalog.obj_description(p.oid, 'pg_policy'), '') NOT LIKE '%PassThrough%'
      )
  ) INTO v_needs_rls_opts;
  IF v_needs_rls_opts THEN
    EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', '__mj_bizappscommon', 'vwRelationshipsGenerated');
  END IF;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql, reloptions FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
        IF rec.reloptions IS NOT NULL AND array_length(rec.reloptions, 1) > 0 THEN
          EXECUTE format('ALTER VIEW %I.%I SET (%s)', rec.schema_name, rec.view_name, array_to_string(rec.reloptions, ', '));
        END IF;
        IF v_needs_rls_opts AND rec.view_name NOT ILIKE '%_Unfiltered' THEN
          EXECUTE format('ALTER VIEW %I.%I SET (security_invoker = true, security_barrier = true)', rec.schema_name, rec.view_name);
        END IF;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;

DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwRelationships"') IS NOT NULL THEN
    EXECUTE 'REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_UI"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_Developer"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_Integration"'';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_UI"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Developer"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Integration"'';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."Relationship" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = ''__mj_bizappscommon''
          AND vc.relname = ''vwRelationships''
          AND vc.relkind = ''v''
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN (''security_invoker=true'', ''security_invoker=on'', ''security_invoker=1'')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_UI"'';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"'';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"'';
        END IF;
    END IF;
END $$;';
  END IF;
END
$if_view_exists$;


DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwRelationships"') IS NOT NULL THEN
    EXECUTE 'SELECT "__mj"."spRebindLayeredOuterView"(''__mj_bizappscommon'', ''vwRelationships'', ''vwRelationshipsGenerated'');';
  END IF;
END
$if_view_exists$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: Permissions for vwRelationships
-- ============================================================
DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwRelationships"') IS NOT NULL THEN
    EXECUTE 'REVOKE SELECT, INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_UI"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_Developer"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
        EXECUTE ''REVOKE INSERT, UPDATE, DELETE ON "__mj_bizappscommon"."vwRelationships" FROM "cdp_Integration"'';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_UI"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Developer"'';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
        EXECUTE ''GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Integration"'';
    END IF;
END $$;
REVOKE SELECT ON TABLE "__mj_bizappscommon"."Relationship" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_class vc
        JOIN pg_catalog.pg_namespace vn ON vn.oid = vc.relnamespace
        WHERE vn.nspname = ''__mj_bizappscommon''
          AND vc.relname = ''vwRelationships''
          AND vc.relkind = ''v''
          AND EXISTS (
              SELECT 1
              FROM unnest(vc.reloptions) AS opt
              WHERE lower(opt) IN (''security_invoker=true'', ''security_invoker=on'', ''security_invoker=1'')
          )
    ) THEN
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_UI'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_UI"'';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Developer'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"'';
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = ''cdp_Integration'') THEN
            EXECUTE ''GRANT SELECT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"'';
        END IF;
    END IF;
END $$;';
  END IF;
END
$if_view_exists$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spCreateRelationship
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateRelationship"(
    p_id UUID DEFAULT NULL,
    p_relationshiptypeid UUID DEFAULT NULL,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid UUID DEFAULT NULL,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid UUID DEFAULT NULL,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid UUID DEFAULT NULL,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid UUID DEFAULT NULL,
    p_title_clear boolean DEFAULT false,
    p_title varchar(255) DEFAULT NULL,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid UUID DEFAULT NULL,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid UUID DEFAULT NULL,
    p_istopexecutive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwRelationships" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Relationship"
        (
            "ID",
            "RelationshipTypeID",
                "FromPersonID",
                "FromOrganizationID",
                "ToPersonID",
                "ToOrganizationID",
                "Title",
                "StartDate",
                "EndDate",
                "Status",
                "Notes",
                "JobFunctionID",
                "SeniorityLevelID",
                "IsTopExecutive"
        )
    VALUES
        (
            v_new_id,
            p_relationshiptypeid,
                CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, NULL) END,
                CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, NULL) END,
                CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, NULL) END,
                CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, NULL) END,
                CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, NULL) END,
                CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, NULL) END,
                CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, NULL) END,
                COALESCE(p_status, 'Active'),
                CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, NULL) END,
                CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, NULL) END,
                CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, NULL) END,
                COALESCE(p_istopexecutive, FALSE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwRelationships"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spCreateRelationship'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE INSERT ON TABLE "__mj_bizappscommon"."Relationship" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE INSERT ON TABLE "__mj_bizappscommon"."Relationship" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateRelationship" TO "cdp_Developer"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateRelationship" TO "cdp_Integration"';
        EXECUTE 'GRANT INSERT ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
    END IF;
END $$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spUpdateRelationship
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateRelationship"(
    p_id UUID,
    p_relationshiptypeid UUID DEFAULT NULL,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid UUID DEFAULT NULL,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid UUID DEFAULT NULL,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid UUID DEFAULT NULL,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid UUID DEFAULT NULL,
    p_title_clear boolean DEFAULT false,
    p_title varchar(255) DEFAULT NULL,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid UUID DEFAULT NULL,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid UUID DEFAULT NULL,
    p_istopexecutive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwRelationships" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Relationship"
    SET
        "RelationshipTypeID" = COALESCE(p_relationshiptypeid, "RelationshipTypeID"),
        "FromPersonID" = CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, "FromPersonID") END,
        "FromOrganizationID" = CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, "FromOrganizationID") END,
        "ToPersonID" = CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, "ToPersonID") END,
        "ToOrganizationID" = CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, "ToOrganizationID") END,
        "Title" = CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, "Title") END,
        "StartDate" = CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, "StartDate") END,
        "EndDate" = CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, "EndDate") END,
        "Status" = COALESCE(p_status, "Status"),
        "Notes" = CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, "Notes") END,
        "JobFunctionID" = CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, "JobFunctionID") END,
        "SeniorityLevelID" = CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, "SeniorityLevelID") END,
        "IsTopExecutive" = COALESCE(p_istopexecutive, "IsTopExecutive"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwRelationships"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spUpdateRelationship'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
    END LOOP;
END $$;
REVOKE UPDATE ON TABLE "__mj_bizappscommon"."Relationship" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE UPDATE ON TABLE "__mj_bizappscommon"."Relationship" FROM "cdp_UI"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateRelationship" TO "cdp_Developer"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"';
        EXECUTE 'GRANT SELECT ("ID", "RelationshipTypeID", "FromPersonID", "FromOrganizationID", "ToPersonID", "ToOrganizationID", "Title", "StartDate", "EndDate", "Status", "Notes", "JobFunctionID", "SeniorityLevelID", "IsTopExecutive") ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Developer"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateRelationship" TO "cdp_Integration"';
        EXECUTE 'GRANT UPDATE ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID", "RelationshipTypeID", "FromPersonID", "FromOrganizationID", "ToPersonID", "ToOrganizationID", "Title", "StartDate", "EndDate", "Status", "Notes", "JobFunctionID", "SeniorityLevelID", "IsTopExecutive") ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
    END IF;
END $$;


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Relationship table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_relationship"()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW."__mj_UpdatedAt" IS NOT DISTINCT FROM OLD."__mj_UpdatedAt" THEN
        NEW."__mj_UpdatedAt" := NOW();
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_relationship" ON "__mj_bizappscommon"."Relationship";

CREATE TRIGGER "trg_update_relationship"
BEFORE UPDATE ON "__mj_bizappscommon"."Relationship"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_relationship"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spDeleteRelationship
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteRelationship"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."Relationship"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_catalog.pg_proc p
        JOIN pg_catalog.pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND p.proname = 'spDeleteRelationship'
          AND p.prokind IN ('f', 'p')
    LOOP
        EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM PUBLIC', r.sig);
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_UI');
        END IF;
        IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
            EXECUTE format('REVOKE EXECUTE ON ROUTINE %s FROM %I', r.sig, 'cdp_Developer');
        END IF;
    END LOOP;
END $$;
REVOKE DELETE ON TABLE "__mj_bizappscommon"."Relationship" FROM PUBLIC;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_UI') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."Relationship" FROM "cdp_UI"';
    END IF;
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Developer') THEN
        EXECUTE 'REVOKE DELETE ON TABLE "__mj_bizappscommon"."Relationship" FROM "cdp_Developer"';
    END IF;
END $$;
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'cdp_Integration') THEN
        EXECUTE 'GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteRelationship" TO "cdp_Integration"';
        EXECUTE 'GRANT DELETE ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
        EXECUTE 'GRANT SELECT ("ID") ON TABLE "__mj_bizappscommon"."Relationship" TO "cdp_Integration"';
    END IF;
END $$;

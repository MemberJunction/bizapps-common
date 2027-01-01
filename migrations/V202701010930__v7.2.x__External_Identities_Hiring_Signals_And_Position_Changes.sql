-- =============================================================================
-- Migration: V202701010930__v7.2.x__External_Identities_Hiring_Signals_And_Position_Changes.sql
-- Description: Add External Identity registry (ExternalIdentityType, ExternalIdentity),
--              Association / Organization Job Posting Crawler tables
--              (OrganizationJobsPage, OrganizationJobPosting, OrganizationJobCrawlRun),
--              and Position Change Alert tables (PositionChangeEventType,
--              PositionChangeMatchMethod, PersonPositionChangeEvent) in __mj_BizAppsCommon.
--
-- Notes:
--   - __mj_CreatedAt and __mj_UpdatedAt are omitted from hand-written DDL; MJ CodeGen
--     owns and adds system audit columns automatically.
--   - Foreign-key indexes (IDX_AUTO_MJ_FKEY_*) are added automatically by MJ CodeGen.
--   - Lookup seed rows ship declaratively under metadata/ (external-identity-types,
--     position-change-event-types, position-change-match-methods).
-- =============================================================================

--------------------------------------------------------------------------------
-- 1. ExternalIdentityType
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[ExternalIdentityType] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_ExternalIdentityType_ID] DEFAULT (NEWSEQUENTIALID()),
    [Name] NVARCHAR(100) NOT NULL,
    [Code] NVARCHAR(50) NOT NULL,
    [Description] NVARCHAR(500) NULL,
    [DriverClass] NVARCHAR(200) NULL,
    [BaseURL] NVARCHAR(500) NULL,
    [IconClass] NVARCHAR(100) NULL,
    [IsActive] BIT NOT NULL CONSTRAINT [DF_ExternalIdentityType_IsActive] DEFAULT (1),
    CONSTRAINT [PK_ExternalIdentityType] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [UQ_ExternalIdentityType_Name] UNIQUE ([Name]),
    CONSTRAINT [UQ_ExternalIdentityType_Code] UNIQUE ([Code])
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Unique identifier for the external identity provider type.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'ID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'Name';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'Code';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional description of the external identity system and how identifiers are resolved.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'Description';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'DriverClass';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Base web URL for constructing external profile links when ExternalURL is not explicitly populated.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'BaseURL';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Font Awesome icon class displayed alongside identities of this provider type.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'IconClass';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Indicates whether this external identity provider type is currently active for matching and enrichment.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentityType',
    @level2type = N'COLUMN', @level2name = N'IsActive';
GO

--------------------------------------------------------------------------------
-- 2. ExternalIdentity
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[ExternalIdentity] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_ExternalIdentity_ID] DEFAULT (NEWSEQUENTIALID()),
    [ExternalIdentityTypeID] UNIQUEIDENTIFIER NOT NULL,
    [PersonID] UNIQUEIDENTIFIER NULL,
    [OrganizationID] UNIQUEIDENTIFIER NULL,
    [ExternalID] NVARCHAR(255) NOT NULL,
    [ExternalURL] NVARCHAR(1000) NULL,
    [MatchStatus] NVARCHAR(30) NOT NULL CONSTRAINT [DF_ExternalIdentity_MatchStatus] DEFAULT (N'Matched'),
    [MatchConfidence] DECIMAL(5, 4) NULL,
    [LastEnrichedAt] DATETIMEOFFSET NULL,
    [RawMetadataJSON] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK_ExternalIdentity] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [FK_ExternalIdentity_Type] FOREIGN KEY ([ExternalIdentityTypeID]) REFERENCES [${flyway:defaultSchema}].[ExternalIdentityType]([ID]),
    CONSTRAINT [FK_ExternalIdentity_Person] FOREIGN KEY ([PersonID]) REFERENCES [${flyway:defaultSchema}].[Person]([ID]),
    CONSTRAINT [FK_ExternalIdentity_Organization] FOREIGN KEY ([OrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [CK_ExternalIdentity_SingleParty] CHECK (
        ([PersonID] IS NOT NULL AND [OrganizationID] IS NULL)
        OR ([PersonID] IS NULL AND [OrganizationID] IS NOT NULL)
    ),
    CONSTRAINT [CK_ExternalIdentity_MatchStatus] CHECK ([MatchStatus] IN (N'Matched', N'NeedsReview', N'Rejected')),
    CONSTRAINT [CK_ExternalIdentity_MatchConfidence] CHECK ([MatchConfidence] IS NULL OR ([MatchConfidence] >= 0.0000 AND [MatchConfidence] <= 1.0000)),
    CONSTRAINT [CK_ExternalIdentity_RawMetadataJSON] CHECK ([RawMetadataJSON] IS NULL OR ISJSON([RawMetadataJSON]) = 1)
);
GO

CREATE UNIQUE NONCLUSTERED INDEX [UQ_ExternalIdentity_Matched_Person]
    ON [${flyway:defaultSchema}].[ExternalIdentity] ([ExternalIdentityTypeID], [ExternalID])
    WHERE [PersonID] IS NOT NULL AND [MatchStatus] = N'Matched';
GO

CREATE UNIQUE NONCLUSTERED INDEX [UQ_ExternalIdentity_Matched_Organization]
    ON [${flyway:defaultSchema}].[ExternalIdentity] ([ExternalIdentityTypeID], [ExternalID])
    WHERE [OrganizationID] IS NOT NULL AND [MatchStatus] = N'Matched';
GO

CREATE NONCLUSTERED INDEX [IX_ExternalIdentity_PersonID]
    ON [${flyway:defaultSchema}].[ExternalIdentity] ([PersonID], [ExternalIdentityTypeID], [MatchStatus])
    INCLUDE ([ExternalID], [LastEnrichedAt])
    WHERE [PersonID] IS NOT NULL;
GO

CREATE NONCLUSTERED INDEX [IX_ExternalIdentity_OrganizationID]
    ON [${flyway:defaultSchema}].[ExternalIdentity] ([OrganizationID], [ExternalIdentityTypeID], [MatchStatus])
    INCLUDE ([ExternalID], [LastEnrichedAt])
    WHERE [OrganizationID] IS NOT NULL;
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Unique identifier for the external identity link.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'ID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Foreign key to ExternalIdentityType identifying the external provider system.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'ExternalIdentityTypeID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'PersonID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'OrganizationID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'ExternalID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional direct web URL to the profile or record in the external provider system.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'ExternalURL';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Resolution status of this external identity link: Matched, NeedsReview, or Rejected.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'MatchStatus';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional match confidence score on a 0.0000 to 1.0000 scale.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'MatchConfidence';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'UTC timestamp when this external identity was last refreshed or enriched from the provider.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'LastEnrichedAt';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional JSON payload storing provider-specific metadata or enrichment attributes.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ExternalIdentity',
    @level2type = N'COLUMN', @level2name = N'RawMetadataJSON';
GO

--------------------------------------------------------------------------------
-- 3. OrganizationJobsPage
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_OrganizationJobsPage_ID] DEFAULT (NEWSEQUENTIALID()),
    [OrganizationID] UNIQUEIDENTIFIER NOT NULL,
    [Priority] INT NOT NULL CONSTRAINT [DF_OrganizationJobsPage_Priority] DEFAULT (100),
    [SeedURL] NVARCHAR(1000) NOT NULL,
    [ResolvedCareersURL] NVARCHAR(1000) NULL,
    [ExternalATSURL] NVARCHAR(1000) NULL,
    [ATSVendor] NVARCHAR(60) NULL,
    [PageClassification] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobsPage_PageClassification] DEFAULT (N'Unclassified'),
    [DiscoveryMethod] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobsPage_DiscoveryMethod] DEFAULT (N'AutoDiscovered'),
    [RobotsPolicyStatus] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobsPage_RobotsPolicyStatus] DEFAULT (N'Unknown'),
    [RobotsLastCheckedAt] DATETIMEOFFSET NULL,
    [CrawlDelayMs] INT NULL,
    [CrawlStatus] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobsPage_CrawlStatus] DEFAULT (N'Pending'),
    [ConsecutiveFailureCount] INT NOT NULL CONSTRAINT [DF_OrganizationJobsPage_ConsecutiveFailureCount] DEFAULT (0),
    [LastCrawledAt] DATETIMEOFFSET NULL,
    [LastSuccessfulCrawlAt] DATETIMEOFFSET NULL,
    [NextCrawlAfter] DATETIMEOFFSET NULL,
    [LastError] NVARCHAR(1000) NULL,
    [IsActive] BIT NOT NULL CONSTRAINT [DF_OrganizationJobsPage_IsActive] DEFAULT (1),
    [Notes] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK_OrganizationJobsPage] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [FK_OrganizationJobsPage_Organization] FOREIGN KEY ([OrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [UQ_OrganizationJobsPage_Org_SeedURL] UNIQUE ([OrganizationID], [SeedURL]),
    CONSTRAINT [CK_OrganizationJobsPage_Classification] CHECK ([PageClassification] IN (N'Unclassified', N'OrgCareers', N'OffSiteATS', N'MemberJobBoard', N'NotCareers', N'NoCareersPage')),
    CONSTRAINT [CK_OrganizationJobsPage_DiscoveryMethod] CHECK ([DiscoveryMethod] IN (N'AutoDiscovered', N'Manual', N'Sitemap', N'ExternalDirectory')),
    CONSTRAINT [CK_OrganizationJobsPage_RobotsStatus] CHECK ([RobotsPolicyStatus] IN (N'Unknown', N'Allowed', N'Disallowed', N'ServerError', N'Unreachable')),
    CONSTRAINT [CK_OrganizationJobsPage_CrawlStatus] CHECK ([CrawlStatus] IN (N'Pending', N'Active', N'RobotsBlocked', N'QuarantinedMemberBoard', N'Failing', N'Paused')),
    CONSTRAINT [CK_OrganizationJobsPage_Counts] CHECK ([Priority] >= 0 AND [ConsecutiveFailureCount] >= 0 AND ([CrawlDelayMs] IS NULL OR [CrawlDelayMs] >= 0))
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Unique identifier for the monitored organization jobs page.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'ID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Foreign key to the Organization whose careers page is being monitored.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'OrganizationID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'Priority';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Initial seed URL configured or discovered for this organization careers page.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'SeedURL';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Final resolved careers landing URL after redirects or discovery.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'ResolvedCareersURL';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'ExternalATSURL';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'ATSVendor';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'PageClassification';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'DiscoveryMethod';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'RobotsPolicyStatus';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'UTC timestamp when robots.txt was last evaluated for this page.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'RobotsLastCheckedAt';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional per-page crawl delay in milliseconds derived from robots.txt or site policy.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'CrawlDelayMs';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'CrawlStatus';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Count of consecutive failed crawl attempts for backoff and alerting.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'ConsecutiveFailureCount';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'UTC timestamp of the most recent crawl attempt regardless of outcome.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'LastCrawledAt';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'UTC timestamp of the most recent successful crawl run.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'LastSuccessfulCrawlAt';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Earliest UTC timestamp when this page is eligible for its next scheduled crawl.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'NextCrawlAfter';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Summary of the most recent error encountered while crawling this page.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'LastError';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Indicates whether this organization jobs page is active for monitoring.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'IsActive';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional administrative or classification notes about this careers page.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobsPage',
    @level2type = N'COLUMN', @level2name = N'Notes';
GO

--------------------------------------------------------------------------------
-- 4. OrganizationJobPosting
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_OrganizationJobPosting_ID] DEFAULT (NEWSEQUENTIALID()),
    [OrganizationID] UNIQUEIDENTIFIER NOT NULL,
    [OrganizationJobsPageID] UNIQUEIDENTIFIER NOT NULL,
    [ExternalPostingKey] NVARCHAR(255) NULL,
    [CanonicalURL] NVARCHAR(1000) NOT NULL,
    [Title] NVARCHAR(300) NOT NULL,
    [NormalizedTitle] NVARCHAR(300) NOT NULL,
    [Department] NVARCHAR(150) NULL,
    [JobFunctionID] UNIQUEIDENTIFIER NULL,
    [SeniorityLevelID] UNIQUEIDENTIFIER NULL,
    [IsExecutiveRole] BIT NOT NULL CONSTRAINT [DF_OrganizationJobPosting_IsExecutiveRole] DEFAULT (0),
    [IsTopExecutiveRole] BIT NOT NULL CONSTRAINT [DF_OrganizationJobPosting_IsTopExecutiveRole] DEFAULT (0),
    [LocationText] NVARCHAR(250) NULL,
    [WorkMode] NVARCHAR(20) NOT NULL CONSTRAINT [DF_OrganizationJobPosting_WorkMode] DEFAULT (N'Unknown'),
    [EmploymentType] NVARCHAR(30) NULL,
    [SalaryMin] DECIMAL(14, 2) NULL,
    [SalaryMax] DECIMAL(14, 2) NULL,
    [SalaryCurrency] NVARCHAR(10) NULL,
    [DescriptionExcerpt] NVARCHAR(2000) NULL,
    [ContentHash] CHAR(64) NOT NULL,
    [SignalFingerprint] CHAR(64) NOT NULL,
    [Status] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobPosting_Status] DEFAULT (N'Open'),
    [FirstSeenAt] DATETIMEOFFSET NOT NULL CONSTRAINT [DF_OrganizationJobPosting_FirstSeenAt] DEFAULT (GETUTCDATE()),
    [LastSeenAt] DATETIMEOFFSET NOT NULL CONSTRAINT [DF_OrganizationJobPosting_LastSeenAt] DEFAULT (GETUTCDATE()),
    [ClosedAt] DATETIMEOFFSET NULL,
    [CloseReason] NVARCHAR(40) NULL,
    [ConsecutiveMissCount] INT NOT NULL CONSTRAINT [DF_OrganizationJobPosting_ConsecutiveMissCount] DEFAULT (0),
    [RepostOfJobPostingID] UNIQUEIDENTIFIER NULL,
    [RepostCount] INT NOT NULL CONSTRAINT [DF_OrganizationJobPosting_RepostCount] DEFAULT (0),
    [IsMemberJobBoardSuspect] BIT NOT NULL CONSTRAINT [DF_OrganizationJobPosting_IsMemberJobBoardSuspect] DEFAULT (0),
    [MemberJobBoardConfidence] DECIMAL(5, 4) NULL,
    [EmployerNameExtracted] NVARCHAR(250) NULL,
    [ClassificationNotes] NVARCHAR(500) NULL,
    [RawMetadataJSON] NVARCHAR(MAX) NULL,
    CONSTRAINT [PK_OrganizationJobPosting] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [FK_OrganizationJobPosting_Organization] FOREIGN KEY ([OrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [FK_OrganizationJobPosting_JobsPage] FOREIGN KEY ([OrganizationJobsPageID]) REFERENCES [${flyway:defaultSchema}].[OrganizationJobsPage]([ID]),
    CONSTRAINT [FK_OrganizationJobPosting_JobFunction] FOREIGN KEY ([JobFunctionID]) REFERENCES [${flyway:defaultSchema}].[JobFunction]([ID]),
    CONSTRAINT [FK_OrganizationJobPosting_SeniorityLevel] FOREIGN KEY ([SeniorityLevelID]) REFERENCES [${flyway:defaultSchema}].[SeniorityLevel]([ID]),
    CONSTRAINT [FK_OrganizationJobPosting_RepostOf] FOREIGN KEY ([RepostOfJobPostingID]) REFERENCES [${flyway:defaultSchema}].[OrganizationJobPosting]([ID]),
    CONSTRAINT [CK_OrganizationJobPosting_Status] CHECK ([Status] IN (N'Open', N'Closed', N'RejectedMemberBoard', N'Archived')),
    CONSTRAINT [CK_OrganizationJobPosting_WorkMode] CHECK ([WorkMode] IN (N'OnSite', N'Hybrid', N'Remote', N'Unknown')),
    CONSTRAINT [CK_OrganizationJobPosting_CloseReason] CHECK ([CloseReason] IS NULL OR [CloseReason] IN (N'TwoConsecutiveMisses', N'ExplicitFilledNotice', N'PageRemoved', N'ManualClose', N'MemberBoardRejected')),
    CONSTRAINT [CK_OrganizationJobPosting_ClosedInvariants] CHECK (
        [Status] <> N'Closed'
        OR (
            [ClosedAt] IS NOT NULL
            AND [CloseReason] IS NOT NULL
            AND ([CloseReason] <> N'TwoConsecutiveMisses' OR [ConsecutiveMissCount] >= 2)
        )
    ),
    CONSTRAINT [CK_OrganizationJobPosting_NoSelfRepost] CHECK ([RepostOfJobPostingID] IS NULL OR [RepostOfJobPostingID] <> [ID]),
    CONSTRAINT [CK_OrganizationJobPosting_Counts] CHECK ([ConsecutiveMissCount] >= 0 AND [RepostCount] >= 0),
    CONSTRAINT [CK_OrganizationJobPosting_Salary] CHECK (
        ([SalaryMin] IS NULL OR [SalaryMin] >= 0)
        AND ([SalaryMax] IS NULL OR [SalaryMax] >= 0)
        AND ([SalaryMin] IS NULL OR [SalaryMax] IS NULL OR [SalaryMax] >= [SalaryMin])
    ),
    CONSTRAINT [CK_OrganizationJobPosting_MemberConfidence] CHECK ([MemberJobBoardConfidence] IS NULL OR ([MemberJobBoardConfidence] >= 0.0000 AND [MemberJobBoardConfidence] <= 1.0000)),
    CONSTRAINT [CK_OrganizationJobPosting_RawMetadataJSON] CHECK ([RawMetadataJSON] IS NULL OR ISJSON([RawMetadataJSON]) = 1)
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobPosting';
GO

EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Unique identifier for the organization job posting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to the hiring Organization.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'OrganizationID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to the OrganizationJobsPage from which this posting was observed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'OrganizationJobsPageID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional ATS or site-specific posting identifier used for stable deduplication.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ExternalPostingKey';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Canonical URL of the job posting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'CanonicalURL';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Raw job title as extracted from the careers page or ATS.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'Title';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Normalized lowercase/trimmed job title used for matching and repost fingerprinting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'NormalizedTitle';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional department or team label extracted from the posting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'Department';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'JobFunctionID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'SeniorityLevelID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'IsExecutiveRole';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'True strictly when the posting is for the organization''s top staff executive role (e.g., CEO, Executive Director, President & CEO).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'IsTopExecutiveRole';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Location text extracted from the posting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'LocationText';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Work location mode: OnSite, Hybrid, Remote, or Unknown.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'WorkMode';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional employment type label (e.g., Full-Time, Part-Time, Contract).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'EmploymentType';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional minimum stated compensation amount.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'SalaryMin';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional maximum stated compensation amount.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'SalaryMax';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'SalaryCurrency';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Short sanitized excerpt of the job posting description (up to 2000 characters).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'DescriptionExcerpt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'64-character SHA-256 hex hash of the normalized posting content for change detection.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ContentHash';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'SignalFingerprint';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'Status';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when this posting was first observed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'FirstSeenAt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when this posting was most recently observed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'LastSeenAt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when this posting was closed (required when Status = Closed).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ClosedAt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'CloseReason';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ConsecutiveMissCount';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'RepostOfJobPostingID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Cumulative count of repost generations linked to this role.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'RepostCount';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'IsMemberJobBoardSuspect';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization''s own careers page.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'MemberJobBoardConfidence';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Employer name extracted from the posting content for cross-checking against the target Organization.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'EmployerNameExtracted';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Brief notes describing job-title classification or member job board filtering rationale.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'ClassificationNotes';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional JSON payload containing raw structured fields extracted from the posting.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobPosting', @level2type = N'COLUMN', @level2name = N'RawMetadataJSON';
GO

--------------------------------------------------------------------------------
-- 5. OrganizationJobCrawlRun
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_ID] DEFAULT (NEWSEQUENTIALID()),
    [BatchID] UNIQUEIDENTIFIER NOT NULL,
    [OrganizationID] UNIQUEIDENTIFIER NOT NULL,
    [OrganizationJobsPageID] UNIQUEIDENTIFIER NOT NULL,
    [StartedAt] DATETIMEOFFSET NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_StartedAt] DEFAULT (GETUTCDATE()),
    [CompletedAt] DATETIMEOFFSET NULL,
    [Status] NVARCHAR(30) NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_Status] DEFAULT (N'Running'),
    [PagesFetched] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_PagesFetched] DEFAULT (0),
    [RobotsBlockedCount] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_RobotsBlockedCount] DEFAULT (0),
    [ExternalHopsUsed] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_ExternalHopsUsed] DEFAULT (0),
    [PostingsObserved] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_PostingsObserved] DEFAULT (0),
    [PostingsOpened] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_PostingsOpened] DEFAULT (0),
    [PostingsReposted] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_PostingsReposted] DEFAULT (0),
    [PostingsClosed] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_PostingsClosed] DEFAULT (0),
    [MemberBoardFilteredCount] INT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_MemberBoardFilteredCount] DEFAULT (0),
    [EligibleForMissIncrement] BIT NOT NULL CONSTRAINT [DF_OrganizationJobCrawlRun_EligibleForMissIncrement] DEFAULT (0),
    [ErrorSummary] NVARCHAR(2000) NULL,
    CONSTRAINT [PK_OrganizationJobCrawlRun] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [FK_OrganizationJobCrawlRun_Organization] FOREIGN KEY ([OrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [FK_OrganizationJobCrawlRun_JobsPage] FOREIGN KEY ([OrganizationJobsPageID]) REFERENCES [${flyway:defaultSchema}].[OrganizationJobsPage]([ID]),
    CONSTRAINT [CK_OrganizationJobCrawlRun_Status] CHECK ([Status] IN (N'Running', N'Completed', N'Partial', N'RobotsBlocked', N'QuarantinedMemberBoard', N'Failed')),
    CONSTRAINT [CK_OrganizationJobCrawlRun_Counts] CHECK (
        [PagesFetched] >= 0 AND [RobotsBlockedCount] >= 0 AND [ExternalHopsUsed] >= 0
        AND [PostingsObserved] >= 0 AND [PostingsOpened] >= 0 AND [PostingsReposted] >= 0
        AND [PostingsClosed] >= 0 AND [MemberBoardFilteredCount] >= 0
    )
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun';
GO

EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Unique identifier for the job crawl run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'ID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'BatchID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to the Organization crawled.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'OrganizationID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to the OrganizationJobsPage crawled.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'OrganizationJobsPageID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when the crawl run started.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'StartedAt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when the crawl run finished.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'CompletedAt';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'Status';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Total HTTP pages fetched during this crawl run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'PagesFetched';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of URLs skipped due to RFC 9309 robots.txt disallow rules.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'RobotsBlockedCount';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of off-site single-organization ATS hops followed during this crawl run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'ExternalHopsUsed';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Total valid postings observed on the page during this run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'PostingsObserved';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of newly opened postings created during this run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'PostingsOpened';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of newly observed postings linked as 180-day reposts during this run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'PostingsReposted';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of previously open postings closed during this run.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'PostingsClosed';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Number of candidate postings rejected or filtered by the 3-layer member job board filter.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'MemberBoardFilteredCount';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'EligibleForMissIncrement';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional error summary if the crawl run encountered warnings or failed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'OrganizationJobCrawlRun', @level2type = N'COLUMN', @level2name = N'ErrorSummary';
GO

--------------------------------------------------------------------------------
-- 6. PositionChangeEventType
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[PositionChangeEventType] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_PositionChangeEventType_ID] DEFAULT (NEWSEQUENTIALID()),
    [Name] NVARCHAR(100) NOT NULL,
    [Code] NVARCHAR(50) NOT NULL,
    [Description] NVARCHAR(500) NULL,
    [IconClass] NVARCHAR(100) NULL,
    [DefaultPriority] NVARCHAR(20) NOT NULL CONSTRAINT [DF_PositionChangeEventType_DefaultPriority] DEFAULT (N'Medium'),
    [IsActive] BIT NOT NULL CONSTRAINT [DF_PositionChangeEventType_IsActive] DEFAULT (1),
    CONSTRAINT [PK_PositionChangeEventType] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [UQ_PositionChangeEventType_Name] UNIQUE ([Name]),
    CONSTRAINT [UQ_PositionChangeEventType_Code] UNIQUE ([Code]),
    CONSTRAINT [CK_PositionChangeEventType_DefaultPriority] CHECK ([DefaultPriority] IN (N'Critical', N'High', N'Medium', N'Low'))
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'PositionChangeEventType';
GO

EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Unique identifier for the position change event type.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'ID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Human-readable display name for the position change event type.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'Name';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'Code';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional description of when this position change event type is emitted.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'Description';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Font Awesome icon class displayed alongside events of this type.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'IconClass';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Default alert priority for events of this type: Critical, High, Medium, or Low.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'DefaultPriority';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Indicates whether this event type is active.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeEventType', @level2type = N'COLUMN', @level2name = N'IsActive';
GO

--------------------------------------------------------------------------------
-- 7. PositionChangeMatchMethod
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_PositionChangeMatchMethod_ID] DEFAULT (NEWSEQUENTIALID()),
    [Name] NVARCHAR(100) NOT NULL,
    [Code] NVARCHAR(50) NOT NULL,
    [Description] NVARCHAR(500) NULL,
    [IsActive] BIT NOT NULL CONSTRAINT [DF_PositionChangeMatchMethod_IsActive] DEFAULT (1),
    CONSTRAINT [PK_PositionChangeMatchMethod] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [UQ_PositionChangeMatchMethod_Name] UNIQUE ([Name]),
    CONSTRAINT [UQ_PositionChangeMatchMethod_Code] UNIQUE ([Code])
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual).',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod';
GO

EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Unique identifier for the position change match method.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod', @level2type = N'COLUMN', @level2name = N'ID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Human-readable name for the match method.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod', @level2type = N'COLUMN', @level2name = N'Name';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual).', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod', @level2type = N'COLUMN', @level2name = N'Code';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional description of how this match method resolves a person record.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod', @level2type = N'COLUMN', @level2name = N'Description';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Indicates whether this match method is active.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PositionChangeMatchMethod', @level2type = N'COLUMN', @level2name = N'IsActive';
GO

--------------------------------------------------------------------------------
-- 8. PersonPositionChangeEvent
--------------------------------------------------------------------------------
CREATE TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] (
    [ID] UNIQUEIDENTIFIER NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_ID] DEFAULT (NEWSEQUENTIALID()),
    [IdempotencyKey] NVARCHAR(150) NOT NULL,
    [PositionChangeEventTypeID] UNIQUEIDENTIFIER NOT NULL,
    [PositionChangeMatchMethodID] UNIQUEIDENTIFIER NOT NULL,
    [ExternalIdentityID] UNIQUEIDENTIFIER NULL,
    [PersonID] UNIQUEIDENTIFIER NOT NULL,
    [PreviousOrganizationID] UNIQUEIDENTIFIER NULL,
    [NewOrganizationID] UNIQUEIDENTIFIER NULL,
    [PreviousTitle] NVARCHAR(255) NULL,
    [NewTitle] NVARCHAR(255) NULL,
    [IsNewTopExecutive] BIT NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_IsNewTopExecutive] DEFAULT (0),
    [EffectiveDate] DATE NOT NULL,
    [MaxMeaningfulnessScore] DECIMAL(3, 2) NULL,
    [MeaningfulActivityCount] INT NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_MeaningfulActivityCount] DEFAULT (0),
    [Priority] NVARCHAR(20) NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_Priority] DEFAULT (N'Medium'),
    [AlertStatus] NVARCHAR(30) NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_AlertStatus] DEFAULT (N'Pending'),
    [TaskID] UNIQUEIDENTIFIER NULL,
    [StandingOrderSignalID] NVARCHAR(150) NULL,
    [DetectedAt] DATETIMEOFFSET NOT NULL CONSTRAINT [DF_PersonPositionChangeEvent_DetectedAt] DEFAULT (GETUTCDATE()),
    CONSTRAINT [PK_PersonPositionChangeEvent] PRIMARY KEY CLUSTERED ([ID]),
    CONSTRAINT [UQ_PersonPositionChangeEvent_IdempotencyKey] UNIQUE ([IdempotencyKey]),
    CONSTRAINT [FK_PersonPositionChangeEvent_EventType] FOREIGN KEY ([PositionChangeEventTypeID]) REFERENCES [${flyway:defaultSchema}].[PositionChangeEventType]([ID]),
    CONSTRAINT [FK_PersonPositionChangeEvent_MatchMethod] FOREIGN KEY ([PositionChangeMatchMethodID]) REFERENCES [${flyway:defaultSchema}].[PositionChangeMatchMethod]([ID]),
    CONSTRAINT [FK_PersonPositionChangeEvent_ExternalIdentity] FOREIGN KEY ([ExternalIdentityID]) REFERENCES [${flyway:defaultSchema}].[ExternalIdentity]([ID]),
    CONSTRAINT [FK_PersonPositionChangeEvent_Person] FOREIGN KEY ([PersonID]) REFERENCES [${flyway:defaultSchema}].[Person]([ID]),
    CONSTRAINT [FK_PersonPositionChangeEvent_PrevOrg] FOREIGN KEY ([PreviousOrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [FK_PersonPositionChangeEvent_NewOrg] FOREIGN KEY ([NewOrganizationID]) REFERENCES [${flyway:defaultSchema}].[Organization]([ID]),
    CONSTRAINT [CK_PersonPositionChangeEvent_Priority] CHECK ([Priority] IN (N'Critical', N'High', N'Medium', N'Low')),
    CONSTRAINT [CK_PersonPositionChangeEvent_AlertStatus] CHECK ([AlertStatus] IN (N'Pending', N'TaskCreated', N'Suppressed', N'Dismissed', N'Actioned')),
    CONSTRAINT [CK_PersonPositionChangeEvent_Score] CHECK ([MaxMeaningfulnessScore] IS NULL OR ([MaxMeaningfulnessScore] >= 0.00 AND [MaxMeaningfulnessScore] <= 5.00)),
    CONSTRAINT [CK_PersonPositionChangeEvent_ActivityCount] CHECK ([MeaningfulActivityCount] >= 0)
);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent';
GO

EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Unique identifier for the person position change event.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'ID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'IdempotencyKey';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to PositionChangeEventType identifying the kind of transition.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'PositionChangeEventTypeID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to PositionChangeMatchMethod indicating how the Person record was matched.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'PositionChangeMatchMethodID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional foreign key to ExternalIdentity when the person was matched through an external identity link.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'ExternalIdentityID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Foreign key to the Person whose position changed.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'PersonID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional foreign key to the Person''s previous Organization.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'PreviousOrganizationID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional foreign key to the Person''s new Organization.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'NewOrganizationID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Person''s previous role title prior to this change.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'PreviousTitle';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Person''s new role title after this change.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'NewTitle';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'True when the new position represents the destination organization''s top staff executive role.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'IsNewTopExecutive';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Effective date of the position or employer change.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'EffectiveDate';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'MaxMeaningfulnessScore';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Count of activities meeting the meaningfulness threshold within the warmth lookback window.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'MeaningfulActivityCount';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Evaluated alert priority: Critical, High, Medium, or Low.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'Priority';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'AlertStatus';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional soft reference UUID to a downstream Task created for this position change alert.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'TaskID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'Optional correlation identifier for downstream standing-order or workflow signal dispatch.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'StandingOrderSignalID';
GO
EXEC sp_addextendedproperty @name = N'MS_Description', @value = N'UTC timestamp when this position change event was detected and recorded.', @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}', @level1type = N'TABLE', @level1name = N'PersonPositionChangeEvent', @level2type = N'COLUMN', @level2name = N'DetectedAt';
GO


















































-- =============================================================================
-- CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND.
-- =============================================================================

/* SQL generated to create new entity MJ_BizApps_Common: External Identities */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         'd01125ce-0cd2-46ec-bb47-47190c32d31c',
         'MJ_BizApps_Common: External Identities',
         'External Identities',
         'Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata.',
         NULL,
         'ExternalIdentity',
         'vwExternalIdentities',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: External Identities to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'd01125ce-0cd2-46ec-bb47-47190c32d31c', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identities for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('d01125ce-0cd2-46ec-bb47-47190c32d31c' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Organization Jobs Pages */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         'a7f61b5a-d95a-46cd-a56f-e42938910805',
         'MJ_BizApps_Common: Organization Jobs Pages',
         'Organization Jobs Pages',
         'Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling.',
         NULL,
         'OrganizationJobsPage',
         'vwOrganizationJobsPages',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Organization Jobs Pages to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'a7f61b5a-d95a-46cd-a56f-e42938910805', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Jobs Pages for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('a7f61b5a-d95a-46cd-a56f-e42938910805' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Organization Job Postings */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         'e79de5f8-655a-4677-8ae9-457ea641c54f',
         'MJ_BizApps_Common: Organization Job Postings',
         'Organization Job Postings',
         'Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata.',
         NULL,
         'OrganizationJobPosting',
         'vwOrganizationJobPostings',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Organization Job Postings to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'e79de5f8-655a-4677-8ae9-457ea641c54f', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Postings for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('e79de5f8-655a-4677-8ae9-457ea641c54f' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Organization Job Crawl Runs */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         'b354a808-15a3-4a7a-b58a-51b48bf1a37a',
         'MJ_BizApps_Common: Organization Job Crawl Runs',
         'Organization Job Crawl Runs',
         'Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility.',
         NULL,
         'OrganizationJobCrawlRun',
         'vwOrganizationJobCrawlRuns',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Organization Job Crawl Runs to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'b354a808-15a3-4a7a-b58a-51b48bf1a37a', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Organization Job Crawl Runs for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('b354a808-15a3-4a7a-b58a-51b48bf1a37a' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Position Change Event Types */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         'c0bf7e4a-6f09-48be-b53c-25569acf978d',
         'MJ_BizApps_Common: Position Change Event Types',
         'Position Change Event Types',
         'Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities.',
         NULL,
         'PositionChangeEventType',
         'vwPositionChangeEventTypes',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Position Change Event Types to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'c0bf7e4a-6f09-48be-b53c-25569acf978d', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Event Types for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('c0bf7e4a-6f09-48be-b53c-25569acf978d' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Position Change Match Methods */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         '31eef129-d563-4be6-b3b7-d60001e3e563',
         'MJ_BizApps_Common: Position Change Match Methods',
         'Position Change Match Methods',
         'Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual).',
         NULL,
         'PositionChangeMatchMethod',
         'vwPositionChangeMatchMethods',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Position Change Match Methods to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '31eef129-d563-4be6-b3b7-d60001e3e563', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Position Change Match Methods for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('31eef129-d563-4be6-b3b7-d60001e3e563' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: Person Position Change Events */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         '3f3067ae-81f8-4d1c-8eeb-e8665e156c42',
         'MJ_BizApps_Common: Person Position Change Events',
         'Person Position Change Events',
         'Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal.',
         NULL,
         'PersonPositionChangeEvent',
         'vwPersonPositionChangeEvents',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: Person Position Change Events to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '3f3067ae-81f8-4d1c-8eeb-e8665e156c42', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: Person Position Change Events for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('3f3067ae-81f8-4d1c-8eeb-e8665e156c42' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to create new entity MJ_BizApps_Common: External Identity Types */

      INSERT INTO [${mjSchema}].[Entity] (
         [ID],
         [Name],
         [DisplayName],
         [Description],
         [NameSuffix],
         [BaseTable],
         [BaseView],
         [SchemaName],
         [IncludeInAPI],
         [AllowUserSearchAPI],
         [AllowCaching],
         [TrackRecordChanges],
         [AuditRecordAccess],
         [AuditViewRuns],
         [AllowAllRowsAPI],
         [AllowCreateAPI],
         [AllowUpdateAPI],
         [AllowDeleteAPI],
         [UserViewMaxRows]
         , [__mj_CreatedAt]
         , [__mj_UpdatedAt]
      )
      VALUES (
         '6d5fa2eb-f06e-4117-aa0a-1705fb34d316',
         'MJ_BizApps_Common: External Identity Types',
         'External Identity Types',
         'Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems.',
         NULL,
         'ExternalIdentityType',
         'vwExternalIdentityTypes',
         '${flyway:defaultSchema}',
         1,
         1,
         0,
         1,
         0,
         0,
         0,
         1,
         1,
         1,
         1000
         , GETUTCDATE()
         , GETUTCDATE()
      );

/* SQL generated to add entity MJ_BizApps_Common: External Identity Types to application ID: 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' */
INSERT INTO [${mjSchema}].[ApplicationEntity]
                                    ([ApplicationID], [EntityID], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt]) VALUES
                                    ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '6d5fa2eb-f06e-4117-aa0a-1705fb34d316', (SELECT COALESCE(MAX([Sequence]),0)+1 FROM [${mjSchema}].[ApplicationEntity] WHERE [ApplicationID] = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), GETUTCDATE(), GETUTCDATE());

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role UI */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier), CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 0, 0, 0, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier) AND [RoleID] = CAST('E0AFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role Developer */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier), CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier) AND [RoleID] = CAST('DEAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL generated to add new permission for entity MJ_BizApps_Common: External Identity Types for role Integration */
INSERT INTO [${mjSchema}].[EntityPermission]
                ([EntityID], [RoleID], [Type], [CanRead], [CanCreate], [CanUpdate], [CanDelete], [__mj_CreatedAt], [__mj_UpdatedAt])
              SELECT CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier), CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier), 'Allow', 1, 1, 1, 1, GETUTCDATE(), GETUTCDATE()
              WHERE NOT EXISTS (
                SELECT 1 FROM [${mjSchema}].[EntityPermission]
                WHERE [EntityID] = CAST('6d5fa2eb-f06e-4117-aa0a-1705fb34d316' AS uniqueidentifier) AND [RoleID] = CAST('DFAFCCEC-6A37-EF11-86D4-000D3A4E707E' AS uniqueidentifier) AND [Type] = 'Allow'
              );

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
UPDATE [${flyway:defaultSchema}].[ExternalIdentityType] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ADD CONSTRAINT [DF___mj_BizAppsCommon_ExternalIdentityType___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
UPDATE [${flyway:defaultSchema}].[ExternalIdentityType] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentityType */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentityType] ADD CONSTRAINT [DF___mj_BizAppsCommon_ExternalIdentityType___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
UPDATE [${flyway:defaultSchema}].[PositionChangeEventType] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ADD CONSTRAINT [DF___mj_BizAppsCommon_PositionChangeEventType___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
UPDATE [${flyway:defaultSchema}].[PositionChangeEventType] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeEventType */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeEventType] ADD CONSTRAINT [DF___mj_BizAppsCommon_PositionChangeEventType___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
UPDATE [${flyway:defaultSchema}].[OrganizationJobPosting] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobPosting___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
UPDATE [${flyway:defaultSchema}].[OrganizationJobPosting] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobPosting */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobPosting] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobPosting___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
UPDATE [${flyway:defaultSchema}].[ExternalIdentity] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ADD CONSTRAINT [DF___mj_BizAppsCommon_ExternalIdentity___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
UPDATE [${flyway:defaultSchema}].[ExternalIdentity] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.ExternalIdentity */
ALTER TABLE [${flyway:defaultSchema}].[ExternalIdentity] ADD CONSTRAINT [DF___mj_BizAppsCommon_ExternalIdentity___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
UPDATE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobCrawlRun___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
UPDATE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobCrawlRun */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobCrawlRun___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
UPDATE [${flyway:defaultSchema}].[PositionChangeMatchMethod] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ADD CONSTRAINT [DF___mj_BizAppsCommon_PositionChangeMatchMethod___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
UPDATE [${flyway:defaultSchema}].[PositionChangeMatchMethod] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PositionChangeMatchMethod */
ALTER TABLE [${flyway:defaultSchema}].[PositionChangeMatchMethod] ADD CONSTRAINT [DF___mj_BizAppsCommon_PositionChangeMatchMethod___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
UPDATE [${flyway:defaultSchema}].[OrganizationJobsPage] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobsPage___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
UPDATE [${flyway:defaultSchema}].[OrganizationJobsPage] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.OrganizationJobsPage */
ALTER TABLE [${flyway:defaultSchema}].[OrganizationJobsPage] ADD CONSTRAINT [DF___mj_BizAppsCommon_OrganizationJobsPage___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ADD [__mj_CreatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
UPDATE [${flyway:defaultSchema}].[PersonPositionChangeEvent] SET [__mj_CreatedAt] = GETUTCDATE() WHERE [__mj_CreatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ALTER COLUMN [__mj_CreatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_CreatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ADD CONSTRAINT [DF___mj_BizAppsCommon_PersonPositionChangeEvent___mj_CreatedAt] DEFAULT GETUTCDATE() FOR [__mj_CreatedAt];
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ADD [__mj_UpdatedAt] DATETIMEOFFSET NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
UPDATE [${flyway:defaultSchema}].[PersonPositionChangeEvent] SET [__mj_UpdatedAt] = GETUTCDATE() WHERE [__mj_UpdatedAt] IS NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ALTER COLUMN [__mj_UpdatedAt] DATETIMEOFFSET NOT NULL;
GO

/* SQL text to add special date field __mj_UpdatedAt to entity ${flyway:defaultSchema}.PersonPositionChangeEvent */
ALTER TABLE [${flyway:defaultSchema}].[PersonPositionChangeEvent] ADD CONSTRAINT [DF___mj_BizAppsCommon_PersonPositionChangeEvent___mj_UpdatedAt] DEFAULT GETUTCDATE() FOR [__mj_UpdatedAt];
GO

/* SQL text to insert 136 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b1eaa008-1318-46c3-8b41-ee5aacd3931e' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b1eaa008-1318-46c3-8b41-ee5aacd3931e',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'ID',
            'ID',
            'Unique identifier for the external identity provider type.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '6b4e7476-b37e-451e-b72d-f4dd5dde7c59' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'Name')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '6b4e7476-b37e-451e-b72d-f4dd5dde7c59',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'Name',
            'Name',
            'Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn).',
            'nvarchar',
            200,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            1,
            1,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '330a006d-41f9-41df-983d-0a384be103a1' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'Code')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '330a006d-41f9-41df-983d-0a384be103a1',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'Code',
            'Code',
            'Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn).',
            'nvarchar',
            100,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '0c414c5b-253a-4d91-af09-0395ae535fd1' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'Description')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '0c414c5b-253a-4d91-af09-0395ae535fd1',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'Description',
            'Description',
            'Optional description of the external identity system and how identifiers are resolved.',
            'nvarchar',
            1000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b2595643-125b-418c-9de4-3b6a2e2dd4ac' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'DriverClass')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b2595643-125b-418c-9de4-3b6a2e2dd4ac',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'DriverClass',
            'Driver Class',
            'Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver).',
            'nvarchar',
            400,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'cf10c743-f724-4031-9d59-78083d695644' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'BaseURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'cf10c743-f724-4031-9d59-78083d695644',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'BaseURL',
            'Base URL',
            'Base web URL for constructing external profile links when ExternalURL is not explicitly populated.',
            'nvarchar',
            1000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b7256861-971c-4fa0-b978-821be9419f33' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'IconClass')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b7256861-971c-4fa0-b978-821be9419f33',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'IconClass',
            'Icon Class',
            'Font Awesome icon class displayed alongside identities of this provider type.',
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '06193c1a-eab6-4da3-97e7-c8d8c5cbaaa1' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = 'IsActive')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '06193c1a-eab6-4da3-97e7-c8d8c5cbaaa1',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            'IsActive',
            'Is Active',
            'Indicates whether this external identity provider type is currently active for matching and enrichment.',
            'bit',
            1,
            1,
            0,
            0,
            '(1)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'd09f23cd-0826-4655-bfbf-c39a86a36773' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'd09f23cd-0826-4655-bfbf-c39a86a36773',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b82c724e-aca4-4be1-9391-76a0e9d56cb2' OR (EntityID = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b82c724e-aca4-4be1-9391-76a0e9d56cb2',
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', -- Entity: MJ_BizApps_Common: External Identity Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c13c7947-6d2a-49c8-bee9-64623f4d8efd' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c13c7947-6d2a-49c8-bee9-64623f4d8efd',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'ID',
            'ID',
            'Unique identifier for the position change event type.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f0330bb1-cf07-404c-85e9-66655ff0fe71' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'Name')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f0330bb1-cf07-404c-85e9-66655ff0fe71',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'Name',
            'Name',
            'Human-readable display name for the position change event type.',
            'nvarchar',
            200,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            1,
            1,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '05b057a4-166c-46ac-a07f-bd80eb757370' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'Code')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '05b057a4-166c-46ac-a07f-bd80eb757370',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'Code',
            'Code',
            'Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive).',
            'nvarchar',
            100,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '09e7f4da-cc50-478e-9c5b-034c48460b3e' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'Description')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '09e7f4da-cc50-478e-9c5b-034c48460b3e',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'Description',
            'Description',
            'Optional description of when this position change event type is emitted.',
            'nvarchar',
            1000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '17d325f8-1fb0-44e0-a608-c78571edd62b' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'IconClass')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '17d325f8-1fb0-44e0-a608-c78571edd62b',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'IconClass',
            'Icon Class',
            'Font Awesome icon class displayed alongside events of this type.',
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e243e81e-a0ad-4311-bc07-8bc19ba5b1d9' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'DefaultPriority')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e243e81e-a0ad-4311-bc07-8bc19ba5b1d9',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'DefaultPriority',
            'Default Priority',
            'Default alert priority for events of this type: Critical, High, Medium, or Low.',
            'nvarchar',
            40,
            0,
            0,
            0,
            'Medium',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'dfa2a018-9066-4f07-af79-297523836245' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = 'IsActive')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'dfa2a018-9066-4f07-af79-297523836245',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            'IsActive',
            'Is Active',
            'Indicates whether this event type is active.',
            'bit',
            1,
            1,
            0,
            0,
            '(1)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '72129721-4bab-46bd-9461-ee2743add77e' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '72129721-4bab-46bd-9461-ee2743add77e',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'edbf3b14-97bf-42ad-93c4-716e19c3c092' OR (EntityID = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'edbf3b14-97bf-42ad-93c4-716e19c3c092',
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', -- Entity: MJ_BizApps_Common: Position Change Event Types
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '477ee5df-b262-47b3-9e74-0d693b07818f' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '477ee5df-b262-47b3-9e74-0d693b07818f',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ID',
            'ID',
            'Unique identifier for the organization job posting.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '736e1e54-c329-4385-add8-1c146d2320e5' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'OrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '736e1e54-c329-4385-add8-1c146d2320e5',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'OrganizationID',
            'Organization ID',
            'Foreign key to the hiring Organization.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'd1932d59-301b-416f-8a29-733392e80c5e' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'OrganizationJobsPageID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'd1932d59-301b-416f-8a29-733392e80c5e',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'OrganizationJobsPageID',
            'Organization Jobs Page ID',
            'Foreign key to the OrganizationJobsPage from which this posting was observed.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'A7F61B5A-D95A-46CD-A56F-E42938910805',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'dc975b0d-0068-4c5a-8b28-a841f2fb7eb8' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ExternalPostingKey')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'dc975b0d-0068-4c5a-8b28-a841f2fb7eb8',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ExternalPostingKey',
            'External Posting Key',
            'Optional ATS or site-specific posting identifier used for stable deduplication.',
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '0c37cc92-907c-447c-b8ba-a5b2bd34b8e2' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'CanonicalURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '0c37cc92-907c-447c-b8ba-a5b2bd34b8e2',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'CanonicalURL',
            'Canonical URL',
            'Canonical URL of the job posting.',
            'nvarchar',
            2000,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '48d080a1-609d-40ba-90fc-9464a5d0af28' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'Title')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '48d080a1-609d-40ba-90fc-9464a5d0af28',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'Title',
            'Title',
            'Raw job title as extracted from the careers page or ATS.',
            'nvarchar',
            600,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'a0fec178-695e-426e-9106-367581efd117' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'NormalizedTitle')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'a0fec178-695e-426e-9106-367581efd117',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'NormalizedTitle',
            'Normalized Title',
            'Normalized lowercase/trimmed job title used for matching and repost fingerprinting.',
            'nvarchar',
            600,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8f78a767-723c-4c7a-8bb2-cfe06415a003' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'Department')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8f78a767-723c-4c7a-8bb2-cfe06415a003',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'Department',
            'Department',
            'Optional department or team label extracted from the posting.',
            'nvarchar',
            300,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '9295048e-a131-4e3d-a5f3-5de19b8836ea' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'JobFunctionID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '9295048e-a131-4e3d-a5f3-5de19b8836ea',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'JobFunctionID',
            'Job Function ID',
            'Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'B453313C-D2FE-4BB9-9E6F-1D048495299D',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '04be38a3-6ab7-4fcd-942b-1be8db00dbcc' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SeniorityLevelID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '04be38a3-6ab7-4fcd-942b-1be8db00dbcc',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SeniorityLevelID',
            'Seniority Level ID',
            'Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'ADCD72CB-B817-4FBC-97A4-80EE770376D1',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'cc5e2124-5d84-4ee9-834b-9f9711188017' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'IsExecutiveRole')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'cc5e2124-5d84-4ee9-834b-9f9711188017',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'IsExecutiveRole',
            'Is Executive Role',
            'True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level).',
            'bit',
            1,
            1,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '863b4396-776c-4f23-9fa2-f3ecc9cc1fca' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'IsTopExecutiveRole')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '863b4396-776c-4f23-9fa2-f3ecc9cc1fca',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'IsTopExecutiveRole',
            'Is Top Executive Role',
            'True strictly when the posting is for the organization''s top staff executive role (e.g., CEO, Executive Director, President & CEO).',
            'bit',
            1,
            1,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'bb1e73ce-7a02-4f27-8a6b-a1f037b504e7' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'LocationText')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'bb1e73ce-7a02-4f27-8a6b-a1f037b504e7',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'LocationText',
            'Location Text',
            'Location text extracted from the posting.',
            'nvarchar',
            500,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '97ea1988-baaf-437a-bd1f-005e371203c2' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'WorkMode')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '97ea1988-baaf-437a-bd1f-005e371203c2',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'WorkMode',
            'Work Mode',
            'Work location mode: OnSite, Hybrid, Remote, or Unknown.',
            'nvarchar',
            40,
            0,
            0,
            0,
            'Unknown',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '052b3f9e-1714-47b6-b45d-ec869b3a8d37' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'EmploymentType')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '052b3f9e-1714-47b6-b45d-ec869b3a8d37',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'EmploymentType',
            'Employment Type',
            'Optional employment type label (e.g., Full-Time, Part-Time, Contract).',
            'nvarchar',
            60,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '67cb53b8-4bda-4643-b79f-9787491cf6a6' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SalaryMin')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '67cb53b8-4bda-4643-b79f-9787491cf6a6',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SalaryMin',
            'Salary Min',
            'Optional minimum stated compensation amount.',
            'decimal',
            9,
            14,
            2,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'df6fbb7e-3c87-4315-9a0a-c7055b5e61e8' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SalaryMax')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'df6fbb7e-3c87-4315-9a0a-c7055b5e61e8',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SalaryMax',
            'Salary Max',
            'Optional maximum stated compensation amount.',
            'decimal',
            9,
            14,
            2,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'a411a974-1992-48f8-a6bd-1a21b3f15b9a' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SalaryCurrency')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'a411a974-1992-48f8-a6bd-1a21b3f15b9a',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SalaryCurrency',
            'Salary Currency',
            'Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD).',
            'nvarchar',
            20,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c6af6c81-4d1c-4d40-ad32-78219a141b25' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'DescriptionExcerpt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c6af6c81-4d1c-4d40-ad32-78219a141b25',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'DescriptionExcerpt',
            'Description Excerpt',
            'Short sanitized excerpt of the job posting description (up to 2000 characters).',
            'nvarchar',
            4000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3ffd80e6-45d0-428c-8828-bd0b287e80ea' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ContentHash')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3ffd80e6-45d0-428c-8828-bd0b287e80ea',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ContentHash',
            'Content Hash',
            '64-character SHA-256 hex hash of the normalized posting content for change detection.',
            'char',
            64,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '827332b1-4f9c-4a78-9a48-46934259ac9c' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SignalFingerprint')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '827332b1-4f9c-4a78-9a48-46934259ac9c',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SignalFingerprint',
            'Signal Fingerprint',
            '64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking.',
            'char',
            64,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f71156b9-7863-4858-8cbd-6211ec2ff592' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'Status')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f71156b9-7863-4858-8cbd-6211ec2ff592',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'Status',
            'Status',
            'Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Open',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f128763b-5233-4bc9-88ac-eca974330739' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'FirstSeenAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f128763b-5233-4bc9-88ac-eca974330739',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'FirstSeenAt',
            'First Seen At',
            'UTC timestamp when this posting was first observed.',
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '83f18a5e-074e-4400-ba02-b9d5f6bcac0f' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'LastSeenAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '83f18a5e-074e-4400-ba02-b9d5f6bcac0f',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'LastSeenAt',
            'Last Seen At',
            'UTC timestamp when this posting was most recently observed.',
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'eef29c92-03d5-4f6c-9376-73001bbfc7d9' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ClosedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'eef29c92-03d5-4f6c-9376-73001bbfc7d9',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ClosedAt',
            'Closed At',
            'UTC timestamp when this posting was closed (required when Status = Closed).',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c17da461-a97a-4691-a5c8-72d059a141f3' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'CloseReason')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c17da461-a97a-4691-a5c8-72d059a141f3',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'CloseReason',
            'Close Reason',
            'Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected.',
            'nvarchar',
            80,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e2a500d5-86ac-4792-9073-ed42e22c742c' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ConsecutiveMissCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e2a500d5-86ac-4792-9073-ed42e22c742c',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ConsecutiveMissCount',
            'Consecutive Miss Count',
            'Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2).',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '23eca1d9-5699-4ced-a631-e6382d57391f' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'RepostOfJobPostingID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '23eca1d9-5699-4ced-a631-e6382d57391f',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'RepostOfJobPostingID',
            'Repost Of Job Posting ID',
            'Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'E79DE5F8-655A-4677-8AE9-457EA641C54F',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '705b12b9-3d5d-427c-bfdd-01ec986dd7cd' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'RepostCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '705b12b9-3d5d-427c-bfdd-01ec986dd7cd',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'RepostCount',
            'Repost Count',
            'Cumulative count of repost generations linked to this role.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c5702dd9-a3d3-4889-a916-ce44e64a5a6d' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'IsMemberJobBoardSuspect')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c5702dd9-a3d3-4889-a916-ce44e64a5a6d',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'IsMemberJobBoardSuspect',
            'Is Member Job Board Suspect',
            'True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer.',
            'bit',
            1,
            1,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '98c509e2-0592-4694-93e8-785d747923b4' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'MemberJobBoardConfidence')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '98c509e2-0592-4694-93e8-785d747923b4',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'MemberJobBoardConfidence',
            'Member Job Board Confidence',
            'Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization''s own careers page.',
            'decimal',
            5,
            5,
            4,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '218ddc2e-0690-421c-9fef-372b24f11319' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'EmployerNameExtracted')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '218ddc2e-0690-421c-9fef-372b24f11319',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'EmployerNameExtracted',
            'Employer Name Extracted',
            'Employer name extracted from the posting content for cross-checking against the target Organization.',
            'nvarchar',
            500,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '29500460-01fb-4fc0-8593-7472c2701e7d' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'ClassificationNotes')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '29500460-01fb-4fc0-8593-7472c2701e7d',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'ClassificationNotes',
            'Classification Notes',
            'Brief notes describing job-title classification or member job board filtering rationale.',
            'nvarchar',
            1000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8cb05ed3-8763-4f2f-bc07-012993605628' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'RawMetadataJSON')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8cb05ed3-8763-4f2f-bc07-012993605628',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'RawMetadataJSON',
            'Raw Metadata JSON',
            'Optional JSON payload containing raw structured fields extracted from the posting.',
            'nvarchar',
            -1,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e0980f52-81d8-47c0-863b-0d95bcc0a7b8' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e0980f52-81d8-47c0-863b-0d95bcc0a7b8',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '7063edae-c2f5-4e2c-a693-d247b4c4555c' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '7063edae-c2f5-4e2c-a693-d247b4c4555c',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '334bfff2-f6ea-45f6-b090-47fb4303fee0' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '334bfff2-f6ea-45f6-b090-47fb4303fee0',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'ID',
            'ID',
            'Unique identifier for the external identity link.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '358c05c8-c3e0-42d4-966c-9747ca51bf89' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'ExternalIdentityTypeID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '358c05c8-c3e0-42d4-966c-9747ca51bf89',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'ExternalIdentityTypeID',
            'External Identity Type ID',
            'Foreign key to ExternalIdentityType identifying the external provider system.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            '6D5FA2EB-F06E-4117-AA0A-1705FB34D316',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '57c69789-38ce-4985-be0a-6c67b45e1c85' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'PersonID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '57c69789-38ce-4985-be0a-6c67b45e1c85',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'PersonID',
            'Person ID',
            'Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID).',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '214f3f69-2cb6-4abc-9344-f0d94820243e' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'OrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '214f3f69-2cb6-4abc-9344-f0d94820243e',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'OrganizationID',
            'Organization ID',
            'Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID).',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '81c5504d-d6d5-4218-99e1-d1567547b240' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'ExternalID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '81c5504d-d6d5-4218-99e1-d1567547b240',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'ExternalID',
            'External ID',
            'Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug).',
            'nvarchar',
            510,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c8f207ab-1b97-4e87-82cb-b76098f8ac56' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'ExternalURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c8f207ab-1b97-4e87-82cb-b76098f8ac56',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'ExternalURL',
            'External URL',
            'Optional direct web URL to the profile or record in the external provider system.',
            'nvarchar',
            2000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '75dd007e-fefe-4344-8d24-9f7d23aedf56' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'MatchStatus')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '75dd007e-fefe-4344-8d24-9f7d23aedf56',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'MatchStatus',
            'Match Status',
            'Resolution status of this external identity link: Matched, NeedsReview, or Rejected.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Matched',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '5db0a5f3-51ff-4286-8d9f-982b2d01dec2' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'MatchConfidence')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '5db0a5f3-51ff-4286-8d9f-982b2d01dec2',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'MatchConfidence',
            'Match Confidence',
            'Optional match confidence score on a 0.0000 to 1.0000 scale.',
            'decimal',
            5,
            5,
            4,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '7a9b2927-bdc8-4bb9-8241-e3a2b8830e94' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'LastEnrichedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '7a9b2927-bdc8-4bb9-8241-e3a2b8830e94',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'LastEnrichedAt',
            'Last Enriched At',
            'UTC timestamp when this external identity was last refreshed or enriched from the provider.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '800e5313-dc7e-4b80-b460-4b916eb55ea6' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'RawMetadataJSON')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '800e5313-dc7e-4b80-b460-4b916eb55ea6',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'RawMetadataJSON',
            'Raw Metadata JSON',
            'Optional JSON payload storing provider-specific metadata or enrichment attributes.',
            'nvarchar',
            -1,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '475ae054-7d59-4ae6-adb8-f1369a2c8f6e' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '475ae054-7d59-4ae6-adb8-f1369a2c8f6e',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c1005223-7b38-4b7f-9863-15dd59d10efc' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c1005223-7b38-4b7f-9863-15dd59d10efc',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '2ed3fc37-eee7-4f2f-84ed-3ca3a7666209' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '2ed3fc37-eee7-4f2f-84ed-3ca3a7666209',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'ID',
            'ID',
            'Unique identifier for the job crawl run.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'cc99d493-5308-4d79-acf1-eba4c0d57c77' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'BatchID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'cc99d493-5308-4d79-acf1-eba4c0d57c77',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'BatchID',
            'Batch ID',
            'Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4472887b-8bc9-42ea-849c-105af98dd6f4' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'OrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '4472887b-8bc9-42ea-849c-105af98dd6f4',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'OrganizationID',
            'Organization ID',
            'Foreign key to the Organization crawled.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '33a9b9c0-9470-4085-ba52-fdf5ffd4b8e4' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'OrganizationJobsPageID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '33a9b9c0-9470-4085-ba52-fdf5ffd4b8e4',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'OrganizationJobsPageID',
            'Organization Jobs Page ID',
            'Foreign key to the OrganizationJobsPage crawled.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'A7F61B5A-D95A-46CD-A56F-E42938910805',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '0169849a-4cb7-4bc0-a4bf-b81e5e88f39b' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'StartedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '0169849a-4cb7-4bc0-a4bf-b81e5e88f39b',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'StartedAt',
            'Started At',
            'UTC timestamp when the crawl run started.',
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3a9f5dc8-675f-4b8f-83b8-91346b18ec89' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'CompletedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3a9f5dc8-675f-4b8f-83b8-91346b18ec89',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'CompletedAt',
            'Completed At',
            'UTC timestamp when the crawl run finished.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f7196f94-5bce-4bab-b57f-c699cd865b4b' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'Status')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f7196f94-5bce-4bab-b57f-c699cd865b4b',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'Status',
            'Status',
            'Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Running',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '325c34c1-17c6-4c06-b3f5-0cca5c5ffb8c' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'PagesFetched')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '325c34c1-17c6-4c06-b3f5-0cca5c5ffb8c',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'PagesFetched',
            'Pages Fetched',
            'Total HTTP pages fetched during this crawl run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '21143bd7-84a1-49fb-a5e1-f84596dc9d67' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'RobotsBlockedCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '21143bd7-84a1-49fb-a5e1-f84596dc9d67',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'RobotsBlockedCount',
            'Robots Blocked Count',
            'Number of URLs skipped due to RFC 9309 robots.txt disallow rules.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '7750fc94-68a2-4280-8d3b-1200e22944a5' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'ExternalHopsUsed')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '7750fc94-68a2-4280-8d3b-1200e22944a5',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'ExternalHopsUsed',
            'External Hops Used',
            'Number of off-site single-organization ATS hops followed during this crawl run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'ab0571d8-de45-46ae-b881-936adc935601' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'PostingsObserved')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'ab0571d8-de45-46ae-b881-936adc935601',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'PostingsObserved',
            'Postings Observed',
            'Total valid postings observed on the page during this run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'dedf521a-61fc-4480-901b-261e9bd83162' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'PostingsOpened')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'dedf521a-61fc-4480-901b-261e9bd83162',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'PostingsOpened',
            'Postings Opened',
            'Number of newly opened postings created during this run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '156fb326-a697-4363-bf02-a27e80060aa0' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'PostingsReposted')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '156fb326-a697-4363-bf02-a27e80060aa0',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'PostingsReposted',
            'Postings Reposted',
            'Number of newly observed postings linked as 180-day reposts during this run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'bc2ec82c-2587-4020-aa9f-70fbebbc2928' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'PostingsClosed')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'bc2ec82c-2587-4020-aa9f-70fbebbc2928',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'PostingsClosed',
            'Postings Closed',
            'Number of previously open postings closed during this run.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b1e45a64-8376-4ca2-8920-a1f21d1be53c' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'MemberBoardFilteredCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b1e45a64-8376-4ca2-8920-a1f21d1be53c',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'MemberBoardFilteredCount',
            'Member Board Filtered Count',
            'Number of candidate postings rejected or filtered by the 3-layer member job board filter.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4b957c6f-16c7-45f6-b35e-a3de493f5f35' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'EligibleForMissIncrement')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '4b957c6f-16c7-45f6-b35e-a3de493f5f35',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'EligibleForMissIncrement',
            'Eligible For Miss Increment',
            'True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings.',
            'bit',
            1,
            1,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '46f54662-4ada-433b-b58a-89036abc1eaf' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'ErrorSummary')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '46f54662-4ada-433b-b58a-89036abc1eaf',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'ErrorSummary',
            'Error Summary',
            'Optional error summary if the crawl run encountered warnings or failed.',
            'nvarchar',
            4000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '1230cfe6-6461-4f39-a859-6aeda5bba3fd' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '1230cfe6-6461-4f39-a859-6aeda5bba3fd',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '0a020114-102d-46cf-8be1-5f8404e24648' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '0a020114-102d-46cf-8be1-5f8404e24648',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3aab22e0-f955-4276-b2a2-ccf68f4b64a8' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3aab22e0-f955-4276-b2a2-ccf68f4b64a8',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            'ID',
            'ID',
            'Unique identifier for the position change match method.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'a75152b4-e537-499c-b8e8-752f61e5ae0a' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = 'Name')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'a75152b4-e537-499c-b8e8-752f61e5ae0a',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            'Name',
            'Name',
            'Human-readable name for the match method.',
            'nvarchar',
            200,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            1,
            1,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '2df7dcfc-bd59-4db4-a5ad-4e41bed6a22f' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = 'Code')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '2df7dcfc-bd59-4db4-a5ad-4e41bed6a22f',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            'Code',
            'Code',
            'Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual).',
            'nvarchar',
            100,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4d6ebea4-e75f-454d-b2ce-13a755a705b5' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = 'Description')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '4d6ebea4-e75f-454d-b2ce-13a755a705b5',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            'Description',
            'Description',
            'Optional description of how this match method resolves a person record.',
            'nvarchar',
            1000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'dfdd2998-1034-482b-9690-4e081cd5c2d9' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = 'IsActive')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'dfdd2998-1034-482b-9690-4e081cd5c2d9',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            'IsActive',
            'Is Active',
            'Indicates whether this match method is active.',
            'bit',
            1,
            1,
            0,
            0,
            '(1)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '79e0b8bf-6d93-40ea-b3c8-01434c0cf2cc' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '79e0b8bf-6d93-40ea-b3c8-01434c0cf2cc',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4cbdffaa-b079-4367-9609-5a6cd5711497' OR (EntityID = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '4cbdffaa-b079-4367-9609-5a6cd5711497',
            '31EEF129-D563-4BE6-B3B7-D60001E3E563', -- Entity: MJ_BizApps_Common: Position Change Match Methods
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '33a2c20d-7193-4a2c-b293-fd2340a12dff' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '33a2c20d-7193-4a2c-b293-fd2340a12dff',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'ID',
            'ID',
            'Unique identifier for the monitored organization jobs page.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '5c3f0b35-c082-4136-9795-fc585b9c7c18' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'OrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '5c3f0b35-c082-4136-9795-fc585b9c7c18',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'OrganizationID',
            'Organization ID',
            'Foreign key to the Organization whose careers page is being monitored.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e572a42b-036f-4d45-9233-33c15e503cbb' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'Priority')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e572a42b-036f-4d45-9233-33c15e503cbb',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'Priority',
            'Priority',
            'Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100).',
            'int',
            4,
            10,
            0,
            0,
            '(100)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c5f2d770-b7e2-4362-b9c1-f60af6a9cc1e' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'SeedURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c5f2d770-b7e2-4362-b9c1-f60af6a9cc1e',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'SeedURL',
            'Seed URL',
            'Initial seed URL configured or discovered for this organization careers page.',
            'nvarchar',
            2000,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c9c42449-807b-4498-9aef-ba8b3abb00da' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'ResolvedCareersURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c9c42449-807b-4498-9aef-ba8b3abb00da',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'ResolvedCareersURL',
            'Resolved Careers URL',
            'Final resolved careers landing URL after redirects or discovery.',
            'nvarchar',
            2000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e321e1e6-0ad6-4a14-9871-dcd0b5dab250' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'ExternalATSURL')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e321e1e6-0ad6-4a14-9871-dcd0b5dab250',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'ExternalATSURL',
            'External ATSURL',
            'Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor.',
            'nvarchar',
            2000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'bfcb2fe3-2c2c-403d-8087-3c3785c982d5' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'ATSVendor')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'bfcb2fe3-2c2c-403d-8087-3c3785c982d5',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'ATSVendor',
            'ATS Vendor',
            'Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS).',
            'nvarchar',
            120,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '68308d78-4228-4201-a455-7a666b3c0725' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'PageClassification')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '68308d78-4228-4201-a455-7a666b3c0725',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'PageClassification',
            'Page Classification',
            'Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Unclassified',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'fdbe1491-ebc1-4391-9c11-190386dda326' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'DiscoveryMethod')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'fdbe1491-ebc1-4391-9c11-190386dda326',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'DiscoveryMethod',
            'Discovery Method',
            'How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'AutoDiscovered',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '28e0fc4b-e33f-4a79-9063-25fe50f35b5e' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'RobotsPolicyStatus')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '28e0fc4b-e33f-4a79-9063-25fe50f35b5e',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'RobotsPolicyStatus',
            'Robots Policy Status',
            'Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Unknown',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'fa9e74df-6ef4-4781-b9a1-69ec8603beb0' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'RobotsLastCheckedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'fa9e74df-6ef4-4781-b9a1-69ec8603beb0',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'RobotsLastCheckedAt',
            'Robots Last Checked At',
            'UTC timestamp when robots.txt was last evaluated for this page.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'dfb27878-2fa9-4a50-9bed-c38dc19af944' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'CrawlDelayMs')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'dfb27878-2fa9-4a50-9bed-c38dc19af944',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'CrawlDelayMs',
            'Crawl Delay Ms',
            'Optional per-page crawl delay in milliseconds derived from robots.txt or site policy.',
            'int',
            4,
            10,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4cd2bd47-8c49-4749-9d97-37247a80c90f' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'CrawlStatus')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '4cd2bd47-8c49-4749-9d97-37247a80c90f',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'CrawlStatus',
            'Crawl Status',
            'Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Pending',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '91c65a4a-363c-4556-8ae8-8cbf01213636' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'ConsecutiveFailureCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '91c65a4a-363c-4556-8ae8-8cbf01213636',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'ConsecutiveFailureCount',
            'Consecutive Failure Count',
            'Count of consecutive failed crawl attempts for backoff and alerting.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3d427fc2-7835-43eb-98c9-f8daac911630' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'LastCrawledAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3d427fc2-7835-43eb-98c9-f8daac911630',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'LastCrawledAt',
            'Last Crawled At',
            'UTC timestamp of the most recent crawl attempt regardless of outcome.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b2d50090-7464-4415-ba34-a8516bf69bb9' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'LastSuccessfulCrawlAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b2d50090-7464-4415-ba34-a8516bf69bb9',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'LastSuccessfulCrawlAt',
            'Last Successful Crawl At',
            'UTC timestamp of the most recent successful crawl run.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8b626db3-e432-4b53-b29c-7cd9f3126511' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'NextCrawlAfter')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8b626db3-e432-4b53-b29c-7cd9f3126511',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'NextCrawlAfter',
            'Next Crawl After',
            'Earliest UTC timestamp when this page is eligible for its next scheduled crawl.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '5ddce858-728b-4705-885d-fb45e994b812' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'LastError')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '5ddce858-728b-4705-885d-fb45e994b812',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'LastError',
            'Last Error',
            'Summary of the most recent error encountered while crawling this page.',
            'nvarchar',
            2000,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '7ab66698-e96a-4120-a1d4-94bb6af7f492' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'IsActive')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '7ab66698-e96a-4120-a1d4-94bb6af7f492',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'IsActive',
            'Is Active',
            'Indicates whether this organization jobs page is active for monitoring.',
            'bit',
            1,
            1,
            0,
            0,
            '(1)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '65c7cff0-a83a-4aa1-96f5-ed300116de75' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'Notes')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '65c7cff0-a83a-4aa1-96f5-ed300116de75',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'Notes',
            'Notes',
            'Optional administrative or classification notes about this careers page.',
            'nvarchar',
            -1,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '46098e78-0118-43ce-80fa-d1fc9369dc6f' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '46098e78-0118-43ce-80fa-d1fc9369dc6f',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8ebdd766-1de3-4170-8e6f-3b555cbc82a3' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8ebdd766-1de3-4170-8e6f-3b555cbc82a3',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '5cec7493-39c0-4acc-9bb2-b7b886541292' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'ID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '5cec7493-39c0-4acc-9bb2-b7b886541292',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'ID',
            'ID',
            'Unique identifier for the person position change event.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            'newsequentialid()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            1,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'ef9019c2-89e8-4aec-afa5-812160eb3811' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'IdempotencyKey')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'ef9019c2-89e8-4aec-afa5-812160eb3811',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'IdempotencyKey',
            'Idempotency Key',
            'Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events.',
            'nvarchar',
            300,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            1,
            0,
            1,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '22cd19d2-6dd7-4f09-80fe-4fcbd6fbd2a7' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PositionChangeEventTypeID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '22cd19d2-6dd7-4f09-80fe-4fcbd6fbd2a7',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PositionChangeEventTypeID',
            'Position Change Event Type ID',
            'Foreign key to PositionChangeEventType identifying the kind of transition.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            'C0BF7E4A-6F09-48BE-B53C-25569ACF978D',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '73662da5-ea8a-4a00-b351-fe2247f4ec59' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PositionChangeMatchMethodID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '73662da5-ea8a-4a00-b351-fe2247f4ec59',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PositionChangeMatchMethodID',
            'Position Change Match Method ID',
            'Foreign key to PositionChangeMatchMethod indicating how the Person record was matched.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            '31EEF129-D563-4BE6-B3B7-D60001E3E563',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'fe7be02a-e984-4219-8d46-a4e04d5145dc' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'ExternalIdentityID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'fe7be02a-e984-4219-8d46-a4e04d5145dc',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'ExternalIdentityID',
            'External Identity ID',
            'Optional foreign key to ExternalIdentity when the person was matched through an external identity link.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'D01125CE-0CD2-46EC-BB47-47190C32D31C',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'd4d4d7d9-883a-451b-bfaf-58f59bac409c' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PersonID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'd4d4d7d9-883a-451b-bfaf-58f59bac409c',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PersonID',
            'Person ID',
            'Foreign key to the Person whose position changed.',
            'uniqueidentifier',
            16,
            0,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'e960aa2c-9639-4e7c-a993-3bca25b10960' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PreviousOrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'e960aa2c-9639-4e7c-a993-3bca25b10960',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PreviousOrganizationID',
            'Previous Organization ID',
            'Optional foreign key to the Person''s previous Organization.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '99142215-a964-415a-9fa1-516ed848eb36' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'NewOrganizationID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '99142215-a964-415a-9fa1-516ed848eb36',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'NewOrganizationID',
            'New Organization ID',
            'Optional foreign key to the Person''s new Organization.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f176fc85-7d8c-453f-ac17-a36d714be234' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PreviousTitle')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f176fc85-7d8c-453f-ac17-a36d714be234',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PreviousTitle',
            'Previous Title',
            'Person''s previous role title prior to this change.',
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'ea7d1e56-ea7e-415b-976f-1c885e66bbf7' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'NewTitle')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'ea7d1e56-ea7e-415b-976f-1c885e66bbf7',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'NewTitle',
            'New Title',
            'Person''s new role title after this change.',
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'b419d67d-88a6-4935-aff7-5217b7814aa5' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'IsNewTopExecutive')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'b419d67d-88a6-4935-aff7-5217b7814aa5',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'IsNewTopExecutive',
            'Is New Top Executive',
            'True when the new position represents the destination organization''s top staff executive role.',
            'bit',
            1,
            1,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c284dfcd-bd1c-49a3-870c-38d47033b29d' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'EffectiveDate')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c284dfcd-bd1c-49a3-870c-38d47033b29d',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'EffectiveDate',
            'Effective Date',
            'Effective date of the position or employer change.',
            'date',
            3,
            10,
            0,
            0,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '205ebae0-523a-46ab-82cd-f94cf888f6c6' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'MaxMeaningfulnessScore')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '205ebae0-523a-46ab-82cd-f94cf888f6c6',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'MaxMeaningfulnessScore',
            'Max Meaningfulness Score',
            'Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window.',
            'decimal',
            5,
            3,
            2,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'ddeb770d-b471-41cf-8f5d-bd00ddd68571' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'MeaningfulActivityCount')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'ddeb770d-b471-41cf-8f5d-bd00ddd68571',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'MeaningfulActivityCount',
            'Meaningful Activity Count',
            'Count of activities meeting the meaningfulness threshold within the warmth lookback window.',
            'int',
            4,
            10,
            0,
            0,
            '(0)',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '12daa356-e9e6-454a-a7be-eb55ab3c5146' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'Priority')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '12daa356-e9e6-454a-a7be-eb55ab3c5146',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'Priority',
            'Priority',
            'Evaluated alert priority: Critical, High, Medium, or Low.',
            'nvarchar',
            40,
            0,
            0,
            0,
            'Medium',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'ce691d69-b970-4ef5-bfc0-dd6c61304144' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'AlertStatus')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'ce691d69-b970-4ef5-bfc0-dd6c61304144',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'AlertStatus',
            'Alert Status',
            'Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned.',
            'nvarchar',
            60,
            0,
            0,
            0,
            'Pending',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3e47cbc7-e8fd-4aea-a923-a053339d809e' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'TaskID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3e47cbc7-e8fd-4aea-a923-a053339d809e',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'TaskID',
            'Task ID',
            'Optional soft reference UUID to a downstream Task created for this position change alert.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f5dedc4a-8130-4342-a3a2-1bd7879ed4ab' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'StandingOrderSignalID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f5dedc4a-8130-4342-a3a2-1bd7879ed4ab',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'StandingOrderSignalID',
            'Standing Order Signal ID',
            'Optional correlation identifier for downstream standing-order or workflow signal dispatch.',
            'nvarchar',
            300,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '02b3ed3e-7294-4fb1-8e8b-6096406d3a99' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'DetectedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '02b3ed3e-7294-4fb1-8e8b-6096406d3a99',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'DetectedAt',
            'Detected At',
            'UTC timestamp when this position change event was detected and recorded.',
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            1,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'f1427c60-782f-4d90-8b75-80eb42343a94' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = '__mj_CreatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'f1427c60-782f-4d90-8b75-80eb42343a94',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            '__mj_CreatedAt',
            'Created At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8c9da16c-3947-4689-a25e-b306ded5a529' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = '__mj_UpdatedAt')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8c9da16c-3947-4689-a25e-b306ded5a529',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            '__mj_UpdatedAt',
            'Updated At',
            NULL,
            'datetimeoffset',
            10,
            34,
            7,
            0,
            'getutcdate()',
            0,
            0,
            0,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

/* SQL text to sync entity unique keys (10 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('f61861ff-53c0-43d5-8d05-b88b9f1459e4', '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'UQ_PositionChangeMatchMethod_Code', 'Code', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('063b8af8-e62a-4078-ab0c-c42c5b0870b8', '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'UQ_PositionChangeMatchMethod_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('8d250eaf-1596-4b4c-996e-d277ad342bd1', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'UQ_PersonPositionChangeEvent_IdempotencyKey', 'IdempotencyKey', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('af2d1978-9ded-4c21-af33-eb26029d352f', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'UQ_ExternalIdentityType_Code', 'Code', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('a231d45a-603e-4b72-87f7-2d2041ba57e0', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'UQ_ExternalIdentityType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('0b93f82b-e04a-4e5a-8a32-26ed17dae6af', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'UQ_OrganizationJobsPage_Org_SeedURL', 'OrganizationID,SeedURL', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('5375c9d4-de8e-4dda-a54e-19eddb612a91', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'UQ_PositionChangeEventType_Code', 'Code', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('96889213-dc3f-41a0-a4c2-c1f491a3053d', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'UQ_PositionChangeEventType_Name', 'Name', NULL);
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('c46c7aa3-5aba-4e8f-a123-a1d250b81cf1', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'UQ_ExternalIdentity_Matched_Organization', 'ExternalIdentityTypeID,ExternalID', '([OrganizationID] IS NOT NULL AND [MatchStatus]=N''Matched'')');
INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition]) VALUES ('172e779f-a420-4359-8c40-02d61059edfb', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'UQ_ExternalIdentity_Matched_Person', 'ExternalIdentityTypeID,ExternalID', '([PersonID] IS NOT NULL AND [MatchStatus]=N''Matched'')');

/* SQL text to sync entity indexes (20 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5c0a2e1c-6990-496c-85ce-e9ab59c3397c', '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'PK_PositionChangeMatchMethod', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND existing.[Name] = 'PK_PositionChangeMatchMethod');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'bb460860-5ea8-414b-b2ff-63073d8553d6', ei.[ID], '3AAB22E0-F955-4276-B2A2-CCF68F4B64A8', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND ei.[Name] = 'PK_PositionChangeMatchMethod' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '506ad5bb-6c48-438f-8270-758da8f23dbc', '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'UQ_PositionChangeMatchMethod_Code', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND existing.[Name] = 'UQ_PositionChangeMatchMethod_Code');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '223358fb-f9e8-4122-a831-28fb9fdd2f9b', ei.[ID], '2DF7DCFC-BD59-4DB4-A5AD-4E41BED6A22F', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND ei.[Name] = 'UQ_PositionChangeMatchMethod_Code' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '6a008a1d-ceef-4720-89e6-75d240580469', '31EEF129-D563-4BE6-B3B7-D60001E3E563', 'UQ_PositionChangeMatchMethod_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND existing.[Name] = 'UQ_PositionChangeMatchMethod_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8684f9d2-6766-4a70-8d4a-e6ed06efdd35', ei.[ID], 'A75152B4-E537-499C-B8E8-752F61E5AE0A', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND ei.[Name] = 'UQ_PositionChangeMatchMethod_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '44c94c4c-ff40-475a-8e6c-f29b09fd4f4e', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PK_PersonPositionChangeEvent', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'PK_PersonPositionChangeEvent');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3c288d78-e364-4483-a951-3d071df162bd', ei.[ID], '5CEC7493-39C0-4ACC-9BB2-B7B886541292', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'PK_PersonPositionChangeEvent' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '1a852962-bbc7-4a05-91d7-6e8404d7ed56', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'UQ_PersonPositionChangeEvent_IdempotencyKey', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'UQ_PersonPositionChangeEvent_IdempotencyKey');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0dd92103-c5ed-43ab-98c1-5d5d9a26d910', ei.[ID], 'EF9019C2-89E8-4AEC-AFA5-812160EB3811', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'UQ_PersonPositionChangeEvent_IdempotencyKey' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '7c83216c-ef6f-43e6-84e6-f91240f96b9b', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'PK_ExternalIdentityType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND existing.[Name] = 'PK_ExternalIdentityType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c506cd2d-7004-480b-b877-537584913d05', ei.[ID], 'B1EAA008-1318-46C3-8B41-EE5AACD3931E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND ei.[Name] = 'PK_ExternalIdentityType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd822afde-6db0-4887-9950-239168a765ad', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'UQ_ExternalIdentityType_Code', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND existing.[Name] = 'UQ_ExternalIdentityType_Code');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4002f4ab-ae70-42f9-ace3-00f84b8dc467', ei.[ID], '330A006D-41F9-41DF-983D-0A384BE103A1', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND ei.[Name] = 'UQ_ExternalIdentityType_Code' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '52a48f9c-61a0-4018-ad16-ca0140bd91ff', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'UQ_ExternalIdentityType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND existing.[Name] = 'UQ_ExternalIdentityType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '3b56639d-f421-4a25-9a5c-1d3da6bcbfea', ei.[ID], '6B4E7476-B37E-451E-B72D-F4DD5DDE7C59', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND ei.[Name] = 'UQ_ExternalIdentityType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c46a43a1-5e37-4e90-b8ad-89349dc9d0f0', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'PK_OrganizationJobsPage', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND existing.[Name] = 'PK_OrganizationJobsPage');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a5df008f-c981-458b-9512-a177ed83861b', ei.[ID], '33A2C20D-7193-4A2C-B293-FD2340A12DFF', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND ei.[Name] = 'PK_OrganizationJobsPage' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c7c231c7-2536-448e-bb73-8d481183ae62', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'UQ_OrganizationJobsPage_Org_SeedURL', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND existing.[Name] = 'UQ_OrganizationJobsPage_Org_SeedURL');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1e6af4a4-b6f9-45fe-a575-d7c43b40f16f', ei.[ID], '5C3F0B35-C082-4136-9795-FC585B9C7C18', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND ei.[Name] = 'UQ_OrganizationJobsPage_Org_SeedURL' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '0ec7ff39-7d1d-4f13-8f61-dfc8abe92e50', ei.[ID], 'C5F2D770-B7E2-4362-B9C1-F60AF6A9CC1E', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND ei.[Name] = 'UQ_OrganizationJobsPage_Org_SeedURL' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '141308b1-9551-4af5-914b-9959c403fdfd', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'PK_OrganizationJobCrawlRun', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND existing.[Name] = 'PK_OrganizationJobCrawlRun');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5a3a4645-4022-45e6-8ae9-7b4510250e2d', ei.[ID], '2ED3FC37-EEE7-4F2F-84ED-3CA3A7666209', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND ei.[Name] = 'PK_OrganizationJobCrawlRun' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '5dc4827c-a233-45dd-81ed-f71a98a67fb3', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'PK_PositionChangeEventType', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND existing.[Name] = 'PK_PositionChangeEventType');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'd9cb06c1-700e-4661-b2b1-4460ddd300b4', ei.[ID], 'C13C7947-6D2A-49C8-BEE9-64623F4D8EFD', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND ei.[Name] = 'PK_PositionChangeEventType' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '629765ac-2f9c-4bac-8826-1260fe6606be', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'UQ_PositionChangeEventType_Code', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND existing.[Name] = 'UQ_PositionChangeEventType_Code');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4ba69bf0-057e-4ebd-b07f-eb90bdb466b3', ei.[ID], '05B057A4-166C-46AC-A07F-BD80EB757370', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND ei.[Name] = 'UQ_PositionChangeEventType_Code' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a1447ce7-dc9c-4a42-ace7-ab99c2de98d8', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', 'UQ_PositionChangeEventType_Name', 'BTree', 'NONCLUSTERED', 1, 0, 0, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND existing.[Name] = 'UQ_PositionChangeEventType_Name');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b246d03d-c109-44bd-8a22-23ad8f33ed11', ei.[ID], 'F0330BB1-CF07-404C-85E9-66655FF0FE71', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND ei.[Name] = 'UQ_PositionChangeEventType_Name' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '99d2f2cc-8408-4eb8-9aec-901ab73db2ce', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'IX_ExternalIdentity_OrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([OrganizationID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'IX_ExternalIdentity_OrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2774fa57-814d-45ac-8200-0d7c38be9389', ei.[ID], '214F3F69-2CB6-4ABC-9344-F0D94820243E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '75e4ef76-b63d-4f4b-8de6-ce91a592a07e', ei.[ID], '358C05C8-C3E0-42D4-966C-9747CA51BF89', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '27ee753b-f43b-46d8-a317-fdd94f6674b2', ei.[ID], '75DD007E-FEFE-4344-8D24-9F7D23AEDF56', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b855707e-3c2b-49b5-8c7e-59813910ad7f', ei.[ID], '81C5504D-D6D5-4218-99E1-D1567547B240', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2cd9f0e0-8fbe-4591-90d8-0b0c55f53c8a', ei.[ID], '7A9B2927-BDC8-4BB9-8241-E3A2B8830E94', NULL, 5, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 5);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'ac6f4304-e77a-416e-be9f-9dfdba8d0919', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'IX_ExternalIdentity_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, '([PersonID] IS NOT NULL)', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'IX_ExternalIdentity_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6481031e-a6dc-43ad-b664-83a87dde64f5', ei.[ID], '57C69789-38CE-4985-BE0A-6C67B45E1C85', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a37fb70e-1b57-4851-912f-48ff1997a64a', ei.[ID], '358C05C8-C3E0-42D4-966C-9747CA51BF89', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b33c0e3b-e012-4f4c-ac34-9b28361c856f', ei.[ID], '75DD007E-FEFE-4344-8D24-9F7D23AEDF56', NULL, 3, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 3);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '40ae40d6-d1fe-426f-9e4d-c7cb635526b0', ei.[ID], '81C5504D-D6D5-4218-99E1-D1567547B240', NULL, 4, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 4);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '6e9a2086-ff80-47b9-a2e1-d44e7e69ec13', ei.[ID], '7A9B2927-BDC8-4BB9-8241-E3A2B8830E94', NULL, 5, 'Include', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IX_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 5);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'c8b1aa7e-62e8-4e75-a8f0-b986915b3059', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'PK_ExternalIdentity', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'PK_ExternalIdentity');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ee3f0e1a-da21-46bc-bb50-8b8572525685', ei.[ID], '334BFFF2-F6EA-45F6-B090-47FB4303FEE0', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'PK_ExternalIdentity' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'e7c2a088-8266-405d-ace8-e8f035effd89', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'UQ_ExternalIdentity_Matched_Organization', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([OrganizationID] IS NOT NULL AND [MatchStatus]=N''Matched'')', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'UQ_ExternalIdentity_Matched_Organization');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '86cd6048-7548-4cdf-ad3d-fbf4e2159dd3', ei.[ID], '358C05C8-C3E0-42D4-966C-9747CA51BF89', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'UQ_ExternalIdentity_Matched_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '362282f0-e42f-47c1-9b51-4c0133bd28e7', ei.[ID], '81C5504D-D6D5-4218-99E1-D1567547B240', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'UQ_ExternalIdentity_Matched_Organization' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b737930b-773f-4f9d-ae1c-8d148c0525c3', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'UQ_ExternalIdentity_Matched_Person', 'BTree', 'NONCLUSTERED', 1, 0, 0, '([PersonID] IS NOT NULL AND [MatchStatus]=N''Matched'')', 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'UQ_ExternalIdentity_Matched_Person');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'a5bb0e1c-88ce-4386-9e5f-fbfa7fd7ca74', ei.[ID], '358C05C8-C3E0-42D4-966C-9747CA51BF89', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'UQ_ExternalIdentity_Matched_Person' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c62fbc9b-3a73-497b-93d8-286585070c80', ei.[ID], '81C5504D-D6D5-4218-99E1-D1567547B240', NULL, 2, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'UQ_ExternalIdentity_Matched_Person' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'afbcf703-2552-4c82-8792-cec1580da48b', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'PK_OrganizationJobPosting', 'BTree', 'CLUSTERED', 1, 1, 1, NULL, 0, 'Database', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'PK_OrganizationJobPosting');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '06c646dc-f3d9-4256-be01-f8994a24b738', ei.[ID], '477EE5DF-B262-47B3-9E74-0D693B07818F', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'PK_OrganizationJobPosting' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);

/* SQL text to sync 3 entity field value row(s) for entity field ID 75DD007E-FEFE-4344-8D24-9F7D23AEDF56 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('2f76d5fd-36b7-4d0f-9cb5-99c7bf0467b8', '75DD007E-FEFE-4344-8D24-9F7D23AEDF56', 1, 'Matched', 'Matched', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('f5e5566c-9837-4de4-acab-dc9b059b27fa', '75DD007E-FEFE-4344-8D24-9F7D23AEDF56', 2, 'NeedsReview', 'NeedsReview', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('33c50a2c-e397-4a1a-9458-30ece767419e', '75DD007E-FEFE-4344-8D24-9F7D23AEDF56', 3, 'Rejected', 'Rejected', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 75DD007E-FEFE-4344-8D24-9F7D23AEDF56 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='75DD007E-FEFE-4344-8D24-9F7D23AEDF56';

/* SQL text to sync 6 entity field value row(s) for entity field ID 68308D78-4228-4201-A455-7A666B3C0725 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('4f676cbe-e9c4-4c20-8fa7-fe3a70f507b5', '68308D78-4228-4201-A455-7A666B3C0725', 1, 'MemberJobBoard', 'MemberJobBoard', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('2e4776f3-e09e-4411-978d-de065ade48cc', '68308D78-4228-4201-A455-7A666B3C0725', 2, 'NoCareersPage', 'NoCareersPage', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('dc8d501c-be58-4e1e-b7d7-4511bc309e3a', '68308D78-4228-4201-A455-7A666B3C0725', 3, 'NotCareers', 'NotCareers', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('45151de5-a346-4cc7-9330-aed9eddab99b', '68308D78-4228-4201-A455-7A666B3C0725', 4, 'OffSiteATS', 'OffSiteATS', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('d8caba32-b833-41e7-a7bc-6169cd63aba0', '68308D78-4228-4201-A455-7A666B3C0725', 5, 'OrgCareers', 'OrgCareers', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('a28c33de-3dc4-4806-bc6a-d687b3ba2f94', '68308D78-4228-4201-A455-7A666B3C0725', 6, 'Unclassified', 'Unclassified', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 68308D78-4228-4201-A455-7A666B3C0725 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='68308D78-4228-4201-A455-7A666B3C0725';

/* SQL text to sync 4 entity field value row(s) for entity field ID FDBE1491-EBC1-4391-9C11-190386DDA326 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('00c96bac-0ab2-4e78-975e-b7fcac02bc1d', 'FDBE1491-EBC1-4391-9C11-190386DDA326', 1, 'AutoDiscovered', 'AutoDiscovered', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('f13e08dc-063b-4e66-ae4b-a4ad5b677498', 'FDBE1491-EBC1-4391-9C11-190386DDA326', 2, 'ExternalDirectory', 'ExternalDirectory', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('8a950d01-281c-48f1-9edb-fe90340e55c1', 'FDBE1491-EBC1-4391-9C11-190386DDA326', 3, 'Manual', 'Manual', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('86de8232-95ba-4fea-b78e-9bf298cbdc12', 'FDBE1491-EBC1-4391-9C11-190386DDA326', 4, 'Sitemap', 'Sitemap', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID FDBE1491-EBC1-4391-9C11-190386DDA326 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='FDBE1491-EBC1-4391-9C11-190386DDA326';

/* SQL text to sync 5 entity field value row(s) for entity field ID 28E0FC4B-E33F-4A79-9063-25FE50F35B5E */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('51b91427-1ecf-4663-a347-f15254351264', '28E0FC4B-E33F-4A79-9063-25FE50F35B5E', 1, 'Allowed', 'Allowed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('742bdfd7-2145-44a2-82b4-c4cd07354bc0', '28E0FC4B-E33F-4A79-9063-25FE50F35B5E', 2, 'Disallowed', 'Disallowed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('3e01ca30-be2b-4e21-a08f-3473955e08fb', '28E0FC4B-E33F-4A79-9063-25FE50F35B5E', 3, 'ServerError', 'ServerError', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('255ce8f1-0297-4f1f-88dc-9d3ab13f54b1', '28E0FC4B-E33F-4A79-9063-25FE50F35B5E', 4, 'Unknown', 'Unknown', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('a1dfc7f9-4f50-4319-a67d-9de1238446db', '28E0FC4B-E33F-4A79-9063-25FE50F35B5E', 5, 'Unreachable', 'Unreachable', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 28E0FC4B-E33F-4A79-9063-25FE50F35B5E */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='28E0FC4B-E33F-4A79-9063-25FE50F35B5E';

/* SQL text to sync 6 entity field value row(s) for entity field ID 4CD2BD47-8C49-4749-9D97-37247A80C90F */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('bc1c8679-cf05-4504-b06c-bb291e341899', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 1, 'Active', 'Active', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('4690c6b8-881e-46f6-b3c8-81fc9b9de398', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 2, 'Failing', 'Failing', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('d1edaca8-68fb-4c25-b041-f2cd418f5550', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 3, 'Paused', 'Paused', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('332b766f-0604-4219-b972-007dce9d7407', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 4, 'Pending', 'Pending', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('f16d868f-f7e4-4fd0-a387-1c5be5b2663d', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 5, 'QuarantinedMemberBoard', 'QuarantinedMemberBoard', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('b43c3248-60e1-4b8b-b355-e10f1f57a6a4', '4CD2BD47-8C49-4749-9D97-37247A80C90F', 6, 'RobotsBlocked', 'RobotsBlocked', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 4CD2BD47-8C49-4749-9D97-37247A80C90F */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='4CD2BD47-8C49-4749-9D97-37247A80C90F';

/* SQL text to sync 4 entity field value row(s) for entity field ID F71156B9-7863-4858-8CBD-6211EC2FF592 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('6cb6ce61-fafd-431e-b842-fd8c01b047ab', 'F71156B9-7863-4858-8CBD-6211EC2FF592', 1, 'Archived', 'Archived', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('1f3a0532-e911-4563-9f2d-d03d83869420', 'F71156B9-7863-4858-8CBD-6211EC2FF592', 2, 'Closed', 'Closed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('d0c6bbef-4bb4-4953-acbb-fc8ee6044409', 'F71156B9-7863-4858-8CBD-6211EC2FF592', 3, 'Open', 'Open', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('e94200c0-9cd2-48b4-b6f9-04c98ecc1624', 'F71156B9-7863-4858-8CBD-6211EC2FF592', 4, 'RejectedMemberBoard', 'RejectedMemberBoard', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID F71156B9-7863-4858-8CBD-6211EC2FF592 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='F71156B9-7863-4858-8CBD-6211EC2FF592';

/* SQL text to sync 4 entity field value row(s) for entity field ID 97EA1988-BAAF-437A-BD1F-005E371203C2 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('0c7408f7-73ac-4c06-98b5-5679286fbe9e', '97EA1988-BAAF-437A-BD1F-005E371203C2', 1, 'Hybrid', 'Hybrid', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('33b87760-8857-41dd-97ad-1e9626026b1e', '97EA1988-BAAF-437A-BD1F-005E371203C2', 2, 'OnSite', 'OnSite', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('24f4c1c9-56fa-4484-a896-8528c9910f94', '97EA1988-BAAF-437A-BD1F-005E371203C2', 3, 'Remote', 'Remote', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('fcfa7868-c641-4001-92a1-6a3b9fc75318', '97EA1988-BAAF-437A-BD1F-005E371203C2', 4, 'Unknown', 'Unknown', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 97EA1988-BAAF-437A-BD1F-005E371203C2 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='97EA1988-BAAF-437A-BD1F-005E371203C2';

/* SQL text to sync 5 entity field value row(s) for entity field ID C17DA461-A97A-4691-A5C8-72D059A141F3 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('d5a0cc53-1b8f-4e33-a460-b8d4ae4277f8', 'C17DA461-A97A-4691-A5C8-72D059A141F3', 1, 'ExplicitFilledNotice', 'ExplicitFilledNotice', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('c2bdfff7-8e01-4c5b-8449-e29546ebc18d', 'C17DA461-A97A-4691-A5C8-72D059A141F3', 2, 'ManualClose', 'ManualClose', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('ff77e156-8756-4229-9b39-700ad5296f70', 'C17DA461-A97A-4691-A5C8-72D059A141F3', 3, 'MemberBoardRejected', 'MemberBoardRejected', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('03048e61-2a0b-4375-a5ff-963be37891c4', 'C17DA461-A97A-4691-A5C8-72D059A141F3', 4, 'PageRemoved', 'PageRemoved', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('d09dbd9b-535b-48aa-b4a2-508404368902', 'C17DA461-A97A-4691-A5C8-72D059A141F3', 5, 'TwoConsecutiveMisses', 'TwoConsecutiveMisses', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID C17DA461-A97A-4691-A5C8-72D059A141F3 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='C17DA461-A97A-4691-A5C8-72D059A141F3';

/* SQL text to sync 6 entity field value row(s) for entity field ID F7196F94-5BCE-4BAB-B57F-C699CD865B4B */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('999ae788-0cf1-4882-9f0f-016ede82864d', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 1, 'Completed', 'Completed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('a6e740f5-ef78-44e1-9d09-f580fe723971', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 2, 'Failed', 'Failed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('117acf12-1543-4ea0-ab2d-0ad643d14f94', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 3, 'Partial', 'Partial', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('98a8f839-5b45-4491-837b-8ff2a079be61', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 4, 'QuarantinedMemberBoard', 'QuarantinedMemberBoard', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('6329f3e7-c239-44c2-800c-dbafdf756720', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 5, 'RobotsBlocked', 'RobotsBlocked', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('4c5b2313-2767-48e0-9d77-314b486e88c3', 'F7196F94-5BCE-4BAB-B57F-C699CD865B4B', 6, 'Running', 'Running', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID F7196F94-5BCE-4BAB-B57F-C699CD865B4B */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='F7196F94-5BCE-4BAB-B57F-C699CD865B4B';

/* SQL text to sync 4 entity field value row(s) for entity field ID E243E81E-A0AD-4311-BC07-8BC19BA5B1D9 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('c79f75e7-dc0b-4811-83c4-afe252b9cef6', 'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9', 1, 'Critical', 'Critical', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('86a4238a-6961-4eba-aa63-07aa3e9ee808', 'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9', 2, 'High', 'High', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('b0f3496d-441b-4d76-ad0b-b5c7ac210264', 'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9', 3, 'Low', 'Low', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('76d8e008-ecf7-4c8e-9eb5-2cdd5da4d6f8', 'E243E81E-A0AD-4311-BC07-8BC19BA5B1D9', 4, 'Medium', 'Medium', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID E243E81E-A0AD-4311-BC07-8BC19BA5B1D9 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='E243E81E-A0AD-4311-BC07-8BC19BA5B1D9';

/* SQL text to sync 4 entity field value row(s) for entity field ID 12DAA356-E9E6-454A-A7BE-EB55AB3C5146 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('e736b920-838e-4684-ae09-2bea4d4fefaf', '12DAA356-E9E6-454A-A7BE-EB55AB3C5146', 1, 'Critical', 'Critical', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('79780b72-cebd-4690-85e9-53c411e229d4', '12DAA356-E9E6-454A-A7BE-EB55AB3C5146', 2, 'High', 'High', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('38cfeb8e-1837-4351-8e36-d71890e82d5c', '12DAA356-E9E6-454A-A7BE-EB55AB3C5146', 3, 'Low', 'Low', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('996fa27e-f9bb-424f-876d-50c5e42c75e8', '12DAA356-E9E6-454A-A7BE-EB55AB3C5146', 4, 'Medium', 'Medium', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID 12DAA356-E9E6-454A-A7BE-EB55AB3C5146 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='12DAA356-E9E6-454A-A7BE-EB55AB3C5146';

/* SQL text to sync 5 entity field value row(s) for entity field ID CE691D69-B970-4EF5-BFC0-DD6C61304144 */
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('20e44596-a581-4bb0-b121-f969de4855b4', 'CE691D69-B970-4EF5-BFC0-DD6C61304144', 1, 'Actioned', 'Actioned', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('0be26560-abd2-4855-b84b-a7d18fd37618', 'CE691D69-B970-4EF5-BFC0-DD6C61304144', 2, 'Dismissed', 'Dismissed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('538a104e-f3fd-4e57-93f9-d48c9a74058f', 'CE691D69-B970-4EF5-BFC0-DD6C61304144', 3, 'Pending', 'Pending', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('4c1892a1-e314-4c1e-8a96-5e1c5b963f64', 'CE691D69-B970-4EF5-BFC0-DD6C61304144', 4, 'Suppressed', 'Suppressed', 'Check', GETUTCDATE(), GETUTCDATE());
INSERT INTO [${mjSchema}].[EntityFieldValue]
                                       ([ID], [EntityFieldID], [Sequence], [Value], [Code], [Source], [__mj_CreatedAt], [__mj_UpdatedAt])
                                    VALUES
                                       ('692ff1b4-6934-4360-8ebb-c2de58923446', 'CE691D69-B970-4EF5-BFC0-DD6C61304144', 5, 'TaskCreated', 'TaskCreated', 'Check', GETUTCDATE(), GETUTCDATE());

/* SQL text to update ValueListType for entity field ID CE691D69-B970-4EF5-BFC0-DD6C61304144 */
UPDATE [${mjSchema}].[EntityField] SET ValueListType='List' WHERE ID='CE691D69-B970-4EF5-BFC0-DD6C61304144';

/* Deterministic search-flag hygiene — seed name fields */

         UPDATE [${mjSchema}].[EntityField]
         SET [IncludeInUserSearchAPI] = 1,
             [UserSearchPredicateAPI] = 'BeginsWith'
         WHERE [ID] IN (
            SELECT ranked.[ID] FROM (
               SELECT f.[ID],
                      ROW_NUMBER() OVER (
                         PARTITION BY f.[EntityID]
                         ORDER BY f.[Sequence], f.[Name]
                      ) AS rn
               FROM [${mjSchema}].[EntityField] f
               INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = f.[EntityID]
               WHERE LOWER(f.[Name]) IN ('name','title','firstname','lastname','middlename','displayname','fullname','label')
                 AND f.[AutoUpdateIncludeInUserSearchAPI] = 1
                 AND f.[IncludeInUserSearchAPI] = 0
                 AND ISNULL(f.[IsPrimaryKey], 0) = 0
                 AND ISNULL(f.[IsVirtual], 0) = 0
                 AND LOWER(f.[Type]) IN ('nvarchar','varchar','char','nchar')
                 AND ISNULL(f.[Length], 0) <> -1
                 AND e.[VirtualEntity] = 0
                 AND e.[AllowUserSearchAPI] = 1
                 AND ISNULL(e.[FullTextSearchEnabled], 0) = 0
                 AND NOT ((e.[Name] = 'Logs' OR e.[Name] LIKE '% Logs') OR (e.[Name] = 'Log' OR e.[Name] LIKE '% Log') OR (e.[Name] = 'Runs' OR e.[Name] LIKE '% Runs') OR (e.[Name] = 'Run' OR e.[Name] LIKE '% Run') OR (e.[Name] = 'Run History' OR e.[Name] LIKE '% Run History') OR (e.[Name] = 'Run Steps' OR e.[Name] LIKE '% Run Steps') OR (e.[Name] = 'Run Messages' OR e.[Name] LIKE '% Run Messages') OR (e.[Name] = 'Execution Logs' OR e.[Name] LIKE '% Execution Logs') OR (e.[Name] = 'Details' OR e.[Name] LIKE '% Details') OR (e.[Name] = 'Detail' OR e.[Name] LIKE '% Detail') OR (e.[Name] = 'Lines' OR e.[Name] LIKE '% Lines') OR (e.[Name] = 'Line' OR e.[Name] LIKE '% Line') OR (e.[Name] = 'Items' OR e.[Name] LIKE '% Items') OR (e.[Name] = 'Item' OR e.[Name] LIKE '% Item') OR (e.[Name] = 'Steps' OR e.[Name] LIKE '% Steps') OR (e.[Name] = 'Step' OR e.[Name] LIKE '% Step') OR (e.[Name] = 'Params' OR e.[Name] LIKE '% Params') OR (e.[Name] = 'Param' OR e.[Name] LIKE '% Param') OR (e.[Name] = 'Mappings' OR e.[Name] LIKE '% Mappings') OR (e.[Name] = 'Mapping' OR e.[Name] LIKE '% Mapping') OR (e.[Name] = 'Audit' OR e.[Name] LIKE 'Audit %' OR e.[Name] LIKE '% Audit' OR e.[Name] LIKE '% Audit %') OR (e.[Name] = 'Record Change' OR e.[Name] LIKE 'Record Change %' OR e.[Name] LIKE '% Record Change' OR e.[Name] LIKE '% Record Change %'))
                 AND e.[SchemaName] IN ('${flyway:defaultSchema}')
                 AND NOT EXISTS (
               SELECT 1 FROM [${mjSchema}].[EntityField] f2
               WHERE f2.[EntityID] = e.[ID]
                 AND f2.[IncludeInUserSearchAPI] = 1
            )
            ) ranked
            WHERE ranked.rn <= 3
         );

/* Deterministic search-flag hygiene — clear AllowUserSearchAPI */

         UPDATE [${mjSchema}].[Entity]
         SET [AllowUserSearchAPI] = 0
         WHERE [ID] IN (
            SELECT e.[ID]
            FROM [${mjSchema}].[Entity] e
            WHERE e.[AllowUserSearchAPI] = 1
              AND e.[AutoUpdateAllowUserSearchAPI] = 1
              AND e.[VirtualEntity] = 0
              AND ISNULL(e.[FullTextSearchEnabled], 0) = 0
              AND e.[SchemaName] IN ('${flyway:defaultSchema}')
              AND NOT EXISTS (
               SELECT 1 FROM [${mjSchema}].[EntityField] f2
               WHERE f2.[EntityID] = e.[ID]
                 AND f2.[IncludeInUserSearchAPI] = 1
            )
         );


/* Create Entity Relationship: MJ_BizApps_Common: External Identity Types -> MJ_BizApps_Common: External Identities (One To Many via ExternalIdentityTypeID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'dac5e1c5-85d7-4bbc-9762-c9ae1f82abc7' OR ([EntityID] = '6D5FA2EB-F06E-4117-AA0A-1705FB34D316' AND [RelatedEntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND [RelatedEntityJoinField] = 'ExternalIdentityTypeID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('dac5e1c5-85d7-4bbc-9762-c9ae1f82abc7', '6D5FA2EB-F06E-4117-AA0A-1705FB34D316', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'ExternalIdentityTypeID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Job Functions -> MJ_BizApps_Common: Organization Job Postings (One To Many via JobFunctionID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'd0a7be61-48a6-4e20-8726-f3ee5df818ed' OR ([EntityID] = 'B453313C-D2FE-4BB9-9E6F-1D048495299D' AND [RelatedEntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityJoinField] = 'JobFunctionID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('d0a7be61-48a6-4e20-8726-f3ee5df818ed', 'B453313C-D2FE-4BB9-9E6F-1D048495299D', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'JobFunctionID', 'One To Many', 1, 1, 3, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Position Change Event Types -> MJ_BizApps_Common: Person Position Change Events (One To Many via PositionChangeEventTypeID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'cb203635-3eec-4137-8f7f-8bcefb4ab0b6' OR ([EntityID] = 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'PositionChangeEventTypeID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('cb203635-3eec-4137-8f7f-8bcefb4ab0b6', 'C0BF7E4A-6F09-48BE-B53C-25569ACF978D', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PositionChangeEventTypeID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Organization Job Postings -> MJ_BizApps_Common: Organization Job Postings (One To Many via RepostOfJobPostingID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '64671e9d-bd85-4848-b8de-936edd49943d' OR ([EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityJoinField] = 'RepostOfJobPostingID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('64671e9d-bd85-4848-b8de-936edd49943d', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'RepostOfJobPostingID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: External Identities -> MJ_BizApps_Common: Person Position Change Events (One To Many via ExternalIdentityID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'ac2407d3-6618-4db1-90a5-4b5a21458ae4' OR ([EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'ExternalIdentityID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('ac2407d3-6618-4db1-90a5-4b5a21458ae4', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'ExternalIdentityID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: Organization Job Postings (One To Many via OrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '1c0d5854-dc30-46ee-9ca6-68289a6f2c5f' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityJoinField] = 'OrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('1c0d5854-dc30-46ee-9ca6-68289a6f2c5f', 'C70448F9-9792-41D7-A82C-784B66429D54', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'OrganizationID', 'One To Many', 1, 1, 6, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: External Identities (One To Many via OrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'cc0f5970-72d1-4c96-a91b-98b72366c397' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND [RelatedEntityJoinField] = 'OrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('cc0f5970-72d1-4c96-a91b-98b72366c397', 'C70448F9-9792-41D7-A82C-784B66429D54', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'OrganizationID', 'One To Many', 1, 1, 7, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: Organization Job Crawl Runs (One To Many via OrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '011384af-443b-4cdc-9c72-70ad9a59450a' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND [RelatedEntityJoinField] = 'OrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('011384af-443b-4cdc-9c72-70ad9a59450a', 'C70448F9-9792-41D7-A82C-784B66429D54', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'OrganizationID', 'One To Many', 1, 1, 8, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: Organization Jobs Pages (One To Many via OrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'a3e73a53-b1a5-4927-8c3f-9a23e86e5ded' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND [RelatedEntityJoinField] = 'OrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('a3e73a53-b1a5-4927-8c3f-9a23e86e5ded', 'C70448F9-9792-41D7-A82C-784B66429D54', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'OrganizationID', 'One To Many', 1, 1, 9, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: Person Position Change Events (One To Many via PreviousOrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'c83591eb-09ec-4149-b30b-a94e953aef9e' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'PreviousOrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('c83591eb-09ec-4149-b30b-a94e953aef9e', 'C70448F9-9792-41D7-A82C-784B66429D54', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PreviousOrganizationID', 'One To Many', 1, 1, 10, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Organizations -> MJ_BizApps_Common: Person Position Change Events (One To Many via NewOrganizationID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'c1795e01-fcd7-4e58-8a63-956089448a56' OR ([EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'NewOrganizationID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('c1795e01-fcd7-4e58-8a63-956089448a56', 'C70448F9-9792-41D7-A82C-784B66429D54', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'NewOrganizationID', 'One To Many', 1, 1, 11, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Seniority Levels -> MJ_BizApps_Common: Organization Job Postings (One To Many via SeniorityLevelID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '08c928fe-bc3d-40ef-af36-c26c2467305a' OR ([EntityID] = 'ADCD72CB-B817-4FBC-97A4-80EE770376D1' AND [RelatedEntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityJoinField] = 'SeniorityLevelID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('08c928fe-bc3d-40ef-af36-c26c2467305a', 'ADCD72CB-B817-4FBC-97A4-80EE770376D1', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'SeniorityLevelID', 'One To Many', 1, 1, 3, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Position Change Match Methods -> MJ_BizApps_Common: Person Position Change Events (One To Many via PositionChangeMatchMethodID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'e5b0b858-2d32-4f65-b998-264c80b15c5c' OR ([EntityID] = '31EEF129-D563-4BE6-B3B7-D60001E3E563' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'PositionChangeMatchMethodID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('e5b0b858-2d32-4f65-b998-264c80b15c5c', '31EEF129-D563-4BE6-B3B7-D60001E3E563', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PositionChangeMatchMethodID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: People -> MJ_BizApps_Common: External Identities (One To Many via PersonID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '44396695-4bda-4dff-b5d3-ceab1a4e2561' OR ([EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [RelatedEntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND [RelatedEntityJoinField] = 'PersonID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('44396695-4bda-4dff-b5d3-ceab1a4e2561', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'PersonID', 'One To Many', 1, 1, 7, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: People -> MJ_BizApps_Common: Person Position Change Events (One To Many via PersonID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = 'e6e696c7-edb8-4d07-9e88-b82276ebc9c1' OR ([EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [RelatedEntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND [RelatedEntityJoinField] = 'PersonID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('e6e696c7-edb8-4d07-9e88-b82276ebc9c1', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'PersonID', 'One To Many', 1, 1, 8, GETUTCDATE(), GETUTCDATE())
   END;


/* Create Entity Relationship: MJ_BizApps_Common: Organization Jobs Pages -> MJ_BizApps_Common: Organization Job Postings (One To Many via OrganizationJobsPageID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '22f6e024-d406-4ea0-9da9-ac53c0964a8f' OR ([EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND [RelatedEntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND [RelatedEntityJoinField] = 'OrganizationJobsPageID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('22f6e024-d406-4ea0-9da9-ac53c0964a8f', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'OrganizationJobsPageID', 'One To Many', 1, 1, 1, GETUTCDATE(), GETUTCDATE())
   END;
                    
/* Create Entity Relationship: MJ_BizApps_Common: Organization Jobs Pages -> MJ_BizApps_Common: Organization Job Crawl Runs (One To Many via OrganizationJobsPageID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '5acc3938-2241-4f38-a106-6d697576a40b' OR ([EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND [RelatedEntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND [RelatedEntityJoinField] = 'OrganizationJobsPageID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('5acc3938-2241-4f38-a106-6d697576a40b', 'A7F61B5A-D95A-46CD-A56F-E42938910805', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'OrganizationJobsPageID', 'One To Many', 1, 1, 2, GETUTCDATE(), GETUTCDATE())
   END;

/* spCreate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivity]
    @ID uniqueidentifier = NULL,
    @ActivityTypeID uniqueidentifier,
    @StartedAt datetimeoffset,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20),
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL,
    @IsAutoReply bit = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL,
    @MeaningfulnessScore_Clear bit = 0,
    @MeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulnessScoredAt_Clear bit = 0,
    @MeaningfulnessScoredAt datetimeoffset = NULL,
    @MeaningfulnessReason_Clear bit = 0,
    @MeaningfulnessReason nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ID],
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID],
                [IsAutoReply],
                [ICalUID],
                [MeaningfulnessScore],
                [MeaningfulnessScoredAt],
                [MeaningfulnessReason]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END,
                ISNULL(@IsAutoReply, 0),
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, NULL) END,
                CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, NULL) END,
                CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, NULL) END,
                CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID],
                [IsAutoReply],
                [ICalUID],
                [MeaningfulnessScore],
                [MeaningfulnessScoredAt],
                [MeaningfulnessReason]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END,
                ISNULL(@IsAutoReply, 0),
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, NULL) END,
                CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, NULL) END,
                CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, NULL) END,
                CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivities] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_UI]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_UI]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity]
    @ID uniqueidentifier,
    @ActivityTypeID uniqueidentifier = NULL,
    @StartedAt datetimeoffset = NULL,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20) = NULL,
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier = NULL,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL,
    @IsAutoReply bit = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL,
    @MeaningfulnessScore_Clear bit = 0,
    @MeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulnessScoredAt_Clear bit = 0,
    @MeaningfulnessScoredAt datetimeoffset = NULL,
    @MeaningfulnessReason_Clear bit = 0,
    @MeaningfulnessReason nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Activity]
    SET
        [ActivityTypeID] = ISNULL(@ActivityTypeID, [ActivityTypeID]),
        [StartedAt] = ISNULL(@StartedAt, [StartedAt]),
        [EndedAt] = CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, [EndedAt]) END,
        [Title] = ISNULL(@Title, [Title]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Direction] = ISNULL(@Direction, [Direction]),
        [Status] = ISNULL(@Status, [Status]),
        [Outcome] = CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, [Outcome]) END,
        [Visibility] = ISNULL(@Visibility, [Visibility]),
        [Source] = ISNULL(@Source, [Source]),
        [SourceSystem] = CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, [SourceSystem]) END,
        [ExternalID] = CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, [ExternalID]) END,
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [ParentActivityID] = CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, [ParentActivityID]) END,
        [LoggedByUserID] = ISNULL(@LoggedByUserID, [LoggedByUserID]),
        [Location] = CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, [Location]) END,
        [AddressID] = CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, [AddressID]) END,
        [ActivitySyncConnectionID] = CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]) END,
        [Details] = CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, [Details]) END,
        [SentimentScore] = CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, [SentimentScore]) END,
        [ArtifactID] = CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, [ArtifactID]) END,
        [IsAutoReply] = ISNULL(@IsAutoReply, [IsAutoReply]),
        [ICalUID] = CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, [ICalUID]) END,
        [MeaningfulnessScore] = CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, [MeaningfulnessScore]) END,
        [MeaningfulnessScoredAt] = CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, [MeaningfulnessScoredAt]) END,
        [MeaningfulnessReason] = CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, [MeaningfulnessReason]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivities] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivities]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivity]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivity];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivity
ON [${flyway:defaultSchema}].[Activity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Activity]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Activity] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spCreateActivitySyncRunDetail
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncRunDetail
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]
    @ID uniqueidentifier = NULL,
    @ActivitySyncRunID uniqueidentifier,
    @ExternalID nvarchar(400),
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20),
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ID],
                [ActivitySyncRunID],
                [ExternalID],
                [ExternalThreadID],
                [OccurredAt],
                [Decision],
                [DecidedByStage],
                [ActivitySyncRuleID],
                [ActivitySyncExclusionID],
                [Reason],
                [Confidence],
                [AIPromptRunID],
                [ActivityID],
                [CapturedContent],
                [EncryptionKeyID],
                [ICalUID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivitySyncRunID,
                @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ActivitySyncRunID],
                [ExternalID],
                [ExternalThreadID],
                [OccurredAt],
                [Decision],
                [DecidedByStage],
                [ActivitySyncRuleID],
                [ActivitySyncExclusionID],
                [Reason],
                [Confidence],
                [AIPromptRunID],
                [ActivityID],
                [CapturedContent],
                [EncryptionKeyID],
                [ICalUID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivitySyncRunID,
                @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Run Details */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Run Details */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spUpdateActivitySyncRunDetail
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncRunDetail
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]
    @ID uniqueidentifier,
    @ActivitySyncRunID uniqueidentifier = NULL,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20) = NULL,
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ActivitySyncRunDetail]
    SET
        [ActivitySyncRunID] = ISNULL(@ActivitySyncRunID, [ActivitySyncRunID]),
        [ExternalID] = ISNULL(@ExternalID, [ExternalID]),
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [OccurredAt] = CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, [OccurredAt]) END,
        [Decision] = ISNULL(@Decision, [Decision]),
        [DecidedByStage] = CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, [DecidedByStage]) END,
        [ActivitySyncRuleID] = CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, [ActivitySyncRuleID]) END,
        [ActivitySyncExclusionID] = CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, [ActivitySyncExclusionID]) END,
        [Reason] = CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, [Reason]) END,
        [Confidence] = CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, [Confidence]) END,
        [AIPromptRunID] = CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, [AIPromptRunID]) END,
        [ActivityID] = CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, [ActivityID]) END,
        [CapturedContent] = CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, [CapturedContent]) END,
        [EncryptionKeyID] = CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, [EncryptionKeyID]) END,
        [ICalUID] = CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(@ICalUID, [ICalUID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @ID
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] FROM [cdp_Developer]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] TO [cdp_Developer]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRunDetail table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivitySyncRunDetail]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivitySyncRunDetail];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivitySyncRunDetail
ON [${flyway:defaultSchema}].[ActivitySyncRunDetail]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ActivitySyncRunDetail]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ActivitySyncRunDetail] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Run Details */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] FROM [cdp_Developer]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] TO [cdp_Developer];

/* SQL text to update entity field related entity name field map for entity field ID 358C05C8-C3E0-42D4-966C-9747CA51BF89 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='358C05C8-C3E0-42D4-966C-9747CA51BF89', @RelatedEntityNameFieldMap='ExternalIdentityType';

/* SQL text to update entity field related entity name field map for entity field ID 57C69789-38CE-4985-BE0A-6C67B45E1C85 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='57C69789-38CE-4985-BE0A-6C67B45E1C85', @RelatedEntityNameFieldMap='Person';

/* SQL text to update entity field related entity name field map for entity field ID 214F3F69-2CB6-4ABC-9344-F0D94820243E */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='214F3F69-2CB6-4ABC-9344-F0D94820243E', @RelatedEntityNameFieldMap='Organization';

/* Index for Foreign Keys for ExternalIdentity */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key ExternalIdentityTypeID in table ExternalIdentity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_ExternalIdentityTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ExternalIdentityTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ExternalIdentity_ExternalIdentityTypeID ON [${flyway:defaultSchema}].[ExternalIdentity] ([ExternalIdentityTypeID]);

-- Index for foreign key PersonID in table ExternalIdentity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_PersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ExternalIdentity_PersonID ON [${flyway:defaultSchema}].[ExternalIdentity] ([PersonID]);

-- Index for foreign key OrganizationID in table ExternalIdentity
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_OrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[ExternalIdentity]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_ExternalIdentity_OrganizationID ON [${flyway:defaultSchema}].[ExternalIdentity] ([OrganizationID]);

/* Base View SQL for MJ_BizApps_Common: External Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: vwExternalIdentities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: External Identities
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ExternalIdentity
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwExternalIdentities]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwExternalIdentities];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwExternalIdentities]
AS
SELECT
    e.*,
    mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID.[Name] AS [ExternalIdentityType],
    mjBizAppsCommonPerson_PersonID.[DisplayName] AS [Person],
    mjBizAppsCommonOrganization_OrganizationID.[Name] AS [Organization]
FROM
    [${flyway:defaultSchema}].[ExternalIdentity] AS e
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ExternalIdentityType] AS mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID
  ON
    [e].[ExternalIdentityTypeID] = mjBizAppsCommonExternalIdentityType_ExternalIdentityTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_PersonID
  ON
    [e].[PersonID] = mjBizAppsCommonPerson_PersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_OrganizationID
  ON
    [e].[OrganizationID] = mjBizAppsCommonOrganization_OrganizationID.[ID]
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwExternalIdentities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: External Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: Permissions for vwExternalIdentities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwExternalIdentities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: External Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: spCreateExternalIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ExternalIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateExternalIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateExternalIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateExternalIdentity]
    @ID uniqueidentifier = NULL,
    @ExternalIdentityTypeID uniqueidentifier,
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @OrganizationID_Clear bit = 0,
    @OrganizationID uniqueidentifier = NULL,
    @ExternalID nvarchar(255),
    @ExternalURL_Clear bit = 0,
    @ExternalURL nvarchar(1000) = NULL,
    @MatchStatus nvarchar(30) = NULL,
    @MatchConfidence_Clear bit = 0,
    @MatchConfidence decimal(5, 4) = NULL,
    @LastEnrichedAt_Clear bit = 0,
    @LastEnrichedAt datetimeoffset = NULL,
    @RawMetadataJSON_Clear bit = 0,
    @RawMetadataJSON nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ExternalIdentity]
            (
                [ID],
                [ExternalIdentityTypeID],
                [PersonID],
                [OrganizationID],
                [ExternalID],
                [ExternalURL],
                [MatchStatus],
                [MatchConfidence],
                [LastEnrichedAt],
                [RawMetadataJSON]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ExternalIdentityTypeID,
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, NULL) END,
                @ExternalID,
                CASE WHEN @ExternalURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalURL, NULL) END,
                ISNULL(@MatchStatus, 'Matched'),
                CASE WHEN @MatchConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MatchConfidence, NULL) END,
                CASE WHEN @LastEnrichedAt_Clear = 1 THEN NULL ELSE ISNULL(@LastEnrichedAt, NULL) END,
                CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ExternalIdentity]
            (
                [ExternalIdentityTypeID],
                [PersonID],
                [OrganizationID],
                [ExternalID],
                [ExternalURL],
                [MatchStatus],
                [MatchConfidence],
                [LastEnrichedAt],
                [RawMetadataJSON]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ExternalIdentityTypeID,
                CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, NULL) END,
                CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, NULL) END,
                @ExternalID,
                CASE WHEN @ExternalURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalURL, NULL) END,
                ISNULL(@MatchStatus, 'Matched'),
                CASE WHEN @MatchConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MatchConfidence, NULL) END,
                CASE WHEN @LastEnrichedAt_Clear = 1 THEN NULL ELSE ISNULL(@LastEnrichedAt, NULL) END,
                CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwExternalIdentities] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateExternalIdentity] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: External Identities */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateExternalIdentity] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: External Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: spUpdateExternalIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ExternalIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateExternalIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateExternalIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateExternalIdentity]
    @ID uniqueidentifier,
    @ExternalIdentityTypeID uniqueidentifier = NULL,
    @PersonID_Clear bit = 0,
    @PersonID uniqueidentifier = NULL,
    @OrganizationID_Clear bit = 0,
    @OrganizationID uniqueidentifier = NULL,
    @ExternalID nvarchar(255) = NULL,
    @ExternalURL_Clear bit = 0,
    @ExternalURL nvarchar(1000) = NULL,
    @MatchStatus nvarchar(30) = NULL,
    @MatchConfidence_Clear bit = 0,
    @MatchConfidence decimal(5, 4) = NULL,
    @LastEnrichedAt_Clear bit = 0,
    @LastEnrichedAt datetimeoffset = NULL,
    @RawMetadataJSON_Clear bit = 0,
    @RawMetadataJSON nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ExternalIdentity]
    SET
        [ExternalIdentityTypeID] = ISNULL(@ExternalIdentityTypeID, [ExternalIdentityTypeID]),
        [PersonID] = CASE WHEN @PersonID_Clear = 1 THEN NULL ELSE ISNULL(@PersonID, [PersonID]) END,
        [OrganizationID] = CASE WHEN @OrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@OrganizationID, [OrganizationID]) END,
        [ExternalID] = ISNULL(@ExternalID, [ExternalID]),
        [ExternalURL] = CASE WHEN @ExternalURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalURL, [ExternalURL]) END,
        [MatchStatus] = ISNULL(@MatchStatus, [MatchStatus]),
        [MatchConfidence] = CASE WHEN @MatchConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MatchConfidence, [MatchConfidence]) END,
        [LastEnrichedAt] = CASE WHEN @LastEnrichedAt_Clear = 1 THEN NULL ELSE ISNULL(@LastEnrichedAt, [LastEnrichedAt]) END,
        [RawMetadataJSON] = CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, [RawMetadataJSON]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwExternalIdentities] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwExternalIdentities]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateExternalIdentity] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ExternalIdentity table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateExternalIdentity]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateExternalIdentity];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateExternalIdentity
ON [${flyway:defaultSchema}].[ExternalIdentity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ExternalIdentity]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ExternalIdentity] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: External Identities */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateExternalIdentity] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: External Identities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identities
-- Item: spDeleteExternalIdentity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ExternalIdentity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteExternalIdentity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteExternalIdentity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteExternalIdentity]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ExternalIdentity]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteExternalIdentity] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: External Identities */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteExternalIdentity] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for ExternalIdentityType */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: External Identity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: vwExternalIdentityTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: External Identity Types
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  ExternalIdentityType
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwExternalIdentityTypes]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwExternalIdentityTypes];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwExternalIdentityTypes]
AS
SELECT
    e.*
FROM
    [${flyway:defaultSchema}].[ExternalIdentityType] AS e
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwExternalIdentityTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: External Identity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: Permissions for vwExternalIdentityTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwExternalIdentityTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: External Identity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: spCreateExternalIdentityType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ExternalIdentityType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateExternalIdentityType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateExternalIdentityType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateExternalIdentityType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Code nvarchar(50),
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @DriverClass_Clear bit = 0,
    @DriverClass nvarchar(200) = NULL,
    @BaseURL_Clear bit = 0,
    @BaseURL nvarchar(500) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[ExternalIdentityType]
            (
                [ID],
                [Name],
                [Code],
                [Description],
                [DriverClass],
                [BaseURL],
                [IconClass],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, NULL) END,
                CASE WHEN @BaseURL_Clear = 1 THEN NULL ELSE ISNULL(@BaseURL, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[ExternalIdentityType]
            (
                [Name],
                [Code],
                [Description],
                [DriverClass],
                [BaseURL],
                [IconClass],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, NULL) END,
                CASE WHEN @BaseURL_Clear = 1 THEN NULL ELSE ISNULL(@BaseURL, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwExternalIdentityTypes] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateExternalIdentityType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: External Identity Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateExternalIdentityType] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: External Identity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: spUpdateExternalIdentityType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ExternalIdentityType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateExternalIdentityType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateExternalIdentityType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateExternalIdentityType]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Code nvarchar(50) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @DriverClass_Clear bit = 0,
    @DriverClass nvarchar(200) = NULL,
    @BaseURL_Clear bit = 0,
    @BaseURL nvarchar(500) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[ExternalIdentityType]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Code] = ISNULL(@Code, [Code]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [DriverClass] = CASE WHEN @DriverClass_Clear = 1 THEN NULL ELSE ISNULL(@DriverClass, [DriverClass]) END,
        [BaseURL] = CASE WHEN @BaseURL_Clear = 1 THEN NULL ELSE ISNULL(@BaseURL, [BaseURL]) END,
        [IconClass] = CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, [IconClass]) END,
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwExternalIdentityTypes] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwExternalIdentityTypes]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateExternalIdentityType] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ExternalIdentityType table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateExternalIdentityType]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateExternalIdentityType];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateExternalIdentityType
ON [${flyway:defaultSchema}].[ExternalIdentityType]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[ExternalIdentityType]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[ExternalIdentityType] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: External Identity Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateExternalIdentityType] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: External Identity Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: External Identity Types
-- Item: spDeleteExternalIdentityType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ExternalIdentityType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteExternalIdentityType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteExternalIdentityType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteExternalIdentityType]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[ExternalIdentityType]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteExternalIdentityType] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: External Identity Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteExternalIdentityType] TO [cdp_Developer], [cdp_Integration];

/* SQL text to update entity field related entity name field map for entity field ID 4472887B-8BC9-42EA-849C-105AF98DD6F4 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='4472887B-8BC9-42EA-849C-105AF98DD6F4', @RelatedEntityNameFieldMap='Organization';

/* SQL text to update entity field related entity name field map for entity field ID 736E1E54-C329-4385-ADD8-1C146D2320E5 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='736E1E54-C329-4385-ADD8-1C146D2320E5', @RelatedEntityNameFieldMap='Organization';

/* SQL text to update entity field related entity name field map for entity field ID 5C3F0B35-C082-4136-9795-FC585B9C7C18 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='5C3F0B35-C082-4136-9795-FC585B9C7C18', @RelatedEntityNameFieldMap='Organization';

/* SQL text to update entity field related entity name field map for entity field ID 9295048E-A131-4E3D-A5F3-5DE19B8836EA */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='9295048E-A131-4E3D-A5F3-5DE19B8836EA', @RelatedEntityNameFieldMap='JobFunction';

/* SQL text to update entity field related entity name field map for entity field ID 04BE38A3-6AB7-4FCD-942B-1BE8DB00DBCC */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='04BE38A3-6AB7-4FCD-942B-1BE8DB00DBCC', @RelatedEntityNameFieldMap='SeniorityLevel';

/* Index for Foreign Keys for OrganizationJobCrawlRun */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OrganizationID in table OrganizationJobCrawlRun
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobCrawlRun]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobCrawlRun]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationID ON [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ([OrganizationID]);

-- Index for foreign key OrganizationJobsPageID in table OrganizationJobCrawlRun
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationJobsPageID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobCrawlRun]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobCrawlRun]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationJobsPageID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationJobsPageID ON [${flyway:defaultSchema}].[OrganizationJobCrawlRun] ([OrganizationJobsPageID]);

/* Base View SQL for MJ_BizApps_Common: Organization Job Crawl Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: vwOrganizationJobCrawlRuns
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Job Crawl Runs
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  OrganizationJobCrawlRun
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns]
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID.[Name] AS [Organization]
FROM
    [${flyway:defaultSchema}].[OrganizationJobCrawlRun] AS o
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_OrganizationID
  ON
    [o].[OrganizationID] = mjBizAppsCommonOrganization_OrganizationID.[ID]
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Organization Job Crawl Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: Permissions for vwOrganizationJobCrawlRuns
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Organization Job Crawl Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spCreateOrganizationJobCrawlRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR OrganizationJobCrawlRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateOrganizationJobCrawlRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobCrawlRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobCrawlRun]
    @ID uniqueidentifier = NULL,
    @BatchID uniqueidentifier,
    @OrganizationID uniqueidentifier,
    @OrganizationJobsPageID uniqueidentifier,
    @StartedAt datetimeoffset = NULL,
    @CompletedAt_Clear bit = 0,
    @CompletedAt datetimeoffset = NULL,
    @Status nvarchar(30) = NULL,
    @PagesFetched int = NULL,
    @RobotsBlockedCount int = NULL,
    @ExternalHopsUsed int = NULL,
    @PostingsObserved int = NULL,
    @PostingsOpened int = NULL,
    @PostingsReposted int = NULL,
    @PostingsClosed int = NULL,
    @MemberBoardFilteredCount int = NULL,
    @EligibleForMissIncrement bit = NULL,
    @ErrorSummary_Clear bit = 0,
    @ErrorSummary nvarchar(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
            (
                [ID],
                [BatchID],
                [OrganizationID],
                [OrganizationJobsPageID],
                [StartedAt],
                [CompletedAt],
                [Status],
                [PagesFetched],
                [RobotsBlockedCount],
                [ExternalHopsUsed],
                [PostingsObserved],
                [PostingsOpened],
                [PostingsReposted],
                [PostingsClosed],
                [MemberBoardFilteredCount],
                [EligibleForMissIncrement],
                [ErrorSummary]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @BatchID,
                @OrganizationID,
                @OrganizationJobsPageID,
                ISNULL(@StartedAt, getutcdate()),
                CASE WHEN @CompletedAt_Clear = 1 THEN NULL ELSE ISNULL(@CompletedAt, NULL) END,
                ISNULL(@Status, 'Running'),
                ISNULL(@PagesFetched, 0),
                ISNULL(@RobotsBlockedCount, 0),
                ISNULL(@ExternalHopsUsed, 0),
                ISNULL(@PostingsObserved, 0),
                ISNULL(@PostingsOpened, 0),
                ISNULL(@PostingsReposted, 0),
                ISNULL(@PostingsClosed, 0),
                ISNULL(@MemberBoardFilteredCount, 0),
                ISNULL(@EligibleForMissIncrement, 0),
                CASE WHEN @ErrorSummary_Clear = 1 THEN NULL ELSE ISNULL(@ErrorSummary, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
            (
                [BatchID],
                [OrganizationID],
                [OrganizationJobsPageID],
                [StartedAt],
                [CompletedAt],
                [Status],
                [PagesFetched],
                [RobotsBlockedCount],
                [ExternalHopsUsed],
                [PostingsObserved],
                [PostingsOpened],
                [PostingsReposted],
                [PostingsClosed],
                [MemberBoardFilteredCount],
                [EligibleForMissIncrement],
                [ErrorSummary]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @BatchID,
                @OrganizationID,
                @OrganizationJobsPageID,
                ISNULL(@StartedAt, getutcdate()),
                CASE WHEN @CompletedAt_Clear = 1 THEN NULL ELSE ISNULL(@CompletedAt, NULL) END,
                ISNULL(@Status, 'Running'),
                ISNULL(@PagesFetched, 0),
                ISNULL(@RobotsBlockedCount, 0),
                ISNULL(@ExternalHopsUsed, 0),
                ISNULL(@PostingsObserved, 0),
                ISNULL(@PostingsOpened, 0),
                ISNULL(@PostingsReposted, 0),
                ISNULL(@PostingsClosed, 0),
                ISNULL(@MemberBoardFilteredCount, 0),
                ISNULL(@EligibleForMissIncrement, 0),
                CASE WHEN @ErrorSummary_Clear = 1 THEN NULL ELSE ISNULL(@ErrorSummary, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Organization Job Crawl Runs */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Organization Job Crawl Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spUpdateOrganizationJobCrawlRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR OrganizationJobCrawlRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateOrganizationJobCrawlRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobCrawlRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobCrawlRun]
    @ID uniqueidentifier,
    @BatchID uniqueidentifier = NULL,
    @OrganizationID uniqueidentifier = NULL,
    @OrganizationJobsPageID uniqueidentifier = NULL,
    @StartedAt datetimeoffset = NULL,
    @CompletedAt_Clear bit = 0,
    @CompletedAt datetimeoffset = NULL,
    @Status nvarchar(30) = NULL,
    @PagesFetched int = NULL,
    @RobotsBlockedCount int = NULL,
    @ExternalHopsUsed int = NULL,
    @PostingsObserved int = NULL,
    @PostingsOpened int = NULL,
    @PostingsReposted int = NULL,
    @PostingsClosed int = NULL,
    @MemberBoardFilteredCount int = NULL,
    @EligibleForMissIncrement bit = NULL,
    @ErrorSummary_Clear bit = 0,
    @ErrorSummary nvarchar(2000) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
    SET
        [BatchID] = ISNULL(@BatchID, [BatchID]),
        [OrganizationID] = ISNULL(@OrganizationID, [OrganizationID]),
        [OrganizationJobsPageID] = ISNULL(@OrganizationJobsPageID, [OrganizationJobsPageID]),
        [StartedAt] = ISNULL(@StartedAt, [StartedAt]),
        [CompletedAt] = CASE WHEN @CompletedAt_Clear = 1 THEN NULL ELSE ISNULL(@CompletedAt, [CompletedAt]) END,
        [Status] = ISNULL(@Status, [Status]),
        [PagesFetched] = ISNULL(@PagesFetched, [PagesFetched]),
        [RobotsBlockedCount] = ISNULL(@RobotsBlockedCount, [RobotsBlockedCount]),
        [ExternalHopsUsed] = ISNULL(@ExternalHopsUsed, [ExternalHopsUsed]),
        [PostingsObserved] = ISNULL(@PostingsObserved, [PostingsObserved]),
        [PostingsOpened] = ISNULL(@PostingsOpened, [PostingsOpened]),
        [PostingsReposted] = ISNULL(@PostingsReposted, [PostingsReposted]),
        [PostingsClosed] = ISNULL(@PostingsClosed, [PostingsClosed]),
        [MemberBoardFilteredCount] = ISNULL(@MemberBoardFilteredCount, [MemberBoardFilteredCount]),
        [EligibleForMissIncrement] = ISNULL(@EligibleForMissIncrement, [EligibleForMissIncrement]),
        [ErrorSummary] = CASE WHEN @ErrorSummary_Clear = 1 THEN NULL ELSE ISNULL(@ErrorSummary, [ErrorSummary]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwOrganizationJobCrawlRuns]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobCrawlRun table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateOrganizationJobCrawlRun]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateOrganizationJobCrawlRun];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateOrganizationJobCrawlRun
ON [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[OrganizationJobCrawlRun] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Organization Job Crawl Runs */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Organization Job Crawl Runs */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
-- Item: spDeleteOrganizationJobCrawlRun
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR OrganizationJobCrawlRun
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteOrganizationJobCrawlRun]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobCrawlRun];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobCrawlRun]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[OrganizationJobCrawlRun]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Organization Job Crawl Runs */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobCrawlRun] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for OrganizationJobPosting */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OrganizationID in table OrganizationJobPosting
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationID ON [${flyway:defaultSchema}].[OrganizationJobPosting] ([OrganizationID]);

-- Index for foreign key OrganizationJobsPageID in table OrganizationJobPosting
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationJobsPageID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationJobsPageID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationJobsPageID ON [${flyway:defaultSchema}].[OrganizationJobPosting] ([OrganizationJobsPageID]);

-- Index for foreign key JobFunctionID in table OrganizationJobPosting
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_JobFunctionID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'JobFunctionID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobPosting_JobFunctionID ON [${flyway:defaultSchema}].[OrganizationJobPosting] ([JobFunctionID]);

-- Index for foreign key SeniorityLevelID in table OrganizationJobPosting
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_SeniorityLevelID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'SeniorityLevelID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobPosting_SeniorityLevelID ON [${flyway:defaultSchema}].[OrganizationJobPosting] ([SeniorityLevelID]);

-- Index for foreign key RepostOfJobPostingID in table OrganizationJobPosting
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_RepostOfJobPostingID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobPosting]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'RepostOfJobPostingID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobPosting_RepostOfJobPostingID ON [${flyway:defaultSchema}].[OrganizationJobPosting] ([RepostOfJobPostingID]);

/* Base View SQL for MJ_BizApps_Common: Organization Job Postings */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: vwOrganizationJobPostings
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Job Postings
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  OrganizationJobPosting
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizationJobPostings]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwOrganizationJobPostings];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwOrganizationJobPostings]
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID.[Name] AS [Organization],
    mjBizAppsCommonJobFunction_JobFunctionID.[Name] AS [JobFunction],
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[Name] AS [SeniorityLevel]
FROM
    [${flyway:defaultSchema}].[OrganizationJobPosting] AS o
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_OrganizationID
  ON
    [o].[OrganizationID] = mjBizAppsCommonOrganization_OrganizationID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[JobFunction] AS mjBizAppsCommonJobFunction_JobFunctionID
  ON
    [o].[JobFunctionID] = mjBizAppsCommonJobFunction_JobFunctionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[SeniorityLevel] AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    [o].[SeniorityLevelID] = mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[ID]
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobPostings] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Organization Job Postings */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: Permissions for vwOrganizationJobPostings
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobPostings] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Organization Job Postings */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spCreateOrganizationJobPosting
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR OrganizationJobPosting
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateOrganizationJobPosting]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobPosting];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobPosting]
    @ID uniqueidentifier = NULL,
    @OrganizationID uniqueidentifier,
    @OrganizationJobsPageID uniqueidentifier,
    @ExternalPostingKey_Clear bit = 0,
    @ExternalPostingKey nvarchar(255) = NULL,
    @CanonicalURL nvarchar(1000),
    @Title nvarchar(300),
    @NormalizedTitle nvarchar(300),
    @Department_Clear bit = 0,
    @Department nvarchar(150) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @IsExecutiveRole bit = NULL,
    @IsTopExecutiveRole bit = NULL,
    @LocationText_Clear bit = 0,
    @LocationText nvarchar(250) = NULL,
    @WorkMode nvarchar(20) = NULL,
    @EmploymentType_Clear bit = 0,
    @EmploymentType nvarchar(30) = NULL,
    @SalaryMin_Clear bit = 0,
    @SalaryMin decimal(14, 2) = NULL,
    @SalaryMax_Clear bit = 0,
    @SalaryMax decimal(14, 2) = NULL,
    @SalaryCurrency_Clear bit = 0,
    @SalaryCurrency nvarchar(10) = NULL,
    @DescriptionExcerpt_Clear bit = 0,
    @DescriptionExcerpt nvarchar(2000) = NULL,
    @ContentHash char(64),
    @SignalFingerprint char(64),
    @Status nvarchar(30) = NULL,
    @FirstSeenAt datetimeoffset = NULL,
    @LastSeenAt datetimeoffset = NULL,
    @ClosedAt_Clear bit = 0,
    @ClosedAt datetimeoffset = NULL,
    @CloseReason_Clear bit = 0,
    @CloseReason nvarchar(40) = NULL,
    @ConsecutiveMissCount int = NULL,
    @RepostOfJobPostingID_Clear bit = 0,
    @RepostOfJobPostingID uniqueidentifier = NULL,
    @RepostCount int = NULL,
    @IsMemberJobBoardSuspect bit = NULL,
    @MemberJobBoardConfidence_Clear bit = 0,
    @MemberJobBoardConfidence decimal(5, 4) = NULL,
    @EmployerNameExtracted_Clear bit = 0,
    @EmployerNameExtracted nvarchar(250) = NULL,
    @ClassificationNotes_Clear bit = 0,
    @ClassificationNotes nvarchar(500) = NULL,
    @RawMetadataJSON_Clear bit = 0,
    @RawMetadataJSON nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobPosting]
            (
                [ID],
                [OrganizationID],
                [OrganizationJobsPageID],
                [ExternalPostingKey],
                [CanonicalURL],
                [Title],
                [NormalizedTitle],
                [Department],
                [JobFunctionID],
                [SeniorityLevelID],
                [IsExecutiveRole],
                [IsTopExecutiveRole],
                [LocationText],
                [WorkMode],
                [EmploymentType],
                [SalaryMin],
                [SalaryMax],
                [SalaryCurrency],
                [DescriptionExcerpt],
                [ContentHash],
                [SignalFingerprint],
                [Status],
                [FirstSeenAt],
                [LastSeenAt],
                [ClosedAt],
                [CloseReason],
                [ConsecutiveMissCount],
                [RepostOfJobPostingID],
                [RepostCount],
                [IsMemberJobBoardSuspect],
                [MemberJobBoardConfidence],
                [EmployerNameExtracted],
                [ClassificationNotes],
                [RawMetadataJSON]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @OrganizationID,
                @OrganizationJobsPageID,
                CASE WHEN @ExternalPostingKey_Clear = 1 THEN NULL ELSE ISNULL(@ExternalPostingKey, NULL) END,
                @CanonicalURL,
                @Title,
                @NormalizedTitle,
                CASE WHEN @Department_Clear = 1 THEN NULL ELSE ISNULL(@Department, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                ISNULL(@IsExecutiveRole, 0),
                ISNULL(@IsTopExecutiveRole, 0),
                CASE WHEN @LocationText_Clear = 1 THEN NULL ELSE ISNULL(@LocationText, NULL) END,
                ISNULL(@WorkMode, 'Unknown'),
                CASE WHEN @EmploymentType_Clear = 1 THEN NULL ELSE ISNULL(@EmploymentType, NULL) END,
                CASE WHEN @SalaryMin_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMin, NULL) END,
                CASE WHEN @SalaryMax_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMax, NULL) END,
                CASE WHEN @SalaryCurrency_Clear = 1 THEN NULL ELSE ISNULL(@SalaryCurrency, NULL) END,
                CASE WHEN @DescriptionExcerpt_Clear = 1 THEN NULL ELSE ISNULL(@DescriptionExcerpt, NULL) END,
                @ContentHash,
                @SignalFingerprint,
                ISNULL(@Status, 'Open'),
                ISNULL(@FirstSeenAt, getutcdate()),
                ISNULL(@LastSeenAt, getutcdate()),
                CASE WHEN @ClosedAt_Clear = 1 THEN NULL ELSE ISNULL(@ClosedAt, NULL) END,
                CASE WHEN @CloseReason_Clear = 1 THEN NULL ELSE ISNULL(@CloseReason, NULL) END,
                ISNULL(@ConsecutiveMissCount, 0),
                CASE WHEN @RepostOfJobPostingID_Clear = 1 THEN NULL ELSE ISNULL(@RepostOfJobPostingID, NULL) END,
                ISNULL(@RepostCount, 0),
                ISNULL(@IsMemberJobBoardSuspect, 0),
                CASE WHEN @MemberJobBoardConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MemberJobBoardConfidence, NULL) END,
                CASE WHEN @EmployerNameExtracted_Clear = 1 THEN NULL ELSE ISNULL(@EmployerNameExtracted, NULL) END,
                CASE WHEN @ClassificationNotes_Clear = 1 THEN NULL ELSE ISNULL(@ClassificationNotes, NULL) END,
                CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobPosting]
            (
                [OrganizationID],
                [OrganizationJobsPageID],
                [ExternalPostingKey],
                [CanonicalURL],
                [Title],
                [NormalizedTitle],
                [Department],
                [JobFunctionID],
                [SeniorityLevelID],
                [IsExecutiveRole],
                [IsTopExecutiveRole],
                [LocationText],
                [WorkMode],
                [EmploymentType],
                [SalaryMin],
                [SalaryMax],
                [SalaryCurrency],
                [DescriptionExcerpt],
                [ContentHash],
                [SignalFingerprint],
                [Status],
                [FirstSeenAt],
                [LastSeenAt],
                [ClosedAt],
                [CloseReason],
                [ConsecutiveMissCount],
                [RepostOfJobPostingID],
                [RepostCount],
                [IsMemberJobBoardSuspect],
                [MemberJobBoardConfidence],
                [EmployerNameExtracted],
                [ClassificationNotes],
                [RawMetadataJSON]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @OrganizationID,
                @OrganizationJobsPageID,
                CASE WHEN @ExternalPostingKey_Clear = 1 THEN NULL ELSE ISNULL(@ExternalPostingKey, NULL) END,
                @CanonicalURL,
                @Title,
                @NormalizedTitle,
                CASE WHEN @Department_Clear = 1 THEN NULL ELSE ISNULL(@Department, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                ISNULL(@IsExecutiveRole, 0),
                ISNULL(@IsTopExecutiveRole, 0),
                CASE WHEN @LocationText_Clear = 1 THEN NULL ELSE ISNULL(@LocationText, NULL) END,
                ISNULL(@WorkMode, 'Unknown'),
                CASE WHEN @EmploymentType_Clear = 1 THEN NULL ELSE ISNULL(@EmploymentType, NULL) END,
                CASE WHEN @SalaryMin_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMin, NULL) END,
                CASE WHEN @SalaryMax_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMax, NULL) END,
                CASE WHEN @SalaryCurrency_Clear = 1 THEN NULL ELSE ISNULL(@SalaryCurrency, NULL) END,
                CASE WHEN @DescriptionExcerpt_Clear = 1 THEN NULL ELSE ISNULL(@DescriptionExcerpt, NULL) END,
                @ContentHash,
                @SignalFingerprint,
                ISNULL(@Status, 'Open'),
                ISNULL(@FirstSeenAt, getutcdate()),
                ISNULL(@LastSeenAt, getutcdate()),
                CASE WHEN @ClosedAt_Clear = 1 THEN NULL ELSE ISNULL(@ClosedAt, NULL) END,
                CASE WHEN @CloseReason_Clear = 1 THEN NULL ELSE ISNULL(@CloseReason, NULL) END,
                ISNULL(@ConsecutiveMissCount, 0),
                CASE WHEN @RepostOfJobPostingID_Clear = 1 THEN NULL ELSE ISNULL(@RepostOfJobPostingID, NULL) END,
                ISNULL(@RepostCount, 0),
                ISNULL(@IsMemberJobBoardSuspect, 0),
                CASE WHEN @MemberJobBoardConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MemberJobBoardConfidence, NULL) END,
                CASE WHEN @EmployerNameExtracted_Clear = 1 THEN NULL ELSE ISNULL(@EmployerNameExtracted, NULL) END,
                CASE WHEN @ClassificationNotes_Clear = 1 THEN NULL ELSE ISNULL(@ClassificationNotes, NULL) END,
                CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwOrganizationJobPostings] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Organization Job Postings */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Organization Job Postings */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spUpdateOrganizationJobPosting
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR OrganizationJobPosting
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateOrganizationJobPosting]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobPosting];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobPosting]
    @ID uniqueidentifier,
    @OrganizationID uniqueidentifier = NULL,
    @OrganizationJobsPageID uniqueidentifier = NULL,
    @ExternalPostingKey_Clear bit = 0,
    @ExternalPostingKey nvarchar(255) = NULL,
    @CanonicalURL nvarchar(1000) = NULL,
    @Title nvarchar(300) = NULL,
    @NormalizedTitle nvarchar(300) = NULL,
    @Department_Clear bit = 0,
    @Department nvarchar(150) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @IsExecutiveRole bit = NULL,
    @IsTopExecutiveRole bit = NULL,
    @LocationText_Clear bit = 0,
    @LocationText nvarchar(250) = NULL,
    @WorkMode nvarchar(20) = NULL,
    @EmploymentType_Clear bit = 0,
    @EmploymentType nvarchar(30) = NULL,
    @SalaryMin_Clear bit = 0,
    @SalaryMin decimal(14, 2) = NULL,
    @SalaryMax_Clear bit = 0,
    @SalaryMax decimal(14, 2) = NULL,
    @SalaryCurrency_Clear bit = 0,
    @SalaryCurrency nvarchar(10) = NULL,
    @DescriptionExcerpt_Clear bit = 0,
    @DescriptionExcerpt nvarchar(2000) = NULL,
    @ContentHash char(64) = NULL,
    @SignalFingerprint char(64) = NULL,
    @Status nvarchar(30) = NULL,
    @FirstSeenAt datetimeoffset = NULL,
    @LastSeenAt datetimeoffset = NULL,
    @ClosedAt_Clear bit = 0,
    @ClosedAt datetimeoffset = NULL,
    @CloseReason_Clear bit = 0,
    @CloseReason nvarchar(40) = NULL,
    @ConsecutiveMissCount int = NULL,
    @RepostOfJobPostingID_Clear bit = 0,
    @RepostOfJobPostingID uniqueidentifier = NULL,
    @RepostCount int = NULL,
    @IsMemberJobBoardSuspect bit = NULL,
    @MemberJobBoardConfidence_Clear bit = 0,
    @MemberJobBoardConfidence decimal(5, 4) = NULL,
    @EmployerNameExtracted_Clear bit = 0,
    @EmployerNameExtracted nvarchar(250) = NULL,
    @ClassificationNotes_Clear bit = 0,
    @ClassificationNotes nvarchar(500) = NULL,
    @RawMetadataJSON_Clear bit = 0,
    @RawMetadataJSON nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[OrganizationJobPosting]
    SET
        [OrganizationID] = ISNULL(@OrganizationID, [OrganizationID]),
        [OrganizationJobsPageID] = ISNULL(@OrganizationJobsPageID, [OrganizationJobsPageID]),
        [ExternalPostingKey] = CASE WHEN @ExternalPostingKey_Clear = 1 THEN NULL ELSE ISNULL(@ExternalPostingKey, [ExternalPostingKey]) END,
        [CanonicalURL] = ISNULL(@CanonicalURL, [CanonicalURL]),
        [Title] = ISNULL(@Title, [Title]),
        [NormalizedTitle] = ISNULL(@NormalizedTitle, [NormalizedTitle]),
        [Department] = CASE WHEN @Department_Clear = 1 THEN NULL ELSE ISNULL(@Department, [Department]) END,
        [JobFunctionID] = CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, [JobFunctionID]) END,
        [SeniorityLevelID] = CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, [SeniorityLevelID]) END,
        [IsExecutiveRole] = ISNULL(@IsExecutiveRole, [IsExecutiveRole]),
        [IsTopExecutiveRole] = ISNULL(@IsTopExecutiveRole, [IsTopExecutiveRole]),
        [LocationText] = CASE WHEN @LocationText_Clear = 1 THEN NULL ELSE ISNULL(@LocationText, [LocationText]) END,
        [WorkMode] = ISNULL(@WorkMode, [WorkMode]),
        [EmploymentType] = CASE WHEN @EmploymentType_Clear = 1 THEN NULL ELSE ISNULL(@EmploymentType, [EmploymentType]) END,
        [SalaryMin] = CASE WHEN @SalaryMin_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMin, [SalaryMin]) END,
        [SalaryMax] = CASE WHEN @SalaryMax_Clear = 1 THEN NULL ELSE ISNULL(@SalaryMax, [SalaryMax]) END,
        [SalaryCurrency] = CASE WHEN @SalaryCurrency_Clear = 1 THEN NULL ELSE ISNULL(@SalaryCurrency, [SalaryCurrency]) END,
        [DescriptionExcerpt] = CASE WHEN @DescriptionExcerpt_Clear = 1 THEN NULL ELSE ISNULL(@DescriptionExcerpt, [DescriptionExcerpt]) END,
        [ContentHash] = ISNULL(@ContentHash, [ContentHash]),
        [SignalFingerprint] = ISNULL(@SignalFingerprint, [SignalFingerprint]),
        [Status] = ISNULL(@Status, [Status]),
        [FirstSeenAt] = ISNULL(@FirstSeenAt, [FirstSeenAt]),
        [LastSeenAt] = ISNULL(@LastSeenAt, [LastSeenAt]),
        [ClosedAt] = CASE WHEN @ClosedAt_Clear = 1 THEN NULL ELSE ISNULL(@ClosedAt, [ClosedAt]) END,
        [CloseReason] = CASE WHEN @CloseReason_Clear = 1 THEN NULL ELSE ISNULL(@CloseReason, [CloseReason]) END,
        [ConsecutiveMissCount] = ISNULL(@ConsecutiveMissCount, [ConsecutiveMissCount]),
        [RepostOfJobPostingID] = CASE WHEN @RepostOfJobPostingID_Clear = 1 THEN NULL ELSE ISNULL(@RepostOfJobPostingID, [RepostOfJobPostingID]) END,
        [RepostCount] = ISNULL(@RepostCount, [RepostCount]),
        [IsMemberJobBoardSuspect] = ISNULL(@IsMemberJobBoardSuspect, [IsMemberJobBoardSuspect]),
        [MemberJobBoardConfidence] = CASE WHEN @MemberJobBoardConfidence_Clear = 1 THEN NULL ELSE ISNULL(@MemberJobBoardConfidence, [MemberJobBoardConfidence]) END,
        [EmployerNameExtracted] = CASE WHEN @EmployerNameExtracted_Clear = 1 THEN NULL ELSE ISNULL(@EmployerNameExtracted, [EmployerNameExtracted]) END,
        [ClassificationNotes] = CASE WHEN @ClassificationNotes_Clear = 1 THEN NULL ELSE ISNULL(@ClassificationNotes, [ClassificationNotes]) END,
        [RawMetadataJSON] = CASE WHEN @RawMetadataJSON_Clear = 1 THEN NULL ELSE ISNULL(@RawMetadataJSON, [RawMetadataJSON]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwOrganizationJobPostings] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwOrganizationJobPostings]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobPosting table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateOrganizationJobPosting]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateOrganizationJobPosting];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateOrganizationJobPosting
ON [${flyway:defaultSchema}].[OrganizationJobPosting]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[OrganizationJobPosting]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[OrganizationJobPosting] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Organization Job Postings */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Organization Job Postings */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Job Postings
-- Item: spDeleteOrganizationJobPosting
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR OrganizationJobPosting
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteOrganizationJobPosting]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobPosting];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobPosting]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[OrganizationJobPosting]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Organization Job Postings */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobPosting] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for OrganizationJobsPage */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OrganizationID in table OrganizationJobsPage
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_OrganizationJobsPage_OrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobsPage]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[OrganizationJobsPage]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'OrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_OrganizationJobsPage_OrganizationID ON [${flyway:defaultSchema}].[OrganizationJobsPage] ([OrganizationID]);

/* Base View SQL for MJ_BizApps_Common: Organization Jobs Pages */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: vwOrganizationJobsPages
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organization Jobs Pages
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  OrganizationJobsPage
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizationJobsPages]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwOrganizationJobsPages];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwOrganizationJobsPages]
AS
SELECT
    o.*,
    mjBizAppsCommonOrganization_OrganizationID.[Name] AS [Organization]
FROM
    [${flyway:defaultSchema}].[OrganizationJobsPage] AS o
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_OrganizationID
  ON
    [o].[OrganizationID] = mjBizAppsCommonOrganization_OrganizationID.[ID]
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobsPages] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Organization Jobs Pages */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: Permissions for vwOrganizationJobsPages
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwOrganizationJobsPages] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Organization Jobs Pages */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spCreateOrganizationJobsPage
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR OrganizationJobsPage
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateOrganizationJobsPage]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobsPage];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateOrganizationJobsPage]
    @ID uniqueidentifier = NULL,
    @OrganizationID uniqueidentifier,
    @Priority int = NULL,
    @SeedURL nvarchar(1000),
    @ResolvedCareersURL_Clear bit = 0,
    @ResolvedCareersURL nvarchar(1000) = NULL,
    @ExternalATSURL_Clear bit = 0,
    @ExternalATSURL nvarchar(1000) = NULL,
    @ATSVendor_Clear bit = 0,
    @ATSVendor nvarchar(60) = NULL,
    @PageClassification nvarchar(30) = NULL,
    @DiscoveryMethod nvarchar(30) = NULL,
    @RobotsPolicyStatus nvarchar(30) = NULL,
    @RobotsLastCheckedAt_Clear bit = 0,
    @RobotsLastCheckedAt datetimeoffset = NULL,
    @CrawlDelayMs_Clear bit = 0,
    @CrawlDelayMs int = NULL,
    @CrawlStatus nvarchar(30) = NULL,
    @ConsecutiveFailureCount int = NULL,
    @LastCrawledAt_Clear bit = 0,
    @LastCrawledAt datetimeoffset = NULL,
    @LastSuccessfulCrawlAt_Clear bit = 0,
    @LastSuccessfulCrawlAt datetimeoffset = NULL,
    @NextCrawlAfter_Clear bit = 0,
    @NextCrawlAfter datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(1000) = NULL,
    @IsActive bit = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobsPage]
            (
                [ID],
                [OrganizationID],
                [Priority],
                [SeedURL],
                [ResolvedCareersURL],
                [ExternalATSURL],
                [ATSVendor],
                [PageClassification],
                [DiscoveryMethod],
                [RobotsPolicyStatus],
                [RobotsLastCheckedAt],
                [CrawlDelayMs],
                [CrawlStatus],
                [ConsecutiveFailureCount],
                [LastCrawledAt],
                [LastSuccessfulCrawlAt],
                [NextCrawlAfter],
                [LastError],
                [IsActive],
                [Notes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @OrganizationID,
                ISNULL(@Priority, 100),
                @SeedURL,
                CASE WHEN @ResolvedCareersURL_Clear = 1 THEN NULL ELSE ISNULL(@ResolvedCareersURL, NULL) END,
                CASE WHEN @ExternalATSURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalATSURL, NULL) END,
                CASE WHEN @ATSVendor_Clear = 1 THEN NULL ELSE ISNULL(@ATSVendor, NULL) END,
                ISNULL(@PageClassification, 'Unclassified'),
                ISNULL(@DiscoveryMethod, 'AutoDiscovered'),
                ISNULL(@RobotsPolicyStatus, 'Unknown'),
                CASE WHEN @RobotsLastCheckedAt_Clear = 1 THEN NULL ELSE ISNULL(@RobotsLastCheckedAt, NULL) END,
                CASE WHEN @CrawlDelayMs_Clear = 1 THEN NULL ELSE ISNULL(@CrawlDelayMs, NULL) END,
                ISNULL(@CrawlStatus, 'Pending'),
                ISNULL(@ConsecutiveFailureCount, 0),
                CASE WHEN @LastCrawledAt_Clear = 1 THEN NULL ELSE ISNULL(@LastCrawledAt, NULL) END,
                CASE WHEN @LastSuccessfulCrawlAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSuccessfulCrawlAt, NULL) END,
                CASE WHEN @NextCrawlAfter_Clear = 1 THEN NULL ELSE ISNULL(@NextCrawlAfter, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END,
                ISNULL(@IsActive, 1),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[OrganizationJobsPage]
            (
                [OrganizationID],
                [Priority],
                [SeedURL],
                [ResolvedCareersURL],
                [ExternalATSURL],
                [ATSVendor],
                [PageClassification],
                [DiscoveryMethod],
                [RobotsPolicyStatus],
                [RobotsLastCheckedAt],
                [CrawlDelayMs],
                [CrawlStatus],
                [ConsecutiveFailureCount],
                [LastCrawledAt],
                [LastSuccessfulCrawlAt],
                [NextCrawlAfter],
                [LastError],
                [IsActive],
                [Notes]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @OrganizationID,
                ISNULL(@Priority, 100),
                @SeedURL,
                CASE WHEN @ResolvedCareersURL_Clear = 1 THEN NULL ELSE ISNULL(@ResolvedCareersURL, NULL) END,
                CASE WHEN @ExternalATSURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalATSURL, NULL) END,
                CASE WHEN @ATSVendor_Clear = 1 THEN NULL ELSE ISNULL(@ATSVendor, NULL) END,
                ISNULL(@PageClassification, 'Unclassified'),
                ISNULL(@DiscoveryMethod, 'AutoDiscovered'),
                ISNULL(@RobotsPolicyStatus, 'Unknown'),
                CASE WHEN @RobotsLastCheckedAt_Clear = 1 THEN NULL ELSE ISNULL(@RobotsLastCheckedAt, NULL) END,
                CASE WHEN @CrawlDelayMs_Clear = 1 THEN NULL ELSE ISNULL(@CrawlDelayMs, NULL) END,
                ISNULL(@CrawlStatus, 'Pending'),
                ISNULL(@ConsecutiveFailureCount, 0),
                CASE WHEN @LastCrawledAt_Clear = 1 THEN NULL ELSE ISNULL(@LastCrawledAt, NULL) END,
                CASE WHEN @LastSuccessfulCrawlAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSuccessfulCrawlAt, NULL) END,
                CASE WHEN @NextCrawlAfter_Clear = 1 THEN NULL ELSE ISNULL(@NextCrawlAfter, NULL) END,
                CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, NULL) END,
                ISNULL(@IsActive, 1),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwOrganizationJobsPages] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Organization Jobs Pages */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Organization Jobs Pages */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spUpdateOrganizationJobsPage
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR OrganizationJobsPage
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateOrganizationJobsPage]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobsPage];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateOrganizationJobsPage]
    @ID uniqueidentifier,
    @OrganizationID uniqueidentifier = NULL,
    @Priority int = NULL,
    @SeedURL nvarchar(1000) = NULL,
    @ResolvedCareersURL_Clear bit = 0,
    @ResolvedCareersURL nvarchar(1000) = NULL,
    @ExternalATSURL_Clear bit = 0,
    @ExternalATSURL nvarchar(1000) = NULL,
    @ATSVendor_Clear bit = 0,
    @ATSVendor nvarchar(60) = NULL,
    @PageClassification nvarchar(30) = NULL,
    @DiscoveryMethod nvarchar(30) = NULL,
    @RobotsPolicyStatus nvarchar(30) = NULL,
    @RobotsLastCheckedAt_Clear bit = 0,
    @RobotsLastCheckedAt datetimeoffset = NULL,
    @CrawlDelayMs_Clear bit = 0,
    @CrawlDelayMs int = NULL,
    @CrawlStatus nvarchar(30) = NULL,
    @ConsecutiveFailureCount int = NULL,
    @LastCrawledAt_Clear bit = 0,
    @LastCrawledAt datetimeoffset = NULL,
    @LastSuccessfulCrawlAt_Clear bit = 0,
    @LastSuccessfulCrawlAt datetimeoffset = NULL,
    @NextCrawlAfter_Clear bit = 0,
    @NextCrawlAfter datetimeoffset = NULL,
    @LastError_Clear bit = 0,
    @LastError nvarchar(1000) = NULL,
    @IsActive bit = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[OrganizationJobsPage]
    SET
        [OrganizationID] = ISNULL(@OrganizationID, [OrganizationID]),
        [Priority] = ISNULL(@Priority, [Priority]),
        [SeedURL] = ISNULL(@SeedURL, [SeedURL]),
        [ResolvedCareersURL] = CASE WHEN @ResolvedCareersURL_Clear = 1 THEN NULL ELSE ISNULL(@ResolvedCareersURL, [ResolvedCareersURL]) END,
        [ExternalATSURL] = CASE WHEN @ExternalATSURL_Clear = 1 THEN NULL ELSE ISNULL(@ExternalATSURL, [ExternalATSURL]) END,
        [ATSVendor] = CASE WHEN @ATSVendor_Clear = 1 THEN NULL ELSE ISNULL(@ATSVendor, [ATSVendor]) END,
        [PageClassification] = ISNULL(@PageClassification, [PageClassification]),
        [DiscoveryMethod] = ISNULL(@DiscoveryMethod, [DiscoveryMethod]),
        [RobotsPolicyStatus] = ISNULL(@RobotsPolicyStatus, [RobotsPolicyStatus]),
        [RobotsLastCheckedAt] = CASE WHEN @RobotsLastCheckedAt_Clear = 1 THEN NULL ELSE ISNULL(@RobotsLastCheckedAt, [RobotsLastCheckedAt]) END,
        [CrawlDelayMs] = CASE WHEN @CrawlDelayMs_Clear = 1 THEN NULL ELSE ISNULL(@CrawlDelayMs, [CrawlDelayMs]) END,
        [CrawlStatus] = ISNULL(@CrawlStatus, [CrawlStatus]),
        [ConsecutiveFailureCount] = ISNULL(@ConsecutiveFailureCount, [ConsecutiveFailureCount]),
        [LastCrawledAt] = CASE WHEN @LastCrawledAt_Clear = 1 THEN NULL ELSE ISNULL(@LastCrawledAt, [LastCrawledAt]) END,
        [LastSuccessfulCrawlAt] = CASE WHEN @LastSuccessfulCrawlAt_Clear = 1 THEN NULL ELSE ISNULL(@LastSuccessfulCrawlAt, [LastSuccessfulCrawlAt]) END,
        [NextCrawlAfter] = CASE WHEN @NextCrawlAfter_Clear = 1 THEN NULL ELSE ISNULL(@NextCrawlAfter, [NextCrawlAfter]) END,
        [LastError] = CASE WHEN @LastError_Clear = 1 THEN NULL ELSE ISNULL(@LastError, [LastError]) END,
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [Notes] = CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, [Notes]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwOrganizationJobsPages] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwOrganizationJobsPages]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the OrganizationJobsPage table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateOrganizationJobsPage]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateOrganizationJobsPage];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateOrganizationJobsPage
ON [${flyway:defaultSchema}].[OrganizationJobsPage]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[OrganizationJobsPage]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[OrganizationJobsPage] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Organization Jobs Pages */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Organization Jobs Pages */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Organization Jobs Pages
-- Item: spDeleteOrganizationJobsPage
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR OrganizationJobsPage
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteOrganizationJobsPage]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobsPage];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganizationJobsPage]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[OrganizationJobsPage]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Organization Jobs Pages */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganizationJobsPage] TO [cdp_Developer], [cdp_Integration];

/* SQL text to update entity field related entity name field map for entity field ID 22CD19D2-6DD7-4F09-80FE-4FCBD6FBD2A7 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='22CD19D2-6DD7-4F09-80FE-4FCBD6FBD2A7', @RelatedEntityNameFieldMap='PositionChangeEventType';

/* SQL text to update entity field related entity name field map for entity field ID 73662DA5-EA8A-4A00-B351-FE2247F4EC59 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='73662DA5-EA8A-4A00-B351-FE2247F4EC59', @RelatedEntityNameFieldMap='PositionChangeMatchMethod';

/* SQL text to update entity field related entity name field map for entity field ID D4D4D7D9-883A-451B-BFAF-58F59BAC409C */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='D4D4D7D9-883A-451B-BFAF-58F59BAC409C', @RelatedEntityNameFieldMap='Person';

/* SQL text to update entity field related entity name field map for entity field ID E960AA2C-9639-4E7C-A993-3BCA25B10960 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='E960AA2C-9639-4E7C-A993-3BCA25B10960', @RelatedEntityNameFieldMap='PreviousOrganization';

/* SQL text to update entity field related entity name field map for entity field ID 99142215-A964-415A-9FA1-516ED848EB36 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='99142215-A964-415A-9FA1-516ED848EB36', @RelatedEntityNameFieldMap='NewOrganization';

/* Index for Foreign Keys for PersonPositionChangeEvent */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key PositionChangeEventTypeID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeEventTypeID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PositionChangeEventTypeID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeEventTypeID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([PositionChangeEventTypeID]);

-- Index for foreign key PositionChangeMatchMethodID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeMatchMethodID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PositionChangeMatchMethodID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeMatchMethodID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([PositionChangeMatchMethodID]);

-- Index for foreign key ExternalIdentityID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_ExternalIdentityID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'ExternalIdentityID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_ExternalIdentityID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([ExternalIdentityID]);

-- Index for foreign key PersonID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PersonID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PersonID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PersonID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([PersonID]);

-- Index for foreign key PreviousOrganizationID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PreviousOrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'PreviousOrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PreviousOrganizationID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([PreviousOrganizationID]);

-- Index for foreign key NewOrganizationID in table PersonPositionChangeEvent
-- Skipped when the index exists or another unfiltered index already leads with the column.
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_NewOrganizationID'
    AND object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    UNION ALL
    SELECT 1
    FROM sys.indexes i
    WHERE i.object_id = OBJECT_ID('[${flyway:defaultSchema}].[PersonPositionChangeEvent]')
    AND i.has_filter = 0
    AND i.is_disabled = 0
    AND i.is_hypothetical = 0
    AND (
        SELECT COUNT(*)
        FROM sys.index_columns ic
        WHERE ic.object_id = i.object_id
        AND ic.index_id = i.index_id
        AND ic.is_included_column = 0
        AND ((ic.key_ordinal = 1 AND COL_NAME(ic.object_id, ic.column_id) = 'NewOrganizationID'))
    ) = 1
)
CREATE INDEX IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_NewOrganizationID ON [${flyway:defaultSchema}].[PersonPositionChangeEvent] ([NewOrganizationID]);

/* Base View SQL for MJ_BizApps_Common: Person Position Change Events */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: vwPersonPositionChangeEvents
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Person Position Change Events
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  PersonPositionChangeEvent
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPersonPositionChangeEvents]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPersonPositionChangeEvents];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPersonPositionChangeEvents]
AS
SELECT
    p.*,
    mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID.[Name] AS [PositionChangeEventType],
    mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID.[Name] AS [PositionChangeMatchMethod],
    mjBizAppsCommonPerson_PersonID.[DisplayName] AS [Person],
    mjBizAppsCommonOrganization_PreviousOrganizationID.[Name] AS [PreviousOrganization],
    mjBizAppsCommonOrganization_NewOrganizationID.[Name] AS [NewOrganization]
FROM
    [${flyway:defaultSchema}].[PersonPositionChangeEvent] AS p
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[PositionChangeEventType] AS mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID
  ON
    [p].[PositionChangeEventTypeID] = mjBizAppsCommonPositionChangeEventType_PositionChangeEventTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[PositionChangeMatchMethod] AS mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID
  ON
    [p].[PositionChangeMatchMethodID] = mjBizAppsCommonPositionChangeMatchMethod_PositionChangeMatchMethodID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_PersonID
  ON
    [p].[PersonID] = mjBizAppsCommonPerson_PersonID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_PreviousOrganizationID
  ON
    [p].[PreviousOrganizationID] = mjBizAppsCommonOrganization_PreviousOrganizationID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_NewOrganizationID
  ON
    [p].[NewOrganizationID] = mjBizAppsCommonOrganization_NewOrganizationID.[ID]
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwPersonPositionChangeEvents] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Person Position Change Events */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: Permissions for vwPersonPositionChangeEvents
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwPersonPositionChangeEvents] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Person Position Change Events */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spCreatePersonPositionChangeEvent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR PersonPositionChangeEvent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePersonPositionChangeEvent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePersonPositionChangeEvent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePersonPositionChangeEvent]
    @ID uniqueidentifier = NULL,
    @IdempotencyKey nvarchar(150),
    @PositionChangeEventTypeID uniqueidentifier,
    @PositionChangeMatchMethodID uniqueidentifier,
    @ExternalIdentityID_Clear bit = 0,
    @ExternalIdentityID uniqueidentifier = NULL,
    @PersonID uniqueidentifier,
    @PreviousOrganizationID_Clear bit = 0,
    @PreviousOrganizationID uniqueidentifier = NULL,
    @NewOrganizationID_Clear bit = 0,
    @NewOrganizationID uniqueidentifier = NULL,
    @PreviousTitle_Clear bit = 0,
    @PreviousTitle nvarchar(255) = NULL,
    @NewTitle_Clear bit = 0,
    @NewTitle nvarchar(255) = NULL,
    @IsNewTopExecutive bit = NULL,
    @EffectiveDate date,
    @MaxMeaningfulnessScore_Clear bit = 0,
    @MaxMeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulActivityCount int = NULL,
    @Priority nvarchar(20) = NULL,
    @AlertStatus nvarchar(30) = NULL,
    @TaskID_Clear bit = 0,
    @TaskID uniqueidentifier = NULL,
    @StandingOrderSignalID_Clear bit = 0,
    @StandingOrderSignalID nvarchar(150) = NULL,
    @DetectedAt datetimeoffset = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[PersonPositionChangeEvent]
            (
                [ID],
                [IdempotencyKey],
                [PositionChangeEventTypeID],
                [PositionChangeMatchMethodID],
                [ExternalIdentityID],
                [PersonID],
                [PreviousOrganizationID],
                [NewOrganizationID],
                [PreviousTitle],
                [NewTitle],
                [IsNewTopExecutive],
                [EffectiveDate],
                [MaxMeaningfulnessScore],
                [MeaningfulActivityCount],
                [Priority],
                [AlertStatus],
                [TaskID],
                [StandingOrderSignalID],
                [DetectedAt]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @IdempotencyKey,
                @PositionChangeEventTypeID,
                @PositionChangeMatchMethodID,
                CASE WHEN @ExternalIdentityID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalIdentityID, NULL) END,
                @PersonID,
                CASE WHEN @PreviousOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@PreviousOrganizationID, NULL) END,
                CASE WHEN @NewOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@NewOrganizationID, NULL) END,
                CASE WHEN @PreviousTitle_Clear = 1 THEN NULL ELSE ISNULL(@PreviousTitle, NULL) END,
                CASE WHEN @NewTitle_Clear = 1 THEN NULL ELSE ISNULL(@NewTitle, NULL) END,
                ISNULL(@IsNewTopExecutive, 0),
                @EffectiveDate,
                CASE WHEN @MaxMeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MaxMeaningfulnessScore, NULL) END,
                ISNULL(@MeaningfulActivityCount, 0),
                ISNULL(@Priority, 'Medium'),
                ISNULL(@AlertStatus, 'Pending'),
                CASE WHEN @TaskID_Clear = 1 THEN NULL ELSE ISNULL(@TaskID, NULL) END,
                CASE WHEN @StandingOrderSignalID_Clear = 1 THEN NULL ELSE ISNULL(@StandingOrderSignalID, NULL) END,
                ISNULL(@DetectedAt, getutcdate())
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[PersonPositionChangeEvent]
            (
                [IdempotencyKey],
                [PositionChangeEventTypeID],
                [PositionChangeMatchMethodID],
                [ExternalIdentityID],
                [PersonID],
                [PreviousOrganizationID],
                [NewOrganizationID],
                [PreviousTitle],
                [NewTitle],
                [IsNewTopExecutive],
                [EffectiveDate],
                [MaxMeaningfulnessScore],
                [MeaningfulActivityCount],
                [Priority],
                [AlertStatus],
                [TaskID],
                [StandingOrderSignalID],
                [DetectedAt]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @IdempotencyKey,
                @PositionChangeEventTypeID,
                @PositionChangeMatchMethodID,
                CASE WHEN @ExternalIdentityID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalIdentityID, NULL) END,
                @PersonID,
                CASE WHEN @PreviousOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@PreviousOrganizationID, NULL) END,
                CASE WHEN @NewOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@NewOrganizationID, NULL) END,
                CASE WHEN @PreviousTitle_Clear = 1 THEN NULL ELSE ISNULL(@PreviousTitle, NULL) END,
                CASE WHEN @NewTitle_Clear = 1 THEN NULL ELSE ISNULL(@NewTitle, NULL) END,
                ISNULL(@IsNewTopExecutive, 0),
                @EffectiveDate,
                CASE WHEN @MaxMeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MaxMeaningfulnessScore, NULL) END,
                ISNULL(@MeaningfulActivityCount, 0),
                ISNULL(@Priority, 'Medium'),
                ISNULL(@AlertStatus, 'Pending'),
                CASE WHEN @TaskID_Clear = 1 THEN NULL ELSE ISNULL(@TaskID, NULL) END,
                CASE WHEN @StandingOrderSignalID_Clear = 1 THEN NULL ELSE ISNULL(@StandingOrderSignalID, NULL) END,
                ISNULL(@DetectedAt, getutcdate())
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwPersonPositionChangeEvents] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Person Position Change Events */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Person Position Change Events */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spUpdatePersonPositionChangeEvent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR PersonPositionChangeEvent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePersonPositionChangeEvent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePersonPositionChangeEvent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePersonPositionChangeEvent]
    @ID uniqueidentifier,
    @IdempotencyKey nvarchar(150) = NULL,
    @PositionChangeEventTypeID uniqueidentifier = NULL,
    @PositionChangeMatchMethodID uniqueidentifier = NULL,
    @ExternalIdentityID_Clear bit = 0,
    @ExternalIdentityID uniqueidentifier = NULL,
    @PersonID uniqueidentifier = NULL,
    @PreviousOrganizationID_Clear bit = 0,
    @PreviousOrganizationID uniqueidentifier = NULL,
    @NewOrganizationID_Clear bit = 0,
    @NewOrganizationID uniqueidentifier = NULL,
    @PreviousTitle_Clear bit = 0,
    @PreviousTitle nvarchar(255) = NULL,
    @NewTitle_Clear bit = 0,
    @NewTitle nvarchar(255) = NULL,
    @IsNewTopExecutive bit = NULL,
    @EffectiveDate date = NULL,
    @MaxMeaningfulnessScore_Clear bit = 0,
    @MaxMeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulActivityCount int = NULL,
    @Priority nvarchar(20) = NULL,
    @AlertStatus nvarchar(30) = NULL,
    @TaskID_Clear bit = 0,
    @TaskID uniqueidentifier = NULL,
    @StandingOrderSignalID_Clear bit = 0,
    @StandingOrderSignalID nvarchar(150) = NULL,
    @DetectedAt datetimeoffset = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[PersonPositionChangeEvent]
    SET
        [IdempotencyKey] = ISNULL(@IdempotencyKey, [IdempotencyKey]),
        [PositionChangeEventTypeID] = ISNULL(@PositionChangeEventTypeID, [PositionChangeEventTypeID]),
        [PositionChangeMatchMethodID] = ISNULL(@PositionChangeMatchMethodID, [PositionChangeMatchMethodID]),
        [ExternalIdentityID] = CASE WHEN @ExternalIdentityID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalIdentityID, [ExternalIdentityID]) END,
        [PersonID] = ISNULL(@PersonID, [PersonID]),
        [PreviousOrganizationID] = CASE WHEN @PreviousOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@PreviousOrganizationID, [PreviousOrganizationID]) END,
        [NewOrganizationID] = CASE WHEN @NewOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@NewOrganizationID, [NewOrganizationID]) END,
        [PreviousTitle] = CASE WHEN @PreviousTitle_Clear = 1 THEN NULL ELSE ISNULL(@PreviousTitle, [PreviousTitle]) END,
        [NewTitle] = CASE WHEN @NewTitle_Clear = 1 THEN NULL ELSE ISNULL(@NewTitle, [NewTitle]) END,
        [IsNewTopExecutive] = ISNULL(@IsNewTopExecutive, [IsNewTopExecutive]),
        [EffectiveDate] = ISNULL(@EffectiveDate, [EffectiveDate]),
        [MaxMeaningfulnessScore] = CASE WHEN @MaxMeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MaxMeaningfulnessScore, [MaxMeaningfulnessScore]) END,
        [MeaningfulActivityCount] = ISNULL(@MeaningfulActivityCount, [MeaningfulActivityCount]),
        [Priority] = ISNULL(@Priority, [Priority]),
        [AlertStatus] = ISNULL(@AlertStatus, [AlertStatus]),
        [TaskID] = CASE WHEN @TaskID_Clear = 1 THEN NULL ELSE ISNULL(@TaskID, [TaskID]) END,
        [StandingOrderSignalID] = CASE WHEN @StandingOrderSignalID_Clear = 1 THEN NULL ELSE ISNULL(@StandingOrderSignalID, [StandingOrderSignalID]) END,
        [DetectedAt] = ISNULL(@DetectedAt, [DetectedAt]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPersonPositionChangeEvents] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPersonPositionChangeEvents]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PersonPositionChangeEvent table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdatePersonPositionChangeEvent]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdatePersonPositionChangeEvent];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdatePersonPositionChangeEvent
ON [${flyway:defaultSchema}].[PersonPositionChangeEvent]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[PersonPositionChangeEvent]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[PersonPositionChangeEvent] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Person Position Change Events */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Person Position Change Events */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Person Position Change Events
-- Item: spDeletePersonPositionChangeEvent
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR PersonPositionChangeEvent
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePersonPositionChangeEvent]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePersonPositionChangeEvent];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePersonPositionChangeEvent]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[PersonPositionChangeEvent]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Person Position Change Events */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePersonPositionChangeEvent] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for PositionChangeEventType */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: Position Change Event Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: vwPositionChangeEventTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Position Change Event Types
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  PositionChangeEventType
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPositionChangeEventTypes]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPositionChangeEventTypes];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPositionChangeEventTypes]
AS
SELECT
    p.*
FROM
    [${flyway:defaultSchema}].[PositionChangeEventType] AS p
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwPositionChangeEventTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Position Change Event Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: Permissions for vwPositionChangeEventTypes
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwPositionChangeEventTypes] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Position Change Event Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spCreatePositionChangeEventType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR PositionChangeEventType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePositionChangeEventType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePositionChangeEventType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePositionChangeEventType]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Code nvarchar(50),
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @DefaultPriority nvarchar(20) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[PositionChangeEventType]
            (
                [ID],
                [Name],
                [Code],
                [Description],
                [IconClass],
                [DefaultPriority],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DefaultPriority, 'Medium'),
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[PositionChangeEventType]
            (
                [Name],
                [Code],
                [Description],
                [IconClass],
                [DefaultPriority],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, NULL) END,
                ISNULL(@DefaultPriority, 'Medium'),
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwPositionChangeEventTypes] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePositionChangeEventType] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Position Change Event Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePositionChangeEventType] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Position Change Event Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spUpdatePositionChangeEventType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR PositionChangeEventType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePositionChangeEventType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePositionChangeEventType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePositionChangeEventType]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Code nvarchar(50) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @IconClass_Clear bit = 0,
    @IconClass nvarchar(100) = NULL,
    @DefaultPriority nvarchar(20) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[PositionChangeEventType]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Code] = ISNULL(@Code, [Code]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [IconClass] = CASE WHEN @IconClass_Clear = 1 THEN NULL ELSE ISNULL(@IconClass, [IconClass]) END,
        [DefaultPriority] = ISNULL(@DefaultPriority, [DefaultPriority]),
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPositionChangeEventTypes] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPositionChangeEventTypes]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePositionChangeEventType] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PositionChangeEventType table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdatePositionChangeEventType]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdatePositionChangeEventType];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdatePositionChangeEventType
ON [${flyway:defaultSchema}].[PositionChangeEventType]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[PositionChangeEventType]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[PositionChangeEventType] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Position Change Event Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePositionChangeEventType] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Position Change Event Types */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Event Types
-- Item: spDeletePositionChangeEventType
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR PositionChangeEventType
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePositionChangeEventType]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePositionChangeEventType];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePositionChangeEventType]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[PositionChangeEventType]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePositionChangeEventType] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Position Change Event Types */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePositionChangeEventType] TO [cdp_Developer], [cdp_Integration];

/* Index for Foreign Keys for PositionChangeMatchMethod */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

/* Base View SQL for MJ_BizApps_Common: Position Change Match Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: vwPositionChangeMatchMethods
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Position Change Match Methods
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  PositionChangeMatchMethod
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPositionChangeMatchMethods]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPositionChangeMatchMethods];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPositionChangeMatchMethods]
AS
SELECT
    p.*
FROM
    [${flyway:defaultSchema}].[PositionChangeMatchMethod] AS p
GO
GRANT SELECT ON [${flyway:defaultSchema}].[vwPositionChangeMatchMethods] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Position Change Match Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: Permissions for vwPositionChangeMatchMethods
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

GRANT SELECT ON [${flyway:defaultSchema}].[vwPositionChangeMatchMethods] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Position Change Match Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spCreatePositionChangeMatchMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR PositionChangeMatchMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePositionChangeMatchMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePositionChangeMatchMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePositionChangeMatchMethod]
    @ID uniqueidentifier = NULL,
    @Name nvarchar(100),
    @Code nvarchar(50),
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[PositionChangeMatchMethod]
            (
                [ID],
                [Name],
                [Code],
                [Description],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[PositionChangeMatchMethod]
            (
                [Name],
                [Code],
                [Description],
                [IsActive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @Name,
                @Code,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                ISNULL(@IsActive, 1)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwPositionChangeMatchMethods] WHERE [ID] = @__mj_InsertedID
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Position Change Match Methods */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Position Change Match Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spUpdatePositionChangeMatchMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR PositionChangeMatchMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePositionChangeMatchMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePositionChangeMatchMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePositionChangeMatchMethod]
    @ID uniqueidentifier,
    @Name nvarchar(100) = NULL,
    @Code nvarchar(50) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(500) = NULL,
    @IsActive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[PositionChangeMatchMethod]
    SET
        [Name] = ISNULL(@Name, [Name]),
        [Code] = ISNULL(@Code, [Code]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [IsActive] = ISNULL(@IsActive, [IsActive]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPositionChangeMatchMethods] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPositionChangeMatchMethods]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the PositionChangeMatchMethod table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdatePositionChangeMatchMethod]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdatePositionChangeMatchMethod];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdatePositionChangeMatchMethod
ON [${flyway:defaultSchema}].[PositionChangeMatchMethod]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[PositionChangeMatchMethod]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[PositionChangeMatchMethod] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Position Change Match Methods */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Position Change Match Methods */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Position Change Match Methods
-- Item: spDeletePositionChangeMatchMethod
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR PositionChangeMatchMethod
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePositionChangeMatchMethod]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePositionChangeMatchMethod];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePositionChangeMatchMethod]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[PositionChangeMatchMethod]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Position Change Match Methods */

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePositionChangeMatchMethod] TO [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: spCreateRelationship
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Relationship
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateRelationship]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateRelationship];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateRelationship]
    @ID uniqueidentifier = NULL,
    @RelationshipTypeID uniqueidentifier,
    @FromPersonID_Clear bit = 0,
    @FromPersonID uniqueidentifier = NULL,
    @FromOrganizationID_Clear bit = 0,
    @FromOrganizationID uniqueidentifier = NULL,
    @ToPersonID_Clear bit = 0,
    @ToPersonID uniqueidentifier = NULL,
    @ToOrganizationID_Clear bit = 0,
    @ToOrganizationID uniqueidentifier = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(255) = NULL,
    @StartDate_Clear bit = 0,
    @StartDate date = NULL,
    @EndDate_Clear bit = 0,
    @EndDate date = NULL,
    @Status nvarchar(50) = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @IsTopExecutive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Relationship]
            (
                [ID],
                [RelationshipTypeID],
                [FromPersonID],
                [FromOrganizationID],
                [ToPersonID],
                [ToOrganizationID],
                [Title],
                [StartDate],
                [EndDate],
                [Status],
                [Notes],
                [JobFunctionID],
                [SeniorityLevelID],
                [IsTopExecutive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @RelationshipTypeID,
                CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, NULL) END,
                CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, NULL) END,
                CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, NULL) END,
                CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, NULL) END,
                CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                ISNULL(@IsTopExecutive, 0)
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Relationship]
            (
                [RelationshipTypeID],
                [FromPersonID],
                [FromOrganizationID],
                [ToPersonID],
                [ToOrganizationID],
                [Title],
                [StartDate],
                [EndDate],
                [Status],
                [Notes],
                [JobFunctionID],
                [SeniorityLevelID],
                [IsTopExecutive]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @RelationshipTypeID,
                CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, NULL) END,
                CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, NULL) END,
                CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, NULL) END,
                CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, NULL) END,
                CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, NULL) END,
                CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, NULL) END,
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                ISNULL(@IsTopExecutive, 0)
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwRelationships] WHERE [ID] = @__mj_InsertedID
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] TO [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Relationships */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateRelationship] TO [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Relationships */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Relationships
-- Item: spUpdateRelationship
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Relationship
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateRelationship]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationship];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateRelationship]
    @ID uniqueidentifier,
    @RelationshipTypeID uniqueidentifier = NULL,
    @FromPersonID_Clear bit = 0,
    @FromPersonID uniqueidentifier = NULL,
    @FromOrganizationID_Clear bit = 0,
    @FromOrganizationID uniqueidentifier = NULL,
    @ToPersonID_Clear bit = 0,
    @ToPersonID uniqueidentifier = NULL,
    @ToOrganizationID_Clear bit = 0,
    @ToOrganizationID uniqueidentifier = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(255) = NULL,
    @StartDate_Clear bit = 0,
    @StartDate date = NULL,
    @EndDate_Clear bit = 0,
    @EndDate date = NULL,
    @Status nvarchar(50) = NULL,
    @Notes_Clear bit = 0,
    @Notes nvarchar(MAX) = NULL,
    @JobFunctionID_Clear bit = 0,
    @JobFunctionID uniqueidentifier = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @IsTopExecutive bit = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Relationship]
    SET
        [RelationshipTypeID] = ISNULL(@RelationshipTypeID, [RelationshipTypeID]),
        [FromPersonID] = CASE WHEN @FromPersonID_Clear = 1 THEN NULL ELSE ISNULL(@FromPersonID, [FromPersonID]) END,
        [FromOrganizationID] = CASE WHEN @FromOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@FromOrganizationID, [FromOrganizationID]) END,
        [ToPersonID] = CASE WHEN @ToPersonID_Clear = 1 THEN NULL ELSE ISNULL(@ToPersonID, [ToPersonID]) END,
        [ToOrganizationID] = CASE WHEN @ToOrganizationID_Clear = 1 THEN NULL ELSE ISNULL(@ToOrganizationID, [ToOrganizationID]) END,
        [Title] = CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, [Title]) END,
        [StartDate] = CASE WHEN @StartDate_Clear = 1 THEN NULL ELSE ISNULL(@StartDate, [StartDate]) END,
        [EndDate] = CASE WHEN @EndDate_Clear = 1 THEN NULL ELSE ISNULL(@EndDate, [EndDate]) END,
        [Status] = ISNULL(@Status, [Status]),
        [Notes] = CASE WHEN @Notes_Clear = 1 THEN NULL ELSE ISNULL(@Notes, [Notes]) END,
        [JobFunctionID] = CASE WHEN @JobFunctionID_Clear = 1 THEN NULL ELSE ISNULL(@JobFunctionID, [JobFunctionID]) END,
        [SeniorityLevelID] = CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, [SeniorityLevelID]) END,
        [IsTopExecutive] = ISNULL(@IsTopExecutive, [IsTopExecutive]),
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwRelationships] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwRelationships]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Relationship table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateRelationship]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateRelationship];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateRelationship
ON [${flyway:defaultSchema}].[Relationship]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Relationship]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Relationship] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Relationships */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateRelationship] TO [cdp_Developer], [cdp_Integration];

/* SQL text to insert 13 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '6e62241d-a177-453c-9f80-9b71d14d8875' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'Organization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '6e62241d-a177-453c-9f80-9b71d14d8875',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'Organization',
            'Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'd814dc5a-2cc3-4fdf-b91f-84ccf681b01a' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'JobFunction')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'd814dc5a-2cc3-4fdf-b91f-84ccf681b01a',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'JobFunction',
            'Job Function',
            NULL,
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c0a2db9d-cd2e-44d0-84c8-f92ca9778ec4' OR (EntityID = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND Name = 'SeniorityLevel')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c0a2db9d-cd2e-44d0-84c8-f92ca9778ec4',
            'E79DE5F8-655A-4677-8AE9-457EA641C54F', -- Entity: MJ_BizApps_Common: Organization Job Postings
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F'),
            'SeniorityLevel',
            'Seniority Level',
            NULL,
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '192e9939-3389-40f6-a5a5-d0d7e9087ae2' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'ExternalIdentityType')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '192e9939-3389-40f6-a5a5-d0d7e9087ae2',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'ExternalIdentityType',
            'External Identity Type',
            NULL,
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '017d83b7-6e74-4d22-a13f-4d16156526b3' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'Person')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '017d83b7-6e74-4d22-a13f-4d16156526b3',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'Person',
            'Person',
            NULL,
            'nvarchar',
            500,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '6f9777d1-cb7c-4786-bfa7-36dca605645a' OR (EntityID = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND Name = 'Organization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '6f9777d1-cb7c-4786-bfa7-36dca605645a',
            'D01125CE-0CD2-46EC-BB47-47190C32D31C', -- Entity: MJ_BizApps_Common: External Identities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C'),
            'Organization',
            'Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '8811dfcf-1576-4e91-b40c-cb0a79147cdb' OR (EntityID = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND Name = 'Organization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '8811dfcf-1576-4e91-b40c-cb0a79147cdb',
            'B354A808-15A3-4A7A-B58A-51B48BF1A37A', -- Entity: MJ_BizApps_Common: Organization Job Crawl Runs
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A'),
            'Organization',
            'Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'bdb133e8-1fb0-4927-a41b-b9c55d951b3b' OR (EntityID = 'A7F61B5A-D95A-46CD-A56F-E42938910805' AND Name = 'Organization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'bdb133e8-1fb0-4927-a41b-b9c55d951b3b',
            'A7F61B5A-D95A-46CD-A56F-E42938910805', -- Entity: MJ_BizApps_Common: Organization Jobs Pages
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'A7F61B5A-D95A-46CD-A56F-E42938910805'),
            'Organization',
            'Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'a44c3e70-6243-4237-96c5-166b1fbb9110' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PositionChangeEventType')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'a44c3e70-6243-4237-96c5-166b1fbb9110',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PositionChangeEventType',
            'Position Change Event Type',
            NULL,
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'daa2f103-582f-4648-bee1-c901548e6444' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PositionChangeMatchMethod')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'daa2f103-582f-4648-bee1-c901548e6444',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PositionChangeMatchMethod',
            'Position Change Match Method',
            NULL,
            'nvarchar',
            200,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '39c42515-8925-4097-a732-38cada9b4fc0' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'Person')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '39c42515-8925-4097-a732-38cada9b4fc0',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'Person',
            'Person',
            NULL,
            'nvarchar',
            500,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '7f09994b-fc69-46d4-85aa-5c395ac7eace' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'PreviousOrganization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '7f09994b-fc69-46d4-85aa-5c395ac7eace',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'PreviousOrganization',
            'Previous Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '3d14f729-35fd-4aa3-978f-bc59f740fb2d' OR (EntityID = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND Name = 'NewOrganization')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '3d14f729-35fd-4aa3-978f-bc59f740fb2d',
            '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', -- Entity: MJ_BizApps_Common: Person Position Change Events
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42'),
            'NewOrganization',
            'New Organization',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;

/* SQL text to sync entity indexes (16 added, 0 updated, 0 removed) */
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '2e89c6c5-6461-4e64-b5e1-d8d2952b493f', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_ExternalIdentityID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_ExternalIdentityID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8bb3acd1-eb2c-4a25-b786-7c5101111f89', ei.[ID], 'FE7BE02A-E984-4219-8D46-A4E04D5145DC', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_ExternalIdentityID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'be1fb678-1157-4392-8e59-64f6f8466256', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_NewOrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_NewOrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '8f47ce95-8453-4dfb-b281-11f2ce9088b9', ei.[ID], '99142215-A964-415A-9FA1-516ED848EB36', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_NewOrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd9b674d4-e323-44e6-8d2e-f5d1d436389c', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '571e809b-8277-4a29-8833-70534f83a0f3', ei.[ID], 'D4D4D7D9-883A-451B-BFAF-58F59BAC409C', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'a2299194-4230-46fe-bd40-0969925b7edb', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeEventTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeEventTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b2e91739-fb5b-4fab-ab4d-aefadc5a37f7', ei.[ID], '22CD19D2-6DD7-4F09-80FE-4FCBD6FBD2A7', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeEventTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '3ec2d3e5-937f-4463-94ab-12b00591acad', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeMatchMethodID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeMatchMethodID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '47f85924-5406-4351-84a7-68eb9607046c', ei.[ID], '73662DA5-EA8A-4A00-B351-FE2247F4EC59', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PositionChangeMatchMethodID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '832e6f33-b80a-4fd7-b708-2f9bf3912118', '3F3067AE-81F8-4D1C-8EEB-E8665E156C42', 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PreviousOrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PreviousOrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '5521e13b-af4f-4b3f-9296-9a46037b7120', ei.[ID], 'E960AA2C-9639-4E7C-A993-3BCA25B10960', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = '3F3067AE-81F8-4D1C-8EEB-E8665E156C42' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_PersonPositionChangeEvent_PreviousOrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '00a4dcff-73ae-4d71-8fe3-03a1e1c23ca0', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'ddfe3f4e-d23c-4634-b9dc-812967804ad2', ei.[ID], '4472887B-8BC9-42EA-849C-105AF98DD6F4', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'b2cd7f86-4037-428b-839a-9af153f688ff', 'B354A808-15A3-4A7A-B58A-51B48BF1A37A', 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationJobsPageID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationJobsPageID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'b938b556-13ef-4655-904b-121452d8e5f8', ei.[ID], '33A9B9C0-9470-4085-BA52-FDF5FFD4B8E4', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'B354A808-15A3-4A7A-B58A-51B48BF1A37A' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobCrawlRun_OrganizationJobsPageID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '4aa9a37f-d3a5-4887-944d-fe6b556ec007', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'IDX_AUTO_MJ_FKEY_ExternalIdentity_ExternalIdentityTypeID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_ExternalIdentityTypeID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '042e0c34-4d2a-46c4-92cd-e303f946de29', ei.[ID], '358C05C8-C3E0-42D4-966C-9747CA51BF89', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_ExternalIdentityTypeID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '727b33a8-fa25-4cd5-804a-b83461291aa3', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'IDX_AUTO_MJ_FKEY_ExternalIdentity_OrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_OrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '36b44016-c9de-4073-b490-fb372cabdfe8', ei.[ID], '214F3F69-2CB6-4ABC-9344-F0D94820243E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '598d2e4e-f0f5-4d94-8fd4-2954895f8ad7', 'D01125CE-0CD2-46EC-BB47-47190C32D31C', 'IDX_AUTO_MJ_FKEY_ExternalIdentity_PersonID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_PersonID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '2b30854a-0a54-4444-a7e0-f303f41f150c', ei.[ID], '57C69789-38CE-4985-BE0A-6C67B45E1C85', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'D01125CE-0CD2-46EC-BB47-47190C32D31C' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_ExternalIdentity_PersonID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'f9c907a4-10a5-4b7e-892c-58ffcb2dca1e', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_JobFunctionID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_JobFunctionID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '1046b6e4-560d-4659-8812-9b804d8ddbc0', ei.[ID], '9295048E-A131-4E3D-A5F3-5DE19B8836EA', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_JobFunctionID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '29c08e3c-e4e3-493c-8271-a74e93d421bd', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '4c9e0605-771b-4dcf-ace7-6ce0c3aef52a', ei.[ID], '736E1E54-C329-4385-ADD8-1C146D2320E5', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd0152510-07d0-4b3e-b075-f829f6d8f831', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationJobsPageID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationJobsPageID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT 'c82d6c6c-41dd-4b85-93c7-d3013217cca5', ei.[ID], 'D1932D59-301B-416F-8A29-733392E80C5E', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_OrganizationJobsPageID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT '60064f50-c805-427e-89bb-55b2312d6013', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_RepostOfJobPostingID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_RepostOfJobPostingID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '568c9d1d-6845-4ce7-abbe-4126de2bdf06', ei.[ID], '23ECA1D9-5699-4CED-A631-E6382D57391F', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_RepostOfJobPostingID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);
INSERT INTO [${mjSchema}].[EntityIndex] ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description]) SELECT 'd73dbf1f-4223-446f-b375-fe527716b3ca', 'E79DE5F8-655A-4677-8AE9-457EA641C54F', 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_SeniorityLevelID', 'BTree', 'NONCLUSTERED', 0, 0, 0, NULL, 0, 'CodeGen', 'Active', NULL WHERE NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndex] existing WHERE existing.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND existing.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_SeniorityLevelID');
INSERT INTO [${mjSchema}].[EntityIndexField] ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection]) SELECT '421cd620-71c7-4085-8f85-1f2e9a24b06f', ei.[ID], '04BE38A3-6AB7-4FCD-942B-1BE8DB00DBCC', NULL, 1, 'Key', 'ASC' FROM [${mjSchema}].[EntityIndex] ei WHERE ei.[EntityID] = 'E79DE5F8-655A-4677-8AE9-457EA641C54F' AND ei.[Name] = 'IDX_AUTO_MJ_FKEY_OrganizationJobPosting_SeniorityLevelID' AND ei.[Status] = 'Active' AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1);


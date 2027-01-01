# External Identities, Hiring Signals & Position Change Alerts

BizApps Common (`__mj_BizAppsCommon`) ships three foundational intelligence capabilities built with full SQL Server 2022 and PostgreSQL 16+ parity:

1. **Metadata-Driven External Identity Registry** (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy)
2. **Organization Job Posting Crawler** (`OrganizationJobsPage`, `OrganizationJobPosting`, `OrganizationJobCrawlRun`, `OrganizationJobCrawlerService`)
3. **Position Change Detection & Warmth-Gated Alerts** (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, `PositionChangeEvaluator`)

---

## 1. External Identities (`ExternalIdentityType` & `ExternalIdentity`)

### Schema Design

- **`ExternalIdentityType`**: Metadata-driven registry of external providers seeded via `metadata/external-identity-types/` (`Apollo`, `LinkedIn`). Each row declares `Code`, `DriverClass`, `BaseURL`, `IconClass`, and `IsActive`.
- **`ExternalIdentity`**: Links a single party (`PersonID` XOR `OrganizationID`, enforced by `CK_ExternalIdentity_SingleParty`) to an external provider identifier (`ExternalID`), optional `ExternalURL`, `MatchStatus` (`Matched`, `NeedsReview`, `Rejected`), `MatchConfidence` (`0.0000..1.0000`), `LastEnrichedAt`, and valid `RawMetadataJSON`.
- **Filtered Unique Indexes**: `UQ_ExternalIdentity_Matched_Person` and `UQ_ExternalIdentity_Matched_Organization` guarantee that at most one `Matched` person or organization owns a given `(ExternalIdentityTypeID, ExternalID)` pair while still allowing multiple `NeedsReview` or `Rejected` candidates.

### `BaseExternalIdentity` Driver Hierarchy

`@mj-biz-apps/common-entities` defines `BaseExternalIdentity` registered through `MJGlobal.Instance.ClassFactory` (`@RegisterClass`):

- `ApolloExternalIdentityDriver` (`DriverClass = "ApolloExternalIdentityDriver"`) — normalizes Apollo IDs and `app.apollo.io` URLs, builds canonical `#/people/<id>` and `#/organizations/<id>` profile URLs, builds record-opening targets, and exposes a `Refresh()` enrichment hook.
- `LinkedInExternalIdentityDriver` (`DriverClass = "LinkedInExternalIdentityDriver"`) — hostname-validated, percent-decoded `/in/<slug>` (Person) and `/company/<slug>` or `/school/<slug>` (Organization) normalization and URL construction.
- `ResolveExternalIdentityDriver(driverClassOrType)` — resolves any registered driver cleanly from `ExternalIdentityType.DriverClass` without instantiating the abstract base class on unknown keys.
- `CommonExternalIdentityEntityStore` (`@mj-biz-apps/common-server`) — strongly-typed `CommonExternalIdentityStore` bridging `CommonApolloMoverSyncAdapter` directly to the normalized `ExternalIdentity` + `ExternalIdentityType` tables.

---

## 2. Organization Job Posting Crawler (`OrganizationJobsPage`, `OrganizationJobPosting`, `OrganizationJobCrawlRun`)

### Schema Design

- **`OrganizationJobsPage`**: Tracks monitored careers pages per organization ordered by `Priority INT NOT NULL DEFAULT (100)` (lower = higher priority), including `SeedURL`, `ResolvedCareersURL`, `ExternalATSURL`, `ATSVendor`, `PageClassification`, `DiscoveryMethod`, RFC 9309 `RobotsPolicyStatus` + `CrawlDelayMs`, and `CrawlStatus`.
- **`OrganizationJobPosting`**: Stores observed postings with real foreign keys `JobFunctionID` → `JobFunction(ID)` and `SeniorityLevelID` → `SeniorityLevel(ID)` (reusing BizApps Common's shared job-title taxonomy and `JobFunctionSeniorityInferProcessor`), `IsExecutiveRole`, `IsTopExecutiveRole`, SHA-256 `ContentHash` and `SignalFingerprint`, `ConsecutiveMissCount`, `RepostOfJobPostingID` (guarded by `CK_OrganizationJobPosting_NoSelfRepost`), `RepostCount`, and member job board suspicion fields.
- **`OrganizationJobCrawlRun`**: Audit log per page crawl correlated by `BatchID`, tracking `PagesFetched`, `RobotsBlockedCount`, `ExternalHopsUsed`, `PostingsObserved`, `PostingsOpened`, `PostingsReposted`, `PostingsClosed`, `MemberBoardFilteredCount`, and `EligibleForMissIncrement`.

### Crawler Guards (`OrganizationJobCrawlerService`)

1. **3-Layer Member Job Board Filter**:
   - **Layer 1 (`EvaluateURLMemberJobBoardRisk`)**: Flags known multi-employer association job board platforms (e.g., YourMembership/YMCareers, Boxwood, WebScribble, Naylor, Madgex, JobTarget) and member job board URL paths while allowing first-party organization domains and single-org ATS portals (Greenhouse, Lever, Workday, iCIMS, Ashby, BambooHR, etc.).
   - **Layer 2 (`EvaluatePageMemberJobBoardRisk`)**: Detects multi-employer CTAs (`Post a Job`, `Employer Login`, `Job Board Pricing`, `Featured Employers`) and multi-employer posting diversity, quarantining the page (`PageClassification = 'MemberJobBoard'`, `CrawlStatus = 'QuarantinedMemberBoard'`).
   - **Layer 3 (`EvaluatePostingMemberJobBoardRisk`)**: Verifies each posting's `EmployerNameExtracted` and host against target `Organization.Name`, `LegalName`, acronym, and `Website` domain, filtering third-party member listings.
2. **2-Miss Close Guard (`ReconcileObservedPostings`)**: Only increments `ConsecutiveMissCount` on runs where `EligibleForMissIncrement = true`. A single miss keeps `Status = 'Open'`; re-observation resets `ConsecutiveMissCount = 0`; a second consecutive eligible miss closes the posting with `ClosedAt` and `CloseReason = 'TwoConsecutiveMisses'` (enforced at the database level by `CK_OrganizationJobPosting_ClosedInvariants`).
3. **180-Day Repost Linking**: Newly observed postings matching a previously `Closed` posting for the same `OrganizationID` by `ExternalPostingKey` or `SignalFingerprint` within `REPOST_LINKING_WINDOW_DAYS` (180 days) link `RepostOfJobPostingID` and increment `RepostCount`.
4. **Shared Job-Title Classification**: Ships `metadata/prompts/.organization-job-posting-classification-prompt.json` and `metadata/record-processes/.organization-job-posting-classification-pipeline.json` reusing `JobFunctionSeniorityInferProcessor`, plus a deterministic offline fallback `ClassifyJobPostingTitleDeterministic` aligned to the exact same `JobFunction`, `SeniorityLevel`, and `IsTopExecutiveRole` rubric.

---

## 3. Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`)

### Schema Design

- **`PositionChangeEventType`**: Seeded via `metadata/position-change-event-types/` with `MovedOrganization` (`High`), `ChangedTitle` (`Medium`), and `NewTopExecutive` (`Critical`).
- **`PositionChangeMatchMethod`**: Vendor-neutral lookup seeded via `metadata/position-change-match-methods/` with `ExternalIdentity`, `Email`, `HistoricalEmail`, and `Manual`.
- **`PersonPositionChangeEvent`**: Idempotent transition log (`UQ_PersonPositionChangeEvent_IdempotencyKey`) with FKs to `PositionChangeEventType`, `PositionChangeMatchMethod`, `ExternalIdentity` (`ExternalIdentityID`), `Person`, `PreviousOrganizationID`, and `NewOrganizationID`, plus warmth metrics (`MaxMeaningfulnessScore`, `MeaningfulActivityCount`), `Priority`, `AlertStatus`, and consumer-blind soft references (`TaskID`, `StandingOrderSignalID`).

### Warmth Gate (`PositionChangeEvaluator`)

- Performs an RLS-safe two-step entity read (`ActivityLink` → `Activity` with `ResultType: 'simple'`, `CacheLocal: false`, batched via `RunViews`) over the configurable lookback window (default `365` days) to aggregate `Activity.MeaningfulnessScore`.
- Transitions whose person fails the warmth gate (`MaxMeaningfulnessScore < 3.0` or `MeaningfulActivityCount < 1`, unless explicitly bypassed via `BypassWarmthGateForNewTopExecutive`) are recorded with `AlertStatus = 'Suppressed'`.
- Warm transitions are recorded as `Pending` (or `TaskCreated` when an optional host-injected `AlertDispatcher` returns a `TaskID` / `StandingOrderSignalID`), keeping BizApps Common completely consumer-blind.
- `PositionChangeEvaluator.CreateEmployerMoveListener()` plugs directly into `CommonApolloMoverSyncAdapterConfig.OnPersonEmployerMoved`.

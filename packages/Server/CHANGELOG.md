# @mj-biz-apps/common-server

## 7.2.0

### Minor Changes

- 4bdd835: Add additive `Activity.ICalUID` (`NVARCHAR(255) NULL` / `VARCHAR(255) NULL`, historical backfill, and unique filtered index `UQ_Activity_ICalUID_StartedAt`) across SQL Server and PostgreSQL, canonicalize `ICalUID` across ORM and stored procedures, upgrade `ActivitySyncEngine` / `MSGraphCalendarSyncProvider` / `ActivityWriter` / `DatabaseConsentStore` to deduplicate calendar activities across multiple internal mailboxes by `ICalUID` (with recurring occurrence disambiguation and fallback to provider `ExternalID` when `ICalUID` is absent), and expose consumer-blind `ProjectMeetingToActivityTimeline(...)` for downstream apps to project customer-facing meetings onto the CRM Activity timeline with `ICalUID` deduplication, visibility enforcement, and withdrawal-safe enrichment.
- db02a5e: Add opt-in one-way User & Employee to Person synchronization (`UserEmployeePersonSyncService`, on-demand `Common.SyncUsersAndEmployeesToPeople` Action with `DryRun` preview and conflict-safe reporting, and a `Disabled`-by-default hourly Scheduled Job) plus dual-DB `Activity.MeaningfulnessScore` (0-5 CHECK-constrained `DECIMAL(3,2)` / `NUMERIC(3,2)`), `MeaningfulnessScoredAt`, and non-PII `MeaningfulnessReason` columns with regenerated entity/GraphQL types, `ActivityMeaningfulnessInferProcessor` privacy sanitizer, and a one-click-enable Knowledge Hub Feature Pipeline (`Activity Meaningfulness Scoring`).
- 57aaa7d: Add dual-dialect (SQL Server + PostgreSQL) schema, declarative metadata, CodeGen entities/resolvers/forms, and server engines for External Identities (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy with `ApolloExternalIdentityDriver` and `LinkedInExternalIdentityDriver`, and `CommonExternalIdentityEntityStore`), Association / Organization Job Posting Crawler (`OrganizationJobsPage` with `Priority`, `OrganizationJobPosting` wired to `JobFunctionID`/`SeniorityLevelID` and shared Feature Pipeline classification, `OrganizationJobCrawlRun`, and `OrganizationJobCrawlerService` with 3-layer member job board filter, 2-miss close guard, and 180-day repost linking), and Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, and `PositionChangeEvaluator` wired to the `Activity.MeaningfulnessScore` warmth gate).
- 804ef06: Migrate Job Function and Seniority classification to first-class MemberJunction Feature Pipelines (`Job Function and Seniority Derivation` on `MJ_BizApps_Common: People` and `Relationship Job Function and Seniority Derivation` on `MJ_BizApps_Common: Relationships`). Both pipelines use dynamic database-backed `lookup` constraints rendered via `{{ ConstraintBlock }}`, prompt-injection-resistant system/user message separation (`Context.RecordAsUserMessage`), per-output confidence floors (`MinConfidence: 0.5` on `JobFunctions`, `JobFunction`, and `SeniorityLevel`), checksum watermarking (`WatermarkStrategy: 'Checksum'`, `SkipUnchanged: true`) so title changes are detected on subsequent pipeline runs while unchanged titles are skipped, deterministic inference (`Temperature: 0`, `Seed: 42`), title-keyed deduplicating feature value caching, and golden-set activation gates (`EVAL-COMMON-0001` and `EVAL-COMMON-0002`). Registers `JobFunctionSeniorityInferProcessor` in `@mj-biz-apps/common-server` to enforce pre-cache structural validation (fail-closed lookup checks, non-empty `SeniorityLevel`, unique normalized `JobFunctionID`s, complete child items, deterministic `Sequence` ordering, secondary confidence pruning, and sub-floor `< 0.5` abstention invariants for `"Unknown"` seniority and `null` job functions). Adds `Education & Training` to `JobFunction`, `Unknown` (`Sequence: 0`) to `SeniorityLevel`, child-row reconciliation stamping `Source='Derived'` on `PersonJobFunction`, and a dual-engine (SQL Server + PostgreSQL) idempotent row-provenance-gated data migration restamping legacy pipeline-created `PersonJobFunction` rows (verified via non-dry-run `writeBack.createdChildIDs`) without transferring ownership of manual assignments.
- 7c35e1f: Require MJ 6.3.0-edge.8 for temporary PostgreSQL schema grants on managed hosts. Use lowercase migration history on new PostgreSQL installations.

  Add opt-in, rule-set-scoped phrase redaction for Activity Sync. Withdrawal now clears derived scores and scrubs Record Change payloads, including earlier withdrawals. The server reserves the `withdrawn:` prefix for consent withdrawals. Pause Activity writes and sync until the updated server, worker and migrations are all deployed.

- ebc0f45: Add canonical `common.person.professional` and `common.organization.profile` Record Digest Types, declarative source metadata, and core `bizapps-common` Record Digest source providers (`common.person.relationships`, `common.party.activities`, `common.org.people`, `common.org.relationships`) with RLS/FLS enforcement and hard execution budgets.
- 86b3567: Add structured `Relationship.IsTopExecutive` classification and generic mover-safe enrichment sync adapter:

  - Add additive `Relationship.IsTopExecutive BIT NOT NULL DEFAULT (0)` column with paired SQL Server and PostgreSQL migrations, view refreshes (`vwRelationshipsGenerated` + `vwRelationships`), CRUD procedure updates, and generated ORM/GraphQL schema types.
  - Extend the Relationship Job Function & Seniority Feature Pipeline (`818BCBB4-36DB-4CB8-A959-E7A68748C537`) prompt, output mapping, pre-cache validator (`JobFunctionSeniorityInferProcessor`), and golden-set test suite (`EVAL-COMMON-0002`, expanded with 28 new positive/negative `IsTopExecutive` edge cases to 64 total cases).
  - Export `CommonApolloMoverSyncAdapter` bridging MemberJunction's `ApolloPersonSyncEngine` (`IApolloPersonStoreAdapter`) to BizApps Common's `Person`, `Organization`, `Relationship`, `ContactMethod`, and optional multi-provider `PersonExternalIdentity` entities, with mover-safe end-dating (`Status = 'Ended'`), historical email preservation, and a structured `OnPersonEmployerMoved` hook carrying `{ personId, originOrganizationId, destinationOrganizationId, newRelationshipId, jobFunctionCode, seniorityLevelCode, isTopExecutive }`.

### Patch Changes

- 832022d: Harden repository and CI guards: reject exact own-package version pins (#342), allow `refs/tags/` expressions and catch REST merges in `check-release-pushes` (#339, #334), reject shallow clones, `.mj-sync.json` defaults drift, and boilerplate-only seeds in `check-release-seed-cadence` (#337, #336, #335), remove unused `simple-git` devDependency (#332), tighten nested-delete and layered-view unit guards (#328, #325), and add local `lint:entityfield-sequence` / `lint:no-prune` scripts (#322).
- 64e7c3c: Add Axis 5 `BaseInboxMessageAction` plugins (`LinkMessageToPersonAction`, `LinkMessageToOrganizationAction`, `LogPersonCommunicationAction`) registered via `LoadBizAppsCommonServer()` so MJ Inbox automatically offers 1-click Person/Organization linking and explicit-consent CRM timeline logging strictly under the caller's `ContextUser`.
- f02d45a: Add `Common: Activity Sync Failed` notification type metadata under `metadata/notification-types/` (`DefaultPriority: "High"`, `DefaultNeedsAction: true`, `WrapInBrandKit: true`) and wire `ActivitySyncEngine` to emit failure alerts via `@memberjunction/notifications` (`NotificationEngine`) on auth/credential expiration or consecutive sync failures to the connection owner and active integration administrators. Passes forward-compatible Wave 4 Unified Inbox fields (`priority`, `needsAction`, `sourceApplicationId`, `resourceEntityName`, `resourceRecordId`, `resourceConfiguration`), deduplicates against open alerts, auto-stamps `ActionCompletedAt` safely (guarded by `EntityInfo.Fields` inspection) when a failing connection recovers to healthy, and isolates all notification errors from sync error handling.
- ad8c9f3: Scrub internal, customer, and personal references from package sources, tests, prototypes, and changelogs, replacing fixture domains, identities, and example tags with generic neutral examples (no runtime behavior change).
- Updated dependencies [4bdd835]
- Updated dependencies [6be0e57]
- Updated dependencies [832022d]
- Updated dependencies [4b46600]
- Updated dependencies [c994cfb]
- Updated dependencies [db02a5e]
- Updated dependencies [57aaa7d]
- Updated dependencies [0e8c78a]
- Updated dependencies [5fcfd2a]
- Updated dependencies [804ef06]
- Updated dependencies [7c35e1f]
- Updated dependencies [f02d45a]
- Updated dependencies [55ed76d]
- Updated dependencies [5655f02]
- Updated dependencies [ad8c9f3]
- Updated dependencies [86b3567]
  - @mj-biz-apps/common-entities@7.2.0
  - @mj-biz-apps/common-activity-sync@7.2.0
  - @mj-biz-apps/common-core-entities-server@7.2.0
  - @mj-biz-apps/common-actions@7.2.0

## 7.1.0

### Patch Changes

- Updated dependencies [f1e0705]
- Updated dependencies [d99d45c]
- Updated dependencies [a392074]
- Updated dependencies [8c5a24f]
  - @mj-biz-apps/common-entities@7.1.0
  - @mj-biz-apps/common-activity-sync@7.1.0
  - @mj-biz-apps/common-actions@7.1.0
  - @mj-biz-apps/common-core-entities-server@7.1.0

## 7.0.2

### Patch Changes

- Updated dependencies [1ddb837]
  - @mj-biz-apps/common-activity-sync@7.0.2
  - @mj-biz-apps/common-actions@7.0.2
  - @mj-biz-apps/common-core-entities-server@7.0.2
  - @mj-biz-apps/common-entities@7.0.2

## 7.0.1

### Patch Changes

- Updated dependencies [cebfde3]
  - @mj-biz-apps/common-activity-sync@7.0.1
  - @mj-biz-apps/common-actions@7.0.1
  - @mj-biz-apps/common-core-entities-server@7.0.1
  - @mj-biz-apps/common-entities@7.0.1

## 7.0.0

### Minor Changes

- 10178ae: Add additive, nullable `Activity.ArtifactID` foreign key referencing `[__mj].[Artifact]([ID])` with filtered nonclustered index `IDX_AUTO_MJ_FKEY_Activity_ArtifactID` (`WHERE [ArtifactID] IS NOT NULL`) and deterministic PostgreSQL `.pg.sql` parity (`split-bake v1`), establishing `Common.Activity` as a Category B Hybrid Spine. Preserves `<2s` frictionless quick capture (`ArtifactID = NULL`, zero auto-created Artifacts) while adding opt-in linked MJ Doc hydration, badges, picker/expand/unlink UI components (`<bizapps-activity-composer>`, `<bizapps-activity-artifact-badge>`, `<bizapps-activity-artifact-section>`), OpenApp v3 `<mj-page-layout>` resource parity, dual-DBMS cross-stack integration tests, and the MJ Docs vs. MJ: Comments vs. Quick Notes rubric.
- 28c2964: Add the `Common Directory & Activity` Chief of Staff skill under `metadata/chief-of-staff-skills/`, granted to `@lookup:MJ: AI Agents.Name=Chief of Staff` and bound to `Common.GetPartySignals` and `Common.LogActivity`, along with metadata integrity and two-user RLS isolation tests.
- 47f3d0a: Bind RLS-safe core `Get Records` and `Get Record` actions to the `Common Directory & Activity` Chief of Staff skill so live executive directory briefings can query `MJ_BizApps_Common` entities under the calling user's permissions.
- f03d4cf: Fix SQL Server `Msg 10609` in `V202612080900` by filtering `IDX_ActivityLink_EntityID_RecordUUID` on `[EntityID] IS NOT NULL` (and matching PostgreSQL parity on `"EntityID" IS NOT NULL`) instead of the persisted computed `RecordUUID` column, and regenerate `Common: Accessible Activities` RLS filter metadata against MJ's updated `GeneratePolymorphicAttachmentFilter` (`UserEffectivePrincipal` materialization, canonical template hash `92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a`).
- fcbf813: Implement Record Access Slice 5A for `bizapps-common`: `MaintainClosure` triggers and backfill on `Person.SupervisorPersonID`, `Organization.ParentID`, and `Activity.ParentActivityID`; persisted/stored computed `RecordUUID` on `ActivityLink`; `User <-> Person <-> Organization` `PrincipalGroupMember` sync; declarative `EntityAccessPolicy` metadata; template-generated `Native / Native` RLS filters on `Activity` and `ActivityLink`; and atomic backfill-before-flip to `RecordAccessModel = 'RecordGrant'`.

### Patch Changes

- 5d31be6: Expose persisted computed `RecordUUID` read-only GraphQL field on `mjBizAppsCommonActivityLink_` matching the `EntityField` metadata added in PR #528.
- 3309e4b: Complete Epic 1b limits sweep, typed limits configuration resolvers (`limits.config.ts`) across Angular, ActivitySync, Entities, and Server, inline `ProtocolLimit` rationale annotations, CI static gate updates, and unit + Playwright verification.
- Updated dependencies [415b383]
- Updated dependencies [10178ae]
- Updated dependencies [47f3d0a]
- Updated dependencies [2ab211b]
- Updated dependencies [67cd036]
- Updated dependencies [3309e4b]
- Updated dependencies [5e792b3]
- Updated dependencies [f31dcf3]
- Updated dependencies [7ca8d3e]
- Updated dependencies [4cd9a6a]
- Updated dependencies [394a851]
  - @mj-biz-apps/common-entities@7.0.0
  - @mj-biz-apps/common-activity-sync@7.0.0
  - @mj-biz-apps/common-core-entities-server@7.0.0
  - @mj-biz-apps/common-actions@7.0.0

## 5.67.0

### Patch Changes

- 2de3b6c: Adds an opt-in replay sandbox for Activity Sync, so developers can run the real `Common.SyncActivities` action end to end without a Microsoft 365 tenant. When MJAPI starts with `ACTIVITY_SYNC_SANDBOX_DIR` set to a fixture directory, a Microsoft365 connection whose `CredentialsRef` is `sandbox:<scenario>` (optionally `sandbox:<scenario>:<tag>`) reads its mail and calendar from `<scenario>.mail.json` and `<scenario>.calendar.json` in that directory instead of Microsoft Graph. Rows it writes are `Source = 'System'`, never `'Integration'`. MJAPI refuses to start if `ACTIVITY_SYNC_SANDBOX_DIR` is set while the live mailbox policy (`ACTIVITY_SYNC_MAILBOX_POLICY_*`) is also on. One change applies to every host, sandbox or not: a `CredentialsRef` that starts with `sandbox:` is no longer looked up as a credential, and a host without the sandbox refuses that connection with a message saying so. No host has to change anything; leave `ACTIVITY_SYNC_SANDBOX_DIR` unset in production.
  - @mj-biz-apps/common-actions@5.67.0
  - @mj-biz-apps/common-activity-sync@5.67.0
  - @mj-biz-apps/common-core-entities-server@5.67.0
  - @mj-biz-apps/common-entities@5.67.0

## 5.66.0

### Patch Changes

- Updated dependencies [8bae1a8]
- Updated dependencies [d888586]
  - @mj-biz-apps/common-entities@5.66.0
  - @mj-biz-apps/common-actions@5.66.0
  - @mj-biz-apps/common-activity-sync@5.66.0
  - @mj-biz-apps/common-core-entities-server@5.66.0

## 5.65.0

### Patch Changes

- Updated dependencies [16a34b2]
- Updated dependencies [9365ded]
  - @mj-biz-apps/common-activity-sync@5.65.0
  - @mj-biz-apps/common-entities@5.65.0
  - @mj-biz-apps/common-actions@5.65.0
  - @mj-biz-apps/common-core-entities-server@5.65.0

## 5.64.0

### Patch Changes

- Updated dependencies [eb8654d]
  - @mj-biz-apps/common-entities@5.64.0
  - @mj-biz-apps/common-actions@5.64.0
  - @mj-biz-apps/common-activity-sync@5.64.0
  - @mj-biz-apps/common-core-entities-server@5.64.0

## 5.63.0

### Minor Changes

- 1c1c754: `Common.SyncActivities` takes two optional inputs, `DryRun` and `ConnectionIDs`. A dry run previews what each connection would file without writing an Activity or moving a watermark, and it includes Paused connections. That lets a new mailbox be built Paused, reviewed, and only then set Active. `ConnectionIDs` narrows a run to the named connections and reports each one that did not run. The hourly job passes neither input, so it behaves as before.

### Patch Changes

- Updated dependencies [0a36764]
- Updated dependencies [b32b175]
- Updated dependencies [1c1c754]
  - @mj-biz-apps/common-entities@5.63.0
  - @mj-biz-apps/common-activity-sync@5.63.0
  - @mj-biz-apps/common-actions@5.63.0
  - @mj-biz-apps/common-core-entities-server@5.63.0

## 5.62.0

### Patch Changes

- Updated dependencies [432d122]
  - @mj-biz-apps/common-entities@5.62.0
  - @mj-biz-apps/common-actions@5.62.0
  - @mj-biz-apps/common-activity-sync@5.62.0
  - @mj-biz-apps/common-core-entities-server@5.62.0

## 5.61.0

### Minor Changes

- cbf55ed: Consent per contact method, per purpose, optionally per requesting organization. A new `ConsentPurpose` lookup, ordered by `Sequence`, says what a consent is for, seeded with the generic Marketing and Transactional (apps add their own). `ContactMethodConsent` holds one current status (Not Specified, Opted In, Opted Out) per contact method, optional purpose and optional `RequestingOrganizationID`, so one email can say yes in general, no to newsletters, or yes to one organization and no to another. `ContactMethodConsentHistory` keeps one row per change: the status it set, when it took effect, its source (Web Form, Unsubscribe Link, Import, Staff or Other, default Staff), the specifics in `ConsentDetails`, and who recorded it. `ContactType` links to MJ's Communication Base Message Types so each type is known to be Email, Phone or SMS. `ContactMethodConsentEntity.Save` writes the history row with a direct status change, and `ContactPreferenceEngine` provides `CanContact`, `SetConsent` and `OptOutByValue`, each scoped by purpose and requesting organization, for Comms' send-time hook; an unknown purpose is refused. The contact method list shows a badge per consent with the history on hover and a General dropdown plus one per purpose on add and edit.

### Patch Changes

- Updated dependencies [7837132]
- Updated dependencies [cbf55ed]
  - @mj-biz-apps/common-entities@5.61.0
  - @mj-biz-apps/common-actions@5.61.0
  - @mj-biz-apps/common-activity-sync@5.61.0
  - @mj-biz-apps/common-core-entities-server@5.61.0

## 5.60.0

### Patch Changes

- Updated dependencies [9870cd5]
- Updated dependencies [62413dc]
  - @mj-biz-apps/common-entities@5.60.0
  - @mj-biz-apps/common-actions@5.60.0
  - @mj-biz-apps/common-activity-sync@5.60.0
  - @mj-biz-apps/common-core-entities-server@5.60.0

## 5.59.0

### Patch Changes

- Updated dependencies [37aa16a]
- Updated dependencies [aa06aeb]
  - @mj-biz-apps/common-entities@5.59.0
  - @mj-biz-apps/common-actions@5.59.0
  - @mj-biz-apps/common-activity-sync@5.59.0
  - @mj-biz-apps/common-core-entities-server@5.59.0

## 5.58.0

### Minor Changes

- 77b78e7: Companies can now keep a register of approved sender addresses. A new `Company Sender Identities`
  entity stores, per MJ Company, the mailboxes and domains the company may send email from, with at
  most one default mailbox. `@mj-biz-apps/common-entities` exports `IsSenderAllowedForCompany`,
  `DefaultSenderForCompany` and `SenderDomain`, pure functions that consuming apps call before they
  write a `From:` header. A company with no rows is refused, never given a deployment-wide default.
  Addresses are stored trimmed and lower-cased, and malformed addresses are refused on save in the
  browser and on the server alike. The Company record in Explorer gains an "Email senders" panel to
  add a mailbox or domain, set the default and remove a row. This release adds a migration.

### Patch Changes

- Updated dependencies [77b78e7]
- Updated dependencies [5336ee1]
  - @mj-biz-apps/common-entities@5.58.0
  - @mj-biz-apps/common-actions@5.58.0
  - @mj-biz-apps/common-activity-sync@5.58.0
  - @mj-biz-apps/common-core-entities-server@5.58.0

## 5.57.1

### Patch Changes

- @mj-biz-apps/common-actions@5.57.1
- @mj-biz-apps/common-activity-sync@5.57.1
- @mj-biz-apps/common-core-entities-server@5.57.1
- @mj-biz-apps/common-entities@5.57.1

## 5.57.0

### Minor Changes

- eacf9d3: Organizations have an Acronym (up to 20 characters), shown in the Organization Identity section of
  the form. The organization pickers find an organization by its acronym as a starts-with match, and
  show the acronym next to the website domain under the name ("NAR · nar.realtor"). The built-in
  organization search matches it the same way.

### Patch Changes

- Updated dependencies [692f407]
- Updated dependencies [eacf9d3]
  - @mj-biz-apps/common-entities@5.57.0
  - @mj-biz-apps/common-actions@5.57.0
  - @mj-biz-apps/common-activity-sync@5.57.0
  - @mj-biz-apps/common-core-entities-server@5.57.0

## 5.56.0

### Patch Changes

- Updated dependencies [8b8e5cd]
- Updated dependencies [d790620]
- Updated dependencies [01b4cc4]
  - @mj-biz-apps/common-entities@5.56.0
  - @mj-biz-apps/common-actions@5.56.0
  - @mj-biz-apps/common-activity-sync@5.56.0
  - @mj-biz-apps/common-core-entities-server@5.56.0

## 5.55.0

### Patch Changes

- Updated dependencies [aa193b3]
- Updated dependencies [575a10c]
  - @mj-biz-apps/common-entities@5.55.0
  - @mj-biz-apps/common-actions@5.55.0
  - @mj-biz-apps/common-activity-sync@5.55.0
  - @mj-biz-apps/common-core-entities-server@5.55.0

## 5.54.0

### Minor Changes

- 70960e4: Readable record names for Addresses, Relationships, Address Links and People.

  - **Addresses**: new stored, indexed `DisplayName` column, a one-line label in US order (`123 Main St, Springfield, IL 62701, United States`), with blank parts skipped. It replaces `Line1`, which can be empty, as the name field. `vwAddressLinks.Address` and `vwActivities.Address` now show this label.
  - **Relationships**: `vwRelationships` becomes a layered view (`vwRelationshipsGenerated` plus a thin wrapper) that adds `DisplayName` = `From → To (Type)`, for example `Jane Smith → Acme (Employee)`. It replaces `Title` as the name field.
  - **Address Links**: the name field is now `Address` (the linked address's label) instead of `AddressType`.
  - **People**: `DisplayName` now skips blank name parts and includes `Suffix` (`John Smith Jr.`).
  - **Geocoding**: Address's `Line1`, `City`, `StateProvince`, `PostalCode` and `Country` are now tagged `GeoAddress` / `GeoCity` / `GeoStateProvince` / `GeoPostalCode` / `GeoCountry`, so an Address saved without coordinates can be geocoded from its parts (the new `DisplayName` stays untagged). Activity's free-text `Location` is no longer tagged `GeoAddress`, so saving an Activity no longer calls the geocoder or writes a failed `RecordGeoCode` row; `vwActivities` drops the `vwRecordGeoCodes` join and Activities lose the `__mj_Latitude` / `__mj_Longitude` fields (`_mj__Latitude` / `_mj__Longitude` in GraphQL). Address Links are pinned as not geocoded.

  Five migrations (`V202610151046`, `V202610151047`, `V202610151048`, `V202610151049`, `V202610151050`). The name-field settings and the Address geo tags reach hosts in the release metadata seed. PostgreSQL counterparts are left to the release build.

### Patch Changes

- Updated dependencies [70960e4]
- Updated dependencies [a5cd21a]
  - @mj-biz-apps/common-entities@5.54.0
  - @mj-biz-apps/common-actions@5.54.0
  - @mj-biz-apps/common-activity-sync@5.54.0
  - @mj-biz-apps/common-core-entities-server@5.54.0

## 5.53.1

### Patch Changes

- e731cac: The packages' dependencies on each other are caret ranges (`^5.53.0`) instead of exact versions. A host that pins or overrides one common package at a later compatible version no longer forces an exact-match copy of its sibling: `common-server` 5.53.0 required `common-activity-sync` at exactly 5.53.0, so a host overriding it at any other version got a second copy or an unresolvable lockfile. Changesets keeps the caret and moves its floor on each release.
- Updated dependencies [e731cac]
  - @mj-biz-apps/common-activity-sync@5.53.1
  - @mj-biz-apps/common-core-entities-server@5.53.1
  - @mj-biz-apps/common-actions@5.53.1
  - @mj-biz-apps/common-entities@5.53.1

## 5.53.0

### Patch Changes

- 7955abc: `@mj-biz-apps/common-core-entities-server` no longer re-exports `LoadActivitySyncEngine` and no
  longer depends on `@mj-biz-apps/common-activity-sync`. Import `LoadActivitySyncEngine` from
  `@mj-biz-apps/common-activity-sync`, as `@mj-biz-apps/common-server` now does. Startup behaviour is
  unchanged.
- Updated dependencies [1045bc7]
- Updated dependencies [7955abc]
- Updated dependencies [c842ff1]
  - @mj-biz-apps/common-entities@5.53.0
  - @mj-biz-apps/common-core-entities-server@5.53.0
  - @mj-biz-apps/common-activity-sync@5.53.0
  - @mj-biz-apps/common-actions@5.53.0

## 5.52.0

### Patch Changes

- 73019c2: MemberJunction packages are peer dependencies with caret ranges (`^6.1.5`, no `~`, nothing in
  `dependencies`), so a 6.2 host keeps one copy of MemberJunction instead of installing a second 6.1
  tree. devDependencies and the root `pnpm.overrides` use the same `^6.1.5` floor. Adds
  `check-dependency-model` to CI.
- Updated dependencies [73019c2]
- Updated dependencies [88eb6ae]
  - @mj-biz-apps/common-actions@5.52.0
  - @mj-biz-apps/common-activity-sync@5.52.0
  - @mj-biz-apps/common-core-entities-server@5.52.0
  - @mj-biz-apps/common-entities@5.52.0

## 5.51.0

### Patch Changes

- Updated dependencies [c588769]
- Updated dependencies [679bfe0]
- Updated dependencies [f3588b3]
- Updated dependencies [d325500]
  - @mj-biz-apps/common-entities@5.51.0
  - @mj-biz-apps/common-activity-sync@5.51.0
  - @mj-biz-apps/common-core-entities-server@5.51.0
  - @mj-biz-apps/common-actions@5.51.0

## 5.50.2

### Patch Changes

- 1a89ba0: `Common.SyncActivities` now runs on an independent provider instance, released when the run ends,
  instead of the process-global `Metadata.Provider`. The writer's per-item transaction, and any
  registered `BaseActivitySyncExtension` running inside it, no longer capture queries from unrelated
  callers such as the scheduler's lock and release bookkeeping.
  - @mj-biz-apps/common-actions@5.50.2
  - @mj-biz-apps/common-activity-sync@5.50.2
  - @mj-biz-apps/common-core-entities-server@5.50.2
  - @mj-biz-apps/common-entities@5.50.2

## 5.50.1

### Patch Changes

- Updated dependencies [5f58fef]
  - @mj-biz-apps/common-actions@5.50.1
  - @mj-biz-apps/common-activity-sync@5.50.1
  - @mj-biz-apps/common-core-entities-server@5.50.1
  - @mj-biz-apps/common-entities@5.50.1

## 5.50.0

### Patch Changes

- Updated dependencies [dde861a]
  - @mj-biz-apps/common-entities@5.50.0
  - @mj-biz-apps/common-activity-sync@5.50.0
  - @mj-biz-apps/common-core-entities-server@5.50.0
  - @mj-biz-apps/common-actions@5.50.0

## 5.49.0

### Minor Changes

- ac184f2: `Address.Line1` and `Address.City` are now nullable, so an address row may record a location
  (country, region, postal code) before a street line and city are known.

  The migration alters both columns to `NULL` (types and lengths unchanged) and updates their column
  descriptions. CodeGen regenerates `spCreateAddress` / `spUpdateAddress` with `@Line1_Clear` /
  `@City_Clear` parameters, and the generated entity and GraphQL types for `Line1` and `City` become
  `string | null`.

### Patch Changes

- Updated dependencies [ac184f2]
  - @mj-biz-apps/common-entities@5.49.0
  - @mj-biz-apps/common-activity-sync@5.49.0
  - @mj-biz-apps/common-core-entities-server@5.49.0
  - @mj-biz-apps/common-actions@5.49.0

## 5.48.0

### Patch Changes

- 680a2de: Addresses open again. Every Address single-record load failed with `Cannot query field
"_mj__Latitude" on type "mjBizAppsCommonAddress_"`.
  `vwAddresses` exposes the native coordinates as MJ's geo virtual fields `__mj_Latitude` and
  `__mj_Longitude`, and migration V202609101800 registers both as EntityFields. The client asks for
  every EntityField, but the Address GraphQL type was not regenerated after that migration, so it
  lacked both. It now declares them as nullable floats, as Activities, Organizations and People
  already do. The Address entity class also gains the matching read-only `__mj_Latitude` and
  `__mj_Longitude` getters.
- Updated dependencies [680a2de]
- Updated dependencies [4222b02]
- Updated dependencies [e67224c]
  - @mj-biz-apps/common-entities@5.48.0
  - @mj-biz-apps/common-activity-sync@5.48.0
  - @mj-biz-apps/common-core-entities-server@5.48.0
  - @mj-biz-apps/common-actions@5.48.0

## 5.47.0

### Minor Changes

- ec92d4a: `Common.LogActivity` now writes on its own provider instance instead of the process-global one, so
  its transaction no longer captures other callers' queries, such as scheduled jobs or form hooks
  (#195). The People and Organizations bindings now pass `RecordID` in place of `RecordData`.
  Durable dispatch always strips `RecordData` from the task payload, which left those bindings
  unable to link the activity to its record (#197). The Relationships bindings now run `Inline`,
  because they route links with `LinkFields`, which needs the whole record.
  The People·AfterUpdate `Execute Agent` binding now passes the agent only the person's `ID` and
  `Status`, as a Script marked `LogValue: true` on the binding (MJ declares `Data` unloggable, which
  also strips it from a durable payload). Before this, durable runs delivered no data to the agent at
  all. The Organizations·AfterUpdate binding's `Description` (the new status) is marked `LogValue: true`
  for the same reason; durable runs used to write that activity without it.

### Patch Changes

- Updated dependencies [0d8364d]
- Updated dependencies [b8584a5]
- Updated dependencies [ec92d4a]
  - @mj-biz-apps/common-entities@5.47.0
  - @mj-biz-apps/common-activity-sync@5.47.0
  - @mj-biz-apps/common-core-entities-server@5.47.0
  - @mj-biz-apps/common-actions@5.47.0

## 5.46.3

### Patch Changes

- @mj-biz-apps/common-actions@5.46.3
- @mj-biz-apps/common-activity-sync@5.46.3
- @mj-biz-apps/common-core-entities-server@5.46.3
- @mj-biz-apps/common-entities@5.46.3

## 5.46.2

### Patch Changes

- @mj-biz-apps/common-actions@5.46.2
- @mj-biz-apps/common-activity-sync@5.46.2
- @mj-biz-apps/common-core-entities-server@5.46.2
- @mj-biz-apps/common-entities@5.46.2

## 5.46.1

### Patch Changes

- Updated dependencies [a99d1b6]
  - @mj-biz-apps/common-activity-sync@5.46.1
  - @mj-biz-apps/common-core-entities-server@5.46.1
  - @mj-biz-apps/common-actions@5.46.1
  - @mj-biz-apps/common-entities@5.46.1

## 5.46.0

### Patch Changes

- Updated dependencies [12a6de8]
- Updated dependencies [2f28572]
  - @mj-biz-apps/common-entities@5.46.0
  - @mj-biz-apps/common-activity-sync@5.46.0
  - @mj-biz-apps/common-core-entities-server@5.46.0
  - @mj-biz-apps/common-actions@5.46.0

## 5.45.0

### Minor Changes

- 868b125: Party Signals: a shared answer to "which organizations and people are our customers", plus a
  selling-company field that defaults and confirms.

  Common owns Organizations and People but cannot see the orders, contracts or sales schemas, and
  neither party carries a customer flag or a last-activity date. So nothing that renders a party —
  a foreign-key picker above all — has ever been able to tell a customer from any other row in a
  directory that can run to hundreds of thousands. It offers the first twenty rows that contain the
  typed letters, in no particular order.

  **The contract.** An app declares its own customers by shipping ONE query in the new `Party Signals`
  query category, returning `PartyKind` (`'organization'` | `'person'`), `PartyID`, `Count` and
  `LastActivityAt`, and carrying a `[signal: noun|nouns]` marker in its own `Description` so a caller
  can label "4 orders" without knowing what an order is. The category is the registry: Common never
  imports an app, and an app joins the answer by shipping metadata, with no code change here.

  `@mj-biz-apps/common-entities` exports the contract and the pure union — `PARTY_SIGNALS_CATEGORY`,
  the row and roster types, `MergePartySignalRows`, `ParseSignalNouns`, `ChipText`. Party IDs are
  matched case-insensitively, because GUIDs arrive in whichever case the provider produced and two
  spellings of one organization would otherwise read as two customers.

  **Two readers, one definition.** `PartySignalStore` (common-ng) discovers the category through
  metadata and runs each query once per session, for Explorer. `Common.GetPartySignals`
  (common-server) does the same union server-side for everything that is not Angular — agents, MCP,
  reports, scripts. Both run every query as the calling user, so the roster is permission-filtered; a
  query the caller cannot read contributes nothing and is named in warnings rather than failing the
  call, so a missing signal weakens ranking instead of breaking the field.

  **`bizapps-selling-company-field`.** The company on an order or a contract decides which legal
  entity books the revenue, and the picker behind it lists every company row the instance has. Apps
  have defaulted it by whichever company sorted first alphabetically, or by the first product on the
  order — rules nobody wrote down. This field defaults to the current user's own company when they
  have one and it is a company the instance knows, otherwise to the new Common `DefaultSellingCompanyID`
  setting, otherwise to nothing. Anything else is held, named back to the user against the default,
  and written only on confirm; an unanswered question reverts, because it must not decide where
  revenue lands. It wraps `mj-form-field`, so the dropdown, keyboard behaviour and link rendering
  stay the platform's.

  **Metadata.** `AllowMultipleSubtypes` is now set on Organizations and People, because both are
  extended as IsA children and the disjoint default mis-chains silently. `AllowRecordMerge` is not:
  `CK_Entity_AllowRecordMerge` requires `AllowDeleteAPI = 1` and `DeleteType = 'Soft'`, and both
  parties are hard-delete, so enabling merge is a schema change rather than a flag and belongs in its
  own release. `Organizations.Website` and
  `People.Title` join user search, with `BeginsWith` predicates and `AutoUpdate` pins so CodeGen
  cannot flip them back; the other identifying fields were already flagged.

  The party lookup strategy that consumes all of this is a separate release: it needs the platform
  foreign-key lookup-strategy seam, which nothing here waits on.

### Patch Changes

- Updated dependencies [868b125]
  - @mj-biz-apps/common-entities@5.45.0
  - @mj-biz-apps/common-activity-sync@5.45.0
  - @mj-biz-apps/common-core-entities-server@5.45.0
  - @mj-biz-apps/common-actions@5.45.0

## 5.44.0

### Minor Changes

- 701e505: Activity Sync — audit retention for skipped messages was migrated, documented and unreachable.

  A deployment could set `SkippedContentPolicy` to `SubjectEncrypted`, point it at an encryption key,
  watch every run complete successfully, and retain **nothing**. No error, no warning, no row. An
  auditor asking "what was in the message you declined to file?" would have been told the record
  existed, and it did not.

  Every piece of the feature was already here and none of it was reachable:

  | piece                                                  | state before                                                                  |
  | ------------------------------------------------------ | ----------------------------------------------------------------------------- |
  | `ActivitySyncProviderType.DefaultSkippedContentPolicy` | _"Overridable per connection"_ — no reader, so there was no chain to override |
  | `ActivitySyncProviderType.DefaultEncryptionKeyID`      | no reader                                                                     |
  | `ActivitySyncConnection.SkippedContentPolicy`          | loaded into a TypeScript interface, never read off the row                    |
  | `ActivitySyncConnection.EncryptionKeyID`               | not on the interface at all                                                   |
  | `ActivitySyncRunDetail.CapturedContent`                | _"Ciphertext, always"_ — never written by anything                            |
  | `ActivitySyncRunDetail.EncryptionKeyID`                | never written                                                                 |
  | `ResolveCapturePlan()`                                 | written, documented, unit-tested — **zero callers**                           |
  | `ResolvePolicy()`                                      | the fallback helper; its only mention was in a doc comment                    |

  Two CHECK constraints — `CK_ActivitySyncProviderType_KeyRequired` and
  `CK_ActivitySyncRunDetail_ContentKey` — were enforcing invariants for a feature no code participated
  in. This is the same shape as the six defects `#116` was opened for, in the same subsystem, and it is
  why that PR's audit went looking: a column that documents its own purpose and has no reader.

  **The misconfiguration it exists to refuse never fired either.** `ResolveCapturePlan` rejects a policy
  above `None` with no key — retaining content from a message deliberately not ingested is only
  permissible encrypted. Nothing called it, so that refusal was unreachable too.

  **Resolved before anything is read, not at persist time.** Refusing after a mailbox has been fetched
  costs the read and leaves the run holding content it has just been told it may not keep. A
  misconfigured connection now stops before it touches anyone's mail, and the run fails rather than
  reporting success over an audit trail that does not exist.

  **Only on a real skip.** `Included` already has an Activity carrying the content, so capturing it
  again would put an encrypted duplicate of ordinary mail in a column meant for messages that were not
  filed. A DRY RUN captures nothing: `WouldExclude` is a rehearsal, and a preview must not put real
  content behind a retention policy on the strength of one. `Failed` **is** captured — a message that
  could not be written is exactly the one an auditor asks about, and the case where nothing else holds
  a copy.

  **The cipher is a seam, and it ships with its implementation.** `CapturedContent` is documented as
  encrypted _"through MJ's EncryptionEngine... this app never implements its own crypto"_, so
  `common-activity-sync` takes no runtime dependency on the Encryption engine and asks a host for an
  `ActivityContentCipher` — one method, encrypt only, because the sync engine never needs to read
  captured content back and an engine that cannot decrypt cannot leak.

  The difference from `ActivityFileSink`, whose `Store()` still has no caller on any real path:
  `common-server` **fills** this seam at bootstrap, beside the transport factory and the mailbox
  policy. A seam nothing implements is the defect this subsystem keeps being cleaned of, so the
  interface does not ship alone. A host that asked for retention and registered no cipher is refused by
  name rather than quietly retaining nothing.

  Encryption failing for one message reports and still saves the decision: losing a whole run record
  because one message could not be encrypted is a worse trade than an audit gap that says so.

  **KEY ROTATION DOES NOT REACH THIS COLUMN, and an auditor is the person who finds out.** MJ's
  serialized ciphertext is `$ENC$keyId$algorithm$iv$ciphertext$authTag` — it records which KEY encrypted
  a value but not which VERSION of it, confirmed against a blob this change produced: six parts,
  key ID present, no version anywhere. `Decrypt` rebuilds the key configuration from the key row as it
  stands at read time, so it always reaches for the current version's material.

  `RotateEncryptionKeyAction` handles that by re-encrypting everything before bumping the version — but
  it finds what to re-encrypt by enumerating `EntityField` rows matching
  `EncryptionKeyID = '<key>' AND Encrypt = 1`. `CapturedContent` is not one: this app encrypts through
  the engine by hand rather than declaring the field encrypted, which is the same decision that keeps
  the crypto out of `common-activity-sync`. So a rotation re-encrypts every declared field and leaves
  captured content behind, at a version nothing records.

  Live operational data is re-encrypted as part of the rotation, which is why this has not bitten
  anything before. An audit archive is the one kind of column where the read can come years after the
  write. **Nothing here should change to fix that** — recording a version, or declaring the field
  MJ-encrypted, are both platform decisions rather than this PR's. It is written down because this is
  the change that tells an operator to switch long-lived retention on, and _"Ciphertext, always"_ reads
  like a promise that it stays readable.

  **Setting a policy above `None` also requires the host's encryption key to be usable** — for the
  default `Base Encryption Key`, that means `MJ_BASE_ENCRYPTION_KEY` set to a base64 32-byte value. The
  pre-flight refuses a host with no cipher REGISTERED, but it cannot tell whether the key behind it has
  material without attempting an encrypt. On a host missing that variable the run still records every
  decision, and every message adds an issue saying its content could not be encrypted. Nothing is lost
  and nothing is silent, but the audit trail is empty, so set the variable before setting the policy.

  **A correction to an earlier claim in this changeset.** It read "74 of 74, driver exits 0", and that
  was true only on the machine that measured it. Three anchors were written with CRLF; this repo commits
  LF and carries no `.gitattributes`, so on a clean checkout `M-CAP8` and `M-AC41` matched nothing and
  the driver exited 1. `M-CAP8` had therefore never run anywhere, and `M-AC41` **worked on `next` until
  this branch re-anchored it** — it guards `ProviderTypeRow` staying in sync with the `Fields` list, and
  this change adds two fields to both, so the mutant that would catch a mismatch was off in the change
  that most needed it.

  The driver now normalises to LF before matching and writes back in the file's own ending, so every
  anchor is portable rather than two being fixed and the trap moved. Verified against a purpose-built
  pure-LF tree: 57 files, 0 CRLF, **80 anchors, 0 skips**.

  **The three inherited truncations are off, and the two that were missed now actually are.** The
  docblock this change added to `run.ErrorMessage` already argued the case: every free-text column here
  is NVARCHAR(MAX) and none is 4000 wide, so the caps were habit rather than constraint. It then took
  one of them off and left the others.

  `.slice(0, 4000)` came off `healthErrorFromResults`, with a unit test pinning it — and
  `stampConnectionHealth` sliced the same string back to 4000 on its way to `LastError`, so nothing an
  operator reads had changed. Testing the pure function could not tell those two states apart, which is
  why it did not. The check that replaces it drives a broadly failing run to what actually lands on the
  row, and `M-ERR1` puts the cap back on the write site alone: it fells the new check and leaves the
  pure-function one passing, which is the gap itself.

  The third was three lines from the capture block: `ActivitySyncRunDetail.Reason` is also NVARCHAR(MAX)
  and was sliced at 500. It matters most for exactly the rows this feature is about — a `Failed`
  detail's Reason is the writer's issues joined, and it sits beside `CapturedContent` as the account of
  why the message was not filed. `M-ERR3` puts it back.

  **The capture path was run against a real key for the first time.** Every automated check stubs the
  cipher, so "`CapturedContent` holds ciphertext an auditor can open" rested on MJ's engine behaving as
  documented. Driven end to end against the real `SQLServerDataProvider` with a throwaway key: both
  policies produce a real `$ENC$` blob, neither contains the plaintext, `Decrypt` returns the exact
  subject and the exact subject-plus-body, and an unknown key throws rather than returning plaintext —
  which is the fail-closed contract the engine depends on.

  **`ActivityContentCipher` now takes a `contextUser`, and it is worth being exact about why.** A cipher
  is asked to perform a privileged read, and the engine is the only code that knows whose run it is; a
  host whose cipher reads its own key table, or calls a KMS as the caller, has no other way to find out.
  The order-line edit veto in Orders is handed a user for the same reason. `M-CAP13` pins that the
  engine forwards it.

  What it does NOT do is fix a fault in MJ's engine, and two earlier revisions of this paragraph claimed
  it did. `setupSQLServerClient` calls `StartupManager.Startup()`, which configures `EncryptionEngine`
  with a system user — and that holds even when key validation fails, because `Loaded` means the metadata
  loaded and the key-material check is separate. Measured in a fresh process against a host with no
  usable key: with and without a user, `Encrypt` returns the identical error. The argument is the seam's
  contract, not a workaround.

  _(The first revision said nothing configures the engine at startup, which a `@RegisterForStartup`
  decorator made invisible to the grep behind the claim. The second said the lazy path runs when startup
  validation fails, which running it disproved. Both are recorded here rather than quietly rewritten,
  because the same habit — asserting from source without executing it — is what this changeset keeps
  finding in the code it describes.)_

  `M-CAP8` needed re-anchoring as a consequence: threading the argument through made the `Encrypt` call
  multi-line and its anchor was the single-line form, so it matched nothing and reported SKIP — on the
  mutant this description singles out, for the second time. It now anchors on both statements and
  reorders them, which is what the mutation always meant. **The FULL run caught it; running only the
  mutant added alongside would have reported success while switching this one off.**

  27 tests across the two packages and 17 registered mutants, all caught — including `M-CAP1`, the
  literal revert to the previous behaviour, and `M-CAP8`, which sets the key before the ciphertext so a
  throw leaves `CK_ActivitySyncRunDetail_ContentKey` violated. One coverage gap was found by a mutant
  rather than by reading: nothing tested that an **included** message keeps its content out of the
  audit column, so capturing on every decision survived until that test existed.

  `M-BOOT3` covers the bootstrap registration itself. Without it the test making this seam different
  from `ActivityFileSink` — that `LoadBizAppsCommonServer` actually calls it — was the one claim here with
  nothing proving it could fail.

### Patch Changes

- Updated dependencies [701e505]
- Updated dependencies [7056463]
  - @mj-biz-apps/common-activity-sync@5.44.0
  - @mj-biz-apps/common-entities@5.44.0
  - @mj-biz-apps/common-core-entities-server@5.44.0
  - @mj-biz-apps/common-actions@5.44.0

## 5.43.0

### Minor Changes

- b1e8650: Activity Sync — the calendar surface had no transport, so every calendar fetch returned nothing.

  `MSGraphCalendarSyncProvider` declared a `GraphEventFetcher` seam that **nothing implemented**,
  reachable only as the second constructor argument — and `MJGlobal.ClassFactory` builds plugins with
  no arguments. Through the engine, every calendar fetch returned `Payloads: []` and logged "no
  transport is wired". Exported, documented, typechecked and unreachable: exactly the state the message
  surface was in before its transport landed, one surface over.

  **It rides the same seam as mail rather than a parallel one.** `ActivityMessageTransport` is really
  "fetch raw payloads for a mailbox", which is the calendar contract too, and the host factory now
  dispatches on `DriverClass` to serve both. One connection, one `CredentialsRef`, one credential —
  separate factories would let a connection read mail as one principal and calendar as another.

  **There was nothing to wrap until now.** MJ's `MSGraphProvider` had no calendar API at all, and the
  piece that would make one possible (`getGraphClient`, which owns token acquisition and the
  credential-keyed client cache) is private. Building a Graph client here would have forked precisely
  what `BaseActivitySyncProvider` says to wrap, so calendar retrieval was added to MJ first
  (`GetEvents`) and this wraps it — with the same compile-time assertion the message reader uses, so
  drift in MJ's signature breaks the BUILD rather than the first live call.

  **One attestation, not two.** The same Exchange Application Access Policy scopes `Mail.Read` and
  `Calendars.Read`, so the calendar provider reads the same `AllowLiveMailboxFetch` attestation. A
  second switch would let someone record half a decision and believe they had scoped both.

  **`IsLive` now follows the transport** instead of being hard-coded `true`. The engine refuses to write
  `Source: 'Integration'` rows from a non-live provider, and that guard was worthless while a replayed
  calendar run could claim to be live — the resulting rows would be indistinguishable from real ones.

  **Three things a calendar read can do quietly, now said out loud:**

  - _The window is a rolling lookback and never the watermark._ `/calendarView` refuses an unbounded
    request, so a bound is invented — and an invented bound nobody mentions reads as "we synced your
    calendar" when it means "we synced a month of it". It is said out loud on the first run, where
    somebody expects full history; the same bound applies on every later run.

    An earlier version of this branch passed the watermark as `StartDateTime`, which is a different
    quantity used as if it were the same one. `WatermarkBasisForKind('Calendar')` is `ObservationTime`
    — when we last LOOKED — and `StartDateTime` filters on the EVENT'S own time. So a meeting held
    last week but added to the calendar tomorrow starts before the watermark, falls outside the next
    run's window, and outside every later one, since each starts later still. Never read, on any run,
    no issue, `Success = true`. Retroactive additions and back-dated invitations are ordinary calendar
    behaviour. The same events are now re-read every run, which costs one de-duplication lookup each
    and writes nothing, while a missed event is unrecoverable.

  - _Recurrence may not have been expanded._ A series master and a single occurrence look alike, so
    without this a weekly meeting is filed once, at whatever date the series began, and every
    downstream check still passes.
  - _A capped read_ may have left events in the window.

  Cancelled events are fetched deliberately — `MapGraphEvent` already carries `Cancelled` through, and
  dropping them at the transport would make that field dead code. The window reaches forward as well as
  back, because `Activity.Status` includes `Scheduled`.

  The dead `GraphEventFetcher` interface is removed: nothing implemented it, and keeping an unreachable
  seam is the defect this change exists to end.

  32 tests across the two packages, each mutation-checked — dropping the end bound, silencing the
  lookback notice, discarding cancelled events, reading the normalized `Events` instead of `SourceData`,
  omitting the recurrence warning, turning a Graph failure into an empty batch, hard-coding `IsLive`,
  opening the gate, ignoring the attestation, and refusing to serve the calendar driver are all caught.
  All of them are now REGISTERED rather than verified once by hand — `M-CAL1`–`M-CAL8` for the
  transport and the provider's `IsLive`, `M-GTF1`–`M-GTF5` for the factory's surface dispatch, and
  `M-SD1`/`M-SD2` for `SurfaceDriverClass`. Restoring the watermark as the window start is caught too
  (`M-CW1`), which it was not when that bug was live: the harness did not open this file at all, so
  every mutation aimed at it reported all-clear by never reaching it. That is the reason the list is
  worth registering rather than writing down — an enumerated "all caught" over a file the harness never
  opens reads exactly like coverage.

- 7e6e87c: Activity Sync — the live-fetch gate was unreachable, so a scoped host could not turn it on.

  > **A DECISION IS REQUIRED BEFORE THIS IS TURNED ON, AND IT IS NOT A CODE DECISION.**
  >
  > `MSGraphProvider` authenticates app-only, so the `Mail.Read` **application** permission is granted
  > against the tenant, not against a mailbox: it can read **every mailbox in the organisation**. The
  > `Mailbox` column on a connection narrows what we _ask_ for, never what we are _allowed_ to read.
  > The only thing that narrows the grant is an Exchange RBAC-for-Applications assignment binding the
  > app registration to a mail-enabled security group.
  >
  > **We do not know whether that assignment exists**, and could not find out: it is visible only to an
  > Exchange administrator. The app in use (`BizApps Sales - Activity Ingest`) holds application
  > `Mail.Read` and nothing else — confirmed from the token's own `roles` claim.
  >
  > **Merging this changes nothing on its own.** Live fetch stays refused: the default is the host
  > attestation, no host has one, and the attestation cannot be satisfied by a flag. Whichever way the
  > question is answered it needs a person and a date, plus EITHER the security group an Exchange
  > assignment scopes the app to OR a written sentence accepting the tenant-wide grant. Whoever deploys
  > has to answer the question deliberately. They cannot skip it by accident.
  >
  > Two legitimate outcomes, both informed: accept the tenant-wide grant and record who accepted it, or
  > scope the app to a group first. Creating the restriction is an Exchange administrator's job
  > (`New-ManagementScope` and `New-ManagementRoleAssignment`), and it is not something this package
  > can do or check from inside the application.

  `AllowLiveFetch` was the FIRST constructor argument of `MSGraphActivitySyncProvider`, defaulting to
  `false`. `MJGlobal.ClassFactory` builds plugins with NO arguments. So through `ActivitySyncEngine` —
  the only path production uses — live fetch was permanently off, and the parameter could be set by
  tests and the demo alone. Every test passed, because every test constructed the provider directly.

  This is the same defect the transport factory had one layer down, and it gets the same fix: a host
  registry. What it is emphatically NOT is a relaxation. Making a gate reachable must not make it open,
  and most of the new tests exist to pin that: with nothing registered, an unconfigured host refuses
  exactly as before, and the transport it refused is never called.

  **Two decisions are modelled, because two decisions are what organisations make.** The attestation is
  a discriminated union:

  - `RestrictedToGroup` — an Exchange assignment binds the app to a named security group.
  - `TenantWideAccepted` — the tenant-wide grant was looked at and accepted, with `AcceptedRisk` saying
    what was accepted in the deciding person's own words.

  An earlier draft demanded a group name, which quietly assumed every deployment would create an
  Exchange RBAC assignment. Most will not: adding an API permission in Entra is one team's five-minute
  job, and RBAC for Applications is a different system that often nobody owns. A gate that accepts only
  "scoped" leaves everyone else choosing between inventing a group name and bypassing the gate — and
  both destroy the record it exists to keep. What stays impossible is the third state, _nobody looked_:
  neither variant can be satisfied without a name, a date, and either a group or a written reason.

  `AcceptedRisk` is free text and required rather than a flag, deliberately. A tick-box records that
  somebody clicked; a sentence records that somebody understood, and it is what an audit reads when the
  next person asks why this app can read every mailbox.

  **The opt-in is an attestation, not a boolean.** A boolean records that somebody WANTED live fetch.
  `LiveMailboxPolicyAttestation` records that somebody CHECKED — which mail-enabled security group the
  Exchange Application Access Policy names, who confirmed it, and when. Those are the things an audit
  asks for, and the things a person has to look up rather than guess. `Confirmed` is the literal `true`
  rather than `boolean`, so a variable that happens to be false will not type-check and the attestation
  cannot be satisfied by threading a flag through. The types are not the only guard, because a type is
  not a guard at all against an untyped caller: `AllowLiveMailboxFetch` CHECKS at runtime that
  `Confirmed` is literally `true`, that `ConfirmedBy` is not blank, and that `ConfirmedAt` is a real
  `Date` — each refusing by name. Whichever variant is used, a blank group or a blank accepted-risk
  sentence is rejected: accepting one would turn this straight back into a boolean with extra steps.

  Staleness is deliberately NOT enforced. `ConfirmedAt` is recorded and logged at bootstrap so an
  operator can SEE that an attestation is two years old; expiring it in code would take a working
  deployment off the air on a date nobody scheduled, which is a worse failure than a visible old date.

  **Deliberately not driven by data.** `ActivitySyncConnection` is an ordinary editable entity. Had the
  opt-in lived there, anyone who could edit a row could enable tenant-wide mail reading from a form —
  app-only `Mail.Read` reads EVERY mailbox in the tenant, and a connection's `Mailbox` narrows what we
  ask for, not what we are allowed to read. The package already refuses to let a database row swap the
  transport; this applies the same rule to the more dangerous switch. `AllowLiveMailboxFetch` is a
  bootstrap-time call, and the host reads it from deployment configuration.

  **A partial configuration throws rather than quietly staying off.** `LoadLiveMailboxPolicyFromEnv`
  wants `ACTIVITY_SYNC_MAILBOX_POLICY_CONFIRMED_BY` and `..._CONFIRMED_AT` whichever decision was made,
  and then EXACTLY ONE of `..._GROUP` or `..._ACCEPTED_RISK` — the two are mutually exclusive, because
  setting both claims the app is restricted and knowingly unrestricted at the same time. Setting none
  of the four is the ordinary un-opted-in case and is silent; setting some of them throws. Silently
  ignoring a half-written opt-in is the exact trap this codebase keeps being written against: an
  operator who set two of three would see the provider refuse, believe the Exchange policy was wrong,
  and go hunting for a fault that is in their `.env`. Blank and whitespace-only values read as absent,
  and an unparseable date is rejected by name.

  **The refusal now names the way out.** `LIVE_GRAPH_REFUSAL` explained why live fetch was off but not
  how to enable it, which left an operator who HAD verified the policy with no supported next step —
  and the tempting unsupported one is to go editing rows.

  343 tests in `common-activity-sync` and 47 in `common-server`, with a mutation driver in each:
  64 mutants in `packages/ActivitySync/test-harnesses/mutate-checks.mjs` and 15 in
  `packages/Server/test-harnesses/mutate-checks.mjs`, all 79 caught. Every source file this change
  touches carries at least one, bar the barrel and the types file. Between them they fell reverting
  the default to `false`, allowing everything, dropping any of the three runtime attestation checks,
  accepting whitespace as a group name, treating a partial env as complete, claiming both decisions at
  once, claiming neither, filing a tenant-wide acceptance as a group restriction, skipping date
  validation, and misreporting the result.

  Later commits on this branch fix defects of the same class found in the branch itself. The
  attestation was a compile-time shape with no runtime check. The `InternalDomains` fix had no test
  that could fail. The calendar window keyed on the watermark rather than on a lookback span, which
  silently skipped back-dated meetings, and the replay transport had the matching hole on its first
  run. Issues raised by a run that SUCCEEDED were never written anywhere, which discarded the delivery
  mechanism for every deliberate report this package makes. `ActivityFileSink` gained a host registry,
  because its only production construction passes no arguments and `Store()` therefore had no caller.

  Several of those were found by asking the suites to prove they could fail, rather than by reading.
  `common-server` had no mutation driver, and deleting either of the two guards that decide WHICH
  attestation was made left all 40 of its tests green — both rules are described above and neither had
  a reader. It also had no typecheck step over its tests, because its build config excludes them and
  vitest does not typecheck; adding one surfaced six type errors in test code, including assertions
  indexing an empty tuple, which could not have been reading what they claimed to.

  The last of them is the wiring itself. `LoadBizAppsCommonServer` is what MJAPI's
  `DynamicPackageLoader` calls at startup, and its two lines registering the transport factory and
  reading the attestation are the only thing that populates either registry on a real host. Commenting
  out either left every test green, because both loaders are unit-tested by calling them directly.
  Without the policy load a host that set all four variables correctly is refused, and the refusal
  tells it to set the variables it just set.

  **The refusal itself was part of the same problem.** It said to "call `AllowLiveMailboxFetch()` with
  the group the policy names" — naming one of the two decisions this release exists to model, and a
  function rather than the environment variables a deployment actually sets. Every test compared
  against the constant, so the text could have been trimmed to one sentence and stayed green. It now
  names both decisions and the configuration, and three tests pin that it keeps doing so.

### Patch Changes

- Updated dependencies [23b6827]
- Updated dependencies [192cc39]
- Updated dependencies [4ad78ac]
- Updated dependencies [9d5cb06]
- Updated dependencies [b1e8650]
- Updated dependencies [9fc60ef]
- Updated dependencies [3aeb4a1]
- Updated dependencies [7e6e87c]
- Updated dependencies [ec6fab7]
- Updated dependencies [b2a310b]
  - @mj-biz-apps/common-entities@5.43.0
  - @mj-biz-apps/common-activity-sync@5.43.0
  - @mj-biz-apps/common-actions@5.43.0
  - @mj-biz-apps/common-core-entities-server@5.43.0

## 5.42.0

### Patch Changes

- @mj-biz-apps/common-actions@5.42.0
- @mj-biz-apps/common-activity-sync@5.42.0
- @mj-biz-apps/common-core-entities-server@5.42.0
- @mj-biz-apps/common-entities@5.42.0

## 5.41.0

### Patch Changes

- Updated dependencies [783936a]
- Updated dependencies [7d94d43]
  - @mj-biz-apps/common-entities@5.41.0
  - @mj-biz-apps/common-activity-sync@5.41.0
  - @mj-biz-apps/common-core-entities-server@5.41.0
  - @mj-biz-apps/common-actions@5.41.0

## 5.40.0

### Patch Changes

- Updated dependencies [de47552]
- Updated dependencies [de47552]
- Updated dependencies [e21b2db]
- Updated dependencies [b4387e4]
- Updated dependencies [dc7693c]
- Updated dependencies [22f6624]
  - @mj-biz-apps/common-activity-sync@5.40.0
  - @mj-biz-apps/common-entities@5.40.0
  - @mj-biz-apps/common-core-entities-server@5.40.0
  - @mj-biz-apps/common-actions@5.40.0

## 5.39.0

### Minor Changes

- b6b2b64: Activity Sync — the transport factory seam is finally reachable, and a host implements it.

  `ActivityTransportFactory` was declared as "how a HOST supplies a transport", exported, documented,
  and reachable **only as the third constructor argument**. `MJGlobal.ClassFactory` builds plugins with
  no arguments, so through `ActivitySyncEngine` — the only path production uses — a factory could never
  arrive. Every test that exercised one passed it to the constructor, which production never does. A
  seam that is exported and unreachable is the same class of defect this package keeps being written
  against, one layer up.

  **A host registry replaces the unreachable parameter.** `RegisterActivityTransportFactory` is called
  once at bootstrap and `Configure` consults it. A transport or factory passed to the CONSTRUCTOR still
  wins, so tests and the demo keep supplying their own and a process-wide registration cannot reach in
  and replace them.

  **`ActivityTransportContext` gains `ContextUser`.** MJ's Credentials engine documents `contextUser` as
  required server-side, so a factory that resolves a credential cannot work without it. It stays
  optional because a factory serving recordings needs no user.

  **`common-server` now implements the factory.** `GraphTransportFactory` turns a connection's
  `CredentialsRef` into a `GraphCommunicationTransport`, resolving the credential through MJ's
  Credentials engine and the provider through `ClassFactory` — including the base-class check copied
  from `CommunicationEngine.GetProvider`, because `CreateInstance` returns a BASE instance when no
  registration matches, so a missing provider otherwise comes back as a truthy object that answers no
  call usefully. It lives in the host rather than in ActivitySync because ActivitySync takes both
  engines as peers deliberately: a host syncing only fixtures should install neither.

  **This enables nothing on its own.** `AllowLiveFetch` still defaults false, so a live read is still
  refused until someone who has confirmed the Exchange Application Access Policy opts in. What ends is
  the state where a correctly configured credential could not be resolved at all.

### Patch Changes

- 7887d5d: License declarations now agree on BUSL-1.1 everywhere.

  `LICENSE`, `package.json`, `mj-app.json` and every workspace package already declared
  BUSL-1.1. Two statements still said ISC: the README badge, which is the first license
  statement a reader meets and so outranked all of them in practice, and the `mj-app.json`
  sample in `docs/open-app.md` — this repo is the reference Open App, so that snippet is
  copied into new repos and is how the wrong value spreads. The badge now links to `LICENSE`.

- Updated dependencies [8657091]
- Updated dependencies [b6b2b64]
- Updated dependencies [7887d5d]
  - @mj-biz-apps/common-activity-sync@5.39.0
  - @mj-biz-apps/common-actions@5.39.0
  - @mj-biz-apps/common-core-entities-server@5.39.0
  - @mj-biz-apps/common-entities@5.39.0

## 5.38.0

### Patch Changes

- Updated dependencies [4c27078]
- Updated dependencies [4c27078]
  - @mj-biz-apps/common-entities@5.38.0
  - @mj-biz-apps/common-activity-sync@5.38.0
  - @mj-biz-apps/common-core-entities-server@5.38.0
  - @mj-biz-apps/common-actions@5.38.0

## 5.37.0

### Minor Changes

- d73a3af: Fold CodeGen output for ActivitySyncProviderType.CalendarDriverClass into V202608301900.

  Hand DDL is the ALTER TABLE only. Microsoft365's CalendarDriverClass value stays in
  metadata JSON. CodeGen SQL (EntityField, view, spCreate/spUpdate/spDelete, trigger)
  is appended after the standard banner.

- d73a3af: Entity Action workflow adoption — the Common side (plans/mj-entity-action-workflow-adoption.md).

  `Common.LogActivity` is the declarative entry point to the unified timeline: a thin action over the
  new `ActivityWriter.WriteManual`, the second entry point on the ONE writer (manual defaults —
  Visibility Internal, no connection, no sync-extension dispatch; same transactional core, dedupe and
  link writing as the sync path). Takes only serializable params ('Entity Object Data', never
  'Entity Object'), with EventKey per-record idempotency and LinkFields declarative link routing.

  Ships the §5 bindings as metadata: People·AfterCreate → LogActivity, People·AfterUpdate (Status
  changed) → the Person Lifecycle Changed flow agent, Organizations·AfterUpdate scoped to an
  OrganizationType, Relationships·AfterCreate/ended scoped to the Employee RelationshipType — all
  RunMode Durable, all Status Active at every level. Two reusable ActionFilter rows (MJ ships no
  seeds — verified) and the SystemEvent activity type.

- d73a3af: Activity sync trigger, calendar companion as data, and per-connection health.

  Seeds Common.SyncActivities (Action, Limit, result codes, hourly job) as JSON.
  CalendarDriverClass on ActivitySyncProviderType drives the companion surface through
  ClassFactory. Connection health is stamped once from combined surfaces. A failed
  connection list load is ERROR, not NO_CONNECTIONS.

### Patch Changes

- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
  - @mj-biz-apps/common-entities@5.37.0
  - @mj-biz-apps/common-activity-sync@5.37.0
  - @mj-biz-apps/common-core-entities-server@5.37.0
  - @mj-biz-apps/common-actions@5.37.0

## 5.36.0

### Minor Changes

- 60804ac: Ship CodeGen entity metadata, base views, and CRUD procedures for the six Activity tables introduced in V202608171935. A clean migrate previously left those tables without \_\_mj.Entity rows, so metadata sync of activity-types failed.
- 6fe1f09: Register the Activity related-name virtual EntityFields on Activity Links and Activity Files so save-capture ResultTables match the base views. Also covers the consumer-blind CodeGen V (no Orders in Common), Organizations CascadeDeletes off, and Activity Types hierarchy virtuals.

### Patch Changes

- Updated dependencies [60804ac]
- Updated dependencies [6fe1f09]
  - @mj-biz-apps/common-entities@5.36.0
  - @mj-biz-apps/common-core-entities-server@5.36.0
  - @mj-biz-apps/common-actions@5.36.0

## 5.35.1

### Patch Changes

- eac151e: Declare BUSL-1.1 in mj-app.json. The LICENSE file and every package already
  state BUSL-1.1; the manifest still said ISC, so anything reading it saw the
  wrong license.
- Updated dependencies [eac151e]
  - @mj-biz-apps/common-actions@5.35.1
  - @mj-biz-apps/common-core-entities-server@5.35.1
  - @mj-biz-apps/common-entities@5.35.1

## 5.35.0

### Patch Changes

- cbd0e27: Add RelatedRecordCollection metadata configuration for People and Organizations (Contact Methods, Relationships, Child Organizations) and synchronize CodeGen output.
- Updated dependencies [1f07f2a]
- Updated dependencies [026b83e]
- Updated dependencies [4b4bcaa]
- Updated dependencies [cbd0e27]
  - @mj-biz-apps/common-entities@5.35.0
  - @mj-biz-apps/common-core-entities-server@5.35.0
  - @mj-biz-apps/common-actions@5.35.0

## 5.34.0

### Patch Changes

- Updated dependencies [2c8c1bc]
- Updated dependencies [ab9f88e]
- Updated dependencies [2f8dd2b]
- Updated dependencies [e69c364]
  - @mj-biz-apps/common-entities@5.34.0
  - @mj-biz-apps/common-core-entities-server@5.34.0
  - @mj-biz-apps/common-actions@5.34.0

## 5.33.2

### Patch Changes

- Updated dependencies [c2974b6]
  - @mj-biz-apps/common-entities@5.33.2
  - @mj-biz-apps/common-core-entities-server@5.33.2
  - @mj-biz-apps/common-actions@5.33.2

## 5.33.1

### Patch Changes

- Updated dependencies [6eae25b]
  - @mj-biz-apps/common-entities@5.33.1
  - @mj-biz-apps/common-core-entities-server@5.33.1
  - @mj-biz-apps/common-actions@5.33.1

## 5.33.0

### Patch Changes

- Updated dependencies [1ffb2a5]
- Updated dependencies [2c33643]
  - @mj-biz-apps/common-entities@5.33.0
  - @mj-biz-apps/common-core-entities-server@5.33.0
  - @mj-biz-apps/common-actions@5.33.0

## 5.32.0

### Minor Changes

- b5f34d2: PG fixes for CanonicalSchema and CodeGen

### Patch Changes

- Updated dependencies [b5f34d2]
  - @mj-biz-apps/common-core-entities-server@5.32.0
  - @mj-biz-apps/common-entities@5.32.0
  - @mj-biz-apps/common-actions@5.32.0

## 5.31.3

### Patch Changes

- 5346c70: Upgraded BAC to MJ 5.44; PostgreSQL install verified, seeds fixed.
- Updated dependencies [5346c70]
  - @mj-biz-apps/common-core-entities-server@5.31.3
  - @mj-biz-apps/common-entities@5.31.3
  - @mj-biz-apps/common-actions@5.31.3

## 5.31.2

### Patch Changes

- 969954b: fix(common): lowercase PostgreSQL app schema name in migrations to match physical schema
- Updated dependencies [969954b]
  - @mj-biz-apps/common-actions@5.31.2
  - @mj-biz-apps/common-core-entities-server@5.31.2
  - @mj-biz-apps/common-entities@5.31.2

## 5.31.1

### Patch Changes

- Updated dependencies [6e0ea6c]
  - @mj-biz-apps/common-core-entities-server@5.31.1
  - @mj-biz-apps/common-actions@5.31.1
  - @mj-biz-apps/common-entities@5.31.1

## 5.31.0

### Minor Changes

- 64200c7: Added PG support and MJ upgrade to 5.40.2

### Patch Changes

- Updated dependencies [64200c7]
  - @mj-biz-apps/common-core-entities-server@5.31.0
  - @mj-biz-apps/common-entities@5.31.0
  - @mj-biz-apps/common-actions@5.31.0

## 5.30.1

### Patch Changes

- Updated dependencies [a46ab44]
  - @mj-biz-apps/common-entities@5.30.1
  - @mj-biz-apps/common-core-entities-server@5.30.1
  - @mj-biz-apps/common-actions@5.30.1

## 5.30.0

### Patch Changes

- 49d5b9c: Add CoreEntitiesServer package with PersonEntityServer and LinkedUserID unique constraint
- Updated dependencies [49d5b9c]
  - @mj-biz-apps/common-core-entities-server@5.30.0
  - @mj-biz-apps/common-entities@5.30.0
  - @mj-biz-apps/common-actions@5.30.0

## 5.29.0

### Minor Changes

- b0b2d13: Adds BAC's first Metadata_Sync migration plus a Person.DisplayName computed column so consumers get correct seed data and friendly entity display names

### Patch Changes

- Updated dependencies [b0b2d13]
  - @mj-biz-apps/common-entities@5.29.0
  - @mj-biz-apps/common-actions@5.29.0

## 5.28.0

### Minor Changes

- b61bb46: Upgrade MJ to 5.33.0, regenerate BAC's CRUD sprocs with v5.33 tolerant signatures, and enable cascade deletes on Organizations.

### Patch Changes

- Updated dependencies [b61bb46]
  - @mj-biz-apps/common-entities@5.28.0
  - @mj-biz-apps/common-actions@5.28.0

## 5.27.1

### Patch Changes

- fa421da: Move `@memberjunction/*` and `@angular/*` deps to peerDependencies so consuming MJ apps resolve a single instance and avoid duplicate singletons.
- Updated dependencies [fa421da]
  - @mj-biz-apps/common-entities@5.27.1
  - @mj-biz-apps/common-actions@5.27.1

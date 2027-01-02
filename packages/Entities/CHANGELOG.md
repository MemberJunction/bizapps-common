# Change Log - mj_generatedentities

## 7.2.0

### Minor Changes

- 4bdd835: Add additive `Activity.ICalUID` (`NVARCHAR(255) NULL` / `VARCHAR(255) NULL`, historical backfill, and unique filtered index `UQ_Activity_ICalUID_StartedAt`) across SQL Server and PostgreSQL, canonicalize `ICalUID` across ORM and stored procedures, upgrade `ActivitySyncEngine` / `MSGraphCalendarSyncProvider` / `ActivityWriter` / `DatabaseConsentStore` to deduplicate calendar activities across multiple internal mailboxes by `ICalUID` (with recurring occurrence disambiguation and fallback to provider `ExternalID` when `ICalUID` is absent), and expose consumer-blind `ProjectMeetingToActivityTimeline(...)` for downstream apps to project customer-facing meetings onto the CRM Activity timeline with `ICalUID` deduplication, visibility enforcement, and withdrawal-safe enrichment.
- 6be0e57: Ship five Layer 2 built-in Data Explorer `MJ: User Views` plus two Entity-Bound 360° Record Dashboards (`Person 360 — Record Dashboard` and `Organization 360 — Record Dashboard`, with eight parameterized companion views wired into inline Grid Row Expansion) for BizApps Common, with paired `UI`-role `MJ: Resource Permissions`, updated `metadata/.mj-sync.json` sync ordering (`user-views` → `dashboards` → `resource-permissions`), and `docs/BUILT_IN_VIEWS.md`.
- 4b46600: Fix empty-string separator in organization party lookup queries (#389), add `SetZoneForTests` / `ClearZoneForTests` public test hooks to `BusinessTimeZoneEngine` (#301), declare `@types/node` in `packages/Entities` (#317), hide `bizapps-related-chips` when `(Navigate)` is unbound (#318), and add component delete-fallback tests for `AddressEditorComponent` (#305).
- c994cfb: Add PostgreSQL-only forward migration (`V202612220101__v7.2.x__Deduplicate_SchemaInfo.pg-only.sql`) to remove the duplicate `__mj_BizAppsCommon` `SchemaInfo` row, ensure exactly one canonical `__mj_bizappscommon` row remains on fresh installs and upgrades, and normalize mixed-case `Entity.SchemaName` rows (`ConsentPurpose`, `ContactMethodConsent`, `ContactMethodConsentHistory`) so `vwEntities` resolves cleanly on PostgreSQL.
- db02a5e: Add opt-in one-way User & Employee to Person synchronization (`UserEmployeePersonSyncService`, on-demand `Common.SyncUsersAndEmployeesToPeople` Action with `DryRun` preview and conflict-safe reporting, and a `Disabled`-by-default hourly Scheduled Job) plus dual-DB `Activity.MeaningfulnessScore` (0-5 CHECK-constrained `DECIMAL(3,2)` / `NUMERIC(3,2)`), `MeaningfulnessScoredAt`, and non-PII `MeaningfulnessReason` columns with regenerated entity/GraphQL types, `ActivityMeaningfulnessInferProcessor` privacy sanitizer, and a one-click-enable Knowledge Hub Feature Pipeline (`Activity Meaningfulness Scoring`).
- 57aaa7d: Add dual-dialect (SQL Server + PostgreSQL) schema, declarative metadata, CodeGen entities/resolvers/forms, and server engines for External Identities (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy with `ApolloExternalIdentityDriver` and `LinkedInExternalIdentityDriver`, and `CommonExternalIdentityEntityStore`), Association / Organization Job Posting Crawler (`OrganizationJobsPage` with `Priority`, `OrganizationJobPosting` wired to `JobFunctionID`/`SeniorityLevelID` and shared Feature Pipeline classification, `OrganizationJobCrawlRun`, and `OrganizationJobCrawlerService` with 3-layer member job board filter, 2-miss close guard, and 180-day repost linking), and Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, and `PositionChangeEvaluator` wired to the `Activity.MeaningfulnessScore` warmth gate).
- 804ef06: Migrate Job Function and Seniority classification to first-class MemberJunction Feature Pipelines (`Job Function and Seniority Derivation` on `MJ_BizApps_Common: People` and `Relationship Job Function and Seniority Derivation` on `MJ_BizApps_Common: Relationships`). Both pipelines use dynamic database-backed `lookup` constraints rendered via `{{ ConstraintBlock }}`, prompt-injection-resistant system/user message separation (`Context.RecordAsUserMessage`), per-output confidence floors (`MinConfidence: 0.5` on `JobFunctions`, `JobFunction`, and `SeniorityLevel`), checksum watermarking (`WatermarkStrategy: 'Checksum'`, `SkipUnchanged: true`) so title changes are detected on subsequent pipeline runs while unchanged titles are skipped, deterministic inference (`Temperature: 0`, `Seed: 42`), title-keyed deduplicating feature value caching, and golden-set activation gates (`EVAL-COMMON-0001` and `EVAL-COMMON-0002`). Registers `JobFunctionSeniorityInferProcessor` in `@mj-biz-apps/common-server` to enforce pre-cache structural validation (fail-closed lookup checks, non-empty `SeniorityLevel`, unique normalized `JobFunctionID`s, complete child items, deterministic `Sequence` ordering, secondary confidence pruning, and sub-floor `< 0.5` abstention invariants for `"Unknown"` seniority and `null` job functions). Adds `Education & Training` to `JobFunction`, `Unknown` (`Sequence: 0`) to `SeniorityLevel`, child-row reconciliation stamping `Source='Derived'` on `PersonJobFunction`, and a dual-engine (SQL Server + PostgreSQL) idempotent row-provenance-gated data migration restamping legacy pipeline-created `PersonJobFunction` rows (verified via non-dry-run `writeBack.createdChildIDs`) without transferring ownership of manual assignments.
- 7c35e1f: Require MJ 6.3.0-edge.8 for temporary PostgreSQL schema grants on managed hosts. Use lowercase migration history on new PostgreSQL installations.

  Add opt-in, rule-set-scoped phrase redaction for Activity Sync. Withdrawal now clears derived scores and scrubs Record Change payloads, including earlier withdrawals. The server reserves the `withdrawn:` prefix for consent withdrawals. Pause Activity writes and sync until the updated server, worker and migrations are all deployed.

- 55ed76d: Curate `(Default)` view columns for `MJ_BizApps_Common: People` (6 columns: `DisplayName`, `Title`, `CurrentOrganizationName`, `PrimaryEmail`, `PrimaryPhone`, `Status` with explicit column widths) and `MJ_BizApps_Common: Organizations` (7 columns: `Name`, `OrganizationType`, `Website`, `PrimaryPhone`, `PrimaryAddressCity`, `PrimaryAddressCountry`, `Status`), hiding redundant/duplicate fields and pinning `AutoUpdateDefaultInView: false` so CodeGen preserves these defaults.
- 5655f02: Fix PostgreSQL `Entity.SchemaName` casing for the three Contact Method Consent entities (`ConsentPurpose`, `ContactMethodConsent`, `ContactMethodConsentHistory`), restore any `EntityField` / `EntityFieldValue` metadata pruned by `R__RefreshMetadata.pg-only.sql` on upgraded PostgreSQL hosts running MJ v6.1.0+, and add CI + `pg-finalize.mjs` guards to prevent recurrence.
- 86b3567: Add structured `Relationship.IsTopExecutive` classification and generic mover-safe enrichment sync adapter:

  - Add additive `Relationship.IsTopExecutive BIT NOT NULL DEFAULT (0)` column with paired SQL Server and PostgreSQL migrations, view refreshes (`vwRelationshipsGenerated` + `vwRelationships`), CRUD procedure updates, and generated ORM/GraphQL schema types.
  - Extend the Relationship Job Function & Seniority Feature Pipeline (`818BCBB4-36DB-4CB8-A959-E7A68748C537`) prompt, output mapping, pre-cache validator (`JobFunctionSeniorityInferProcessor`), and golden-set test suite (`EVAL-COMMON-0002`, expanded with 28 new positive/negative `IsTopExecutive` edge cases to 64 total cases).
  - Export `CommonApolloMoverSyncAdapter` bridging MemberJunction's `ApolloPersonSyncEngine` (`IApolloPersonStoreAdapter`) to BizApps Common's `Person`, `Organization`, `Relationship`, `ContactMethod`, and optional multi-provider `PersonExternalIdentity` entities, with mover-safe end-dating (`Status = 'Ended'`), historical email preservation, and a structured `OnPersonEmployerMoved` hook carrying `{ personId, originOrganizationId, destinationOrganizationId, newRelationshipId, jobFunctionCode, seniorityLevelCode, isTopExecutive }`.

### Patch Changes

- 832022d: Harden repository and CI guards: reject exact own-package version pins (#342), allow `refs/tags/` expressions and catch REST merges in `check-release-pushes` (#339, #334), reject shallow clones, `.mj-sync.json` defaults drift, and boilerplate-only seeds in `check-release-seed-cadence` (#337, #336, #335), remove unused `simple-git` devDependency (#332), tighten nested-delete and layered-view unit guards (#328, #325), and add local `lint:entityfield-sequence` / `lint:no-prune` scripts (#322).
- ad8c9f3: Scrub internal, customer, and personal references from package sources, tests, prototypes, and changelogs, replacing fixture domains, identities, and example tags with generic neutral examples (no runtime behavior change).

## 7.1.0

### Minor Changes

- f1e0705: Add per-connection overlap lock/lease on `ActivitySyncConnection` (`LockedAt`, `LockToken`, `LockedByInstance`, `LockExpiresAt`) and `Activity.IsAutoReply` (`BIT NOT NULL DEFAULT 0`):
  - `ActivitySyncEngine` acquires a token-scoped overlap lock (default 20-minute lease matching the hourly job's `MaxRuntimeMinutes`, configured in `limits.config.ts`) via dialect-neutral conditional `ExecuteSQL` (mirroring `ScheduledJobEngine`) once per connection in `RunConnections` (or in standalone `Run`), renews it after `Fetch`, after `Gather`, throttled every 60 s in the item loop, and before finalization/position stamping (`setAsideStuckItems`, extensions, consent sweep, calendar backfill, and surface watermark), aborting via `failClosed` without stamping health if the lock is lost, and conditionally releases it in `finally`.
  - On contention (`Locked: true`), no failed `ActivitySyncRun` is written, `stampConnectionHealth` is skipped, `FleetRunResult.Success` is not cleared, and `FleetRunResult.Locked` counts skipped connections (reported in the action summary when non-zero).
  - Adds `Activity.IsAutoReply` (`BIT NOT NULL DEFAULT 0`) schema column and edit-mode checkbox in `ActivityIdentityComponent`; the automated-reply header detector is deferred pending real-mailbox header verification.
- d99d45c: Regeneration-only `@memberjunction/cli@6.3.0-edge.4` CodeGen catch-up on `next` (no schema DDL changes):
  - Captures verbatim `EntityUniqueKey`, `EntityIndex`, `EntityFieldValue`, base view, FK index, and CRUD stored-procedure updates emitted by `6.3.0-edge.4` in `migrations/V202612171200__v7.1.x__MJ_6_3_Edge4_CodeGen_Regen.sql` (PostgreSQL twin is release work per `CLAUDE.md`).
  - Regenerates `packages/Server/src/generated/graphql-schemas/__mj_BizAppsCommon.ts` (removes legacy per-entity `Run<E>View*` / `<E>(pk)` read operations and `Run<E>ViewResult` wrapper types dropped by `@memberjunction/codegen-lib@6.3.0-edge.4`; zero hand-written callers found across BizApps packages or downstream hosts).
  - Regenerates entity/schema outputs and generated Angular form templates from the same CLI run, appends an entity-scoped `spUpdateExistingEntityFieldsFromSchema` call for the 3 entities whose virtual view-joined columns became nullable (`AllowsNull` 0 → 1) after base-view regeneration (5 fields total), and adds the matching `|| ''` null guard in `contact-method-list.component.ts`.
  - Adds `@memberjunction/core-entities` (`>=6.3.0-edge.4 <6.4.0`) as a peer dependency on `@mj-biz-apps/common-entities` and exports the generated typed query wrappers (`packages/Entities/src/generated/queries/`) for Common's three approved reusable queries (`Common: Activity With Contact History`, `Common: Party Lookup Organizations`, `Common: Party Lookup People`).
- a392074: Add PostgreSQL counterparts (`.pg.sql` and `MJ: Query SQLs` entries) for all five stored queries under `metadata/queries/`, remove SQL Server schema brackets from the Job Function & Seniority `ScopeFilter` and `packages/IntegrationTests/src/sandbox-sync.ts` subquery filters, and add a self-tested CI parity guard (`.github/scripts/check-pg-query-parity.mjs`) wired into `.github/workflows/repo-checks.yml`.
- 8c5a24f: Add PostgreSQL counterparts for V202612171200 and V202612171210 and add consolidated v7.1.x Metadata_Sync migration (SQL Server + PostgreSQL) shipping new Common widgets, Person.Email BeginsWith search predicate, PostgreSQL QuerySQL variants, and bracket-free RecordProcess ScopeFilter.

## 7.0.2

## 7.0.1

## 7.0.0

### Major Changes

- f31dcf3: Release v7.0.0 for MemberJunction 6.3 (`>=6.3.0-edge.4 <6.4.0`), publishing directly from `next` through `main` and transitioning the 6.2 line (`lts/6.2`) to formal LTS.

### Minor Changes

- 415b383: Fix the Activities, Organizations and People screens on large hosts (#542).

  - Activities page: the page scrolls; the timeline is a server-side feed paged with Load more; the KPI figures are database counts for the current filter; search runs in the database over the text columns, and an email address or domain finds the activities linked to those people, organizations or addresses; withdrawn activities are left out; a failed load shows an error with Try again instead of an empty list. The page query follows `IX_Activity_StartedAt` so it stops after one page, and the counts load after the timeline.
  - Activity drawer: shows Visibility, the mailbox, the people and records grouped by role (by record name), and the full body.
  - Activity record: the Thread panel shows only for an activity in a thread and walks the thread on indexed columns (the old panel filtered on the computed `RootParentActivityID`: 17 s per record at 350k activities); Participants shows record names and an error state instead of "none" when it fails.
  - Organization and Person records gain an Activities section. The org chart draws the organization's own parent and subsidiaries instead of the first 1,000 organizations by name.
  - Organizations and People lists have one search box; hierarchy bookkeeping fields are hidden from the generated forms.
  - Directory: the people-per-day query no longer reads a table function in FROM, which MJ 6.3's query relation gate refused.
  - `@mj-biz-apps/common-entities` exports the withdrawal marker (`ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX`, `IsWithdrawnActivity`, `NotWithdrawnActivityFilter`).

- 10178ae: Add additive, nullable `Activity.ArtifactID` foreign key referencing `[__mj].[Artifact]([ID])` with filtered nonclustered index `IDX_AUTO_MJ_FKEY_Activity_ArtifactID` (`WHERE [ArtifactID] IS NOT NULL`) and deterministic PostgreSQL `.pg.sql` parity (`split-bake v1`), establishing `Common.Activity` as a Category B Hybrid Spine. Preserves `<2s` frictionless quick capture (`ArtifactID = NULL`, zero auto-created Artifacts) while adding opt-in linked MJ Doc hydration, badges, picker/expand/unlink UI components (`<bizapps-activity-composer>`, `<bizapps-activity-artifact-badge>`, `<bizapps-activity-artifact-section>`), OpenApp v3 `<mj-page-layout>` resource parity, dual-DBMS cross-stack integration tests, and the MJ Docs vs. MJ: Comments vs. Quick Notes rubric.
- 47f3d0a: Bind RLS-safe core `Get Records` and `Get Record` actions to the `Common Directory & Activity` Chief of Staff skill so live executive directory briefings can query `MJ_BizApps_Common` entities under the calling user's permissions.
- 67cd036: Distill the four MJ 6.3 edge-only migrations into a single consolidated migration pair (`V202612170000__v7.0.x__MJ_6_3_Consolidated_Edge.sql` and `.pg.sql`), update `changes.yml` with band-aware migration timestamp watermarks, and add the standalone `prepare-metadata-sync.yml` workflow.
- 5e792b3: Register `EntityField` metadata and refresh `vwActivityLinks` for the persisted computed `ActivityLink.RecordUUID` column added in `V202612080900`.
- 7ca8d3e: Register `UQ_Organization_LinkedCompanyID` in MJ's `EntityUniqueKey` on hosts that installed the `Organization.LinkedCompanyID` migration on MJ 6.2, where that table did not exist yet. Edge-only: needs MJ 6.3.
- 4cd9a6a: Add `Person.SupervisorPersonID` (nullable self-referential FK with `IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID`), cycle-safe recursive reporting view `vwPersonReportingChain`, `'Reports To'` relationship type metadata, and `SyncEmployeesToPeople` stored procedure/routine across SQL Server and PostgreSQL.
- 394a851: Include #542 metadata updates (Activity Files/Links icons, hierarchy bookkeeping form-field flags, and `Common: Directory People Per Day` query) in `V202612170100__v7.0.x__Metadata_Sync`.

### Patch Changes

- 2ab211b: Add `CommonEngine` (`BaseEngine` / `BaseSingleton`) caching all bounded reference/taxonomy tables with O(1) lookup maps, multi-provider & impersonation safety, permission gating (`GetUserPermisions`), and incremental bounded `People`/`Organizations` ID batching with `BaseEntity` event invalidation. Collapse sequential and `Promise.all` `RunView` calls into batched `rv.RunViews([...])` calls with `RunView.FromMetadataProvider(...)`, narrow `Fields`, and RLS-safe two-step entity reads across `Entities`, `Angular`, and `ActivitySync`. Document the Canonical 5-Rule Performance Standard in `CLAUDE.md` and `AGENTS.md`.
- 3309e4b: Complete Epic 1b limits sweep, typed limits configuration resolvers (`limits.config.ts`) across Angular, ActivitySync, Entities, and Server, inline `ProtocolLimit` rationale annotations, CI static gate updates, and unit + Playwright verification.

## 5.67.0

## 5.66.0

### Minor Changes

- 8bae1a8: Field-level security is now on for `MJ_BizApps_Common: People`. It lets an app such as Collaboration give guest and participant roles People's name and email fields without phone, birth date, gender or address. The migration also gives every role that can read People a permission row on each field, computed from the host's own People permissions with MemberJunction's snapshot rule, so no role's access changes until an administrator tightens a field. If a role ever loses People fields after this release, save any People Entity Permission in the UI: MemberJunction then reconciles People's field permissions for all roles. Entities that extend People, such as `MJ_BizApps_Sales: Sales Contacts`, apply the same People field rules. Applies on SQL Server and PostgreSQL hosts. Requires MemberJunction 6.2.1 or later (already the floor).
- d888586: Adds a resolver between MemberJunction users and People, exported from `@mj-biz-apps/common-entities` (browser-safe, so Angular and server code can both use it). `People.LinkedUserID` has been deprecated since 5.33.0; a platform now binds a user to a Person through an IS-A subtype of People and records it on the user's `LinkedEntityID` / `LinkedEntityRecordID`. The resolver reads that link first and falls back to `LinkedUserID` for users without one.

  - `ResolvePersonIDForUser` and `ResolvePersonIDsForUsers`: user to Person, with an optional `ActiveOnly` filter on Person status.
  - `ResolveUserIDForPerson` and `ResolveUserIDsForPeople`: Person to user, active users first when several link one Person.
  - `IsPeopleEntity` and `LinkedPersonRecordID`: the checks the resolvers use, for callers that already hold the user record.

  Lookups throw on a failed read, so a caller can tell an error from a missing link. Apps that copied their own `person-user-link.ts` can switch to this export once they raise their common floor (#254).

## 5.65.0

### Minor Changes

- 9365ded: Release seed for the Job Function and Seniority scope filter: `V…__v5.65.x__Metadata_Sync` updates the "Job Function and Seniority Derivation" record process's ScopeFilter to the `ID NOT IN (SELECT PersonID …)` form, by ID and only when the record process exists. It has a Postgres counterpart.

## 5.64.0

### Minor Changes

- eb8654d: Release seed for the Directory dashboard fix: `V…__v5.64.x__Metadata_Sync` updates the `Common: Directory Dashboard Summary` query's SQL and adds its result fields, and creates the `Common: Directory People Per Day` query with its fields. The summary update is applied by ID; everything else is create-only, guarded on its ID or key. It has a Postgres counterpart.

## 5.63.0

### Minor Changes

- 0a36764: The 5.63 Metadata_Sync ships the Sync Activities action's DryRun and ConnectionIDs inputs and its updated description, so a host that upgrades by migration gets the same metadata as one that ran `mj sync push`. It has a Postgres counterpart. Field-level security for People stays held back.
- b32b175: Move to MemberJunction's 6.2 LTS line: every `@memberjunction/*` range and the core/global overrides are `^6.2.1` (exact `6.2.1` devDependency anchors), and `mjVersionRange` is `>=6.2.1 <7.0.0`. Hosts must run MJ 6.2.1 or later to install this release.

## 5.62.0

### Minor Changes

- 432d122: The 5.61 Metadata_Sync's Postgres counterpart checks the function signature against the schema name as PostgreSQL stores it (`__mj_bizappscommon`). Before, the check never matched, so a host whose functions take only the jsonb signature failed at the first record.

## 5.61.0

### Minor Changes

- 7837132: The 5.61 Metadata_Sync ships the Marketing and Transactional consent purposes, the contact types' message types, and Configuration on People, Organizations, Addresses and ten entity relationships, so a host that upgrades by migration gets the same metadata as one that ran `mj sync push`. It and the Contact_Method_Consent migration have Postgres counterparts. Field-level security for People stays held back: the People update keeps the host's EnableFieldLevelSecurity.
- cbf55ed: Consent per contact method, per purpose, optionally per requesting organization. A new `ConsentPurpose` lookup, ordered by `Sequence`, says what a consent is for, seeded with the generic Marketing and Transactional (apps add their own). `ContactMethodConsent` holds one current status (Not Specified, Opted In, Opted Out) per contact method, optional purpose and optional `RequestingOrganizationID`, so one email can say yes in general, no to newsletters, or yes to one organization and no to another. `ContactMethodConsentHistory` keeps one row per change: the status it set, when it took effect, its source (Web Form, Unsubscribe Link, Import, Staff or Other, default Staff), the specifics in `ConsentDetails`, and who recorded it. `ContactType` links to MJ's Communication Base Message Types so each type is known to be Email, Phone or SMS. `ContactMethodConsentEntity.Save` writes the history row with a direct status change, and `ContactPreferenceEngine` provides `CanContact`, `SetConsent` and `OptOutByValue`, each scoped by purpose and requesting organization, for Comms' send-time hook; an unknown purpose is refused. The contact method list shows a badge per consent with the history on hover and a General dropdown plus one per purpose on add and edit.

## 5.60.0

### Minor Changes

- 9870cd5: The 5.60 Metadata_Sync ships the re-keyed "Job Function and Seniority Derivation" AI Prompt, its prompt model and the job-function Record Process, all under the prompt's new ID (#408). The re-key migration that runs before it has already moved those rows, so the seed re-asserts their metadata values and changes nothing on a host that ran it. It has a Postgres counterpart. Field-level security for People stays held back, as in every release since 5.48.
- 62413dc: Re-key the "Job Function and Seniority Derivation" AI Prompt from `7C46041F-0412-4C2E-9B9E-3ED61D32210C` to `19736B1D-923B-4BB7-AAE8-9A98D9B25C1E`, so a host with common installed on MJ 6.1.x can migrate MJ to 6.2.0 (#408, MemberJunction/MJ#4939).

  - Migration `V202611041900` (SQL Server and PostgreSQL): when `7C46041F` is common's prompt (template `B8221E1A…` or prompt model `FE550867…`), copy it to the new ID, repoint every foreign key and the job-function Record Process `Configuration`, and delete the old row. On any other host it does nothing.
  - Metadata: the prompt and its Record Process now use the fixed new ID.
  - Host order: install this release while still on MJ 6.1.x, then migrate MJ to 6.2.0 with the 6.2.0 CLI.

## 5.59.0

### Minor Changes

- 37aa16a: The 5.59 Metadata_Sync ships the UI role's create permission on Activities and Activity Links, finding each host's permission row by entity and role, so a host that upgrades by migration lets a UI-only user log an activity the same way as one that ran `mj sync push`. It has a Postgres counterpart. Field-level security for People stays held back, as in every release since 5.48.
- aa06aeb: The UI role can now create Activities and Activity Links, so a UI-only user can log an activity by
  hand, such as a note on a deal. Before, the role could only read them and the save was refused.
  Update and delete stay off for the UI role.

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
- 5336ee1: The release now ships the Company Sender Identities metadata in its Metadata_Sync migration, and adds the PostgreSQL versions of that migration and of the Company Sender Identity migration.

## 5.57.1

## 5.57.0

### Minor Changes

- 692f407: The 5.57 Metadata_Sync ships the Party Lookup Organizations query change and the form and search settings for the new Organizations Acronym field, so a host that upgrades by migration gets the same metadata as one that ran `mj sync push`. It and the Organization_Acronym migration have Postgres counterparts. Field-level security for People stays held back, as in every release since 5.48.
- eacf9d3: Organizations have an Acronym (up to 20 characters), shown in the Organization Identity section of
  the form. The organization pickers find an organization by its acronym as a starts-with match, and
  show the acronym next to the website domain under the name ("NAR · nar.realtor"). The built-in
  organization search matches it the same way.

## 5.56.0

### Minor Changes

- 8b8e5cd: Release seed for 5.56: `V202610222015__v5.56.x__Metadata_Sync.sql` and its PostgreSQL counterpart carry this release's metadata to hosts, which install by migration and never read `metadata/`. It ships the two party-lookup queries, the form placement of the new `Person.EmailDomain` and `Organization.WebsiteDomain` fields, and `EntityIDFieldName` on two polymorphic `RecordID` fields. People field-level security stays held back, as in every release since 5.48. Also adds the PostgreSQL counterpart of `V202610211654__v5.56.x__Party_Lookup_Domain_Columns`, with the two computed columns written as `GENERATED ALWAYS AS (...) STORED` (the converter cannot translate T-SQL computed columns).
- d790620: Fast party lookup for Person and Organization foreign keys.

  A migration adds two stored, indexed computed columns: `Person.EmailDomain` (the lower-cased text after the `@` of Email) and `Organization.WebsiteDomain` (the lower-cased host of Website, without scheme, `www.` or path). Two metadata queries, `Common: Party Lookup People` and `Common: Party Lookup Organizations`, prefix-match indexed base-table columns (TOP 20, no count). The new `bizapps-party-field` component (`PartyFieldComponent`) lists nothing until two characters are typed, then searches by last name, display name, email or email domain for people, and by name, legal name or website domain for organizations. Apps whose foreign key points at a subtype pass their own query with the same contract: columns `ID`, `Name`, `Detail`; parameters `Term` and `Domain`.

- 01b4cc4: `metadata/entities/.polymorphic-fk-entity-fields.json` gives every `MJ: Entity Fields` entry a `primaryKey` lookup (`@lookup:MJ: Entity Fields.EntityID=@lookup:MJ: Entities.Name=<entity>&Name=<field>`). The entries had none, and `mj sync push` creates a new row for any record without a `primaryKey`, so on a fresh database it tried to insert a second field row with a NULL `EntityID` and the app's whole metadata push rolled back. With the lookup, push updates the field row CodeGen created and sets its `EntityIDFieldName`.

## 5.55.0

### Minor Changes

- aa193b3: Add missing `IDX_AUTO_MJ_FKEY_*` foreign key indexes on `ActivityFile`, `ActivityLink`, `Person`, `PersonJobFunction`, and `Relationship`, and add CI schema consistency checks verifying FK index coverage.
- 575a10c: Moves to MemberJunction 6.1.6 (`mjVersionRange` `>=6.1.6 <7.0.0`). The 5.55 Metadata_Sync ships People.LinkedUserID as an active, documented field (Status Active, new description, AutoUpdateDescription off), with its Postgres counterpart. SaveReturnMode `datestamps_only` on Activity Sync Runs and Activity Sync Run Details is withdrawn until an MJ release supports it. Field-level security for People stays held back, as in 5.48 through 5.54.

## 5.54.0

### Minor Changes

- 70960e4: Readable record names for Addresses, Relationships, Address Links and People.

  - **Addresses**: new stored, indexed `DisplayName` column, a one-line label in US order (`123 Main St, Springfield, IL 62701, United States`), with blank parts skipped. It replaces `Line1`, which can be empty, as the name field. `vwAddressLinks.Address` and `vwActivities.Address` now show this label.
  - **Relationships**: `vwRelationships` becomes a layered view (`vwRelationshipsGenerated` plus a thin wrapper) that adds `DisplayName` = `From → To (Type)`, for example `Jane Smith → Acme (Employee)`. It replaces `Title` as the name field.
  - **Address Links**: the name field is now `Address` (the linked address's label) instead of `AddressType`.
  - **People**: `DisplayName` now skips blank name parts and includes `Suffix` (`John Smith Jr.`).
  - **Geocoding**: Address's `Line1`, `City`, `StateProvince`, `PostalCode` and `Country` are now tagged `GeoAddress` / `GeoCity` / `GeoStateProvince` / `GeoPostalCode` / `GeoCountry`, so an Address saved without coordinates can be geocoded from its parts (the new `DisplayName` stays untagged). Activity's free-text `Location` is no longer tagged `GeoAddress`, so saving an Activity no longer calls the geocoder or writes a failed `RecordGeoCode` row; `vwActivities` drops the `vwRecordGeoCodes` join and Activities lose the `__mj_Latitude` / `__mj_Longitude` fields (`_mj__Latitude` / `_mj__Longitude` in GraphQL). Address Links are pinned as not geocoded.

  Five migrations (`V202610151046`, `V202610151047`, `V202610151048`, `V202610151049`, `V202610151050`). The name-field settings and the Address geo tags reach hosts in the release metadata seed. PostgreSQL counterparts are left to the release build.

- a5cd21a: The 5.54 Metadata_Sync ships the name-field settings for Addresses, Relationships, Address Links and People (6 Entity Fields) and pins Address Links as not geocoded, so a host that upgrades by migration gets the same metadata as one that ran `mj sync push`. The five 5.54 schema migrations and the Metadata_Sync now have Postgres counterparts. Field-level security for People stays held back, as in 5.48, 5.51 and 5.53.

## 5.53.1

## 5.53.0

### Minor Changes

- 1045bc7: The 5.53 Metadata_Sync ships the 15 CHECK-constraint validators pinned in metadata/generated-codes since 5.52, so a host that upgrades by migration gets the same validator rows as one that ran `mj sync push`. It has a Postgres counterpart. Field-level security for People stays held back, as in 5.48 and 5.51.
- c842ff1: Pins the remaining 15 CHECK-constraint validators as `GeneratedCode` rows in `metadata/generated-codes/`, copied unchanged from the generated entity classes, so regenerating from migrations reuses every validator instead of asking the AI again. No generated code changes. The next release seed carries the rows to hosts.

## 5.52.0

### Minor Changes

- 88eb6ae: Restores `spCreatePerson` / `spUpdatePerson` `@PhotoURL` to `NVARCHAR(MAX)`. The v5.45 job-function migration re-emitted both procs at the old 1000-character width, so SQL Server silently truncated every Person photo URL longer than that — inline data-URI avatars were stored cut off at exactly 1000 characters and never rendered. Truncated values must be re-saved by their source.

### Patch Changes

- 73019c2: MemberJunction packages are peer dependencies with caret ranges (`^6.1.5`, no `~`, nothing in
  `dependencies`), so a 6.2 host keeps one copy of MemberJunction instead of installing a second 6.1
  tree. devDependencies and the root `pnpm.overrides` use the same `^6.1.5` floor. Adds
  `check-dependency-model` to CI.

## 5.51.0

### Minor Changes

- c588769: New SQL function `[__mj_BizAppsCommon].[fnBusinessDayOf](@At DATETIMEOFFSET) RETURNS DATE`, with a
  PostgreSQL twin `__mj_bizappscommon."fnBusinessDayOf"(at timestamptz) RETURNS date`
  (migration `V202610062305__v5.51.x__Business_Day_Of`). It
  returns the calendar day an instant falls on in the business time zone, reading the zone from
  `fnBusinessToday()` so the two always agree, and NULL for NULL. Queries use it instead of
  `AT TIME ZONE bt.SqlZone`, which MJ's SQL parser cannot parse. A `DATETIME`/`DATETIME2` argument is
  read as UTC; do not pass a `DATE` column (west of UTC it comes back a day early).
- 679bfe0: The 5.51 Metadata_Sync ships what metadata/ added or changed since 5.48: the form layout (field categories, form sections and display names on 59 fields), the FieldCategoryInfo / FieldCategoryIcons entity settings, the three generated validators (ValidateEffectiveToAfterEffectiveFrom, ValidateCapturedContentAndEncryptionKeyCoexistence, ValidateExternalIdAndSourceSystemCoexistence) and the directory dashboard query's business-day people counts. Field-level security for People stays held back, as in 5.48. The seed is idempotent and safe on a host that already ran `mj sync push`.
- f3588b3: People and Organizations no longer carry the virtual `__mj_Latitude` / `__mj_Longitude` fields
  (migration `V202610062130__v5.51.x__Drop_Person_Organization_Virtual_Geo_Fields`; #215). MJ CodeGen
  joins `vwRecordGeoCodes` only for geo-source entities, so once a host ran CodeGen these four
  EntityField rows named columns `vwPeople` / `vwOrganizations` no longer produce: reads selected missing
  columns and every later CodeGen run failed on `UQ_EntityField_EntityID_Sequence`. The migration
  recreates `vwPeopleGenerated` / `vwOrganizationsGenerated` in CodeGen's shape, refreshes the two
  wrappers, and deletes the four rows. Coordinates for both come from the primary Address
  (`PrimaryAddressLatitude` / `PrimaryAddressLongitude`).

### Patch Changes

- d325500: Build, test and generate against MemberJunction's 6.1 LTS line.
  Every `@memberjunction/*` range moves from
  `^6.1.0-edge.6` to `~6.1.5`, `mj-app.json` declares `>=6.1.5 <7.0.0`, and the generated code is
  regenerated on 6.1.5 from a database built from migrations. Nullable `__mj_` columns such as Address
  `__mj_Latitude` / `__mj_Longitude` are now declared nullable in the GraphQL types
  (MemberJunction/MJ#4603), so a record with no geocode loads.

## 5.50.2

## 5.50.1

## 5.50.0

### Minor Changes

- dde861a: Repair `vwRelationships`, `spCreateRelationship` and `spUpdateRelationship` on hosts where bizapps-forms (up to 0.14.x) replaced them with stale copies (#219).

  On those hosts every `MJ_BizApps_Common: Relationships` save failed with `@JobFunctionID is not a parameter for procedure spCreateRelationship`, and `vwRelationships` had no `JobFunction` or `SeniorityLevel` column. A new migration re-creates the three objects at their current definitions. On an undamaged host it replaces each with an identical copy.

  The migration runs once. A host that later installs bizapps-forms 0.14.x or earlier is damaged again; install Forms 0.15.0 or later.

## 5.49.0

### Minor Changes

- ac184f2: `Address.Line1` and `Address.City` are now nullable, so an address row may record a location
  (country, region, postal code) before a street line and city are known.

  The migration alters both columns to `NULL` (types and lengths unchanged) and updates their column
  descriptions. CodeGen regenerates `spCreateAddress` / `spUpdateAddress` with `@Line1_Clear` /
  `@City_Clear` parameters, and the generated entity and GraphQL types for `Line1` and `City` become
  `string | null`.

## 5.48.0

### Minor Changes

- 4222b02: The 5.48 Metadata_Sync takes People `PrimaryEmail` and Organization `Website` out of user search (#199), so the new lookup indexes can answer Bill To Person and Bill To Organization lookups in milliseconds. Two matches go away: a person's primary contact-method email that differs from `Person.Email`, and Organization website search. Field-level security for People (#186) is declared in metadata but not shipped yet. It needs an MJ 6.1.4 floor and host-side permission rows, so People access on hosts is unchanged.
- e67224c: People and Organization pickers can now answer in milliseconds on large databases instead of timing out. Every column the curated user search uses now has an index, and the People and Organizations views join addresses in a way SQL Server can index. On a restored 1.2M-person production-scale database, a lookup for a rare name went from 15-19 seconds to 2-5 ms (People) and 2-4 ms (Organizations). On PostgreSQL, the prefix-searched columns are indexed with pattern operator classes, so `LIKE 'x%'` can use them under the default collation.

  Two matches go away. People search no longer looks at the computed PrimaryEmail, so a person is no longer found by a primary contact-method email that differs from `Person.Email`. `Email` itself still matches exactly. Organization search no longer includes Website: most stored values carry a scheme (`https://...`), which `BeginsWith` never matched, and an unindexed field in the search would force a scan. Both search settings are metadata, and they ship in this release's Metadata_Sync (`V202609301930__v5.48.x__Metadata_Sync.sql`), so installing 5.48.0 applies the indexes and the search settings together.

### Patch Changes

- 680a2de: Addresses open again. Every Address single-record load failed with `Cannot query field
"_mj__Latitude" on type "mjBizAppsCommonAddress_"`.
  `vwAddresses` exposes the native coordinates as MJ's geo virtual fields `__mj_Latitude` and
  `__mj_Longitude`, and migration V202609101800 registers both as EntityFields. The client asks for
  every EntityField, but the Address GraphQL type was not regenerated after that migration, so it
  lacked both. It now declares them as nullable floats, as Activities, Organizations and People
  already do. The Address entity class also gains the matching read-only `__mj_Latitude` and
  `__mj_Longitude` getters.

## 5.47.0

### Minor Changes

- 0d8364d: `Metadata_Sync` for 5.47: the metadata added or edited since the 5.38 seed now reaches hosts.

  `V202609282100` creates the records no migration named until now (job functions, seniority levels,
  the sentiment tags, the activity-history query, user views, prompts, record processes, the
  `DefaultSellingCompanyID` setting, and six action rows) and carries the edits to records that
  already ship: the search-API curation, the Address geo pin, the Image extended types, and the
  LogActivity binding changes from #195 and #197.

  It also applies the Activity Sync Run Details permissions: the 5.38 seed's update matched no row
  on any host, and the Integration row was never seeded. The UI role loses read on that entity and Integration drops to create only, as `metadata/`
  declares. The six sentiment tags gain the `DisplayName` MJ core requires.

- b8584a5: Add `ExternalFieldLimitEngine`: reads the field lengths of external systems (Business Central, BILL and other connectors) from `MJ: Integration Object Fields`, returns the smallest limit across the fields a value feeds, and builds a rejection message naming the field and the limit. Apps use it to reject over-long values on save and before sending, instead of failing later at sync. A target with no recorded length is an error, not a pass.

  Configure it with a user who can read `MJ: Integration Objects` and `MJ: Integration Object Fields`; on a server, use the system user. If a user without that access configures it, the next `Config` reloads instead of keeping the empty result, and until a reload succeeds each check says it could not run instead of throwing. Installed metadata changes reach a running server only when `LocalCacheManager` is initialized; otherwise they apply after a restart or `Config(true)`.

## 5.46.3

## 5.46.2

## 5.46.1

## 5.46.0

### Minor Changes

- 12a6de8: Add Activity Tagging & Sentiment feature pipeline (FP-7 / P2-1).

  - Database schema and migration:
    - `Activity.SentimentScore`: Bounded decimal column `DECIMAL(4,3)` (-1.000 to +1.000) for activity sentiment.
    - Recreates `vwActivities` to include `SentimentScore`.
    - Updates `spCreateActivity` and `spUpdateActivity` with `@SentimentScore` parameter.
    - Appends `EntityField` for `SentimentScore` on `MJ_BizApps_Common: Activities`.
  - Metadata:
    - `Common: Activity With Contact History` query retrieving target activity and linked contact's historical baseline.
    - `Activity Tagging and Sentiment Derivation` prompt with contact baseline analysis.
    - `Sentiment` taxonomy root tag with child tags (`Positive`, `Neutral`, `Negative`, `EscalationRisk`, `Urgent`).
    - `Activity Tagging and Sentiment` Feature Pipeline Record Process (`WorkType: 'Infer'`, `Cacheable: false`, `Watermark: 'Checksum'`).

- 2f28572: Add Job Function & Seniority people model and feature pipeline integration (FP-6).

  - Database schema and migration:
    - `JobFunction`: Type table (`MJ_BizApps_Common: Job Functions`) with seed data in `metadata/job-functions/`.
    - `SeniorityLevel`: Type table (`MJ_BizApps_Common: Seniority Levels`) with seed data in `metadata/seniority-levels/` carrying rank order (IC -> Manager -> Director -> VP -> C-Level).
    - `PersonJobFunction`: 1:M bridge (`MJ_BizApps_Common: Person Job Functions`) with `Source` ('Manual' | 'Derived') and `Confidence`.
    - `Person.SeniorityLevelID` foreign key to `SeniorityLevel`.
    - `Relationship.JobFunctionID` and `Relationship.SeniorityLevelID` foreign keys for per-company role classification.
    - `vwPeople`: Virtual view columns `PrimaryJobFunctionID` and `PrimaryJobFunction` derived from the lowest Sequence `PersonJobFunction` row.
    - `metadata/record-processes/`: Dogfood RecordProcess feature pipeline configuration for Job Function and Seniority classification.
  - Progressive disclosure UX:
    - `PersonIdentityComponent`: Compact chips for `PrimaryJobFunction` and `SeniorityLevel` in the identity header badges, with interactive disclosure for multiple job functions, and `SeniorityLevelID` in EditMode.
    - `RelationshipListComponent`: Displays `JobFunction` and `SeniorityLevel` badges on timeline items when set; provides progressive disclosure section in Add and Edit forms so role classification is invisible until expanded or set.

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

## 5.44.0

### Minor Changes

- 7056463: Say on `ActivitySyncRunDetail.CapturedContent` that rotating its encryption key makes existing rows unreadable.

  The column already described its own contract — _"Ciphertext, always … Encrypted through MJ's EncryptionEngine against an MJ: Encryption Keys row"_ — which reads like a promise the value stays readable. It does not survive a key rotation, and the operator who turns retention on is the person who needs to know that before the rows exist rather than after.

  `RotateEncryptionKeyAction` finds what to re-encrypt by enumerating `MJ: Entity Fields` with `EncryptionKeyID = '<key>' AND Encrypt = 1`. This column is encrypted by calling the engine directly rather than by declaring the field — the same decision that keeps the crypto out of `common-activity-sync` — so rotation never sees it. The stored envelope, `$ENC$<keyId>$<algorithm>$<iv>$<ciphertext>[$<authTag>]`, records which key opened a value but not which version of it, so nothing in the row says it was written under an earlier one. Rotation reports success, skips these rows, and the next read of them fails.

  Live operational data is re-encrypted as part of a rotation, which is why this has not bitten anything before. An audit archive is the one kind of column where the read comes years after the write.

  Written as an `MS_Description` extended property rather than an `EntityField.Description` update, because `spUpdateExistingEntityFieldsFromSchema` mirrors the column comment over `EntityField.Description` whenever `AutoUpdateDescription = 1`, which this row took by default; a direct update would be reverted by the next `R__RefreshMetadata`. The migration also mirrors the property into `EntityField` itself, reading it back out of the catalog so the two cannot drift, since that repeatable only re-runs when its own checksum changes.

  The underlying platform gap is tracked as MemberJunction/MJ#4580. Nothing in this repo works around it: recording a key version in the envelope, or giving rotation a way to see hand-encrypted columns, are both platform decisions.

  The next CodeGen run will carry the new text into the generated entity docblock and the GraphQL field description; those files are not in this changeset.

## 5.43.0

### Minor Changes

- 23b6827: Activity: remove the phantom `ParentActivity` EntityField that made every Activity create fail.

  `Activity` metadata carried a virtual field `ParentActivity` at sequence 24 that `vwActivities` does
  not emit. MJ's save-capture is POSITIONAL — it declares one slot per EntityField and reads them back
  by position from the base view — so metadata declared 34 slots against a 33-column view and every
  create failed with `Column name or number of supplied values does not match table definition`.

  **What that looked like in practice.** Activity Sync fetched, qualified, resolved identities and
  threading correctly, then wrote nothing: `Failed: 5, Success: false`. The watermark is held on
  failure, so it retried the same messages on every pass and never made progress. Nothing about the
  message named the real cause.

  **WHICH DATABASES ARE IN THAT STATE, since on many this migration will print and do nothing.**
  `V202608252150` ships `vwActivities` WITH a `ParentActivity` column and the matching EntityField, so a
  database built from this repo's Flyway chain and never regenerated is aligned at 34/34 and the guard
  below leaves it alone. The mismatch appears once someone runs `mj codegen` against such a host: for a
  self-referencing FK, CodeGen rebuilds the view with the hierarchy columns and no `ParentActivity`,
  while the EntityField row stays — 34 slots against 33. That is the state the development database was
  in. The closing assertion runs on every host regardless, so an aligned database proves it rather than
  being assumed to be.

  This is the same defect `V202608261015` fixed for Activity Links and Activity Files, in the opposite
  direction — that one added a virtual field the view HAD and metadata lacked (N slots against N+1
  columns); this removes one metadata HAS and the view lacks.

  **Why remove the field rather than add the column.** `ParentActivityID` is a self-referencing FK, and
  for it CodeGen emits the hierarchy columns (`RootParentActivityID`, `ParentActivityIDDepth`/`Path`/
  `IsLeaf`/`ChildCount`) rather than a plain related-name join. A migration that added the column would
  be undone on the next CodeGen run. Verified: after a full `mj codegen` on a healed database, metadata
  and view stay aligned at 33/33 and the field does not come back — which is also why this leaves
  `IncludeRelatedEntityNameFieldInBaseView` alone rather than flipping a flag whose CodeGen behaviour
  differs between this entity and `ActivityType` for reasons not established here.

  **Guarded on the actual state, not on an ID.** The field is created by a CodeGen proc that mints a
  fresh GUID per host, so an ID-only guard would match nothing on most databases — the trap that stalled
  the migration chain in bizapps-orders#126. It matches on `(EntityID, Name)`, and acts only where
  `vwActivities` genuinely lacks the column, so a database whose view does expose it is left untouched.
  The migration ends by re-checking that no Activity field lacks a view column and throwing if one does,
  because failing in the migration is far cheaper than failing on the next create.

  All three paths exercised against a real database: the defect reproduced (`Failed: 5`, nothing
  written), the migration applied (`Included: 5`, five Activities and seventeen links written), a second
  and third application were clean no-ops, and with the column artificially present the migration
  correctly declined to remove the field.

  **The generated artifacts are deliberately left stale, and this is the record of that.**
  `get ParentActivity()` stays in the generated entity class and Zod schema, and `ParentActivity?:
string` in the GraphQL type. Where this migration removes the field those read `null` rather than
  throwing — `BaseEntity.Get` falls through both the raw path and `GetFieldByName` — so the positional
  save-capture fix holds either way.

  They are not regenerated because the deletion does not stop at generated files.
  `activity-identity.component.html` DISPLAYS the field: `@if (Record.ParentActivity)` gates a
  "Thread / Parent" stat in the Activity header, and the Angular package compiles with
  `strictTemplates: true`, so removing the getter makes that template a build error. Regenerating means
  changing a hand-written component that shows a user something — a different change from this one.

  The cost is drift: the next `mj codegen` on a healed database emits a three-file deletion, and
  whoever sees it should know it belongs here.

- ec6fab7: The business time zone, and calendar-day helpers every BizApp shares.

  `Order Date` defaulted to the UTC calendar day, so an order entered after 7 PM Central was dated
  tomorrow; the accounting journal-entry draft used the browser's local day; every view compared
  against `CAST(GETUTCDATE() AS date)`, so a contract ending December 31 read as expired at 7 PM
  Central on the 31st. Each app had its own copy of the same date arithmetic.

  One instance configuration row, `BizApps.BusinessTimeZone`, holds the zone the business books in:
  `{"iana": "America/Chicago", "sql": "Central Standard Time"}`. **Both names are required.** `Intl`
  accepts only the IANA name and SQL Server's `AT TIME ZONE` accepts only the Windows one, so a row
  carrying one of them would have code and views answering different days; a one-name row is treated
  as unreadable and everything falls back to UTC. The row ships empty, which means UTC until the host
  sets it. `BusinessTimeZoneEngine` caches it on client and
  server and answers `Today()` in that zone, falling back to UTC when the row is unset, unreadable, or
  names a zone the runtime does not know. `business-day.ts`
  is the one implementation of calendar-day parsing, formatting and arithmetic: a `DATE` column is read
  from its UTC parts and written as UTC midnight, exactly as MJ's own form field does. The migration
  seeds the row empty (the host sets it) and defines `fnBusinessToday()` in the common schema, an
  inline table-valued function every app's views cross join for "today".

## 5.42.0

## 5.41.0

### Minor Changes

- 783936a: Describe the four Activity Sync switches an operator sets: `ActivitySyncExclusion.IsEnabled`, `EffectiveFrom`, `EffectiveTo` and `ActivitySyncProviderType.IsActive` were all created without a column description. The one that needed saying is the exclusion window, because the same feature carries the opposite convention a few fields away — `ActivitySyncConnection.StartAt`/`EndAt` are evaluated against the clock, while the exclusion window is matched against the message's own timestamp, so setting `EffectiveFrom` to today does not mean "from now on".

  Written as `MS_Description` extended properties rather than as an `EntityField.Description` update, because `spUpdateExistingEntityFieldsFromSchema` mirrors the column comment over `EntityField.Description` whenever `AutoUpdateDescription = 1`, which these rows default to; a direct update would have been reverted by the next `R__RefreshMetadata`. The migration also mirrors the four properties into `EntityField` itself, reading them back out of the catalog so the two cannot drift, since that repeatable only re-runs when its own checksum changes.

  The next CodeGen run will add the matching `* * Description:` docblock lines and GraphQL `@Field` descriptions for these four fields; those generated files are not in this changeset.

- 7d94d43: Forward-heal missing EntityField registrations for Addresses (**mj_Latitude, **mj_Longitude), Activity Files (Activity), and Activity Links (Activity).

## 5.40.0

### Minor Changes

- e21b2db: Address is the geo write source (`SupportsGeoCoding=1`, Latitude/Longitude tagged GeoLatitude/GeoLongitude). Organizations layered view bubbles PrimaryAddressLatitude/Longitude (virtual display fields) like People. GeoCodeSyncService does not run on Person/Org (no writable Geo\*).
- b4387e4: Widen Person.PhotoURL and Organization.LogoURL to NVARCHAR(MAX) (DDL) and fold scoped CodeGen emit (`includeSchemas: __mj_BizAppsCommon`) for views, CRUD procs, and generated TS/HTML (loom #12 WP1).
- 22f6624: Widen Person.PhotoURL and Organization.LogoURL to NVARCHAR(MAX) so illustrated avatars and logos can be stored as inline data URIs (loom #12 WP1).

### Patch Changes

- dc7693c: Replay-safe PhotoURL/LogoURL NVARCHAR(MAX) migration: DDL only, then inlined R\_\_RefreshMetadata, then CodeGen emit authored while EntityField.Length still showed the old size so Person/Org CRUD procs pick up MAX.

## 5.39.0

### Patch Changes

- 7887d5d: License declarations now agree on BUSL-1.1 everywhere.

  `LICENSE`, `package.json`, `mj-app.json` and every workspace package already declared
  BUSL-1.1. Two statements still said ISC: the README badge, which is the first license
  statement a reader meets and so outranked all of them in practice, and the `mj-app.json`
  sample in `docs/open-app.md` — this repo is the reference Open App, so that snippet is
  copied into new repos and is how the wrong value spreads. The badge now links to `LICENSE`.

## 5.38.0

### Minor Changes

- 4c27078: `Metadata_Sync` for the Activity Sync release — the metadata that makes 5.37.0 actually run.

  The last Metadata_Sync was `V202608262255` (v5.36.x), which predates every row the Activity Sync work
  added. Release seed coverage counted **83 metadata primaryKeys across 8 files appearing in no
  migration**: 32 Actions, 40 Entity Actions, 2 AI Agents, 1 Scheduled Job, 4 Activity Sync Provider
  Types, 2 Action Filters, 1 Action Category, 1 Activity Type.

  Because `mj-app.json`'s `metadata.directory` is a dev-time pointer the install engine never reads,
  **5.37.0 shipped the ActivitySync schema and engine with none of the metadata that drives them** — the
  actions the engine dispatches, the entity-action bindings, the lifecycle agent and the daily job. A
  clean install reported success and produced a feature that could not run.

  `V202609020500__v5.38.x__Metadata_Sync.sql` carries 165 records (83 created, 3 updated, 0 errors),
  generated against a database built from migrations only (MJ core v6.1.0-edge.5 + this app).

  Minor, not patch: this release carries a migration.

### Patch Changes

- 4c27078: Move to MJ `6.1.0-edge.5`, and drop the two exact `ng-*` pins.

  All 41 `@memberjunction/*` dependencies now use `^6.1.0-edge.5`. They were spread across three
  versions — `^6.1.0-edge.2` (2), `^6.1.0-edge.3` (37), and an **exact** `6.1.0-edge.3` on
  `ng-graph-view` and `ng-hierarchy-tree` (2).

  Those two exact pins are the shape bizapps-orders removed for cause: an exact `ng-hierarchy-tree` pin
  _"forced two MJ copies into consumers' Explorer trees and split the ClassFactory registry"_. Caret,
  never exact.

  This also matters to consumers rather than just to this repo: `common-entities@5.37.0` publishes with
  `@memberjunction/*` at `^6.1.0-edge.3`, so anything installing bizapps-common alongside an
  edge.5 app resolves two MJ trees. bizapps-sales hit exactly that.

  Verified after a clean install: a single `@memberjunction/core` at `6.1.0-edge.5`, zero packages left
  at edge.2 or edge.3, and build 7/7.

## 5.37.0

### Minor Changes

- d73a3af: Activity Sync Engine P2 — CodeGen objects folded into the schema V, plus provider-type seeds.

  Entity metadata, views, and CRUD for the seven new Activity Sync tables append under the
  banner in `V202608291500` (one migration for the whole schema; no standalone CodeGen V).
  Seeds Microsoft365, Gmail, Zoom, and Generic as metadata, with
  `DefaultQualificationPolicy=Exclude` on mailbox-shaped types.

- d73a3af: Fold CodeGen output for ActivitySyncProviderType.CalendarDriverClass into V202608301900.

  Hand DDL is the ALTER TABLE only. Microsoft365's CalendarDriverClass value stays in
  metadata JSON. CodeGen SQL (EntityField, view, spCreate/spUpdate/spDelete, trigger)
  is appended after the standard banner.

- d73a3af: Activity sync trigger, calendar companion as data, and per-connection health.

  Seeds Common.SyncActivities (Action, Limit, result codes, hourly job) as JSON.
  CalendarDriverClass on ActivitySyncProviderType drives the companion surface through
  ClassFactory. Connection health is stamped once from combined surfaces. A failed
  connection list load is ERROR, not NO_CONNECTIONS.

## 5.36.0

### Minor Changes

- 60804ac: Ship CodeGen entity metadata, base views, and CRUD procedures for the six Activity tables introduced in V202608171935. A clean migrate previously left those tables without \_\_mj.Entity rows, so metadata sync of activity-types failed.
- 6fe1f09: Register the Activity related-name virtual EntityFields on Activity Links and Activity Files so save-capture ResultTables match the base views. Also covers the consumer-blind CodeGen V (no Orders in Common), Organizations CascadeDeletes off, and Activity Types hierarchy virtuals.

## 5.35.1

### Patch Changes

- eac151e: Declare BUSL-1.1 in mj-app.json. The LICENSE file and every package already
  state BUSL-1.1; the manifest still said ISC, so anything reading it saw the
  wrong license.

## 5.35.0

### Minor Changes

- 1f07f2a: Add Activity, ActivityType, ActivityLink, ActivityFile, ActivitySyncConnection, and ActivitySyncRule so Common can log interactions and control what a mailbox/calendar connection syncs. System activity types (Email, Call, Meeting, Note, SMS, Chat) are seeded via metadata, not SQL INSERTs.
- 026b83e: Person and Organization related-grid membership uses L1 inclusion (Primary / More). Incoming Relationships sit in More.
- 4b4bcaa: Mark People and Organizations as smart-ranked hub forms, and punch Contact Methods / outgoing Relationships / child Organizations as FormRole Primary so they stay top-level when other apps hang grids on the same record.

### Patch Changes

- cbd0e27: Add RelatedRecordCollection metadata configuration for People and Organizations (Contact Methods, Relationships, Child Organizations) and synchronize CodeGen output.

## 5.34.0

### Minor Changes

- 2c8c1bc: Address/contact widgets: MJ design tokens, two field-population bugs, and the layered base views that make the Primary Address panel work at all.

  **Design tokens.** All four shared widgets (address editor, contact method list, relationship list, org hierarchy tree) predate MJ's token system and hardcoded 191 colour values, so they were unreadable in dark mode — dark grey label text on a dark surface, and white form-input backgrounds. Every value now maps to a semantic token (`--mj-text-*`, `--mj-bg-surface*`, `--mj-border-*`, `--mj-status-*`), with translucent tints via `color-mix()` so they adapt too. Note that 8 of these were CSS _keyword_ colours (`background: white`) rather than hex — MJ's `check:ui-tokens` gate only scans hex/rgb/hsl, so those would not have been caught by it, and they were the ones most visibly breaking dark mode.

  **Postal-code lookup never filled the state box.** The Postal Code Lookup action returns its `Message` as the raw `ProviderGeocodeResult`, whose field is `StateProvinceCode` / `StateProvinceName`; there is no `State` on that shape (`State` exists only as a separate Output param). Reading `address.State` was therefore always `undefined` — City worked purely because that name happens to match. Now reads `StateProvinceCode ?? StateProvinceName ?? State`.

  **Mailing addresses showed a blank icon.** The seed data used `fa-solid fa-mailbox`, which is Font Awesome **Pro**; the bundled set is Free, so the browser matched no rule and rendered an empty square. The existing `|| fallback` could not help because the class was non-empty, just unrenderable. Corrected the seed to `fa-solid fa-envelope`, and added `resolveIconClass()`, which also falls back for blank, whitespace-only, style-only (`fa-solid` alone) and known Pro-only classes.

  **Primary Address panel was empty on every record.** The Person and Organization forms bind to `PrimaryAddressLine1` / `City` / `State` / `PostalCode` / `Country` / `Type`, which only ever existed on the hand-written `vwPeopleExtended` / `vwOrganizationsExtended` — archived, and present in no current database. This completes the move to MJ layered base views planned in 35bb1fa and unblocked by MJ#3419: CodeGen now generates everything mechanical under `vwPeopleGenerated` / `vwOrganizationsGenerated`, and this app owns a thin `SELECT g.*, <enriched columns>` wrapper. The 14 layered columns register as virtual `EntityField`s, so the forms populate with no template change. Both wrappers expose a superset of the previous base views — no column is lost, and foreign keys added later gain their display fields automatically instead of silently going missing.

  While porting the archived view, one bug was found and not carried over: it resolved the polymorphic `AddressLink` with `WHERE [Name] = 'MJ.BizApps.Common: People'` — dotted. That subquery returns NULL, so the join matched nothing and every address column came back NULL. Restoring those views as-written would have produced the same empty panel, looking exactly like "this person has no primary address".

- ab9f88e: Re-register the layered `EntityField` rows after the wrapper views exist, so the Person and
  Organization "Primary Address" panels actually populate on a host.

  `V202608132239` inserts the 29 EntityField rows for the layered columns and then, 3,000 lines
  later, runs `spDeleteUnneededEntityFields` — which compares that metadata against the columns
  visible in each entity's `BaseView`. At that point `BaseView` is the application-owned wrapper
  (`vwPeople` / `vwOrganizations`), which does not exist yet: it is created by `V202608132240`,
  and it has to come second because a view cannot be created over the inner view that the same
  migration creates. The columns are invisible, the procedure correctly deletes the rows, and the
  panels stay empty.

  Verified on a clean database — MJ core plus every bizapps-common migration in order, no CodeGen:
  0 of the layered fields registered before this migration, 11 on People and 9 on Organizations
  after it.

### Patch Changes

- 2f8dd2b: Unify every `@memberjunction` range at the estate-wide floor `^6.1.0-edge.2` — replacing the
  mix of `^6.1.0-edge.0` (the original 6.x upgrade), `^6.1.0-edge.1` (the UserCache peer from
  #54), and three exact `6.1.0-edge.0` pins. Pure range change; no code, migrations, or
  metadata.

## 5.33.2

### Patch Changes

- c2974b6: Migrate the workspace from npm to pnpm, and release the peer-range fix from #51.

  No published package's code, types, metadata or migrations change — this is a
  build-tooling change plus a dependency-range correction, which is why it is a patch.

  **pnpm migration.** `packageManager` moves to `pnpm@10.33.0`, `package-lock.json` is
  replaced by `pnpm-lock.yaml`, the npm `overrides` block moves to `pnpm.overrides`, and
  CI installs with `pnpm install --frozen-lockfile`. Two workspace settings are
  load-bearing and mirror MJ core: `linkWorkspacePackages: true` (pnpm 10 defaults it
  false, which resolves this repo's exact-pinned internal packages from the registry
  instead of linking them locally) and an `onlyBuiltDependencies` allowlist (pnpm 10 runs
  no dependency build scripts without one).

  pnpm's non-hoisted layout also surfaced one latent defect: `apps/MJAPI` runs `vitest run`
  but never declared `vitest` anywhere in the repo, so it had been resolving from a hoisted
  transitive copy. It is now declared. That app is private and unpublished, so this does
  not affect consumers.

  **Why this ships #51.** The peer-range fix merged to `next` without a changeset, so it
  had no path to npm. This release carries it: every `@memberjunction/*` peer across the
  five published packages moves from an exact `6.1.0-edge.0` pin to `^6.1.0-edge.0`.

  That matters for consumers. An exact peer pin says "this build and no other", so a
  consumer on `6.1.0-edge.1` — which is the rest of the estate — had a mismatch. Under npm
  with `legacy-peer-deps` the mismatch was silently ignored; under pnpm it is satisfied by
  installing a **second copy** of ~100 MemberJunction packages. Two `@memberjunction/global`
  instances means two `MJGlobal` singletons and a split `ClassFactory` registry: it compiles
  cleanly and fails at runtime. A caret on a prerelease matches other prereleases sharing
  the same major.minor.patch, so `^6.1.0-edge.0` is satisfied by an existing edge.1 copy and
  the duplicate disappears.

  Consumers on a MemberJunction 6.x line should take this release and will need no
  `overrides` workaround to deduplicate MJ.

## 5.33.1

### Patch Changes

- 6eae25b: Upgrade to MemberJunction 6.1.0-edge.0. All `@memberjunction/*` dependencies and peer ranges now require the 6.x line, and the Open App manifest's `mjVersionRange` is `>=6.1.0 <7.0.0` — consumers must be on a MemberJunction 6.x environment. No source changes were required: the MJ 6.x breaking-change surface (integration connectors, ActionExecutionLog.Params, AIEngine similarity APIs, system-catalog SQL, HS256 JWTs, negation-form RLS filters) does not touch this codebase.

## 5.33.0

### Minor Changes

- 1ffb2a5: Deprecate Person LinkedUserID

## 5.32.0

### Minor Changes

- b5f34d2: PG fixes for CanonicalSchema and CodeGen

## 5.31.3

### Patch Changes

- 5346c70: Upgraded BAC to MJ 5.44; PostgreSQL install verified, seeds fixed.

## 5.31.2

### Patch Changes

- 969954b: fix(common): lowercase PostgreSQL app schema name in migrations to match physical schema

## 5.31.1

## 5.31.0

### Minor Changes

- 64200c7: Added PG support and MJ upgrade to 5.40.2

## 5.30.1

### Patch Changes

- a46ab44: Fix publish CI/CD to sync mj-app.json version and mjVersionRange automatically during release

## 5.30.0

### Patch Changes

- 49d5b9c: Add CoreEntitiesServer package with PersonEntityServer and LinkedUserID unique constraint

## 5.29.0

### Minor Changes

- b0b2d13: Adds BAC's first Metadata_Sync migration plus a Person.DisplayName computed column so consumers get correct seed data and friendly entity display names

## 5.28.0

### Minor Changes

- b61bb46: Upgrade MJ to 5.33.0, regenerate BAC's CRUD sprocs with v5.33 tolerant signatures, and enable cascade deletes on Organizations.

## 5.27.1

### Patch Changes

- fa421da: Move `@memberjunction/*` and `@angular/*` deps to peerDependencies so consuming MJ apps resolve a single instance and avoid duplicate singletons.

This log was last generated on Sun, 14 Apr 2024 15:50:05 GMT and should not be manually modified.

<!-- Start content -->

## 1.0.3

Sun, 14 Apr 2024 15:50:05 GMT

### Patches

- Bump @memberjunction/core to v1.0.9
- Bump @memberjunction/global to v1.0.9

## 1.0.2

Sat, 13 Apr 2024 02:32:44 GMT

### Patches

- Update build and publish automation (maintainer)
- Bump @memberjunction/core to v1.0.8
- Bump @memberjunction/global to v1.0.8

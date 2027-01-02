# @mj-biz-apps/common-ng

## 7.2.0

### Minor Changes

- 57aaa7d: Add dual-dialect (SQL Server + PostgreSQL) schema, declarative metadata, CodeGen entities/resolvers/forms, and server engines for External Identities (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy with `ApolloExternalIdentityDriver` and `LinkedInExternalIdentityDriver`, and `CommonExternalIdentityEntityStore`), Association / Organization Job Posting Crawler (`OrganizationJobsPage` with `Priority`, `OrganizationJobPosting` wired to `JobFunctionID`/`SeniorityLevelID` and shared Feature Pipeline classification, `OrganizationJobCrawlRun`, and `OrganizationJobCrawlerService` with 3-layer member job board filter, 2-miss close guard, and 180-day repost linking), and Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, and `PositionChangeEvaluator` wired to the `Activity.MeaningfulnessScore` warmth gate).

### Patch Changes

- 679d550: Add a `jsdom` Vitest project (`*.dom.test.ts` / `*.dom.spec.ts`) with Angular `TestBed` setup and external template/style inlining in `@mj-biz-apps/common-ng`, and add the first DOM template rendering tests for `AddressEditorComponent` covering the street-vs-locality headline branch (#302).
- 4b46600: Fix empty-string separator in organization party lookup queries (#389), add `SetZoneForTests` / `ClearZoneForTests` public test hooks to `BusinessTimeZoneEngine` (#301), declare `@types/node` in `packages/Entities` (#317), hide `bizapps-related-chips` when `(Navigate)` is unbound (#318), and add component delete-fallback tests for `AddressEditorComponent` (#305).
- 8bd54af: Add DOM-rendered Angular TestBed regression tests for `CommonDashboardPageComponent` pinning the `[Error]="Headline.Error"` stat-row binding and all four `@if (Headline.ReadFailed)` "Could not be read" template guards when the directory summary query fails (#304).
- ad8c9f3: Scrub internal, customer, and personal references from package sources, tests, prototypes, and changelogs, replacing fixture domains, identities, and example tags with generic neutral examples (no runtime behavior change).
- f1bc38d: Add component-level unit tests for `RelatedChipsComponent` pinning the pre-read and post-read stale-read generation/destroy guards and clear-before-reread behavior (#303).
- e69582b: Render clickable `bizapps-stat-tile` elements as a native `<button type="button">` and inert tiles as a `<div>`, removing hand-built `role`, `tabindex`, and keyboard activation/Space-scroll handlers while keeping `Clickable` override precedence, em-dash rendering, and `<mj-stat-tile>` composition (#309).
- Updated dependencies [4bdd835]
- Updated dependencies [6be0e57]
- Updated dependencies [832022d]
- Updated dependencies [4b46600]
- Updated dependencies [c994cfb]
- Updated dependencies [db02a5e]
- Updated dependencies [57aaa7d]
- Updated dependencies [804ef06]
- Updated dependencies [7c35e1f]
- Updated dependencies [55ed76d]
- Updated dependencies [5655f02]
- Updated dependencies [ad8c9f3]
- Updated dependencies [86b3567]
  - @mj-biz-apps/common-entities@7.2.0

## 7.1.0

### Minor Changes

- 3932e97: Keep Contact Methods and Job Functions visible in edit mode on People and Organization forms by removing `Variant="related-entity"` (which the form shell hides when no `mj-join-grid` is present) and aligning `PersonJobFunctionsPanel` `contributionKey` with `SectionKey`. Also change `Person.Email` `UserSearchPredicateAPI` metadata from `Exact` to `BeginsWith` (served by `IX_Person_Email` on SQL Server).
- 21fb65e: Expose four additional compiled Home and dashboard widgets alongside `CommonRecentActivityWidget` and `CommonPeopleDirectoryWidget`:

  - `CommonDirectorySummaryWidget` — party headline counts, top organization type, and data completeness queues backed by saved query `Common: Directory Dashboard Summary`.
  - `CommonOrganizationDirectoryWidget` — bounded organization directory with type, location, active staff count, and status filter.
  - `CommonActivitySummaryWidget` — window-scoped activity KPI counts (total, inbound, outbound, scheduled) and preview list backed by a single batched `RunViews` call.
  - `CommonActivitySyncHealthWidget` — Activity Sync connection status, latest run pairing, active lock indicator, and error alerts.

  Register all four widgets in `MJ: Components` metadata (`metadata/applications/.common-application.json`), export them and their tree-shaking retention helpers from `public-api.ts`, and expand widget unit tests to verify discovery metadata parity.

### Patch Changes

- 5029d6e: Add responsive mobile layouts (<=640px) and overflow containment for Common Angular components, form panels, and the Activities dashboard so forms, rows, filters, and drawers fit cleanly on mobile viewports without horizontal overflow or desktop regressions.
- Updated dependencies [f1e0705]
- Updated dependencies [d99d45c]
- Updated dependencies [a392074]
- Updated dependencies [8c5a24f]
  - @mj-biz-apps/common-entities@7.1.0

## 7.0.2

### Patch Changes

- @mj-biz-apps/common-entities@7.0.2

## 7.0.1

### Patch Changes

- @mj-biz-apps/common-entities@7.0.1

## 7.0.0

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
- 8002ddb: Set `Common` application to `DefaultForNewUser: false` and `DefaultSequence: 400`, and add declarative metadata disablement for the generated `__mj_BizAppsCommon` schema application.
- b036921: Register the compiled `CommonRecentActivityWidget` and `CommonPeopleDirectoryWidget` dashboard parts in `metadata/applications/.common-application.json` under `relatedEntities["MJ: Components"]` for central Part Gallery discovery and lazy loading.
- 7222661: Add pluggable compiled Angular dashboard widgets (`CommonRecentActivityWidgetComponent` and `CommonPeopleDirectoryWidgetComponent`) with `@RegisterClass(BaseDashboardPart, ...)` discovery metadata, batched `ResultType: 'simple'` `RunView`/`RunViews` data loading, and `@memberjunction/ui-primitives-core/angular` composition.
- 8c32228: Adopt `@memberjunction/ui-primitives-core` and `@memberjunction/ng-dashboard-viewer` (`^6.3.0-edge.1` peer and dev dependencies) in `@mj-biz-apps/common-ng`, and migrate `StatTileComponent`, `StatRowComponent`, `RelatedChipsComponent`, and `ActivityArtifactBadgeComponent` to compose `<mj-stat-tile>`, `<mj-surface>`, `<mj-badge>`, and `<mj-icon>` from `@memberjunction/ui-primitives-core/angular` with full backward compatibility and Vitest coverage.

### Patch Changes

- 2ab211b: Add `CommonEngine` (`BaseEngine` / `BaseSingleton`) caching all bounded reference/taxonomy tables with O(1) lookup maps, multi-provider & impersonation safety, permission gating (`GetUserPermisions`), and incremental bounded `People`/`Organizations` ID batching with `BaseEntity` event invalidation. Collapse sequential and `Promise.all` `RunView` calls into batched `rv.RunViews([...])` calls with `RunView.FromMetadataProvider(...)`, narrow `Fields`, and RLS-safe two-step entity reads across `Entities`, `Angular`, and `ActivitySync`. Document the Canonical 5-Rule Performance Standard in `CLAUDE.md` and `AGENTS.md`.
- 3309e4b: Complete Epic 1b limits sweep, typed limits configuration resolvers (`limits.config.ts`) across Angular, ActivitySync, Entities, and Server, inline `ProtocolLimit` rationale annotations, CI static gate updates, and unit + Playwright verification.
- d84ec8b: Relationship list: switching the Add form's relationship type clears the target's name as well as its key, and rows are labelled with the name that goes with the key that's set. Party field: a search that settles after `ClearSearch()` or destroy is no longer shown or logged (#387).
- f2187df: Remove the standalone overview-panels visual harness script and its before/after screenshots from `@mj-biz-apps/common-ng`. Visual verification is performed only in the live running MJ Explorer app.
- 05b79b3: Migrate 6 audited read-only header/overview `BaseFormPanel` panels (`ActivityHeaderPanel`, `OrganizationHeaderPanel`, `PersonHeaderPanel`, `ActivityContentPanel`, `ActivityFilesPanel`, `ActivityLinksPanel`) and their identity strips to compose `@memberjunction/ui-primitives-core/angular` (`mj-surface`, `mj-card`, `mj-badge`, `mj-row`, `mj-icon`), harden `RunView` scope/UUID/`CurrentUser` guards and `LogError` reporting, and preserve all `ClassFactory` registrations. Audited and skipped 6 interactive/specialized panels untouched (`ActivityHierarchyPanel`, `ActivityTypeHierarchyPanel`, `CompanySenderIdentitiesPanel`, `OrganizationAddressesPanel`, `OrganizationContactMethodsPanel`, `OrganizationHierarchyPanel`).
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

## 5.67.0

### Minor Changes

- 2e80c8d: Add `DashboardFilterBarComponent` (`bizapps-dashboard-filter-bar`), a period and company filter bar for BizApps dashboards, with the pure period-window, period-state and ID-list helpers it applies. The period dropdown offers this, last and next quarter, this and last year, all time and a custom range; quarters and years follow a fiscal year start the app supplies through `ResolveFiscalYearStart`. App-specific filters are projected into the bar.

### Patch Changes

- 969e536: Make Activity Type, Title, Direction, Status, Outcome, Sentiment Score and Details editable in the Activity form header. The header replaces the generated Activity Details section, so these fields had no editor on an existing Activity.
- b588ffa: The selling company dropdown on orders and contracts lists every company in name order. It used to stop at the first 20, so a company past that point could only be found by typing its name (golive #456).
  - @mj-biz-apps/common-entities@5.67.0

## 5.66.0

### Patch Changes

- 6fb9fcd: Adopt the declarative `[mjRecordLink]` directive from `@memberjunction/ng-base-forms` across identity headers (`PersonIdentityComponent`, `OrganizationIdentityComponent`, `ActivityIdentityComponent`), related record chips (`RelatedChipsComponent`), relationship timeline items (`RelationshipListComponent`), organization staff table links (`OrganizationStaffPanel`), activity participant link cards (`ActivityLinksPanel`), and organization hierarchy outline nodes (`OrgHierarchyTreeComponent`).
- Updated dependencies [8bae1a8]
- Updated dependencies [d888586]
  - @mj-biz-apps/common-entities@5.66.0

## 5.65.0

### Minor Changes

- 16a34b2: Fix filed common bugs: record IDs compare case-insensitively (#314); calendar sync pages its whole window and Graph mail sync drains a backlog larger than one page (#312, #308); the Job Function and Seniority pipeline scopes to unclassified people (#324); the Organization and Person heroes render every field of the sections they claim (#343); saving with the selling-company question open says the change was not applied (#344); the Activity header shows the parent link from ParentActivityID (#311); undefined `--mj-*` token names are replaced (#299).

### Patch Changes

- Updated dependencies [9365ded]
  - @mj-biz-apps/common-entities@5.65.0

## 5.64.0

### Minor Changes

- 152c046: Directory dashboard: the page no longer hangs on "Loading the directory…". The two grids show as soon as their views load and the count cards say "Counting…" until the summary arrives; a failed or thrown load ends its loading state. The summary query runs in about 9 seconds instead of 45–70 on a 1.3M-person directory: the people-added bars move to a new query, Common: Directory People Per Day, because their non-inlinable business-day function made the whole statement single-threaded, and people without an organization are counted with NOT EXISTS instead of through vwPeople's per-row OUTER APPLY.

### Patch Changes

- Updated dependencies [eb8654d]
  - @mj-biz-apps/common-entities@5.64.0

## 5.63.0

### Patch Changes

- Updated dependencies [0a36764]
- Updated dependencies [b32b175]
  - @mj-biz-apps/common-entities@5.63.0

## 5.62.0

### Patch Changes

- Updated dependencies [432d122]
  - @mj-biz-apps/common-entities@5.62.0

## 5.61.0

### Minor Changes

- cbf55ed: Consent per contact method, per purpose, optionally per requesting organization. A new `ConsentPurpose` lookup, ordered by `Sequence`, says what a consent is for, seeded with the generic Marketing and Transactional (apps add their own). `ContactMethodConsent` holds one current status (Not Specified, Opted In, Opted Out) per contact method, optional purpose and optional `RequestingOrganizationID`, so one email can say yes in general, no to newsletters, or yes to one organization and no to another. `ContactMethodConsentHistory` keeps one row per change: the status it set, when it took effect, its source (Web Form, Unsubscribe Link, Import, Staff or Other, default Staff), the specifics in `ConsentDetails`, and who recorded it. `ContactType` links to MJ's Communication Base Message Types so each type is known to be Email, Phone or SMS. `ContactMethodConsentEntity.Save` writes the history row with a direct status change, and `ContactPreferenceEngine` provides `CanContact`, `SetConsent` and `OptOutByValue`, each scoped by purpose and requesting organization, for Comms' send-time hook; an unknown purpose is refused. The contact method list shows a badge per consent with the history on hover and a General dropdown plus one per purpose on add and edit.
- bfabe2f: feat(forms): tailor Person / Organization / Activity forms with section counts and hide-when-empty (needs the MJ core `whenEmpty` / `showCount` support).

  - Hub defaults: People, Organizations and Addresses set `UI.Form.RelatedWhenEmpty: 'more'`, so an empty related section from any installed app moves into More instead of taking a rail slot. An app that wants its section always visible sets `whenEmpty: 'show'` on its relationship.
  - Contact Methods and Addresses are explicitly `'show'` — the first row is created there.
  - Relationships (outgoing) and Child Organizations demote to More when empty; the inverse Relationships views and Address → Activities hide when empty.
  - Contributions: Relationships, Job Functions and Activity Files demote to More when empty; hierarchy trees opt out of counting (`count: false`) because they show lineage, not just children. `sectionKey` added where a panel's section key differs from its contribution key.

### Patch Changes

- Updated dependencies [7837132]
- Updated dependencies [cbf55ed]
  - @mj-biz-apps/common-entities@5.61.0

## 5.60.0

### Patch Changes

- Updated dependencies [9870cd5]
- Updated dependencies [62413dc]
  - @mj-biz-apps/common-entities@5.60.0

## 5.59.0

### Patch Changes

- Updated dependencies [37aa16a]
- Updated dependencies [aa06aeb]
  - @mj-biz-apps/common-entities@5.59.0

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

## 5.57.1

### Patch Changes

- cd67bbf: `bizapps-party-field`: a search that runs past `SearchTimeoutMs` (default 20 s; zero or less waits indefinitely) now says "The search took too long" instead of leaving an empty list with no message. Its late answer is ignored and the next keystroke searches again. The new `SearchError` property says whether the last search failed or timed out; `SearchFailed` stays as a getter over it. (downstream timeout regression)
- af716fa: The relationship list's Add form searches the target person or organization with the fast party picker (nothing listed until two characters, prefix search on indexed columns) instead of the stock lookup. The party picker labels a field by its related name field ("Person"), as read mode does, instead of the key ("Person ID"). Picking a party now also writes the related name field (`ToPerson`, `ToOrganization`), as the stock field does, so a relationship just added shows its target's name instead of "Unknown". New `ClearSearch()` drops a pending search and its hint; the relationship list calls it when the type changes.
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

## 5.56.0

### Minor Changes

- d790620: Fast party lookup for Person and Organization foreign keys.

  A migration adds two stored, indexed computed columns: `Person.EmailDomain` (the lower-cased text after the `@` of Email) and `Organization.WebsiteDomain` (the lower-cased host of Website, without scheme, `www.` or path). Two metadata queries, `Common: Party Lookup People` and `Common: Party Lookup Organizations`, prefix-match indexed base-table columns (TOP 20, no count). The new `bizapps-party-field` component (`PartyFieldComponent`) lists nothing until two characters are typed, then searches by last name, display name, email or email domain for people, and by name, legal name or website domain for organizations. Apps whose foreign key points at a subtype pass their own query with the same contract: columns `ID`, `Name`, `Detail`; parameters `Term` and `Domain`.

### Patch Changes

- Updated dependencies [8b8e5cd]
- Updated dependencies [d790620]
- Updated dependencies [01b4cc4]
  - @mj-biz-apps/common-entities@5.56.0

## 5.55.0

### Patch Changes

- 8393b95: Align PersonAddressesPanel and OrganizationAddressesPanel replacesSectionKey with generated form section keys (locationDetails and locationAndAddress).
- Updated dependencies [aa193b3]
- Updated dependencies [575a10c]
  - @mj-biz-apps/common-entities@5.55.0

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

## 5.53.1

### Patch Changes

- e731cac: The packages' dependencies on each other are caret ranges (`^5.53.0`) instead of exact versions. A host that pins or overrides one common package at a later compatible version no longer forces an exact-match copy of its sibling: `common-server` 5.53.0 required `common-activity-sync` at exactly 5.53.0, so a host overriding it at any other version got a second copy or an unresolvable lockfile. Changesets keeps the caret and moves its floor on each release.
  - @mj-biz-apps/common-entities@5.53.1

## 5.53.0

### Patch Changes

- 8293a83: Adds a Staff section to the Organization form: the organization's active Employee relationships as headline figures and a staff table. Adds `OrganizationStaffContributor`, a ClassFactory plug-in point other apps register against to add their own figures and per-person columns to that section; the highest-priority registration wins per key, and one failing contributor never hides the others.
- Updated dependencies [1045bc7]
- Updated dependencies [c842ff1]
  - @mj-biz-apps/common-entities@5.53.0

## 5.52.0

### Patch Changes

- 73019c2: MemberJunction packages are peer dependencies with caret ranges (`^6.1.5`, no `~`, nothing in
  `dependencies`), so a 6.2 host keeps one copy of MemberJunction instead of installing a second 6.1
  tree. devDependencies and the root `pnpm.overrides` use the same `^6.1.5` floor. Adds
  `check-dependency-model` to CI.
- 688faea: The Person form's Addresses and Relationships sections now renders as its own left-nav tab again. Since MJ #4311 a contribution at `after-fields` is filed into the Details tab; it now mounts at `after-related`, which MJ treats as a tab of its own.
- Updated dependencies [73019c2]
- Updated dependencies [88eb6ae]
  - @mj-biz-apps/common-entities@5.52.0

## 5.51.0

### Patch Changes

- ee3e5be: The directory dashboard's "people added" bars count and name business days
  (business time zone fix). The summary query bucketed `__mj_CreatedAt` by UTC day and
  the labels named UTC weekdays, so on a Thursday evening in Chicago the current bar read "Fri" and
  held that evening's signups. The query (`Common: Directory Dashboard Summary`, under `metadata/`)
  now buckets with `fnBusinessDayOf` against `fnBusinessToday()`, and the labels come from
  `BusinessTimeZoneEngine.Today()`. The query change reaches hosts through this release's
  `Metadata_Sync`. The unused local-day helpers `CountByDay` and `LocalDayKey` are removed (not part of
  the package's public API).
- 745aa45: Relationship dates no longer move a day on their own.
  StartDate and EndDate are `date` columns that arrive as UTC midnight. The relationship list's Edit
  form read them with local getters, so west of UTC it showed the previous day and saving the form,
  even untouched, stored that earlier day: every save moved both dates back one. It now reads the
  stored day. Ending a relationship stored `new Date()`, whose UTC day is already tomorrow on an
  American evening; it now stores today in the business time zone (`BusinessTimeZoneEngine`).
  The list's `Jan 2026 - Present` range also read local parts, so a Jan 1 start showed as Dec 2025;
  it now formats in UTC.
- Updated dependencies [c588769]
- Updated dependencies [679bfe0]
- Updated dependencies [f3588b3]
- Updated dependencies [d325500]
  - @mj-biz-apps/common-entities@5.51.0

## 5.50.2

### Patch Changes

- @mj-biz-apps/common-entities@5.50.2

## 5.50.1

### Patch Changes

- @mj-biz-apps/common-entities@5.50.1

## 5.50.0

### Patch Changes

- Updated dependencies [dde861a]
  - @mj-biz-apps/common-entities@5.50.0

## 5.49.0

### Patch Changes

- Updated dependencies [ac184f2]
  - @mj-biz-apps/common-entities@5.49.0

## 5.48.0

### Patch Changes

- Updated dependencies [680a2de]
- Updated dependencies [4222b02]
- Updated dependencies [e67224c]
  - @mj-biz-apps/common-entities@5.48.0

## 5.47.0

### Patch Changes

- Updated dependencies [0d8364d]
- Updated dependencies [b8584a5]
  - @mj-biz-apps/common-entities@5.47.0

## 5.46.3

### Patch Changes

- 86dc189: Removing an address in the address editor now deletes the Address row only when nothing else
  references it, such as another party's link or an order. When it does delete the row, the link and
  the Address are deleted in one transaction. If a delete is refused, the editor shows the reason
  instead of reloading as though it had worked. If the editor cannot check the references, it deletes
  only the link and keeps the Address row.
  - @mj-biz-apps/common-entities@5.46.3

## 5.46.2

### Patch Changes

- 1ac08cc: The address editor's row lines now join only the parts that are present, so an address with just
  Line2, or with a country and no city, region or postal code, no longer shows a leading `, `. A location-only address with no street lines shows
  its city/region/postal/country line as the headline instead of an empty one.
  - @mj-biz-apps/common-entities@5.46.2

## 5.46.1

### Patch Changes

- @mj-biz-apps/common-entities@5.46.1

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

### Patch Changes

- Updated dependencies [12a6de8]
- Updated dependencies [2f28572]
  - @mj-biz-apps/common-entities@5.46.0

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

## 5.44.0

### Minor Changes

- 549a57e: Add the shared BizApps "Related records" chip row: `bizapps-related-chips`.

  A tester walking Deal → Order → Contract found no consistent way to get from a record to the
  records linked to it. The Contract header linked its source Deal, the Deal form buried its Order
  in a panel, the Order form pointed at nothing, and where a link did exist it sometimes rendered a
  GUID instead of a name. Each app had solved a slice of it differently; this is the one they
  collapse into.

  A caller passes link descriptors naming an entity and either the id it holds (`RecordID`) or a
  filter that finds the record holding the id (`Filter`, for a reverse link such as Order → Deal).
  The component resolves the entity, reads the record's name, and decides whether the chip may be
  drawn at all.

  Three behaviours it guarantees, and the reason each is behaviour rather than styling. **A chip
  never shows a raw id** — the name comes from the entity's name field, and an entity with no name
  field produces no chip rather than a GUID wearing a label. **A chip that cannot navigate is not
  rendered** — an entity missing from the catalog (the app is not installed here, or this user may
  not read it, which are deliberately one outcome), a read that succeeded while matching zero rows,
  and a read the server answered with `Success: false` all produce nothing, because a link that goes
  nowhere is worse than an absent one. **A read that THREW is not a read that was refused** — the
  line is whether the server answered. `Success: false` is MJ's channel for a permission denial as
  much as for a bad filter, so it drops the chip; a throw means the request never got an answer, so
  it keeps the chip when the link already carried the id to open.

  Clicking a chip emits a `record` navigation event; ctrl or cmd-click sets `OpenInNewTab`, and a
  plain click OMITS it rather than sending `false` — `NavigationService.shouldForceNewTab` honours
  any defined `forceNewTab` and only otherwise consults its global shift-key state, so an explicit
  `false` would disable shift-click. The component never touches `NavigationService` — a host form
  wires `Navigate` to its own `OnFormNavigate`, which keeps it usable from a `BaseFormPanel` hero and
  a form component override alike.

  Styles are the component's own, design tokens only, under a `bizapps-related` class prefix that
  collides with none of the app kits, which are global under `ViewEncapsulation.None`.

  `Links` and `Provider` are both setters that queue a single re-resolve on the next microtask, and
  the row clears before it re-reads. Angular assigns bound inputs in template order, so a resolve
  kicked off synchronously from the `Links` setter would read `Provider` as `null` and silently fall
  back to the ambient `Metadata.Provider`; and a row that kept the previous record's chips while the
  new reads ran would offer a click that navigates to the record the reader just left.

  The resolve-and-hide rules live in `related-links.ts` rather than in the component, so they can be
  tested without standing up Angular DI: `ResolveRelatedChip`, `FilterForRelatedLink`,
  `LabelForRelatedLink` and `RelatedChipNavigation` are exported alongside the component.

### Patch Changes

- e0c5680: Directory dashboard now renders the shared `bizapps-stat-tile` instead of its own tiles.

  The page carried a fifth near-copy of the dashboard tile — same label/value/detail structure, same
  tokens, same hover rule as the shared component, and living in the same package that exports the
  replacement, which made it the copy most likely to drift.

  Two things were not a mechanical swap:

  `Clickable` is now passed explicitly on every tile. Two of the four were real buttons and two were
  inert `div`s, and the component's default inference — "is anything listening to `Clicked`" — cannot
  tell them apart, because a template binding counts as a subscriber whatever its handler does. The
  two inert tiles pass `[Clickable]="false"` and stay unfocusable, with no `role` and no pointer.

  The Gaps tile's whole-tile alert is now `Tone="warn"` on the value. The shared component colours the
  number only, so the tinted background and amber border are gone. Note that in dark theme
  `--mj-status-warning-text` resolves to `--mj-color-warning-100` (`#fef3c7`), which sits very close to
  the primary text colour on `--mj-bg-surface` — the warn tone reads clearly in light theme but is
  faint in dark. That is a property of the status token ramp, not of this page.

  Responsive behaviour changes below 1200px: the page's own breakpoints dropped the row to 2 columns
  and then 1, while the shared row keeps 4 columns down to 808px and reflows from there. Desktop width
  is unchanged.

  A failed summary read now shows em dashes, not zeros. The four counts were plain `number` fields
  defaulting to `0`, so when `Common: Directory Dashboard Summary` failed the page rendered "0 people,
  0 organizations, 0 gaps" — the exact false reassurance the tile's null rule exists to prevent. They
  are now one `DirectoryHeadline` value built by `BuildDirectoryHeadline`, which returns `null` for
  every count on a failed read and a sentence for `bizapps-stat-row`'s previously unbound `Error`
  input. The counts come from a single query, so the headline is all-or-nothing by construction —
  there is no state in which some of the numbers are trustworthy and others are not. An unread gap
  count also stays `Tone="none"`: "we could not check" must not read as "there is something to fix".

  The three cards fed by that same read no longer claim success when it fails. "Needs someone" and
  "Worth a look" showed a green check over an unread directory, "Organization types" said "No
  organizations yet", and "People added" drew an empty element still labelled as a seven-day chart —
  all four from the same empty arrays the failed read leaves behind. `DirectoryHeadline` now carries
  `ReadFailed`, and each section consults it before reporting itself empty: a list that is empty
  because nothing was read is not "nothing to do".

- Updated dependencies [7056463]
  - @mj-biz-apps/common-entities@5.44.0

## 5.43.0

### Minor Changes

- b2a310b: Require the MemberJunction release this branch actually needs, in every package that asks for it.

  The calendar transport compiles against `GetEvents`, which `6.1.0-edge.5` does not carry, so the
  declared range moved to `^6.1.0-edge.6` across the workspace. Three published packages took that
  bump without a changeset naming them — `common-actions`, `common-ng` and
  `common-core-entities-server` — so they would never have versioned, and the raised floor would
  never have reached npm. A consumer installing them would resolve a MemberJunction that cannot
  satisfy their own dependency range.

  `mj-app.json`'s `mjVersionRange` moves with them, from `>=6.1.0-edge.5` to `>=6.1.0-edge.6`. It is
  the manifest `mj app install` checks, and leaving it behind meant a host sitting on exactly edge.5
  satisfied the manifest and then failed to install.

### Patch Changes

- 41b12f2: Angular — `ng-graph-view` and `ng-hierarchy-tree` were regular dependencies, so every consumer got a second copy of MJ.

  `@mj-biz-apps/common-ng` declared `@memberjunction/ng-graph-view` and `@memberjunction/ng-hierarchy-tree` under
  `dependencies`. Every other MJ package this library consumes — eleven of them, including `ng-base-forms`,
  `ng-entity-viewer` and `core-entities` — is a peer. These two were the exception, and `ng-graph-view` was in fact
  listed in _both_ sections.

  **A published Angular library must not depend on MJ directly.** A peer says "the host supplies this"; a dependency
  says "install your own." For MJ that difference is not cosmetic: a second physical copy of an MJ package means a
  second `MJGlobal` class registry and a second set of Angular component/DI tokens, so `@RegisterClass` lookups and
  `instanceof` checks silently resolve against the wrong copy. The failure surfaces far from the cause — a component
  that renders blank, or a registration that "already exists" — which is exactly the class of bug the peer convention
  across the other eleven packages exists to prevent.

  **This was reachable, not theoretical.** Both packages are imported at runtime: `ng-graph-view` by
  `common-relationship-graph.component.ts`, and `ng-hierarchy-tree` by `org-hierarchy-tree.component.ts`,
  `activity-hierarchy.panel.ts` and `activity-type-hierarchy.panel.ts`. A host on a different 6.1.x patch than the one
  npm resolved for the nested copy would get two, and npm is free to nest rather than dedupe whenever the host's
  resolved version differs from the declared range.

  `ng-hierarchy-tree` is added to `peerDependencies` at the same `^6.1.0-edge.6` range the rest of the package already
  uses; `ng-graph-view` simply loses its duplicate `dependencies` entry and keeps the peer it already had. The
  internal `@mj-biz-apps/common-entities` pin stays a real dependency — it is a sibling released in lockstep, not a
  host-supplied package.

  **No version ranges were changed.** `^6.1.0-edge.6` already admits 6.1.2 (`semver.satisfies('6.1.2',
'^6.1.0-edge.6')` is `true`), and `ci/sync-mj-app-version.mjs` documents the retained `-edge.N` suffix as
  deliberate — it states the floor the code actually needs, since the package imports `MJCard*` components that first
  appeared in `6.1.0-edge.3`. Stripping it is recorded there as a previously-reverted mistake, so it is left alone.

  Verified by building `@mj-biz-apps/common-ng` before and after the change against an identical tree: three
  pre-existing `TS2345` errors in both runs, none of them new. Those three are a local-environment artifact — the
  globally linked `@memberjunction/cli` symlink resolves a second `@memberjunction/*` tree out of the MJ checkout, so
  `FormNavigationEvent` has two declarations. That duplication is itself the same hazard this change removes from the
  published manifest.

- Updated dependencies [23b6827]
- Updated dependencies [ec6fab7]
  - @mj-biz-apps/common-entities@5.43.0

## 5.42.0

### Minor Changes

- b61b440: Add the shared BizApps dashboard stat tile: `bizapps-stat-tile` and `bizapps-stat-row`.

  Orders grew the first version of this tile and the other apps each grew a near-copy; this is
  the one they collapse into. It is a rewrite rather than a move — Orders' version rendered
  `class="mj-stat"` with every rule living in `orders-kit.css`, so copied into another app it
  rendered as three unstyled spans. Styles are now the component's own, design tokens only, under
  a `bizapps-stat` prefix that collides with neither `.mj-stat` (orders-kit) nor `.mjc-stat`
  (contracts-kit).

  Two behaviours the tile guarantees. A `null` or `undefined` value renders an em dash rather
  than `0`, so an unreadable count can never read as an empty queue — a real `0` still renders
  as `0`. And a tile that does nothing is not focusable, not announced as a button and not
  keyboard-activatable: the `Clickable` input decides, and when it is unset the tile falls back
  to whether anything subscribes to `Clicked`. Passing `Clickable` overrides that inference in
  both directions, which a row mixing live and inert tiles needs — Angular subscribes to an
  output whenever a template binds it, whatever the handler expression later evaluates to.

  `bizapps-stat-tile` takes `Label`, `Icon`, `Value`, `Detail`, `Tone` and `Clickable`, and emits
  `Clicked`. `bizapps-stat-row` takes `Error` and renders the row's one shared error line.

### Patch Changes

- @mj-biz-apps/common-entities@5.42.0

## 5.41.0

### Patch Changes

- Updated dependencies [783936a]
- Updated dependencies [7d94d43]
  - @mj-biz-apps/common-entities@5.41.0

## 5.40.0

### Minor Changes

- 06ea2b3: Directory dashboard Latest People / Latest Relationships and the People and Organizations resources use `mj-entity-viewer` bound to stored User Views (`Common: People directory`, `Common: Latest people`, `Common: Organizations directory`, `Common: Latest relationships`) with PhotoURL / LogoURL in GridState.

### Patch Changes

- 5994721: Directory dashboard tiles use MJ Query Common: Directory Dashboard Summary (COUNT over the whole party file) instead of counting a RunView MaxRows=1000 snapshot. Latest people/relationships viewers use entity-viewer chrome: embedded so Filter records and the extra grid Search box are gone.
- cd879e6: Classify People.PhotoURL and Organizations.LogoURL as EntityField.ExtendedType=Image and lock AutoUpdateExtendedType so CodeGen cannot revert them to URL. mj-entity-viewer and ng-base-forms then render thumbnails / image upload from metadata.
- Updated dependencies [e21b2db]
- Updated dependencies [b4387e4]
- Updated dependencies [dc7693c]
- Updated dependencies [22f6624]
  - @mj-biz-apps/common-entities@5.40.0

## 5.39.0

### Patch Changes

- 7887d5d: License declarations now agree on BUSL-1.1 everywhere.

  `LICENSE`, `package.json`, `mj-app.json` and every workspace package already declared
  BUSL-1.1. Two statements still said ISC: the README badge, which is the first license
  statement a reader meets and so outranked all of them in practice, and the `mj-app.json`
  sample in `docs/open-app.md` — this repo is the reference Open App, so that snippet is
  copied into new repos and is how the wrong value spreads. The badge now links to `LICENSE`.

- Updated dependencies [7887d5d]
  - @mj-biz-apps/common-entities@5.39.0

## 5.38.0

### Patch Changes

- Updated dependencies [4c27078]
- Updated dependencies [4c27078]
  - @mj-biz-apps/common-entities@5.38.0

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

### Patch Changes

- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
  - @mj-biz-apps/common-entities@5.37.0

## 5.36.0

### Minor Changes

- 60804ac: Ship CodeGen entity metadata, base views, and CRUD procedures for the six Activity tables introduced in V202608171935. A clean migrate previously left those tables without \_\_mj.Entity rows, so metadata sync of activity-types failed.
- 6fe1f09: Register the Activity related-name virtual EntityFields on Activity Links and Activity Files so save-capture ResultTables match the base views. Also covers the consumer-blind CodeGen V (no Orders in Common), Organizations CascadeDeletes off, and Activity Types hierarchy virtuals.

### Patch Changes

- Updated dependencies [60804ac]
- Updated dependencies [6fe1f09]
  - @mj-biz-apps/common-entities@5.36.0

## 5.35.1

### Patch Changes

- eac151e: Declare BUSL-1.1 in mj-app.json. The LICENSE file and every package already
  state BUSL-1.1; the manifest still said ISC, so anything reading it saw the
  wrong license.
- Updated dependencies [eac151e]
  - @mj-biz-apps/common-entities@5.35.1

## 5.35.0

### Minor Changes

- 6ce1aaf: Add the Common Explorer application (Directory / People / Organizations) and an operational directory dashboard: cheap counts, gap queues, recent people, organization-type mix, and list pages that open records.
- 07e27b6: Add interactive CommonRelationshipGraphComponent with on-demand expansion, add Relationship Graph navigation tab to Common application metadata, add list/graph toggle to Person and Organization relationship panels, and register Application Roles metadata for UI and Developer roles.
- 0e33a0c: Enhance RelationshipList with full-width native link field search and dedicated Add/Edit form card; enable collapsing hero headers during form EditMode to maximize vertical workspace; persist graph layout and zoom preferences via UserInfoEngine.

### Patch Changes

- 32c72f6: feat(common-ng): add interactive visual org chart to OrgHierarchyTree with UserInfoEngine persistence

  - Upgrades `OrgHierarchyTreeComponent` to support switching between an interactive **Visual Org Chart Canvas** (powered by `@memberjunction/ng-hierarchy-tree`) and the classic Outline list.
  - Integrates user preference persistence via `UserInfoEngine` (`'mj.orgHierarchy.viewMode'`).
  - Supports smooth pan, zoom, auto-fit, and direct navigation to parent/subsidiary organization records.

- bba54cb: Restyle Person/Org identity headers to match the payment card: compact surface, badge row, and a metric strip. PhotoURL / LogoURL already replace initials when set.
- c638c00: Person and Organization identity headers stack edit fields as labeled columns. Each field is wrapped so mj-form-field's display:contents cannot leak into a parent grid. Two-across only when the hero is at least 52rem wide; URLs and description still span the full row.
- 4b4bcaa: Stop overriding generated People and Organization forms. Address, contact-method, relationship, and org-hierarchy widgets register as BaseFormPanel contributions. Identity heroes (`contributionKey: 'header'`) replace the Personal Identity / Organization Identity field panels so verticals can last-win the same key (Orders adds stats without forking the form).
- cbd0e27: Add RelatedRecordCollection metadata configuration for People and Organizations (Contact Methods, Relationships, Child Organizations) and synchronize CodeGen output.
- 99efae7: Relationship list fills leftover left-nav height without parking its header mid-column. Type lookup is UUID-normalized so links still render when ID casing differs, and the empty state says there are no relationships instead of a blank panel.
- Updated dependencies [1f07f2a]
- Updated dependencies [026b83e]
- Updated dependencies [4b4bcaa]
- Updated dependencies [cbd0e27]
  - @mj-biz-apps/common-entities@5.35.0

## 5.34.0

### Minor Changes

- 2c8c1bc: Address/contact widgets: MJ design tokens, two field-population bugs, and the layered base views that make the Primary Address panel work at all.

  **Design tokens.** All four shared widgets (address editor, contact method list, relationship list, org hierarchy tree) predate MJ's token system and hardcoded 191 colour values, so they were unreadable in dark mode — dark grey label text on a dark surface, and white form-input backgrounds. Every value now maps to a semantic token (`--mj-text-*`, `--mj-bg-surface*`, `--mj-border-*`, `--mj-status-*`), with translucent tints via `color-mix()` so they adapt too. Note that 8 of these were CSS _keyword_ colours (`background: white`) rather than hex — MJ's `check:ui-tokens` gate only scans hex/rgb/hsl, so those would not have been caught by it, and they were the ones most visibly breaking dark mode.

  **Postal-code lookup never filled the state box.** The Postal Code Lookup action returns its `Message` as the raw `ProviderGeocodeResult`, whose field is `StateProvinceCode` / `StateProvinceName`; there is no `State` on that shape (`State` exists only as a separate Output param). Reading `address.State` was therefore always `undefined` — City worked purely because that name happens to match. Now reads `StateProvinceCode ?? StateProvinceName ?? State`.

  **Mailing addresses showed a blank icon.** The seed data used `fa-solid fa-mailbox`, which is Font Awesome **Pro**; the bundled set is Free, so the browser matched no rule and rendered an empty square. The existing `|| fallback` could not help because the class was non-empty, just unrenderable. Corrected the seed to `fa-solid fa-envelope`, and added `resolveIconClass()`, which also falls back for blank, whitespace-only, style-only (`fa-solid` alone) and known Pro-only classes.

  **Primary Address panel was empty on every record.** The Person and Organization forms bind to `PrimaryAddressLine1` / `City` / `State` / `PostalCode` / `Country` / `Type`, which only ever existed on the hand-written `vwPeopleExtended` / `vwOrganizationsExtended` — archived, and present in no current database. This completes the move to MJ layered base views planned in 35bb1fa and unblocked by MJ#3419: CodeGen now generates everything mechanical under `vwPeopleGenerated` / `vwOrganizationsGenerated`, and this app owns a thin `SELECT g.*, <enriched columns>` wrapper. The 14 layered columns register as virtual `EntityField`s, so the forms populate with no template change. Both wrappers expose a superset of the previous base views — no column is lost, and foreign keys added later gain their display fields automatically instead of silently going missing.

  While porting the archived view, one bug was found and not carried over: it resolved the polymorphic `AddressLink` with `WHERE [Name] = 'MJ.BizApps.Common: People'` — dotted. That subquery returns NULL, so the join matched nothing and every address column came back NULL. Restoring those views as-written would have produced the same empty panel, looking exactly like "this person has no primary address".

### Patch Changes

- cefafed: Fix address editor: adding an address failed with a SQL uniqueidentifier conversion error.

  `person-form` and `organization-form` passed the address editor a DOTTED entity name
  (`MJ.BizApps.Common: People`). The authoritative prefix is UNDERSCORED —
  `MJ_BizApps_Common: `, as declared in this repo's own `metadata/schema-info/.schema-info.json`
  — so the lookup missed and `loadData()` returned early, leaving both `resolvedEntityID` and
  `AddressTypes` empty. The editor still rendered an editable form, so saving sent empty strings
  into `AddressLink.EntityID` and `AddressLink.AddressTypeID` (both NOT NULL uniqueidentifier),
  and the insert died at the database with "Conversion failed when converting from a character
  string to uniqueidentifier". This is the same dots-vs-underscores mistake that took down ORDER
  CONFIRM in bizapps-orders (corrected there 2026-08-03); these two templates were the last live
  instances in the estate.

  Also hardens the component so a bad `EntityName` can no longer reach the database:

  - resolve via `Metadata.EntityByName()` rather than `Entities.find(e => e.Name === …)` — the
    MJ-documented lookup, case- and whitespace-insensitive and O(1); the strict equality check is
    what turned a near-miss into a total miss
  - a new `LoadError` state renders the misconfiguration in the UI instead of console-only
  - `onSave()` refuses to save when the entity or the address type is unresolved, naming which

- Updated dependencies [2c8c1bc]
- Updated dependencies [ab9f88e]
- Updated dependencies [2f8dd2b]
  - @mj-biz-apps/common-entities@5.34.0

## 5.33.2

### Patch Changes

- Updated dependencies [c2974b6]
  - @mj-biz-apps/common-entities@5.33.2

## 5.33.1

### Patch Changes

- Updated dependencies [6eae25b]
  - @mj-biz-apps/common-entities@5.33.1

## 5.33.0

### Minor Changes

- 2c33643: Decouple Person from MJ User (fixes #36): saving a Person no longer provisions, links, syncs, or deactivates MJ User accounts. `PersonEntityServer` is reduced to a deprecated compatibility shell (protected helpers retained for downstream subclasses); the `LinkedUserID` EntityField is marked Status='Deprecated' via migration; the People entity is declared an overlapping IS-A parent (`AllowMultipleSubtypes=1`) so platform layers (e.g., host-specific People subtypes) can own the person-to-user binding as an IS-A subtype. The LinkedUserID column remains physically in place; data disposition is owned by the platform layer's migration. The custom Person form no longer renders LinkedUserID.

### Patch Changes

- Updated dependencies [1ffb2a5]
  - @mj-biz-apps/common-entities@5.33.0

## 5.32.0

### Minor Changes

- b5f34d2: PG fixes for CanonicalSchema and CodeGen

### Patch Changes

- Updated dependencies [b5f34d2]
  - @mj-biz-apps/common-entities@5.32.0

## 5.31.3

### Patch Changes

- 5346c70: Upgraded BAC to MJ 5.44; PostgreSQL install verified, seeds fixed.
- Updated dependencies [5346c70]
  - @mj-biz-apps/common-entities@5.31.3

## 5.31.2

### Patch Changes

- 969954b: fix(common): lowercase PostgreSQL app schema name in migrations to match physical schema
- Updated dependencies [969954b]
  - @mj-biz-apps/common-entities@5.31.2

## 5.31.1

### Patch Changes

- @mj-biz-apps/common-entities@5.31.1

## 5.31.0

### Minor Changes

- 64200c7: Added PG support and MJ upgrade to 5.40.2

### Patch Changes

- Updated dependencies [64200c7]
  - @mj-biz-apps/common-entities@5.31.0

## 5.30.1

### Patch Changes

- Updated dependencies [a46ab44]
  - @mj-biz-apps/common-entities@5.30.1

## 5.30.0

### Patch Changes

- Updated dependencies [49d5b9c]
  - @mj-biz-apps/common-entities@5.30.0

## 5.29.0

### Minor Changes

- b0b2d13: Adds BAC's first Metadata_Sync migration plus a Person.DisplayName computed column so consumers get correct seed data and friendly entity display names

### Patch Changes

- Updated dependencies [b0b2d13]
  - @mj-biz-apps/common-entities@5.29.0

## 5.28.0

### Minor Changes

- b61bb46: Upgrade MJ to 5.33.0, regenerate BAC's CRUD sprocs with v5.33 tolerant signatures, and enable cascade deletes on Organizations.

### Patch Changes

- Updated dependencies [b61bb46]
  - @mj-biz-apps/common-entities@5.28.0

## 5.27.1

### Patch Changes

- fa421da: Move `@memberjunction/*` and `@angular/*` deps to peerDependencies so consuming MJ apps resolve a single instance and avoid duplicate singletons.
- Updated dependencies [fa421da]
  - @mj-biz-apps/common-entities@5.27.1

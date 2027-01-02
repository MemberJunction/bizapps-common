# @mj-biz-apps/common-core-entities-server

## 7.2.0

### Minor Changes

- 4bdd835: Add additive `Activity.ICalUID` (`NVARCHAR(255) NULL` / `VARCHAR(255) NULL`, historical backfill, and unique filtered index `UQ_Activity_ICalUID_StartedAt`) across SQL Server and PostgreSQL, canonicalize `ICalUID` across ORM and stored procedures, upgrade `ActivitySyncEngine` / `MSGraphCalendarSyncProvider` / `ActivityWriter` / `DatabaseConsentStore` to deduplicate calendar activities across multiple internal mailboxes by `ICalUID` (with recurring occurrence disambiguation and fallback to provider `ExternalID` when `ICalUID` is absent), and expose consumer-blind `ProjectMeetingToActivityTimeline(...)` for downstream apps to project customer-facing meetings onto the CRM Activity timeline with `ICalUID` deduplication, visibility enforcement, and withdrawal-safe enrichment.
- db02a5e: Add opt-in one-way User & Employee to Person synchronization (`UserEmployeePersonSyncService`, on-demand `Common.SyncUsersAndEmployeesToPeople` Action with `DryRun` preview and conflict-safe reporting, and a `Disabled`-by-default hourly Scheduled Job) plus dual-DB `Activity.MeaningfulnessScore` (0-5 CHECK-constrained `DECIMAL(3,2)` / `NUMERIC(3,2)`), `MeaningfulnessScoredAt`, and non-PII `MeaningfulnessReason` columns with regenerated entity/GraphQL types, `ActivityMeaningfulnessInferProcessor` privacy sanitizer, and a one-click-enable Knowledge Hub Feature Pipeline (`Activity Meaningfulness Scoring`).
- 7c35e1f: Require MJ 6.3.0-edge.8 for temporary PostgreSQL schema grants on managed hosts. Use lowercase migration history on new PostgreSQL installations.

  Add opt-in, rule-set-scoped phrase redaction for Activity Sync. Withdrawal now clears derived scores and scrubs Record Change payloads, including earlier withdrawals. The server reserves the `withdrawn:` prefix for consent withdrawals. Pause Activity writes and sync until the updated server, worker and migrations are all deployed.

### Patch Changes

- ad8c9f3: Scrub internal, customer, and personal references from package sources, tests, prototypes, and changelogs, replacing fixture domains, identities, and example tags with generic neutral examples (no runtime behavior change).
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

### Patch Changes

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

### Patch Changes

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

### Patch Changes

- @mj-biz-apps/common-entities@5.67.0

## 5.66.0

### Patch Changes

- Updated dependencies [8bae1a8]
- Updated dependencies [d888586]
  - @mj-biz-apps/common-entities@5.66.0

## 5.65.0

### Patch Changes

- Updated dependencies [9365ded]
  - @mj-biz-apps/common-entities@5.65.0

## 5.64.0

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

### Patch Changes

- Updated dependencies [77b78e7]
- Updated dependencies [5336ee1]
  - @mj-biz-apps/common-entities@5.58.0

## 5.57.1

### Patch Changes

- @mj-biz-apps/common-entities@5.57.1

## 5.57.0

### Patch Changes

- Updated dependencies [692f407]
- Updated dependencies [eacf9d3]
  - @mj-biz-apps/common-entities@5.57.0

## 5.56.0

### Patch Changes

- Updated dependencies [8b8e5cd]
- Updated dependencies [d790620]
- Updated dependencies [01b4cc4]
  - @mj-biz-apps/common-entities@5.56.0

## 5.55.0

### Patch Changes

- Updated dependencies [aa193b3]
- Updated dependencies [575a10c]
  - @mj-biz-apps/common-entities@5.55.0

## 5.54.0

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

- 7955abc: `@mj-biz-apps/common-core-entities-server` no longer re-exports `LoadActivitySyncEngine` and no
  longer depends on `@mj-biz-apps/common-activity-sync`. Import `LoadActivitySyncEngine` from
  `@mj-biz-apps/common-activity-sync`, as `@mj-biz-apps/common-server` now does. Startup behaviour is
  unchanged.
- Updated dependencies [1045bc7]
- Updated dependencies [c842ff1]
  - @mj-biz-apps/common-entities@5.53.0

## 5.52.0

### Patch Changes

- 73019c2: MemberJunction packages are peer dependencies with caret ranges (`^6.1.5`, no `~`, nothing in
  `dependencies`), so a 6.2 host keeps one copy of MemberJunction instead of installing a second 6.1
  tree. devDependencies and the root `pnpm.overrides` use the same `^6.1.5` floor. Adds
  `check-dependency-model` to CI.
- Updated dependencies [73019c2]
- Updated dependencies [88eb6ae]
  - @mj-biz-apps/common-activity-sync@5.52.0
  - @mj-biz-apps/common-entities@5.52.0

## 5.51.0

### Patch Changes

- Updated dependencies [c588769]
- Updated dependencies [679bfe0]
- Updated dependencies [f3588b3]
- Updated dependencies [d325500]
  - @mj-biz-apps/common-entities@5.51.0
  - @mj-biz-apps/common-activity-sync@5.51.0

## 5.50.2

### Patch Changes

- @mj-biz-apps/common-activity-sync@5.50.2
- @mj-biz-apps/common-entities@5.50.2

## 5.50.1

### Patch Changes

- @mj-biz-apps/common-activity-sync@5.50.1
- @mj-biz-apps/common-entities@5.50.1

## 5.50.0

### Patch Changes

- Updated dependencies [dde861a]
  - @mj-biz-apps/common-entities@5.50.0
  - @mj-biz-apps/common-activity-sync@5.50.0

## 5.49.0

### Patch Changes

- Updated dependencies [ac184f2]
  - @mj-biz-apps/common-entities@5.49.0
  - @mj-biz-apps/common-activity-sync@5.49.0

## 5.48.0

### Patch Changes

- Updated dependencies [680a2de]
- Updated dependencies [4222b02]
- Updated dependencies [e67224c]
  - @mj-biz-apps/common-entities@5.48.0
  - @mj-biz-apps/common-activity-sync@5.48.0

## 5.47.0

### Patch Changes

- Updated dependencies [0d8364d]
- Updated dependencies [b8584a5]
- Updated dependencies [ec92d4a]
  - @mj-biz-apps/common-entities@5.47.0
  - @mj-biz-apps/common-activity-sync@5.47.0

## 5.46.3

### Patch Changes

- @mj-biz-apps/common-activity-sync@5.46.3
- @mj-biz-apps/common-entities@5.46.3

## 5.46.2

### Patch Changes

- @mj-biz-apps/common-activity-sync@5.46.2
- @mj-biz-apps/common-entities@5.46.2

## 5.46.1

### Patch Changes

- Updated dependencies [a99d1b6]
  - @mj-biz-apps/common-activity-sync@5.46.1
  - @mj-biz-apps/common-entities@5.46.1

## 5.46.0

### Patch Changes

- Updated dependencies [12a6de8]
- Updated dependencies [2f28572]
  - @mj-biz-apps/common-entities@5.46.0
  - @mj-biz-apps/common-activity-sync@5.46.0

## 5.45.0

### Patch Changes

- Updated dependencies [868b125]
  - @mj-biz-apps/common-entities@5.45.0
  - @mj-biz-apps/common-activity-sync@5.45.0

## 5.44.0

### Patch Changes

- Updated dependencies [701e505]
- Updated dependencies [7056463]
  - @mj-biz-apps/common-activity-sync@5.44.0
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

- Updated dependencies [23b6827]
- Updated dependencies [192cc39]
- Updated dependencies [4ad78ac]
- Updated dependencies [9d5cb06]
- Updated dependencies [b1e8650]
- Updated dependencies [9fc60ef]
- Updated dependencies [3aeb4a1]
- Updated dependencies [7e6e87c]
- Updated dependencies [ec6fab7]
  - @mj-biz-apps/common-entities@5.43.0
  - @mj-biz-apps/common-activity-sync@5.43.0

## 5.42.0

### Patch Changes

- @mj-biz-apps/common-activity-sync@5.42.0
- @mj-biz-apps/common-entities@5.42.0

## 5.41.0

### Patch Changes

- Updated dependencies [783936a]
- Updated dependencies [7d94d43]
  - @mj-biz-apps/common-entities@5.41.0
  - @mj-biz-apps/common-activity-sync@5.41.0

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

## 5.39.0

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
  - @mj-biz-apps/common-entities@5.39.0

## 5.38.0

### Patch Changes

- Updated dependencies [4c27078]
- Updated dependencies [4c27078]
  - @mj-biz-apps/common-entities@5.38.0
  - @mj-biz-apps/common-activity-sync@5.38.0

## 5.37.0

### Minor Changes

- d73a3af: Activity Sync Engine P4/P5 — engine, writer, identity resolver, fixture and Graph providers.

  Graph refuses live fetch until an Exchange Application Access Policy exists. Synced
  activities are Visibility=Private. Unmatched addresses become unresolved ActivityLinks.
  Dry runs never set WatermarkAfter. Exclusions run first and are absolute.

### Patch Changes

- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
- Updated dependencies [d73a3af]
  - @mj-biz-apps/common-entities@5.37.0
  - @mj-biz-apps/common-activity-sync@5.37.0

## 5.36.0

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

### Patch Changes

- Updated dependencies [1f07f2a]
- Updated dependencies [026b83e]
- Updated dependencies [4b4bcaa]
- Updated dependencies [cbd0e27]
  - @mj-biz-apps/common-entities@5.35.0

## 5.34.0

### Patch Changes

- e69c364: Import UserCache from @memberjunction/generic-database-provider — MJ #3734 moved it out of @memberjunction/sqlserver-dataprovider with no re-export, so this package failed to compile against MJ next. Peer dependency swapped accordingly (PersonEntityServer was the only sqlserver-dataprovider usage). Requires the first MJ edge release that carries #3734.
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

- 6e0ea6c: Add system user guards to PersonEntityServer to prevent syncUserRecord and autoLinkUser from modifying the MJ system user record. Change method visibility from private to protected for downstream overridability.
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

### Minor Changes

- 49d5b9c: Add CoreEntitiesServer package with PersonEntityServer and LinkedUserID unique constraint

### Patch Changes

- Updated dependencies [49d5b9c]
  - @mj-biz-apps/common-entities@5.30.0

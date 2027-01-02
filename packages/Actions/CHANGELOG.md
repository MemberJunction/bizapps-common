# @mj-biz-apps/common-actions

## 7.2.0

### Minor Changes

- 57aaa7d: Add dual-dialect (SQL Server + PostgreSQL) schema, declarative metadata, CodeGen entities/resolvers/forms, and server engines for External Identities (`ExternalIdentityType`, `ExternalIdentity`, `BaseExternalIdentity` driver hierarchy with `ApolloExternalIdentityDriver` and `LinkedInExternalIdentityDriver`, and `CommonExternalIdentityEntityStore`), Association / Organization Job Posting Crawler (`OrganizationJobsPage` with `Priority`, `OrganizationJobPosting` wired to `JobFunctionID`/`SeniorityLevelID` and shared Feature Pipeline classification, `OrganizationJobCrawlRun`, and `OrganizationJobCrawlerService` with 3-layer member job board filter, 2-miss close guard, and 180-day repost linking), and Position Change Alerts (`PositionChangeEventType`, `PositionChangeMatchMethod`, `PersonPositionChangeEvent`, and `PositionChangeEvaluator` wired to the `Activity.MeaningfulnessScore` warmth gate).
- 5fcfd2a: Add shipped Guided Tours, Learning Paths, and UI tour anchors.

## 7.1.0

## 7.0.2

## 7.0.1

## 7.0.0

## 5.67.0

## 5.66.0

## 5.65.0

## 5.64.0

## 5.63.0

## 5.62.0

## 5.61.0

## 5.60.0

## 5.59.0

## 5.58.0

## 5.57.1

## 5.57.0

## 5.56.0

## 5.55.0

## 5.54.0

## 5.53.1

## 5.53.0

## 5.52.0

### Patch Changes

- 73019c2: MemberJunction packages are peer dependencies with caret ranges (`^6.1.5`, no `~`, nothing in
  `dependencies`), so a 6.2 host keeps one copy of MemberJunction instead of installing a second 6.1
  tree. devDependencies and the root `pnpm.overrides` use the same `^6.1.5` floor. Adds
  `check-dependency-model` to CI.

## 5.51.0

## 5.50.2

## 5.50.1

### Patch Changes

- 5f58fef: Declare `@mj-biz-apps/common-actions` as a server package in `mj-app.json`, not a shared one.

  It imports `BaseAction` and `ActionEngineServer` from `@memberjunction/actions` and peers on `@memberjunction/core-entities-server` and `@memberjunction/aiengine`, so it cannot load in a browser. Listed under `shared`, `mj app install` also wrote it into the host's `dynamicPackages.client`, which the client bootstrap imports. It is now a `server` entry with the `actions` role. Server registration is unchanged: `@mj-biz-apps/common-server` already imports it.

  On an existing host, `mj app upgrade` removes the stale `dynamicPackages.client` entry: since MJ 6.1.0 (this app's `mjVersionRange` floor) the upgrade prunes each array against what the manifest now declares for it, and the client keep-set is built from `client` and `shared` only.

## 5.50.0

## 5.49.0

## 5.48.0

## 5.47.0

## 5.46.3

## 5.46.2

## 5.46.1

## 5.46.0

## 5.45.0

## 5.44.0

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

## 5.42.0

## 5.41.0

## 5.40.0

## 5.39.0

### Patch Changes

- 7887d5d: License declarations now agree on BUSL-1.1 everywhere.

  `LICENSE`, `package.json`, `mj-app.json` and every workspace package already declared
  BUSL-1.1. Two statements still said ISC: the README badge, which is the first license
  statement a reader meets and so outranked all of them in practice, and the `mj-app.json`
  sample in `docs/open-app.md` — this repo is the reference Open App, so that snippet is
  copied into new repos and is how the wrong value spreads. The badge now links to `LICENSE`.

## 5.38.0

## 5.37.0

## 5.36.0

## 5.35.1

### Patch Changes

- eac151e: Declare BUSL-1.1 in mj-app.json. The LICENSE file and every package already
  state BUSL-1.1; the manifest still said ISC, so anything reading it saw the
  wrong license.

## 5.35.0

## 5.34.0

## 5.33.2

## 5.33.1

## 5.33.0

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

## 5.30.0

## 5.29.0

### Minor Changes

- b0b2d13: Adds BAC's first Metadata_Sync migration plus a Person.DisplayName computed column so consumers get correct seed data and friendly entity display names

## 5.28.0

### Minor Changes

- b61bb46: Upgrade MJ to 5.33.0, regenerate BAC's CRUD sprocs with v5.33 tolerant signatures, and enable cascade deletes on Organizations.

## 5.27.1

### Patch Changes

- fa421da: Move `@memberjunction/*` and `@angular/*` deps to peerDependencies so consuming MJ apps resolve a single instance and avoid duplicate singletons.

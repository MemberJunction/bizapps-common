# Standard BizApps Deployment & Release Process

This document is the **canonical deployment standard** for all MemberJunction BizApps repositories (`@mj-biz-apps/*`). Every other BizApps repo should point here and list only its repo-specific departures (see [Repo Departure Pointer Template](#repo-departure-pointer-template) below).

---

## Design Goal: One-Person Release Pipeline

A single engineer should be able to cut a release end-to-end using **workflow dispatches + approving bot-opened PRs**, with **no second human reviewer required**, while every automated build, migration, and readiness check remains strictly enforced.

How GitHub rulesets make this safe:
- **`protect-main` (and `protect-lts`)** holds *only* the human-review requirement, and grants a scoped `pull_request`-mode bypass to the Release GitHub App.
- **`protect-main-checks`** holds branch deletion protection, non-fast-forward protection, and all required `rr:` (release-readiness) + `build` checks. **The App does NOT bypass `protect-main-checks`.**
- **`Cut the Release` (`release.yml`)** only accepts a `line` name (validated against `release-lines.json` on `next`) — never an arbitrary PR number — so the bypass can only ever merge the Changesets bot's own `changeset-release/*` PR.

---

## Step-by-Step Release Runbook

### Step 1 — Prepare Metadata Sync + PG Counterpart (`prepare-metadata-sync.yml`)
*Run whenever `metadata/` changed since the last release.*

1. Dispatch **Actions → Prepare Metadata Sync** (`workflow_dispatch`):
   - `line`: leave blank for `next`, or enter an open LTS line (e.g., `6.2`).
   - `dry_run`: `false` (or `true` to inspect generated `.sql` + `.pg.sql` artifacts before opening a PR).
2. The workflow automatically:
   - Generates an idempotent `migrations/V...__Metadata_Sync.sql` migration.
   - Generates its PostgreSQL counterpart in `migrations-pg/` (`mj migrate convert` + `scripts/pg-finalize.mjs`).
   - Verifies T-SQL replay + **0-delta `mj sync push` no-op** against a clean-room SQL Server 2022 database.
   - Opens a bot-authored PR targeting `next` (labelled for auto-backport to any open `lts/*` lines).
3. **Human step:** Review the diff, approve the bot-opened PR, and merge it.

### Step 2 — Verify Version PR (`version.yml`)
- Merging to `next` (or an `lts/X.Y` branch) triggers `version.yml`, which opens/updates the bot-authored Version Packages PR (`changeset-release/main` → `main`, or `changeset-release/lts/X.Y` → `lts/X.Y`), computing versions from `.changeset/*.md` and updating `mj-app.json`.
- Wait for `build` and all `rr:` (`release-readiness`) checks to turn green on that PR.
- *(If the repo ships PostgreSQL migrations, run `pg-migrations.yml` as a release-time parity check if needed.)*

### Step 3 — Cut the Release (`release.yml`)
1. Dispatch **Actions → Cut the Release** (`workflow_dispatch`):
   - Leave `line` empty to release `main` (newest line), or specify an older LTS line (e.g., `6.2`).
2. The Release App merges the `changeset-release/*` PR into `main` (or `lts/X.Y`).

### Step 4 — Automatic Build, Publish, Tag & Back-Merge (`publish.yml`)
Merging into `main` (or `lts/**`) automatically triggers `publish.yml`:
1. Builds all workspace packages.
2. Runs `changeset publish` (publishes every package whose version is not yet on npm under the line's dist-tag; skips already-published versions).
3. Tags `vX.Y.Z`.
4. Opens and merges the back-merge PR (`release-back-merge/vX.Y.Z`) back into `next` (or the tracked `lts/*` line).

---

## LTS Lines, npm Dist-Tags & npm Seed Requirements

### Release Lines & Dist-Tags (`release-lines.json`)
- `release-lines.json` on `next` is the single source of truth for active release lines:
  - **`main`** (newest line): publishes to npm dist-tag **`latest`**.
  - **`lts/X.Y`** (older supported lines): publishes to npm dist-tag **`lts-X.Y`**.
  - **`next`**: never publishes directly (except as a documented `branch: "next"` exception in `release-lines.json`).
- **Cutting an LTS branch from `next`:** When cutting a new `lts/X.Y` branch from `next`, regenerate/verify schema alignment and stamp at cut time so upgrades from any prior branch remain deterministic.

### First-Time npm Seed & OIDC Requirement
> [!IMPORTANT]
> **Any brand-new `@mj-biz-apps/*` package must be seeded once on npm before `publish.yml` can publish it automatically.**
> 1. Publish an initial seed version (`0.0.1` or first release) to npmjs.org under the `@mj-biz-apps` org.
> 2. Configure **npm OIDC Trusted Publishing** on the package settings pointing to the repo's `.github/workflows/publish.yml`.
> 3. Without this one-time seed + OIDC link, `changeset publish` fails with `E404` / `E403` during `publish.yml`.

---

## Snags & Recovery Playbook (With Repo Examples)

Agents and engineers hitting a failure in the release pipeline should follow these proven recovery patterns:

### 1. Bad PostgreSQL Counterpart (`.pg.sql`)
- **Symptoms:** `pg-migrations.yml` fails with syntax errors (`RETURNING` syntax, uppercase/mixed-case view schema, or `value too long` on older MJ core tags).
- **Recovery:** Patch the `.pg.sql` migration (and update `scripts/pg-finalize.mjs` if it's a converter pattern), then re-run `pg-migrations.yml` (`workflow_dispatch`).
- **Example:** `MemberJunction/bizapps-orders#1264` (`fix(pg): fix V202612271200 spCreate RETURNING syntax and lowercase view schema`).

### 2. Missing or Conflicted Auto-Backmerge (`release-back-merge/vX.Y.Z`)
- **Symptoms:** `publish.yml` published and tagged `vX.Y.Z`, but the back-merge PR into `next` failed to merge due to a conflict — often a `.changeset/*.md` file that `changeset version` consumed on `main` while `next` still has it.
- **Recovery:** Resolve the merge conflict on `release-back-merge/vX.Y.Z` (or drop the already-consumed changeset file on `next`) and merge it so `version.yml` doesn't trigger a duplicate bump.
- **Example:** `MemberJunction/bizapps-orders#1058` (`chore(release): drop the changeset the last release consumed`).

### 3. `Prepare Metadata Sync` Clean-Room Replay Failure
- **Symptoms:** Clean-room SQL Server 2022 replay finishes with a non-zero `mj sync push` delta (metadata isn't idempotent).
- **Recovery:** Inspect the reported dirty field in the workflow logs, remove/normalize the non-idempotent field in `metadata/` JSON, merge to `next`, and re-dispatch `Prepare Metadata Sync`.
- **Example:** `MemberJunction/bizapps-orders#1265` (`fix(metadata): omit empty WhereClause on filtered User Views for sync idempotency`) followed by `#1266` (`V202612292326__v7.2.x__Metadata_Sync`).

### 4. Workflow / Build Failure from Upstream MJ Edge Changes or Date-Sensitive Tests
- **Symptoms:** `build.yml` fails on a PR unrelated to your diff — e.g., a newly published `@memberjunction/*` Edge package tightened a TypeScript interface, or a hardcoded date fixture expired.
- **Recovery:** Fix the compile/test regression in a small, targeted commit on `next` (never bypass `build.yml`) and re-run.
- **Example:** `MemberJunction/bizapps-orders#1271` (fixed `TemplateData` index-signature tightening in `renewal-payment-link.ts` + `2026-12-31` expiry in `EntitlementRead.test.ts`).

### 5. npm Publish / Token / Seed Failure
- **Symptoms:** `publish.yml` fails on `changeset publish` with `E403`/`E404` or `ENEEDAUTH`.
- **Recovery:** Confirm the package has been seeded on npmjs.org, verify OIDC Trusted Publisher is configured for `publish.yml` (and `id-token: write` permission is set), check that no conflicting version/dist-tag already exists, then re-dispatch `publish.yml` (`workflow_dispatch`).

---

## Repo Departure Pointer Template

Copy this block into `docs/deployment-process.md` in every other BizApps repository:

```markdown
# Deployment & Release Process

This repository follows the canonical BizApps deployment standard documented in
[`bizapps-common/docs/deployment-process.md`](https://github.com/MemberJunction/bizapps-common/blob/next/docs/deployment-process.md).

## Departures from the Standard
- *(List any repo-specific workflows, PG dependency install orders, extra bundle builds, or custom gates here. If none, write "None — follows standard verbatim.")*
```

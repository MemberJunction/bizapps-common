# PostgreSQL Support

BizApps Common installs into a MemberJunction database on **either SQL Server or PostgreSQL**
(including AWS Aurora / RDS, Cloud SQL, and Azure Database for PostgreSQL), mirroring how
MemberJunction itself supports both platforms.

The canonical migrations are authored once in SQL Server T‑SQL under `migrations/`. A converted
PostgreSQL set lives under `migrations-pg/`. A single environment variable selects which set runs.

---

## TL;DR — install on PostgreSQL

```bash
# 1. point at a PostgreSQL MJ instance
export DB_PLATFORM=postgresql
# DB_HOST/DB_PORT(5432)/DB_DATABASE/DB_USERNAME/DB_PASSWORD + CODEGEN_DB_* as usual

# 2. apply the app migrations to a host with MJ core already installed
pnpm run mj:migrate:pg
```

Use MJ CLI and core **6.3.0-edge.8 or later on the 6.3 line**. On managed PostgreSQL,
the database owner must be a member of `mj_rls_bypass`. MJ temporarily grants the
role schema `CREATE` for trigger ownership transfers and removes only the grant it
added. No default privilege change is needed. See the [verification runbook](../migrations-pg/docs/PG_INSTALL_VERIFICATION.md).

The PostgreSQL script uses lowercase `__mj_bizappscommon` for Skyway history.
The SQL Server script (`pnpm run mj:migrate`) uses `__mj_BizAppsCommon`. If an
existing PostgreSQL development database has its history in the quoted mixed-case
schema, continue using the original command until its history is moved.

---

## How platform selection works (inherited from the MJ CLI — no custom code)

The mechanism is entirely provided by `@memberjunction/cli`.
BizApps Common does **not** reimplement any of it:

- **`DB_PLATFORM`** (`sqlserver` | `postgresql`) is read by the CLI. There is no new config key to set
  — do **not** hardcode `dbPlatform` in `mj.config.cjs`, because the file value would override the
  env var and defeat per-environment switching.
- **`mj migrate`** swaps the migrations folder `migrations` → `migrations-pg` automatically when
  `DB_PLATFORM=postgresql`, and dispatches to the PostgreSQL Skyway provider. The `.pg.sql` /
  `.pg-only.sql` suffix is cosmetic — dialect selection is purely by folder.
- The swap applies only to `migrationsLocation` from `mj.config.cjs`, never to an explicit `--dir`.
  So `pnpm run mj:migrate` passes no `--dir`, and `mj.config.cjs` sets
  `migrationsLocation: 'filesystem:./migrations'`. Running `mj migrate --dir ./migrations` by hand
  runs the T‑SQL set on either platform; on PostgreSQL pass `--dir ./migrations-pg` instead.
- `mj.config.cjs` must not set `mjRepoVersion`: with it set and no `--dir`, `mj migrate` fetches MJ
  core's migrations from GitHub instead of reading this repo's.
- The **runtime** (MJAPI) selects `@memberjunction/postgresql-dataprovider` from the same
  `DB_PLATFORM` env var. That provider ships transitively with `@memberjunction/server`, so no extra
  runtime dependency is required.

`pnpm run mj:migrate` passes `--schema __mj_BizAppsCommon` so the app's `${flyway:defaultSchema}`
placeholder resolves to the app schema (and `${mjSchema}` → core `__mj`), exactly as the OpenApp
installer does.

---

## Keeping `migrations-pg/` in sync — the two‑command process

When you add or change a SQL Server migration under `migrations/`, regenerate its PostgreSQL twin:

```bash
pnpm run mj:migrate:convert      # mj migrate convert — converts only NEW/missing migrations
node scripts/pg-finalize.mjs    # deterministic post-conversion fixups (idempotent)
```

1. **`mj migrate convert`** (MemberJunction's existing rule-based SQL converter) does the bulk
   SS→PG translation and writes `migrations-pg/*.pg.sql`. It **skips** any migration that already has
   a `.pg.sql` / `.pg-only.sql` twin, so previously-shipped (and finalized) migrations are never
   rewritten.
2. **`scripts/pg-finalize.mjs`** applies a small set of deterministic, **idempotent** patches for the
   handful of patterns the converter does not fully handle. Re-running it on already-finalized files
   is a no-op. This is the "things we fix after the converter" layer — it is *code*, not hand-editing,
   so the process stays repeatable for every future migration.

If a brand-new migration uses a construct none of the existing rules cover, either add one rule to
`scripts/pg-finalize.mjs` (preferred — it then applies forever) or hand-author a `*.pg-only.sql`
supplement (MemberJunction's sanctioned manual-override mechanism for migrations the converter
cannot produce).

### What `pg-finalize.mjs` fixes (and why)

| # | Patch | Converter gap it compensates for |
|---|-------|----------------------------------|
| 1 | Quote FK-join alias references | Converter quotes the `AS "alias"` definition but leaves references unquoted → PG case-folds them → "missing FROM-clause entry". |
| 2 | Neutralize skipped triggers / unrecognized batches | Converter comments only the `CREATE TRIGGER` line (or marks a batch `UNKNOWN`) but leaves invalid T‑SQL bodies (`@@ROWCOUNT` guards, truncated triggers) live. These are regenerated by `mj codegen` on PG. |
| 3 | Cast boolean INSERT values | Converter emits native `TRUE/FALSE` for bizapps tables it sized, but `0/1` for core `__mj` tables it can't see. (Map in `scripts/pg-core-boolean-columns.json`.) |
| 4 | Cast boolean comparisons | `"boolCol" = 0/1` → `= FALSE/TRUE` (PG has no implicit boolean=integer operator). |
| 5 | Quote core object refs | Unquoted mixed-case `__mj.vwGeneratedCodeCategories` → folds to a non-existent lowercased relation. |
| 6 | Drop-before-create views | `CREATE OR REPLACE VIEW` cannot rename/reorder columns; a regeneration migration reshapes a view → 42P16. We DROP first so the create is fresh (`mj codegen` is the authoritative source for views). |
| 7 | Cast `_Clear` flag args | CodeGen "tolerant" CRUD sprocs take boolean `<field>_Clear` flags; the converter passes integer `:= 1/0`, which won't match the boolean parameter. |
| 8 | Defer bizapps sproc seed blocks | Metadata_Sync seeds type tables by calling `__mj_BizAppsCommon."spCreate*"`, which don't exist until `mj codegen` runs. The same seed data ships in `metadata/` and is loaded by `mj sync push` after codegen. |
| 9 | Normalize bizapps schema unquoted | Converter leaves the schema name unquoted (PG folds to lowercase `__mj_bizappscommon`); `mj codegen` and the runtime also emit the schema unquoted, so we keep it consistently unquoted to avoid "relation does not exist". |

(The numbering above is logical; see `scripts/pg-finalize.mjs` for the exact, commented rule set,
plus two narrow one-offs — the `fnOrganizationParentID_GetRootID` inline table-valued function and
the `Person.DisplayName` `PERSISTED` computed column — which have no analogue in any other migration.)

---

## Schema name casing — lowercase on PostgreSQL (expands on Patch #9)

On PostgreSQL the app schema is **physically lowercase** — `__mj_bizappscommon`, not
`__mj_BizAppsCommon`. The schema name is the only identifier that folds; table, view, column, and
constraint names stay **quoted PascalCase** (`__mj_bizappscommon."OrganizationType"`,
`"ID"`).

```sql
-- ✅ correct                                    -- ❌ wrong (mixed-case physical schema)
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;   CREATE SCHEMA "__mj_BizAppsCommon";
CREATE TABLE __mj_bizappscommon."OrganizationType" ( "ID" UUID NOT NULL, ... );
```

**Why.** PostgreSQL folds *unquoted* identifiers to lowercase, so unquoted
`CREATE SCHEMA __mj_BizAppsCommon` produces a physical schema named `__mj_bizappscommon`. MJ's OpenApp
engine canonicalizes the same way — `SQLDialect.CanonicalSchemaName` lowercases the schema on PG
(identity on SQL Server), and `OpenApp/Engine/install/schema-manager.ts` (schema CREATE) and
`migration-runner.ts` (Skyway `DefaultSchema` / `${flyway:defaultSchema}`) both route through it. So a
mixed-case manifest name is accepted but the physical schema, the installer, and the runtime
`QuoteSchema` (which emits a bare, unquoted schema) all converge on lowercase. Quoting the schema in
the migrations would point at a mixed-case schema that doesn't physically exist — the exact
mixed-case/lowercase **split** the canonicalization exists to prevent.

**The CodeGen symptom this prevents.** If the physical schema (lowercase) and the seeded metadata
`SchemaName` (`__mj.SchemaInfo` / `__mj.Entity.SchemaName`) disagree in case, `mj codegen` treats the
discovered tables as *new* entities, collides with the already-seeded entities, and creates phantom
duplicates suffixed with the schema name:

```
MJ_BizApps_Common: Organization Types____mj_bizappscommon → missing create routine: spCreateOrganizationType____mj_bizappscommon
```

So every `__mj_bizappscommon` reference in `migrations-pg/*.pg.sql` is lowercase — `CREATE SCHEMA` /
`SET search_path`, schema-qualified object refs, `v_target_schema` PL/pgSQL constants, and the
`SchemaName` values seeded into `SchemaInfo` / `Entity` rows — so the physical schema and the metadata
agree. The core `__mj` schema never had this problem because it is already all-lowercase. The SQL
Server migrations (`migrations/`) are unaffected (they use `${flyway:defaultSchema}` and SS is
case-insensitive). A companion MemberJunction-core CodeGen fix makes its new-entity-detection schema
comparison case-insensitive so the split can't recur even if the two ever diverge.

---

## Why three stages on PostgreSQL

MemberJunction's PostgreSQL model is **DDL via migrations → CRUD functions/views/triggers via
`mj codegen` → reference data via `mj sync push`**. The CodeGen-generated stored procedures, base
views, and update triggers embedded in the SQL Server migrations are *regenerated natively* on
PostgreSQL by `mj codegen` (as PL/pgSQL functions and PG triggers), not translated. That is why the
finalize step neutralizes those sections rather than attempting a faithful T‑SQL→PL/pgSQL port, and
why the type-table seed data is applied by `mj sync push` after codegen has created the CRUD
functions.

`advancedGeneration` is left at its MemberJunction default in `mj.config.cjs`. It is an optional AI
enrichment (e.g. form-layout generation) that does **not** affect schema, CRUD, or sync. On a keyless
environment its AI calls fail **non-fatally** — CodeGen logs `No valid API credentials` warnings and
completes successfully (verified on 5.40.2) — so the app still installs without AI-provider
credentials. Configure AI model credentials to enable the enrichment and silence those warnings.

---

## Testing the object model

`scripts/pg-objectmodel-test.mjs` (`npm run test:objectmodel:pg`) is a comprehensive functional
test of the BizApps Common object model on PostgreSQL — it exercises the write path (the
CodeGen-generated CRUD functions), the read path (FK-join base views), the polymorphic links
(Person/Organization), directional relationships, and the distinctive model features
(`Person.DisplayName` STORED generated column, the Organization root-parent recursive TVF, and the
`UQ_Person_LinkedUserID` 1:1 constraint), with full CRUD round-trips. It is self-cleaning (deletes
its own test rows) and exits non-zero on any failure. Requires a PG instance with the app installed
(migrate → codegen → sync). Currently 17/17 passing.

## Version note — the MJ floor

BizApps Common declares `@memberjunction/*` at **`^6.2.1`**, the MJ 6.2 LTS line (`mj-app.json`
`mjVersionRange` is `>=6.2.1 <7.0.0`). PostgreSQL needs MJ 5.39.0 or later, which the floor covers:

- **App-schema `mj sync push` works.** Seeding the reference tables (AddressTypes, etc.) calls the
  app-schema `spCreate*` functions. In MJ ≤ 5.37.0 the PostgreSQL data provider hardcoded the **core**
  `__mj` schema for every CRUD-function call, so an app-schema seed resolved to a non-existent
  `__mj.spCreateAddressType` and silently seeded nothing. That was fixed in 5.39.0+
  (`PostgreSQLDataProvider` now qualifies the call with the entity's own schema). The full
  `migrate → codegen → sync push → object-model` flow was verified end-to-end on 5.40.2, when that
  was the floor.
- **The folder swap.** On 6.1.6, `getSkywayConfig` in `@memberjunction/cli` resolves
  `./migrations-pg` when `DB_PLATFORM=postgresql` and `./migrations` otherwise, with no `--dir`.

## Known limitations

- **`mj app install` (the OpenApp installer) is platform-aware from MJ 6.1.6.** On PostgreSQL,
  `@memberjunction/open-app-engine` downloads `<migrations.directory>-pg` (`migrations-pg`) from the
  release, falling back to `migrations` only when that folder is empty, runs it with Skyway's
  PostgreSQL provider, and uses `<teardownDirectory>-pg` on remove. Checked on 6.1.6 against
  PostgreSQL 17 with a fresh MJ core: `DownloadMigrations` fetched v5.55.0's 20 `migrations-pg`
  files, and `RunAppMigrations` with `Platform: 'postgresql'` applied them through the PostgreSQL
  provider. It stopped where `mj migrate` stops, at `V202610151046__v5.54.x__Address_DisplayName.pg.sql`
  (`column "DisplayName" does not exist`). That failure is in this repo's PostgreSQL migrations, not
  the installer: the file creates `IX_Address_DisplayName` before it adds the column, and a fresh
  PostgreSQL install from either path stops there until that is fixed.
- **A *fresh* MemberJunction-core install on PostgreSQL is a separate, MJ-core concern.** BizApps Common
  installs *into* an existing MJ instance and runs only its own `migrations-pg`, which are
  platform-independent of the core baselines. The MJ-core PostgreSQL baseline regeneration (so a brand-new
  PG core CodeGens cleanly on current releases) is tracked upstream and is orthogonal to installing BizApps
  Common onto a working PG core.

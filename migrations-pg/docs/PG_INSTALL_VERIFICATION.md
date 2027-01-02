# Verifying BizApps Common on PostgreSQL (one-shot install, no CodeGen)

This runbook simulates what `mj app install` does to a PostgreSQL database and
verifies that the app is **fully functional without ever running `mj codegen`**.

Why simulate instead of running the real command? `mj app install` downloads
the app's migrations from the **latest GitHub release**. To test unreleased
changes to `migrations-pg/`, you run the same four database steps the installer
performs — mapped 1:1 from `@memberjunction/open-app-engine`'s
`install-orchestrator` — but point the migration step at your local branch.
Once a release ships, step 3 collapses back to the real `mj app install`.

Background: on SQL Server, CodeGen's DDL (CRUD sprocs, views, triggers, grants)
is appended into the migrations at authoring time, so an install is complete on
its own. The PG conversion pipeline cannot translate T-SQL procedures
(`-- SKIPPED: procedure (auto-conversion not supported)`), so historically a PG
install was incomplete until a consumer ran `mj codegen`. The `migrations-pg/`
files in this repo now carry CodeGen's native plpgsql directly (extracted
verbatim from a post-codegen v5.44 database — CodeGen's fixed point), which is
what makes the one-shot install work and makes a subsequent codegen run a no-op.

## 0. Fresh PostgreSQL (throwaway container)

```bash
docker run -d --name bac-pg-test -e POSTGRES_PASSWORD='<admin-pw>' \
  -e POSTGRES_DB=BAC_Test -p 5434:5432 postgres:16
# Once PostgreSQL accepts connections, provision the owner and group roles.
docker exec -i bac-pg-test psql -U postgres -d BAC_Test -v ON_ERROR_STOP=1 <<'SQL'
CREATE ROLE mj_admin LOGIN NOSUPERUSER PASSWORD '<pw>';
ALTER DATABASE "BAC_Test" OWNER TO mj_admin;
CREATE ROLE "cdp_UI"; CREATE ROLE "cdp_Developer"; CREATE ROLE "cdp_Integration";
CREATE ROLE "cdp_CodeGen"; CREATE ROLE mj_rls_bypass NOLOGIN BYPASSRLS;
GRANT mj_rls_bypass, "cdp_CodeGen" TO mj_admin;
SQL
```

## 1. Point the MJ CLI at it

Shell exports take precedence over `.env`, so nothing in the repo needs editing:

```bash
export DB_PLATFORM=postgresql DB_HOST=localhost DB_PORT=5434 \
  DB_DATABASE=BAC_Test DB_USERNAME=mj_admin DB_PASSWORD='<pw>' \
  CODEGEN_DB_USERNAME=mj_admin CODEGEN_DB_PASSWORD='<pw>' DB_ENCRYPT=false
```

`CODEGEN_DB_*` is required even for migrate — the CLI opens its admin
connection with those credentials.

## 2. Platform install (the consumer's `mj migrate`)

```bash
pnpm exec mj migrate --tag v6.3.0-edge.8
```

Do **not** run plain `npx mj migrate` — without `--tag` it uses this repo's
local migrations directory (the app's own), not MJ core's.

## 3. Simulate `mj app install` — four steps, the installer's exact order

```bash
# [Schema] HandleSchemaCreation
psql -h localhost -p 5434 -U mj_admin -d BAC_Test \
  -c 'CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;'

# [Schema] PersistCanonicalSchemaName — expect "UPDATE 0". The installer fires
# this BEFORE migrations, so it always misses on a fresh install. That is why
# the metadata-sync migration sets CanonicalSchemaName itself.
psql -h localhost -p 5434 -U mj_admin -d BAC_Test -c \
  "UPDATE __mj.\"SchemaInfo\" SET \"CanonicalSchemaName\"='__mj_BizAppsCommon'
   WHERE LOWER(\"SchemaName\")=LOWER('__mj_bizappscommon');"

# [Migration] HandleMigrations — the app's PG migrations from YOUR branch
pnpm run mj:migrate:pg
PGPASSWORD="$DB_PASSWORD" psql -h localhost -p 5434 -U mj_admin -d BAC_Test \
  -v ON_ERROR_STOP=1 -f scripts/verify-pg-install.sql -f scripts/verify-pg-withdrawal.sql

# [Record] RecordInstallationAtomically + finalize Status=Active
psql -h localhost -p 5434 -U mj_admin -d BAC_Test -c \
  "INSERT INTO __mj.\"OpenApp\" (\"ID\",\"Name\",\"DisplayName\",\"Version\",\"Publisher\",
    \"RepositoryURL\",\"MJVersionRange\",\"ManifestJSON\",\"SchemaName\",\"InstalledByUserID\",\"Status\")
   SELECT gen_random_uuid(),'mj-bizapps-common','BizApps Common','<version>','MemberJunction',
    'https://github.com/MemberJunction/bizapps-common','>=6.3.0-edge.8 <6.4.0','{}',
    '__mj_BizAppsCommon',(SELECT \"ID\" FROM __mj.\"User\" LIMIT 1),'Active';"
```

**Do not run codegen.** That is the point of the test.

Post-release, this whole step is one command:

```bash
npx mj app install https://github.com/MemberJunction/bizapps-common \
  --dangerously-ignore-dbl-underscore-schema-rule
```

(The flag is required because the app's schema starts with `__mj_`. The
installer's final "add packages to host project" step only succeeds inside a
real MJ host project — the database-side steps complete regardless.)

## 4. Verify everything is there

```sql
-- expected values in comments
SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
 WHERE n.nspname = '__mj_bizappscommon' AND p.proname LIKE 'sp%';        -- 30

SELECT count(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid
 JOIN pg_namespace n ON n.oid = c.relnamespace
 WHERE NOT t.tgisinternal AND n.nspname = '__mj_bizappscommon';          -- 10

SELECT "CanonicalSchemaName" FROM __mj."SchemaInfo"
 WHERE "SchemaName" = '__mj_bizappscommon';                              -- __mj_BizAppsCommon

SELECT count(*) FROM __mj."vwEntities"
 WHERE "SchemaName" = '__mj_bizappscommon'
   AND "ClassName" LIKE 'mjBizAppsCommon%';                              -- 10 (and 0 lowercase)

SELECT (SELECT count(*) FROM __mj_bizappscommon."AddressType"),          -- 6
       (SELECT count(*) FROM __mj_bizappscommon."ContactType"),          -- 8
       (SELECT count(*) FROM __mj_bizappscommon."OrganizationType"),     -- 8
       (SELECT count(*) FROM __mj_bizappscommon."RelationshipType");     -- 14
```

Then the two live proofs:

```bash
# Functional suite — edit the pool config at the top of the script to your
# host/port/database/credentials first
node scripts/pg-objectmodel-test.mjs      # expect: RESULT: 17 passed, 0 failed

# MJAPI against it (same shell, exports still set)
npm run start:api                         # expect: DB PostgreSQL · 383 entities · Ready :4101
```

## 5. Optional: prove codegen is a no-op

Run `npx mj codegen`, then re-run every query in step 4 — identical numbers.
A stronger check snapshots every function/view/trigger definition hash plus all
`__mj` metadata rows before and after: the diff is empty.

CodeGen will rewrite this repo's generated TypeScript with PG-flavored doc
comments (`gen_random_uuid()` vs `newsequentialid()`, etc.) — restore them
afterward; they are not part of the test:

```bash
git checkout -- 'packages/Entities/src/generated' 'packages/Server/src/generated' \
  'packages/Angular/src/lib/generated' apps/MJAPI/schema.graphql
rm -rf temp_sql_scripts
```

## Things that look wrong but aren't

- **First codegen on a virgin MJ core reconciles ~4 CORE metadata rows**
  (`__mj` schema: the `CanonicalSchemaName` EntityField registrations on
  MJ: Schema Info / MJ: Entities, plus two `AllowsNull` flags on AI entities).
  That is MJ core's own migrations not shipping their codegen metadata — the
  same platform gap this repo fixed for its app schema — and it is outside
  BAC's control. The BAC acceptance criterion is that **no `__mj_bizappscommon`
  object and no app-entity metadata row changes**; that diff is empty.

- **Flyway history schema casing**: `mj migrate --schema __mj_BizAppsCommon`
  creates the history table in a quoted `"__mj_BizAppsCommon"` schema, while
  the real installer uses the lowercase physical schema. The metadata refresh
  registers both schemas and recreates an unprefixed second row. Use the
  lowercase physical name for new installs. If the quoted schema already holds
  your migration history, keep using it until the history is moved by a DBA.
  Switching to a fresh history table can replay already-applied migrations.
- **15 EntityField rows typed `TEXT`/`UUID`**: these are virtual view columns
  (FK display names like `Person`, `Organization`, plus `RootParentID`). On PG
  CodeGen types them from the view's column types — this is CodeGen's own
  fixed-point output, not leftover conversion damage.
- **Single canonical SchemaInfo row** (`__mj_bizappscommon` with
  `CanonicalSchemaName = '__mj_BizAppsCommon'`): `V202612220101` removes the
  legacy mixed-case duplicate row (`870e2e72-...`) left by `V202607092207` so
  fresh installs and upgrades with lowercase history retain one row. On older
  hosts with duplicate prefixes, MJ's refresh warns and leaves the index
  unchanged. Run core migrations again after the cleanup to rebuild the index
  with `NULLS NOT DISTINCT`.

## Maintenance contract

The plpgsql in `migrations-pg/` is CodeGen's own emission, frozen at v5.44.
When a future schema change regenerates any CRUD function, view, or trigger,
the new definition must be captured into the corresponding PG migration (the
manual PG analog of what `appendOutputCode` does automatically for T-SQL).
The no-op check in step 5 is the regression test for this: if codegen changes
anything after a fresh install, a migration is missing codegen output.

## Known Issue: Upgrading Existing PostgreSQL Hosts (`v5.31.0`–`v5.71.0` → `v5.72.0+`)

Prior to `v5.72.0`, `migrations-pg/` was missing 31 historical PostgreSQL counterparts spanning `V202608132239` through `V202610091200` (v5.34.x–v5.52.x). Any existing PostgreSQL host that installed `v5.53.0` (which applied 12 migrations through `202610141644`) or attempted `v5.54.0`–`v5.71.0` (which stopped at `V202610151046` with history recorded up to `202610141644`) will see Skyway refuse the 31 back-dated files by default:

```text
FAILED — 0 migration(s) applied
Detected resolved migration not applied to database: 202608132239, 202608132240, ...
To allow out-of-order migrations, set outOfOrder to true.
```

Fresh PostgreSQL installs are unaffected (the full chain applies in strictly ascending order with `outOfOrder: false`).

### One-Time Upgrade Procedure for Existing PostgreSQL Hosts

Do **not** commit `outOfOrder: true` to `mj.config.cjs` (forbidden by repo guards). Instead, perform a single one-time out-of-order catch-up run against the host database using Skyway / `mj migrate` with `outOfOrder` enabled for that invocation only:

1. **Take a database backup** before upgrading.
2. **Run a one-time out-of-order migration** targeting `__mj_bizappscommon` (passing `--out-of-order` or temporary `FLYWAY_OUT_OF_ORDER=true` / `outOfOrder: true` via CLI/env override, **not** persisted in `mj.config.cjs`):
   ```bash
   # One-time catch-up run for hosts with history up to 202610141644
   SKYWAY_OUT_OF_ORDER=true npx mj migrate --schema __mj_bizappscommon --dir ./migrations-pg
   ```
   *(If your host's CLI version does not expose `SKYWAY_OUT_OF_ORDER`, pass `outOfOrder: true` to `new Skyway({ ..., outOfOrder: true }).migrate()` in a one-off upgrade script targeting `migrations-pg/` with `flyway:defaultSchema=__mj_bizappscommon` and `mjSchema=__mj`.)*
3. **Verify 100% catalog parity** after the one-time run (expect `30 / 30 / 30 / 30 / 30` on `lts/6.2`):
   ```sql
   SELECT
     count(*) AS total_entities,
     count(*) FILTER (WHERE has_v) AS views_ok,
     count(*) FILTER (WHERE has_c) AS create_ok,
     count(*) FILTER (WHERE has_u) AS update_ok,
     count(*) FILTER (WHERE has_d) AS delete_ok
   FROM (
     SELECT
       EXISTS (SELECT 1 FROM pg_views v WHERE lower(v.schemaname) = lower(e."SchemaName") AND v.viewname = e."BaseView") AS has_v,
       EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE lower(n.nspname) = lower(e."SchemaName") AND p.proname = COALESCE(NULLIF(e."spCreate",''), 'spCreate' || e."BaseTable")) AS has_c,
       EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE lower(n.nspname) = lower(e."SchemaName") AND p.proname = COALESCE(NULLIF(e."spUpdate",''), 'spUpdate' || e."BaseTable")) AS has_u,
       EXISTS (SELECT 1 FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE lower(n.nspname) = lower(e."SchemaName") AND p.proname = COALESCE(NULLIF(e."spDelete",''), 'spDelete' || e."BaseTable")) AS has_d
     FROM __mj."Entity" e
     WHERE lower(e."SchemaName") = '__mj_bizappscommon'
   ) s;
   ```
4. **Resume normal upgrades** with `outOfOrder: false` (default) for all subsequent releases — once the 31 historical versions are recorded in `flyway_schema_history`, all future migrations are strictly monotonic.

## Cleanup

```bash
docker rm -f bac-pg-test
```

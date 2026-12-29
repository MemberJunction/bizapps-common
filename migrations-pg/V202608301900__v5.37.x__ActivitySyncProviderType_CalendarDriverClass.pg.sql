-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608301900__v5.37.x__ActivitySyncProviderType_CalendarDriverClass.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

ALTER TABLE __mj_bizappscommon."ActivitySyncProviderType"
ADD COLUMN "CalendarDriverClass" VARCHAR(200) NULL /* Companion calendar surface is data on ActivitySyncProviderType, not a literal on */ /* the deprecated ActivitySyncConnection.Provider column (dropped as a CHECK in */ /* V202608291500). A connection created the documented way — type FK set, Provider */ /* NULL — must still get a calendar pass. The engine resolves CalendarDriverClass */ /* through ClassFactory; it does not `new` the Graph calendar provider. */ /* Hand-authored DDL only below. The Microsoft365 CalendarDriverClass value lives in */ /* metadata/activity-sync-provider-types/ (devs: mj sync push; release: Metadata_Sync). */ /* CodeGen output is appended after the banner; do not hand-edit below that line. */;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5868a298-8684-456b-ad63-5fec4af750d4' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'CalendarDriverClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5868a298-8684-456b-ad63-5fec4af750d4', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75') /* Sequence evaluated at APPLY time, never a literal. A literal (this was `18`) collides on */ /* UQ_EntityField_EntityID_Sequence during a fresh install: on a database built from */ /* migrations only, V202608291500's fields are still at their CodeGen placeholders */ /* (100001..100019) because the renumber has not run yet, so the proc below renumbers them */ /* onto 1..18 and lands on top of this row. See */ /* .github/scripts/check-migration-entityfield-sequence.sh, which forbids exactly this. */, 'CalendarDriverClass', 'Calendar Driver Class', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- ===================== CodeGen (native PG, baked) =====================

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_provider_type_default_encryption"
    ON "__mj_bizappscommon"."ActivitySyncProviderType" ("DefaultEncryptionKeyID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_provider_type_default_storage_pr"
    ON "__mj_bizappscommon"."ActivitySyncProviderType" ("DefaultStorageProviderID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: vwActivitySyncProviderTypes
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Provider Types
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncProviderType
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncProviderTypes"
AS
SELECT
    a.*,
    MJEncryptionKey_DefaultEncryptionKeyID."Name" AS "DefaultEncryptionKey",
    MJFileStorageProvider_DefaultStorageProviderID."Name" AS "DefaultStorageProvider"
FROM
    "__mj_bizappscommon"."ActivitySyncProviderType" AS a
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_DefaultEncryptionKeyID
  ON
    "a"."DefaultEncryptionKeyID" = MJEncryptionKey_DefaultEncryptionKeyID."ID"
LEFT OUTER JOIN
    "__mj"."FileStorageProvider" AS MJFileStorageProvider_DefaultStorageProviderID
  ON
    "a"."DefaultStorageProviderID" = MJFileStorageProvider_DefaultStorageProviderID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncProviderTypes'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncProviderTypes'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncProviderTypes" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spCreateActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType"(
    p_id UUID DEFAULT NULL,
    p_code varchar(60) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_supportedkinds_clear boolean DEFAULT false,
    p_supportedkinds TEXT DEFAULT NULL,
    p_defaultqualificationpolicy varchar(20) DEFAULT NULL,
    p_defaultskippedcontentpolicy varchar(20) DEFAULT NULL,
    p_defaultencryptionkeyid_clear boolean DEFAULT false,
    p_defaultencryptionkeyid UUID DEFAULT NULL,
    p_defaultstorageproviderid_clear boolean DEFAULT false,
    p_defaultstorageproviderid UUID DEFAULT NULL,
    p_defaultmaxattachmentbytes_clear boolean DEFAULT false,
    p_defaultmaxattachmentbytes bigint DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL,
    p_calendardriverclass_clear boolean DEFAULT false,
    p_calendardriverclass varchar(200) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncProviderTypes" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncProviderType"
        (
            "ID",
            "Code",
                "Name",
                "Description",
                "DriverClass",
                "IconClass",
                "SupportedKinds",
                "DefaultQualificationPolicy",
                "DefaultSkippedContentPolicy",
                "DefaultEncryptionKeyID",
                "DefaultStorageProviderID",
                "DefaultMaxAttachmentBytes",
                "Sequence",
                "IsSystem",
                "IsActive",
                "CalendarDriverClass"
        )
    VALUES
        (
            v_new_id,
            p_code,
                p_name,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, NULL) END,
                CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, NULL) END,
                CASE WHEN p_supportedkinds_clear = true THEN NULL ELSE COALESCE(p_supportedkinds, NULL) END,
                COALESCE(p_defaultqualificationpolicy, 'Exclude'),
                COALESCE(p_defaultskippedcontentpolicy, 'None'),
                CASE WHEN p_defaultencryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_defaultencryptionkeyid, NULL) END,
                CASE WHEN p_defaultstorageproviderid_clear = true THEN NULL ELSE COALESCE(p_defaultstorageproviderid, NULL) END,
                CASE WHEN p_defaultmaxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_defaultmaxattachmentbytes, NULL) END,
                COALESCE(p_sequence, 0),
                COALESCE(p_issystem, FALSE),
                COALESCE(p_isactive, TRUE),
                CASE WHEN p_calendardriverclass_clear = true THEN NULL ELSE COALESCE(p_calendardriverclass, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncProviderTypes"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spUpdateActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType"(
    p_id UUID,
    p_code varchar(60) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_supportedkinds_clear boolean DEFAULT false,
    p_supportedkinds TEXT DEFAULT NULL,
    p_defaultqualificationpolicy varchar(20) DEFAULT NULL,
    p_defaultskippedcontentpolicy varchar(20) DEFAULT NULL,
    p_defaultencryptionkeyid_clear boolean DEFAULT false,
    p_defaultencryptionkeyid UUID DEFAULT NULL,
    p_defaultstorageproviderid_clear boolean DEFAULT false,
    p_defaultstorageproviderid UUID DEFAULT NULL,
    p_defaultmaxattachmentbytes_clear boolean DEFAULT false,
    p_defaultmaxattachmentbytes bigint DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL,
    p_calendardriverclass_clear boolean DEFAULT false,
    p_calendardriverclass varchar(200) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncProviderTypes" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncProviderType"
    SET
        "Code" = COALESCE(p_code, "Code"),
        "Name" = COALESCE(p_name, "Name"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "DriverClass" = CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, "DriverClass") END,
        "IconClass" = CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, "IconClass") END,
        "SupportedKinds" = CASE WHEN p_supportedkinds_clear = true THEN NULL ELSE COALESCE(p_supportedkinds, "SupportedKinds") END,
        "DefaultQualificationPolicy" = COALESCE(p_defaultqualificationpolicy, "DefaultQualificationPolicy"),
        "DefaultSkippedContentPolicy" = COALESCE(p_defaultskippedcontentpolicy, "DefaultSkippedContentPolicy"),
        "DefaultEncryptionKeyID" = CASE WHEN p_defaultencryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_defaultencryptionkeyid, "DefaultEncryptionKeyID") END,
        "DefaultStorageProviderID" = CASE WHEN p_defaultstorageproviderid_clear = true THEN NULL ELSE COALESCE(p_defaultstorageproviderid, "DefaultStorageProviderID") END,
        "DefaultMaxAttachmentBytes" = CASE WHEN p_defaultmaxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_defaultmaxattachmentbytes, "DefaultMaxAttachmentBytes") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "IsSystem" = COALESCE(p_issystem, "IsSystem"),
        "IsActive" = COALESCE(p_isactive, "IsActive"),
        "CalendarDriverClass" = CASE WHEN p_calendardriverclass_clear = true THEN NULL ELSE COALESCE(p_calendardriverclass, "CalendarDriverClass") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncProviderTypes"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncProviderType table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_provider_type"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_provider_type" ON "__mj_bizappscommon"."ActivitySyncProviderType";

CREATE TRIGGER "trg_update_activity_sync_provider_type"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncProviderType"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_provider_type"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spDeleteActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncProviderType"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_run_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRunID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_rule_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRuleID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_exclusi"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncExclusionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivityID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_encryption_key_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("EncryptionKeyID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: vwActivitySyncRunDetails
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Run Details
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRunDetail
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRunDetails"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."Name" AS "ActivitySyncRule",
    MJEncryptionKey_EncryptionKeyID."Name" AS "EncryptionKey"
FROM
    "__mj_bizappscommon"."ActivitySyncRunDetail" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncRule" AS mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID
  ON
    "a"."ActivitySyncRuleID" = mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."ID"
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_EncryptionKeyID
  ON
    "a"."EncryptionKeyID" = MJEncryptionKey_EncryptionKeyID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRunDetails'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRunDetails'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRunDetails" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spCreateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail"(
    p_id UUID DEFAULT NULL,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRunDetails" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRunDetail"
        (
            "ID",
            "ActivitySyncRunID",
                "ExternalID",
                "ExternalThreadID",
                "OccurredAt",
                "Decision",
                "DecidedByStage",
                "ActivitySyncRuleID",
                "ActivitySyncExclusionID",
                "Reason",
                "Confidence",
                "AIPromptRunID",
                "ActivityID",
                "CapturedContent",
                "EncryptionKeyID"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncrunid,
                p_externalid,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, NULL) END,
                p_decision,
                CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, NULL) END,
                CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, NULL) END,
                CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, NULL) END,
                CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, NULL) END,
                CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, NULL) END,
                CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, NULL) END,
                CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, NULL) END,
                CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, NULL) END,
                CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRunDetails"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spUpdateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail"(
    p_id UUID,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRunDetails" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRunDetail"
    SET
        "ActivitySyncRunID" = COALESCE(p_activitysyncrunid, "ActivitySyncRunID"),
        "ExternalID" = COALESCE(p_externalid, "ExternalID"),
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "OccurredAt" = CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, "OccurredAt") END,
        "Decision" = COALESCE(p_decision, "Decision"),
        "DecidedByStage" = CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, "DecidedByStage") END,
        "ActivitySyncRuleID" = CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, "ActivitySyncRuleID") END,
        "ActivitySyncExclusionID" = CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, "ActivitySyncExclusionID") END,
        "Reason" = CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, "Reason") END,
        "Confidence" = CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, "Confidence") END,
        "AIPromptRunID" = CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, "AIPromptRunID") END,
        "ActivityID" = CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, "ActivityID") END,
        "CapturedContent" = CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, "CapturedContent") END,
        "EncryptionKeyID" = CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, "EncryptionKeyID") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRunDetails"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRunDetail table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_run_detail" ON "__mj_bizappscommon"."ActivitySyncRunDetail";

CREATE TRIGGER "trg_update_activity_sync_run_detail"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRunDetail"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spDeleteActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRunDetail"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail" TO "cdp_Integration";

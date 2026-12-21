-- ============================================================================
-- MemberJunction PostgreSQL Migration
-- Converted from SQL Server using TypeScript conversion pipeline
-- ============================================================================

-- Extensions
-- None required: UUID defaults use the built-in gen_random_uuid() (PostgreSQL 13+).

-- Schema
--
-- The schema name is emitted UNQUOTED, so PostgreSQL folds it to lowercase. That is deliberate and
-- self-consistent: everything downstream in a converted migration refers to it unquoted too, so
-- both definition and lookup land on the same folded name.
--
-- DOWNSTREAM NOTE for the build engineer: a PostgreSQL database that was populated by an EARLIER
-- converter — one that emitted a quoted, case-preserved name — already holds that mixed-case
-- schema: for a target named MySchema_Name, the quoted "MySchema_Name". Re-converting against
-- that database creates a SECOND, empty schema myschema_name rather than reusing the existing
-- one, because IF NOT EXISTS compares the folded name and finds no match. The repo's own committed
-- migrations-pg files are unaffected (the only quoted CREATE SCHEMAs there are the four pg_dump
-- baselines, which this path does not produce), so this is an open-app / downstream concern, not
-- one for this repo's Flyway history.
CREATE SCHEMA IF NOT EXISTS __mj_BizAppsCommon;
SET search_path TO __mj_BizAppsCommon, public;

-- Ensure backslashes in string literals are treated literally (not as escape sequences)
SET standard_conforming_strings = on;

-- NOTE: Earlier converter versions made INTEGER to BOOLEAN cast implicit by
-- modifying the system catalog so SS-style INSERT INTO bool_col VALUES (1)
-- would work. That modification required pg_catalog write privileges, which
-- managed PG (RDS, Aurora, Cloud SQL, Azure) does not grant. As of v5.30 all
-- bulk INSERTs are emitted with native TRUE/FALSE values directly, so the
-- cast modification is no longer needed. Removed to support managed-PG
-- installs out of the box.


-- ===================== DDL: Tables, PKs, Indexes =====================

-- =============================================================================
-- Migration: V202612171210__v7.1.x__ActivitySync_OverlapLock_And_IsAutoReply.sql
-- Description: Add per-connection overlap lock/lease columns on
--              ActivitySyncConnection (mirroring MJ ScheduledJob's lock shape)
--              and Activity.IsAutoReply (schema column only; detector waits on
--              real-mailbox header verification).
-- =============================================================================

ALTER TABLE __mj_BizAppsCommon."ActivitySyncConnection"
 ADD COLUMN IF NOT EXISTS "LockedAt" TIMESTAMPTZ NULL,
 ADD COLUMN IF NOT EXISTS "LockToken" UUID NULL,
 ADD COLUMN IF NOT EXISTS "LockedByInstance" VARCHAR(255) NULL,
 ADD COLUMN IF NOT EXISTS "LockExpiresAt" TIMESTAMPTZ NULL;

ALTER TABLE __mj_BizAppsCommon."Activity"
 ADD COLUMN IF NOT EXISTS "IsAutoReply" BOOLEAN NOT NULL DEFAULT FALSE;

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_ActivityTypeID" ON __mj_BizAppsCommon."Activity" ("ActivityTypeID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_ParentActivityID" ON __mj_BizAppsCommon."Activity" ("ParentActivityID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_LoggedByUserID" ON __mj_BizAppsCommon."Activity" ("LoggedByUserID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_AddressID" ON __mj_BizAppsCommon."Activity" ("AddressID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_ActivitySyncConnectionID" ON __mj_BizAppsCommon."Activity" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Activity_ArtifactID" ON __mj_BizAppsCommon."Activity" ("ArtifactID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_ActivitySyncConnection_OwnerUserID" ON __mj_BizAppsCommon."ActivitySyncConnection" ("OwnerUserID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_ActivitySyncConnection_ActivitySyncPr_ffd7734c" ON __mj_BizAppsCommon."ActivitySyncConnection" ("ActivitySyncProviderTypeID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_ActivitySyncConnection_EncryptionKeyID" ON __mj_BizAppsCommon."ActivitySyncConnection" ("EncryptionKeyID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_ActivitySyncConnection_StorageProviderID" ON __mj_BizAppsCommon."ActivitySyncConnection" ("StorageProviderID");


-- ===================== Helper Functions (fn*) =====================

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'fnActivityParentActivityID_GetHierarchyMeta'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."fnActivityParentActivityID_GetHierarchyMeta"(
    p_RecordID UUID,
    p_ParentID UUID
)
RETURNS TABLE("RootID" UUID, "Depth" INTEGER, "Path" TEXT, "IsLeaf" BOOLEAN, "ChildCount" INTEGER) AS $$
WITH RECURSIVE CTE_Ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS "Depth",
            CAST('/' || CAST("ID" AS VARCHAR(36)) || '/' AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity"
        WHERE
            "ID" = p_RecordID

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c."Depth" + 1 AS "Depth",
            CAST('/' || CAST(p."ID" AS VARCHAR(36)) || c."Path" AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity" p
        INNER JOIN
            CTE_Ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c."Depth" < 100
    )
    SELECT         a."ID" AS "RootID",
        a."Depth" AS "Depth",
        a."Path" AS "Path",
        CAST(CASE WHEN ch."ChildCount" > 0 THEN 0 ELSE 1 END AS BOOLEAN) AS "IsLeaf",
        ch."ChildCount" AS "ChildCount"
    FROM
        CTE_Ancestors a
    LEFT JOIN LATERAL (
        SELECT COUNT(1) AS "ChildCount"
        FROM __mj_BizAppsCommon."Activity"
        WHERE "ParentActivityID" = p_RecordID
    ) ch
    ON TRUE
    WHERE
        a."ParentActivityID" IS NULL OR p_ParentID IS NULL
    ORDER BY
        a."Depth" DESC

LIMIT 1
$$ LANGUAGE sql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'fnActivityParentActivityID_GetDescendants'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."fnActivityParentActivityID_GetDescendants"(
    p_RootID UUID,
    p_MaxDepth INTEGER = NULL
)
RETURNS TABLE("ID" UUID, "Depth" INTEGER, "Path" TEXT, "IsLeaf" BOOLEAN, "ChildCount" INTEGER) AS $$
WITH RECURSIVE CTE_Descendants AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS "RelativeDepth",
            CAST('/' || CAST("ID" AS VARCHAR(36)) || '/' AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity"
        WHERE
            "ID" = p_RootID

        UNION ALL

        SELECT
            c."ID",
            c."ParentActivityID",
            p."RelativeDepth" + 1 AS "RelativeDepth",
            CAST(p."Path" || CAST(c."ID" AS VARCHAR(36)) || '/' AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity" c
        INNER JOIN
            CTE_Descendants p ON c."ParentActivityID" = p."ID"
        WHERE
            (p_MaxDepth IS NULL OR p."RelativeDepth" < p_MaxDepth)
            AND p."RelativeDepth" < 100
    )
    SELECT
        d."ID" AS "ID",
        d."RelativeDepth" AS "Depth",
        d."Path",
        CAST(CASE WHEN EXISTS (SELECT 1 FROM __mj_BizAppsCommon."Activity" WHERE "ParentActivityID" = d."ID") THEN 0 ELSE 1 END AS BOOLEAN) AS "IsLeaf",
        (SELECT COUNT(1) FROM __mj_BizAppsCommon."Activity" WHERE "ParentActivityID" = d."ID") AS "ChildCount"
    FROM
        CTE_Descendants d
$$ LANGUAGE sql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'fnActivityParentActivityID_GetAncestors'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."fnActivityParentActivityID_GetAncestors"(
    p_RecordID UUID
)
RETURNS TABLE("ID" UUID, "LevelUp" INTEGER, "Path" TEXT) AS $$
WITH RECURSIVE CTE_Ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS "LevelUp",
            CAST('/' || CAST("ID" AS VARCHAR(36)) || '/' AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity"
        WHERE
            "ID" = p_RecordID

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c."LevelUp" + 1 AS "LevelUp",
            CAST('/' || CAST(p."ID" AS VARCHAR(36)) || c."Path" AS TEXT) AS "Path"
        FROM
            __mj_BizAppsCommon."Activity" p
        INNER JOIN
            CTE_Ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c."LevelUp" < 100
    )
    SELECT
        a."ID" AS "ID",
        a."LevelUp",
        a."Path"
    FROM
        CTE_Ancestors a
$$ LANGUAGE sql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'fnActivityParentActivityID_GetRootID'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."fnActivityParentActivityID_GetRootID"(
    p_RecordID UUID,
    p_ParentID UUID
)
RETURNS TABLE("RootID" UUID) AS $$
WITH RECURSIVE CTE_RootParent AS (
        SELECT
            "ID",
            "ParentActivityID",
            "ID" AS "RootParentID",
            0 AS "Depth"
        FROM
            __mj_BizAppsCommon."Activity"
        WHERE
            "ID" = COALESCE(p_ParentID, p_RecordID)

        UNION ALL

        SELECT
            c."ID",
            c."ParentActivityID",
            c."ID" AS "RootParentID",
            p."Depth" + 1 AS "Depth"
        FROM
            __mj_BizAppsCommon."Activity" c
        INNER JOIN
            CTE_RootParent p ON c."ID" = p."ParentActivityID"
        WHERE
            p."Depth" < 100
    )
    SELECT         "RootParentID" AS RootID
    FROM
        CTE_RootParent
    WHERE
        "ParentActivityID" IS NULL
    ORDER BY
        "RootParentID"

LIMIT 1
$$ LANGUAGE sql;


-- ===================== Views =====================

DO $do$
DECLARE
  v_target_schema CONSTANT TEXT := '__mj_bizappscommon';
  v_target_name CONSTANT TEXT := 'vwActivities';
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW __mj_BizAppsCommon."vwActivities"
AS SELECT
    a.*,
    "mjBizAppsCommonActivityType_ActivityTypeID"."Name" AS "ActivityType",
    "mjBizAppsCommonActivity_ParentActivityID"."Title" AS "ParentActivity",
    "MJUser_LoggedByUserID"."Name" AS "LoggedByUser",
    "mjBizAppsCommonAddress_AddressID"."DisplayName" AS "Address",
    "mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID"."Name" AS "ActivitySyncConnection",
    "MJArtifact_ArtifactID"."Name" AS "Artifact",
    "hier_ParentActivityID"."RootID" AS "RootParentActivityID",
    "hier_ParentActivityID"."Depth" AS "ParentActivityIDDepth",
    "hier_ParentActivityID"."Path" AS "ParentActivityIDPath",
    "hier_ParentActivityID"."IsLeaf" AS "ParentActivityIDIsLeaf",
    "hier_ParentActivityID"."ChildCount" AS "ParentActivityIDChildCount"
FROM
    __mj_BizAppsCommon."Activity" AS a
LEFT OUTER JOIN
    __mj_BizAppsCommon."ActivityType" AS "mjBizAppsCommonActivityType_ActivityTypeID"
  ON
    a."ActivityTypeID" = "mjBizAppsCommonActivityType_ActivityTypeID"."ID"
LEFT OUTER JOIN
    __mj_BizAppsCommon."Activity" AS "mjBizAppsCommonActivity_ParentActivityID"
  ON
    a."ParentActivityID" = "mjBizAppsCommonActivity_ParentActivityID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."User" AS "MJUser_LoggedByUserID"
  ON
    a."LoggedByUserID" = "MJUser_LoggedByUserID"."ID"
LEFT OUTER JOIN
    __mj_BizAppsCommon."Address" AS "mjBizAppsCommonAddress_AddressID"
  ON
    a."AddressID" = "mjBizAppsCommonAddress_AddressID"."ID"
LEFT OUTER JOIN
    __mj_BizAppsCommon."ActivitySyncConnection" AS "mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID"
  ON
    a."ActivitySyncConnectionID" = "mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."Artifact" AS "MJArtifact_ArtifactID"
  ON
    a."ArtifactID" = "MJArtifact_ArtifactID"."ID"
LEFT JOIN LATERAL (SELECT * FROM __mj_BizAppsCommon."fnActivityParentActivityID_GetHierarchyMeta"(a."ID", a."ParentActivityID")) AS "hier_ParentActivityID"
    ON TRUE$vsql$;
  v_target_oid OID;
  v_dep RECORD;
  v_captured JSONB[] := ARRAY[]::JSONB[];
  v_n INTEGER;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- Column list changed; need CASCADE. Preserve dependent views first.
  SELECT c.oid INTO v_target_oid
  FROM pg_class c JOIN pg_namespace n ON c.relnamespace = n.oid
  WHERE n.nspname = v_target_schema AND c.relname = v_target_name AND c.relkind = 'v';
  IF v_target_oid IS NOT NULL THEN
    FOR v_dep IN
      WITH RECURSIVE deps AS (
        SELECT c.oid, c.relname AS name, n.nspname AS schema, 1 AS depth
        FROM pg_rewrite r
        JOIN pg_depend d ON d.objid = r.oid
        JOIN pg_class c ON c.oid = r.ev_class
        JOIN pg_namespace n ON c.relnamespace = n.oid
        WHERE d.refobjid = v_target_oid AND d.deptype = 'n'
          AND c.oid <> v_target_oid AND c.relkind = 'v'
        UNION
        SELECT c.oid, c.relname, n.nspname, p.depth + 1
        FROM deps p
        JOIN pg_rewrite r ON TRUE
        JOIN pg_depend d ON d.objid = r.oid AND d.refobjid = p.oid
        JOIN pg_class c ON c.oid = r.ev_class
        JOIN pg_namespace n ON c.relnamespace = n.oid
        WHERE c.relkind = 'v' AND c.oid <> p.oid
      )
      SELECT oid, name, schema, MAX(depth) AS max_depth,
             pg_catalog.pg_get_viewdef(oid, true) AS viewdef
      FROM deps GROUP BY oid, name, schema
      ORDER BY MAX(depth) ASC
    LOOP
      v_captured := v_captured || jsonb_build_object(
        'schema', v_dep.schema, 'name', v_dep.name, 'def', v_dep.viewdef);
    END LOOP;
  END IF;
  EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', v_target_schema, v_target_name);
  EXECUTE vsql;
  IF v_captured IS NOT NULL AND array_length(v_captured, 1) > 0 THEN
    FOR v_n IN 1..array_length(v_captured, 1) LOOP
      BEGIN
        EXECUTE format('CREATE VIEW %I.%I AS %s',
          v_captured[v_n]->>'schema', v_captured[v_n]->>'name', v_captured[v_n]->>'def');
      EXCEPTION WHEN others THEN
        RAISE WARNING 'Could not restore dependent view %.%: %',
          v_captured[v_n]->>'schema', v_captured[v_n]->>'name', SQLERRM;
      END;
    END LOOP;
  END IF;
END;
$do$;

DO $do$
DECLARE
  v_target_schema CONSTANT TEXT := '__mj_bizappscommon';
  v_target_name CONSTANT TEXT := 'vwActivitySyncConnections';
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW __mj_BizAppsCommon."vwActivitySyncConnections"
AS SELECT
    a.*,
    "MJUser_OwnerUserID"."Name" AS "OwnerUser",
    "mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID"."Name" AS "ActivitySyncProviderType",
    "MJEncryptionKey_EncryptionKeyID"."Name" AS "EncryptionKey",
    "MJFileStorageProvider_StorageProviderID"."Name" AS "StorageProvider"
FROM
    __mj_BizAppsCommon."ActivitySyncConnection" AS a
LEFT OUTER JOIN
    ${mjSchema}."User" AS "MJUser_OwnerUserID"
  ON
    a."OwnerUserID" = "MJUser_OwnerUserID"."ID"
LEFT OUTER JOIN
    __mj_BizAppsCommon."ActivitySyncProviderType" AS "mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID"
  ON
    a."ActivitySyncProviderTypeID" = "mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."EncryptionKey" AS "MJEncryptionKey_EncryptionKeyID"
  ON
    a."EncryptionKeyID" = "MJEncryptionKey_EncryptionKeyID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."FileStorageProvider" AS "MJFileStorageProvider_StorageProviderID"
  ON
    a."StorageProviderID" = "MJFileStorageProvider_StorageProviderID"."ID"$vsql$;
  v_target_oid OID;
  v_dep RECORD;
  v_captured JSONB[] := ARRAY[]::JSONB[];
  v_n INTEGER;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- Column list changed; need CASCADE. Preserve dependent views first.
  SELECT c.oid INTO v_target_oid
  FROM pg_class c JOIN pg_namespace n ON c.relnamespace = n.oid
  WHERE n.nspname = v_target_schema AND c.relname = v_target_name AND c.relkind = 'v';
  IF v_target_oid IS NOT NULL THEN
    FOR v_dep IN
      WITH RECURSIVE deps AS (
        SELECT c.oid, c.relname AS name, n.nspname AS schema, 1 AS depth
        FROM pg_rewrite r
        JOIN pg_depend d ON d.objid = r.oid
        JOIN pg_class c ON c.oid = r.ev_class
        JOIN pg_namespace n ON c.relnamespace = n.oid
        WHERE d.refobjid = v_target_oid AND d.deptype = 'n'
          AND c.oid <> v_target_oid AND c.relkind = 'v'
        UNION
        SELECT c.oid, c.relname, n.nspname, p.depth + 1
        FROM deps p
        JOIN pg_rewrite r ON TRUE
        JOIN pg_depend d ON d.objid = r.oid AND d.refobjid = p.oid
        JOIN pg_class c ON c.oid = r.ev_class
        JOIN pg_namespace n ON c.relnamespace = n.oid
        WHERE c.relkind = 'v' AND c.oid <> p.oid
      )
      SELECT oid, name, schema, MAX(depth) AS max_depth,
             pg_catalog.pg_get_viewdef(oid, true) AS viewdef
      FROM deps GROUP BY oid, name, schema
      ORDER BY MAX(depth) ASC
    LOOP
      v_captured := v_captured || jsonb_build_object(
        'schema', v_dep.schema, 'name', v_dep.name, 'def', v_dep.viewdef);
    END LOOP;
  END IF;
  EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', v_target_schema, v_target_name);
  EXECUTE vsql;
  IF v_captured IS NOT NULL AND array_length(v_captured, 1) > 0 THEN
    FOR v_n IN 1..array_length(v_captured, 1) LOOP
      BEGIN
        EXECUTE format('CREATE VIEW %I.%I AS %s',
          v_captured[v_n]->>'schema', v_captured[v_n]->>'name', v_captured[v_n]->>'def');
      EXCEPTION WHEN others THEN
        RAISE WARNING 'Could not restore dependent view %.%: %',
          v_captured[v_n]->>'schema', v_captured[v_n]->>'name', SQLERRM;
      END;
    END LOOP;
  END IF;
END;
$do$;


-- ===================== Stored Procedures (sp*) =====================

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spCreateActivity'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spCreateActivity"(
    IN p_ID UUID DEFAULT NULL,
    IN p_ActivityTypeID UUID DEFAULT NULL,
    IN p_StartedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_EndedAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_Title VARCHAR(500) DEFAULT NULL,
    IN p_Description_Clear BOOLEAN DEFAULT FALSE,
    IN p_Description TEXT DEFAULT NULL,
    IN p_Direction VARCHAR(20) DEFAULT NULL,
    IN p_Status VARCHAR(20) DEFAULT NULL,
    IN p_Outcome_Clear BOOLEAN DEFAULT FALSE,
    IN p_Outcome VARCHAR(40) DEFAULT NULL,
    IN p_Visibility VARCHAR(20) DEFAULT NULL,
    IN p_Source VARCHAR(20) DEFAULT NULL,
    IN p_SourceSystem_Clear BOOLEAN DEFAULT FALSE,
    IN p_SourceSystem VARCHAR(80) DEFAULT NULL,
    IN p_ExternalID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalID VARCHAR(400) DEFAULT NULL,
    IN p_ExternalThreadID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalThreadID VARCHAR(400) DEFAULT NULL,
    IN p_ParentActivityID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ParentActivityID UUID DEFAULT NULL,
    IN p_LoggedByUserID UUID DEFAULT NULL,
    IN p_Location_Clear BOOLEAN DEFAULT FALSE,
    IN p_Location VARCHAR(500) DEFAULT NULL,
    IN p_AddressID_Clear BOOLEAN DEFAULT FALSE,
    IN p_AddressID UUID DEFAULT NULL,
    IN p_ActivitySyncConnectionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncConnectionID UUID DEFAULT NULL,
    IN p_Details_Clear BOOLEAN DEFAULT FALSE,
    IN p_Details TEXT DEFAULT NULL,
    IN p_SentimentScore_Clear BOOLEAN DEFAULT FALSE,
    IN p_SentimentScore NUMERIC(4,3) DEFAULT NULL,
    IN p_ArtifactID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ArtifactID UUID DEFAULT NULL,
    IN p_IsAutoReply BOOLEAN DEFAULT NULL
)
RETURNS SETOF __mj_BizAppsCommon."vwActivities" AS
$$
DECLARE
    p___mj_InsertedID UUID;
BEGIN
IF p_ID IS NOT NULL THEN
        -- User provided a value, use it
        INSERT INTO __mj_BizAppsCommon."Activity"
            (
                "ID",
                "ActivityTypeID",
                "StartedAt",
                "EndedAt",
                "Title",
                "Description",
                "Direction",
                "Status",
                "Outcome",
                "Visibility",
                "Source",
                "SourceSystem",
                "ExternalID",
                "ExternalThreadID",
                "ParentActivityID",
                "LoggedByUserID",
                "Location",
                "AddressID",
                "ActivitySyncConnectionID",
                "Details",
                "SentimentScore",
                "ArtifactID",
                "IsAutoReply"
            )
        VALUES
            (
                p_ID,
                p_ActivityTypeID,
                p_StartedAt,
                CASE WHEN p_EndedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndedAt, NULL) END,
                p_Title,
                CASE WHEN p_Description_Clear = TRUE THEN NULL ELSE COALESCE(p_Description, NULL) END,
                p_Direction,
                COALESCE(p_Status, 'Logged'),
                CASE WHEN p_Outcome_Clear = TRUE THEN NULL ELSE COALESCE(p_Outcome, NULL) END,
                COALESCE(p_Visibility, 'Internal'),
                COALESCE(p_Source, 'Manual'),
                CASE WHEN p_SourceSystem_Clear = TRUE THEN NULL ELSE COALESCE(p_SourceSystem, NULL) END,
                CASE WHEN p_ExternalID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalID, NULL) END,
                CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, NULL) END,
                CASE WHEN p_ParentActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ParentActivityID, NULL) END,
                p_LoggedByUserID,
                CASE WHEN p_Location_Clear = TRUE THEN NULL ELSE COALESCE(p_Location, NULL) END,
                CASE WHEN p_AddressID_Clear = TRUE THEN NULL ELSE COALESCE(p_AddressID, NULL) END,
                CASE WHEN p_ActivitySyncConnectionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncConnectionID, NULL) END,
                CASE WHEN p_Details_Clear = TRUE THEN NULL ELSE COALESCE(p_Details, NULL) END,
                CASE WHEN p_SentimentScore_Clear = TRUE THEN NULL ELSE COALESCE(p_SentimentScore, NULL) END,
                CASE WHEN p_ArtifactID_Clear = TRUE THEN NULL ELSE COALESCE(p_ArtifactID, NULL) END,
                COALESCE(p_IsAutoReply, FALSE)
            ) RETURNING "ID" INTO p___mj_InsertedID;
    ELSE
        -- No value provided, let database use its default (e.g., gen_random_uuid())
        INSERT INTO __mj_BizAppsCommon."Activity"
            (
                "ActivityTypeID",
                "StartedAt",
                "EndedAt",
                "Title",
                "Description",
                "Direction",
                "Status",
                "Outcome",
                "Visibility",
                "Source",
                "SourceSystem",
                "ExternalID",
                "ExternalThreadID",
                "ParentActivityID",
                "LoggedByUserID",
                "Location",
                "AddressID",
                "ActivitySyncConnectionID",
                "Details",
                "SentimentScore",
                "ArtifactID",
                "IsAutoReply"
            )
        VALUES
            (
                p_ActivityTypeID,
                p_StartedAt,
                CASE WHEN p_EndedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndedAt, NULL) END,
                p_Title,
                CASE WHEN p_Description_Clear = TRUE THEN NULL ELSE COALESCE(p_Description, NULL) END,
                p_Direction,
                COALESCE(p_Status, 'Logged'),
                CASE WHEN p_Outcome_Clear = TRUE THEN NULL ELSE COALESCE(p_Outcome, NULL) END,
                COALESCE(p_Visibility, 'Internal'),
                COALESCE(p_Source, 'Manual'),
                CASE WHEN p_SourceSystem_Clear = TRUE THEN NULL ELSE COALESCE(p_SourceSystem, NULL) END,
                CASE WHEN p_ExternalID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalID, NULL) END,
                CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, NULL) END,
                CASE WHEN p_ParentActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ParentActivityID, NULL) END,
                p_LoggedByUserID,
                CASE WHEN p_Location_Clear = TRUE THEN NULL ELSE COALESCE(p_Location, NULL) END,
                CASE WHEN p_AddressID_Clear = TRUE THEN NULL ELSE COALESCE(p_AddressID, NULL) END,
                CASE WHEN p_ActivitySyncConnectionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncConnectionID, NULL) END,
                CASE WHEN p_Details_Clear = TRUE THEN NULL ELSE COALESCE(p_Details, NULL) END,
                CASE WHEN p_SentimentScore_Clear = TRUE THEN NULL ELSE COALESCE(p_SentimentScore, NULL) END,
                CASE WHEN p_ArtifactID_Clear = TRUE THEN NULL ELSE COALESCE(p_ArtifactID, NULL) END,
                COALESCE(p_IsAutoReply, FALSE)
            ) RETURNING "ID" INTO p___mj_InsertedID;
    END IF;
    -- return the new record from the base view, which might have some calculated fields
    
    RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivities" WHERE "ID" = p___mj_InsertedID;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spUpdateActivity'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spUpdateActivity"(
    IN p_ID UUID,
    IN p_ActivityTypeID UUID DEFAULT NULL,
    IN p_StartedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_EndedAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_Title VARCHAR(500) DEFAULT NULL,
    IN p_Description_Clear BOOLEAN DEFAULT FALSE,
    IN p_Description TEXT DEFAULT NULL,
    IN p_Direction VARCHAR(20) DEFAULT NULL,
    IN p_Status VARCHAR(20) DEFAULT NULL,
    IN p_Outcome_Clear BOOLEAN DEFAULT FALSE,
    IN p_Outcome VARCHAR(40) DEFAULT NULL,
    IN p_Visibility VARCHAR(20) DEFAULT NULL,
    IN p_Source VARCHAR(20) DEFAULT NULL,
    IN p_SourceSystem_Clear BOOLEAN DEFAULT FALSE,
    IN p_SourceSystem VARCHAR(80) DEFAULT NULL,
    IN p_ExternalID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalID VARCHAR(400) DEFAULT NULL,
    IN p_ExternalThreadID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalThreadID VARCHAR(400) DEFAULT NULL,
    IN p_ParentActivityID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ParentActivityID UUID DEFAULT NULL,
    IN p_LoggedByUserID UUID DEFAULT NULL,
    IN p_Location_Clear BOOLEAN DEFAULT FALSE,
    IN p_Location VARCHAR(500) DEFAULT NULL,
    IN p_AddressID_Clear BOOLEAN DEFAULT FALSE,
    IN p_AddressID UUID DEFAULT NULL,
    IN p_ActivitySyncConnectionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncConnectionID UUID DEFAULT NULL,
    IN p_Details_Clear BOOLEAN DEFAULT FALSE,
    IN p_Details TEXT DEFAULT NULL,
    IN p_SentimentScore_Clear BOOLEAN DEFAULT FALSE,
    IN p_SentimentScore NUMERIC(4,3) DEFAULT NULL,
    IN p_ArtifactID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ArtifactID UUID DEFAULT NULL,
    IN p_IsAutoReply BOOLEAN DEFAULT NULL
)
RETURNS SETOF __mj_BizAppsCommon."vwActivities" AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
UPDATE
        __mj_BizAppsCommon."Activity"
    SET
        "ActivityTypeID" = COALESCE(p_ActivityTypeID, "ActivityTypeID"),
        "StartedAt" = COALESCE(p_StartedAt, "StartedAt"),
        "EndedAt" = CASE WHEN p_EndedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndedAt, "EndedAt") END,
        "Title" = COALESCE(p_Title, "Title"),
        "Description" = CASE WHEN p_Description_Clear = TRUE THEN NULL ELSE COALESCE(p_Description, "Description") END,
        "Direction" = COALESCE(p_Direction, "Direction"),
        "Status" = COALESCE(p_Status, "Status"),
        "Outcome" = CASE WHEN p_Outcome_Clear = TRUE THEN NULL ELSE COALESCE(p_Outcome, "Outcome") END,
        "Visibility" = COALESCE(p_Visibility, "Visibility"),
        "Source" = COALESCE(p_Source, "Source"),
        "SourceSystem" = CASE WHEN p_SourceSystem_Clear = TRUE THEN NULL ELSE COALESCE(p_SourceSystem, "SourceSystem") END,
        "ExternalID" = CASE WHEN p_ExternalID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalID, "ExternalID") END,
        "ExternalThreadID" = CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, "ExternalThreadID") END,
        "ParentActivityID" = CASE WHEN p_ParentActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ParentActivityID, "ParentActivityID") END,
        "LoggedByUserID" = COALESCE(p_LoggedByUserID, "LoggedByUserID"),
        "Location" = CASE WHEN p_Location_Clear = TRUE THEN NULL ELSE COALESCE(p_Location, "Location") END,
        "AddressID" = CASE WHEN p_AddressID_Clear = TRUE THEN NULL ELSE COALESCE(p_AddressID, "AddressID") END,
        "ActivitySyncConnectionID" = CASE WHEN p_ActivitySyncConnectionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncConnectionID, "ActivitySyncConnectionID") END,
        "Details" = CASE WHEN p_Details_Clear = TRUE THEN NULL ELSE COALESCE(p_Details, "Details") END,
        "SentimentScore" = CASE WHEN p_SentimentScore_Clear = TRUE THEN NULL ELSE COALESCE(p_SentimentScore, "SentimentScore") END,
        "ArtifactID" = CASE WHEN p_ArtifactID_Clear = TRUE THEN NULL ELSE COALESCE(p_ArtifactID, "ArtifactID") END,
        "IsAutoReply" = COALESCE(p_IsAutoReply, "IsAutoReply"),
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivities" WHERE 1=0;
    ELSE
        RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivities" WHERE "ID" = p_ID;
    END IF;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spDeleteActivity'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spDeleteActivity"(
    IN p_ID UUID
)
RETURNS TABLE("_result_id" UUID) AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
DELETE FROM
        __mj_BizAppsCommon."Activity"
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "_result_id";
    ELSE
        RETURN QUERY SELECT p_ID::UUID AS "_result_id";
    END IF;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spCreateActivitySyncConnection'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection"(
    IN p_ID UUID DEFAULT NULL,
    IN p_Name VARCHAR(200) DEFAULT NULL,
    IN p_Provider_Clear BOOLEAN DEFAULT FALSE,
    IN p_Provider VARCHAR(40) DEFAULT NULL,
    IN p_Status VARCHAR(20) DEFAULT NULL,
    IN p_Direction VARCHAR(20) DEFAULT NULL,
    IN p_OwnerUserID UUID DEFAULT NULL,
    IN p_CredentialsRef_Clear BOOLEAN DEFAULT FALSE,
    IN p_CredentialsRef VARCHAR(200) DEFAULT NULL,
    IN p_Mailbox_Clear BOOLEAN DEFAULT FALSE,
    IN p_Mailbox VARCHAR(320) DEFAULT NULL,
    IN p_LastSyncAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LastSyncAt TIMESTAMPTZ DEFAULT NULL,
    IN p_LastError_Clear BOOLEAN DEFAULT FALSE,
    IN p_LastError TEXT DEFAULT NULL,
    IN p_Settings_Clear BOOLEAN DEFAULT FALSE,
    IN p_Settings TEXT DEFAULT NULL,
    IN p_ActivitySyncProviderTypeID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncProviderTypeID UUID DEFAULT NULL,
    IN p_StartAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_StartAt TIMESTAMPTZ DEFAULT NULL,
    IN p_EndAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndAt TIMESTAMPTZ DEFAULT NULL,
    IN p_SkippedContentPolicy_Clear BOOLEAN DEFAULT FALSE,
    IN p_SkippedContentPolicy VARCHAR(20) DEFAULT NULL,
    IN p_EncryptionKeyID_Clear BOOLEAN DEFAULT FALSE,
    IN p_EncryptionKeyID UUID DEFAULT NULL,
    IN p_StorageProviderID_Clear BOOLEAN DEFAULT FALSE,
    IN p_StorageProviderID UUID DEFAULT NULL,
    IN p_MaxAttachmentBytes_Clear BOOLEAN DEFAULT FALSE,
    IN p_MaxAttachmentBytes BIGINT DEFAULT NULL,
    IN p_LockedAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_LockToken_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockToken UUID DEFAULT NULL,
    IN p_LockedByInstance_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockedByInstance VARCHAR(255) DEFAULT NULL,
    IN p_LockExpiresAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockExpiresAt TIMESTAMPTZ DEFAULT NULL
)
RETURNS SETOF __mj_BizAppsCommon."vwActivitySyncConnections" AS
$$
DECLARE
    p___mj_InsertedID UUID;
BEGIN
IF p_ID IS NOT NULL THEN
        -- User provided a value, use it
        INSERT INTO __mj_BizAppsCommon."ActivitySyncConnection"
            (
                "ID",
                "Name",
                "Provider",
                "Status",
                "Direction",
                "OwnerUserID",
                "CredentialsRef",
                "Mailbox",
                "LastSyncAt",
                "LastError",
                "Settings",
                "ActivitySyncProviderTypeID",
                "StartAt",
                "EndAt",
                "SkippedContentPolicy",
                "EncryptionKeyID",
                "StorageProviderID",
                "MaxAttachmentBytes",
                "LockedAt",
                "LockToken",
                "LockedByInstance",
                "LockExpiresAt"
            )
        VALUES
            (
                p_ID,
                p_Name,
                CASE WHEN p_Provider_Clear = TRUE THEN NULL ELSE COALESCE(p_Provider, NULL) END,
                COALESCE(p_Status, 'Active'),
                COALESCE(p_Direction, 'Inbound'),
                p_OwnerUserID,
                CASE WHEN p_CredentialsRef_Clear = TRUE THEN NULL ELSE COALESCE(p_CredentialsRef, NULL) END,
                CASE WHEN p_Mailbox_Clear = TRUE THEN NULL ELSE COALESCE(p_Mailbox, NULL) END,
                CASE WHEN p_LastSyncAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LastSyncAt, NULL) END,
                CASE WHEN p_LastError_Clear = TRUE THEN NULL ELSE COALESCE(p_LastError, NULL) END,
                CASE WHEN p_Settings_Clear = TRUE THEN NULL ELSE COALESCE(p_Settings, NULL) END,
                CASE WHEN p_ActivitySyncProviderTypeID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN p_StartAt_Clear = TRUE THEN NULL ELSE COALESCE(p_StartAt, NULL) END,
                CASE WHEN p_EndAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndAt, NULL) END,
                CASE WHEN p_SkippedContentPolicy_Clear = TRUE THEN NULL ELSE COALESCE(p_SkippedContentPolicy, NULL) END,
                CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, NULL) END,
                CASE WHEN p_StorageProviderID_Clear = TRUE THEN NULL ELSE COALESCE(p_StorageProviderID, NULL) END,
                CASE WHEN p_MaxAttachmentBytes_Clear = TRUE THEN NULL ELSE COALESCE(p_MaxAttachmentBytes, NULL) END,
                CASE WHEN p_LockedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedAt, NULL) END,
                CASE WHEN p_LockToken_Clear = TRUE THEN NULL ELSE COALESCE(p_LockToken, NULL) END,
                CASE WHEN p_LockedByInstance_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedByInstance, NULL) END,
                CASE WHEN p_LockExpiresAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockExpiresAt, NULL) END
            ) RETURNING "ID" INTO p___mj_InsertedID;
    ELSE
        -- No value provided, let database use its default (e.g., gen_random_uuid())
        INSERT INTO __mj_BizAppsCommon."ActivitySyncConnection"
            (
                "Name",
                "Provider",
                "Status",
                "Direction",
                "OwnerUserID",
                "CredentialsRef",
                "Mailbox",
                "LastSyncAt",
                "LastError",
                "Settings",
                "ActivitySyncProviderTypeID",
                "StartAt",
                "EndAt",
                "SkippedContentPolicy",
                "EncryptionKeyID",
                "StorageProviderID",
                "MaxAttachmentBytes",
                "LockedAt",
                "LockToken",
                "LockedByInstance",
                "LockExpiresAt"
            )
        VALUES
            (
                p_Name,
                CASE WHEN p_Provider_Clear = TRUE THEN NULL ELSE COALESCE(p_Provider, NULL) END,
                COALESCE(p_Status, 'Active'),
                COALESCE(p_Direction, 'Inbound'),
                p_OwnerUserID,
                CASE WHEN p_CredentialsRef_Clear = TRUE THEN NULL ELSE COALESCE(p_CredentialsRef, NULL) END,
                CASE WHEN p_Mailbox_Clear = TRUE THEN NULL ELSE COALESCE(p_Mailbox, NULL) END,
                CASE WHEN p_LastSyncAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LastSyncAt, NULL) END,
                CASE WHEN p_LastError_Clear = TRUE THEN NULL ELSE COALESCE(p_LastError, NULL) END,
                CASE WHEN p_Settings_Clear = TRUE THEN NULL ELSE COALESCE(p_Settings, NULL) END,
                CASE WHEN p_ActivitySyncProviderTypeID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncProviderTypeID, NULL) END,
                CASE WHEN p_StartAt_Clear = TRUE THEN NULL ELSE COALESCE(p_StartAt, NULL) END,
                CASE WHEN p_EndAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndAt, NULL) END,
                CASE WHEN p_SkippedContentPolicy_Clear = TRUE THEN NULL ELSE COALESCE(p_SkippedContentPolicy, NULL) END,
                CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, NULL) END,
                CASE WHEN p_StorageProviderID_Clear = TRUE THEN NULL ELSE COALESCE(p_StorageProviderID, NULL) END,
                CASE WHEN p_MaxAttachmentBytes_Clear = TRUE THEN NULL ELSE COALESCE(p_MaxAttachmentBytes, NULL) END,
                CASE WHEN p_LockedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedAt, NULL) END,
                CASE WHEN p_LockToken_Clear = TRUE THEN NULL ELSE COALESCE(p_LockToken, NULL) END,
                CASE WHEN p_LockedByInstance_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedByInstance, NULL) END,
                CASE WHEN p_LockExpiresAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockExpiresAt, NULL) END
            ) RETURNING "ID" INTO p___mj_InsertedID;
    END IF;
    -- return the new record from the base view, which might have some calculated fields
    
    RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivitySyncConnections" WHERE "ID" = p___mj_InsertedID;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spUpdateActivitySyncConnection'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection"(
    IN p_ID UUID,
    IN p_Name VARCHAR(200) DEFAULT NULL,
    IN p_Provider_Clear BOOLEAN DEFAULT FALSE,
    IN p_Provider VARCHAR(40) DEFAULT NULL,
    IN p_Status VARCHAR(20) DEFAULT NULL,
    IN p_Direction VARCHAR(20) DEFAULT NULL,
    IN p_OwnerUserID UUID DEFAULT NULL,
    IN p_CredentialsRef_Clear BOOLEAN DEFAULT FALSE,
    IN p_CredentialsRef VARCHAR(200) DEFAULT NULL,
    IN p_Mailbox_Clear BOOLEAN DEFAULT FALSE,
    IN p_Mailbox VARCHAR(320) DEFAULT NULL,
    IN p_LastSyncAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LastSyncAt TIMESTAMPTZ DEFAULT NULL,
    IN p_LastError_Clear BOOLEAN DEFAULT FALSE,
    IN p_LastError TEXT DEFAULT NULL,
    IN p_Settings_Clear BOOLEAN DEFAULT FALSE,
    IN p_Settings TEXT DEFAULT NULL,
    IN p_ActivitySyncProviderTypeID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncProviderTypeID UUID DEFAULT NULL,
    IN p_StartAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_StartAt TIMESTAMPTZ DEFAULT NULL,
    IN p_EndAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndAt TIMESTAMPTZ DEFAULT NULL,
    IN p_SkippedContentPolicy_Clear BOOLEAN DEFAULT FALSE,
    IN p_SkippedContentPolicy VARCHAR(20) DEFAULT NULL,
    IN p_EncryptionKeyID_Clear BOOLEAN DEFAULT FALSE,
    IN p_EncryptionKeyID UUID DEFAULT NULL,
    IN p_StorageProviderID_Clear BOOLEAN DEFAULT FALSE,
    IN p_StorageProviderID UUID DEFAULT NULL,
    IN p_MaxAttachmentBytes_Clear BOOLEAN DEFAULT FALSE,
    IN p_MaxAttachmentBytes BIGINT DEFAULT NULL,
    IN p_LockedAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockedAt TIMESTAMPTZ DEFAULT NULL,
    IN p_LockToken_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockToken UUID DEFAULT NULL,
    IN p_LockedByInstance_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockedByInstance VARCHAR(255) DEFAULT NULL,
    IN p_LockExpiresAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_LockExpiresAt TIMESTAMPTZ DEFAULT NULL
)
RETURNS SETOF __mj_BizAppsCommon."vwActivitySyncConnections" AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
UPDATE
        __mj_BizAppsCommon."ActivitySyncConnection"
    SET
        "Name" = COALESCE(p_Name, "Name"),
        "Provider" = CASE WHEN p_Provider_Clear = TRUE THEN NULL ELSE COALESCE(p_Provider, "Provider") END,
        "Status" = COALESCE(p_Status, "Status"),
        "Direction" = COALESCE(p_Direction, "Direction"),
        "OwnerUserID" = COALESCE(p_OwnerUserID, "OwnerUserID"),
        "CredentialsRef" = CASE WHEN p_CredentialsRef_Clear = TRUE THEN NULL ELSE COALESCE(p_CredentialsRef, "CredentialsRef") END,
        "Mailbox" = CASE WHEN p_Mailbox_Clear = TRUE THEN NULL ELSE COALESCE(p_Mailbox, "Mailbox") END,
        "LastSyncAt" = CASE WHEN p_LastSyncAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LastSyncAt, "LastSyncAt") END,
        "LastError" = CASE WHEN p_LastError_Clear = TRUE THEN NULL ELSE COALESCE(p_LastError, "LastError") END,
        "Settings" = CASE WHEN p_Settings_Clear = TRUE THEN NULL ELSE COALESCE(p_Settings, "Settings") END,
        "ActivitySyncProviderTypeID" = CASE WHEN p_ActivitySyncProviderTypeID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncProviderTypeID, "ActivitySyncProviderTypeID") END,
        "StartAt" = CASE WHEN p_StartAt_Clear = TRUE THEN NULL ELSE COALESCE(p_StartAt, "StartAt") END,
        "EndAt" = CASE WHEN p_EndAt_Clear = TRUE THEN NULL ELSE COALESCE(p_EndAt, "EndAt") END,
        "SkippedContentPolicy" = CASE WHEN p_SkippedContentPolicy_Clear = TRUE THEN NULL ELSE COALESCE(p_SkippedContentPolicy, "SkippedContentPolicy") END,
        "EncryptionKeyID" = CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, "EncryptionKeyID") END,
        "StorageProviderID" = CASE WHEN p_StorageProviderID_Clear = TRUE THEN NULL ELSE COALESCE(p_StorageProviderID, "StorageProviderID") END,
        "MaxAttachmentBytes" = CASE WHEN p_MaxAttachmentBytes_Clear = TRUE THEN NULL ELSE COALESCE(p_MaxAttachmentBytes, "MaxAttachmentBytes") END,
        "LockedAt" = CASE WHEN p_LockedAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedAt, "LockedAt") END,
        "LockToken" = CASE WHEN p_LockToken_Clear = TRUE THEN NULL ELSE COALESCE(p_LockToken, "LockToken") END,
        "LockedByInstance" = CASE WHEN p_LockedByInstance_Clear = TRUE THEN NULL ELSE COALESCE(p_LockedByInstance, "LockedByInstance") END,
        "LockExpiresAt" = CASE WHEN p_LockExpiresAt_Clear = TRUE THEN NULL ELSE COALESCE(p_LockExpiresAt, "LockExpiresAt") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivitySyncConnections" WHERE 1=0;
    ELSE
        RETURN QUERY SELECT * FROM __mj_BizAppsCommon."vwActivitySyncConnections" WHERE "ID" = p_ID;
    END IF;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
  FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
           WHERE proname = 'spDeleteActivitySyncConnection'
             AND pronamespace = '__mj_BizAppsCommon'::regnamespace
  LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig || ' CASCADE';
  END LOOP;
END $$;
CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection"(
    IN p_ID UUID
)
RETURNS TABLE("_result_id" UUID) AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
DELETE FROM
        __mj_BizAppsCommon."ActivitySyncConnection"
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "_result_id";
    ELSE
        RETURN QUERY SELECT p_ID::UUID AS "_result_id";
    END IF;
END;
$$ LANGUAGE plpgsql;


-- ===================== Triggers =====================

CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."trgUpdateActivity_func"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trgUpdateActivity" ON __mj_BizAppsCommon."Activity";
CREATE TRIGGER "trgUpdateActivity"
    BEFORE UPDATE ON __mj_BizAppsCommon."Activity"
    FOR EACH ROW
    EXECUTE FUNCTION __mj_BizAppsCommon."trgUpdateActivity_func"();

CREATE OR REPLACE FUNCTION __mj_BizAppsCommon."trgUpdateActivitySyncConnection_func"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trgUpdateActivitySyncConnection" ON __mj_BizAppsCommon."ActivitySyncConnection";
CREATE TRIGGER "trgUpdateActivitySyncConnection"
    BEFORE UPDATE ON __mj_BizAppsCommon."ActivitySyncConnection"
    FOR EACH ROW
    EXECUTE FUNCTION __mj_BizAppsCommon."trgUpdateActivitySyncConnection_func"();


-- ===================== Data (INSERT/UPDATE/DELETE) =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'a0412d20-08ea-4f57-8bbd-69eb61495733' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'IsAutoReply')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'a0412d20-08ea-4f57-8bbd-69eb61495733',
        '72E55425-8822-4E70-A075-116219CA5A5D', -- "Entity": "MJ_BizApps_Common": "Activities"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'),
        'IsAutoReply',
        'Is Auto Reply',
        'True when an inbound synced message was classified as an automated reply (such as an out-of-office or vacation response). Defaults to false.',
        'BOOLEAN',
        1,
        1,
        0,
        FALSE,
        '(0)',
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '0a8223b9-281b-43fc-b235-87812b0dd49e' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LockedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '0a8223b9-281b-43fc-b235-87812b0dd49e',
        'C22591BB-B33A-439C-9567-5494A7B71D8A', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Connections"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A'),
        'LockedAt',
        'Locked At',
        'UTC timestamp when the current activity-sync overlap lock was acquired (host clock). Cleared when released.',
        'TIMESTAMPTZ',
        10,
        34,
        7,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'fe489d77-7136-4a72-b51a-63922b6a9ffc' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LockToken')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'fe489d77-7136-4a72-b51a-63922b6a9ffc',
        'C22591BB-B33A-439C-9567-5494A7B71D8A', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Connections"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A'),
        'LockToken',
        'Lock Token',
        'Unique UUIDv4 token identifying the active sync run holding the overlap lock. Used for conditional lease renewal and release so a stale worker cannot clear another worker''s lock.',
        'UUID',
        16,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f4bd1725-576c-49fb-a921-17756e1142aa' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LockedByInstance')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f4bd1725-576c-49fb-a921-17756e1142aa',
        'C22591BB-B33A-439C-9567-5494A7B71D8A', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Connections"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A'),
        'LockedByInstance',
        'Locked By Instance',
        'Human-readable worker identifier (hostname:pid) holding the overlap lock, recorded for diagnostics.',
        'nvarchar',
        510,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '1427cdf8-9164-41ed-97dd-346db0ce6546' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LockExpiresAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '1427cdf8-9164-41ed-97dd-346db0ce6546',
        'C22591BB-B33A-439C-9567-5494A7B71D8A', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Connections"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A'),
        'LockExpiresAt',
        'Lock Expires At',
        'UTC timestamp after which an unreleased overlap lock is considered expired and may be reclaimed by another worker (default 10-minute lease).',
        'TIMESTAMPTZ',
        10,
        34,
        7,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;


-- ===================== Grants =====================

DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT SELECT ON __mj_BizAppsCommon."vwActivities" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* Base View Permissions SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: Permissions for vwActivities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivities" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT SELECT ON __mj_BizAppsCommon."vwActivities" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spCreate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Activity
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spCreate Permissions for MJ_BizApps_Common: Activities */

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivity" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spUpdate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Activity
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spDelete SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Activity
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spDelete Permissions for MJ_BizApps_Common: Activities */

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* Index for Foreign Keys for ActivitySyncConnection */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: Index for Foreign Keys
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------
-- Index for foreign key OwnerUserID in table ActivitySyncConnection
-- Skipped when the index exists or another unfiltered index already leads with the column.;

DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* Base View Permissions SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: Permissions for vwActivitySyncConnections
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------;

DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" FROM "cdp_UI"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT SELECT ON __mj_BizAppsCommon."vwActivitySyncConnections" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spCreate SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spCreateActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spCreate Permissions for MJ_BizApps_Common: Activity Sync Connections */

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spCreateActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spUpdate SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spUpdateActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spUpdateActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spDelete SQL for MJ_BizApps_Common: Activity Sync Connections */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spDeleteActivitySyncConnection
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR ActivitySyncConnection
------------------------------------------------------------;

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
/* spDelete Permissions for MJ_BizApps_Common: Activity Sync Connections */

DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" FROM "cdp_Developer"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN REVOKE EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" FROM "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
DO $$ BEGIN GRANT EXECUTE ON FUNCTION __mj_BizAppsCommon."spDeleteActivitySyncConnection" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;
-- =============================================================================
-- END OF CODEGEN OUTPUT.
-- =============================================================================;


-- ===================== Comments =====================

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LockedAt" IS 'UTC timestamp when the current activity-sync overlap lock was acquired (host clock). Cleared when released.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LockToken" IS 'Unique UUIDv4 token identifying the active sync run holding the overlap lock. Used for conditional lease renewal and release so a stale worker cannot clear another worker''s lock.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LockedByInstance" IS 'Human-readable worker identifier (hostname:pid) holding the overlap lock, recorded for diagnostics.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LockExpiresAt" IS 'UTC timestamp after which an unreleased overlap lock is considered expired and may be reclaimed by another worker (default 10-minute lease).';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."IsAutoReply" IS 'True when an inbound synced message was classified as an automated reply (such as an out-of-office or vacation response). Defaults to false.';


-- ===================== Other =====================

-- =============================================================================
-- CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND.
-- =============================================================================

/* SQL text to insert 5 new entity field(s) */

/* spUpdate Permissions for MJ_BizApps_Common: Activities */

/* spUpdate Permissions for MJ_BizApps_Common: Activity Sync Connections */

-- =============================================================================
-- PostgreSQL counterpart of V202612301800__v7.2.x__Activity_ICalUID.sql
-- Description: Add additive ICalUID VARCHAR(255) NULL column, deterministically
--              backfill existing non-withdrawn calendar rows, add unique
--              filtered index UQ_Activity_ICalUID_StartedAt, register
--              EntityField (Length=255) and EntityIndex metadata, refresh
--              vwActivities in-place (zero CASCADE drops), and replace only
--              the exact 36-parameter legacy spCreateActivity / spUpdateActivity
--              signatures while preserving owners, unrelated overloads, and ACLs.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

-- ===================== DDL: Table Column, Backfill & Unique Filtered Index =====================

ALTER TABLE __mj_bizappscommon."Activity"
    ADD COLUMN IF NOT EXISTS "ICalUID" VARCHAR(255) NULL;

-- Deterministic historical backfill for non-withdrawn Meeting rows whose JSON Details
-- carry an iCalUId (including >255-char UIDs keyed via <head>~sha256:<hex>, matching ICalUIDKey).
-- Filtered strictly to ActivityType.Code = 'Meeting', safe against malformed non-JSON text in
-- Details, and deduplicated per (NormICalUID, StartedAt) so preexisting duplicates never block
-- unique index creation.
DO $$
DECLARE
    v_row RECORD;
    v_json JSONB;
    v_uid TEXT;
    v_norm TEXT;
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS _tmp_act_ical_backfill (
        "ID" UUID NOT NULL,
        "NormICalUID" VARCHAR(255) NOT NULL,
        "StartedAt" TIMESTAMPTZ NOT NULL,
        "__mj_CreatedAt" TIMESTAMPTZ NOT NULL
    ) ON COMMIT DROP;
    EXECUTE format('GRANT ALL ON TABLE _tmp_act_ical_backfill TO %I', current_user);
    TRUNCATE TABLE _tmp_act_ical_backfill;

    FOR v_row IN
        SELECT a."ID", a."Details", a."StartedAt", a."__mj_CreatedAt"
        FROM __mj_bizappscommon."Activity" AS a
        INNER JOIN __mj_bizappscommon."ActivityType" AS t
            ON t."ID" = a."ActivityTypeID"
        WHERE a."ICalUID" IS NULL
          AND LOWER(t."Code") = 'meeting'
          AND (a."ExternalID" IS NULL OR a."ExternalID" NOT LIKE 'withdrawn:%')
          AND a."Details" IS NOT NULL
          AND a."Details" LIKE '%iCalUId%'
    LOOP
        BEGIN
            v_json := v_row."Details"::jsonb;
        EXCEPTION WHEN invalid_text_representation OR data_exception THEN
            CONTINUE;
        END;
        IF jsonb_typeof(v_json) = 'object' THEN
            v_uid := NULLIF(translate(btrim(v_json ->> 'iCalUId', E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '');
            IF v_uid IS NOT NULL THEN
                -- Match Node & SQL Server UTF-16 code-unit length + surrogate-safe 183-unit prefix (M3):
                -- supplementary characters (> U+FFFF) occupy 4 UTF-8 bytes and 2 UTF-16 code units.
                DECLARE
                    v_u16_len INTEGER := 0;
                    v_head TEXT := '';
                    v_ch TEXT;
                    v_ch_u16 INTEGER;
                BEGIN
                    FOR v_ch IN SELECT regexp_split_to_table(v_uid, '') LOOP
                        v_ch_u16 := CASE WHEN octet_length(v_ch) = 4 THEN 2 ELSE 1 END;
                        IF v_u16_len + v_ch_u16 <= 183 THEN
                            v_head := v_head || v_ch;
                        END IF;
                        v_u16_len := v_u16_len + v_ch_u16;
                    END LOOP;
                    IF v_u16_len <= 255 THEN
                        v_norm := v_uid;
                    ELSE
                        v_norm := v_head || '~sha256:' || encode(sha256(convert_to(v_uid, 'UTF8')), 'hex');
                    END IF;
                END;
                INSERT INTO _tmp_act_ical_backfill ("ID", "NormICalUID", "StartedAt", "__mj_CreatedAt")
                VALUES (v_row."ID", v_norm, v_row."StartedAt", v_row."__mj_CreatedAt");
            END IF;
        END IF;
    END LOOP;

    WITH ranked AS (
        SELECT
            b."ID",
            b."NormICalUID",
            ROW_NUMBER() OVER (
                PARTITION BY b."NormICalUID", b."StartedAt"
                ORDER BY b."__mj_CreatedAt" ASC, b."ID" ASC
            ) AS rn
        FROM _tmp_act_ical_backfill AS b
        WHERE NOT EXISTS (
            SELECT 1
            FROM __mj_bizappscommon."Activity" AS existing
            WHERE existing."ICalUID" = b."NormICalUID"
              AND existing."StartedAt" = b."StartedAt"
        )
    )
    UPDATE __mj_bizappscommon."Activity" AS a
    SET "ICalUID" = r."NormICalUID"
    FROM ranked AS r
    WHERE a."ID" = r."ID"
      AND r.rn = 1;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS "UQ_Activity_ICalUID_StartedAt"
    ON __mj_bizappscommon."Activity" ("ICalUID", "StartedAt")
    WHERE "ICalUID" IS NOT NULL;

ALTER TABLE __mj_bizappscommon."ActivitySyncRunDetail"
    ADD COLUMN IF NOT EXISTS "ICalUID" VARCHAR(255) NULL;

CREATE INDEX IF NOT EXISTS "IX_ActivitySyncRunDetail_ICalUID"
    ON __mj_bizappscommon."ActivitySyncRunDetail" ("ICalUID")
    WHERE "ICalUID" IS NOT NULL;

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRunDetail"."ICalUID" IS
    'Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items.';

COMMENT ON COLUMN __mj_bizappscommon."Activity"."ICalUID" IS
    'Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities.';

-- ===================== Metadata: EntityField & EntityIndex =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = 'E73DFA5E-E3EB-40C8-AB6F-44AAEB551ECE'
           OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ICalUID')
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
            'E73DFA5E-E3EB-40C8-AB6F-44AAEB551ECE',
            '72E55425-8822-4E70-A075-116219CA5A5D',
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'ICalUID',
            'iCal UID',
            'Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities.',
            'VARCHAR',
            255,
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

INSERT INTO ${mjSchema}."EntityIndex"
    ("ID", "EntityID", "Name", "IndexType", "NativeType", "IsUnique", "IsPrimaryKey", "IsClustered", "FilterDefinition", "HasExpressions", "Source", "Status", "Description")
SELECT
    'E85E854A-EAA0-4AE7-971D-23AD56224A64',
    '72E55425-8822-4E70-A075-116219CA5A5D',
    'UQ_Activity_ICalUID_StartedAt',
    'BTree',
    'NONCLUSTERED',
    TRUE,
    FALSE,
    FALSE,
    '("ICalUID" IS NOT NULL)',
    FALSE,
    'Database',
    'Active',
    'Enforces unique calendar occurrence identity across mailboxes by (ICalUID, StartedAt) when ICalUID is populated.'
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityIndex" existing
    WHERE existing."EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'
      AND existing."Name" = 'UQ_Activity_ICalUID_StartedAt'
);

INSERT INTO ${mjSchema}."EntityIndexField"
    ("ID", "EntityIndexID", "EntityFieldID", "Expression", "Sequence", "Role", "SortDirection")
SELECT
    'E17FBB45-FF69-4B49-A2A4-314102D84EE8',
    ei."ID",
    ef."ID",
    NULL,
    1,
    'Key',
    'ASC'
FROM ${mjSchema}."EntityIndex" ei
INNER JOIN ${mjSchema}."EntityField" ef
    ON ef."EntityID" = ei."EntityID" AND ef."Name" = 'ICalUID'
WHERE ei."EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND ei."Name" = 'UQ_Activity_ICalUID_StartedAt'
  AND ei."Status" = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM ${mjSchema}."EntityIndexField" existingField
      WHERE existingField."EntityIndexID" = ei."ID" AND existingField."Sequence" = 1
  );

INSERT INTO ${mjSchema}."EntityIndexField"
    ("ID", "EntityIndexID", "EntityFieldID", "Expression", "Sequence", "Role", "SortDirection")
SELECT
    '527105A7-F8A7-4004-A828-C63419CCC78F',
    ei."ID",
    ef."ID",
    NULL,
    2,
    'Key',
    'ASC'
FROM ${mjSchema}."EntityIndex" ei
INNER JOIN ${mjSchema}."EntityField" ef
    ON ef."EntityID" = ei."EntityID" AND ef."Name" = 'StartedAt'
WHERE ei."EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND ei."Name" = 'UQ_Activity_ICalUID_StartedAt'
  AND ei."Status" = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM ${mjSchema}."EntityIndexField" existingField
      WHERE existingField."EntityIndexID" = ei."ID" AND existingField."Sequence" = 2
  );

DO $$
BEGIN
    IF to_regclass('${mjSchema}."EntityUniqueKey"') IS NOT NULL THEN
        IF NOT EXISTS (
            SELECT 1 FROM ${mjSchema}."EntityUniqueKey"
            WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'
              AND "Name" = 'UQ_Activity_ICalUID_StartedAt'
        ) THEN
            INSERT INTO ${mjSchema}."EntityUniqueKey" ("ID", "EntityID", "Name", "FieldNames", "FilterDefinition")
            VALUES (
                'd5e10f65-df83-4329-ba6f-dd87876d5e3f',
                '72E55425-8822-4E70-A075-116219CA5A5D',
                'UQ_Activity_ICalUID_StartedAt',
                'ICalUID,StartedAt',
                '("ICalUID" IS NOT NULL)'
            );
        END IF;
    END IF;
END $$;

-- ===================== View (In-place CREATE OR REPLACE VIEW — Preserve reloptions & Existing ACLs, H3) =====================

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_base_view_meta (
    view_name TEXT PRIMARY KEY,
    reloptions TEXT[] NULL,
    had_explicit_acl BOOLEAN NOT NULL DEFAULT FALSE
);
DO $$ BEGIN EXECUTE format('GRANT ALL ON TABLE _tmp_act_base_view_meta TO %I', current_user); END $$;
TRUNCATE TABLE _tmp_act_base_view_meta;

DO $$
DECLARE
    v_opts TEXT[];
    v_has_acl BOOLEAN;
BEGIN
    SELECT c.reloptions, (c.relacl IS NOT NULL)
    INTO v_opts, v_has_acl
    FROM pg_class c
    INNER JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = '__mj_bizappscommon'
      AND c.relname = 'vwActivities'
      AND c.relkind = 'v';
    IF FOUND THEN
        INSERT INTO _tmp_act_base_view_meta (view_name, reloptions, had_explicit_acl)
        VALUES ('vwActivities', v_opts, v_has_acl);
    END IF;
END $$;

CREATE OR REPLACE VIEW __mj_bizappscommon."vwActivities"
AS SELECT
    a."ID",
    a."ActivityTypeID",
    a."StartedAt",
    a."EndedAt",
    a."Title",
    a."Description",
    a."Direction",
    a."Status",
    a."Outcome",
    a."Visibility",
    a."Source",
    a."SourceSystem",
    a."ExternalID",
    a."ExternalThreadID",
    a."ParentActivityID",
    a."LoggedByUserID",
    a."Location",
    a."AddressID",
    a."ActivitySyncConnectionID",
    a."Details",
    a."__mj_CreatedAt",
    a."__mj_UpdatedAt",
    a."SentimentScore",
    a."ArtifactID",
    a."IsAutoReply",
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
    "hier_ParentActivityID"."ChildCount" AS "ParentActivityIDChildCount",
    a."ICalUID"
FROM
    __mj_bizappscommon."Activity" AS a
LEFT OUTER JOIN
    __mj_bizappscommon."ActivityType" AS "mjBizAppsCommonActivityType_ActivityTypeID"
  ON
    a."ActivityTypeID" = "mjBizAppsCommonActivityType_ActivityTypeID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Activity" AS "mjBizAppsCommonActivity_ParentActivityID"
  ON
    a."ParentActivityID" = "mjBizAppsCommonActivity_ParentActivityID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."User" AS "MJUser_LoggedByUserID"
  ON
    a."LoggedByUserID" = "MJUser_LoggedByUserID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Address" AS "mjBizAppsCommonAddress_AddressID"
  ON
    a."AddressID" = "mjBizAppsCommonAddress_AddressID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."ActivitySyncConnection" AS "mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID"
  ON
    a."ActivitySyncConnectionID" = "mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."Artifact" AS "MJArtifact_ArtifactID"
  ON
    a."ArtifactID" = "MJArtifact_ArtifactID"."ID"
LEFT JOIN LATERAL (SELECT * FROM __mj_bizappscommon."fnActivityParentActivityID_GetHierarchyMeta"(a."ID", a."ParentActivityID")) AS "hier_ParentActivityID"
    ON TRUE;

DO $$
DECLARE
    v_meta RECORD;
    v_role TEXT;
BEGIN
    SELECT * INTO v_meta FROM _tmp_act_base_view_meta WHERE view_name = 'vwActivities';
    IF FOUND AND v_meta.reloptions IS NOT NULL AND array_length(v_meta.reloptions, 1) > 0 THEN
        EXECUTE 'ALTER VIEW __mj_bizappscommon."vwActivities" SET (' || array_to_string(v_meta.reloptions, ', ') || ')';
    END IF;
    -- H2/H3: Only apply default SELECT grants on truly fresh installs (NOT FOUND); existing views
    -- already retain their exact implicit or explicit relacl across CREATE OR REPLACE VIEW!
    IF NOT FOUND THEN
        FOREACH v_role IN ARRAY ARRAY['cdp_UI', 'cdp_Developer', 'cdp_Integration'] LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
                EXECUTE format('GRANT SELECT ON __mj_bizappscommon."vwActivities" TO %I', v_role);
            END IF;
        END LOOP;
    END IF;
END $$;

-- ===================== Stored Procedures (Two-Pass Safe Capture, Zero CASCADE, Exact ACLs & View Security Options) =====================

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_fn_meta (
    fn_name TEXT NOT NULL PRIMARY KEY,
    legacy_args TEXT NULL,
    legacy_oid OID NULL,
    needs_drop BOOLEAN NOT NULL DEFAULT FALSE,
    owner_name TEXT NOT NULL,
    has_explicit_acl BOOLEAN NOT NULL DEFAULT FALSE,
    fn_comment TEXT NULL
);
TRUNCATE TABLE _tmp_act_fn_meta;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_fn_exec_grants (
    fn_name TEXT NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_fn_exec_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_dep_views (
    depth INTEGER NOT NULL,
    view_oid OID NOT NULL PRIMARY KEY,
    schema_name TEXT NOT NULL,
    view_name TEXT NOT NULL,
    view_def TEXT NOT NULL,
    reloptions TEXT[] NULL,
    owner_name TEXT NOT NULL,
    has_explicit_acl BOOLEAN NOT NULL DEFAULT FALSE,
    view_comment TEXT NULL
);
TRUNCATE TABLE _tmp_act_dep_views;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_dep_view_grants (
    view_oid OID NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    privilege_type TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_dep_view_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_dep_col_grants (
    view_oid OID NOT NULL,
    attname TEXT NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    privilege_type TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_dep_col_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_dep_col_comments (
    view_oid OID NOT NULL,
    attname TEXT NOT NULL,
    col_comment TEXT NOT NULL
);
DO $$
DECLARE
    v_tbl TEXT;
BEGIN
    FOREACH v_tbl IN ARRAY ARRAY[
        '_tmp_act_fn_meta',
        '_tmp_act_fn_exec_grants',
        '_tmp_act_dep_views',
        '_tmp_act_dep_view_grants',
        '_tmp_act_dep_col_grants',
        '_tmp_act_dep_col_comments'
    ] LOOP
        EXECUTE format('GRANT ALL ON TABLE %I TO %I', v_tbl, current_user);
    END LOOP;
END $$;
TRUNCATE TABLE _tmp_act_dep_col_comments;

DO $$
DECLARE
    v_legacy_act_args CONSTANT TEXT :=
        'uuid, uuid, timestamp with time zone, boolean, timestamp with time zone, ' ||
        'character varying, boolean, text, character varying, character varying, ' ||
        'boolean, character varying, character varying, character varying, ' ||
        'boolean, character varying, boolean, character varying, boolean, character varying, ' ||
        'boolean, uuid, uuid, boolean, character varying, boolean, uuid, ' ||
        'boolean, uuid, boolean, text, boolean, numeric, boolean, uuid, boolean';
    v_new_act_args CONSTANT TEXT :=
        'uuid, uuid, timestamp with time zone, boolean, timestamp with time zone, ' ||
        'character varying, boolean, text, character varying, character varying, ' ||
        'boolean, character varying, character varying, character varying, ' ||
        'boolean, character varying, boolean, character varying, boolean, character varying, ' ||
        'boolean, uuid, uuid, boolean, character varying, boolean, uuid, ' ||
        'boolean, uuid, boolean, text, boolean, numeric, boolean, uuid, boolean, boolean, character varying';
    v_legacy_det_args CONSTANT TEXT :=
        'uuid, uuid, character varying, boolean, character varying, boolean, timestamp with time zone, ' ||
        'character varying, boolean, character varying, boolean, uuid, boolean, uuid, boolean, text, ' ||
        'boolean, numeric, boolean, uuid, boolean, uuid, boolean, text, boolean, uuid';
    v_new_det_args CONSTANT TEXT :=
        'uuid, uuid, character varying, boolean, character varying, boolean, timestamp with time zone, ' ||
        'character varying, boolean, character varying, boolean, uuid, boolean, uuid, boolean, text, ' ||
        'boolean, numeric, boolean, uuid, boolean, uuid, boolean, text, boolean, uuid, boolean, character varying';
    v_entry RECORD;
    v_oid OID;
    v_needs_drop BOOLEAN;
    v_owner TEXT;
    v_has_acl BOOLEAN;
    v_sig REGPROCEDURE;
    v_acl RECORD;
    v_dep RECORD;
    v_unsupported TEXT;
BEGIN
    -- Pass 1: Capture metadata & exact ACLs (incl. grantor provenance) for ALL 4 functions
    -- (matching legacy signature OR already-upgraded signature for idempotent reapplication) BEFORE dropping anything!
    FOR v_entry IN
        SELECT * FROM (VALUES
            ('spCreateActivity', v_legacy_act_args, v_new_act_args),
            ('spUpdateActivity', v_legacy_act_args, v_new_act_args),
            ('spCreateActivitySyncRunDetail', v_legacy_det_args, v_new_det_args),
            ('spUpdateActivitySyncRunDetail', v_legacy_det_args, v_new_det_args)
        ) AS t(fn_name, legacy_args, new_args)
    LOOP
        v_sig := to_regprocedure(format('__mj_bizappscommon.%I(%s)', v_entry.fn_name, v_entry.legacy_args));
        v_needs_drop := TRUE;
        IF v_sig IS NULL THEN
            v_sig := to_regprocedure(format('__mj_bizappscommon.%I(%s)', v_entry.fn_name, v_entry.new_args));
            v_needs_drop := FALSE;
        END IF;
        IF v_sig IS NOT NULL THEN
            v_oid := v_sig::oid;
            SELECT pg_get_userbyid(p.proowner), (p.proacl IS NOT NULL)
            INTO v_owner, v_has_acl
            FROM pg_proc p
            WHERE p.oid = v_oid;

            INSERT INTO _tmp_act_fn_meta (fn_name, legacy_args, legacy_oid, needs_drop, owner_name, has_explicit_acl, fn_comment)
            VALUES (v_entry.fn_name, CASE WHEN v_needs_drop THEN v_entry.legacy_args ELSE NULL END, CASE WHEN v_needs_drop THEN v_oid ELSE NULL END, v_needs_drop, v_owner, v_has_acl, obj_description(v_oid, 'pg_proc'));

            IF v_has_acl THEN
                FOR v_acl IN
                    SELECT
                        pg_get_userbyid(a.grantor) AS grantor,
                        CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(a.grantee) END AS grantee,
                        a.is_grantable
                    FROM pg_proc pp
                    CROSS JOIN LATERAL aclexplode(pp.proacl) AS a
                    WHERE pp.oid = v_oid
                      AND a.privilege_type = 'EXECUTE'
                LOOP
                    INSERT INTO _tmp_act_fn_exec_grants (fn_name, grantor, grantee, is_grantable)
                    VALUES (v_entry.fn_name, v_acl.grantor, v_acl.grantee, v_acl.is_grantable);
                END LOOP;
            END IF;
        END IF;
    END LOOP;

    -- Pass 1b: Inspect COMPLETE dependency graph (single recursive branch via LATERAL — C1/H1/M1!)
    -- across ALL legacy function OIDs to be dropped BEFORE dropping anything!
    WITH RECURSIVE all_deps(classid, objid) AS (
        SELECT
            CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN 'pg_class'::regclass ELSE d.classid END,
            CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN rw.ev_class ELSE d.objid END
        FROM _tmp_act_fn_meta m
        INNER JOIN pg_depend d ON d.refobjid = m.legacy_oid AND d.deptype IN ('n', 'a')
        LEFT JOIN pg_rewrite rw ON d.classid = 'pg_rewrite'::regclass AND rw.oid = d.objid
        WHERE m.needs_drop AND m.legacy_oid IS NOT NULL
        UNION
        SELECT edge.classid, edge.objid
        FROM all_deps ad
        CROSS JOIN LATERAL (
            SELECT
                CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN 'pg_class'::regclass ELSE d.classid END AS classid,
                CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN rw.ev_class ELSE d.objid END AS objid
            FROM pg_depend d
            LEFT JOIN pg_rewrite rw ON d.classid = 'pg_rewrite'::regclass AND rw.oid = d.objid
            WHERE d.refobjid = ad.objid
              AND d.deptype IN ('n', 'a')
              AND NOT (
                  (CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN 'pg_class'::regclass ELSE d.classid END) = ad.classid
                  AND (CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN rw.ev_class ELSE d.objid END) = ad.objid
              )
            UNION ALL
            -- H1: Catch custom non-_RETURN rewrite rules on dependent views (DROP VIEW RESTRICT would destroy them!)
            SELECT 'pg_rewrite'::regclass AS classid, rw.oid AS objid
            FROM pg_rewrite rw
            WHERE ad.classid = 'pg_class'::regclass
              AND rw.ev_class = ad.objid
              AND rw.rulename <> '_RETURN'
            UNION ALL
            -- Catch composite row pg_type of dependent views
            SELECT 'pg_type'::regclass AS classid, t.oid AS objid
            FROM pg_type t
            WHERE ad.classid = 'pg_class'::regclass
              AND t.typrelid = ad.objid
            UNION ALL
            -- M1: Catch composite array pg_type (view[]) of dependent views
            SELECT 'pg_type'::regclass AS classid, t.oid AS objid
            FROM pg_type t
            WHERE ad.classid = 'pg_type'::regclass
              AND t.typelem = ad.objid
        ) AS edge
    )
    SELECT string_agg(
        format('%s (%s)', pg_describe_object(ad.classid, ad.objid, 0), COALESCE(c.relkind::text, ad.classid::regclass::text)),
        ', '
    )
    INTO v_unsupported
    FROM all_deps ad
    LEFT JOIN pg_class c ON ad.classid = 'pg_class'::regclass AND c.oid = ad.objid
    LEFT JOIN pg_type t ON ad.classid = 'pg_type'::regclass AND t.oid = ad.objid
    WHERE NOT (ad.classid = 'pg_class'::regclass AND c.relkind = 'v')
      AND NOT (
          ad.classid = 'pg_type'::regclass AND (
              t.typrelid IN (SELECT objid FROM all_deps WHERE classid = 'pg_class'::regclass)
              OR t.typelem IN (
                  SELECT t2.oid FROM pg_type t2
                  WHERE t2.typrelid IN (SELECT objid FROM all_deps WHERE classid = 'pg_class'::regclass)
              )
          )
      );

    IF v_unsupported IS NOT NULL THEN
        RAISE EXCEPTION 'Refusing destructive replacement of legacy Activity functions: unsupported dependent objects exist (%). Drop or migrate them explicitly before applying this migration.', v_unsupported;
    END IF;

    -- H4: Also refuse if any dependent view references a legacy SETOF RECORD detail function
    SELECT string_agg(format('%I.%I', n.nspname, c.relname), ', ')
    INTO v_unsupported
    FROM _tmp_act_fn_meta m
    INNER JOIN pg_proc p ON p.oid = m.legacy_oid
    INNER JOIN pg_depend d ON d.refobjid = m.legacy_oid AND d.deptype IN ('n', 'a')
    INNER JOIN pg_rewrite rw ON d.classid = 'pg_rewrite'::regclass AND rw.oid = d.objid AND rw.rulename = '_RETURN'
    INNER JOIN pg_class c ON c.oid = rw.ev_class AND c.relkind = 'v'
    INNER JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE m.needs_drop
      AND m.fn_name IN ('spCreateActivitySyncRunDetail', 'spUpdateActivitySyncRunDetail')
      AND p.prorettype = 'record'::regtype
      AND p.proargmodes IS NULL;

    IF v_unsupported IS NOT NULL THEN
        RAISE EXCEPTION 'Refusing replacement of legacy SETOF RECORD ActivitySyncRunDetail functions: dependent views with column definition lists exist (%). Migrate those views first.', v_unsupported;
    END IF;

    -- Capture ALL dependent plain views across ALL 4 functions with exact topological depth, reloptions, relacl, and column attacl!
    FOR v_dep IN
        WITH RECURSIVE dep_views(depth, view_oid) AS (
            SELECT 1, rw.ev_class
            FROM _tmp_act_fn_meta m
            INNER JOIN pg_depend d ON d.refobjid = m.legacy_oid AND d.deptype IN ('n', 'a')
            INNER JOIN pg_rewrite rw ON d.classid = 'pg_rewrite'::regclass AND rw.oid = d.objid AND rw.rulename = '_RETURN'
            INNER JOIN pg_class c ON c.oid = rw.ev_class
            WHERE m.needs_drop AND m.legacy_oid IS NOT NULL AND c.relkind = 'v'
            UNION
            SELECT dv.depth + 1, rw.ev_class
            FROM dep_views dv
            INNER JOIN pg_depend d ON d.refobjid = dv.view_oid AND d.deptype IN ('n', 'a')
            INNER JOIN pg_rewrite rw ON d.classid = 'pg_rewrite'::regclass AND rw.oid = d.objid AND rw.rulename = '_RETURN'
            INNER JOIN pg_class c ON c.oid = rw.ev_class
            WHERE c.relkind = 'v'
              AND rw.ev_class <> dv.view_oid
        )
        SELECT
            MAX(dv.depth) AS depth,
            dv.view_oid,
            n.nspname AS schema_name,
            c.relname AS view_name,
            pg_get_viewdef(dv.view_oid, true) AS view_def,
            c.reloptions AS reloptions,
            pg_get_userbyid(c.relowner) AS owner_name,
            (c.relacl IS NOT NULL) AS has_explicit_acl,
            obj_description(dv.view_oid, 'pg_class') AS view_comment
        FROM dep_views dv
        INNER JOIN pg_class c ON c.oid = dv.view_oid
        INNER JOIN pg_namespace n ON n.oid = c.relnamespace
        GROUP BY dv.view_oid, n.nspname, c.relname, c.reloptions, c.relowner, c.relacl
    LOOP
        INSERT INTO _tmp_act_dep_views (depth, view_oid, schema_name, view_name, view_def, reloptions, owner_name, has_explicit_acl, view_comment)
        VALUES (v_dep.depth, v_dep.view_oid, v_dep.schema_name, v_dep.view_name, v_dep.view_def, v_dep.reloptions, v_dep.owner_name, v_dep.has_explicit_acl, v_dep.view_comment);

        INSERT INTO _tmp_act_dep_col_comments (view_oid, attname, col_comment)
        SELECT v_dep.view_oid, att.attname, col_description(v_dep.view_oid, att.attnum)
        FROM pg_attribute att
        WHERE att.attrelid = v_dep.view_oid
          AND att.attnum > 0
          AND NOT att.attisdropped
          AND col_description(v_dep.view_oid, att.attnum) IS NOT NULL;

        IF v_dep.has_explicit_acl THEN
            FOR v_acl IN
                SELECT
                    pg_get_userbyid(a.grantor) AS grantor,
                    CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(a.grantee) END AS grantee,
                    a.privilege_type,
                    a.is_grantable
                FROM pg_class cc
                CROSS JOIN LATERAL aclexplode(cc.relacl) AS a
                WHERE cc.oid = v_dep.view_oid
            LOOP
                INSERT INTO _tmp_act_dep_view_grants (view_oid, grantor, grantee, privilege_type, is_grantable)
                VALUES (v_dep.view_oid, v_acl.grantor, v_acl.grantee, v_acl.privilege_type, v_acl.is_grantable);
            END LOOP;
        END IF;

        FOR v_acl IN
            SELECT
                att.attname,
                pg_get_userbyid(a.grantor) AS grantor,
                CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE pg_get_userbyid(a.grantee) END AS grantee,
                a.privilege_type,
                a.is_grantable
            FROM pg_attribute att
            CROSS JOIN LATERAL aclexplode(att.attacl) AS a
            WHERE att.attrelid = v_dep.view_oid
              AND att.attnum > 0
              AND NOT att.attisdropped
              AND att.attacl IS NOT NULL
        LOOP
            INSERT INTO _tmp_act_dep_col_grants (view_oid, attname, grantor, grantee, privilege_type, is_grantable)
            VALUES (v_dep.view_oid, v_acl.attname, v_acl.grantor, v_acl.grantee, v_acl.privilege_type, v_acl.is_grantable);
        END LOOP;
    END LOOP;

    -- Pass 2: Drop captured plain views in DESC depth order, then drop ONLY exact legacy function signatures with RESTRICT (ZERO CASCADE)!
    FOR v_dep IN
        SELECT schema_name, view_name
        FROM _tmp_act_dep_views
        ORDER BY depth DESC, schema_name ASC, view_name ASC
    LOOP
        EXECUTE format('DROP VIEW IF EXISTS %I.%I RESTRICT', v_dep.schema_name, v_dep.view_name);
    END LOOP;

    FOR v_entry IN SELECT fn_name, legacy_args FROM _tmp_act_fn_meta WHERE needs_drop AND legacy_args IS NOT NULL LOOP
        EXECUTE format('DROP FUNCTION IF EXISTS __mj_bizappscommon.%I(%s) RESTRICT', v_entry.fn_name, v_entry.legacy_args);
    END LOOP;
END $$;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spCreateActivity"(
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
    IN p_IsAutoReply BOOLEAN DEFAULT NULL,
    IN p_ICalUID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ICalUID VARCHAR(255) DEFAULT NULL
)
RETURNS SETOF __mj_bizappscommon."vwActivities" AS
$$
DECLARE
    p___mj_InsertedID UUID;
BEGIN
    IF p_ID IS NOT NULL THEN
        INSERT INTO __mj_bizappscommon."Activity"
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
                "IsAutoReply",
                "ICalUID"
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
                COALESCE(p_IsAutoReply, FALSE),
                CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '') END
            ) RETURNING "ID" INTO p___mj_InsertedID;
    ELSE
        INSERT INTO __mj_bizappscommon."Activity"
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
                "IsAutoReply",
                "ICalUID"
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
                COALESCE(p_IsAutoReply, FALSE),
                CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '') END
            ) RETURNING "ID" INTO p___mj_InsertedID;
    END IF;

    RETURN QUERY SELECT * FROM __mj_bizappscommon."vwActivities" WHERE "ID" = p___mj_InsertedID;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spUpdateActivity"(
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
    IN p_IsAutoReply BOOLEAN DEFAULT NULL,
    IN p_ICalUID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ICalUID VARCHAR(255) DEFAULT NULL
)
RETURNS SETOF __mj_bizappscommon."vwActivities" AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
    UPDATE
        __mj_bizappscommon."Activity"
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
        "ICalUID" = CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE COALESCE(NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), ''), "ICalUID") END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT * FROM __mj_bizappscommon."vwActivities" WHERE 1=0;
    ELSE
        RETURN QUERY SELECT * FROM __mj_bizappscommon."vwActivities" WHERE "ID" = p_ID;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- ===================== Restore Owners & Exact Signature-Specific Grants (Never Reinstate Withheld Grants) =====================

DO $$
DECLARE
    v_new_args CONSTANT TEXT :=
        'UUID, UUID, TIMESTAMPTZ, BOOLEAN, TIMESTAMPTZ, VARCHAR, BOOLEAN, TEXT, VARCHAR, VARCHAR, ' ||
        'BOOLEAN, VARCHAR, VARCHAR, VARCHAR, BOOLEAN, VARCHAR, BOOLEAN, VARCHAR, BOOLEAN, VARCHAR, ' ||
        'BOOLEAN, UUID, UUID, BOOLEAN, VARCHAR, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, TEXT, ' ||
        'BOOLEAN, NUMERIC, BOOLEAN, UUID, BOOLEAN, BOOLEAN, VARCHAR';
    v_entry RECORD;
    v_meta RECORD;
    v_grant RECORD;
    v_role TEXT;
    v_cur_acl RECORD;
    v_new_oid OID;
    v_found BOOLEAN;
BEGIN
    FOR v_entry IN
        SELECT * FROM (VALUES
            ('spCreateActivity', ARRAY['cdp_UI', 'cdp_Developer', 'cdp_Integration']),
            ('spUpdateActivity', ARRAY['cdp_Developer', 'cdp_Integration'])
        ) AS t(fn_name, std_roles)
    LOOP
        SELECT * INTO v_meta FROM _tmp_act_fn_meta WHERE fn_name = v_entry.fn_name;
        v_found := FOUND;
        IF v_found THEN
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('ALTER FUNCTION __mj_bizappscommon.%I(%s) OWNER TO %I', v_entry.fn_name, v_new_args, v_meta.owner_name);
            END IF;
        END IF;

        -- H2/M2: Strip PUBLIC + ANY creation-time inherited or prior delegated grants cleanly with CASCADE!
        EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM PUBLIC CASCADE', v_entry.fn_name, v_new_args);
        v_new_oid := to_regprocedure(format('__mj_bizappscommon.%I(%s)', v_entry.fn_name, v_new_args))::oid;
        FOR v_cur_acl IN
            SELECT DISTINCT pg_get_userbyid(a.grantee) AS grantee
            FROM pg_proc pp
            CROSS JOIN LATERAL aclexplode(COALESCE(pp.proacl, ARRAY[]::aclitem[])) AS a
            WHERE pp.oid = v_new_oid
              AND a.grantee <> 0
              AND a.grantee <> pp.proowner
        LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_cur_acl.grantee) THEN
                EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM %I CASCADE', v_entry.fn_name, v_new_args, v_cur_acl.grantee);
            END IF;
        END LOOP;

        IF v_found AND v_meta.has_explicit_acl THEN
            -- H2: Unconditionally revoke owner EXECUTE first, then replay exact captured ACL in topological grant-chain order (H3)!
            EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM %I CASCADE', v_entry.fn_name, v_new_args, v_meta.owner_name);
            FOR v_grant IN
                WITH RECURSIVE distinct_grants AS (
                    SELECT grantor, grantee, BOOL_OR(is_grantable) AS is_grantable
                    FROM _tmp_act_fn_exec_grants
                    WHERE fn_name = v_entry.fn_name
                    GROUP BY grantor, grantee
                ),
                grant_tree(grantor, grantee, is_grantable, depth, path) AS (
                    SELECT dg.grantor, dg.grantee, dg.is_grantable, 0, ARRAY[dg.grantor, dg.grantee]
                    FROM distinct_grants dg
                    WHERE dg.grantor = v_meta.owner_name
                    UNION ALL
                    SELECT dg.grantor, dg.grantee, dg.is_grantable, gt.depth + 1, gt.path || dg.grantee
                    FROM grant_tree gt
                    INNER JOIN distinct_grants dg ON dg.grantor = gt.grantee AND gt.is_grantable
                    WHERE NOT (dg.grantee = ANY(gt.path))
                )
                SELECT
                    dg.grantor,
                    dg.grantee,
                    dg.is_grantable,
                    COALESCE(MIN(gt.depth), 999999) AS depth
                FROM distinct_grants dg
                LEFT JOIN grant_tree gt ON gt.grantor = dg.grantor AND gt.grantee = dg.grantee
                GROUP BY dg.grantor, dg.grantee, dg.is_grantable
                ORDER BY COALESCE(MIN(gt.depth), 999999) ASC, dg.is_grantable DESC, dg.grantor ASC, dg.grantee ASC
            LOOP
                DECLARE
                    v_prev_role TEXT := current_user;
                    v_switched BOOLEAN := FALSE;
                BEGIN
                    IF v_grant.grantor <> current_user THEN
                        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_grant.grantor) THEN
                            RAISE EXCEPTION 'Cannot restore EXECUTE grant on __mj_bizappscommon.% from missing grantor role %', v_entry.fn_name, v_grant.grantor;
                        END IF;
                        BEGIN
                            EXECUTE format('SET LOCAL ROLE %I', v_grant.grantor);
                            v_switched := TRUE;
                        EXCEPTION WHEN insufficient_privilege THEN
                            RAISE EXCEPTION 'Cannot restore grant provenance on __mj_bizappscommon.% from grantor %: current role % cannot SET LOCAL ROLE', v_entry.fn_name, v_grant.grantor, current_user;
                        END;
                    END IF;
                    IF v_grant.grantee = 'PUBLIC' THEN
                        EXECUTE format(
                            'GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO PUBLIC%s',
                            v_entry.fn_name,
                            v_new_args,
                            CASE WHEN v_grant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    ELSIF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_grant.grantee) THEN
                        EXECUTE format(
                            'GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I%s',
                            v_entry.fn_name,
                            v_new_args,
                            v_grant.grantee,
                            CASE WHEN v_grant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    END IF;
                    IF v_switched THEN
                        EXECUTE format('SET LOCAL ROLE %I', v_prev_role);
                    END IF;
                END;
            END LOOP;
        ELSIF v_found THEN
            -- M4 + M1: Legacy function existed with implicit default ACL (proacl IS NULL => owner + PUBLIC EXECUTE)
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I', v_entry.fn_name, v_new_args, v_meta.owner_name);
            END IF;
            EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO PUBLIC', v_entry.fn_name, v_new_args);
        ELSE
            -- Fresh install: apply standard MJ role grants
            FOREACH v_role IN ARRAY v_entry.std_roles LOOP
                IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
                    EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I', v_entry.fn_name, v_new_args, v_role);
                END IF;
            END LOOP;
        END IF;
        IF v_found AND v_meta.fn_comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON FUNCTION __mj_bizappscommon.%I(%s) IS %L', v_entry.fn_name, v_new_args, v_meta.fn_comment);
        END IF;
    END LOOP;
END $$;

-- ===================== ActivitySyncRunDetail.ICalUID CodeGen Metadata & Objects (Strictly Additive) =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '873FCBFF-9053-4009-BB53-A495D1C3DAE6'::uuid
           OR ("EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid AND "Name" = 'ICalUID')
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
            '873FCBFF-9053-4009-BB53-A495D1C3DAE6'::uuid,
            'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid,
            COALESCE((SELECT MAX("Sequence") FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid), 0) + 1,
            'ICalUID',
            'iCal UID',
            'Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items.',
            'VARCHAR',
            255,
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

INSERT INTO ${mjSchema}."EntityIndex"
(
    "ID", "EntityID", "Name", "IndexType", "NativeType", "IsUnique",
    "IsPrimaryKey", "IsClustered", "FilterDefinition", "HasExpressions",
    "Source", "Status", "Description"
)
SELECT
    '397D261B-0946-4624-AC12-7FFE650F73D0'::uuid,
    'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid,
    'IX_ActivitySyncRunDetail_ICalUID',
    'BTree',
    'NONCLUSTERED',
    FALSE,
    FALSE,
    FALSE,
    '("ICalUID" IS NOT NULL)',
    FALSE,
    'Database',
    'Active',
    'Filtered index on ActivitySyncRunDetail.ICalUID for O(1) cross-mailbox calendar consent correlation.'
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityIndex"
    WHERE "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid AND "Name" = 'IX_ActivitySyncRunDetail_ICalUID'
);

INSERT INTO ${mjSchema}."EntityIndexField"
    ("ID", "EntityIndexID", "EntityFieldID", "Expression", "Sequence", "Role", "SortDirection")
SELECT
    '5D505607-65D2-422A-86EA-097A63CD6570'::uuid,
    ei."ID",
    ef."ID",
    NULL,
    1,
    'Key',
    'ASC'
FROM ${mjSchema}."EntityIndex" ei
INNER JOIN ${mjSchema}."EntityField" ef
    ON ef."EntityID" = ei."EntityID" AND ef."Name" = 'ICalUID'
WHERE ei."EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34'::uuid
  AND ei."Name" = 'IX_ActivitySyncRunDetail_ICalUID'
  AND ei."Status" = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM ${mjSchema}."EntityIndexField" existingField
      WHERE existingField."EntityIndexID" = ei."ID" AND existingField."Sequence" = 1
  );

DO $$
DECLARE
    v_opts TEXT[];
    v_has_acl BOOLEAN;
BEGIN
    SELECT c.reloptions, (c.relacl IS NOT NULL)
    INTO v_opts, v_has_acl
    FROM pg_class c
    INNER JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = '__mj_bizappscommon'
      AND c.relname = 'vwActivitySyncRunDetails'
      AND c.relkind = 'v';
    IF FOUND THEN
        INSERT INTO _tmp_act_base_view_meta (view_name, reloptions, had_explicit_acl)
        VALUES ('vwActivitySyncRunDetails', v_opts, v_has_acl)
        ON CONFLICT (view_name) DO UPDATE SET reloptions = EXCLUDED.reloptions, had_explicit_acl = EXCLUDED.had_explicit_acl;
    END IF;
END $$;

CREATE OR REPLACE VIEW __mj_bizappscommon."vwActivitySyncRunDetails"
AS SELECT
    a."ID",
    a."ActivitySyncRunID",
    a."ExternalID",
    a."ExternalThreadID",
    a."OccurredAt",
    a."Decision",
    a."DecidedByStage",
    a."ActivitySyncRuleID",
    a."ActivitySyncExclusionID",
    a."Reason",
    a."Confidence",
    a."AIPromptRunID",
    a."ActivityID",
    a."CapturedContent",
    a."EncryptionKeyID",
    a."__mj_CreatedAt",
    a."__mj_UpdatedAt",
    "mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID"."Name" AS "ActivitySyncRule",
    "mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID"."IdentityValue" AS "ActivitySyncExclusion",
    "mjBizAppsCommonActivity_ActivityID"."Title" AS "Activity",
    "MJEncryptionKey_EncryptionKeyID"."Name" AS "EncryptionKey",
    a."ICalUID"
FROM
    __mj_bizappscommon."ActivitySyncRunDetail" AS a
LEFT OUTER JOIN
    __mj_bizappscommon."ActivitySyncRule" AS "mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID"
  ON
    a."ActivitySyncRuleID" = "mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."ActivitySyncExclusion" AS "mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID"
  ON
    a."ActivitySyncExclusionID" = "mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Activity" AS "mjBizAppsCommonActivity_ActivityID"
  ON
    a."ActivityID" = "mjBizAppsCommonActivity_ActivityID"."ID"
LEFT OUTER JOIN
    ${mjSchema}."EncryptionKey" AS "MJEncryptionKey_EncryptionKeyID"
  ON
    a."EncryptionKeyID" = "MJEncryptionKey_EncryptionKeyID"."ID";

DO $$
DECLARE
    v_meta RECORD;
    v_role TEXT;
BEGIN
    SELECT * INTO v_meta FROM _tmp_act_base_view_meta WHERE view_name = 'vwActivitySyncRunDetails';
    IF FOUND AND v_meta.reloptions IS NOT NULL AND array_length(v_meta.reloptions, 1) > 0 THEN
        EXECUTE 'ALTER VIEW __mj_bizappscommon."vwActivitySyncRunDetails" SET (' || array_to_string(v_meta.reloptions, ', ') || ')';
    END IF;
    -- H2/H3: Only apply default SELECT grants on truly fresh installs (NOT FOUND)
    IF NOT FOUND THEN
        FOREACH v_role IN ARRAY ARRAY['cdp_UI', 'cdp_Developer', 'cdp_Integration'] LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
                EXECUTE format('GRANT SELECT ON __mj_bizappscommon."vwActivitySyncRunDetails" TO %I', v_role);
            END IF;
        END LOOP;
    END IF;
END $$;
DROP TABLE IF EXISTS _tmp_act_base_view_meta;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spCreateActivitySyncRunDetail"(
    IN p_ID UUID DEFAULT NULL,
    IN p_ActivitySyncRunID UUID DEFAULT NULL,
    IN p_ExternalID VARCHAR(400) DEFAULT NULL,
    IN p_ExternalThreadID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalThreadID VARCHAR(400) DEFAULT NULL,
    IN p_OccurredAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_OccurredAt TIMESTAMPTZ DEFAULT NULL,
    IN p_Decision VARCHAR(20) DEFAULT NULL,
    IN p_DecidedByStage_Clear BOOLEAN DEFAULT FALSE,
    IN p_DecidedByStage VARCHAR(100) DEFAULT NULL,
    IN p_ActivitySyncRuleID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncRuleID UUID DEFAULT NULL,
    IN p_ActivitySyncExclusionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncExclusionID UUID DEFAULT NULL,
    IN p_Reason_Clear BOOLEAN DEFAULT FALSE,
    IN p_Reason TEXT DEFAULT NULL,
    IN p_Confidence_Clear BOOLEAN DEFAULT FALSE,
    IN p_Confidence NUMERIC(5,4) DEFAULT NULL,
    IN p_AIPromptRunID_Clear BOOLEAN DEFAULT FALSE,
    IN p_AIPromptRunID UUID DEFAULT NULL,
    IN p_ActivityID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivityID UUID DEFAULT NULL,
    IN p_CapturedContent_Clear BOOLEAN DEFAULT FALSE,
    IN p_CapturedContent TEXT DEFAULT NULL,
    IN p_EncryptionKeyID_Clear BOOLEAN DEFAULT FALSE,
    IN p_EncryptionKeyID UUID DEFAULT NULL,
    IN p_ICalUID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ICalUID VARCHAR(255) DEFAULT NULL
)
RETURNS TABLE("ID" UUID, "__mj_CreatedAt" TIMESTAMPTZ, "__mj_UpdatedAt" TIMESTAMPTZ) AS
$$
#variable_conflict use_column
DECLARE
    p___mj_InsertedID UUID;
    v_norm_ical VARCHAR(255) := CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '') END;
BEGIN
    IF p_ID IS NOT NULL THEN
        INSERT INTO __mj_bizappscommon."ActivitySyncRunDetail"
            (
                "ID", "ActivitySyncRunID", "ExternalID", "ExternalThreadID", "OccurredAt",
                "Decision", "DecidedByStage", "ActivitySyncRuleID", "ActivitySyncExclusionID",
                "Reason", "Confidence", "AIPromptRunID", "ActivityID",
                "CapturedContent", "EncryptionKeyID", "ICalUID"
            )
        VALUES
            (
                p_ID, p_ActivitySyncRunID, p_ExternalID,
                CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, NULL) END,
                CASE WHEN p_OccurredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_OccurredAt, NULL) END,
                p_Decision,
                CASE WHEN p_DecidedByStage_Clear = TRUE THEN NULL ELSE COALESCE(p_DecidedByStage, NULL) END,
                CASE WHEN p_ActivitySyncRuleID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncRuleID, NULL) END,
                CASE WHEN p_ActivitySyncExclusionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncExclusionID, NULL) END,
                CASE WHEN p_Reason_Clear = TRUE THEN NULL ELSE COALESCE(p_Reason, NULL) END,
                CASE WHEN p_Confidence_Clear = TRUE THEN NULL ELSE COALESCE(p_Confidence, NULL) END,
                CASE WHEN p_AIPromptRunID_Clear = TRUE THEN NULL ELSE COALESCE(p_AIPromptRunID, NULL) END,
                CASE WHEN p_ActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivityID, NULL) END,
                CASE WHEN p_CapturedContent_Clear = TRUE THEN NULL ELSE COALESCE(p_CapturedContent, NULL) END,
                CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, NULL) END,
                v_norm_ical
            )
        RETURNING "ID" INTO p___mj_InsertedID;
    ELSE
        INSERT INTO __mj_bizappscommon."ActivitySyncRunDetail"
            (
                "ActivitySyncRunID", "ExternalID", "ExternalThreadID", "OccurredAt",
                "Decision", "DecidedByStage", "ActivitySyncRuleID", "ActivitySyncExclusionID",
                "Reason", "Confidence", "AIPromptRunID", "ActivityID",
                "CapturedContent", "EncryptionKeyID", "ICalUID"
            )
        VALUES
            (
                p_ActivitySyncRunID, p_ExternalID,
                CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, NULL) END,
                CASE WHEN p_OccurredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_OccurredAt, NULL) END,
                p_Decision,
                CASE WHEN p_DecidedByStage_Clear = TRUE THEN NULL ELSE COALESCE(p_DecidedByStage, NULL) END,
                CASE WHEN p_ActivitySyncRuleID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncRuleID, NULL) END,
                CASE WHEN p_ActivitySyncExclusionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncExclusionID, NULL) END,
                CASE WHEN p_Reason_Clear = TRUE THEN NULL ELSE COALESCE(p_Reason, NULL) END,
                CASE WHEN p_Confidence_Clear = TRUE THEN NULL ELSE COALESCE(p_Confidence, NULL) END,
                CASE WHEN p_AIPromptRunID_Clear = TRUE THEN NULL ELSE COALESCE(p_AIPromptRunID, NULL) END,
                CASE WHEN p_ActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivityID, NULL) END,
                CASE WHEN p_CapturedContent_Clear = TRUE THEN NULL ELSE COALESCE(p_CapturedContent, NULL) END,
                CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, NULL) END,
                v_norm_ical
            )
        RETURNING "ID" INTO p___mj_InsertedID;
    END IF;

    RETURN QUERY SELECT d."ID", d."__mj_CreatedAt", d."__mj_UpdatedAt"
    FROM __mj_bizappscommon."ActivitySyncRunDetail" AS d
    WHERE d."ID" = p___mj_InsertedID;
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spUpdateActivitySyncRunDetail"(
    IN p_ID UUID,
    IN p_ActivitySyncRunID UUID DEFAULT NULL,
    IN p_ExternalID VARCHAR(400) DEFAULT NULL,
    IN p_ExternalThreadID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ExternalThreadID VARCHAR(400) DEFAULT NULL,
    IN p_OccurredAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_OccurredAt TIMESTAMPTZ DEFAULT NULL,
    IN p_Decision VARCHAR(20) DEFAULT NULL,
    IN p_DecidedByStage_Clear BOOLEAN DEFAULT FALSE,
    IN p_DecidedByStage VARCHAR(100) DEFAULT NULL,
    IN p_ActivitySyncRuleID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncRuleID UUID DEFAULT NULL,
    IN p_ActivitySyncExclusionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivitySyncExclusionID UUID DEFAULT NULL,
    IN p_Reason_Clear BOOLEAN DEFAULT FALSE,
    IN p_Reason TEXT DEFAULT NULL,
    IN p_Confidence_Clear BOOLEAN DEFAULT FALSE,
    IN p_Confidence NUMERIC(5,4) DEFAULT NULL,
    IN p_AIPromptRunID_Clear BOOLEAN DEFAULT FALSE,
    IN p_AIPromptRunID UUID DEFAULT NULL,
    IN p_ActivityID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ActivityID UUID DEFAULT NULL,
    IN p_CapturedContent_Clear BOOLEAN DEFAULT FALSE,
    IN p_CapturedContent TEXT DEFAULT NULL,
    IN p_EncryptionKeyID_Clear BOOLEAN DEFAULT FALSE,
    IN p_EncryptionKeyID UUID DEFAULT NULL,
    IN p_ICalUID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ICalUID VARCHAR(255) DEFAULT NULL
)
RETURNS TABLE("ID" UUID, "__mj_CreatedAt" TIMESTAMPTZ, "__mj_UpdatedAt" TIMESTAMPTZ) AS
$$
#variable_conflict use_column
DECLARE
    _v_row_count INTEGER;
BEGIN
    UPDATE __mj_bizappscommon."ActivitySyncRunDetail"
    SET
        "ActivitySyncRunID" = COALESCE(p_ActivitySyncRunID, "ActivitySyncRunID"),
        "ExternalID" = COALESCE(p_ExternalID, "ExternalID"),
        "ExternalThreadID" = CASE WHEN p_ExternalThreadID_Clear = TRUE THEN NULL ELSE COALESCE(p_ExternalThreadID, "ExternalThreadID") END,
        "OccurredAt" = CASE WHEN p_OccurredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_OccurredAt, "OccurredAt") END,
        "Decision" = COALESCE(p_Decision, "Decision"),
        "DecidedByStage" = CASE WHEN p_DecidedByStage_Clear = TRUE THEN NULL ELSE COALESCE(p_DecidedByStage, "DecidedByStage") END,
        "ActivitySyncRuleID" = CASE WHEN p_ActivitySyncRuleID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncRuleID, "ActivitySyncRuleID") END,
        "ActivitySyncExclusionID" = CASE WHEN p_ActivitySyncExclusionID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivitySyncExclusionID, "ActivitySyncExclusionID") END,
        "Reason" = CASE WHEN p_Reason_Clear = TRUE THEN NULL ELSE COALESCE(p_Reason, "Reason") END,
        "Confidence" = CASE WHEN p_Confidence_Clear = TRUE THEN NULL ELSE COALESCE(p_Confidence, "Confidence") END,
        "AIPromptRunID" = CASE WHEN p_AIPromptRunID_Clear = TRUE THEN NULL ELSE COALESCE(p_AIPromptRunID, "AIPromptRunID") END,
        "ActivityID" = CASE WHEN p_ActivityID_Clear = TRUE THEN NULL ELSE COALESCE(p_ActivityID, "ActivityID") END,
        "CapturedContent" = CASE WHEN p_CapturedContent_Clear = TRUE THEN NULL ELSE COALESCE(p_CapturedContent, "CapturedContent") END,
        "EncryptionKeyID" = CASE WHEN p_EncryptionKeyID_Clear = TRUE THEN NULL ELSE COALESCE(p_EncryptionKeyID, "EncryptionKeyID") END,
        "ICalUID" = CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE COALESCE(NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), ''), "ICalUID") END,
        "__mj_UpdatedAt" = NOW()
    WHERE "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT d."ID", d."__mj_CreatedAt", d."__mj_UpdatedAt"
        FROM __mj_bizappscommon."ActivitySyncRunDetail" AS d
        WHERE 1=0;
    ELSE
        RETURN QUERY SELECT d."ID", d."__mj_CreatedAt", d."__mj_UpdatedAt"
        FROM __mj_bizappscommon."ActivitySyncRunDetail" AS d
        WHERE d."ID" = p_ID;
    END IF;
END;
$$ LANGUAGE plpgsql;

DO $$
DECLARE
    v_detail_args CONSTANT TEXT :=
        'UUID, UUID, VARCHAR, BOOLEAN, VARCHAR, BOOLEAN, TIMESTAMPTZ, VARCHAR, BOOLEAN, VARCHAR, ' ||
        'BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, TEXT, BOOLEAN, NUMERIC, BOOLEAN, UUID, ' ||
        'BOOLEAN, UUID, BOOLEAN, TEXT, BOOLEAN, UUID, BOOLEAN, VARCHAR';
    v_entry RECORD;
    v_meta RECORD;
    v_grant RECORD;
    v_role TEXT;
    v_cur_acl RECORD;
    v_new_oid OID;
    v_found BOOLEAN;
    v_dep RECORD;
    v_vgrant RECORD;
    v_cgrant RECORD;
    v_opts TEXT;
BEGIN
    FOR v_entry IN
        SELECT * FROM (VALUES
            ('spCreateActivitySyncRunDetail', ARRAY['cdp_Developer', 'cdp_Integration']),
            ('spUpdateActivitySyncRunDetail', ARRAY['cdp_Developer'])
        ) AS t(fn_name, std_roles)
    LOOP
        SELECT * INTO v_meta FROM _tmp_act_fn_meta WHERE fn_name = v_entry.fn_name;
        v_found := FOUND;
        IF v_found THEN
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('ALTER FUNCTION __mj_bizappscommon.%I(%s) OWNER TO %I', v_entry.fn_name, v_detail_args, v_meta.owner_name);
            END IF;
        END IF;

        -- H2/M2: Strip PUBLIC + ANY creation-time inherited or prior delegated grants cleanly with CASCADE!
        EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM PUBLIC CASCADE', v_entry.fn_name, v_detail_args);
        v_new_oid := to_regprocedure(format('__mj_bizappscommon.%I(%s)', v_entry.fn_name, v_detail_args))::oid;
        FOR v_cur_acl IN
            SELECT DISTINCT pg_get_userbyid(a.grantee) AS grantee
            FROM pg_proc pp
            CROSS JOIN LATERAL aclexplode(COALESCE(pp.proacl, ARRAY[]::aclitem[])) AS a
            WHERE pp.oid = v_new_oid
              AND a.grantee <> 0
              AND a.grantee <> pp.proowner
        LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_cur_acl.grantee) THEN
                EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM %I CASCADE', v_entry.fn_name, v_detail_args, v_cur_acl.grantee);
            END IF;
        END LOOP;

        IF v_found AND v_meta.has_explicit_acl THEN
            EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM %I CASCADE', v_entry.fn_name, v_detail_args, v_meta.owner_name);
            FOR v_grant IN
                WITH RECURSIVE distinct_grants AS (
                    SELECT grantor, grantee, BOOL_OR(is_grantable) AS is_grantable
                    FROM _tmp_act_fn_exec_grants
                    WHERE fn_name = v_entry.fn_name
                    GROUP BY grantor, grantee
                ),
                grant_tree(grantor, grantee, is_grantable, depth, path) AS (
                    SELECT dg.grantor, dg.grantee, dg.is_grantable, 0, ARRAY[dg.grantor, dg.grantee]
                    FROM distinct_grants dg
                    WHERE dg.grantor = v_meta.owner_name
                    UNION ALL
                    SELECT dg.grantor, dg.grantee, dg.is_grantable, gt.depth + 1, gt.path || dg.grantee
                    FROM grant_tree gt
                    INNER JOIN distinct_grants dg ON dg.grantor = gt.grantee AND gt.is_grantable
                    WHERE NOT (dg.grantee = ANY(gt.path))
                )
                SELECT
                    dg.grantor,
                    dg.grantee,
                    dg.is_grantable,
                    COALESCE(MIN(gt.depth), 999999) AS depth
                FROM distinct_grants dg
                LEFT JOIN grant_tree gt ON gt.grantor = dg.grantor AND gt.grantee = dg.grantee
                GROUP BY dg.grantor, dg.grantee, dg.is_grantable
                ORDER BY COALESCE(MIN(gt.depth), 999999) ASC, dg.is_grantable DESC, dg.grantor ASC, dg.grantee ASC
            LOOP
                DECLARE
                    v_prev_role TEXT := current_user;
                    v_switched BOOLEAN := FALSE;
                BEGIN
                    IF v_grant.grantor <> current_user THEN
                        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_grant.grantor) THEN
                            RAISE EXCEPTION 'Cannot restore EXECUTE grant on __mj_bizappscommon.% from missing grantor role %', v_entry.fn_name, v_grant.grantor;
                        END IF;
                        BEGIN
                            EXECUTE format('SET LOCAL ROLE %I', v_grant.grantor);
                            v_switched := TRUE;
                        EXCEPTION WHEN insufficient_privilege THEN
                            RAISE EXCEPTION 'Cannot restore grant provenance on __mj_bizappscommon.% from grantor %: current role % cannot SET LOCAL ROLE', v_entry.fn_name, v_grant.grantor, current_user;
                        END;
                    END IF;
                    IF v_grant.grantee = 'PUBLIC' THEN
                        EXECUTE format(
                            'GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO PUBLIC%s',
                            v_entry.fn_name,
                            v_detail_args,
                            CASE WHEN v_grant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    ELSIF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_grant.grantee) THEN
                        EXECUTE format(
                            'GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I%s',
                            v_entry.fn_name,
                            v_detail_args,
                            v_grant.grantee,
                            CASE WHEN v_grant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    END IF;
                    IF v_switched THEN
                        EXECUTE format('SET LOCAL ROLE %I', v_prev_role);
                    END IF;
                END;
            END LOOP;
        ELSIF v_found THEN
            -- M4 + M1: Legacy function existed with implicit default ACL (proacl IS NULL => owner + PUBLIC EXECUTE)
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I', v_entry.fn_name, v_detail_args, v_meta.owner_name);
            END IF;
            EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO PUBLIC', v_entry.fn_name, v_detail_args);
        ELSE
            FOREACH v_role IN ARRAY v_entry.std_roles LOOP
                IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
                    EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I', v_entry.fn_name, v_detail_args, v_role);
                END IF;
            END LOOP;
        END IF;
        IF v_found AND v_meta.fn_comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON FUNCTION __mj_bizappscommon.%I(%s) IS %L', v_entry.fn_name, v_detail_args, v_meta.fn_comment);
        END IF;
    END LOOP;

    -- Pass 5: Restore ALL captured plain views in ASC depth order with reloptions, owner, exact relacl, column attacl & comments!
    FOR v_dep IN
        SELECT view_oid, schema_name, view_name, view_def, reloptions, owner_name, has_explicit_acl, view_comment
        FROM _tmp_act_dep_views
        ORDER BY depth ASC, schema_name ASC, view_name ASC
    LOOP
        v_opts := CASE
            WHEN v_dep.reloptions IS NOT NULL AND array_length(v_dep.reloptions, 1) > 0
                THEN ' WITH (' || array_to_string(v_dep.reloptions, ', ') || ')'
            ELSE ''
        END;
        EXECUTE format('CREATE OR REPLACE VIEW %I.%I%s AS %s', v_dep.schema_name, v_dep.view_name, v_opts, v_dep.view_def);
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_dep.owner_name) THEN
            EXECUTE format('ALTER VIEW %I.%I OWNER TO %I', v_dep.schema_name, v_dep.view_name, v_dep.owner_name);
        END IF;

        -- H2: ALWAYS strip PUBLIC + creation-time inherited ALTER DEFAULT PRIVILEGES grants on EVERY recreated view
        -- (even when legacy view had relacl IS NULL, so default privileges never leak onto implicit-ACL views!)
        EXECUTE format('REVOKE ALL ON %I.%I FROM PUBLIC CASCADE', v_dep.schema_name, v_dep.view_name);
        FOR v_cur_acl IN
            SELECT DISTINCT pg_get_userbyid(a.grantee) AS grantee
            FROM pg_class cc
            INNER JOIN pg_namespace nn ON nn.oid = cc.relnamespace
            CROSS JOIN LATERAL aclexplode(COALESCE(cc.relacl, ARRAY[]::aclitem[])) AS a
            WHERE nn.nspname = v_dep.schema_name
              AND cc.relname = v_dep.view_name
              AND a.grantee <> 0
              AND a.grantee <> cc.relowner
        LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_cur_acl.grantee) THEN
                EXECUTE format('REVOKE ALL ON %I.%I FROM %I CASCADE', v_dep.schema_name, v_dep.view_name, v_cur_acl.grantee);
            END IF;
        END LOOP;

        IF v_dep.has_explicit_acl THEN
            -- H2: Unconditionally revoke ALL privileges from owner first so partial owner revocations (e.g. SELECT only) stay revoked!
            EXECUTE format('REVOKE ALL ON %I.%I FROM %I CASCADE', v_dep.schema_name, v_dep.view_name, v_dep.owner_name);
            FOR v_vgrant IN
                WITH RECURSIVE distinct_vgrants AS (
                    SELECT grantor, grantee, privilege_type, BOOL_OR(is_grantable) AS is_grantable
                    FROM _tmp_act_dep_view_grants
                    WHERE view_oid = v_dep.view_oid
                    GROUP BY grantor, grantee, privilege_type
                ),
                vgrant_tree(grantor, grantee, privilege_type, is_grantable, depth, path) AS (
                    SELECT dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable, 0, ARRAY[dg.grantor, dg.grantee]
                    FROM distinct_vgrants dg
                    WHERE dg.grantor = v_dep.owner_name
                    UNION ALL
                    SELECT dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable, gt.depth + 1, gt.path || dg.grantee
                    FROM vgrant_tree gt
                    INNER JOIN distinct_vgrants dg
                        ON dg.privilege_type = gt.privilege_type
                       AND dg.grantor = gt.grantee
                       AND gt.is_grantable
                    WHERE NOT (dg.grantee = ANY(gt.path))
                )
                SELECT
                    dg.grantor,
                    dg.grantee,
                    dg.privilege_type,
                    dg.is_grantable,
                    COALESCE(MIN(gt.depth), 999999) AS depth
                FROM distinct_vgrants dg
                LEFT JOIN vgrant_tree gt
                    ON gt.grantor = dg.grantor
                   AND gt.grantee = dg.grantee
                   AND gt.privilege_type = dg.privilege_type
                GROUP BY dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable
                ORDER BY COALESCE(MIN(gt.depth), 999999) ASC, dg.is_grantable DESC, dg.grantor ASC, dg.grantee ASC, dg.privilege_type ASC
            LOOP
                DECLARE
                    v_prev_role TEXT := current_user;
                    v_switched BOOLEAN := FALSE;
                BEGIN
                    IF v_vgrant.grantor <> current_user THEN
                        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_vgrant.grantor) THEN
                            RAISE EXCEPTION 'Cannot restore % grant on %.% from missing grantor role %', v_vgrant.privilege_type, v_dep.schema_name, v_dep.view_name, v_vgrant.grantor;
                        END IF;
                        BEGIN
                            EXECUTE format('SET LOCAL ROLE %I', v_vgrant.grantor);
                            v_switched := TRUE;
                        EXCEPTION WHEN insufficient_privilege THEN
                            RAISE EXCEPTION 'Cannot restore view grant provenance on %.% from grantor %: current role % cannot SET LOCAL ROLE', v_dep.schema_name, v_dep.view_name, v_vgrant.grantor, current_user;
                        END;
                    END IF;
                    IF v_vgrant.grantee = 'PUBLIC' THEN
                        EXECUTE format(
                            'GRANT %s ON %I.%I TO PUBLIC%s',
                            v_vgrant.privilege_type,
                            v_dep.schema_name,
                            v_dep.view_name,
                            CASE WHEN v_vgrant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    ELSIF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_vgrant.grantee) THEN
                        EXECUTE format(
                            'GRANT %s ON %I.%I TO %I%s',
                            v_vgrant.privilege_type,
                            v_dep.schema_name,
                            v_dep.view_name,
                            v_vgrant.grantee,
                            CASE WHEN v_vgrant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                        );
                    END IF;
                    IF v_switched THEN
                        EXECUTE format('SET LOCAL ROLE %I', v_prev_role);
                    END IF;
                END;
            END LOOP;
        ELSE
            -- M1: Restore implicit owner privilege baseline independently of restrictive creation-time ALTER DEFAULT PRIVILEGES!
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_dep.owner_name) THEN
                EXECUTE format('GRANT ALL ON %I.%I TO %I', v_dep.schema_name, v_dep.view_name, v_dep.owner_name);
            END IF;
        END IF;
        FOR v_cgrant IN
            WITH RECURSIVE distinct_cgrants AS (
                SELECT attname, grantor, grantee, privilege_type, BOOL_OR(is_grantable) AS is_grantable
                FROM _tmp_act_dep_col_grants
                WHERE view_oid = v_dep.view_oid
                GROUP BY attname, grantor, grantee, privilege_type
            ),
            cgrant_tree(attname, grantor, grantee, privilege_type, is_grantable, depth, path) AS (
                SELECT dg.attname, dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable, 0, ARRAY[dg.grantor, dg.grantee]
                FROM distinct_cgrants dg
                WHERE dg.grantor = v_dep.owner_name
                   OR EXISTS (
                       SELECT 1 FROM _tmp_act_dep_view_grants vg
                       WHERE vg.view_oid = v_dep.view_oid
                         AND vg.grantee = dg.grantor
                         AND vg.privilege_type = dg.privilege_type
                         AND vg.is_grantable
                   )
                UNION ALL
                SELECT dg.attname, dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable, gt.depth + 1, gt.path || dg.grantee
                FROM cgrant_tree gt
                INNER JOIN distinct_cgrants dg
                    ON dg.attname = gt.attname
                   AND dg.privilege_type = gt.privilege_type
                   AND dg.grantor = gt.grantee
                   AND gt.is_grantable
                WHERE NOT (dg.grantee = ANY(gt.path))
            )
            SELECT
                dg.attname,
                dg.grantor,
                dg.grantee,
                dg.privilege_type,
                dg.is_grantable,
                COALESCE(MIN(gt.depth), 999999) AS depth
            FROM distinct_cgrants dg
            LEFT JOIN cgrant_tree gt
                ON gt.attname = dg.attname
               AND gt.grantor = dg.grantor
               AND gt.grantee = dg.grantee
               AND gt.privilege_type = dg.privilege_type
            GROUP BY dg.attname, dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable
            ORDER BY COALESCE(MIN(gt.depth), 999999) ASC, dg.is_grantable DESC, dg.grantor ASC, dg.grantee ASC, dg.attname ASC, dg.privilege_type ASC
        LOOP
            DECLARE
                v_prev_role TEXT := current_user;
                v_switched BOOLEAN := FALSE;
            BEGIN
                IF v_cgrant.grantor <> current_user THEN
                    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_cgrant.grantor) THEN
                        RAISE EXCEPTION 'Cannot restore column grant on %.%.% from missing grantor role %', v_dep.schema_name, v_dep.view_name, v_cgrant.attname, v_cgrant.grantor;
                    END IF;
                    BEGIN
                        EXECUTE format('SET LOCAL ROLE %I', v_cgrant.grantor);
                        v_switched := TRUE;
                    EXCEPTION WHEN insufficient_privilege THEN
                        RAISE EXCEPTION 'Cannot restore column grant provenance on %.%.% from grantor %: current role % cannot SET LOCAL ROLE', v_dep.schema_name, v_dep.view_name, v_cgrant.attname, v_cgrant.grantor, current_user;
                    END;
                END IF;
                IF v_cgrant.grantee = 'PUBLIC' THEN
                    EXECUTE format(
                        'GRANT %s (%I) ON %I.%I TO PUBLIC%s',
                        v_cgrant.privilege_type,
                        v_cgrant.attname,
                        v_dep.schema_name,
                        v_dep.view_name,
                        CASE WHEN v_cgrant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                    );
                ELSIF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_cgrant.grantee) THEN
                    EXECUTE format(
                        'GRANT %s (%I) ON %I.%I TO %I%s',
                        v_cgrant.privilege_type,
                        v_cgrant.attname,
                        v_dep.schema_name,
                        v_dep.view_name,
                        v_cgrant.grantee,
                        CASE WHEN v_cgrant.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
                    );
                END IF;
                IF v_switched THEN
                    EXECUTE format('SET LOCAL ROLE %I', v_prev_role);
                END IF;
            END;
        END LOOP;
        -- L1: Restore captured dependent view & column comments
        IF v_dep.view_comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON VIEW %I.%I IS %L', v_dep.schema_name, v_dep.view_name, v_dep.view_comment);
        END IF;
        FOR v_cur_acl IN
            SELECT attname, col_comment
            FROM _tmp_act_dep_col_comments
            WHERE view_oid = v_dep.view_oid
        LOOP
            EXECUTE format('COMMENT ON COLUMN %I.%I.%I IS %L', v_dep.schema_name, v_dep.view_name, v_cur_acl.attname, v_cur_acl.col_comment);
        END LOOP;
    END LOOP;
END $$;

DROP TABLE IF EXISTS _tmp_act_fn_meta;
DROP TABLE IF EXISTS _tmp_act_fn_exec_grants;
DROP TABLE IF EXISTS _tmp_act_dep_views;
DROP TABLE IF EXISTS _tmp_act_dep_view_grants;
DROP TABLE IF EXISTS _tmp_act_dep_col_grants;
DROP TABLE IF EXISTS _tmp_act_dep_col_comments;

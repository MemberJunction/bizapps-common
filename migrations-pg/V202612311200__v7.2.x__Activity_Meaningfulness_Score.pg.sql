-- =============================================================================
-- PostgreSQL counterpart of V202612311200__v7.2.x__Activity_Meaningfulness_Score.sql
-- Description: Add additive MeaningfulnessScore NUMERIC(3, 2) NULL (bounded 0..5
--              via CK_Activity_MeaningfulnessScore), MeaningfulnessScoredAt
--              TIMESTAMPTZ NULL, and MeaningfulnessReason VARCHAR(250) NULL
--              (strictly non-PII/non-content structural summary) to Activity,
--              register EntityField metadata, refresh vwActivities in-place
--              (zero CASCADE drops), and replace only the exact 38-parameter
--              legacy spCreateActivity / spUpdateActivity signatures while
--              preserving owners, dependent views, unrelated overloads, and ACLs.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

-- ===================== DDL: Table Columns & CHECK Constraint =====================

ALTER TABLE __mj_bizappscommon."Activity"
    ADD COLUMN IF NOT EXISTS "MeaningfulnessScore" NUMERIC(3, 2) NULL,
    ADD COLUMN IF NOT EXISTS "MeaningfulnessScoredAt" TIMESTAMPTZ NULL,
    ADD COLUMN IF NOT EXISTS "MeaningfulnessReason" VARCHAR(250) NULL;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_constraint c
        INNER JOIN pg_class r ON r.oid = c.conrelid
        INNER JOIN pg_namespace n ON n.oid = r.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND r.relname = 'Activity'
          AND c.conname = 'CK_Activity_MeaningfulnessScore'
    ) THEN
        ALTER TABLE __mj_bizappscommon."Activity"
            ADD CONSTRAINT "CK_Activity_MeaningfulnessScore"
            CHECK ("MeaningfulnessScore" IS NULL OR ("MeaningfulnessScore" >= 0.00 AND "MeaningfulnessScore" <= 5.00));
    END IF;
END $$;

COMMENT ON COLUMN __mj_bizappscommon."Activity"."MeaningfulnessScore" IS
    'Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline.';

COMMENT ON COLUMN __mj_bizappscommon."Activity"."MeaningfulnessScoredAt" IS
    'UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored.';

COMMENT ON COLUMN __mj_bizappscommon."Activity"."MeaningfulnessReason" IS
    'Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. "Project meeting with 4 participants" or "Automated scheduling confirmation"). Must never copy private message bodies, email addresses, or personal data.';

-- ===================== Metadata: EntityFields =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '25935E12-5F22-46AB-96E2-299445F3C306'::uuid
           OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid AND "Name" = 'MeaningfulnessScore')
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
            '25935E12-5F22-46AB-96E2-299445F3C306'::uuid,
            '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid),
            'MeaningfulnessScore',
            'Meaningfulness Score',
            'Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline.',
            'NUMERIC',
            5,
            3,
            2,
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

    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '04D0FD95-BE63-475D-AFAE-7C7075A20DA9'::uuid
           OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid AND "Name" = 'MeaningfulnessScoredAt')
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
            '04D0FD95-BE63-475D-AFAE-7C7075A20DA9'::uuid,
            '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid),
            'MeaningfulnessScoredAt',
            'Meaningfulness Scored At',
            'UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored.',
            'TIMESTAMPTZ',
            8,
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

    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB'::uuid
           OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid AND "Name" = 'MeaningfulnessReason')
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
            '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB'::uuid,
            '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid),
            'MeaningfulnessReason',
            'Meaningfulness Reason',
            'Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. "Project meeting with 4 participants" or "Automated scheduling confirmation"). Must never copy private message bodies, email addresses, or personal data.',
            'VARCHAR',
            250,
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

-- ===================== View (In-place CREATE OR REPLACE VIEW — Preserve reloptions & Existing ACLs) =====================

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_view_meta (
    view_name TEXT PRIMARY KEY,
    reloptions TEXT[] NULL,
    had_explicit_acl BOOLEAN NOT NULL DEFAULT FALSE
);
DO $$ BEGIN EXECUTE format('GRANT ALL ON TABLE _tmp_act_mf_view_meta TO %I', current_user); END $$;
TRUNCATE TABLE _tmp_act_mf_view_meta;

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
        INSERT INTO _tmp_act_mf_view_meta (view_name, reloptions, had_explicit_acl)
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
    a."ICalUID",
    a."MeaningfulnessScore",
    a."MeaningfulnessScoredAt",
    a."MeaningfulnessReason"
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
    SELECT * INTO v_meta FROM _tmp_act_mf_view_meta WHERE view_name = 'vwActivities';
    IF FOUND AND v_meta.reloptions IS NOT NULL AND array_length(v_meta.reloptions, 1) > 0 THEN
        EXECUTE 'ALTER VIEW __mj_bizappscommon."vwActivities" SET (' || array_to_string(v_meta.reloptions, ', ') || ')';
    END IF;
    IF NOT FOUND THEN
        FOREACH v_role IN ARRAY ARRAY['cdp_UI', 'cdp_Developer', 'cdp_Integration'] LOOP
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
                EXECUTE format('GRANT SELECT ON __mj_bizappscommon."vwActivities" TO %I', v_role);
            END IF;
        END LOOP;
    END IF;
END $$;
DROP TABLE IF EXISTS _tmp_act_mf_view_meta;

-- ===================== Stored Procedures (Two-Pass Safe Capture, Zero CASCADE, Exact ACLs) =====================

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_fn_meta (
    fn_name TEXT NOT NULL PRIMARY KEY,
    legacy_args TEXT NULL,
    legacy_oid OID NULL,
    needs_drop BOOLEAN NOT NULL DEFAULT FALSE,
    owner_name TEXT NOT NULL,
    has_explicit_acl BOOLEAN NOT NULL DEFAULT FALSE,
    fn_comment TEXT NULL
);
TRUNCATE TABLE _tmp_act_mf_fn_meta;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_fn_exec_grants (
    fn_name TEXT NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_mf_fn_exec_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_dep_views (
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
TRUNCATE TABLE _tmp_act_mf_dep_views;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_dep_view_grants (
    view_oid OID NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    privilege_type TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_mf_dep_view_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_dep_col_grants (
    view_oid OID NOT NULL,
    attname TEXT NOT NULL,
    grantor TEXT NOT NULL,
    grantee TEXT NOT NULL,
    privilege_type TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
);
TRUNCATE TABLE _tmp_act_mf_dep_col_grants;

CREATE TEMP TABLE IF NOT EXISTS _tmp_act_mf_dep_col_comments (
    view_oid OID NOT NULL,
    attname TEXT NOT NULL,
    col_comment TEXT NOT NULL
);
DO $$
DECLARE
    v_tbl TEXT;
BEGIN
    FOREACH v_tbl IN ARRAY ARRAY[
        '_tmp_act_mf_fn_meta',
        '_tmp_act_mf_fn_exec_grants',
        '_tmp_act_mf_dep_views',
        '_tmp_act_mf_dep_view_grants',
        '_tmp_act_mf_dep_col_grants',
        '_tmp_act_mf_dep_col_comments'
    ] LOOP
        EXECUTE format('GRANT ALL ON TABLE %I TO %I', v_tbl, current_user);
    END LOOP;
END $$;
TRUNCATE TABLE _tmp_act_mf_dep_col_comments;

DO $$
DECLARE
    v_legacy_act_args CONSTANT TEXT :=
        'uuid, uuid, timestamp with time zone, boolean, timestamp with time zone, ' ||
        'character varying, boolean, text, character varying, character varying, ' ||
        'boolean, character varying, character varying, character varying, ' ||
        'boolean, character varying, boolean, character varying, boolean, character varying, ' ||
        'boolean, uuid, uuid, boolean, character varying, boolean, uuid, ' ||
        'boolean, uuid, boolean, text, boolean, numeric, boolean, uuid, boolean, boolean, character varying';
    v_new_act_args CONSTANT TEXT :=
        'uuid, uuid, timestamp with time zone, boolean, timestamp with time zone, ' ||
        'character varying, boolean, text, character varying, character varying, ' ||
        'boolean, character varying, character varying, character varying, ' ||
        'boolean, character varying, boolean, character varying, boolean, character varying, ' ||
        'boolean, uuid, uuid, boolean, character varying, boolean, uuid, ' ||
        'boolean, uuid, boolean, text, boolean, numeric, boolean, uuid, boolean, boolean, character varying, ' ||
        'boolean, numeric, boolean, timestamp with time zone, boolean, character varying';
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
    FOR v_entry IN
        SELECT * FROM (VALUES
            ('spCreateActivity', v_legacy_act_args, v_new_act_args),
            ('spUpdateActivity', v_legacy_act_args, v_new_act_args)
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

            INSERT INTO _tmp_act_mf_fn_meta (fn_name, legacy_args, legacy_oid, needs_drop, owner_name, has_explicit_acl, fn_comment)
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
                    INSERT INTO _tmp_act_mf_fn_exec_grants (fn_name, grantor, grantee, is_grantable)
                    VALUES (v_entry.fn_name, v_acl.grantor, v_acl.grantee, v_acl.is_grantable);
                END LOOP;
            END IF;
        END IF;
    END LOOP;

    WITH RECURSIVE all_deps(classid, objid) AS (
        SELECT
            CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN 'pg_class'::regclass ELSE d.classid END,
            CASE WHEN d.classid = 'pg_rewrite'::regclass AND rw.rulename = '_RETURN' THEN rw.ev_class ELSE d.objid END
        FROM _tmp_act_mf_fn_meta m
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
            SELECT 'pg_rewrite'::regclass AS classid, rw.oid AS objid
            FROM pg_rewrite rw
            WHERE ad.classid = 'pg_class'::regclass
              AND rw.ev_class = ad.objid
              AND rw.rulename <> '_RETURN'
            UNION ALL
            SELECT 'pg_type'::regclass AS classid, t.oid AS objid
            FROM pg_type t
            WHERE ad.classid = 'pg_class'::regclass
              AND t.typrelid = ad.objid
            UNION ALL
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

    FOR v_dep IN
        WITH RECURSIVE dep_views(depth, view_oid) AS (
            SELECT 1, rw.ev_class
            FROM _tmp_act_mf_fn_meta m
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
        INSERT INTO _tmp_act_mf_dep_views (depth, view_oid, schema_name, view_name, view_def, reloptions, owner_name, has_explicit_acl, view_comment)
        VALUES (v_dep.depth, v_dep.view_oid, v_dep.schema_name, v_dep.view_name, v_dep.view_def, v_dep.reloptions, v_dep.owner_name, v_dep.has_explicit_acl, v_dep.view_comment);

        INSERT INTO _tmp_act_mf_dep_col_comments (view_oid, attname, col_comment)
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
                INSERT INTO _tmp_act_mf_dep_view_grants (view_oid, grantor, grantee, privilege_type, is_grantable)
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
            INSERT INTO _tmp_act_mf_dep_col_grants (view_oid, attname, grantor, grantee, privilege_type, is_grantable)
            VALUES (v_dep.view_oid, v_acl.attname, v_acl.grantor, v_acl.grantee, v_acl.privilege_type, v_acl.is_grantable);
        END LOOP;
    END LOOP;

    FOR v_dep IN
        SELECT schema_name, view_name
        FROM _tmp_act_mf_dep_views
        ORDER BY depth DESC, schema_name ASC, view_name ASC
    LOOP
        EXECUTE format('DROP VIEW IF EXISTS %I.%I RESTRICT', v_dep.schema_name, v_dep.view_name);
    END LOOP;

    FOR v_entry IN SELECT fn_name, legacy_args FROM _tmp_act_mf_fn_meta WHERE needs_drop AND legacy_args IS NOT NULL LOOP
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
    IN p_ICalUID VARCHAR(255) DEFAULT NULL,
    IN p_MeaningfulnessScore_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessScore NUMERIC(3,2) DEFAULT NULL,
    IN p_MeaningfulnessScoredAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessScoredAt TIMESTAMPTZ DEFAULT NULL,
    IN p_MeaningfulnessReason_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessReason VARCHAR(250) DEFAULT NULL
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
                "ICalUID",
                "MeaningfulnessScore",
                "MeaningfulnessScoredAt",
                "MeaningfulnessReason"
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
                CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '') END,
                CASE WHEN p_MeaningfulnessScore_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScore, NULL) END,
                CASE WHEN p_MeaningfulnessScoredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScoredAt, NULL) END,
                CASE WHEN p_MeaningfulnessReason_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessReason, NULL) END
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
                "ICalUID",
                "MeaningfulnessScore",
                "MeaningfulnessScoredAt",
                "MeaningfulnessReason"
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
                CASE WHEN p_ICalUID_Clear = TRUE THEN NULL ELSE NULLIF(translate(btrim(p_ICalUID, E' \t\r\n'), 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), '') END,
                CASE WHEN p_MeaningfulnessScore_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScore, NULL) END,
                CASE WHEN p_MeaningfulnessScoredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScoredAt, NULL) END,
                CASE WHEN p_MeaningfulnessReason_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessReason, NULL) END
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
    IN p_ICalUID VARCHAR(255) DEFAULT NULL,
    IN p_MeaningfulnessScore_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessScore NUMERIC(3,2) DEFAULT NULL,
    IN p_MeaningfulnessScoredAt_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessScoredAt TIMESTAMPTZ DEFAULT NULL,
    IN p_MeaningfulnessReason_Clear BOOLEAN DEFAULT FALSE,
    IN p_MeaningfulnessReason VARCHAR(250) DEFAULT NULL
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
        "MeaningfulnessScore" = CASE WHEN p_MeaningfulnessScore_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScore, "MeaningfulnessScore") END,
        "MeaningfulnessScoredAt" = CASE WHEN p_MeaningfulnessScoredAt_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessScoredAt, "MeaningfulnessScoredAt") END,
        "MeaningfulnessReason" = CASE WHEN p_MeaningfulnessReason_Clear = TRUE THEN NULL ELSE COALESCE(p_MeaningfulnessReason, "MeaningfulnessReason") END,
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

-- ===================== Restore Owners, Exact Grants & Dependent Plain Views =====================

DO $$
DECLARE
    v_new_args CONSTANT TEXT :=
        'UUID, UUID, TIMESTAMPTZ, BOOLEAN, TIMESTAMPTZ, VARCHAR, BOOLEAN, TEXT, VARCHAR, VARCHAR, ' ||
        'BOOLEAN, VARCHAR, VARCHAR, VARCHAR, BOOLEAN, VARCHAR, BOOLEAN, VARCHAR, BOOLEAN, VARCHAR, ' ||
        'BOOLEAN, UUID, UUID, BOOLEAN, VARCHAR, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, TEXT, ' ||
        'BOOLEAN, NUMERIC, BOOLEAN, UUID, BOOLEAN, BOOLEAN, VARCHAR, ' ||
        'BOOLEAN, NUMERIC, BOOLEAN, TIMESTAMPTZ, BOOLEAN, VARCHAR';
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
    v_ccomment RECORD;
    v_opts TEXT;
BEGIN
    FOR v_entry IN
        SELECT * FROM (VALUES
            ('spCreateActivity', ARRAY['cdp_UI', 'cdp_Developer', 'cdp_Integration']),
            ('spUpdateActivity', ARRAY['cdp_Developer', 'cdp_Integration'])
        ) AS t(fn_name, std_roles)
    LOOP
        SELECT * INTO v_meta FROM _tmp_act_mf_fn_meta WHERE fn_name = v_entry.fn_name;
        v_found := FOUND;
        IF v_found THEN
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('ALTER FUNCTION __mj_bizappscommon.%I(%s) OWNER TO %I', v_entry.fn_name, v_new_args, v_meta.owner_name);
            END IF;
        END IF;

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
            EXECUTE format('REVOKE ALL ON FUNCTION __mj_bizappscommon.%I(%s) FROM %I CASCADE', v_entry.fn_name, v_new_args, v_meta.owner_name);
            FOR v_grant IN
                WITH RECURSIVE distinct_grants AS (
                    SELECT grantor, grantee, BOOL_OR(is_grantable) AS is_grantable
                    FROM _tmp_act_mf_fn_exec_grants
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
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_meta.owner_name) THEN
                EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO %I', v_entry.fn_name, v_new_args, v_meta.owner_name);
            END IF;
            EXECUTE format('GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(%s) TO PUBLIC', v_entry.fn_name, v_new_args);
        ELSE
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

    FOR v_dep IN
        SELECT view_oid, schema_name, view_name, view_def, reloptions, owner_name, has_explicit_acl, view_comment
        FROM _tmp_act_mf_dep_views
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
            EXECUTE format('REVOKE ALL ON %I.%I FROM %I CASCADE', v_dep.schema_name, v_dep.view_name, v_dep.owner_name);
            FOR v_vgrant IN
                WITH RECURSIVE distinct_vgrants AS (
                    SELECT grantor, grantee, privilege_type, BOOL_OR(is_grantable) AS is_grantable
                    FROM _tmp_act_mf_dep_view_grants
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
            IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_dep.owner_name) THEN
                EXECUTE format('GRANT ALL ON %I.%I TO %I', v_dep.schema_name, v_dep.view_name, v_dep.owner_name);
            END IF;
        END IF;

        FOR v_cgrant IN
            WITH RECURSIVE distinct_cgrants AS (
                SELECT attname, grantor, grantee, privilege_type, BOOL_OR(is_grantable) AS is_grantable
                FROM _tmp_act_mf_dep_col_grants
                WHERE view_oid = v_dep.view_oid
                GROUP BY attname, grantor, grantee, privilege_type
            ),
            cgrant_tree(attname, grantor, grantee, privilege_type, is_grantable, depth, path) AS (
                SELECT dg.attname, dg.grantor, dg.grantee, dg.privilege_type, dg.is_grantable, 0, ARRAY[dg.grantor, dg.grantee]
                FROM distinct_cgrants dg
                WHERE dg.grantor = v_dep.owner_name
                   OR EXISTS (
                       SELECT 1 FROM _tmp_act_mf_dep_view_grants vg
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

        IF v_dep.view_comment IS NOT NULL THEN
            EXECUTE format('COMMENT ON VIEW %I.%I IS %L', v_dep.schema_name, v_dep.view_name, v_dep.view_comment);
        END IF;

        FOR v_ccomment IN
            SELECT attname, col_comment FROM _tmp_act_mf_dep_col_comments WHERE view_oid = v_dep.view_oid
        LOOP
            EXECUTE format('COMMENT ON COLUMN %I.%I.%I IS %L', v_dep.schema_name, v_dep.view_name, v_ccomment.attname, v_ccomment.col_comment);
        END LOOP;
    END LOOP;
END $$;

DROP TABLE IF EXISTS _tmp_act_mf_dep_col_comments;
DROP TABLE IF EXISTS _tmp_act_mf_dep_col_grants;
DROP TABLE IF EXISTS _tmp_act_mf_dep_view_grants;
DROP TABLE IF EXISTS _tmp_act_mf_dep_views;
DROP TABLE IF EXISTS _tmp_act_mf_fn_exec_grants;
DROP TABLE IF EXISTS _tmp_act_mf_fn_meta;

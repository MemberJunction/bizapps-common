-- =============================================================================
-- PostgreSQL counterpart of V202612301500__v7.2.x__Relationship_IsTopExecutive.sql
-- Description: Add additive IsTopExecutive BOOLEAN NOT NULL DEFAULT FALSE column
--              on Relationship, register EntityField metadata, refresh
--              vwRelationshipsGenerated & layered vwRelationships in-place
--              (preserving existing column order so zero CASCADE drops occur),
--              and update spCreateRelationship / spUpdateRelationship.
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

-- ===================== DDL: Table Column =====================

ALTER TABLE __mj_bizappscommon."Relationship"
    ADD COLUMN IF NOT EXISTS "IsTopExecutive" BOOLEAN NOT NULL DEFAULT FALSE;

COMMENT ON COLUMN __mj_bizappscommon."Relationship"."IsTopExecutive" IS
    'True strictly when this relationship represents the organization''s top staff executive (such as CEO, Executive Director, President & CEO, Chief Staff Executive, or standalone Managing Director); false for other C-suite direct reports, division heads, vice presidents, non-executive board roles, and individual contributors. Defaults to false.';

-- ===================== Metadata: EntityField =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '8C086162-2EC0-4FEE-BA8A-5B66B96E7242'
           OR ("EntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82' AND "Name" = 'IsTopExecutive')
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
            '8C086162-2EC0-4FEE-BA8A-5B66B96E7242',
            '709CA9DA-B124-4155-BE39-E857EF672D82',
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'),
            'IsTopExecutive',
            'Is Top Executive',
            'True strictly when this relationship represents the organization''s top staff executive (such as CEO, Executive Director, President & CEO, Chief Staff Executive, or standalone Managing Director); false for other C-suite direct reports, division heads, vice presidents, non-executive board roles, and individual contributors. Defaults to false.',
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

-- ===================== Views (In-place CREATE OR REPLACE VIEW — zero CASCADE drops) =====================
-- Explicitly project existing columns in their exact prior order and append "IsTopExecutive"
-- at the end of both vwRelationshipsGenerated and vwRelationships. PostgreSQL permits
-- CREATE OR REPLACE VIEW to append new columns at the end in-place without dropping
-- dependent views, functions, materialized views, owners, or ACLs.

CREATE OR REPLACE VIEW __mj_bizappscommon."vwRelationshipsGenerated"
AS SELECT
    r."ID",
    r."RelationshipTypeID",
    r."FromPersonID",
    r."FromOrganizationID",
    r."ToPersonID",
    r."ToOrganizationID",
    r."Title",
    r."StartDate",
    r."EndDate",
    r."Status",
    r."Notes",
    r."__mj_CreatedAt",
    r."__mj_UpdatedAt",
    r."JobFunctionID",
    r."SeniorityLevelID",
    "mjBizAppsCommonRelationshipType_RelationshipTypeID"."Name" AS "RelationshipType",
    "mjBizAppsCommonPerson_FromPersonID"."DisplayName" AS "FromPerson",
    "mjBizAppsCommonOrganization_FromOrganizationID"."Name" AS "FromOrganization",
    "mjBizAppsCommonPerson_ToPersonID"."DisplayName" AS "ToPerson",
    "mjBizAppsCommonOrganization_ToOrganizationID"."Name" AS "ToOrganization",
    "mjBizAppsCommonJobFunction_JobFunctionID"."Name" AS "JobFunction",
    "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"."Name" AS "SeniorityLevel",
    r."IsTopExecutive"
FROM
    __mj_bizappscommon."Relationship" AS r
LEFT OUTER JOIN
    __mj_bizappscommon."RelationshipType" AS "mjBizAppsCommonRelationshipType_RelationshipTypeID"
  ON
    r."RelationshipTypeID" = "mjBizAppsCommonRelationshipType_RelationshipTypeID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Person" AS "mjBizAppsCommonPerson_FromPersonID"
  ON
    r."FromPersonID" = "mjBizAppsCommonPerson_FromPersonID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Organization" AS "mjBizAppsCommonOrganization_FromOrganizationID"
  ON
    r."FromOrganizationID" = "mjBizAppsCommonOrganization_FromOrganizationID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Person" AS "mjBizAppsCommonPerson_ToPersonID"
  ON
    r."ToPersonID" = "mjBizAppsCommonPerson_ToPersonID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Organization" AS "mjBizAppsCommonOrganization_ToOrganizationID"
  ON
    r."ToOrganizationID" = "mjBizAppsCommonOrganization_ToOrganizationID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."JobFunction" AS "mjBizAppsCommonJobFunction_JobFunctionID"
  ON
    r."JobFunctionID" = "mjBizAppsCommonJobFunction_JobFunctionID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."SeniorityLevel" AS "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"
  ON
    r."SeniorityLevelID" = "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"."ID";

CREATE OR REPLACE VIEW __mj_bizappscommon."vwRelationships"
AS SELECT
    g."ID",
    g."RelationshipTypeID",
    g."FromPersonID",
    g."FromOrganizationID",
    g."ToPersonID",
    g."ToOrganizationID",
    g."Title",
    g."StartDate",
    g."EndDate",
    g."Status",
    g."Notes",
    g."__mj_CreatedAt",
    g."__mj_UpdatedAt",
    g."JobFunctionID",
    g."SeniorityLevelID",
    g."RelationshipType",
    g."FromPerson",
    g."FromOrganization",
    g."ToPerson",
    g."ToOrganization",
    g."JobFunction",
    g."SeniorityLevel",
    CAST(
        CONCAT(
            CONCAT_WS(' ' || chr(8594) || ' ',
                NULLIF(TRIM(COALESCE(g."FromPerson", g."FromOrganization")), ''),
                NULLIF(TRIM(COALESCE(g."ToPerson", g."ToOrganization")), '')),
            ' (' || NULLIF(TRIM(g."RelationshipType"), '') || ')')
        AS VARCHAR(1000)) AS "DisplayName",
    g."IsTopExecutive"
FROM
    __mj_bizappscommon."vwRelationshipsGenerated" AS g;

-- ===================== Stored Functions (spCreateRelationship / spUpdateRelationship) =====================
-- Capture any existing non-PUBLIC EXECUTE grants on spCreateRelationship / spUpdateRelationship
-- before replacing the 23-parameter overloads with 24-parameter signatures so custom ACLs are preserved.

CREATE TEMP TABLE IF NOT EXISTS _tmp_rel_fn_exec_grants (
    fn_name TEXT NOT NULL,
    grantee TEXT NOT NULL,
    is_grantable BOOLEAN NOT NULL DEFAULT FALSE
) ON COMMIT DROP;
TRUNCATE TABLE _tmp_rel_fn_exec_grants;

DO $$
DECLARE
    r RECORD;
BEGIN
    INSERT INTO _tmp_rel_fn_exec_grants (fn_name, grantee, is_grantable)
    SELECT p.proname, pg_get_userbyid(a.grantee), BOOL_OR(a.is_grantable)
    FROM pg_proc p
    CROSS JOIN LATERAL aclexplode(p.proacl) AS a
    WHERE p.pronamespace = '__mj_bizappscommon'::regnamespace
      AND p.proname IN ('spCreateRelationship', 'spUpdateRelationship')
      AND a.privilege_type = 'EXECUTE'
      AND a.grantee <> 0
    GROUP BY p.proname, pg_get_userbyid(a.grantee);

    FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
             WHERE proname = 'spCreateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig;
    END LOOP;
END $$;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spCreateRelationship"(
    IN p_ID UUID DEFAULT NULL,
    IN p_RelationshipTypeID UUID DEFAULT NULL,
    IN p_FromPersonID_Clear BOOLEAN DEFAULT FALSE,
    IN p_FromPersonID UUID DEFAULT NULL,
    IN p_FromOrganizationID_Clear BOOLEAN DEFAULT FALSE,
    IN p_FromOrganizationID UUID DEFAULT NULL,
    IN p_ToPersonID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ToPersonID UUID DEFAULT NULL,
    IN p_ToOrganizationID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ToOrganizationID UUID DEFAULT NULL,
    IN p_Title_Clear BOOLEAN DEFAULT FALSE,
    IN p_Title VARCHAR(255) DEFAULT NULL,
    IN p_StartDate_Clear BOOLEAN DEFAULT FALSE,
    IN p_StartDate DATE DEFAULT NULL,
    IN p_EndDate_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndDate DATE DEFAULT NULL,
    IN p_Status VARCHAR(50) DEFAULT NULL,
    IN p_Notes_Clear BOOLEAN DEFAULT FALSE,
    IN p_Notes TEXT DEFAULT NULL,
    IN p_JobFunctionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_JobFunctionID UUID DEFAULT NULL,
    IN p_SeniorityLevelID_Clear BOOLEAN DEFAULT FALSE,
    IN p_SeniorityLevelID UUID DEFAULT NULL,
    IN p_IsTopExecutive BOOLEAN DEFAULT FALSE
)
RETURNS SETOF __mj_bizappscommon."vwRelationships" AS
$$
DECLARE
    p___mj_InsertedID UUID;
BEGIN
    IF p_ID IS NOT NULL THEN
        INSERT INTO __mj_bizappscommon."Relationship"
            (
                "ID",
                "RelationshipTypeID",
                "FromPersonID",
                "FromOrganizationID",
                "ToPersonID",
                "ToOrganizationID",
                "Title",
                "StartDate",
                "EndDate",
                "Status",
                "Notes",
                "JobFunctionID",
                "SeniorityLevelID",
                "IsTopExecutive"
            )
        VALUES
            (
                p_ID,
                p_RelationshipTypeID,
                CASE WHEN p_FromPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromPersonID, NULL) END,
                CASE WHEN p_FromOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromOrganizationID, NULL) END,
                CASE WHEN p_ToPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToPersonID, NULL) END,
                CASE WHEN p_ToOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToOrganizationID, NULL) END,
                CASE WHEN p_Title_Clear = TRUE THEN NULL ELSE COALESCE(p_Title, NULL) END,
                CASE WHEN p_StartDate_Clear = TRUE THEN NULL ELSE COALESCE(p_StartDate, NULL) END,
                CASE WHEN p_EndDate_Clear = TRUE THEN NULL ELSE COALESCE(p_EndDate, NULL) END,
                COALESCE(p_Status, 'Active'),
                CASE WHEN p_Notes_Clear = TRUE THEN NULL ELSE COALESCE(p_Notes, NULL) END,
                CASE WHEN p_JobFunctionID_Clear = TRUE THEN NULL ELSE COALESCE(p_JobFunctionID, NULL) END,
                CASE WHEN p_SeniorityLevelID_Clear = TRUE THEN NULL ELSE COALESCE(p_SeniorityLevelID, NULL) END,
                COALESCE(p_IsTopExecutive, FALSE)
            ) RETURNING "ID" INTO p___mj_InsertedID;
    ELSE
        INSERT INTO __mj_bizappscommon."Relationship"
            (
                "RelationshipTypeID",
                "FromPersonID",
                "FromOrganizationID",
                "ToPersonID",
                "ToOrganizationID",
                "Title",
                "StartDate",
                "EndDate",
                "Status",
                "Notes",
                "JobFunctionID",
                "SeniorityLevelID",
                "IsTopExecutive"
            )
        VALUES
            (
                p_RelationshipTypeID,
                CASE WHEN p_FromPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromPersonID, NULL) END,
                CASE WHEN p_FromOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromOrganizationID, NULL) END,
                CASE WHEN p_ToPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToPersonID, NULL) END,
                CASE WHEN p_ToOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToOrganizationID, NULL) END,
                CASE WHEN p_Title_Clear = TRUE THEN NULL ELSE COALESCE(p_Title, NULL) END,
                CASE WHEN p_StartDate_Clear = TRUE THEN NULL ELSE COALESCE(p_StartDate, NULL) END,
                CASE WHEN p_EndDate_Clear = TRUE THEN NULL ELSE COALESCE(p_EndDate, NULL) END,
                COALESCE(p_Status, 'Active'),
                CASE WHEN p_Notes_Clear = TRUE THEN NULL ELSE COALESCE(p_Notes, NULL) END,
                CASE WHEN p_JobFunctionID_Clear = TRUE THEN NULL ELSE COALESCE(p_JobFunctionID, NULL) END,
                CASE WHEN p_SeniorityLevelID_Clear = TRUE THEN NULL ELSE COALESCE(p_SeniorityLevelID, NULL) END,
                COALESCE(p_IsTopExecutive, FALSE)
            ) RETURNING "ID" INTO p___mj_InsertedID;
    END IF;

    RETURN QUERY SELECT * FROM __mj_bizappscommon."vwRelationships" WHERE "ID" = p___mj_InsertedID;
END;
$$ LANGUAGE plpgsql;

DO $$ DECLARE r record;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig FROM pg_proc
             WHERE proname = 'spUpdateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP EXECUTE 'DROP FUNCTION IF EXISTS ' || r.sig;
    END LOOP;
END $$;

CREATE OR REPLACE FUNCTION __mj_bizappscommon."spUpdateRelationship"(
    IN p_ID UUID,
    IN p_RelationshipTypeID UUID DEFAULT NULL,
    IN p_FromPersonID_Clear BOOLEAN DEFAULT FALSE,
    IN p_FromPersonID UUID DEFAULT NULL,
    IN p_FromOrganizationID_Clear BOOLEAN DEFAULT FALSE,
    IN p_FromOrganizationID UUID DEFAULT NULL,
    IN p_ToPersonID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ToPersonID UUID DEFAULT NULL,
    IN p_ToOrganizationID_Clear BOOLEAN DEFAULT FALSE,
    IN p_ToOrganizationID UUID DEFAULT NULL,
    IN p_Title_Clear BOOLEAN DEFAULT FALSE,
    IN p_Title VARCHAR(255) DEFAULT NULL,
    IN p_StartDate_Clear BOOLEAN DEFAULT FALSE,
    IN p_StartDate DATE DEFAULT NULL,
    IN p_EndDate_Clear BOOLEAN DEFAULT FALSE,
    IN p_EndDate DATE DEFAULT NULL,
    IN p_Status VARCHAR(50) DEFAULT NULL,
    IN p_Notes_Clear BOOLEAN DEFAULT FALSE,
    IN p_Notes TEXT DEFAULT NULL,
    IN p_JobFunctionID_Clear BOOLEAN DEFAULT FALSE,
    IN p_JobFunctionID UUID DEFAULT NULL,
    IN p_SeniorityLevelID_Clear BOOLEAN DEFAULT FALSE,
    IN p_SeniorityLevelID UUID DEFAULT NULL,
    IN p_IsTopExecutive BOOLEAN DEFAULT NULL
)
RETURNS SETOF __mj_bizappscommon."vwRelationships" AS
$$
DECLARE
    _v_row_count INTEGER;
BEGIN
    UPDATE
        __mj_bizappscommon."Relationship"
    SET
        "RelationshipTypeID" = COALESCE(p_RelationshipTypeID, "RelationshipTypeID"),
        "FromPersonID" = CASE WHEN p_FromPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromPersonID, "FromPersonID") END,
        "FromOrganizationID" = CASE WHEN p_FromOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_FromOrganizationID, "FromOrganizationID") END,
        "ToPersonID" = CASE WHEN p_ToPersonID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToPersonID, "ToPersonID") END,
        "ToOrganizationID" = CASE WHEN p_ToOrganizationID_Clear = TRUE THEN NULL ELSE COALESCE(p_ToOrganizationID, "ToOrganizationID") END,
        "Title" = CASE WHEN p_Title_Clear = TRUE THEN NULL ELSE COALESCE(p_Title, "Title") END,
        "StartDate" = CASE WHEN p_StartDate_Clear = TRUE THEN NULL ELSE COALESCE(p_StartDate, "StartDate") END,
        "EndDate" = CASE WHEN p_EndDate_Clear = TRUE THEN NULL ELSE COALESCE(p_EndDate, "EndDate") END,
        "Status" = COALESCE(p_Status, "Status"),
        "Notes" = CASE WHEN p_Notes_Clear = TRUE THEN NULL ELSE COALESCE(p_Notes, "Notes") END,
        "JobFunctionID" = CASE
            WHEN p_JobFunctionID_Clear = TRUE THEN NULL
            WHEN p_JobFunctionID IS NOT NULL THEN p_JobFunctionID
            WHEN p_Title_Clear = TRUE
                 OR (p_Title IS NOT NULL AND LOWER(TRIM(p_Title)) <> LOWER(TRIM(COALESCE("Title", '')))) THEN NULL
            ELSE "JobFunctionID"
        END,
        "SeniorityLevelID" = CASE
            WHEN p_SeniorityLevelID_Clear = TRUE THEN NULL
            WHEN p_SeniorityLevelID IS NOT NULL THEN p_SeniorityLevelID
            WHEN p_Title_Clear = TRUE
                 OR (p_Title IS NOT NULL AND LOWER(TRIM(p_Title)) <> LOWER(TRIM(COALESCE("Title", '')))) THEN NULL
            ELSE "SeniorityLevelID"
        END,
        "IsTopExecutive" = CASE
            WHEN (p_Title_Clear = TRUE OR (p_Title IS NOT NULL AND TRIM(p_Title) = ''))
                 AND NULLIF(TRIM(COALESCE("Title", '')), '') IS NOT NULL THEN FALSE
            WHEN p_IsTopExecutive IS NOT NULL THEN p_IsTopExecutive
            WHEN p_Title IS NOT NULL AND LOWER(TRIM(p_Title)) <> LOWER(TRIM(COALESCE("Title", ''))) THEN FALSE
            ELSE "IsTopExecutive"
        END,
        "__mj_UpdatedAt" = NOW()
    WHERE
        "ID" = p_ID;

    GET DIAGNOSTICS _v_row_count = ROW_COUNT;

    IF _v_row_count = 0 THEN
        RETURN QUERY SELECT * FROM __mj_bizappscommon."vwRelationships" WHERE 1=0;
    ELSE
        RETURN QUERY SELECT * FROM __mj_bizappscommon."vwRelationships" WHERE "ID" = p_ID;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- ===================== Grants (SQL Server parity — no PUBLIC function execution) =====================

REVOKE ALL ON FUNCTION __mj_bizappscommon."spCreateRelationship"(
    UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
    BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
    BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
) FROM PUBLIC;

REVOKE ALL ON FUNCTION __mj_bizappscommon."spUpdateRelationship"(
    UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
    BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
    BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
) FROM PUBLIC;

DO $$
DECLARE
    g RECORD;
BEGIN
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cdp_UI') THEN
        GRANT SELECT ON __mj_bizappscommon."vwRelationships" TO "cdp_UI";
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cdp_Developer') THEN
        GRANT SELECT ON __mj_bizappscommon."vwRelationships" TO "cdp_Developer";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spCreateRelationship"(
            UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
            BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
            BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
        ) TO "cdp_Developer";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spUpdateRelationship"(
            UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
            BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
            BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
        ) TO "cdp_Developer";
    END IF;
    IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cdp_Integration') THEN
        GRANT SELECT ON __mj_bizappscommon."vwRelationships" TO "cdp_Integration";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spCreateRelationship"(
            UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
            BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
            BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
        ) TO "cdp_Integration";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spUpdateRelationship"(
            UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID,
            BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT,
            BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN
        ) TO "cdp_Integration";
    END IF;

    -- Restore any custom non-PUBLIC EXECUTE grants (including WITH GRANT OPTION) captured prior to recreating the functions.
    FOR g IN SELECT fn_name, grantee, is_grantable FROM _tmp_rel_fn_exec_grants LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = g.grantee) THEN
            EXECUTE format(
                'GRANT EXECUTE ON FUNCTION __mj_bizappscommon.%I(UUID, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN, VARCHAR, BOOLEAN, DATE, BOOLEAN, DATE, VARCHAR, BOOLEAN, TEXT, BOOLEAN, UUID, BOOLEAN, UUID, BOOLEAN) TO %I%s',
                g.fn_name,
                g.grantee,
                CASE WHEN g.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END
            );
        END IF;
    END LOOP;
END $$;

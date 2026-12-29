-- @mj-pg-provenance: split-bake v1 source=V202612170000__v7.0.x__MJ_6_3_Consolidated_Edge.sql source-sha256=eac27506e00e8fc6971b6001c8a49911e25a22c704b3f4ace686df2410dd7121 mode=baked
-- =============================================================================
-- PostgreSQL counterpart of V202612170000__v7.0.x__MJ_6_3_Consolidated_Edge.sql
-- Description: Consolidated MJ 6.3 edge-only migration for BizApps Common (v6.0.x).
--
-- Consolidated sources (verified 0-diff schema + __mj metadata parity on
-- PostgreSQL 17):
--   1. V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain.pg.sql
--   2. V202611261245__v6.3.x__Activity_ArtifactID.pg.sql
--   3. V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.pg.sql
--   4. V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey.pg.sql
-- =============================================================================

-- =============================================================================
-- Section 1: Person Supervisor Reporting Chain (from V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain)
-- =============================================================================

-- =============================================================================
-- PostgreSQL counterpart of V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain.sql
-- =============================================================================
-- Adds Person.SupervisorPersonID (nullable self-referential FK to Person.ID
-- with index), creates cycle-safe recursive view vwPersonReportingChain
-- ("PersonID", "SupervisorPersonID", "Depth"), defines PL/pgSQL stored
-- procedure __mj_bizappscommon."SyncEmployeesToPeople"() for atomic sync of
-- SupervisorPersonID and dated 'Reports To' Relationship rows, updates
-- vwPeopleGenerated / EntityField metadata, and applies People FLS permissions.
-- =============================================================================

SET standard_conforming_strings = on;

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;

-- =============================================================================
-- DDL: Person.SupervisorPersonID column, FK, index, and column comment
-- =============================================================================
ALTER TABLE __mj_bizappscommon."Person"
    ADD COLUMN "SupervisorPersonID" UUID NULL;

ALTER TABLE __mj_bizappscommon."Person"
    ADD CONSTRAINT "FK_Person_SupervisorPerson"
        FOREIGN KEY ("SupervisorPersonID") REFERENCES __mj_bizappscommon."Person"("ID");

CREATE INDEX IF NOT EXISTS "IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID"
    ON __mj_bizappscommon."Person" ("SupervisorPersonID");

COMMENT ON COLUMN __mj_bizappscommon."Person"."SupervisorPersonID"
    IS 'Optional self-referential foreign key to the Person record who directly supervises this person.';

-- =============================================================================
-- Recursive reporting chain view: ("PersonID", "SupervisorPersonID", "Depth")
-- Depth = 1 is direct supervisor, Depth = 2 is skip-level supervisor, etc.
-- VisitedPath array + Depth < 100 prevent infinite recursion on cyclic data.
-- =============================================================================
CREATE OR REPLACE VIEW __mj_bizappscommon."vwPersonReportingChain"
AS
WITH RECURSIVE "ReportingChain" ("PersonID", "SupervisorPersonID", "Depth", "VisitedPath") AS (
    SELECT
        p."ID" AS "PersonID",
        p."SupervisorPersonID" AS "SupervisorPersonID",
        1 AS "Depth",
        ARRAY[p."ID", p."SupervisorPersonID"] AS "VisitedPath"
    FROM
        __mj_bizappscommon."Person" AS p
    WHERE
        p."SupervisorPersonID" IS NOT NULL
        AND p."SupervisorPersonID" <> p."ID"

    UNION ALL

    SELECT
        rc."PersonID" AS "PersonID",
        sup."SupervisorPersonID" AS "SupervisorPersonID",
        rc."Depth" + 1 AS "Depth",
        rc."VisitedPath" || sup."SupervisorPersonID" AS "VisitedPath"
    FROM
        "ReportingChain" AS rc
    INNER JOIN
        __mj_bizappscommon."Person" AS sup
        ON sup."ID" = rc."SupervisorPersonID"
    WHERE
        sup."SupervisorPersonID" IS NOT NULL
        AND NOT (sup."SupervisorPersonID" = ANY(rc."VisitedPath"))
        AND rc."Depth" < 100
)
SELECT
    "PersonID",
    "SupervisorPersonID",
    "Depth"
FROM
    "ReportingChain";

DO $$ BEGIN
    GRANT SELECT ON __mj_bizappscommon."vwPersonReportingChain" TO "cdp_UI", "cdp_Developer", "cdp_Integration";
EXCEPTION WHEN others THEN NULL;
END $$;

-- =============================================================================
-- SyncEmployeesToPeople
-- Atomically synchronizes __mj."Employee" records to __mj_bizappscommon."Person",
-- populates/updates "SupervisorPersonID" from "Employee"."SupervisorID", and
-- maintains dated 'Reports To' Relationship rows (closing outdated active rows
-- and inserting new active rows) inside the caller's or an implicit atomic transaction.
-- =============================================================================
CREATE OR REPLACE PROCEDURE __mj_bizappscommon."SyncEmployeesToPeople"()
LANGUAGE plpgsql
AS $$
DECLARE
    v_sync_date DATE := (NOW() AT TIME ZONE 'UTC')::date;
    v_reports_to_type_id UUID;
    v_people_entity_id UUID;
BEGIN
    SELECT e."ID"
    INTO v_people_entity_id
    FROM ${mjSchema}."Entity" AS e
    WHERE e."Name" = 'MJ_BizApps_Common: People'
    LIMIT 1;

    SELECT rt."ID"
    INTO v_reports_to_type_id
    FROM __mj_bizappscommon."RelationshipType" AS rt
    WHERE LOWER(BTRIM(rt."Name")) = 'reports to'
    LIMIT 1;

    IF v_reports_to_type_id IS NULL THEN
        v_reports_to_type_id := 'F1449971-6488-49E3-8F5B-823EB3E8CB11'::uuid;
        INSERT INTO __mj_bizappscommon."RelationshipType" (
            "ID",
            "Name",
            "Description",
            "Category",
            "IsDirectional",
            "ForwardLabel",
            "ReverseLabel",
            "IsActive"
        )
        VALUES (
            v_reports_to_type_id,
            'Reports To',
            'Direct reporting line between a person and their supervisor',
            'PersonToPerson',
            TRUE,
            'reports to',
            'supervises',
            TRUE
        );
    END IF;

    CREATE TEMP TABLE "_tmp_emp_person_map" (
        "EmployeeID" UUID PRIMARY KEY,
        "SupervisorEmployeeID" UUID NULL,
        "FirstName" VARCHAR(100) NOT NULL,
        "LastName" VARCHAR(100) NOT NULL,
        "Title" VARCHAR(200) NULL,
        "Email" VARCHAR(255) NULL,
        "Phone" VARCHAR(50) NULL,
        "Active" BOOLEAN NOT NULL,
        "PersonID" UUID NULL,
        "LinkedUserID" UUID NULL
    ) ON COMMIT DROP;

    INSERT INTO "_tmp_emp_person_map" (
        "EmployeeID",
        "SupervisorEmployeeID",
        "FirstName",
        "LastName",
        "Title",
        "Email",
        "Phone",
        "Active",
        "PersonID",
        "LinkedUserID"
    )
    SELECT
        emp."ID",
        emp."SupervisorID",
        emp."FirstName",
        emp."LastName",
        emp."Title",
        NULLIF(BTRIM(emp."Email"), ''),
        NULLIF(BTRIM(emp."Phone"), ''),
        emp."Active",
        COALESCE(user_linked_person."ID", user_direct_person."ID", email_person."ID"),
        matched_user."ID"
    FROM ${mjSchema}."Employee" AS emp
    LEFT JOIN LATERAL (
        SELECT
            u."ID",
            CASE
                WHEN u."LinkedEntityRecordID" ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                    THEN u."LinkedEntityRecordID"::uuid
                ELSE NULL
            END AS "LinkedPersonID",
            u."LinkedEntityID"
        FROM ${mjSchema}."User" AS u
        WHERE u."EmployeeID" = emp."ID"
        ORDER BY u."IsActive" DESC, u."__mj_CreatedAt" ASC
        LIMIT 1
    ) AS matched_user ON TRUE
    LEFT JOIN LATERAL (
        SELECT p."ID"
        FROM __mj_bizappscommon."Person" AS p
        WHERE matched_user."LinkedPersonID" IS NOT NULL
          AND p."ID" = matched_user."LinkedPersonID"
          AND (
              v_people_entity_id IS NULL
              OR matched_user."LinkedEntityID" = v_people_entity_id
              OR EXISTS (
                  SELECT 1
                  FROM ${mjSchema}."Entity" AS sub_e
                  WHERE sub_e."ID" = matched_user."LinkedEntityID"
                    AND sub_e."ParentID" = v_people_entity_id
              )
          )
        LIMIT 1
    ) AS user_linked_person ON TRUE
    LEFT JOIN LATERAL (
        SELECT p."ID"
        FROM __mj_bizappscommon."Person" AS p
        WHERE matched_user."ID" IS NOT NULL
          AND p."LinkedUserID" = matched_user."ID"
        LIMIT 1
    ) AS user_direct_person ON TRUE
    LEFT JOIN LATERAL (
        SELECT p."ID"
        FROM __mj_bizappscommon."Person" AS p
        WHERE NULLIF(BTRIM(emp."Email"), '') IS NOT NULL
          AND LOWER(BTRIM(p."Email")) = LOWER(BTRIM(emp."Email"))
        ORDER BY
            CASE WHEN p."Status" = 'Active' THEN 0 ELSE 1 END,
            p."__mj_CreatedAt" ASC
        LIMIT 1
    ) AS email_person ON TRUE;

    -- Create Person records for active employees without a matched Person
    CREATE TEMP TABLE "_tmp_new_people" (
        "EmployeeID" UUID PRIMARY KEY,
        "PersonID" UUID NOT NULL
    ) ON COMMIT DROP;

    INSERT INTO "_tmp_new_people" ("EmployeeID", "PersonID")
    SELECT
        m."EmployeeID",
        gen_random_uuid()
    FROM "_tmp_emp_person_map" AS m
    WHERE m."PersonID" IS NULL
      AND m."Active" = TRUE;

    INSERT INTO __mj_bizappscommon."Person" (
        "ID",
        "FirstName",
        "LastName",
        "Title",
        "Email",
        "Phone",
        "LinkedUserID",
        "Status"
    )
    SELECT
        np."PersonID",
        m."FirstName",
        m."LastName",
        m."Title",
        m."Email",
        m."Phone",
        CASE
            WHEN m."LinkedUserID" IS NOT NULL
                 AND NOT EXISTS (
                     SELECT 1
                     FROM __mj_bizappscommon."Person" AS existing_by_user
                     WHERE existing_by_user."LinkedUserID" = m."LinkedUserID"
                 )
            THEN m."LinkedUserID"
            ELSE NULL
        END,
        'Active'
    FROM "_tmp_emp_person_map" AS m
    INNER JOIN "_tmp_new_people" AS np
        ON np."EmployeeID" = m."EmployeeID";

    UPDATE "_tmp_emp_person_map" AS m
    SET "PersonID" = np."PersonID"
    FROM "_tmp_new_people" AS np
    WHERE np."EmployeeID" = m."EmployeeID";

    -- Deduplicate by PersonID and resolve each Person's TargetSupervisorPersonID
    CREATE TEMP TABLE "_tmp_person_supervisor_sync" (
        "PersonID" UUID PRIMARY KEY,
        "TargetSupervisorPersonID" UUID NULL
    ) ON COMMIT DROP;

    INSERT INTO "_tmp_person_supervisor_sync" ("PersonID", "TargetSupervisorPersonID")
    SELECT
        ranked."PersonID",
        ranked."TargetSupervisorPersonID"
    FROM (
        SELECT
            m."PersonID",
            CASE
                WHEN sup."PersonID" IS NOT NULL AND sup."PersonID" <> m."PersonID"
                    THEN sup."PersonID"
                ELSE NULL
            END AS "TargetSupervisorPersonID",
            ROW_NUMBER() OVER (
                PARTITION BY m."PersonID"
                ORDER BY m."Active" DESC, m."EmployeeID" ASC
            ) AS "RowNum"
        FROM "_tmp_emp_person_map" AS m
        LEFT JOIN "_tmp_emp_person_map" AS sup
            ON sup."EmployeeID" = m."SupervisorEmployeeID"
        WHERE m."PersonID" IS NOT NULL
    ) AS ranked
    WHERE ranked."RowNum" = 1;

    -- Update Person.SupervisorPersonID wherever it differs
    UPDATE __mj_bizappscommon."Person" AS p
    SET "SupervisorPersonID" = s."TargetSupervisorPersonID"
    FROM "_tmp_person_supervisor_sync" AS s
    WHERE p."ID" = s."PersonID"
      AND p."SupervisorPersonID" IS DISTINCT FROM s."TargetSupervisorPersonID";

    -- Close out outdated active 'Reports To' relationships
    UPDATE __mj_bizappscommon."Relationship" AS r
    SET "Status" = 'Ended',
        "EndDate" = COALESCE(r."EndDate", v_sync_date)
    FROM "_tmp_person_supervisor_sync" AS s
    WHERE r."FromPersonID" = s."PersonID"
      AND r."RelationshipTypeID" = v_reports_to_type_id
      AND r."Status" = 'Active'
      AND (
          s."TargetSupervisorPersonID" IS NULL
          OR r."ToPersonID" IS NULL
          OR r."ToPersonID" <> s."TargetSupervisorPersonID"
      );

    -- Insert new active 'Reports To' relationships when missing
    INSERT INTO __mj_bizappscommon."Relationship" (
        "ID",
        "RelationshipTypeID",
        "FromPersonID",
        "FromOrganizationID",
        "ToPersonID",
        "ToOrganizationID",
        "StartDate",
        "EndDate",
        "Status",
        "Notes"
    )
    SELECT
        gen_random_uuid(),
        v_reports_to_type_id,
        s."PersonID",
        NULL,
        s."TargetSupervisorPersonID",
        NULL,
        v_sync_date,
        NULL,
        'Active',
        'Synced from MJ: Employees supervisor hierarchy'
    FROM "_tmp_person_supervisor_sync" AS s
    WHERE s."TargetSupervisorPersonID" IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM __mj_bizappscommon."Relationship" AS r
          WHERE r."RelationshipTypeID" = v_reports_to_type_id
            AND r."FromPersonID" = s."PersonID"
            AND r."ToPersonID" = s."TargetSupervisorPersonID"
            AND r."Status" = 'Active'
      );
END;
$$;

DO $$ BEGIN
    GRANT EXECUTE ON PROCEDURE __mj_bizappscommon."SyncEmployeesToPeople"() TO "cdp_Developer", "cdp_Integration";
EXCEPTION WHEN others THEN NULL;
END $$;






















































-- =============================================================================
-- Metadata & Base View Parity (CodeGen-aligned PostgreSQL counterpart)
-- =============================================================================

INSERT INTO ${mjSchema}."EntityField" (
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
    "Category",
    "GeneratedFormSection",
    "__mj_CreatedAt",
    "__mj_UpdatedAt"
)
SELECT
    'd327403d-481d-4c07-9d8d-0c6628578b61'::uuid,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
    (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid),
    'SupervisorPersonID',
    'Supervisor',
    'Optional self-referential foreign key to the Person record who directly supervises this person.',
    'uniqueidentifier',
    16,
    0,
    0,
    TRUE,
    NULL,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
    'ID',
    FALSE,
    FALSE,
    TRUE,
    FALSE,
    FALSE,
    FALSE,
    'Search',
    'Professional and Profile',
    'Category',
    NOW(),
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityField"
    WHERE "ID" = 'd327403d-481d-4c07-9d8d-0c6628578b61'::uuid
       OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid AND "Name" = 'SupervisorPersonID')
);

INSERT INTO ${mjSchema}."EntityField" (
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
    "Category",
    "GeneratedFormSection",
    "__mj_CreatedAt",
    "__mj_UpdatedAt"
)
SELECT
    '915fd715-b7e6-429a-928f-2421706467f5'::uuid,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
    (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid),
    'SupervisorPerson',
    'Supervisor Name',
    NULL,
    'nvarchar',
    250,
    0,
    0,
    TRUE,
    NULL,
    FALSE,
    FALSE,
    TRUE,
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
    'Professional and Profile',
    'Category',
    NOW(),
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityField"
    WHERE "ID" = '915fd715-b7e6-429a-928f-2421706467f5'::uuid
       OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid AND "Name" = 'SupervisorPerson')
);

UPDATE ${mjSchema}."EntityField"
SET "RelatedEntityNameFieldMap" = 'SupervisorPerson'
WHERE "ID" = 'd327403d-481d-4c07-9d8d-0c6628578b61'::uuid;

INSERT INTO ${mjSchema}."EntityRelationship" (
    "ID",
    "EntityID",
    "RelatedEntityID",
    "RelatedEntityJoinField",
    "Type",
    "BundleInAPI",
    "DisplayInForm",
    "Sequence",
    "__mj_CreatedAt",
    "__mj_UpdatedAt"
)
SELECT
    '7e1cc753-8dc8-4583-98cc-d464615ef304'::uuid,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
    'SupervisorPersonID',
    'One To Many',
    TRUE,
    TRUE,
    (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityRelationship" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid),
    NOW(),
    NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityRelationship"
    WHERE "ID" = '7e1cc753-8dc8-4583-98cc-d464615ef304'::uuid
       OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid
           AND "RelatedEntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid
           AND "RelatedEntityJoinField" = 'SupervisorPersonID')
);

-- Rebuild vwPeopleGenerated, vwPeople, dependent views, and spCreatePerson / spUpdatePerson cleanly.
-- Fails loudly if any dependent view or function cannot be recreated; never downgrades errors to warnings.
DO $do$
DECLARE
    v_target_schema CONSTANT TEXT := '__mj_bizappscommon';
    v_gen_name CONSTANT TEXT := 'vwPeopleGenerated';
    v_has_seniority BOOLEAN;
    v_has_job_function BOOLEAN;
    v_gen_sql TEXT;
    v_gen_oid OID;
    v_gen_acl TEXT;
    v_people_oid OID;
    v_people_acl TEXT;
    v_dep RECORD;
    v_acl RECORD;
    v_views JSONB[] := ARRAY[]::JSONB[];
    v_fns JSONB[] := ARRAY[]::JSONB[];
    v_n INTEGER;
    v_rebuilt_people_sql TEXT;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = v_target_schema
          AND table_name = 'Person'
          AND column_name = 'SeniorityLevelID'
    ) INTO v_has_seniority;

    SELECT (
        to_regclass('__mj_bizappscommon."PersonJobFunction"') IS NOT NULL
        AND to_regclass('__mj_bizappscommon."JobFunction"') IS NOT NULL
    ) INTO v_has_job_function;

    IF v_has_seniority THEN
        v_gen_sql := $vsql$CREATE OR REPLACE VIEW __mj_bizappscommon."vwPeopleGenerated"
AS SELECT
    p.*,
    "MJUser_LinkedUserID"."Name" AS "LinkedUser",
    "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"."Name" AS "SeniorityLevel",
    "mjBizAppsCommonPerson_SupervisorPersonID"."DisplayName" AS "SupervisorPerson"
FROM
    __mj_bizappscommon."Person" AS p
LEFT OUTER JOIN
    ${mjSchema}."User" AS "MJUser_LinkedUserID"
  ON
    p."LinkedUserID" = "MJUser_LinkedUserID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."SeniorityLevel" AS "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"
  ON
    p."SeniorityLevelID" = "mjBizAppsCommonSeniorityLevel_SeniorityLevelID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Person" AS "mjBizAppsCommonPerson_SupervisorPersonID"
  ON
    p."SupervisorPersonID" = "mjBizAppsCommonPerson_SupervisorPersonID"."ID"$vsql$;
    ELSE
        v_gen_sql := $vsql$CREATE OR REPLACE VIEW __mj_bizappscommon."vwPeopleGenerated"
AS SELECT
    p.*,
    "MJUser_LinkedUserID"."Name" AS "LinkedUser",
    "mjBizAppsCommonPerson_SupervisorPersonID"."DisplayName" AS "SupervisorPerson"
FROM
    __mj_bizappscommon."Person" AS p
LEFT OUTER JOIN
    ${mjSchema}."User" AS "MJUser_LinkedUserID"
  ON
    p."LinkedUserID" = "MJUser_LinkedUserID"."ID"
LEFT OUTER JOIN
    __mj_bizappscommon."Person" AS "mjBizAppsCommonPerson_SupervisorPersonID"
  ON
    p."SupervisorPersonID" = "mjBizAppsCommonPerson_SupervisorPersonID"."ID"$vsql$;
    END IF;

    SELECT c.oid, c.relacl::text INTO v_gen_oid, v_gen_acl
    FROM pg_class c JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = v_target_schema AND c.relname = v_gen_name AND c.relkind = 'v';

    SELECT c.oid, c.relacl::text INTO v_people_oid, v_people_acl
    FROM pg_class c JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = v_target_schema AND c.relname = 'vwPeople' AND c.relkind = 'v';

    -- Capture all views transitively depending on vwPeopleGenerated or vwPeople
    IF v_gen_oid IS NOT NULL OR v_people_oid IS NOT NULL THEN
        FOR v_dep IN
            WITH RECURSIVE deps AS (
                SELECT c.oid, 1 AS depth
                FROM pg_depend d
                JOIN pg_rewrite r ON r.oid = d.objid
                JOIN pg_class c ON c.oid = r.ev_class
                WHERE d.refobjid IN (v_gen_oid, v_people_oid)
                  AND d.deptype = 'n'
                  AND c.relkind = 'v'
                  AND c.oid NOT IN (COALESCE(v_gen_oid, 0), COALESCE(v_people_oid, 0))
                UNION
                SELECT c.oid, p.depth + 1
                FROM deps p
                JOIN pg_depend d ON d.refobjid = p.oid
                JOIN pg_rewrite r ON r.oid = d.objid
                JOIN pg_class c ON c.oid = r.ev_class
                WHERE c.relkind = 'v'
                  AND c.oid <> p.oid
            )
            SELECT c.oid, n.nspname AS schema, c.relname AS name, MAX(deps.depth) AS depth,
                   pg_catalog.pg_get_viewdef(c.oid, true) AS viewdef, c.relacl::text AS acl
            FROM deps
            JOIN pg_class c ON c.oid = deps.oid
            JOIN pg_namespace n ON n.oid = c.relnamespace
            GROUP BY c.oid, n.nspname, c.relname, c.relacl
            ORDER BY MAX(deps.depth) ASC
        LOOP
            v_views := v_views || jsonb_build_object(
                'oid', v_dep.oid,
                'schema', v_dep.schema,
                'name', v_dep.name,
                'def', v_dep.viewdef,
                'acl', v_dep.acl
            );
        END LOOP;

        -- Capture dependent functions referencing vwPeopleGenerated, vwPeople, or dependent views
        -- (spCreatePerson and spUpdatePerson are explicitly recreated below with SupervisorPersonID)
        FOR v_dep IN
            SELECT DISTINCT pr.oid, pg_catalog.pg_get_functiondef(pr.oid) AS def, pr.proacl::text AS acl,
                   pr.oid::regprocedure::text AS sig, pr.proname
            FROM pg_depend d
            JOIN pg_proc pr ON pr.oid = d.objid AND d.classid = 'pg_proc'::regclass
            JOIN pg_class c ON c.reltype = d.refobjid
            WHERE (c.oid = v_gen_oid OR c.oid = v_people_oid
                   OR c.oid IN (SELECT (x->>'oid')::oid FROM unnest(v_views) x))
              AND NOT (pr.pronamespace = v_target_schema::regnamespace
                       AND pr.proname IN ('spCreatePerson', 'spUpdatePerson'))
        LOOP
            v_fns := v_fns || jsonb_build_object('def', v_dep.def, 'acl', v_dep.acl, 'sig', v_dep.sig);
        END LOOP;
    END IF;

    -- Drop dependent functions (plus obsolete spCreatePerson/spUpdatePerson overloads) before views
    IF array_length(v_fns, 1) > 0 THEN
        FOR v_n IN 1..array_length(v_fns, 1) LOOP
            EXECUTE 'DROP FUNCTION ' || (v_fns[v_n]->>'sig');
        END LOOP;
    END IF;
    FOR v_dep IN
        SELECT oid::regprocedure::text AS sig
        FROM pg_proc
        WHERE pronamespace = v_target_schema::regnamespace
          AND proname IN ('spCreatePerson', 'spUpdatePerson')
    LOOP
        EXECUTE 'DROP FUNCTION ' || v_dep.sig;
    END LOOP;

    -- Drop dependent views deepest-first, then vwPeople, then vwPeopleGenerated (no CASCADE)
    IF array_length(v_views, 1) > 0 THEN
        FOR v_n IN REVERSE array_length(v_views, 1)..1 LOOP
            EXECUTE format('DROP VIEW IF EXISTS %I.%I', v_views[v_n]->>'schema', v_views[v_n]->>'name');
        END LOOP;
    END IF;
    IF v_people_oid IS NOT NULL THEN
        EXECUTE format('DROP VIEW IF EXISTS %I.%I', v_target_schema, 'vwPeople');
    END IF;
    IF v_gen_oid IS NOT NULL THEN
        EXECUTE format('DROP VIEW IF EXISTS %I.%I', v_target_schema, v_gen_name);
    END IF;

    -- Rebuild vwPeopleGenerated with SupervisorPersonID + SupervisorPerson
    EXECUTE v_gen_sql;
    BEGIN
        GRANT SELECT ON __mj_bizappscommon."vwPeopleGenerated" TO "cdp_UI", "cdp_Developer", "cdp_Integration";
    EXCEPTION WHEN undefined_object THEN NULL;
    END;
    IF v_gen_acl IS NOT NULL THEN
        FOR v_acl IN
            SELECT a.privilege_type,
                   CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(a.grantee)) END AS grantee
            FROM aclexplode(v_gen_acl::aclitem[]) a
            WHERE a.grantee <> a.grantor
        LOOP
            EXECUTE format('GRANT %s ON %I.%I TO %s', v_acl.privilege_type, v_target_schema, v_gen_name, v_acl.grantee);
        END LOOP;
    END IF;

    -- Explicitly rebuild layered vwPeople over vwPeopleGenerated without string-rewriting pg_get_viewdef
    -- so all layered columns plus SupervisorPersonID and SupervisorPerson are deterministically exposed.
    IF v_has_job_function THEN
        v_rebuilt_people_sql := $vp$CREATE OR REPLACE VIEW __mj_bizappscommon."vwPeople"
AS SELECT
    g.*,
    addr."Line1"          AS "PrimaryAddressLine1",
    addr."Line2"          AS "PrimaryAddressLine2",
    addr."City"           AS "PrimaryAddressCity",
    addr."StateProvince"  AS "PrimaryAddressState",
    addr."PostalCode"     AS "PrimaryAddressPostalCode",
    addr."Country"        AS "PrimaryAddressCountry",
    addr."Latitude"       AS "PrimaryAddressLatitude",
    addr."Longitude"      AS "PrimaryAddressLongitude",
    addrType."Name"       AS "PrimaryAddressType",
    COALESCE(cm_email."Value", g."Email") AS "PrimaryEmail",
    COALESCE(cm_phone."Value", g."Phone") AS "PrimaryPhone",
    emp_org."ID"          AS "CurrentOrganizationID",
    emp_org."Name"        AS "CurrentOrganizationName",
    emp_rel."Title"       AS "CurrentJobTitle",
    primary_jf."JobFunctionID"   AS "PrimaryJobFunctionID",
    primary_jf."JobFunctionName" AS "PrimaryJobFunction"
FROM
    __mj_bizappscommon."vwPeopleGenerated" AS g
LEFT OUTER JOIN
    __mj_bizappscommon."AddressLink" AS al
  ON
    al."RecordID" = g."ID"::varchar(700)
    AND al."EntityID" = (
        SELECT "ID" FROM ${mjSchema}."Entity"
        WHERE "Name" = 'MJ_BizApps_Common: People'
    )
    AND al."IsPrimary" = TRUE
LEFT OUTER JOIN
    __mj_bizappscommon."Address" AS addr
  ON
    addr."ID" = al."AddressID"
LEFT OUTER JOIN
    __mj_bizappscommon."AddressType" AS addrType
  ON
    addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN
    __mj_bizappscommon."ContactMethod" AS cm_email
  ON
    cm_email."PersonID" = g."ID"
    AND cm_email."IsPrimary" = TRUE
    AND cm_email."ContactTypeID" = (
        SELECT "ID" FROM __mj_bizappscommon."ContactType"
        WHERE "Name" = 'Email'
    )
LEFT OUTER JOIN
    __mj_bizappscommon."ContactMethod" AS cm_phone
  ON
    cm_phone."PersonID" = g."ID"
    AND cm_phone."IsPrimary" = TRUE
    AND cm_phone."ContactTypeID" = (
        SELECT "ID" FROM __mj_bizappscommon."ContactType"
        WHERE "Name" = 'Mobile Phone'
    )
LEFT JOIN LATERAL (
    SELECT
        r."Title",
        r."ToOrganizationID"
    FROM
        __mj_bizappscommon."Relationship" AS r
    INNER JOIN
        __mj_bizappscommon."RelationshipType" AS rt
      ON
        rt."ID" = r."RelationshipTypeID"
    WHERE
        rt."Name" = 'Employee'
        AND r."FromPersonID" = g."ID"
        AND r."Status" = 'Active'
    ORDER BY
        r."StartDate" DESC
    LIMIT 1
) AS emp_rel ON TRUE
LEFT OUTER JOIN
    __mj_bizappscommon."Organization" AS emp_org
  ON
    emp_org."ID" = emp_rel."ToOrganizationID"
LEFT JOIN LATERAL (
    SELECT
        pjf."JobFunctionID",
        jf."Name" AS "JobFunctionName"
    FROM
        __mj_bizappscommon."PersonJobFunction" AS pjf
    INNER JOIN
        __mj_bizappscommon."JobFunction" AS jf
      ON
        jf."ID" = pjf."JobFunctionID"
    WHERE
        pjf."PersonID" = g."ID"
    ORDER BY
        pjf."Sequence" ASC,
        jf."Name" ASC
    LIMIT 1
) AS primary_jf ON TRUE$vp$;
    ELSE
        v_rebuilt_people_sql := $vp$CREATE OR REPLACE VIEW __mj_bizappscommon."vwPeople"
AS SELECT
    g.*,
    addr."Line1"          AS "PrimaryAddressLine1",
    addr."Line2"          AS "PrimaryAddressLine2",
    addr."City"           AS "PrimaryAddressCity",
    addr."StateProvince"  AS "PrimaryAddressState",
    addr."PostalCode"     AS "PrimaryAddressPostalCode",
    addr."Country"        AS "PrimaryAddressCountry",
    addr."Latitude"       AS "PrimaryAddressLatitude",
    addr."Longitude"      AS "PrimaryAddressLongitude",
    addrType."Name"       AS "PrimaryAddressType",
    COALESCE(cm_email."Value", g."Email") AS "PrimaryEmail",
    COALESCE(cm_phone."Value", g."Phone") AS "PrimaryPhone",
    emp_org."ID"          AS "CurrentOrganizationID",
    emp_org."Name"        AS "CurrentOrganizationName",
    emp_rel."Title"       AS "CurrentJobTitle"
FROM
    __mj_bizappscommon."vwPeopleGenerated" AS g
LEFT OUTER JOIN
    __mj_bizappscommon."AddressLink" AS al
  ON
    al."RecordID" = g."ID"::varchar(700)
    AND al."EntityID" = (
        SELECT "ID" FROM ${mjSchema}."Entity"
        WHERE "Name" = 'MJ_BizApps_Common: People'
    )
    AND al."IsPrimary" = TRUE
LEFT OUTER JOIN
    __mj_bizappscommon."Address" AS addr
  ON
    addr."ID" = al."AddressID"
LEFT OUTER JOIN
    __mj_bizappscommon."AddressType" AS addrType
  ON
    addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN
    __mj_bizappscommon."ContactMethod" AS cm_email
  ON
    cm_email."PersonID" = g."ID"
    AND cm_email."IsPrimary" = TRUE
    AND cm_email."ContactTypeID" = (
        SELECT "ID" FROM __mj_bizappscommon."ContactType"
        WHERE "Name" = 'Email'
    )
LEFT OUTER JOIN
    __mj_bizappscommon."ContactMethod" AS cm_phone
  ON
    cm_phone."PersonID" = g."ID"
    AND cm_phone."IsPrimary" = TRUE
    AND cm_phone."ContactTypeID" = (
        SELECT "ID" FROM __mj_bizappscommon."ContactType"
        WHERE "Name" = 'Mobile Phone'
    )
LEFT JOIN LATERAL (
    SELECT
        r."Title",
        r."ToOrganizationID"
    FROM
        __mj_bizappscommon."Relationship" AS r
    INNER JOIN
        __mj_bizappscommon."RelationshipType" AS rt
      ON
        rt."ID" = r."RelationshipTypeID"
    WHERE
        rt."Name" = 'Employee'
        AND r."FromPersonID" = g."ID"
        AND r."Status" = 'Active'
    ORDER BY
        r."StartDate" DESC
    LIMIT 1
) AS emp_rel ON TRUE
LEFT OUTER JOIN
    __mj_bizappscommon."Organization" AS emp_org
  ON
    emp_org."ID" = emp_rel."ToOrganizationID"$vp$;
    END IF;

    EXECUTE v_rebuilt_people_sql;
    BEGIN
        GRANT SELECT ON __mj_bizappscommon."vwPeople" TO "cdp_UI", "cdp_Developer", "cdp_Integration";
    EXCEPTION WHEN undefined_object THEN NULL;
    END;
    IF v_people_acl IS NOT NULL THEN
        FOR v_acl IN
            SELECT a.privilege_type,
                   CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(a.grantee)) END AS grantee
            FROM aclexplode(v_people_acl::aclitem[]) a
            WHERE a.grantee <> a.grantor
        LOOP
            EXECUTE format('GRANT %s ON %I.%I TO %s', v_acl.privilege_type, v_target_schema, 'vwPeople', v_acl.grantee);
        END LOOP;
    END IF;

    -- Recreate all other dependent views and their grants (errors propagate, never downgraded to warnings)
    IF array_length(v_views, 1) > 0 THEN
        FOR v_n IN 1..array_length(v_views, 1) LOOP
            EXECUTE format('CREATE VIEW %I.%I AS %s',
                v_views[v_n]->>'schema', v_views[v_n]->>'name', v_views[v_n]->>'def');
            IF v_views[v_n]->>'acl' IS NOT NULL THEN
                FOR v_acl IN
                    SELECT a.privilege_type,
                           CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(a.grantee)) END AS grantee
                    FROM aclexplode((v_views[v_n]->>'acl')::aclitem[]) a
                    WHERE a.grantee <> a.grantor
                LOOP
                    EXECUTE format('GRANT %s ON %I.%I TO %s',
                        v_acl.privilege_type, v_views[v_n]->>'schema', v_views[v_n]->>'name', v_acl.grantee);
                END LOOP;
            END IF;
        END LOOP;
    END IF;

    -- Recreate other dependent functions and their grants (errors propagate)
    IF array_length(v_fns, 1) > 0 THEN
        FOR v_n IN 1..array_length(v_fns, 1) LOOP
            EXECUTE v_fns[v_n]->>'def';
            IF v_fns[v_n]->>'acl' IS NOT NULL THEN
                FOR v_acl IN
                    SELECT a.privilege_type,
                           CASE WHEN a.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(a.grantee)) END AS grantee
                    FROM aclexplode((v_fns[v_n]->>'acl')::aclitem[]) a
                    WHERE a.grantee <> a.grantor
                LOOP
                    EXECUTE format('GRANT %s ON FUNCTION %s TO %s',
                        v_acl.privilege_type, v_fns[v_n]->>'sig', v_acl.grantee);
                END LOOP;
            END IF;
        END LOOP;
    END IF;
END $do$;

-- =============================================================================
-- Native PostgreSQL CodeGen CRUD functions: spCreatePerson and spUpdatePerson
-- Drops any obsolete overloads and recreates both functions with SupervisorPersonID
-- (including _clear boolean semantics) and restores EXECUTE grants.
-- =============================================================================
DO $install_person_crud$
DECLARE
    v_has_seniority BOOLEAN;
    r RECORD;
BEGIN
    SELECT EXISTS (
        SELECT 1
        FROM information_schema.columns
        WHERE table_schema = '__mj_bizappscommon'
          AND table_name = 'Person'
          AND column_name = 'SeniorityLevelID'
    ) INTO v_has_seniority;

    FOR r IN
        SELECT oid::regprocedure AS sig
        FROM pg_proc
        WHERE pronamespace = '__mj_bizappscommon'::regnamespace
          AND proname IN ('spCreatePerson', 'spUpdatePerson')
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;

    IF v_has_seniority THEN
        EXECUTE $fn$
CREATE OR REPLACE FUNCTION __mj_bizappscommon."spCreatePerson"(
    p_id uuid DEFAULT NULL::uuid,
    p_firstname character varying DEFAULT NULL::character varying,
    p_lastname character varying DEFAULT NULL::character varying,
    p_middlename_clear boolean DEFAULT false,
    p_middlename character varying DEFAULT NULL::character varying,
    p_prefix_clear boolean DEFAULT false,
    p_prefix character varying DEFAULT NULL::character varying,
    p_suffix_clear boolean DEFAULT false,
    p_suffix character varying DEFAULT NULL::character varying,
    p_preferredname_clear boolean DEFAULT false,
    p_preferredname character varying DEFAULT NULL::character varying,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_dateofbirth_clear boolean DEFAULT false,
    p_dateofbirth date DEFAULT NULL::date,
    p_gender_clear boolean DEFAULT false,
    p_gender character varying DEFAULT NULL::character varying,
    p_photourl_clear boolean DEFAULT false,
    p_photourl character varying DEFAULT NULL::character varying,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid,
    p_supervisorpersonid_clear boolean DEFAULT false,
    p_supervisorpersonid uuid DEFAULT NULL::uuid
)
 RETURNS SETOF __mj_bizappscommon."vwPeople"
 LANGUAGE plpgsql
AS $function$
#variable_conflict use_column
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO __mj_bizappscommon."Person"
        (
            "ID",
            "FirstName",
            "LastName",
            "MiddleName",
            "Prefix",
            "Suffix",
            "PreferredName",
            "Title",
            "Email",
            "Phone",
            "DateOfBirth",
            "Gender",
            "PhotoURL",
            "Bio",
            "LinkedUserID",
            "Status",
            "SeniorityLevelID",
            "SupervisorPersonID"
        )
    VALUES
        (
            v_new_id,
            p_firstname,
            p_lastname,
            CASE WHEN p_middlename_clear = true THEN NULL ELSE COALESCE(p_middlename, NULL) END,
            CASE WHEN p_prefix_clear = true THEN NULL ELSE COALESCE(p_prefix, NULL) END,
            CASE WHEN p_suffix_clear = true THEN NULL ELSE COALESCE(p_suffix, NULL) END,
            CASE WHEN p_preferredname_clear = true THEN NULL ELSE COALESCE(p_preferredname, NULL) END,
            CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, NULL) END,
            CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, NULL) END,
            CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, NULL) END,
            CASE WHEN p_dateofbirth_clear = true THEN NULL ELSE COALESCE(p_dateofbirth, NULL) END,
            CASE WHEN p_gender_clear = true THEN NULL ELSE COALESCE(p_gender, NULL) END,
            CASE WHEN p_photourl_clear = true THEN NULL ELSE COALESCE(p_photourl, NULL) END,
            CASE WHEN p_bio_clear = true THEN NULL ELSE COALESCE(p_bio, NULL) END,
            CASE WHEN p_linkeduserid_clear = true THEN NULL ELSE COALESCE(p_linkeduserid, NULL) END,
            COALESCE(p_status, 'Active'),
            CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, NULL) END,
            CASE WHEN p_supervisorpersonid_clear = true THEN NULL ELSE COALESCE(p_supervisorpersonid, NULL) END
        );

    RETURN QUERY
    SELECT * FROM __mj_bizappscommon."vwPeople"
    WHERE "ID" = v_new_id;
END;
$function$;
$fn$;

        EXECUTE $fn$
CREATE OR REPLACE FUNCTION __mj_bizappscommon."spUpdatePerson"(
    p_id uuid,
    p_firstname character varying DEFAULT NULL::character varying,
    p_lastname character varying DEFAULT NULL::character varying,
    p_middlename_clear boolean DEFAULT false,
    p_middlename character varying DEFAULT NULL::character varying,
    p_prefix_clear boolean DEFAULT false,
    p_prefix character varying DEFAULT NULL::character varying,
    p_suffix_clear boolean DEFAULT false,
    p_suffix character varying DEFAULT NULL::character varying,
    p_preferredname_clear boolean DEFAULT false,
    p_preferredname character varying DEFAULT NULL::character varying,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_dateofbirth_clear boolean DEFAULT false,
    p_dateofbirth date DEFAULT NULL::date,
    p_gender_clear boolean DEFAULT false,
    p_gender character varying DEFAULT NULL::character varying,
    p_photourl_clear boolean DEFAULT false,
    p_photourl character varying DEFAULT NULL::character varying,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid,
    p_supervisorpersonid_clear boolean DEFAULT false,
    p_supervisorpersonid uuid DEFAULT NULL::uuid
)
 RETURNS SETOF __mj_bizappscommon."vwPeople"
 LANGUAGE plpgsql
AS $function$
#variable_conflict use_column
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE __mj_bizappscommon."Person"
    SET
        "FirstName" = COALESCE(p_firstname, "FirstName"),
        "LastName" = COALESCE(p_lastname, "LastName"),
        "MiddleName" = CASE WHEN p_middlename_clear = true THEN NULL ELSE COALESCE(p_middlename, "MiddleName") END,
        "Prefix" = CASE WHEN p_prefix_clear = true THEN NULL ELSE COALESCE(p_prefix, "Prefix") END,
        "Suffix" = CASE WHEN p_suffix_clear = true THEN NULL ELSE COALESCE(p_suffix, "Suffix") END,
        "PreferredName" = CASE WHEN p_preferredname_clear = true THEN NULL ELSE COALESCE(p_preferredname, "PreferredName") END,
        "Title" = CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, "Title") END,
        "Email" = CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, "Email") END,
        "Phone" = CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, "Phone") END,
        "DateOfBirth" = CASE WHEN p_dateofbirth_clear = true THEN NULL ELSE COALESCE(p_dateofbirth, "DateOfBirth") END,
        "Gender" = CASE WHEN p_gender_clear = true THEN NULL ELSE COALESCE(p_gender, "Gender") END,
        "PhotoURL" = CASE WHEN p_photourl_clear = true THEN NULL ELSE COALESCE(p_photourl, "PhotoURL") END,
        "Bio" = CASE WHEN p_bio_clear = true THEN NULL ELSE COALESCE(p_bio, "Bio") END,
        "LinkedUserID" = CASE WHEN p_linkeduserid_clear = true THEN NULL ELSE COALESCE(p_linkeduserid, "LinkedUserID") END,
        "Status" = COALESCE(p_status, "Status"),
        "SeniorityLevelID" = CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, "SeniorityLevelID") END,
        "SupervisorPersonID" = CASE WHEN p_supervisorpersonid_clear = true THEN NULL ELSE COALESCE(p_supervisorpersonid, "SupervisorPersonID") END,
        "__mj_UpdatedAt" = NOW() AT TIME ZONE 'UTC'
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM __mj_bizappscommon."vwPeople"
    WHERE "ID" = p_id;
END;
$function$;
$fn$;
    ELSE
        EXECUTE $fn$
CREATE OR REPLACE FUNCTION __mj_bizappscommon."spCreatePerson"(
    p_id uuid DEFAULT NULL::uuid,
    p_firstname character varying DEFAULT NULL::character varying,
    p_lastname character varying DEFAULT NULL::character varying,
    p_middlename_clear boolean DEFAULT false,
    p_middlename character varying DEFAULT NULL::character varying,
    p_prefix_clear boolean DEFAULT false,
    p_prefix character varying DEFAULT NULL::character varying,
    p_suffix_clear boolean DEFAULT false,
    p_suffix character varying DEFAULT NULL::character varying,
    p_preferredname_clear boolean DEFAULT false,
    p_preferredname character varying DEFAULT NULL::character varying,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_dateofbirth_clear boolean DEFAULT false,
    p_dateofbirth date DEFAULT NULL::date,
    p_gender_clear boolean DEFAULT false,
    p_gender character varying DEFAULT NULL::character varying,
    p_photourl_clear boolean DEFAULT false,
    p_photourl character varying DEFAULT NULL::character varying,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying,
    p_supervisorpersonid_clear boolean DEFAULT false,
    p_supervisorpersonid uuid DEFAULT NULL::uuid
)
 RETURNS SETOF __mj_bizappscommon."vwPeople"
 LANGUAGE plpgsql
AS $function$
#variable_conflict use_column
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO __mj_bizappscommon."Person"
        (
            "ID",
            "FirstName",
            "LastName",
            "MiddleName",
            "Prefix",
            "Suffix",
            "PreferredName",
            "Title",
            "Email",
            "Phone",
            "DateOfBirth",
            "Gender",
            "PhotoURL",
            "Bio",
            "LinkedUserID",
            "Status",
            "SupervisorPersonID"
        )
    VALUES
        (
            v_new_id,
            p_firstname,
            p_lastname,
            CASE WHEN p_middlename_clear = true THEN NULL ELSE COALESCE(p_middlename, NULL) END,
            CASE WHEN p_prefix_clear = true THEN NULL ELSE COALESCE(p_prefix, NULL) END,
            CASE WHEN p_suffix_clear = true THEN NULL ELSE COALESCE(p_suffix, NULL) END,
            CASE WHEN p_preferredname_clear = true THEN NULL ELSE COALESCE(p_preferredname, NULL) END,
            CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, NULL) END,
            CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, NULL) END,
            CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, NULL) END,
            CASE WHEN p_dateofbirth_clear = true THEN NULL ELSE COALESCE(p_dateofbirth, NULL) END,
            CASE WHEN p_gender_clear = true THEN NULL ELSE COALESCE(p_gender, NULL) END,
            CASE WHEN p_photourl_clear = true THEN NULL ELSE COALESCE(p_photourl, NULL) END,
            CASE WHEN p_bio_clear = true THEN NULL ELSE COALESCE(p_bio, NULL) END,
            CASE WHEN p_linkeduserid_clear = true THEN NULL ELSE COALESCE(p_linkeduserid, NULL) END,
            COALESCE(p_status, 'Active'),
            CASE WHEN p_supervisorpersonid_clear = true THEN NULL ELSE COALESCE(p_supervisorpersonid, NULL) END
        );

    RETURN QUERY
    SELECT * FROM __mj_bizappscommon."vwPeople"
    WHERE "ID" = v_new_id;
END;
$function$;
$fn$;

        EXECUTE $fn$
CREATE OR REPLACE FUNCTION __mj_bizappscommon."spUpdatePerson"(
    p_id uuid,
    p_firstname character varying DEFAULT NULL::character varying,
    p_lastname character varying DEFAULT NULL::character varying,
    p_middlename_clear boolean DEFAULT false,
    p_middlename character varying DEFAULT NULL::character varying,
    p_prefix_clear boolean DEFAULT false,
    p_prefix character varying DEFAULT NULL::character varying,
    p_suffix_clear boolean DEFAULT false,
    p_suffix character varying DEFAULT NULL::character varying,
    p_preferredname_clear boolean DEFAULT false,
    p_preferredname character varying DEFAULT NULL::character varying,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_dateofbirth_clear boolean DEFAULT false,
    p_dateofbirth date DEFAULT NULL::date,
    p_gender_clear boolean DEFAULT false,
    p_gender character varying DEFAULT NULL::character varying,
    p_photourl_clear boolean DEFAULT false,
    p_photourl character varying DEFAULT NULL::character varying,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying,
    p_supervisorpersonid_clear boolean DEFAULT false,
    p_supervisorpersonid uuid DEFAULT NULL::uuid
)
 RETURNS SETOF __mj_bizappscommon."vwPeople"
 LANGUAGE plpgsql
AS $function$
#variable_conflict use_column
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE __mj_bizappscommon."Person"
    SET
        "FirstName" = COALESCE(p_firstname, "FirstName"),
        "LastName" = COALESCE(p_lastname, "LastName"),
        "MiddleName" = CASE WHEN p_middlename_clear = true THEN NULL ELSE COALESCE(p_middlename, "MiddleName") END,
        "Prefix" = CASE WHEN p_prefix_clear = true THEN NULL ELSE COALESCE(p_prefix, "Prefix") END,
        "Suffix" = CASE WHEN p_suffix_clear = true THEN NULL ELSE COALESCE(p_suffix, "Suffix") END,
        "PreferredName" = CASE WHEN p_preferredname_clear = true THEN NULL ELSE COALESCE(p_preferredname, "PreferredName") END,
        "Title" = CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, "Title") END,
        "Email" = CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, "Email") END,
        "Phone" = CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, "Phone") END,
        "DateOfBirth" = CASE WHEN p_dateofbirth_clear = true THEN NULL ELSE COALESCE(p_dateofbirth, "DateOfBirth") END,
        "Gender" = CASE WHEN p_gender_clear = true THEN NULL ELSE COALESCE(p_gender, "Gender") END,
        "PhotoURL" = CASE WHEN p_photourl_clear = true THEN NULL ELSE COALESCE(p_photourl, "PhotoURL") END,
        "Bio" = CASE WHEN p_bio_clear = true THEN NULL ELSE COALESCE(p_bio, "Bio") END,
        "LinkedUserID" = CASE WHEN p_linkeduserid_clear = true THEN NULL ELSE COALESCE(p_linkeduserid, "LinkedUserID") END,
        "Status" = COALESCE(p_status, "Status"),
        "SupervisorPersonID" = CASE WHEN p_supervisorpersonid_clear = true THEN NULL ELSE COALESCE(p_supervisorpersonid, "SupervisorPersonID") END,
        "__mj_UpdatedAt" = NOW() AT TIME ZONE 'UTC'
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM __mj_bizappscommon."vwPeople"
    WHERE "ID" = p_id;
END;
$function$;
$fn$;
    END IF;

    BEGIN
        REVOKE EXECUTE ON FUNCTION __mj_bizappscommon."spCreatePerson" FROM "cdp_Developer";
        REVOKE EXECUTE ON FUNCTION __mj_bizappscommon."spCreatePerson" FROM "cdp_Integration";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spCreatePerson" TO "cdp_Developer", "cdp_Integration";
        REVOKE EXECUTE ON FUNCTION __mj_bizappscommon."spUpdatePerson" FROM "cdp_Developer";
        REVOKE EXECUTE ON FUNCTION __mj_bizappscommon."spUpdatePerson" FROM "cdp_Integration";
        GRANT EXECUTE ON FUNCTION __mj_bizappscommon."spUpdatePerson" TO "cdp_Developer", "cdp_Integration";
    EXCEPTION WHEN undefined_object THEN NULL;
    END;
END
$install_person_crud$;

-- ---- People field permissions: MJ snapshot rule on this host's permissions ----
WITH "RoleVerbs" AS (
    SELECT ep."RoleID",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') <> 'Deny' AND ep."CanRead" = TRUE THEN 1 ELSE 0 END) AS "AllowRead",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') <> 'Deny' AND ep."CanUpdate" = TRUE THEN 1 ELSE 0 END) AS "AllowUpdate",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') <> 'Deny' AND ep."CanCreate" = TRUE THEN 1 ELSE 0 END) AS "AllowCreate",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') =  'Deny' AND ep."CanRead" = TRUE THEN 1 ELSE 0 END) AS "DenyRead",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') =  'Deny' AND ep."CanUpdate" = TRUE THEN 1 ELSE 0 END) AS "DenyUpdate",
           MAX(CASE WHEN COALESCE(LTRIM(RTRIM(ep."Type")), 'Allow') =  'Deny' AND ep."CanCreate" = TRUE THEN 1 ELSE 0 END) AS "DenyCreate"
    FROM ${mjSchema}."EntityPermission" ep
    WHERE ep."EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
    GROUP BY ep."RoleID"
),
"RoleAccess" AS (
    SELECT "RoleID",
           CASE WHEN "AllowUpdate" = 1 AND "DenyUpdate" = 0 THEN 1 ELSE 0 END AS "RoleCanUpdate",
           CASE WHEN "AllowCreate" = 1 AND "DenyCreate" = 0 THEN 1 ELSE 0 END AS "RoleCanCreate"
    FROM "RoleVerbs"
    WHERE "AllowRead" = 1 AND "DenyRead" = 0
)
INSERT INTO ${mjSchema}."EntityFieldPermission" ("EntityFieldID", "RoleID", "ReadAccess", "UpdateAccess", "CreateAccess")
SELECT ef."ID",
       ra."RoleID",
       'Allow',
       CASE WHEN ef."AllowUpdateAPI" = TRUE AND ra."RoleCanUpdate" = 1 THEN 'Allow' ELSE 'No Access' END,
       CASE WHEN ef."AllowUpdateAPI" = TRUE AND ra."RoleCanCreate" = 1 THEN 'Allow' ELSE 'No Access' END
FROM ${mjSchema}."EntityField" ef
CROSS JOIN "RoleAccess" ra
WHERE ef."EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
  AND ef."IsPrimaryKey" = FALSE
  AND ef."IsSoftPrimaryKey" = FALSE
  AND LEFT(ef."Name", 5) <> '__mj_'
  AND NOT EXISTS (
      SELECT 1 FROM ${mjSchema}."EntityFieldPermission" x
      WHERE x."EntityFieldID" = ef."ID" AND x."RoleID" = ra."RoleID"
  );

-- =============================================================================
-- Section 2: Activity ArtifactID (from V202611261245__v6.3.x__Activity_ArtifactID)
-- =============================================================================

-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202611261245__v6.3.x__Activity_ArtifactID.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

ALTER TABLE __mj_bizappscommon."Activity"
ADD COLUMN "ArtifactID" UUID NULL /* ============================================================================= */ /* Migration: V202611261245__v6.3.x__Activity_ArtifactID.sql */ /* Description: Add nullable Activity.ArtifactID foreign key referencing */ /*              [__mj].[Artifact]([ID]) with a filtered nonclustered index */ /*              (WHERE [ArtifactID] IS NOT NULL) so Common.Activity remains a */ /*              fast Category B hybrid spine (ArtifactID stays NULL for quick */ /*              notes, calls, meetings, and emails; populated only on opt-in */ /*              MJ Doc link/expansion). Never drops, renames, or narrows */ /*              Description, Details, or any existing column. */ /* ============================================================================= */;

ALTER TABLE __mj_bizappscommon."Activity"
  ADD CONSTRAINT "FK_Activity_Artifact" FOREIGN KEY ("ArtifactID") REFERENCES "__mj"."Artifact" (
    "ID"
  );

CREATE INDEX "IDX_AUTO_MJ_FKEY_Activity_ArtifactID" ON __mj_bizappscommon."Activity"("ArtifactID")
WHERE
  NOT "ArtifactID" IS NULL;

COMMENT ON COLUMN __mj_bizappscommon."Activity"."ArtifactID" IS 'Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc.';

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c5fc4267-5216-4260-9252-7a3469109cff' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ArtifactID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c5fc4267-5216-4260-9252-7a3469109cff', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'), 'ArtifactID', 'Artifact ID', 'Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'F48D2341-8667-40BB-BCA8-87D7F80E16CD', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '4a953b15-558e-485c-998c-8b3ea5c3868e' OR ("EntityID" = 'F48D2341-8667-40BB-BCA8-87D7F80E16CD' AND "RelatedEntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "RelatedEntityJoinField" = 'ArtifactID')) THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4a953b15-558e-485c-998c-8b3ea5c3868e', 'F48D2341-8667-40BB-BCA8-87D7F80E16CD', '72E55425-8822-4E70-A075-116219CA5A5D', 'ArtifactID', 'One To Many', TRUE, TRUE, 6, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0f6231a0-d75a-4e7d-8126-9b1392f7dc2a' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Artifact')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0f6231a0-d75a-4e7d-8126-9b1392f7dc2a', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'), 'Artifact', 'Artifact', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- Resolve unhandled T-SQL EXEC spUpdateEntityFieldRelatedEntityNameFieldMap (native PG function)
DO $$
BEGIN
  PERFORM __mj."spUpdateEntityFieldRelatedEntityNameFieldMap"(
    p_entityfieldid             := 'c5fc4267-5216-4260-9252-7a3469109cff'::uuid,
    p_relatedentitynamefieldmap := 'Artifact'
  );
END $$;

-- ===================== CodeGen (native PG, baked) =====================

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: Index for Foreign Keys
-- ============================================================
-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivityTypeID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_type_id"
            ON "__mj_bizappscommon"."Activity" ("ActivityTypeID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ParentActivityID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_parent_activity_id"
            ON "__mj_bizappscommon"."Activity" ("ParentActivityID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'LoggedByUserID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_logged_by_user_id"
            ON "__mj_bizappscommon"."Activity" ("LoggedByUserID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'AddressID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_address_id"
            ON "__mj_bizappscommon"."Activity" ("AddressID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ActivitySyncConnectionID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_sync_connection_id"
            ON "__mj_bizappscommon"."Activity" ("ActivitySyncConnectionID");
    END IF;
END
$$;

-- Skipped when another non-partial index already leads with the column.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM pg_index ix
        INNER JOIN pg_class t ON t.oid = ix.indrelid
        INNER JOIN pg_namespace n ON n.oid = t.relnamespace
        WHERE n.nspname = '__mj_bizappscommon'
          AND t.relname = 'Activity'
          AND ix.indpred IS NULL
          AND ix.indnkeyatts >= 1
              AND ix.indkey[0] = (SELECT a.attnum FROM pg_attribute a WHERE a.attrelid = t.oid AND a.attname = 'ArtifactID')
    ) THEN
        CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_artifact_id"
            ON "__mj_bizappscommon"."Activity" ("ArtifactID");
    END IF;
END
$$;

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_hierarchy_meta
-- ============================================================

------------------------------------------------------------
----- HIERARCHY METADATA FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_hierarchy_meta"(
    p_record_id UUID,
    p_parent_id UUID
) RETURNS TABLE (
    "RootID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
) AS $$
    WITH RECURSIVE cte_ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS depth,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_record_id

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c.depth + 1 AS depth,
            '/' || p."ID"::TEXT || c.path AS path
        FROM
            "__mj_bizappscommon"."Activity" p
        INNER JOIN
            cte_ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c.depth < 100
    )
    SELECT
        a."ID" AS "RootID",
        a.depth::INTEGER AS "Depth",
        a.path::TEXT AS "Path",
        (ch.child_count = 0)::BOOLEAN AS "IsLeaf",
        ch.child_count AS "ChildCount"
    FROM
        cte_ancestors a
    CROSS JOIN LATERAL (
        SELECT COUNT(1)::INTEGER AS child_count
        FROM "__mj_bizappscommon"."Activity"
        WHERE "ParentActivityID" = p_record_id
    ) ch
    WHERE
        a."ParentActivityID" IS NULL OR p_parent_id IS NULL
    ORDER BY
        a.depth DESC
    LIMIT 1;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_descendants
-- ============================================================

------------------------------------------------------------
----- DESCENDANTS FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_descendants"(
    p_root_id UUID,
    p_max_depth INTEGER DEFAULT NULL
) RETURNS TABLE (
    "ID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
) AS $$
    WITH RECURSIVE cte_descendants AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS relative_depth,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_root_id

        UNION ALL

        SELECT
            c."ID",
            c."ParentActivityID",
            p.relative_depth + 1 AS relative_depth,
            p.path || c."ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity" c
        INNER JOIN
            cte_descendants p ON c."ParentActivityID" = p."ID"
        WHERE
            (p_max_depth IS NULL OR p.relative_depth < p_max_depth)
            AND p.relative_depth < 100
    )
    SELECT
        d."ID" AS "ID",
        d.relative_depth AS "Depth",
        d.path AS "Path",
        (NOT EXISTS (SELECT 1 FROM "__mj_bizappscommon"."Activity" WHERE "ParentActivityID" = d."ID"))::BOOLEAN AS "IsLeaf",
        (SELECT COUNT(1)::INTEGER FROM "__mj_bizappscommon"."Activity" WHERE "ParentActivityID" = d."ID") AS "ChildCount"
    FROM
        cte_descendants d;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_ancestors
-- ============================================================

------------------------------------------------------------
----- ANCESTORS FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_ancestors"(
    p_record_id UUID
) RETURNS TABLE (
    "ID" UUID,
    "LevelUp" INTEGER,
    "Path" TEXT
) AS $$
    WITH RECURSIVE cte_ancestors AS (
        SELECT
            "ID",
            "ParentActivityID",
            0 AS level_up,
            '/' || "ID"::TEXT || '/' AS path
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = p_record_id

        UNION ALL

        SELECT
            p."ID",
            p."ParentActivityID",
            c.level_up + 1 AS level_up,
            '/' || p."ID"::TEXT || c.path AS path
        FROM
            "__mj_bizappscommon"."Activity" p
        INNER JOIN
            cte_ancestors c ON p."ID" = c."ParentActivityID"
        WHERE
            c.level_up < 100
    )
    SELECT
        a."ID" AS "ID",
        a.level_up AS "LevelUp",
        a.path AS "Path"
    FROM
        cte_ancestors a;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: fn_activity_parent_activity_id_get_root_id
-- ============================================================

------------------------------------------------------------
----- ROOT ID FUNCTION FOR: Activity.ParentActivityID
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_activity_parent_activity_id_get_root_id"(
    p_record_id UUID,
    p_parent_id UUID
) RETURNS UUID AS $$
    WITH RECURSIVE cte_root_parent AS (
        -- Anchor: Start from p_parent_id if not null, otherwise start from p_record_id
        SELECT
            "ID",
            "ParentActivityID",
            "ID" AS root_parent_id,
            0 AS depth
        FROM
            "__mj_bizappscommon"."Activity"
        WHERE
            "ID" = COALESCE(p_parent_id, p_record_id)

        UNION ALL

        -- Recursive: Keep going up the hierarchy
        SELECT
            c."ID",
            c."ParentActivityID",
            c."ID" AS root_parent_id,
            p.depth + 1 AS depth
        FROM
            "__mj_bizappscommon"."Activity" c
        INNER JOIN
            cte_root_parent p ON c."ID" = p."ParentActivityID"
        WHERE
            p.depth < 100  -- Prevent infinite loops
    )
    SELECT root_parent_id
    FROM cte_root_parent
    WHERE "ParentActivityID" IS NULL
    ORDER BY root_parent_id
    LIMIT 1;
$$ LANGUAGE sql STABLE;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: vwActivities
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activities
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Activity
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivities"
AS
SELECT
    a.*,
    mjbizappscommonActivityType_ActivityTypeID."Name" AS "ActivityType",
    mjbizappscommonActivity_ParentActivityID."Title" AS "ParentActivity",
    MJUser_LoggedByUserID."Name" AS "LoggedByUser",
    mjbizappscommonAddress_AddressID."DisplayName" AS "Address",
    mjbizappscommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    MJArtifact_ArtifactID."Name" AS "Artifact",
    hier_ParentActivityID."RootID" AS "RootParentActivityID",
    hier_ParentActivityID."Depth" AS "ParentActivityIDDepth",
    hier_ParentActivityID."Path" AS "ParentActivityIDPath",
    hier_ParentActivityID."IsLeaf" AS "ParentActivityIDIsLeaf",
    hier_ParentActivityID."ChildCount" AS "ParentActivityIDChildCount"
FROM
    "__mj_bizappscommon"."Activity" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjbizappscommonActivityType_ActivityTypeID
  ON
    "a"."ActivityTypeID" = mjbizappscommonActivityType_ActivityTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Activity" AS mjbizappscommonActivity_ParentActivityID
  ON
    "a"."ParentActivityID" = mjbizappscommonActivity_ParentActivityID."ID"
LEFT OUTER JOIN
    "__mj"."User" AS MJUser_LoggedByUserID
  ON
    "a"."LoggedByUserID" = MJUser_LoggedByUserID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Address" AS mjbizappscommonAddress_AddressID
  ON
    "a"."AddressID" = mjbizappscommonAddress_AddressID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjbizappscommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjbizappscommonActivitySyncConnection_ActivitySyncConnectionID."ID"
LEFT OUTER JOIN
    "__mj"."Artifact" AS MJArtifact_ArtifactID
  ON
    "a"."ArtifactID" = MJArtifact_ArtifactID."ID"

LEFT JOIN LATERAL "__mj_bizappscommon"."fn_activity_parent_activity_id_get_hierarchy_meta"(a."ID", a."ParentActivityID") AS hier_ParentActivityID ON true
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
        AND tc.relname = 'vwActivities'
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
                           AND tc.relname = 'vwActivities'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivities" CASCADE;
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
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivity"(
    p_id UUID DEFAULT NULL,
    p_activitytypeid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore decimal(4, 3) DEFAULT NULL,
    p_artifactid_clear boolean DEFAULT false,
    p_artifactid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Activity"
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
                "ArtifactID"
        )
    VALUES
        (
            v_new_id,
            p_activitytypeid,
                p_startedat,
                CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, NULL) END,
                p_title,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                p_direction,
                COALESCE(p_status, 'Logged'),
                CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, NULL) END,
                COALESCE(p_visibility, 'Internal'),
                COALESCE(p_source, 'Manual'),
                CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, NULL) END,
                CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, NULL) END,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, NULL) END,
                p_loggedbyuserid,
                CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, NULL) END,
                CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, NULL) END,
                CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, NULL) END,
                CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, NULL) END,
                CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, NULL) END,
                CASE WHEN p_artifactid_clear = true THEN NULL ELSE COALESCE(p_artifactid, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_UI";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivity"(
    p_id UUID,
    p_activitytypeid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore decimal(4, 3) DEFAULT NULL,
    p_artifactid_clear boolean DEFAULT false,
    p_artifactid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Activity"
    SET
        "ActivityTypeID" = COALESCE(p_activitytypeid, "ActivityTypeID"),
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "EndedAt" = CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, "EndedAt") END,
        "Title" = COALESCE(p_title, "Title"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Direction" = COALESCE(p_direction, "Direction"),
        "Status" = COALESCE(p_status, "Status"),
        "Outcome" = CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, "Outcome") END,
        "Visibility" = COALESCE(p_visibility, "Visibility"),
        "Source" = COALESCE(p_source, "Source"),
        "SourceSystem" = CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, "SourceSystem") END,
        "ExternalID" = CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, "ExternalID") END,
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "ParentActivityID" = CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, "ParentActivityID") END,
        "LoggedByUserID" = COALESCE(p_loggedbyuserid, "LoggedByUserID"),
        "Location" = CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, "Location") END,
        "AddressID" = CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, "AddressID") END,
        "ActivitySyncConnectionID" = CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID") END,
        "Details" = CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, "Details") END,
        "SentimentScore" = CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, "SentimentScore") END,
        "ArtifactID" = CASE WHEN p_artifactid_clear = true THEN NULL ELSE COALESCE(p_artifactid, "ArtifactID") END,
        "__mj_UpdatedAt" = (NOW() AT TIME ZONE 'UTC')
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity" ON "__mj_bizappscommon"."Activity";

CREATE TRIGGER "trg_update_activity"
BEFORE UPDATE ON "__mj_bizappscommon"."Activity"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivity"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."Activity"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Integration";

-- =============================================================================
-- Section 3: RecordAccess Common Closures, Projections, and RLS (from V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS)
-- =============================================================================

-- =============================================================================
-- MemberJunction PostgreSQL Migration
-- Counterpart of V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.sql
-- Slice 5A: bizapps-common Record Access Framework Adoption
-- =============================================================================
-- Plan: plans/mj-core-record-access-framework.md (Section 6.4 & Section 7 Slice 5)
--
-- Scope:
--   1. Least-privilege SELECT grants for mj_rls_bypass on Common source tables.
--   2. Generated stored "RecordUUID" column + partial index on "ActivityLink"
--      matching MJ Core CompositeKey ('ID|<uuid>' + raw UUID) extraction.
--   3. Cycle-safe, deadlock-free hierarchy closure triggers into __mj."RecordHierarchyClosure":
--        - Person.SupervisorPersonID  (Scope = 'Reporting',   MaxDepth = 32)
--        - Organization.ParentID      (Scope = 'Membership',  MaxDepth = 32)
--        - Activity.ParentActivityID  (Scope = 'Containment', Visibility <> 'Private', MaxDepth = 32)
--   4. User <-> Person <-> Organization PrincipalGroupMember projection triggers:
--        - Person.LinkedUserID -> PrincipalType = 'Person' ('Reporting', TierLevel = 0)
--        - Relationship (Person <-> Organization) -> PrincipalType = 'Organization' ('Membership', TierLevel = 1)
--        - Organization.LinkedCompanyID <-> Employee -> PrincipalType = 'Organization' ('Membership', TierLevel = 1)
--   5. Tier-1 EntityAccessPolicy grant projection trigger on Activity.LoggedByUserID
--      -> __mj."RecordAccessGrant" (SourceKind = 'Owner', InheritUpHierarchy = TRUE, PropagatesToLinked = FALSE).
--   6. Atomic DO block: idempotent closure, PrincipalGroupMember, and RecordAccessGrant
--      backfill followed immediately by flipping Entity."RecordAccessModel" = 'RecordGrant'
--      (and "HasContainmentClosure" = TRUE on Activities).
--   7. Mark vwPersonReportingChain as retired from RLS (retained for legacy reporting only).
-- =============================================================================

SET standard_conforming_strings = on;
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;

-- -----------------------------------------------------------------------------
-- 1. Least-privilege grants for mj_rls_bypass
-- -----------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'mj_rls_bypass') THEN
        GRANT USAGE ON SCHEMA __mj_bizappscommon TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."Person" TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."Organization" TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."Relationship" TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."RelationshipType" TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."Activity" TO mj_rls_bypass;
        GRANT SELECT ON __mj_bizappscommon."ActivityLink" TO mj_rls_bypass;
        GRANT SELECT ON __mj."User" TO mj_rls_bypass;
        GRANT SELECT ON __mj."Employee" TO mj_rls_bypass;
        GRANT SELECT, INSERT, UPDATE, DELETE ON __mj."PrincipalGroupMember" TO mj_rls_bypass;
        GRANT SELECT, INSERT, UPDATE, DELETE ON __mj."RecordHierarchyClosure" TO mj_rls_bypass;
        GRANT SELECT, INSERT, UPDATE, DELETE ON __mj."RecordAccessGrant" TO mj_rls_bypass;
    END IF;
END $$;

-- -----------------------------------------------------------------------------
-- 2. Stored generated "RecordUUID" column + partial index on "ActivityLink"
-- -----------------------------------------------------------------------------
ALTER TABLE __mj_bizappscommon."ActivityLink"
    ADD COLUMN IF NOT EXISTS "RecordUUID" UUID GENERATED ALWAYS AS (
        CASE
            WHEN btrim("RecordID", E' \t\r\n\f\v\u00a0') ~* '^id\|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN substring(btrim("RecordID", E' \t\r\n\f\v\u00a0') FROM 4 FOR 36)::uuid
            WHEN btrim("RecordID", E' \t\r\n\f\v\u00a0') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
                THEN btrim("RecordID", E' \t\r\n\f\v\u00a0')::uuid
            ELSE NULL
        END
    ) STORED;

CREATE INDEX IF NOT EXISTS "IDX_ActivityLink_EntityID_RecordUUID"
    ON __mj_bizappscommon."ActivityLink" ("EntityID", "RecordUUID")
    INCLUDE ("ActivityID", "Role")
    WHERE "EntityID" IS NOT NULL;

COMMENT ON COLUMN __mj_bizappscommon."ActivityLink"."RecordUUID"
    IS 'Stored generated UUID extracted deterministically from RecordID (raw UUID or ''ID|<uuid>'' CompositeKey format) for indexed RecordAccessGrant RLS seeks.';

INSERT INTO __mj."EntityField" (
    "ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale",
    "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed",
    "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI",
    "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique",
    "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt"
)
SELECT
    '4ed775e0-cc02-4bff-b76c-0d1caae2ee53'::uuid,
    '9C48DF77-E4A1-4ADB-AABF-916F5798B894'::uuid,
    (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM __mj."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894'::uuid),
    'RecordUUID', 'Record UUID',
    'Stored generated UUID extracted deterministically from RecordID (raw UUID or ''ID|<uuid>'' CompositeKey format) for indexed RecordAccessGrant RLS seeks.',
    'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, TRUE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW()
WHERE NOT EXISTS (
    SELECT 1 FROM __mj."EntityField"
    WHERE "ID" = '4ed775e0-cc02-4bff-b76c-0d1caae2ee53'::uuid
       OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894'::uuid AND "Name" = 'RecordUUID')
);

-- -----------------------------------------------------------------------------
-- 3a. Hierarchy closure trigger: Person.SupervisorPersonID ('Reporting')
--     EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_deleted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_parents UUID[] := ARRAY[]::uuid[];
    v_moved_ids UUID[] := ARRAY[]::uuid[];
    v_moved_parents UUID[] := ARRAY[]::uuid[];
BEGIN
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        IF EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = n."SupervisorPersonID") THEN
            RAISE EXCEPTION 'Hierarchy cycle detected in MJ_BizApps_Common: People (SupervisorPersonID): a record cannot be its own ancestor.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o;
    ELSIF TG_OP = 'INSERT' THEN
        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."SupervisorPersonID"), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n;
    ELSIF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."SupervisorPersonID" IS DISTINCT FROM o."SupervisorPersonID"
        ) THEN
            RETURN NULL;
        END IF;

        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o
        WHERE NOT EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = o."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."SupervisorPersonID"), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n
        WHERE NOT EXISTS (SELECT 1 FROM old_tbl AS o WHERE o."ID" = n."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."SupervisorPersonID"), ARRAY[]::uuid[])
        INTO v_moved_ids, v_moved_parents
        FROM new_tbl AS n
        INNER JOIN old_tbl AS o ON o."ID" = n."ID"
        WHERE n."SupervisorPersonID" IS DISTINCT FROM o."SupervisorPersonID";
    END IF;

    IF COALESCE(array_length(v_deleted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_inserted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_moved_ids, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    PERFORM __mj."fn_mj_rls_apply_hierarchy_closure_delta"(
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
        'Reporting',
        32,
        'MJ_BizApps_Common: People (SupervisorPersonID)',
        v_deleted_ids,
        v_inserted_ids,
        v_inserted_parents,
        v_moved_ids,
        v_moved_parents
    );

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgPerson_SupervisorPersonID_HierarchyClosure_ins" ON __mj_bizappscommon."Person";
DROP TRIGGER IF EXISTS "trgPerson_SupervisorPersonID_HierarchyClosure_upd" ON __mj_bizappscommon."Person";
DROP TRIGGER IF EXISTS "trgPerson_SupervisorPersonID_HierarchyClosure_del" ON __mj_bizappscommon."Person";

CREATE TRIGGER "trgPerson_SupervisorPersonID_HierarchyClosure_ins"
AFTER INSERT ON __mj_bizappscommon."Person"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"();

CREATE TRIGGER "trgPerson_SupervisorPersonID_HierarchyClosure_upd"
AFTER UPDATE ON __mj_bizappscommon."Person"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"();

CREATE TRIGGER "trgPerson_SupervisorPersonID_HierarchyClosure_del"
AFTER DELETE ON __mj_bizappscommon."Person"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"();

-- -----------------------------------------------------------------------------
-- 3b. Hierarchy closure trigger: Organization.ParentID ('Membership')
--     EntityID = 'C70448F9-9792-41D7-A82C-784B66429D54'
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_deleted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_parents UUID[] := ARRAY[]::uuid[];
    v_moved_ids UUID[] := ARRAY[]::uuid[];
    v_moved_parents UUID[] := ARRAY[]::uuid[];
BEGIN
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        IF EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = n."ParentID") THEN
            RAISE EXCEPTION 'Hierarchy cycle detected in MJ_BizApps_Common: Organizations (ParentID): a record cannot be its own ancestor.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o;
    ELSIF TG_OP = 'INSERT' THEN
        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."ParentID"), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n;
    ELSIF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."ParentID" IS DISTINCT FROM o."ParentID"
        ) THEN
            RETURN NULL;
        END IF;

        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o
        WHERE NOT EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = o."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."ParentID"), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n
        WHERE NOT EXISTS (SELECT 1 FROM old_tbl AS o WHERE o."ID" = n."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(n."ParentID"), ARRAY[]::uuid[])
        INTO v_moved_ids, v_moved_parents
        FROM new_tbl AS n
        INNER JOIN old_tbl AS o ON o."ID" = n."ID"
        WHERE n."ParentID" IS DISTINCT FROM o."ParentID";
    END IF;

    IF COALESCE(array_length(v_deleted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_inserted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_moved_ids, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    PERFORM __mj."fn_mj_rls_apply_hierarchy_closure_delta"(
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        32,
        'MJ_BizApps_Common: Organizations (ParentID)',
        v_deleted_ids,
        v_inserted_ids,
        v_inserted_parents,
        v_moved_ids,
        v_moved_parents
    );

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgOrganization_ParentID_HierarchyClosure_ins" ON __mj_bizappscommon."Organization";
DROP TRIGGER IF EXISTS "trgOrganization_ParentID_HierarchyClosure_upd" ON __mj_bizappscommon."Organization";
DROP TRIGGER IF EXISTS "trgOrganization_ParentID_HierarchyClosure_del" ON __mj_bizappscommon."Organization";

CREATE TRIGGER "trgOrganization_ParentID_HierarchyClosure_ins"
AFTER INSERT ON __mj_bizappscommon."Organization"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"();

CREATE TRIGGER "trgOrganization_ParentID_HierarchyClosure_upd"
AFTER UPDATE ON __mj_bizappscommon."Organization"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"();

CREATE TRIGGER "trgOrganization_ParentID_HierarchyClosure_del"
AFTER DELETE ON __mj_bizappscommon."Organization"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"();

-- -----------------------------------------------------------------------------
-- 3c. Hierarchy closure trigger: Activity.ParentActivityID ('Containment')
--     Suppresses Depth > 0 ancestor edges when Visibility = 'Private'.
--     EntityID = '72E55425-8822-4E70-A075-116219CA5A5D'
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_deleted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_ids UUID[] := ARRAY[]::uuid[];
    v_inserted_parents UUID[] := ARRAY[]::uuid[];
    v_moved_ids UUID[] := ARRAY[]::uuid[];
    v_moved_parents UUID[] := ARRAY[]::uuid[];
BEGIN
    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        IF EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = n."ParentActivityID") THEN
            RAISE EXCEPTION 'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): a record cannot be its own ancestor.'
                USING ERRCODE = 'check_violation';
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o;
    ELSIF TG_OP = 'INSERT' THEN
        PERFORM pg_catalog.pg_advisory_xact_lock(
            pg_catalog.hashtext('MJ_RHC'),
            pg_catalog.hashtext(('72E55425-8822-4E70-A075-116219CA5A5D'::uuid)::text || ':Containment')
        );
        IF EXISTS (
            WITH RECURSIVE phys_anc AS (
                SELECT n."ID" AS start_id, n."ParentActivityID" AS anc_id, ARRAY[n."ID"] AS path
                FROM new_tbl AS n
                WHERE n."ParentActivityID" IS NOT NULL
                UNION ALL
                SELECT p.start_id, t."ParentActivityID", p.path || p.anc_id
                FROM phys_anc AS p
                INNER JOIN __mj_bizappscommon."Activity" AS t ON t."ID" = p.anc_id
                WHERE t."ParentActivityID" IS NOT NULL
                  AND p.anc_id <> p.start_id
                  AND NOT (p.anc_id = ANY(p.path))
            )
            SELECT 1 FROM phys_anc WHERE anc_id = start_id
        ) THEN
            RAISE EXCEPTION 'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): target parent is within subtree.'
                USING ERRCODE = 'check_violation';
        END IF;

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(CASE WHEN n."Visibility" <> 'Private' THEN n."ParentActivityID" ELSE NULL::uuid END), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n;
    ELSIF TG_OP = 'UPDATE' THEN
        IF EXISTS (
            SELECT 1 FROM new_tbl AS n INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE o."ParentActivityID" IS DISTINCT FROM n."ParentActivityID"
        ) THEN
            PERFORM pg_catalog.pg_advisory_xact_lock(
                pg_catalog.hashtext('MJ_RHC'),
                pg_catalog.hashtext(('72E55425-8822-4E70-A075-116219CA5A5D'::uuid)::text || ':Containment')
            );
            IF EXISTS (
                WITH RECURSIVE phys_anc AS (
                    SELECT n."ID" AS start_id, n."ParentActivityID" AS anc_id, ARRAY[n."ID"] AS path
                    FROM new_tbl AS n
                    WHERE n."ParentActivityID" IS NOT NULL
                      AND EXISTS (SELECT 1 FROM old_tbl AS o WHERE o."ID" = n."ID" AND o."ParentActivityID" IS DISTINCT FROM n."ParentActivityID")
                    UNION ALL
                    SELECT p.start_id, t."ParentActivityID", p.path || p.anc_id
                    FROM phys_anc AS p
                    INNER JOIN __mj_bizappscommon."Activity" AS t ON t."ID" = p.anc_id
                    WHERE t."ParentActivityID" IS NOT NULL
                      AND p.anc_id <> p.start_id
                      AND NOT (p.anc_id = ANY(p.path))
                )
                SELECT 1 FROM phys_anc WHERE anc_id = start_id
            ) THEN
                RAISE EXCEPTION 'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): target parent is within subtree.'
                    USING ERRCODE = 'check_violation';
            END IF;
        END IF;

        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE (CASE WHEN n."Visibility" <> 'Private' THEN n."ParentActivityID" ELSE NULL::uuid END)
                  IS DISTINCT FROM
                  (CASE WHEN o."Visibility" <> 'Private' THEN o."ParentActivityID" ELSE NULL::uuid END)
        ) THEN
            RETURN NULL;
        END IF;

        SELECT COALESCE(array_agg(o."ID"), ARRAY[]::uuid[])
        INTO v_deleted_ids
        FROM old_tbl AS o
        WHERE NOT EXISTS (SELECT 1 FROM new_tbl AS n WHERE n."ID" = o."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(CASE WHEN n."Visibility" <> 'Private' THEN n."ParentActivityID" ELSE NULL::uuid END), ARRAY[]::uuid[])
        INTO v_inserted_ids, v_inserted_parents
        FROM new_tbl AS n
        WHERE NOT EXISTS (SELECT 1 FROM old_tbl AS o WHERE o."ID" = n."ID");

        SELECT
            COALESCE(array_agg(n."ID"), ARRAY[]::uuid[]),
            COALESCE(array_agg(CASE WHEN n."Visibility" <> 'Private' THEN n."ParentActivityID" ELSE NULL::uuid END), ARRAY[]::uuid[])
        INTO v_moved_ids, v_moved_parents
        FROM new_tbl AS n
        INNER JOIN old_tbl AS o ON o."ID" = n."ID"
        WHERE (CASE WHEN n."Visibility" <> 'Private' THEN n."ParentActivityID" ELSE NULL::uuid END)
              IS DISTINCT FROM
              (CASE WHEN o."Visibility" <> 'Private' THEN o."ParentActivityID" ELSE NULL::uuid END);
    END IF;

    IF COALESCE(array_length(v_deleted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_inserted_ids, 1), 0) = 0
       AND COALESCE(array_length(v_moved_ids, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    PERFORM __mj."fn_mj_rls_apply_hierarchy_closure_delta"(
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        'Containment',
        32,
        'MJ_BizApps_Common: Activities (ParentActivityID)',
        v_deleted_ids,
        v_inserted_ids,
        v_inserted_parents,
        v_moved_ids,
        v_moved_parents
    );

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgActivity_ParentActivityID_HierarchyClosure_ins" ON __mj_bizappscommon."Activity";
DROP TRIGGER IF EXISTS "trgActivity_ParentActivityID_HierarchyClosure_upd" ON __mj_bizappscommon."Activity";
DROP TRIGGER IF EXISTS "trgActivity_ParentActivityID_HierarchyClosure_del" ON __mj_bizappscommon."Activity";

CREATE TRIGGER "trgActivity_ParentActivityID_HierarchyClosure_ins"
AFTER INSERT ON __mj_bizappscommon."Activity"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"();

CREATE TRIGGER "trgActivity_ParentActivityID_HierarchyClosure_upd"
AFTER UPDATE ON __mj_bizappscommon."Activity"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"();

CREATE TRIGGER "trgActivity_ParentActivityID_HierarchyClosure_del"
AFTER DELETE ON __mj_bizappscommon."Activity"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"();

-- -----------------------------------------------------------------------------
-- 4a. PrincipalGroupMember projection trigger: Person <-> User (+ cascade Relationship -> Org)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_affected_people UUID[];
    v_affected_rels UUID[];
    v_today_utc DATE := (NOW() AT TIME ZONE 'UTC')::date;
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."LinkedUserID" IS DISTINCT FROM o."LinkedUserID"
               OR n."Status" IS DISTINCT FROM o."Status"
        ) THEN
            RETURN NULL;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(DISTINCT o."ID"), ARRAY[]::uuid[]) INTO v_affected_people FROM old_tbl AS o;
    ELSIF TG_OP = 'INSERT' THEN
        SELECT COALESCE(array_agg(DISTINCT n."ID"), ARRAY[]::uuid[]) INTO v_affected_people FROM new_tbl AS n;
    ELSE
        SELECT COALESCE(array_agg(DISTINCT src."ID"), ARRAY[]::uuid[]) INTO v_affected_people
        FROM (SELECT "ID" FROM old_tbl UNION SELECT "ID" FROM new_tbl) AS src;
    END IF;

    IF COALESCE(array_length(v_affected_people, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    DELETE FROM __mj."PrincipalGroupMember" AS pgm
    WHERE pgm."SourceEntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid
      AND pgm."PrincipalType" = 'Person'
      AND pgm."SourceRecordKey" IN (SELECT lower(id::text) FROM unnest(v_affected_people) AS id);

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        INSERT INTO __mj."PrincipalGroupMember"
            ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
             "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
        SELECT
            'Person',
            i."ID",
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
            'Reporting',
            'User',
            i."LinkedUserID",
            0,
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
            lower(i."ID"::text),
            TRUE,
            NULL::timestamptz
        FROM new_tbl AS i
        WHERE i."LinkedUserID" IS NOT NULL
          AND i."LinkedUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid
          AND i."Status" = 'Active';
    END IF;

    SELECT COALESCE(array_agg(DISTINCT r."ID"), ARRAY[]::uuid[])
    INTO v_affected_rels
    FROM __mj_bizappscommon."Relationship" AS r
    WHERE r."FromPersonID" = ANY(v_affected_people) OR r."ToPersonID" = ANY(v_affected_people);

    IF COALESCE(array_length(v_affected_rels, 1), 0) > 0 THEN
        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."SourceRecordKey" IN (SELECT lower(id::text) FROM unnest(v_affected_rels) AS id);

        INSERT INTO __mj."PrincipalGroupMember"
            ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
             "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
        SELECT
            'Organization',
            COALESCE(r."ToOrganizationID", r."FromOrganizationID"),
            'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
            'Membership',
            'User',
            p."LinkedUserID",
            1,
            '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid,
            lower(r."ID"::text),
            TRUE,
            CASE WHEN r."EndDate" IS NOT NULL THEN ((r."EndDate" + INTERVAL '1 day') AT TIME ZONE 'UTC') ELSE NULL::timestamptz END
        FROM __mj_bizappscommon."Relationship" AS r
        INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
            ON rt."ID" = r."RelationshipTypeID"
           AND rt."IsActive" = TRUE
           AND rt."Category" = 'PersonToOrganization'
           AND rt."Name" IN ('Employee', 'Board Member', 'Member')
        INNER JOIN __mj_bizappscommon."Person" AS p
            ON p."ID" = COALESCE(r."FromPersonID", r."ToPersonID")
        WHERE r."ID" = ANY(v_affected_rels)
          AND r."Status" = 'Active'
          AND (r."StartDate" IS NULL OR r."StartDate" <= v_today_utc)
          AND (r."EndDate" IS NULL OR r."EndDate" >= v_today_utc)
          AND (
              (r."FromPersonID" IS NOT NULL AND r."ToOrganizationID" IS NOT NULL)
              OR (r."ToPersonID" IS NOT NULL AND r."FromOrganizationID" IS NOT NULL)
          )
          AND p."Status" = 'Active'
          AND p."LinkedUserID" IS NOT NULL
          AND p."LinkedUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;
    END IF;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgPerson_ProjectPrincipalGroupMember_ins" ON __mj_bizappscommon."Person";
DROP TRIGGER IF EXISTS "trgPerson_ProjectPrincipalGroupMember_upd" ON __mj_bizappscommon."Person";
DROP TRIGGER IF EXISTS "trgPerson_ProjectPrincipalGroupMember_del" ON __mj_bizappscommon."Person";

CREATE TRIGGER "trgPerson_ProjectPrincipalGroupMember_ins"
AFTER INSERT ON __mj_bizappscommon."Person"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgPerson_ProjectPrincipalGroupMember_upd"
AFTER UPDATE ON __mj_bizappscommon."Person"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgPerson_ProjectPrincipalGroupMember_del"
AFTER DELETE ON __mj_bizappscommon."Person"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"();

-- -----------------------------------------------------------------------------
-- 4b. PrincipalGroupMember projection trigger: Relationship (Person <-> Org)
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_today_utc DATE := (NOW() AT TIME ZONE 'UTC')::date;
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."SourceRecordKey" IN (SELECT DISTINCT lower(o."ID"::text) FROM old_tbl AS o);
        RETURN NULL;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."FromPersonID" IS DISTINCT FROM o."FromPersonID"
               OR n."ToPersonID" IS DISTINCT FROM o."ToPersonID"
               OR n."FromOrganizationID" IS DISTINCT FROM o."FromOrganizationID"
               OR n."ToOrganizationID" IS DISTINCT FROM o."ToOrganizationID"
               OR n."RelationshipTypeID" IS DISTINCT FROM o."RelationshipTypeID"
               OR n."Status" IS DISTINCT FROM o."Status"
               OR n."StartDate" IS DISTINCT FROM o."StartDate"
               OR n."EndDate" IS DISTINCT FROM o."EndDate"
        ) THEN
            RETURN NULL;
        END IF;

        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."SourceRecordKey" IN (
              SELECT lower(o."ID"::text) FROM old_tbl AS o
              UNION
              SELECT lower(n."ID"::text) FROM new_tbl AS n
          );
    ELSE
        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."SourceRecordKey" IN (SELECT DISTINCT lower(n."ID"::text) FROM new_tbl AS n);
    END IF;

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT
        'Organization',
        COALESCE(i."ToOrganizationID", i."FromOrganizationID"),
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        'User',
        p."LinkedUserID",
        1,
        '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid,
        lower(i."ID"::text),
        TRUE,
        CASE WHEN i."EndDate" IS NOT NULL THEN ((i."EndDate" + INTERVAL '1 day') AT TIME ZONE 'UTC') ELSE NULL::timestamptz END
    FROM new_tbl AS i
    INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
        ON rt."ID" = i."RelationshipTypeID"
       AND rt."IsActive" = TRUE
       AND rt."Category" = 'PersonToOrganization'
       AND rt."Name" IN ('Employee', 'Board Member', 'Member')
    INNER JOIN __mj_bizappscommon."Person" AS p
        ON p."ID" = COALESCE(i."FromPersonID", i."ToPersonID")
    WHERE i."Status" = 'Active'
      AND (i."StartDate" IS NULL OR i."StartDate" <= v_today_utc)
      AND (i."EndDate" IS NULL OR i."EndDate" >= v_today_utc)
      AND (
          (i."FromPersonID" IS NOT NULL AND i."ToOrganizationID" IS NOT NULL)
          OR (i."ToPersonID" IS NOT NULL AND i."FromOrganizationID" IS NOT NULL)
      )
      AND p."Status" = 'Active'
      AND p."LinkedUserID" IS NOT NULL
      AND p."LinkedUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgRelationship_ProjectPrincipalGroupMember_ins" ON __mj_bizappscommon."Relationship";
DROP TRIGGER IF EXISTS "trgRelationship_ProjectPrincipalGroupMember_upd" ON __mj_bizappscommon."Relationship";
DROP TRIGGER IF EXISTS "trgRelationship_ProjectPrincipalGroupMember_del" ON __mj_bizappscommon."Relationship";

CREATE TRIGGER "trgRelationship_ProjectPrincipalGroupMember_ins"
AFTER INSERT ON __mj_bizappscommon."Relationship"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgRelationship_ProjectPrincipalGroupMember_upd"
AFTER UPDATE ON __mj_bizappscommon."Relationship"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgRelationship_ProjectPrincipalGroupMember_del"
AFTER DELETE ON __mj_bizappscommon."Relationship"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"();

-- -----------------------------------------------------------------------------
-- 4c. PrincipalGroupMember projection trigger: Organization.LinkedCompanyID <-> Employee -> User
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."PrincipalID" IN (SELECT DISTINCT o."ID" FROM old_tbl AS o);
        RETURN NULL;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."LinkedCompanyID" IS DISTINCT FROM o."LinkedCompanyID"
               OR n."Status" IS DISTINCT FROM o."Status"
        ) THEN
            RETURN NULL;
        END IF;

        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."PrincipalID" IN (
              SELECT o."ID" FROM old_tbl AS o
              UNION
              SELECT n."ID" FROM new_tbl AS n
          );
    ELSE
        DELETE FROM __mj."PrincipalGroupMember" AS pgm
        WHERE pgm."SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
          AND pgm."PrincipalType" = 'Organization'
          AND pgm."PrincipalID" IN (SELECT DISTINCT n."ID" FROM new_tbl AS n);
    END IF;

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT DISTINCT
        'Organization',
        i."ID",
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        'User',
        u."ID",
        1,
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        lower(i."ID"::text) || '|u|' || lower(u."ID"::text),
        TRUE,
        NULL::timestamptz
    FROM new_tbl AS i
    INNER JOIN __mj."Employee" AS e
        ON e."CompanyID" = i."LinkedCompanyID"
       AND e."Active" = TRUE
    INNER JOIN __mj."User" AS u
        ON u."EmployeeID" = e."ID"
       AND u."IsActive" = TRUE
    WHERE i."LinkedCompanyID" IS NOT NULL
      AND i."Status" = 'Active'
      AND u."ID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgOrganization_ProjectPrincipalGroupMember_ins" ON __mj_bizappscommon."Organization";
DROP TRIGGER IF EXISTS "trgOrganization_ProjectPrincipalGroupMember_upd" ON __mj_bizappscommon."Organization";
DROP TRIGGER IF EXISTS "trgOrganization_ProjectPrincipalGroupMember_del" ON __mj_bizappscommon."Organization";

CREATE TRIGGER "trgOrganization_ProjectPrincipalGroupMember_ins"
AFTER INSERT ON __mj_bizappscommon."Organization"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgOrganization_ProjectPrincipalGroupMember_upd"
AFTER UPDATE ON __mj_bizappscommon."Organization"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"();

CREATE TRIGGER "trgOrganization_ProjectPrincipalGroupMember_del"
AFTER DELETE ON __mj_bizappscommon."Organization"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"();

-- -----------------------------------------------------------------------------
-- 4d. PrincipalGroupMember live sync on __mj."Employee" ("CompanyID", "Active")
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_affected_companies UUID[];
    v_affected_orgs UUID[];
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."CompanyID" IS DISTINCT FROM o."CompanyID"
               OR n."Active" IS DISTINCT FROM o."Active"
        ) THEN
            RETURN NULL;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(DISTINCT o."CompanyID"), ARRAY[]::uuid[]) INTO v_affected_companies FROM old_tbl AS o WHERE o."CompanyID" IS NOT NULL;
    ELSIF TG_OP = 'INSERT' THEN
        SELECT COALESCE(array_agg(DISTINCT n."CompanyID"), ARRAY[]::uuid[]) INTO v_affected_companies FROM new_tbl AS n WHERE n."CompanyID" IS NOT NULL;
    ELSE
        SELECT COALESCE(array_agg(DISTINCT src."CompanyID"), ARRAY[]::uuid[]) INTO v_affected_companies
        FROM (
            SELECT "CompanyID" FROM old_tbl WHERE "CompanyID" IS NOT NULL
            UNION
            SELECT "CompanyID" FROM new_tbl WHERE "CompanyID" IS NOT NULL
        ) AS src;
    END IF;

    IF COALESCE(array_length(v_affected_companies, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    SELECT COALESCE(array_agg(DISTINCT o."ID"), ARRAY[]::uuid[])
    INTO v_affected_orgs
    FROM __mj_bizappscommon."Organization" AS o
    WHERE o."LinkedCompanyID" = ANY(v_affected_companies);

    IF COALESCE(array_length(v_affected_orgs, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    DELETE FROM __mj."PrincipalGroupMember" AS pgm
    WHERE pgm."SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
      AND pgm."PrincipalType" = 'Organization'
      AND pgm."PrincipalID" = ANY(v_affected_orgs);

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT DISTINCT
        'Organization',
        o."ID",
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        'User',
        u."ID",
        1,
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        lower(o."ID"::text) || '|u|' || lower(u."ID"::text),
        TRUE,
        NULL::timestamptz
    FROM __mj_bizappscommon."Organization" AS o
    INNER JOIN __mj."Employee" AS e
        ON e."CompanyID" = o."LinkedCompanyID"
       AND e."Active" = TRUE
    INNER JOIN __mj."User" AS u
        ON u."EmployeeID" = e."ID"
       AND u."IsActive" = TRUE
    WHERE o."ID" = ANY(v_affected_orgs)
      AND o."Status" = 'Active'
      AND o."LinkedCompanyID" IS NOT NULL
      AND u."ID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgCommon_Employee_ProjectOrgPrincipalGroupMember_ins" ON __mj."Employee";
DROP TRIGGER IF EXISTS "trgCommon_Employee_ProjectOrgPrincipalGroupMember_upd" ON __mj."Employee";
DROP TRIGGER IF EXISTS "trgCommon_Employee_ProjectOrgPrincipalGroupMember_del" ON __mj."Employee";

CREATE TRIGGER "trgCommon_Employee_ProjectOrgPrincipalGroupMember_ins"
AFTER INSERT ON __mj."Employee"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"();

CREATE TRIGGER "trgCommon_Employee_ProjectOrgPrincipalGroupMember_upd"
AFTER UPDATE ON __mj."Employee"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"();

CREATE TRIGGER "trgCommon_Employee_ProjectOrgPrincipalGroupMember_del"
AFTER DELETE ON __mj."Employee"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"();

-- -----------------------------------------------------------------------------
-- 4e. PrincipalGroupMember live sync on __mj."User" ("EmployeeID", "IsActive")
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
DECLARE
    v_affected_users UUID[];
BEGIN
    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."EmployeeID" IS DISTINCT FROM o."EmployeeID"
               OR n."IsActive" IS DISTINCT FROM o."IsActive"
        ) THEN
            RETURN NULL;
        END IF;
    END IF;

    IF TG_OP = 'DELETE' THEN
        SELECT COALESCE(array_agg(DISTINCT o."ID"), ARRAY[]::uuid[]) INTO v_affected_users FROM old_tbl AS o;
    ELSIF TG_OP = 'INSERT' THEN
        SELECT COALESCE(array_agg(DISTINCT n."ID"), ARRAY[]::uuid[]) INTO v_affected_users FROM new_tbl AS n;
    ELSE
        SELECT COALESCE(array_agg(DISTINCT src."ID"), ARRAY[]::uuid[]) INTO v_affected_users
        FROM (SELECT "ID" FROM old_tbl UNION SELECT "ID" FROM new_tbl) AS src;
    END IF;

    IF COALESCE(array_length(v_affected_users, 1), 0) = 0 THEN
        RETURN NULL;
    END IF;

    DELETE FROM __mj."PrincipalGroupMember" AS pgm
    WHERE pgm."SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
      AND pgm."PrincipalType" = 'Organization'
      AND pgm."MemberType" = 'User'
      AND pgm."MemberID" = ANY(v_affected_users);

    IF TG_OP IN ('INSERT', 'UPDATE') THEN
        INSERT INTO __mj."PrincipalGroupMember"
            ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
             "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
        SELECT DISTINCT
            'Organization',
            o."ID",
            'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
            'Membership',
            'User',
            u."ID",
            1,
            'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
            lower(o."ID"::text) || '|u|' || lower(u."ID"::text),
            TRUE,
            NULL::timestamptz
        FROM new_tbl AS u
        INNER JOIN __mj."Employee" AS e
            ON e."ID" = u."EmployeeID"
           AND e."Active" = TRUE
        INNER JOIN __mj_bizappscommon."Organization" AS o
            ON o."LinkedCompanyID" = e."CompanyID"
           AND o."Status" = 'Active'
        WHERE u."IsActive" = TRUE
          AND u."EmployeeID" IS NOT NULL
          AND u."ID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;
    END IF;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgCommon_User_ProjectOrgPrincipalGroupMember_ins" ON __mj."User";
DROP TRIGGER IF EXISTS "trgCommon_User_ProjectOrgPrincipalGroupMember_upd" ON __mj."User";
DROP TRIGGER IF EXISTS "trgCommon_User_ProjectOrgPrincipalGroupMember_del" ON __mj."User";

CREATE TRIGGER "trgCommon_User_ProjectOrgPrincipalGroupMember_ins"
AFTER INSERT ON __mj."User"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"();

CREATE TRIGGER "trgCommon_User_ProjectOrgPrincipalGroupMember_upd"
AFTER UPDATE ON __mj."User"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"();

CREATE TRIGGER "trgCommon_User_ProjectOrgPrincipalGroupMember_del"
AFTER DELETE ON __mj."User"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"();

-- -----------------------------------------------------------------------------
-- 5. Tier-1 EntityAccessPolicy trigger: Activity.LoggedByUserID -> RecordAccessGrant
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, __mj, __mj_bizappscommon, pg_temp
AS $fn$
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM __mj."RecordAccessGrant" AS rag
        WHERE rag."SourceEntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid
          AND rag."SourceKind" = 'Owner'
          AND rag."SourceRecordKey" IN (SELECT DISTINCT lower(o."ID"::text) FROM old_tbl AS o);
        RETURN NULL;
    END IF;

    IF TG_OP = 'UPDATE' THEN
        IF NOT EXISTS (
            SELECT 1
            FROM new_tbl AS n
            INNER JOIN old_tbl AS o ON o."ID" = n."ID"
            WHERE n."LoggedByUserID" IS DISTINCT FROM o."LoggedByUserID"
               OR n."Visibility" IS DISTINCT FROM o."Visibility"
        ) THEN
            RETURN NULL;
        END IF;

        DELETE FROM __mj."RecordAccessGrant" AS rag
        WHERE rag."SourceEntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid
          AND rag."SourceKind" = 'Owner'
          AND rag."SourceRecordKey" IN (
              SELECT lower(o."ID"::text) FROM old_tbl AS o
              UNION
              SELECT lower(n."ID"::text) FROM new_tbl AS n
          );
    ELSE
        DELETE FROM __mj."RecordAccessGrant" AS rag
        WHERE rag."SourceEntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid
          AND rag."SourceKind" = 'Owner'
          AND rag."SourceRecordKey" IN (SELECT DISTINCT lower(n."ID"::text) FROM new_tbl AS n);
    END IF;

    INSERT INTO __mj."RecordAccessGrant"
        ("EntityID", "RecordUUID", "RecordKey", "PrincipalType", "PrincipalID",
         "CanRead", "CanUpdate", "CanDelete", "CanShare",
         "MaxVisibilityTier", "InheritUpHierarchy", "PropagatesToLinked",
         "SourceKind", "SourceEntityID", "SourceRecordKey", "ExpiresAt")
    SELECT
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        i."ID",
        lower(i."ID"::text),
        'User',
        i."LoggedByUserID",
        TRUE,
        TRUE,
        TRUE,
        FALSE,
        CASE i."Visibility"
            WHEN 'Private' THEN 0
            WHEN 'Internal' THEN 1
            ELSE 0
        END,
        TRUE,
        FALSE,
        'Owner',
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        lower(i."ID"::text),
        NULL::timestamptz
    FROM new_tbl AS i
    WHERE i."LoggedByUserID" IS NOT NULL
      AND i."LoggedByUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    RETURN NULL;
END;
$fn$;

REVOKE ALL ON FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"() FROM PUBLIC;

DROP TRIGGER IF EXISTS "trgActivity_ProjectEntityAccessPolicy_ins" ON __mj_bizappscommon."Activity";
DROP TRIGGER IF EXISTS "trgActivity_ProjectEntityAccessPolicy_upd" ON __mj_bizappscommon."Activity";
DROP TRIGGER IF EXISTS "trgActivity_ProjectEntityAccessPolicy_del" ON __mj_bizappscommon."Activity";

CREATE TRIGGER "trgActivity_ProjectEntityAccessPolicy_ins"
AFTER INSERT ON __mj_bizappscommon."Activity"
REFERENCING NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"();

CREATE TRIGGER "trgActivity_ProjectEntityAccessPolicy_upd"
AFTER UPDATE ON __mj_bizappscommon."Activity"
REFERENCING OLD TABLE AS old_tbl NEW TABLE AS new_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"();

CREATE TRIGGER "trgActivity_ProjectEntityAccessPolicy_del"
AFTER DELETE ON __mj_bizappscommon."Activity"
REFERENCING OLD TABLE AS old_tbl
FOR EACH STATEMENT
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"();

-- Transfer ownership of SECURITY DEFINER trigger functions to mj_rls_bypass when available
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_catalog.pg_roles WHERE rolname = 'mj_rls_bypass')
       AND pg_has_role(current_user, 'mj_rls_bypass', 'MEMBER') THEN
        ALTER FUNCTION __mj_bizappscommon."trgPerson_SupervisorPersonID_HierarchyClosure_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgOrganization_ParentID_HierarchyClosure_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgActivity_ParentActivityID_HierarchyClosure_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgPerson_ProjectPrincipalGroupMember_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgRelationship_ProjectPrincipalGroupMember_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgOrganization_ProjectPrincipalGroupMember_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgCommon_Employee_ProjectOrgPrincipalGroupMember_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgCommon_User_ProjectOrgPrincipalGroupMember_func"() OWNER TO mj_rls_bypass;
        ALTER FUNCTION __mj_bizappscommon."trgActivity_ProjectEntityAccessPolicy_func"() OWNER TO mj_rls_bypass;
    END IF;
END $$;

-- -----------------------------------------------------------------------------
-- 6. Atomic Backfill-Before-Flip Block
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    v_violations INT;
    v_today_utc DATE := (NOW() AT TIME ZONE 'UTC')::date;
BEGIN
    -- 6a. Backfill Person (SupervisorPersonID, 'Reporting')
    CREATE TEMP TABLE _mj_person_walk ON COMMIT DROP AS
    WITH RECURSIVE "PersonWalk" AS (
        SELECT
            p."ID" AS "AncestorUUID",
            p."ID" AS "DescendantUUID",
            0 AS "Depth",
            COALESCE(p."SupervisorPersonID" = p."ID", FALSE) AS "IsCycle"
        FROM __mj_bizappscommon."Person" AS p
        UNION ALL
        SELECT
            w."AncestorUUID",
            c."ID" AS "DescendantUUID",
            w."Depth" + 1,
            COALESCE(c."ID" = w."AncestorUUID", FALSE) AS "IsCycle"
        FROM "PersonWalk" AS w
        INNER JOIN __mj_bizappscommon."Person" AS c
            ON c."SupervisorPersonID" = w."DescendantUUID"
        WHERE w."Depth" < 33 AND NOT w."IsCycle"
    )
    SELECT "AncestorUUID", "DescendantUUID", "Depth", "IsCycle" FROM "PersonWalk";

    SELECT COUNT(*) INTO v_violations FROM _mj_person_walk WHERE "IsCycle" OR "Depth" > 32;
    IF v_violations > 0 THEN
        RAISE EXCEPTION 'Hierarchy integrity violation in MJ_BizApps_Common: People (SupervisorPersonID) backfill: % cycle or depth > 32 edge(s) detected.', v_violations
            USING ERRCODE = 'check_violation';
    END IF;

    DELETE FROM __mj."RecordHierarchyClosure"
    WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid
      AND "InheritanceScope" = 'Reporting';

    INSERT INTO __mj."RecordHierarchyClosure"
        ("EntityID", "AncestorUUID", "DescendantUUID", "AncestorKey", "DescendantKey", "Depth", "InheritanceScope")
    SELECT
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
        w."AncestorUUID",
        w."DescendantUUID",
        lower(w."AncestorUUID"::text),
        lower(w."DescendantUUID"::text),
        MIN(w."Depth"),
        'Reporting'
    FROM _mj_person_walk AS w
    WHERE NOT w."IsCycle" AND w."Depth" <= 32
    GROUP BY w."AncestorUUID", w."DescendantUUID";

    DROP TABLE IF EXISTS _mj_person_walk;

    -- 6b. Backfill Organization (ParentID, 'Membership')
    CREATE TEMP TABLE _mj_org_walk ON COMMIT DROP AS
    WITH RECURSIVE "OrgWalk" AS (
        SELECT
            o."ID" AS "AncestorUUID",
            o."ID" AS "DescendantUUID",
            0 AS "Depth",
            COALESCE(o."ParentID" = o."ID", FALSE) AS "IsCycle"
        FROM __mj_bizappscommon."Organization" AS o
        UNION ALL
        SELECT
            w."AncestorUUID",
            c."ID" AS "DescendantUUID",
            w."Depth" + 1,
            COALESCE(c."ID" = w."AncestorUUID", FALSE) AS "IsCycle"
        FROM "OrgWalk" AS w
        INNER JOIN __mj_bizappscommon."Organization" AS c
            ON c."ParentID" = w."DescendantUUID"
        WHERE w."Depth" < 33 AND NOT w."IsCycle"
    )
    SELECT "AncestorUUID", "DescendantUUID", "Depth", "IsCycle" FROM "OrgWalk";

    SELECT COUNT(*) INTO v_violations FROM _mj_org_walk WHERE "IsCycle" OR "Depth" > 32;
    IF v_violations > 0 THEN
        RAISE EXCEPTION 'Hierarchy integrity violation in MJ_BizApps_Common: Organizations (ParentID) backfill: % cycle or depth > 32 edge(s) detected.', v_violations
            USING ERRCODE = 'check_violation';
    END IF;

    DELETE FROM __mj."RecordHierarchyClosure"
    WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid
      AND "InheritanceScope" = 'Membership';

    INSERT INTO __mj."RecordHierarchyClosure"
        ("EntityID", "AncestorUUID", "DescendantUUID", "AncestorKey", "DescendantKey", "Depth", "InheritanceScope")
    SELECT
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        w."AncestorUUID",
        w."DescendantUUID",
        lower(w."AncestorUUID"::text),
        lower(w."DescendantUUID"::text),
        MIN(w."Depth"),
        'Membership'
    FROM _mj_org_walk AS w
    WHERE NOT w."IsCycle" AND w."Depth" <= 32
    GROUP BY w."AncestorUUID", w."DescendantUUID";

    DROP TABLE IF EXISTS _mj_org_walk;

    -- 6c. Backfill Activity (ParentActivityID, 'Containment', Visibility <> 'Private')
    CREATE TEMP TABLE _mj_act_walk ON COMMIT DROP AS
    WITH RECURSIVE "ActWalk" AS (
        SELECT
            a."ID" AS "AncestorUUID",
            a."ID" AS "DescendantUUID",
            0 AS "Depth",
            COALESCE(a."ParentActivityID" = a."ID", FALSE) AS "IsCycle"
        FROM __mj_bizappscommon."Activity" AS a
        UNION ALL
        SELECT
            w."AncestorUUID",
            c."ID" AS "DescendantUUID",
            w."Depth" + 1,
            COALESCE(c."ID" = w."AncestorUUID", FALSE) AS "IsCycle"
        FROM "ActWalk" AS w
        INNER JOIN __mj_bizappscommon."Activity" AS c
            ON c."ParentActivityID" = w."DescendantUUID"
           AND c."Visibility" <> 'Private'
        WHERE w."Depth" < 33 AND NOT w."IsCycle"
    )
    SELECT "AncestorUUID", "DescendantUUID", "Depth", "IsCycle" FROM "ActWalk";

    SELECT COUNT(*) INTO v_violations FROM _mj_act_walk WHERE "IsCycle" OR "Depth" > 32;
    IF v_violations > 0 THEN
        RAISE EXCEPTION 'Hierarchy integrity violation in MJ_BizApps_Common: Activities (ParentActivityID) backfill: % cycle or depth > 32 edge(s) detected.', v_violations
            USING ERRCODE = 'check_violation';
    END IF;

    DELETE FROM __mj."RecordHierarchyClosure"
    WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid
      AND "InheritanceScope" = 'Containment';

    INSERT INTO __mj."RecordHierarchyClosure"
        ("EntityID", "AncestorUUID", "DescendantUUID", "AncestorKey", "DescendantKey", "Depth", "InheritanceScope")
    SELECT
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        w."AncestorUUID",
        w."DescendantUUID",
        lower(w."AncestorUUID"::text),
        lower(w."DescendantUUID"::text),
        MIN(w."Depth"),
        'Containment'
    FROM _mj_act_walk AS w
    WHERE NOT w."IsCycle" AND w."Depth" <= 32
    GROUP BY w."AncestorUUID", w."DescendantUUID";

    DROP TABLE IF EXISTS _mj_act_walk;

    -- 6d. Backfill User <-> Person <-> Organization PrincipalGroupMember rows
    DELETE FROM __mj."PrincipalGroupMember"
    WHERE ("SourceEntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid AND "PrincipalType" = 'Person')
       OR ("SourceEntityID" = '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid AND "PrincipalType" = 'Organization')
       OR ("SourceEntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'::uuid AND "PrincipalType" = 'Organization');

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT
        'Person',
        p."ID",
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
        'Reporting',
        'User',
        p."LinkedUserID",
        0,
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'::uuid,
        lower(p."ID"::text),
        TRUE,
        NULL::timestamptz
    FROM __mj_bizappscommon."Person" AS p
    WHERE p."LinkedUserID" IS NOT NULL
      AND p."LinkedUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid
      AND p."Status" = 'Active';

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT
        'Organization',
        COALESCE(r."ToOrganizationID", r."FromOrganizationID"),
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        'User',
        p."LinkedUserID",
        1,
        '709CA9DA-B124-4155-BE39-E857EF672D82'::uuid,
        lower(r."ID"::text),
        TRUE,
        CASE WHEN r."EndDate" IS NOT NULL THEN ((r."EndDate" + INTERVAL '1 day') AT TIME ZONE 'UTC') ELSE NULL::timestamptz END
    FROM __mj_bizappscommon."Relationship" AS r
    INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
        ON rt."ID" = r."RelationshipTypeID"
       AND rt."IsActive" = TRUE
       AND rt."Category" = 'PersonToOrganization'
       AND rt."Name" IN ('Employee', 'Board Member', 'Member')
    INNER JOIN __mj_bizappscommon."Person" AS p
        ON p."ID" = COALESCE(r."FromPersonID", r."ToPersonID")
    WHERE r."Status" = 'Active'
      AND (r."StartDate" IS NULL OR r."StartDate" <= v_today_utc)
      AND (r."EndDate" IS NULL OR r."EndDate" >= v_today_utc)
      AND (
          (r."FromPersonID" IS NOT NULL AND r."ToOrganizationID" IS NOT NULL)
          OR (r."ToPersonID" IS NOT NULL AND r."FromOrganizationID" IS NOT NULL)
      )
      AND p."Status" = 'Active'
      AND p."LinkedUserID" IS NOT NULL
      AND p."LinkedUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    INSERT INTO __mj."PrincipalGroupMember"
        ("PrincipalType", "PrincipalID", "PrincipalHierarchyEntityID", "PrincipalHierarchyScope",
         "MemberType", "MemberID", "TierLevel", "SourceEntityID", "SourceRecordKey", "IsActive", "ExpiresAt")
    SELECT DISTINCT
        'Organization',
        o."ID",
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        'Membership',
        'User',
        u."ID",
        1,
        'C70448F9-9792-41D7-A82C-784B66429D54'::uuid,
        lower(o."ID"::text) || '|u|' || lower(u."ID"::text),
        TRUE,
        NULL::timestamptz
    FROM __mj_bizappscommon."Organization" AS o
    INNER JOIN __mj."Employee" AS e
        ON e."CompanyID" = o."LinkedCompanyID"
       AND e."Active" = TRUE
    INNER JOIN __mj."User" AS u
        ON u."EmployeeID" = e."ID"
       AND u."IsActive" = TRUE
    WHERE o."LinkedCompanyID" IS NOT NULL
      AND o."Status" = 'Active'
      AND u."ID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    -- 6e. Backfill Activity Owner RecordAccessGrant rows
    DELETE FROM __mj."RecordAccessGrant"
    WHERE "SourceEntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid
      AND "SourceKind" = 'Owner';

    INSERT INTO __mj."RecordAccessGrant"
        ("EntityID", "RecordUUID", "RecordKey", "PrincipalType", "PrincipalID",
         "CanRead", "CanUpdate", "CanDelete", "CanShare",
         "MaxVisibilityTier", "InheritUpHierarchy", "PropagatesToLinked",
         "SourceKind", "SourceEntityID", "SourceRecordKey", "ExpiresAt")
    SELECT
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        a."ID",
        lower(a."ID"::text),
        'User',
        a."LoggedByUserID",
        TRUE,
        TRUE,
        TRUE,
        FALSE,
        CASE a."Visibility"
            WHEN 'Private' THEN 0
            WHEN 'Internal' THEN 1
            ELSE 0
        END,
        TRUE,
        FALSE,
        'Owner',
        '72E55425-8822-4E70-A075-116219CA5A5D'::uuid,
        lower(a."ID"::text),
        NULL::timestamptz
    FROM __mj_bizappscommon."Activity" AS a
    WHERE a."LoggedByUserID" IS NOT NULL
      AND a."LoggedByUserID" <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'::uuid;

    -- 6f. Atomic Entity.RecordAccessModel flip (strictly after backfill completes)
    UPDATE __mj."Entity"
       SET "RecordAccessModel" = 'RecordGrant',
           "HasContainmentClosure" = TRUE
     WHERE "ID" = '72E55425-8822-4E70-A075-116219CA5A5D'::uuid;

    UPDATE __mj."Entity"
       SET "RecordAccessModel" = 'RecordGrant',
           "HasContainmentClosure" = FALSE
     WHERE "ID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894'::uuid;
END $$;

-- -----------------------------------------------------------------------------
-- 7. Retire vwPersonReportingChain from RLS usage (document on view)
-- -----------------------------------------------------------------------------
COMMENT ON VIEW __mj_bizappscommon."vwPersonReportingChain"
    IS 'RETIRED FROM RLS: Do not reference in RowLevelSecurityFilter predicates. Reporting-chain RLS is backed natively by __mj."RecordHierarchyClosure" (Reporting) and __mj."vwUserEffectivePrincipals".';

-- =============================================================================
-- Section 4: Organization LinkedCompanyID UniqueKey (from V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey)
-- =============================================================================

-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey.sql
-- Hand-written twin of the T-SQL file: one metadata row, no DDL and no CodeGen objects.
--
-- Registers UQ_Organization_LinkedCompanyID in MJ's EntityUniqueKey on hosts that
-- installed V202611201420 before MJ core had that table (MJ 6.2). Edge-only: it needs
-- MJ 6.3. The NOT EXISTS is a data condition: hosts that installed V202611201420 on
-- MJ 6.3 already have the row with this ID.
-- ============================================================================

INSERT INTO ${mjSchema}."EntityUniqueKey" ("ID", "EntityID", "Name", "FieldNames", "FilterDefinition")
SELECT 'fb65ca12-a867-400a-9b19-9a2eb1b594dc',
       'C70448F9-9792-41D7-A82C-784B66429D54',
       'UQ_Organization_LinkedCompanyID',
       'LinkedCompanyID',
       '("LinkedCompanyID" IS NOT NULL)'
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityUniqueKey"
    WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND "Name" = 'UQ_Organization_LinkedCompanyID'
);

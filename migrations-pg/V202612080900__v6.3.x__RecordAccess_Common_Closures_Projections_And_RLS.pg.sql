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

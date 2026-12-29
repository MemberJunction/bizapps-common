-- =============================================================================
-- Migration: V202609051800__v5.39.x__Widen_PhotoURL_LogoURL.pg.sql
-- Description: Widen Person.PhotoURL and Organization.LogoURL to TEXT
--              (NVARCHAR(MAX)) so inline illustrated avatars/logos fit, and
--              recreate dependent views and CRUD functions.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

-- Drop dependent views (cascade drops spCreate/spUpdate for Person & Organization)
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwPeople" CASCADE;
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwPeopleGenerated" CASCADE;
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwOrganizations" CASCADE;
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwOrganizationsGenerated" CASCADE;

-- 1) Widen columns to TEXT
ALTER TABLE ${flyway:defaultSchema}."Person"
    ALTER COLUMN "PhotoURL" TYPE TEXT;

ALTER TABLE ${flyway:defaultSchema}."Organization"
    ALTER COLUMN "LogoURL" TYPE TEXT;

-- 2) Column comments
COMMENT ON COLUMN ${flyway:defaultSchema}."Person"."PhotoURL" IS 'Profile photo or avatar. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).';
COMMENT ON COLUMN ${flyway:defaultSchema}."Organization"."LogoURL" IS 'Organization logo. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).';

-- 3) Update EntityField metadata Length to -1 (MAX)
UPDATE ${mjSchema}."EntityField"
SET "Length" = -1,
    "Description" = 'Profile photo or avatar. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).',
    "__mj_UpdatedAt" = NOW()
WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
  AND "Name" = 'PhotoURL';

UPDATE ${mjSchema}."EntityField"
SET "Length" = -1,
    "Description" = 'Organization logo. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).',
    "__mj_UpdatedAt" = NOW()
WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'
  AND "Name" = 'LogoURL';

-- 4) Recreate generated and layered views for Person and Organization
CREATE VIEW ${flyway:defaultSchema}."vwPeopleGenerated" AS
SELECT
    p.*,
    "MJUser_LinkedUserID"."Name" AS "LinkedUser"
FROM ${flyway:defaultSchema}."Person" AS p
LEFT OUTER JOIN ${mjSchema}."User" AS "MJUser_LinkedUserID"
    ON p."LinkedUserID" = "MJUser_LinkedUserID"."ID";

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwPeopleGenerated" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE VIEW ${flyway:defaultSchema}."vwPeople" AS
SELECT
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
FROM ${flyway:defaultSchema}."vwPeopleGenerated" AS g
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressLink" AS al
    ON al."RecordID" = CAST(g."ID" AS TEXT)
   AND al."EntityID" = (SELECT "ID" FROM ${mjSchema}."Entity" WHERE "Name" = 'MJ_BizApps_Common: People')
   AND al."IsPrimary" = TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Address" AS addr
    ON addr."ID" = al."AddressID"
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressType" AS addrType
    ON addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_email
    ON cm_email."PersonID" = g."ID"
   AND cm_email."IsPrimary" = TRUE
   AND cm_email."ContactTypeID" = (SELECT "ID" FROM ${flyway:defaultSchema}."ContactType" WHERE "Name" = 'Email')
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_phone
    ON cm_phone."PersonID" = g."ID"
   AND cm_phone."IsPrimary" = TRUE
   AND cm_phone."ContactTypeID" = (SELECT "ID" FROM ${flyway:defaultSchema}."ContactType" WHERE "Name" = 'Mobile Phone')
LEFT JOIN LATERAL (
    SELECT r."Title", r."ToOrganizationID"
    FROM ${flyway:defaultSchema}."Relationship" AS r
    INNER JOIN ${flyway:defaultSchema}."RelationshipType" AS rt
        ON rt."ID" = r."RelationshipTypeID"
    WHERE rt."Name" = 'Employee'
      AND r."FromPersonID" = g."ID"
      AND r."Status" = 'Active'
    ORDER BY r."StartDate" DESC
    LIMIT 1
) AS emp_rel ON TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Organization" AS emp_org
    ON emp_org."ID" = emp_rel."ToOrganizationID";

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwPeople" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE VIEW ${flyway:defaultSchema}."vwOrganizationsGenerated" AS
SELECT
    o.*,
    "MJBizAppsCommonOrganizationType_OrganizationTypeID"."Name" AS "OrganizationType",
    "MJBizAppsCommonOrganization_ParentID"."Name" AS "Parent"
FROM ${flyway:defaultSchema}."Organization" AS o
LEFT OUTER JOIN ${flyway:defaultSchema}."OrganizationType" AS "MJBizAppsCommonOrganizationType_OrganizationTypeID"
    ON o."OrganizationTypeID" = "MJBizAppsCommonOrganizationType_OrganizationTypeID"."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Organization" AS "MJBizAppsCommonOrganization_ParentID"
    ON o."ParentID" = "MJBizAppsCommonOrganization_ParentID"."ID";

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwOrganizationsGenerated" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE VIEW ${flyway:defaultSchema}."vwOrganizations" AS
SELECT
    g.*,
    addr."Line1"          AS "PrimaryAddressLine1",
    addr."Line2"          AS "PrimaryAddressLine2",
    addr."City"           AS "PrimaryAddressCity",
    addr."StateProvince"  AS "PrimaryAddressState",
    addr."PostalCode"     AS "PrimaryAddressPostalCode",
    addr."Country"        AS "PrimaryAddressCountry",
    addrType."Name"       AS "PrimaryAddressType",
    COALESCE(cm_email."Value", g."Email") AS "PrimaryEmail",
    COALESCE(cm_phone."Value", g."Phone") AS "PrimaryPhone",
    (
        SELECT COUNT(*)
        FROM ${flyway:defaultSchema}."Relationship" AS r
        INNER JOIN ${flyway:defaultSchema}."RelationshipType" AS rt
            ON rt."ID" = r."RelationshipTypeID"
        WHERE rt."Category" = 'PersonToOrganization'
          AND r."ToOrganizationID" = g."ID"
          AND r."Status" = 'Active'
    ) AS "ActivePersonCount",
    (
        SELECT COUNT(*)
        FROM ${flyway:defaultSchema}."Organization" AS child
        WHERE child."ParentID" = g."ID"
          AND child."Status" = 'Active'
    ) AS "ChildOrgCount"
FROM ${flyway:defaultSchema}."vwOrganizationsGenerated" AS g
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressLink" AS al
    ON al."RecordID" = CAST(g."ID" AS TEXT)
   AND al."EntityID" = (SELECT "ID" FROM ${mjSchema}."Entity" WHERE "Name" = 'MJ_BizApps_Common: Organizations')
   AND al."IsPrimary" = TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Address" AS addr
    ON addr."ID" = al."AddressID"
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressType" AS addrType
    ON addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_email
    ON cm_email."OrganizationID" = g."ID"
   AND cm_email."IsPrimary" = TRUE
   AND cm_email."ContactTypeID" = (SELECT "ID" FROM ${flyway:defaultSchema}."ContactType" WHERE "Name" = 'Email')
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_phone
    ON cm_phone."OrganizationID" = g."ID"
   AND cm_phone."IsPrimary" = TRUE
   AND cm_phone."ContactTypeID" = (SELECT "ID" FROM ${flyway:defaultSchema}."ContactType" WHERE "Name" = 'Mobile Phone');

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwOrganizations" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

-- 5) Recreate CRUD functions for Person (p_photourl text) and Organization (p_logourl text)
CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreatePerson"(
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
    p_photourl text DEFAULT NULL::text,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying
)
RETURNS SETOF ${flyway:defaultSchema}."vwPeople"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Person"
        ("ID", "FirstName", "LastName", "MiddleName", "Prefix", "Suffix", "PreferredName", "Title", "Email", "Phone", "DateOfBirth", "Gender", "PhotoURL", "Bio", "LinkedUserID", "Status")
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
            COALESCE(p_status, 'Active')
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwPeople" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreatePerson" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdatePerson"(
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
    p_photourl text DEFAULT NULL::text,
    p_bio_clear boolean DEFAULT false,
    p_bio text DEFAULT NULL::text,
    p_linkeduserid_clear boolean DEFAULT false,
    p_linkeduserid uuid DEFAULT NULL::uuid,
    p_status character varying DEFAULT NULL::character varying
)
RETURNS SETOF ${flyway:defaultSchema}."vwPeople"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Person"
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
        "Status" = COALESCE(p_status, "Status")
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwPeople" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdatePerson" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreateOrganization"(
    p_id uuid DEFAULT NULL::uuid,
    p_name character varying DEFAULT NULL::character varying,
    p_legalname_clear boolean DEFAULT false,
    p_legalname character varying DEFAULT NULL::character varying,
    p_organizationtypeid_clear boolean DEFAULT false,
    p_organizationtypeid uuid DEFAULT NULL::uuid,
    p_parentid_clear boolean DEFAULT false,
    p_parentid uuid DEFAULT NULL::uuid,
    p_website_clear boolean DEFAULT false,
    p_website character varying DEFAULT NULL::character varying,
    p_logourl_clear boolean DEFAULT false,
    p_logourl text DEFAULT NULL::text,
    p_description_clear boolean DEFAULT false,
    p_description text DEFAULT NULL::text,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_foundeddate_clear boolean DEFAULT false,
    p_foundeddate date DEFAULT NULL::date,
    p_taxid_clear boolean DEFAULT false,
    p_taxid character varying DEFAULT NULL::character varying,
    p_status character varying DEFAULT NULL::character varying
)
RETURNS SETOF ${flyway:defaultSchema}."vwOrganizations"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Organization"
        ("ID", "Name", "LegalName", "OrganizationTypeID", "ParentID", "Website", "LogoURL", "Description", "Email", "Phone", "FoundedDate", "TaxID", "Status")
    VALUES
        (
            v_new_id,
            p_name,
            CASE WHEN p_legalname_clear = true THEN NULL ELSE COALESCE(p_legalname, NULL) END,
            CASE WHEN p_organizationtypeid_clear = true THEN NULL ELSE COALESCE(p_organizationtypeid, NULL) END,
            CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, NULL) END,
            CASE WHEN p_website_clear = true THEN NULL ELSE COALESCE(p_website, NULL) END,
            CASE WHEN p_logourl_clear = true THEN NULL ELSE COALESCE(p_logourl, NULL) END,
            CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
            CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, NULL) END,
            CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, NULL) END,
            CASE WHEN p_foundeddate_clear = true THEN NULL ELSE COALESCE(p_foundeddate, NULL) END,
            CASE WHEN p_taxid_clear = true THEN NULL ELSE COALESCE(p_taxid, NULL) END,
            COALESCE(p_status, 'Active')
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwOrganizations" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreateOrganization" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdateOrganization"(
    p_id uuid,
    p_name character varying DEFAULT NULL::character varying,
    p_legalname_clear boolean DEFAULT false,
    p_legalname character varying DEFAULT NULL::character varying,
    p_organizationtypeid_clear boolean DEFAULT false,
    p_organizationtypeid uuid DEFAULT NULL::uuid,
    p_parentid_clear boolean DEFAULT false,
    p_parentid uuid DEFAULT NULL::uuid,
    p_website_clear boolean DEFAULT false,
    p_website character varying DEFAULT NULL::character varying,
    p_logourl_clear boolean DEFAULT false,
    p_logourl text DEFAULT NULL::text,
    p_description_clear boolean DEFAULT false,
    p_description text DEFAULT NULL::text,
    p_email_clear boolean DEFAULT false,
    p_email character varying DEFAULT NULL::character varying,
    p_phone_clear boolean DEFAULT false,
    p_phone character varying DEFAULT NULL::character varying,
    p_foundeddate_clear boolean DEFAULT false,
    p_foundeddate date DEFAULT NULL::date,
    p_taxid_clear boolean DEFAULT false,
    p_taxid character varying DEFAULT NULL::character varying,
    p_status character varying DEFAULT NULL::character varying
)
RETURNS SETOF ${flyway:defaultSchema}."vwOrganizations"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Organization"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "LegalName" = CASE WHEN p_legalname_clear = true THEN NULL ELSE COALESCE(p_legalname, "LegalName") END,
        "OrganizationTypeID" = CASE WHEN p_organizationtypeid_clear = true THEN NULL ELSE COALESCE(p_organizationtypeid, "OrganizationTypeID") END,
        "ParentID" = CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, "ParentID") END,
        "Website" = CASE WHEN p_website_clear = true THEN NULL ELSE COALESCE(p_website, "Website") END,
        "LogoURL" = CASE WHEN p_logourl_clear = true THEN NULL ELSE COALESCE(p_logourl, "LogoURL") END,
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Email" = CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, "Email") END,
        "Phone" = CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, "Phone") END,
        "FoundedDate" = CASE WHEN p_foundeddate_clear = true THEN NULL ELSE COALESCE(p_foundeddate, "FoundedDate") END,
        "TaxID" = CASE WHEN p_taxid_clear = true THEN NULL ELSE COALESCE(p_taxid, "TaxID") END,
        "Status" = COALESCE(p_status, "Status")
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwOrganizations" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateOrganization" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

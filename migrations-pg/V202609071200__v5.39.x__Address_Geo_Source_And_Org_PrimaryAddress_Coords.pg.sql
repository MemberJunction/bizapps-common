-- =============================================================================
-- Migration: V202609071200__v5.39.x__Address_Geo_Source_And_Org_PrimaryAddress_Coords.pg.sql
-- Description: Address is the geo WRITE source (native lat/lng aliased as
--              __mj_Latitude/__mj_Longitude on vwAddresses). Organizations
--              layered view gains PrimaryAddressLatitude/PrimaryAddressLongitude.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

-- -----------------------------------------------------------------------------
-- 1) Organizations layered view (+ PrimaryAddressLatitude/Longitude)
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwOrganizations" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwOrganizations" AS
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

-- Recreate spCreateOrganization / spUpdateOrganization after vwOrganizations CASCADE drop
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

-- -----------------------------------------------------------------------------
-- 2) vwAddresses (+ __mj_Latitude / __mj_Longitude) and CRUD functions
-- -----------------------------------------------------------------------------
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwAddresses" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwAddresses" AS
SELECT
    a.*,
    a."Latitude"  AS "__mj_Latitude",
    a."Longitude" AS "__mj_Longitude"
FROM ${flyway:defaultSchema}."Address" AS a;

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwAddresses" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreateAddress"(
    p_id uuid DEFAULT NULL::uuid,
    p_line1 character varying DEFAULT NULL::character varying,
    p_line2_clear boolean DEFAULT false,
    p_line2 character varying DEFAULT NULL::character varying,
    p_line3_clear boolean DEFAULT false,
    p_line3 character varying DEFAULT NULL::character varying,
    p_city character varying DEFAULT NULL::character varying,
    p_stateprovince_clear boolean DEFAULT false,
    p_stateprovince character varying DEFAULT NULL::character varying,
    p_postalcode_clear boolean DEFAULT false,
    p_postalcode character varying DEFAULT NULL::character varying,
    p_country character varying DEFAULT NULL::character varying,
    p_latitude_clear boolean DEFAULT false,
    p_latitude numeric DEFAULT NULL::numeric,
    p_longitude_clear boolean DEFAULT false,
    p_longitude numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwAddresses"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Address"
        ("ID", "Line1", "Line2", "Line3", "City", "StateProvince", "PostalCode", "Country", "Latitude", "Longitude")
    VALUES
        (
            v_new_id,
            p_line1,
            CASE WHEN p_line2_clear = true THEN NULL ELSE COALESCE(p_line2, NULL) END,
            CASE WHEN p_line3_clear = true THEN NULL ELSE COALESCE(p_line3, NULL) END,
            p_city,
            CASE WHEN p_stateprovince_clear = true THEN NULL ELSE COALESCE(p_stateprovince, NULL) END,
            CASE WHEN p_postalcode_clear = true THEN NULL ELSE COALESCE(p_postalcode, NULL) END,
            COALESCE(p_country, 'US'),
            CASE WHEN p_latitude_clear = true THEN NULL ELSE COALESCE(p_latitude, NULL) END,
            CASE WHEN p_longitude_clear = true THEN NULL ELSE COALESCE(p_longitude, NULL) END
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwAddresses" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreateAddress" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdateAddress"(
    p_id uuid,
    p_line1 character varying DEFAULT NULL::character varying,
    p_line2_clear boolean DEFAULT false,
    p_line2 character varying DEFAULT NULL::character varying,
    p_line3_clear boolean DEFAULT false,
    p_line3 character varying DEFAULT NULL::character varying,
    p_city character varying DEFAULT NULL::character varying,
    p_stateprovince_clear boolean DEFAULT false,
    p_stateprovince character varying DEFAULT NULL::character varying,
    p_postalcode_clear boolean DEFAULT false,
    p_postalcode character varying DEFAULT NULL::character varying,
    p_country character varying DEFAULT NULL::character varying,
    p_latitude_clear boolean DEFAULT false,
    p_latitude numeric DEFAULT NULL::numeric,
    p_longitude_clear boolean DEFAULT false,
    p_longitude numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwAddresses"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Address"
    SET
        "Line1" = COALESCE(p_line1, "Line1"),
        "Line2" = CASE WHEN p_line2_clear = true THEN NULL ELSE COALESCE(p_line2, "Line2") END,
        "Line3" = CASE WHEN p_line3_clear = true THEN NULL ELSE COALESCE(p_line3, "Line3") END,
        "City" = COALESCE(p_city, "City"),
        "StateProvince" = CASE WHEN p_stateprovince_clear = true THEN NULL ELSE COALESCE(p_stateprovince, "StateProvince") END,
        "PostalCode" = CASE WHEN p_postalcode_clear = true THEN NULL ELSE COALESCE(p_postalcode, "PostalCode") END,
        "Country" = COALESCE(p_country, "Country"),
        "Latitude" = CASE WHEN p_latitude_clear = true THEN NULL ELSE COALESCE(p_latitude, "Latitude") END,
        "Longitude" = CASE WHEN p_longitude_clear = true THEN NULL ELSE COALESCE(p_longitude, "Longitude") END
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwAddresses" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateAddress" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

-- -----------------------------------------------------------------------------
-- 3) Register PrimaryAddressLatitude / PrimaryAddressLongitude on Organizations
-- -----------------------------------------------------------------------------
DO $$
DECLARE
    v_OrgEntityID UUID := 'C70448F9-9792-41D7-A82C-784B66429D54';
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '0559b852-fdb4-4231-9053-cb75e60e93f4'
           OR ("EntityID" = v_OrgEntityID AND "Name" = 'PrimaryAddressLatitude')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField" (
            "ID", "EntityID", "Sequence", "Name", "DisplayName", "Description",
            "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue",
            "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed",
            "RelatedEntityID", "RelatedEntityFieldName", "IsNameField",
            "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView",
            "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType",
            "__mj_CreatedAt", "__mj_UpdatedAt"
        ) VALUES (
            '0559b852-fdb4-4231-9053-cb75e60e93f4',
            v_OrgEntityID,
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_OrgEntityID),
            'PrimaryAddressLatitude', 'Primary Address Latitude', NULL,
            'decimal', 5, 9, 6, TRUE, NULL,
            FALSE, FALSE, TRUE, FALSE,
            NULL, NULL, FALSE,
            FALSE, FALSE,
            FALSE, FALSE, FALSE, 'Search',
            NOW(), NOW()
        );
    END IF;

    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "ID" = '9838e6b2-ab89-4d38-a8af-512ac28b5cc7'
           OR ("EntityID" = v_OrgEntityID AND "Name" = 'PrimaryAddressLongitude')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField" (
            "ID", "EntityID", "Sequence", "Name", "DisplayName", "Description",
            "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue",
            "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed",
            "RelatedEntityID", "RelatedEntityFieldName", "IsNameField",
            "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView",
            "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType",
            "__mj_CreatedAt", "__mj_UpdatedAt"
        ) VALUES (
            '9838e6b2-ab89-4d38-a8af-512ac28b5cc7',
            v_OrgEntityID,
            (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_OrgEntityID),
            'PrimaryAddressLongitude', 'Primary Address Longitude', NULL,
            'decimal', 5, 9, 6, TRUE, NULL,
            FALSE, FALSE, TRUE, FALSE,
            NULL, NULL, FALSE,
            FALSE, FALSE,
            FALSE, FALSE, FALSE, 'Search',
            NOW(), NOW()
        );
    END IF;
END $$;

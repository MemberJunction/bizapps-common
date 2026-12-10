-- =============================================================================
-- Migration: V202608241515__v5.36.x__Regen_Organization_People_SPs.pg.sql
-- Description: Re-generate spCreate/spUpdate for Organization and Person
--              to select from the layered base views vwOrganizations and vwPeople.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

-----------------------------------------------------------------
-- Organization Procedures
-----------------------------------------------------------------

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
    p_logourl character varying DEFAULT NULL::character varying,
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
        (
            "ID",
            "Name",
            "LegalName",
            "OrganizationTypeID",
            "ParentID",
            "Website",
            "LogoURL",
            "Description",
            "Email",
            "Phone",
            "FoundedDate",
            "TaxID",
            "Status"
        )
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

    RETURN QUERY
    SELECT * FROM ${flyway:defaultSchema}."vwOrganizations"
    WHERE "ID" = v_new_id;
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
    p_logourl character varying DEFAULT NULL::character varying,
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
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM ${flyway:defaultSchema}."vwOrganizations"
    WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateOrganization" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

-----------------------------------------------------------------
-- Person Procedures
-----------------------------------------------------------------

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
    p_photourl character varying DEFAULT NULL::character varying,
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
            "Status"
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
            COALESCE(p_status, 'Active')
        );

    RETURN QUERY
    SELECT * FROM ${flyway:defaultSchema}."vwPeople"
    WHERE "ID" = v_new_id;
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
    p_photourl character varying DEFAULT NULL::character varying,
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
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM ${flyway:defaultSchema}."vwPeople"
    WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdatePerson" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

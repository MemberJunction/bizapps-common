-- =============================================================================
-- Migration: V202610091200__v5.52.x__Restore_Person_PhotoURL_SP_Width.pg.sql
-- Description: Ensure spCreatePerson and spUpdatePerson accept p_photourl TEXT
--              (unbounded, matching NVARCHAR(MAX)) alongside p_senioritylevelid.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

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
    p_status character varying DEFAULT NULL::character varying,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid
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
            "ID", "FirstName", "LastName", "MiddleName", "Prefix", "Suffix",
            "PreferredName", "Title", "Email", "Phone", "DateOfBirth", "Gender",
            "PhotoURL", "Bio", "LinkedUserID", "Status", "SeniorityLevelID"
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
            CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, NULL) END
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
    p_status character varying DEFAULT NULL::character varying,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid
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
        "Status" = COALESCE(p_status, "Status"),
        "SeniorityLevelID" = CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, "SeniorityLevelID") END
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwPeople" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdatePerson" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

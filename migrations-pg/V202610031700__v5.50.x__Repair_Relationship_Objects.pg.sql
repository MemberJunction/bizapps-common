-- =============================================================================
-- Migration: V202610031700__v5.50.x__Repair_Relationship_Objects.pg.sql
-- Description: Re-create vwRelationships, spCreateRelationship, and
--              spUpdateRelationship with JobFunctionID/JobFunction and
--              SeniorityLevelID/SeniorityLevel (#219).
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwRelationships" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwRelationships" AS
SELECT
    r.*,
    mjbizappscommonrelationshiptype_relationshiptypeid."Name" AS "RelationshipType",
    mjbizappscommonperson_frompersonid."DisplayName" AS "FromPerson",
    mjbizappscommonorganization_fromorganizationid."Name" AS "FromOrganization",
    mjbizappscommonperson_topersonid."DisplayName" AS "ToPerson",
    mjbizappscommonorganization_toorganizationid."Name" AS "ToOrganization",
    mjbizappscommonjobfunction_jobfunctionid."Name" AS "JobFunction",
    mjbizappscommonsenioritylevel_senioritylevelid."Name" AS "SeniorityLevel"
FROM ${flyway:defaultSchema}."Relationship" AS r
INNER JOIN ${flyway:defaultSchema}."RelationshipType" AS mjbizappscommonrelationshiptype_relationshiptypeid
    ON r."RelationshipTypeID" = mjbizappscommonrelationshiptype_relationshiptypeid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Person" AS mjbizappscommonperson_frompersonid
    ON r."FromPersonID" = mjbizappscommonperson_frompersonid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Organization" AS mjbizappscommonorganization_fromorganizationid
    ON r."FromOrganizationID" = mjbizappscommonorganization_fromorganizationid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Person" AS mjbizappscommonperson_topersonid
    ON r."ToPersonID" = mjbizappscommonperson_topersonid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Organization" AS mjbizappscommonorganization_toorganizationid
    ON r."ToOrganizationID" = mjbizappscommonorganization_toorganizationid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."JobFunction" AS mjbizappscommonjobfunction_jobfunctionid
    ON r."JobFunctionID" = mjbizappscommonjobfunction_jobfunctionid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."SeniorityLevel" AS mjbizappscommonsenioritylevel_senioritylevelid
    ON r."SeniorityLevelID" = mjbizappscommonsenioritylevel_senioritylevelid."ID";

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwRelationships" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreateRelationship"(
    p_id uuid DEFAULT NULL::uuid,
    p_relationshiptypeid uuid DEFAULT NULL::uuid,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid uuid DEFAULT NULL::uuid,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid uuid DEFAULT NULL::uuid,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid uuid DEFAULT NULL::uuid,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid uuid DEFAULT NULL::uuid,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL::date,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL::date,
    p_status character varying DEFAULT NULL::character varying,
    p_notes_clear boolean DEFAULT false,
    p_notes text DEFAULT NULL::text,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid uuid DEFAULT NULL::uuid,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid
)
RETURNS SETOF ${flyway:defaultSchema}."vwRelationships"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Relationship"
        (
            "ID", "RelationshipTypeID", "FromPersonID", "FromOrganizationID",
            "ToPersonID", "ToOrganizationID", "Title", "StartDate", "EndDate",
            "Status", "Notes", "JobFunctionID", "SeniorityLevelID"
        )
    VALUES
        (
            v_new_id,
            p_relationshiptypeid,
            CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, NULL) END,
            CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, NULL) END,
            CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, NULL) END,
            CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, NULL) END,
            CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, NULL) END,
            CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, NULL) END,
            CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, NULL) END,
            COALESCE(p_status, 'Active'),
            CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, NULL) END,
            CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, NULL) END,
            CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, NULL) END
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwRelationships" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreateRelationship" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdateRelationship"(
    p_id uuid,
    p_relationshiptypeid uuid DEFAULT NULL::uuid,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid uuid DEFAULT NULL::uuid,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid uuid DEFAULT NULL::uuid,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid uuid DEFAULT NULL::uuid,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid uuid DEFAULT NULL::uuid,
    p_title_clear boolean DEFAULT false,
    p_title character varying DEFAULT NULL::character varying,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL::date,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL::date,
    p_status character varying DEFAULT NULL::character varying,
    p_notes_clear boolean DEFAULT false,
    p_notes text DEFAULT NULL::text,
    p_jobfunctionid_clear boolean DEFAULT false,
    p_jobfunctionid uuid DEFAULT NULL::uuid,
    p_senioritylevelid_clear boolean DEFAULT false,
    p_senioritylevelid uuid DEFAULT NULL::uuid
)
RETURNS SETOF ${flyway:defaultSchema}."vwRelationships"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Relationship"
    SET
        "RelationshipTypeID" = COALESCE(p_relationshiptypeid, "RelationshipTypeID"),
        "FromPersonID" = CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, "FromPersonID") END,
        "FromOrganizationID" = CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, "FromOrganizationID") END,
        "ToPersonID" = CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, "ToPersonID") END,
        "ToOrganizationID" = CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, "ToOrganizationID") END,
        "Title" = CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, "Title") END,
        "StartDate" = CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, "StartDate") END,
        "EndDate" = CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, "EndDate") END,
        "Status" = COALESCE(p_status, "Status"),
        "Notes" = CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, "Notes") END,
        "JobFunctionID" = CASE WHEN p_jobfunctionid_clear = true THEN NULL ELSE COALESCE(p_jobfunctionid, "JobFunctionID") END,
        "SeniorityLevelID" = CASE WHEN p_senioritylevelid_clear = true THEN NULL ELSE COALESCE(p_senioritylevelid, "SeniorityLevelID") END
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwRelationships" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateRelationship" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

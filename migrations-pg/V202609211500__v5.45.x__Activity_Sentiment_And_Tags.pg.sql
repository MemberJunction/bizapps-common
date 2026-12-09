-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202609211500__v5.45.x__Activity_Sentiment_And_Tags.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

ALTER TABLE __mj_bizappscommon."Activity"
ADD COLUMN "SentimentScore" DECIMAL(4, 3) NULL;

ALTER TABLE __mj_bizappscommon."Activity"
  ADD CONSTRAINT "CK_Activity_SentimentScore" CHECK ("SentimentScore" IS NULL
  OR (
    "SentimentScore" >= -1.000 AND "SentimentScore" <= 1.000
  ));

COMMENT ON COLUMN __mj_bizappscommon."Activity"."SentimentScore" IS 'Derived sentiment score for this activity, bounded between -1.000 (most negative) and +1.000 (most positive). Populated by the Activity Tagging and Sentiment feature pipeline.';

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'SentimentScore') THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f482a17c-2b9a-4d76-96a8-a3f12462e08d', '72E55425-8822-4E70-A075-116219CA5A5D', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D'), 'SentimentScore', 'Sentiment Score', 'Derived sentiment score for this activity, bounded between -1.000 and +1.000.', 'decimal', 5, 4, 3, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- =============================================================================
-- Recreate vwActivities, spCreateActivity, spUpdateActivity with SentimentScore
-- =============================================================================
DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwActivities" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwActivities" AS
SELECT
    a.*,
    mjbizappscommonactivitytype_activitytypeid."Name" AS "ActivityType",
    mjbizappscommonactivitysyncconnection_activitysyncconnectionid."Name" AS "ActivitySyncConnection",
    mjuser_loggedbyuserid."Name" AS "LoggedByUser",
    mjbizappscommonaddress_addressid."Line1" AS "Address"
FROM ${flyway:defaultSchema}."Activity" AS a
INNER JOIN ${flyway:defaultSchema}."ActivityType" AS mjbizappscommonactivitytype_activitytypeid
    ON a."ActivityTypeID" = mjbizappscommonactivitytype_activitytypeid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."ActivitySyncConnection" AS mjbizappscommonactivitysyncconnection_activitysyncconnectionid
    ON a."ActivitySyncConnectionID" = mjbizappscommonactivitysyncconnection_activitysyncconnectionid."ID"
INNER JOIN ${mjSchema}."User" AS mjuser_loggedbyuserid
    ON a."LoggedByUserID" = mjuser_loggedbyuserid."ID"
LEFT OUTER JOIN ${flyway:defaultSchema}."Address" AS mjbizappscommonaddress_addressid
    ON a."AddressID" = mjbizappscommonaddress_addressid."ID";

DO $$ BEGIN GRANT SELECT ON ${flyway:defaultSchema}."vwActivities" TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreateActivity"(
    p_activitytypeid uuid,
    p_description_clear boolean DEFAULT false,
    p_description text DEFAULT NULL::text,
    p_direction character varying DEFAULT NULL::character varying,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid uuid DEFAULT NULL::uuid,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid uuid DEFAULT NULL::uuid,
    p_details_clear boolean DEFAULT false,
    p_details text DEFAULT NULL::text,
    p_id uuid DEFAULT NULL::uuid,
    p_startedat timestamp with time zone DEFAULT NULL::timestamp with time zone,
    p_endedat_clear boolean DEFAULT false,
    p_endedat timestamp with time zone DEFAULT NULL::timestamp with time zone,
    p_title character varying DEFAULT NULL::character varying,
    p_status character varying DEFAULT NULL::character varying,
    p_outcome_clear boolean DEFAULT false,
    p_outcome character varying DEFAULT NULL::character varying,
    p_visibility character varying DEFAULT NULL::character varying,
    p_source character varying DEFAULT NULL::character varying,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem character varying DEFAULT NULL::character varying,
    p_externalid_clear boolean DEFAULT false,
    p_externalid character varying DEFAULT NULL::character varying,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid character varying DEFAULT NULL::character varying,
    p_loggedbyuserid uuid DEFAULT NULL::uuid,
    p_location_clear boolean DEFAULT false,
    p_location character varying DEFAULT NULL::character varying,
    p_addressid_clear boolean DEFAULT false,
    p_addressid uuid DEFAULT NULL::uuid,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwActivities"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Activity"
        (
            "ID", "ActivityTypeID", "Description", "Direction", "ParentActivityID",
            "ActivitySyncConnectionID", "Details", "StartedAt", "EndedAt", "Title",
            "Status", "Outcome", "Visibility", "Source", "SourceSystem",
            "ExternalID", "ExternalThreadID", "LoggedByUserID", "Location", "AddressID",
            "SentimentScore"
        )
    VALUES
        (
            v_new_id,
            p_activitytypeid,
            CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
            p_direction,
            CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, NULL) END,
            CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, NULL) END,
            CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, NULL) END,
            p_startedat,
            CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, NULL) END,
            p_title,
            COALESCE(p_status, 'Logged'),
            CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, NULL) END,
            COALESCE(p_visibility, 'Internal'),
            COALESCE(p_source, 'Manual'),
            CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, NULL) END,
            CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, NULL) END,
            CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
            p_loggedbyuserid,
            CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, NULL) END,
            CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, NULL) END,
            CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, NULL) END
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwActivities" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreateActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdateActivity"(
    p_activitytypeid uuid DEFAULT NULL::uuid,
    p_description_clear boolean DEFAULT false,
    p_description text DEFAULT NULL::text,
    p_direction character varying DEFAULT NULL::character varying,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid uuid DEFAULT NULL::uuid,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid uuid DEFAULT NULL::uuid,
    p_details_clear boolean DEFAULT false,
    p_details text DEFAULT NULL::text,
    p_id uuid DEFAULT NULL::uuid,
    p_startedat timestamp with time zone DEFAULT NULL::timestamp with time zone,
    p_endedat_clear boolean DEFAULT false,
    p_endedat timestamp with time zone DEFAULT NULL::timestamp with time zone,
    p_title character varying DEFAULT NULL::character varying,
    p_status character varying DEFAULT NULL::character varying,
    p_outcome_clear boolean DEFAULT false,
    p_outcome character varying DEFAULT NULL::character varying,
    p_visibility character varying DEFAULT NULL::character varying,
    p_source character varying DEFAULT NULL::character varying,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem character varying DEFAULT NULL::character varying,
    p_externalid_clear boolean DEFAULT false,
    p_externalid character varying DEFAULT NULL::character varying,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid character varying DEFAULT NULL::character varying,
    p_loggedbyuserid uuid DEFAULT NULL::uuid,
    p_location_clear boolean DEFAULT false,
    p_location character varying DEFAULT NULL::character varying,
    p_addressid_clear boolean DEFAULT false,
    p_addressid uuid DEFAULT NULL::uuid,
    p_sentimentscore_clear boolean DEFAULT false,
    p_sentimentscore numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwActivities"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Activity"
    SET
        "ActivityTypeID" = COALESCE(p_activitytypeid, "ActivityTypeID"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Direction" = COALESCE(p_direction, "Direction"),
        "ParentActivityID" = CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, "ParentActivityID") END,
        "ActivitySyncConnectionID" = CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID") END,
        "Details" = CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, "Details") END,
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "EndedAt" = CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, "EndedAt") END,
        "Title" = COALESCE(p_title, "Title"),
        "Status" = COALESCE(p_status, "Status"),
        "Outcome" = CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, "Outcome") END,
        "Visibility" = COALESCE(p_visibility, "Visibility"),
        "Source" = COALESCE(p_source, "Source"),
        "SourceSystem" = CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, "SourceSystem") END,
        "ExternalID" = CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, "ExternalID") END,
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "LoggedByUserID" = COALESCE(p_loggedbyuserid, "LoggedByUserID"),
        "Location" = CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, "Location") END,
        "AddressID" = CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, "AddressID") END,
        "SentimentScore" = CASE WHEN p_sentimentscore_clear = true THEN NULL ELSE COALESCE(p_sentimentscore, "SentimentScore") END
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwActivities" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateActivity" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

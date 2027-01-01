-- =============================================================================================
-- PostgreSQL counterpart of V202612211430__v7.1.x__Metadata_Sync.sql
-- =============================================================================================
-- Ships all metadata/ changes since v7.0.2:
--   1. Four additional Common compiled widgets (MJ: Components) from .common-application.json.
--   2. Person.Email EntityField search predicate updated to BeginsWith (.entities.json).
--   3. Five PostgreSQL MJ: Query SQLs variants for Common stored queries (PR #564).
--   4. Job Function and Seniority Derivation RecordProcess ScopeFilter (bracket-free, PR #564).
--
-- Fully idempotent: safe to run on fresh installs and upgrades from v7.0.x.
-- =============================================================================================

SET standard_conforming_strings = on;

-- 1. Common compiled widgets (MJ: Components)
DO $mj$
BEGIN
    IF EXISTS (SELECT 1 FROM ${mjSchema}."Application" WHERE "ID" = '5CD45116-9CDB-4050-A6C2-755803478056') THEN
        INSERT INTO ${mjSchema}."Component" (
            "ID", "ApplicationID", "Name", "Namespace", "Version", "Title", "Description",
            "Type", "Status", "ApprovalStatus", "ExecutionMode", "DriverClass",
            "Icon", "Category", "SupportedSurfaces", "Specification"
        ) VALUES (
            'E7B25D3E-8A7A-41B2-8961-92935CBB873C', '5CD45116-9CDB-4050-A6C2-755803478056', 'CommonDirectorySummaryWidget', 'Common/Widgets', '1.0.0', 'Common Directory Summary', 'Headline counts, organization type mix, and data completeness gaps across the Common party directory.',
            'Widget', 'Published', 'Approved', 'Compiled', 'CommonDirectorySummaryWidget',
            'fa-solid fa-gauge-high', 'Directory & Activity', 'home,dashboard,desktop-widget', '{"name":"CommonDirectorySummaryWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Directory Summary","description":"Headline counts, organization type mix, and data completeness gaps across the Common party directory.","type":"widget","driverClass":"CommonDirectorySummaryWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","desktop-widget"]}'
        ) ON CONFLICT ("ID") DO UPDATE SET
            "ApplicationID" = EXCLUDED."ApplicationID",
            "Name" = EXCLUDED."Name",
            "Namespace" = EXCLUDED."Namespace",
            "Version" = EXCLUDED."Version",
            "Title" = EXCLUDED."Title",
            "Description" = EXCLUDED."Description",
            "Type" = EXCLUDED."Type",
            "Status" = EXCLUDED."Status",
            "ApprovalStatus" = EXCLUDED."ApprovalStatus",
            "ExecutionMode" = EXCLUDED."ExecutionMode",
            "DriverClass" = EXCLUDED."DriverClass",
            "Icon" = EXCLUDED."Icon",
            "Category" = EXCLUDED."Category",
            "SupportedSurfaces" = EXCLUDED."SupportedSurfaces",
            "Specification" = EXCLUDED."Specification";

        INSERT INTO ${mjSchema}."Component" (
            "ID", "ApplicationID", "Name", "Namespace", "Version", "Title", "Description",
            "Type", "Status", "ApprovalStatus", "ExecutionMode", "DriverClass",
            "Icon", "Category", "SupportedSurfaces", "Specification"
        ) VALUES (
            '7D85782B-855E-4C6B-AF9F-E48783A1F20B', '5CD45116-9CDB-4050-A6C2-755803478056', 'CommonOrganizationDirectoryWidget', 'Common/Widgets', '1.0.0', 'Common Organization Directory', 'Directory of organizations with type, location, active staff count, and status.',
            'Widget', 'Published', 'Approved', 'Compiled', 'CommonOrganizationDirectoryWidget',
            'fa-solid fa-building', 'Directory & Activity', 'home,dashboard,desktop-widget', '{"name":"CommonOrganizationDirectoryWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Organization Directory","description":"Directory of organizations with type, location, active staff count, and status.","type":"widget","driverClass":"CommonOrganizationDirectoryWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","desktop-widget"]}'
        ) ON CONFLICT ("ID") DO UPDATE SET
            "ApplicationID" = EXCLUDED."ApplicationID",
            "Name" = EXCLUDED."Name",
            "Namespace" = EXCLUDED."Namespace",
            "Version" = EXCLUDED."Version",
            "Title" = EXCLUDED."Title",
            "Description" = EXCLUDED."Description",
            "Type" = EXCLUDED."Type",
            "Status" = EXCLUDED."Status",
            "ApprovalStatus" = EXCLUDED."ApprovalStatus",
            "ExecutionMode" = EXCLUDED."ExecutionMode",
            "DriverClass" = EXCLUDED."DriverClass",
            "Icon" = EXCLUDED."Icon",
            "Category" = EXCLUDED."Category",
            "SupportedSurfaces" = EXCLUDED."SupportedSurfaces",
            "Specification" = EXCLUDED."Specification";

        INSERT INTO ${mjSchema}."Component" (
            "ID", "ApplicationID", "Name", "Namespace", "Version", "Title", "Description",
            "Type", "Status", "ApprovalStatus", "ExecutionMode", "DriverClass",
            "Icon", "Category", "SupportedSurfaces", "Specification"
        ) VALUES (
            '35D0D6D8-5CF6-4281-BD53-72B2DBB3EBB4', '5CD45116-9CDB-4050-A6C2-755803478056', 'CommonActivitySummaryWidget', 'Common/Widgets', '1.0.0', 'Common Activity Summary', 'Activity volume, direction breakdown, and scheduled interactions for a selected time window.',
            'Widget', 'Published', 'Approved', 'Compiled', 'CommonActivitySummaryWidget',
            'fa-solid fa-bolt', 'Directory & Activity', 'home,dashboard,mobile,tray', '{"name":"CommonActivitySummaryWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Activity Summary","description":"Activity volume, direction breakdown, and scheduled interactions for a selected time window.","type":"widget","driverClass":"CommonActivitySummaryWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","mobile","tray"]}'
        ) ON CONFLICT ("ID") DO UPDATE SET
            "ApplicationID" = EXCLUDED."ApplicationID",
            "Name" = EXCLUDED."Name",
            "Namespace" = EXCLUDED."Namespace",
            "Version" = EXCLUDED."Version",
            "Title" = EXCLUDED."Title",
            "Description" = EXCLUDED."Description",
            "Type" = EXCLUDED."Type",
            "Status" = EXCLUDED."Status",
            "ApprovalStatus" = EXCLUDED."ApprovalStatus",
            "ExecutionMode" = EXCLUDED."ExecutionMode",
            "DriverClass" = EXCLUDED."DriverClass",
            "Icon" = EXCLUDED."Icon",
            "Category" = EXCLUDED."Category",
            "SupportedSurfaces" = EXCLUDED."SupportedSurfaces",
            "Specification" = EXCLUDED."Specification";

        INSERT INTO ${mjSchema}."Component" (
            "ID", "ApplicationID", "Name", "Namespace", "Version", "Title", "Description",
            "Type", "Status", "ApprovalStatus", "ExecutionMode", "DriverClass",
            "Icon", "Category", "SupportedSurfaces", "Specification"
        ) VALUES (
            '46C8A771-D2E2-40D9-82C1-0B8561A0EB92', '5CD45116-9CDB-4050-A6C2-755803478056', 'CommonActivitySyncHealthWidget', 'Common/Widgets', '1.0.0', 'Common Activity Sync Health', 'Live status of Activity Sync connections, latest run outcomes, and error alerts.',
            'Widget', 'Published', 'Approved', 'Compiled', 'CommonActivitySyncHealthWidget',
            'fa-solid fa-arrows-rotate', 'Directory & Activity', 'home,dashboard,mobile,tray', '{"name":"CommonActivitySyncHealthWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Activity Sync Health","description":"Live status of Activity Sync connections, latest run outcomes, and error alerts.","type":"widget","driverClass":"CommonActivitySyncHealthWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","mobile","tray"]}'
        ) ON CONFLICT ("ID") DO UPDATE SET
            "ApplicationID" = EXCLUDED."ApplicationID",
            "Name" = EXCLUDED."Name",
            "Namespace" = EXCLUDED."Namespace",
            "Version" = EXCLUDED."Version",
            "Title" = EXCLUDED."Title",
            "Description" = EXCLUDED."Description",
            "Type" = EXCLUDED."Type",
            "Status" = EXCLUDED."Status",
            "ApprovalStatus" = EXCLUDED."ApprovalStatus",
            "ExecutionMode" = EXCLUDED."ExecutionMode",
            "DriverClass" = EXCLUDED."DriverClass",
            "Icon" = EXCLUDED."Icon",
            "Category" = EXCLUDED."Category",
            "SupportedSurfaces" = EXCLUDED."SupportedSurfaces",
            "Specification" = EXCLUDED."Specification";

    END IF;
END $mj$;

-- 2. Person.Email EntityField search predicate (BeginsWith)
UPDATE ${mjSchema}."EntityField" AS ef
SET "IncludeInUserSearchAPI" = TRUE,
    "UserSearchPredicateAPI" = 'BeginsWith',
    "AutoUpdateIncludeInUserSearchAPI" = FALSE,
    "AutoUpdateUserSearchPredicate" = FALSE
FROM ${mjSchema}."Entity" AS e
WHERE e."ID" = ef."EntityID"
  AND e."Name" = 'MJ_BizApps_Common: People'
  AND ef."Name" = 'Email';

-- 3. PostgreSQL stored query variants (MJ: Query SQLs)
DO $mj$
DECLARE
    v_pg_dialect_id UUID;
BEGIN
    SELECT "ID" INTO v_pg_dialect_id FROM ${mjSchema}."SQLDialect" WHERE "PlatformKey" = 'postgresql' LIMIT 1;
    IF v_pg_dialect_id IS NOT NULL THEN
        -- Common: Activity With Contact History
        IF EXISTS (SELECT 1 FROM ${mjSchema}."Query" WHERE "ID" = '6C0A1000-0001-4000-A000-00000000000F') THEN
            IF EXISTS (SELECT 1 FROM ${mjSchema}."QuerySQL" WHERE "ID" = '69B26400-BEB2-430C-8A04-7C8EBB76AF43' OR ("QueryID" = '6C0A1000-0001-4000-A000-00000000000F' AND "SQLDialectID" = v_pg_dialect_id)) THEN
                UPDATE ${mjSchema}."QuerySQL"
                SET "SQL" = '-- PostgreSQL twin of activity-with-contact-history.sql.
-- Context query for Activity Sentiment & Tagging feature pipeline.
-- Returns the target activity along with the linked contact''s prior activities for baseline comparison.
SELECT
    ta."ID" AS "TargetActivityID",
    ta."Title" AS "TargetTitle",
    ta."Description" AS "TargetDescription",
    ta."StartedAt" AS "TargetStartedAt",
    ta."Direction" AS "TargetDirection",
    ta."Status" AS "TargetStatus",
    ta."Outcome" AS "TargetOutcome",
    ta."Details" AS "TargetDetails",
    lp."ID" AS "LinkedPersonID",
    lp."DisplayName" AS "LinkedPersonName",
    pa."ID" AS "PriorActivityID",
    pa."Title" AS "PriorTitle",
    pa."Description" AS "PriorDescription",
    pa."StartedAt" AS "PriorStartedAt",
    pa."Direction" AS "PriorDirection",
    pa."Outcome" AS "PriorOutcome",
    pa."SentimentScore" AS "PriorSentimentScore"
FROM __mj_bizappscommon."vwActivities" AS ta
LEFT JOIN LATERAL (
    SELECT
        al."RecordID" AS "PersonID"
    FROM __mj_bizappscommon."vwActivityLinks" AS al
    WHERE al."ActivityID" = ta."ID"
      AND al."Entity" = ''MJ_BizApps_Common: People''
    LIMIT 1
) AS tpl ON TRUE
LEFT JOIN __mj_bizappscommon."vwPeople" AS lp
    ON LOWER(lp."ID"::text) = LOWER(tpl."PersonID")
LEFT JOIN LATERAL (
    SELECT
        a."ID",
        a."Title",
        a."Description",
        a."StartedAt",
        a."Direction",
        a."Outcome",
        a."SentimentScore"
    FROM __mj_bizappscommon."vwActivities" AS a
    INNER JOIN __mj_bizappscommon."vwActivityLinks" AS al2
        ON al2."ActivityID" = a."ID"
       AND al2."Entity" = ''MJ_BizApps_Common: People''
       AND LOWER(al2."RecordID") = LOWER(tpl."PersonID")
    WHERE a."ID" <> ta."ID"
      AND a."StartedAt" <= ta."StartedAt"
    ORDER BY a."StartedAt" DESC
    LIMIT 10
) AS pa ON TRUE
WHERE ta."ID" = {{ ActivityID | sqlString }}
'
                WHERE "ID" = '69B26400-BEB2-430C-8A04-7C8EBB76AF43' OR ("QueryID" = '6C0A1000-0001-4000-A000-00000000000F' AND "SQLDialectID" = v_pg_dialect_id);
            ELSE
                INSERT INTO ${mjSchema}."QuerySQL" ("ID", "QueryID", "SQLDialectID", "SQL")
                VALUES ('69B26400-BEB2-430C-8A04-7C8EBB76AF43', '6C0A1000-0001-4000-A000-00000000000F', v_pg_dialect_id, '-- PostgreSQL twin of activity-with-contact-history.sql.
-- Context query for Activity Sentiment & Tagging feature pipeline.
-- Returns the target activity along with the linked contact''s prior activities for baseline comparison.
SELECT
    ta."ID" AS "TargetActivityID",
    ta."Title" AS "TargetTitle",
    ta."Description" AS "TargetDescription",
    ta."StartedAt" AS "TargetStartedAt",
    ta."Direction" AS "TargetDirection",
    ta."Status" AS "TargetStatus",
    ta."Outcome" AS "TargetOutcome",
    ta."Details" AS "TargetDetails",
    lp."ID" AS "LinkedPersonID",
    lp."DisplayName" AS "LinkedPersonName",
    pa."ID" AS "PriorActivityID",
    pa."Title" AS "PriorTitle",
    pa."Description" AS "PriorDescription",
    pa."StartedAt" AS "PriorStartedAt",
    pa."Direction" AS "PriorDirection",
    pa."Outcome" AS "PriorOutcome",
    pa."SentimentScore" AS "PriorSentimentScore"
FROM __mj_bizappscommon."vwActivities" AS ta
LEFT JOIN LATERAL (
    SELECT
        al."RecordID" AS "PersonID"
    FROM __mj_bizappscommon."vwActivityLinks" AS al
    WHERE al."ActivityID" = ta."ID"
      AND al."Entity" = ''MJ_BizApps_Common: People''
    LIMIT 1
) AS tpl ON TRUE
LEFT JOIN __mj_bizappscommon."vwPeople" AS lp
    ON LOWER(lp."ID"::text) = LOWER(tpl."PersonID")
LEFT JOIN LATERAL (
    SELECT
        a."ID",
        a."Title",
        a."Description",
        a."StartedAt",
        a."Direction",
        a."Outcome",
        a."SentimentScore"
    FROM __mj_bizappscommon."vwActivities" AS a
    INNER JOIN __mj_bizappscommon."vwActivityLinks" AS al2
        ON al2."ActivityID" = a."ID"
       AND al2."Entity" = ''MJ_BizApps_Common: People''
       AND LOWER(al2."RecordID") = LOWER(tpl."PersonID")
    WHERE a."ID" <> ta."ID"
      AND a."StartedAt" <= ta."StartedAt"
    ORDER BY a."StartedAt" DESC
    LIMIT 10
) AS pa ON TRUE
WHERE ta."ID" = {{ ActivityID | sqlString }}
');
            END IF;
        END IF;
        -- Common: Directory Dashboard Summary
        IF EXISTS (SELECT 1 FROM ${mjSchema}."Query" WHERE "ID" = '6C0A1000-0001-4000-A000-00000000000E') THEN
            IF EXISTS (SELECT 1 FROM ${mjSchema}."QuerySQL" WHERE "ID" = '86CF06A8-D9BC-4FF7-840B-E04087DA8FCC' OR ("QueryID" = '6C0A1000-0001-4000-A000-00000000000E' AND "SQLDialectID" = v_pg_dialect_id)) THEN
                UPDATE ${mjSchema}."QuerySQL"
                SET "SQL" = '-- PostgreSQL twin of directory-dashboard-summary.sql.
-- Directory dashboard headline figures as ONE row of scalars.
-- Single SELECT so RunQuery can wrap it.
SELECT
    p."TotalPeople",
    p."ActivePeople",
    p."PeopleMissingEmail",
    po."PeopleMissingOrganization",
    pe."AttentionEmailPersonID",
    pe."AttentionEmailName",
    pe."AttentionEmailOrg",
    o."TotalOrganizations",
    o."ActiveOrganizations",
    o."OrganizationsMissingType",
    o."OrganizationsMissingWebsite",
    ot."AttentionTypeOrgID",
    ot."AttentionTypeOrgName",
    ot."AttentionTypeWebsite",
    o."OrgTypeMixJson",
    r."RelationshipCount"
FROM
(
    SELECT
        COUNT(*) AS "TotalPeople",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' THEN 1 ELSE 0 END), 0) AS "ActivePeople",
        COALESCE(SUM(CASE WHEN "Status" = ''Active''
                  AND NULLIF(BTRIM(COALESCE("PrimaryEmail", "Email")), '''') IS NULL
                 THEN 1 ELSE 0 END), 0) AS "PeopleMissingEmail"
    FROM __mj_bizappscommon."vwPeople"
) AS p
CROSS JOIN
(
    SELECT COUNT(*) AS "PeopleMissingOrganization"
    FROM __mj_bizappscommon."vwPeople" AS p3
    WHERE p3."Status" = ''Active''
      AND NOT EXISTS (
          SELECT 1
          FROM __mj_bizappscommon."Relationship" AS r
          INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
              ON rt."ID" = r."RelationshipTypeID"
          WHERE rt."Name" = ''Employee''
            AND r."Status" = ''Active''
            AND r."ToOrganizationID" IS NOT NULL
            AND r."FromPersonID" = p3."ID"
      )
) AS po
CROSS JOIN
(
    SELECT
        COUNT(*) AS "TotalOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' THEN 1 ELSE 0 END), 0) AS "ActiveOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' AND "OrganizationTypeID" IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingType",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' AND NULLIF(BTRIM("Website"), '''') IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingWebsite",
        (
            SELECT json_agg(
                json_build_object(''Label'', mix."Label", ''Value'', mix."Value")
                ORDER BY mix."Value" DESC
            )::text
            FROM (
                SELECT
                    COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''''), ''Unspecified'') AS "Label",
                    COUNT(*) AS "Value"
                FROM __mj_bizappscommon."vwOrganizations" AS o3
                GROUP BY COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''''), ''Unspecified'')
                ORDER BY COUNT(*) DESC
                LIMIT 100
            ) AS mix
        ) AS "OrgTypeMixJson"
    FROM __mj_bizappscommon."vwOrganizations"
) AS o
CROSS JOIN
(
    SELECT COUNT(*) AS "RelationshipCount"
    FROM __mj_bizappscommon."vwRelationships"
) AS r
LEFT JOIN
(
    SELECT
        p2."ID" AS "AttentionEmailPersonID",
        p2."DisplayName" AS "AttentionEmailName",
        p2."CurrentOrganizationName" AS "AttentionEmailOrg"
    FROM __mj_bizappscommon."vwPeople" AS p2
    WHERE p2."Status" = ''Active''
      AND NULLIF(BTRIM(COALESCE(p2."PrimaryEmail", p2."Email")), '''') IS NULL
    ORDER BY p2."__mj_CreatedAt" DESC
    LIMIT 1
) AS pe ON TRUE
LEFT JOIN
(
    SELECT
        o2."ID" AS "AttentionTypeOrgID",
        o2."Name" AS "AttentionTypeOrgName",
        o2."Website" AS "AttentionTypeWebsite"
    FROM __mj_bizappscommon."vwOrganizations" AS o2
    WHERE o2."Status" = ''Active'' AND o2."OrganizationTypeID" IS NULL
    ORDER BY o2."__mj_CreatedAt" DESC
    LIMIT 1
) AS ot ON TRUE
'
                WHERE "ID" = '86CF06A8-D9BC-4FF7-840B-E04087DA8FCC' OR ("QueryID" = '6C0A1000-0001-4000-A000-00000000000E' AND "SQLDialectID" = v_pg_dialect_id);
            ELSE
                INSERT INTO ${mjSchema}."QuerySQL" ("ID", "QueryID", "SQLDialectID", "SQL")
                VALUES ('86CF06A8-D9BC-4FF7-840B-E04087DA8FCC', '6C0A1000-0001-4000-A000-00000000000E', v_pg_dialect_id, '-- PostgreSQL twin of directory-dashboard-summary.sql.
-- Directory dashboard headline figures as ONE row of scalars.
-- Single SELECT so RunQuery can wrap it.
SELECT
    p."TotalPeople",
    p."ActivePeople",
    p."PeopleMissingEmail",
    po."PeopleMissingOrganization",
    pe."AttentionEmailPersonID",
    pe."AttentionEmailName",
    pe."AttentionEmailOrg",
    o."TotalOrganizations",
    o."ActiveOrganizations",
    o."OrganizationsMissingType",
    o."OrganizationsMissingWebsite",
    ot."AttentionTypeOrgID",
    ot."AttentionTypeOrgName",
    ot."AttentionTypeWebsite",
    o."OrgTypeMixJson",
    r."RelationshipCount"
FROM
(
    SELECT
        COUNT(*) AS "TotalPeople",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' THEN 1 ELSE 0 END), 0) AS "ActivePeople",
        COALESCE(SUM(CASE WHEN "Status" = ''Active''
                  AND NULLIF(BTRIM(COALESCE("PrimaryEmail", "Email")), '''') IS NULL
                 THEN 1 ELSE 0 END), 0) AS "PeopleMissingEmail"
    FROM __mj_bizappscommon."vwPeople"
) AS p
CROSS JOIN
(
    SELECT COUNT(*) AS "PeopleMissingOrganization"
    FROM __mj_bizappscommon."vwPeople" AS p3
    WHERE p3."Status" = ''Active''
      AND NOT EXISTS (
          SELECT 1
          FROM __mj_bizappscommon."Relationship" AS r
          INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
              ON rt."ID" = r."RelationshipTypeID"
          WHERE rt."Name" = ''Employee''
            AND r."Status" = ''Active''
            AND r."ToOrganizationID" IS NOT NULL
            AND r."FromPersonID" = p3."ID"
      )
) AS po
CROSS JOIN
(
    SELECT
        COUNT(*) AS "TotalOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' THEN 1 ELSE 0 END), 0) AS "ActiveOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' AND "OrganizationTypeID" IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingType",
        COALESCE(SUM(CASE WHEN "Status" = ''Active'' AND NULLIF(BTRIM("Website"), '''') IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingWebsite",
        (
            SELECT json_agg(
                json_build_object(''Label'', mix."Label", ''Value'', mix."Value")
                ORDER BY mix."Value" DESC
            )::text
            FROM (
                SELECT
                    COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''''), ''Unspecified'') AS "Label",
                    COUNT(*) AS "Value"
                FROM __mj_bizappscommon."vwOrganizations" AS o3
                GROUP BY COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''''), ''Unspecified'')
                ORDER BY COUNT(*) DESC
                LIMIT 100
            ) AS mix
        ) AS "OrgTypeMixJson"
    FROM __mj_bizappscommon."vwOrganizations"
) AS o
CROSS JOIN
(
    SELECT COUNT(*) AS "RelationshipCount"
    FROM __mj_bizappscommon."vwRelationships"
) AS r
LEFT JOIN
(
    SELECT
        p2."ID" AS "AttentionEmailPersonID",
        p2."DisplayName" AS "AttentionEmailName",
        p2."CurrentOrganizationName" AS "AttentionEmailOrg"
    FROM __mj_bizappscommon."vwPeople" AS p2
    WHERE p2."Status" = ''Active''
      AND NULLIF(BTRIM(COALESCE(p2."PrimaryEmail", p2."Email")), '''') IS NULL
    ORDER BY p2."__mj_CreatedAt" DESC
    LIMIT 1
) AS pe ON TRUE
LEFT JOIN
(
    SELECT
        o2."ID" AS "AttentionTypeOrgID",
        o2."Name" AS "AttentionTypeOrgName",
        o2."Website" AS "AttentionTypeWebsite"
    FROM __mj_bizappscommon."vwOrganizations" AS o2
    WHERE o2."Status" = ''Active'' AND o2."OrganizationTypeID" IS NULL
    ORDER BY o2."__mj_CreatedAt" DESC
    LIMIT 1
) AS ot ON TRUE
');
            END IF;
        END IF;
        -- Common: Directory People Per Day
        IF EXISTS (SELECT 1 FROM ${mjSchema}."Query" WHERE "ID" = '6C0A1000-0001-4000-A000-000000000010') THEN
            IF EXISTS (SELECT 1 FROM ${mjSchema}."QuerySQL" WHERE "ID" = '95E3AFC4-C180-42FC-9EF3-EC663F5FB578' OR ("QueryID" = '6C0A1000-0001-4000-A000-000000000010' AND "SQLDialectID" = v_pg_dialect_id)) THEN
                UPDATE ${mjSchema}."QuerySQL"
                SET "SQL" = '-- PostgreSQL twin of directory-people-per-day.sql.
-- People added on each of the last seven business days, as one row: PeopleAddedD0 is today,
-- PeopleAddedD6 six days ago. Single SELECT so RunQuery can wrap it.
SELECT
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" THEN 1 ELSE 0 END), 0) AS "PeopleAddedD0",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 1 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD1",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 2 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD2",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 3 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD3",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 4 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD4",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 5 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD5",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 6 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD6"
FROM (SELECT __mj_bizappscommon."fnBusinessDayOf"(NOW()) AS "Today") AS bt
LEFT JOIN
(
    SELECT __mj_bizappscommon."fnBusinessDayOf"(x."__mj_CreatedAt") AS "CreatedDay"
    FROM __mj_bizappscommon."vwPeople" AS x
    WHERE x."__mj_CreatedAt" >= NOW() - INTERVAL ''8 days''
) AS d ON TRUE
'
                WHERE "ID" = '95E3AFC4-C180-42FC-9EF3-EC663F5FB578' OR ("QueryID" = '6C0A1000-0001-4000-A000-000000000010' AND "SQLDialectID" = v_pg_dialect_id);
            ELSE
                INSERT INTO ${mjSchema}."QuerySQL" ("ID", "QueryID", "SQLDialectID", "SQL")
                VALUES ('95E3AFC4-C180-42FC-9EF3-EC663F5FB578', '6C0A1000-0001-4000-A000-000000000010', v_pg_dialect_id, '-- PostgreSQL twin of directory-people-per-day.sql.
-- People added on each of the last seven business days, as one row: PeopleAddedD0 is today,
-- PeopleAddedD6 six days ago. Single SELECT so RunQuery can wrap it.
SELECT
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" THEN 1 ELSE 0 END), 0) AS "PeopleAddedD0",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 1 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD1",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 2 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD2",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 3 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD3",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 4 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD4",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 5 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD5",
    COALESCE(SUM(CASE WHEN d."CreatedDay" = bt."Today" - 6 THEN 1 ELSE 0 END), 0) AS "PeopleAddedD6"
FROM (SELECT __mj_bizappscommon."fnBusinessDayOf"(NOW()) AS "Today") AS bt
LEFT JOIN
(
    SELECT __mj_bizappscommon."fnBusinessDayOf"(x."__mj_CreatedAt") AS "CreatedDay"
    FROM __mj_bizappscommon."vwPeople" AS x
    WHERE x."__mj_CreatedAt" >= NOW() - INTERVAL ''8 days''
) AS d ON TRUE
');
            END IF;
        END IF;
        -- Common: Party Lookup Organizations
        IF EXISTS (SELECT 1 FROM ${mjSchema}."Query" WHERE "ID" = '90E212A2-5E1B-46DC-B468-38B6AF5E2352') THEN
            IF EXISTS (SELECT 1 FROM ${mjSchema}."QuerySQL" WHERE "ID" = 'CFB9DFE2-82A8-447C-B05D-7C3BAC17940B' OR ("QueryID" = '90E212A2-5E1B-46DC-B468-38B6AF5E2352' AND "SQLDialectID" = v_pg_dialect_id)) THEN
                UPDATE ${mjSchema}."QuerySQL"
                SET "SQL" = '-- PostgreSQL twin of party-lookup-organizations.sql.
-- Party lookup for Organizations: case-insensitive prefix match on base-table columns, LIMIT 20.
-- Contract shared by every party lookup query (bizapps-party-field): columns ID, Name, Detail;
-- parameters Term (required) and Domain (optional, already normalized by the picker).
SELECT
    o."ID",
    o."Name",
    NULLIF(CONCAT_WS('' · '', o."Acronym", o."WebsiteDomain"), '''') AS "Detail"
FROM __mj_bizappscommon."Organization" AS o
WHERE o."Name" ILIKE {{ Term | sqlLikeBegins }}
   OR o."LegalName" ILIKE {{ Term | sqlLikeBegins }}
   OR o."Acronym" ILIKE {{ Term | sqlLikeBegins }}
{% if Domain %}   OR o."WebsiteDomain" ILIKE {{ Domain | sqlLikeBegins }}
{% endif %}ORDER BY o."Name", o."ID"
LIMIT 20
'
                WHERE "ID" = 'CFB9DFE2-82A8-447C-B05D-7C3BAC17940B' OR ("QueryID" = '90E212A2-5E1B-46DC-B468-38B6AF5E2352' AND "SQLDialectID" = v_pg_dialect_id);
            ELSE
                INSERT INTO ${mjSchema}."QuerySQL" ("ID", "QueryID", "SQLDialectID", "SQL")
                VALUES ('CFB9DFE2-82A8-447C-B05D-7C3BAC17940B', '90E212A2-5E1B-46DC-B468-38B6AF5E2352', v_pg_dialect_id, '-- PostgreSQL twin of party-lookup-organizations.sql.
-- Party lookup for Organizations: case-insensitive prefix match on base-table columns, LIMIT 20.
-- Contract shared by every party lookup query (bizapps-party-field): columns ID, Name, Detail;
-- parameters Term (required) and Domain (optional, already normalized by the picker).
SELECT
    o."ID",
    o."Name",
    NULLIF(CONCAT_WS('' · '', o."Acronym", o."WebsiteDomain"), '''') AS "Detail"
FROM __mj_bizappscommon."Organization" AS o
WHERE o."Name" ILIKE {{ Term | sqlLikeBegins }}
   OR o."LegalName" ILIKE {{ Term | sqlLikeBegins }}
   OR o."Acronym" ILIKE {{ Term | sqlLikeBegins }}
{% if Domain %}   OR o."WebsiteDomain" ILIKE {{ Domain | sqlLikeBegins }}
{% endif %}ORDER BY o."Name", o."ID"
LIMIT 20
');
            END IF;
        END IF;
        -- Common: Party Lookup People
        IF EXISTS (SELECT 1 FROM ${mjSchema}."Query" WHERE "ID" = '42438426-39E0-41A9-A40C-12BAE6487BFC') THEN
            IF EXISTS (SELECT 1 FROM ${mjSchema}."QuerySQL" WHERE "ID" = '75DCA486-C458-490E-A3E2-985B3001A793' OR ("QueryID" = '42438426-39E0-41A9-A40C-12BAE6487BFC' AND "SQLDialectID" = v_pg_dialect_id)) THEN
                UPDATE ${mjSchema}."QuerySQL"
                SET "SQL" = '-- PostgreSQL twin of party-lookup-people.sql.
-- Party lookup for People: case-insensitive prefix match on base-table columns, LIMIT 20.
-- Contract shared by every party lookup query (bizapps-party-field): columns ID, Name, Detail;
-- parameters Term (required) and Domain (optional, already normalized by the picker).
SELECT
    p."ID",
    p."DisplayName" AS "Name",
    p."Email" AS "Detail"
FROM __mj_bizappscommon."Person" AS p
WHERE p."LastName" ILIKE {{ Term | sqlLikeBegins }}
   OR p."DisplayName" ILIKE {{ Term | sqlLikeBegins }}
   OR p."Email" ILIKE {{ Term | sqlLikeBegins }}
{% if Domain %}   OR p."EmailDomain" ILIKE {{ Domain | sqlLikeBegins }}
{% endif %}ORDER BY p."DisplayName", p."ID"
LIMIT 20
'
                WHERE "ID" = '75DCA486-C458-490E-A3E2-985B3001A793' OR ("QueryID" = '42438426-39E0-41A9-A40C-12BAE6487BFC' AND "SQLDialectID" = v_pg_dialect_id);
            ELSE
                INSERT INTO ${mjSchema}."QuerySQL" ("ID", "QueryID", "SQLDialectID", "SQL")
                VALUES ('75DCA486-C458-490E-A3E2-985B3001A793', '42438426-39E0-41A9-A40C-12BAE6487BFC', v_pg_dialect_id, '-- PostgreSQL twin of party-lookup-people.sql.
-- Party lookup for People: case-insensitive prefix match on base-table columns, LIMIT 20.
-- Contract shared by every party lookup query (bizapps-party-field): columns ID, Name, Detail;
-- parameters Term (required) and Domain (optional, already normalized by the picker).
SELECT
    p."ID",
    p."DisplayName" AS "Name",
    p."Email" AS "Detail"
FROM __mj_bizappscommon."Person" AS p
WHERE p."LastName" ILIKE {{ Term | sqlLikeBegins }}
   OR p."DisplayName" ILIKE {{ Term | sqlLikeBegins }}
   OR p."Email" ILIKE {{ Term | sqlLikeBegins }}
{% if Domain %}   OR p."EmailDomain" ILIKE {{ Domain | sqlLikeBegins }}
{% endif %}ORDER BY p."DisplayName", p."ID"
LIMIT 20
');
            END IF;
        END IF;
    END IF;
END $mj$;

-- 4. Job Function and Seniority Derivation RecordProcess ScopeFilter
UPDATE ${mjSchema}."RecordProcess"
SET "ScopeFilter" = 'CurrentJobTitle IS NOT NULL AND (SeniorityLevelID IS NULL OR ID NOT IN (SELECT PersonID FROM __mj_bizappscommon.vwPersonJobFunctions))'
WHERE "ID" = '7E030001-A101-4B01-8C01-000000000001';

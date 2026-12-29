-- PostgreSQL twin of directory-dashboard-summary.sql.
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
        COALESCE(SUM(CASE WHEN "Status" = 'Active' THEN 1 ELSE 0 END), 0) AS "ActivePeople",
        COALESCE(SUM(CASE WHEN "Status" = 'Active'
                  AND NULLIF(BTRIM(COALESCE("PrimaryEmail", "Email")), '') IS NULL
                 THEN 1 ELSE 0 END), 0) AS "PeopleMissingEmail"
    FROM __mj_bizappscommon."vwPeople"
) AS p
CROSS JOIN
(
    SELECT COUNT(*) AS "PeopleMissingOrganization"
    FROM __mj_bizappscommon."vwPeople" AS p3
    WHERE p3."Status" = 'Active'
      AND NOT EXISTS (
          SELECT 1
          FROM __mj_bizappscommon."Relationship" AS r
          INNER JOIN __mj_bizappscommon."RelationshipType" AS rt
              ON rt."ID" = r."RelationshipTypeID"
          WHERE rt."Name" = 'Employee'
            AND r."Status" = 'Active'
            AND r."ToOrganizationID" IS NOT NULL
            AND r."FromPersonID" = p3."ID"
      )
) AS po
CROSS JOIN
(
    SELECT
        COUNT(*) AS "TotalOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = 'Active' THEN 1 ELSE 0 END), 0) AS "ActiveOrganizations",
        COALESCE(SUM(CASE WHEN "Status" = 'Active' AND "OrganizationTypeID" IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingType",
        COALESCE(SUM(CASE WHEN "Status" = 'Active' AND NULLIF(BTRIM("Website"), '') IS NULL THEN 1 ELSE 0 END), 0) AS "OrganizationsMissingWebsite",
        (
            SELECT json_agg(
                json_build_object('Label', mix."Label", 'Value', mix."Value")
                ORDER BY mix."Value" DESC
            )::text
            FROM (
                SELECT
                    COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''), 'Unspecified') AS "Label",
                    COUNT(*) AS "Value"
                FROM __mj_bizappscommon."vwOrganizations" AS o3
                GROUP BY COALESCE(NULLIF(BTRIM(o3."OrganizationType"), ''), 'Unspecified')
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
    WHERE p2."Status" = 'Active'
      AND NULLIF(BTRIM(COALESCE(p2."PrimaryEmail", p2."Email")), '') IS NULL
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
    WHERE o2."Status" = 'Active' AND o2."OrganizationTypeID" IS NULL
    ORDER BY o2."__mj_CreatedAt" DESC
    LIMIT 1
) AS ot ON TRUE

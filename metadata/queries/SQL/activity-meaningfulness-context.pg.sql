-- PostgreSQL twin of activity-meaningfulness-context.sql.
-- Context query for Activity Meaningfulness Scoring feature pipeline.
-- Strictly snippet-only and privacy-safe: projects structural activity metadata,
-- participant/link counts, duration, and bounded title/description excerpts without
-- loading full message bodies (ActivityFile), raw Details blobs, or contact PII.
SELECT
    a."ID" AS "ActivityID",
    a."ActivityType" AS "ActivityType",
    a."Direction" AS "Direction",
    a."Status" AS "Status",
    a."Outcome" AS "Outcome",
    a."Visibility" AS "Visibility",
    a."Source" AS "Source",
    a."IsAutoReply" AS "IsAutoReply",
    CASE
        WHEN a."EndedAt" IS NOT NULL AND a."EndedAt" >= a."StartedAt"
            THEN CAST(FLOOR(EXTRACT(EPOCH FROM (a."EndedAt" - a."StartedAt")) / 60.0) AS INTEGER)
        ELSE NULL
    END AS "DurationMinutes",
    CASE
        WHEN a."ExternalThreadID" IS NOT NULL OR a."ParentActivityID" IS NOT NULL
            THEN 1
        ELSE 0
    END AS "IsThreaded",
    CASE
        WHEN a."Description" IS NOT NULL THEN CHAR_LENGTH(a."Description")
        ELSE 0
    END AS "DescriptionLength",
    LEFT(COALESCE(a."Title", ''), 160) AS "TitleSnippet",
    LEFT(COALESCE(a."Description", ''), 300) AS "DescriptionSnippet",
    COALESCE(ls."ParticipantCount", 0) AS "ParticipantCount",
    COALESCE(ls."OrganizationCount", 0) AS "OrganizationCount",
    COALESCE(ls."RegardingCount", 0) AS "RegardingCount"
FROM __mj_bizappscommon."vwActivities" AS a
LEFT JOIN LATERAL (
    SELECT
        SUM(CASE WHEN al."Entity" = 'MJ_BizApps_Common: People' THEN 1 ELSE 0 END) AS "ParticipantCount",
        SUM(CASE WHEN al."Entity" = 'MJ_BizApps_Common: Organizations' THEN 1 ELSE 0 END) AS "OrganizationCount",
        SUM(CASE WHEN al."Role" = 'Regarding' THEN 1 ELSE 0 END) AS "RegardingCount"
    FROM __mj_bizappscommon."vwActivityLinks" AS al
    WHERE al."ActivityID" = a."ID"
) AS ls ON TRUE
WHERE a."ID" = {{ ActivityID | sqlString }}
  AND a."Visibility" = 'Internal'

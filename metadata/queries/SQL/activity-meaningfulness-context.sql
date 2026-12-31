-- Context query for Activity Meaningfulness Scoring feature pipeline.
-- Strictly snippet-only and privacy-safe: projects structural activity metadata,
-- participant/link counts, duration, and bounded title/description excerpts without
-- loading full message bodies (ActivityFile), raw Details blobs, or contact PII.
SELECT
    a.ID AS ActivityID,
    a.ActivityType AS ActivityType,
    a.Direction AS Direction,
    a.Status AS Status,
    a.Outcome AS Outcome,
    a.Visibility AS Visibility,
    a.Source AS Source,
    a.IsAutoReply AS IsAutoReply,
    CASE
        WHEN a.EndedAt IS NOT NULL AND a.EndedAt >= a.StartedAt
            THEN DATEDIFF(MINUTE, a.StartedAt, a.EndedAt)
        ELSE NULL
    END AS DurationMinutes,
    CASE
        WHEN a.ExternalThreadID IS NOT NULL OR a.ParentActivityID IS NOT NULL
            THEN 1
        ELSE 0
    END AS IsThreaded,
    CASE
        WHEN a.Description IS NOT NULL THEN LEN(a.Description)
        ELSE 0
    END AS DescriptionLength,
    LEFT(COALESCE(a.Title, N''), 160) AS TitleSnippet,
    LEFT(COALESCE(a.Description, N''), 300) AS DescriptionSnippet,
    COALESCE(linkStats.ParticipantCount, 0) AS ParticipantCount,
    COALESCE(linkStats.OrganizationCount, 0) AS OrganizationCount,
    COALESCE(linkStats.RegardingCount, 0) AS RegardingCount
FROM [__mj_BizAppsCommon].[vwActivities] AS a
OUTER APPLY (
    SELECT
        SUM(CASE WHEN al.Entity = 'MJ_BizApps_Common: People' THEN 1 ELSE 0 END) AS ParticipantCount,
        SUM(CASE WHEN al.Entity = 'MJ_BizApps_Common: Organizations' THEN 1 ELSE 0 END) AS OrganizationCount,
        SUM(CASE WHEN al.Role = 'Regarding' THEN 1 ELSE 0 END) AS RegardingCount
    FROM [__mj_BizAppsCommon].[vwActivityLinks] AS al
    WHERE al.ActivityID = a.ID
) AS linkStats
WHERE a.ID = {{ ActivityID | sqlString }}
  AND a.Visibility = 'Internal';

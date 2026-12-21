-- PostgreSQL twin of activity-with-contact-history.sql.
-- Context query for Activity Sentiment & Tagging feature pipeline.
-- Returns the target activity along with the linked contact's prior activities for baseline comparison.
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
      AND al."Entity" = 'MJ_BizApps_Common: People'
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
       AND al2."Entity" = 'MJ_BizApps_Common: People'
       AND LOWER(al2."RecordID") = LOWER(tpl."PersonID")
    WHERE a."ID" <> ta."ID"
      AND a."StartedAt" <= ta."StartedAt"
    ORDER BY a."StartedAt" DESC
    LIMIT 10
) AS pa ON TRUE
WHERE ta."ID" = {{ ActivityID | sqlString }}

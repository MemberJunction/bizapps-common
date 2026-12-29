-- PostgreSQL twin of directory-people-per-day.sql.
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
    WHERE x."__mj_CreatedAt" >= NOW() - INTERVAL '8 days'
) AS d ON TRUE

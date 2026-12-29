-- PostgreSQL twin of party-lookup-organizations.sql.
-- Party lookup for Organizations: case-insensitive prefix match on base-table columns, LIMIT 20.
-- Contract shared by every party lookup query (bizapps-party-field): columns ID, Name, Detail;
-- parameters Term (required) and Domain (optional, already normalized by the picker).
SELECT
    o."ID",
    o."Name",
    NULLIF(CONCAT_WS(' · ', NULLIF(o."Acronym", ''), NULLIF(o."WebsiteDomain", '')), '') AS "Detail"
FROM __mj_bizappscommon."Organization" AS o
WHERE o."Name" ILIKE {{ Term | sqlLikeBegins }}
   OR o."LegalName" ILIKE {{ Term | sqlLikeBegins }}
   OR o."Acronym" ILIKE {{ Term | sqlLikeBegins }}
{% if Domain %}   OR o."WebsiteDomain" ILIKE {{ Domain | sqlLikeBegins }}
{% endif %}ORDER BY o."Name", o."ID"
LIMIT 20

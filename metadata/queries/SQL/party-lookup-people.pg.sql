-- PostgreSQL twin of party-lookup-people.sql.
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

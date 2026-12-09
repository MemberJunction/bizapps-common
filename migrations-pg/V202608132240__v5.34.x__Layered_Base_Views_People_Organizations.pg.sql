-- =============================================================================
-- PostgreSQL counterpart of V202608132240__v5.34.x__Layered_Base_Views_People_Organizations.sql
-- Layered base view wrappers for People and Organizations (vwPeople, vwOrganizations).
-- =============================================================================

SET search_path TO __mj_bizappscommon, public;

DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwPeople" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwPeople"
AS
SELECT
    g.*,
    addr."Line1"         AS "PrimaryAddressLine1",
    addr."Line2"         AS "PrimaryAddressLine2",
    addr."City"          AS "PrimaryAddressCity",
    addr."StateProvince" AS "PrimaryAddressState",
    addr."PostalCode"    AS "PrimaryAddressPostalCode",
    addr."Country"       AS "PrimaryAddressCountry",
    addr."Latitude"      AS "PrimaryAddressLatitude",
    addr."Longitude"     AS "PrimaryAddressLongitude",
    addrType."Name"      AS "PrimaryAddressType",
    COALESCE(cm_email."Value", g."Email") AS "PrimaryEmail",
    COALESCE(cm_phone."Value", g."Phone") AS "PrimaryPhone",
    emp_org."ID"         AS "CurrentOrganizationID",
    emp_org."Name"       AS "CurrentOrganizationName",
    emp_rel."Title"      AS "CurrentJobTitle"
FROM ${flyway:defaultSchema}."vwPeopleGenerated" AS g
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressLink" AS al
  ON al."RecordID" = g."ID"::text
 AND al."EntityID" = (
     SELECT "ID" FROM ${mjSchema}."Entity"
     WHERE "Name" = 'MJ_BizApps_Common: People'
 )
 AND al."IsPrimary" = TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Address" AS addr
  ON addr."ID" = al."AddressID"
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressType" AS addrType
  ON addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_email
  ON cm_email."PersonID" = g."ID"
 AND cm_email."IsPrimary" = TRUE
 AND cm_email."ContactTypeID" = (
     SELECT "ID" FROM ${flyway:defaultSchema}."ContactType"
     WHERE "Name" = 'Email'
 )
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_phone
  ON cm_phone."PersonID" = g."ID"
 AND cm_phone."IsPrimary" = TRUE
 AND cm_phone."ContactTypeID" = (
     SELECT "ID" FROM ${flyway:defaultSchema}."ContactType"
     WHERE "Name" = 'Mobile Phone'
 )
LEFT JOIN LATERAL (
    SELECT
        r."Title",
        r."ToOrganizationID"
    FROM ${flyway:defaultSchema}."Relationship" AS r
    INNER JOIN ${flyway:defaultSchema}."RelationshipType" AS rt
      ON rt."ID" = r."RelationshipTypeID"
    WHERE rt."Name" = 'Employee'
      AND r."FromPersonID" = g."ID"
      AND r."Status" = 'Active'
    ORDER BY r."StartDate" DESC
    LIMIT 1
) AS emp_rel ON TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Organization" AS emp_org
  ON emp_org."ID" = emp_rel."ToOrganizationID";

GRANT SELECT ON ${flyway:defaultSchema}."vwPeople" TO "cdp_UI", "cdp_Developer", "cdp_Integration";

DROP VIEW IF EXISTS ${flyway:defaultSchema}."vwOrganizations" CASCADE;

CREATE VIEW ${flyway:defaultSchema}."vwOrganizations"
AS
SELECT
    g.*,
    addr."Line1"         AS "PrimaryAddressLine1",
    addr."Line2"         AS "PrimaryAddressLine2",
    addr."City"          AS "PrimaryAddressCity",
    addr."StateProvince" AS "PrimaryAddressState",
    addr."PostalCode"    AS "PrimaryAddressPostalCode",
    addr."Country"       AS "PrimaryAddressCountry",
    addrType."Name"      AS "PrimaryAddressType",
    COALESCE(cm_email."Value", g."Email") AS "PrimaryEmail",
    COALESCE(cm_phone."Value", g."Phone") AS "PrimaryPhone",
    (
        SELECT COUNT(*)
        FROM ${flyway:defaultSchema}."Relationship" AS r
        INNER JOIN ${flyway:defaultSchema}."RelationshipType" AS rt
          ON rt."ID" = r."RelationshipTypeID"
        WHERE rt."Category" = 'PersonToOrganization'
          AND r."ToOrganizationID" = g."ID"
          AND r."Status" = 'Active'
    ) AS "ActivePersonCount",
    (
        SELECT COUNT(*)
        FROM ${flyway:defaultSchema}."Organization" AS child
        WHERE child."ParentID" = g."ID"
          AND child."Status" = 'Active'
    ) AS "ChildOrgCount"
FROM ${flyway:defaultSchema}."vwOrganizationsGenerated" AS g
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressLink" AS al
  ON al."RecordID" = g."ID"::text
 AND al."EntityID" = (
     SELECT "ID" FROM ${mjSchema}."Entity"
     WHERE "Name" = 'MJ_BizApps_Common: Organizations'
 )
 AND al."IsPrimary" = TRUE
LEFT OUTER JOIN ${flyway:defaultSchema}."Address" AS addr
  ON addr."ID" = al."AddressID"
LEFT OUTER JOIN ${flyway:defaultSchema}."AddressType" AS addrType
  ON addrType."ID" = al."AddressTypeID"
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_email
  ON cm_email."OrganizationID" = g."ID"
 AND cm_email."IsPrimary" = TRUE
 AND cm_email."ContactTypeID" = (
     SELECT "ID" FROM ${flyway:defaultSchema}."ContactType"
     WHERE "Name" = 'Email'
 )
LEFT OUTER JOIN ${flyway:defaultSchema}."ContactMethod" AS cm_phone
  ON cm_phone."OrganizationID" = g."ID"
 AND cm_phone."IsPrimary" = TRUE
 AND cm_phone."ContactTypeID" = (
     SELECT "ID" FROM ${flyway:defaultSchema}."ContactType"
     WHERE "Name" = 'Mobile Phone'
 );

GRANT SELECT ON ${flyway:defaultSchema}."vwOrganizations" TO "cdp_UI", "cdp_Developer", "cdp_Integration";

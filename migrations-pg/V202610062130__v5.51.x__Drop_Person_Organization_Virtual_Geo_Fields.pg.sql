-- =============================================================================
-- Migration: V202610062130__v5.51.x__Drop_Person_Organization_Virtual_Geo_Fields.pg.sql
-- Description: Drop the virtual __mj_Latitude / __mj_Longitude EntityField rows
--              from People and Organizations (#215).
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DELETE FROM ${mjSchema}."EntityFieldValue"
WHERE "EntityFieldID" IN (
    SELECT "ID" FROM ${mjSchema}."EntityField"
    WHERE "EntityID" IN ('7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'C70448F9-9792-41D7-A82C-784B66429D54')
      AND "Name" IN ('__mj_Latitude', '__mj_Longitude')
);

DO $$
BEGIN
    IF to_regclass('${mjSchema}."EntityFieldPermission"') IS NOT NULL THEN
        EXECUTE 'DELETE FROM ${mjSchema}."EntityFieldPermission"
                 WHERE "EntityFieldID" IN (
                     SELECT "ID" FROM ${mjSchema}."EntityField"
                     WHERE "EntityID" IN (''7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'', ''C70448F9-9792-41D7-A82C-784B66429D54'')
                       AND "Name" IN (''__mj_Latitude'', ''__mj_Longitude'')
                 )';
    END IF;
END $$;

DELETE FROM ${mjSchema}."EntityField"
WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
  AND "Name" IN ('__mj_Latitude', '__mj_Longitude');

DELETE FROM ${mjSchema}."EntityField"
WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'
  AND "Name" IN ('__mj_Latitude', '__mj_Longitude');

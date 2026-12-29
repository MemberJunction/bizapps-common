-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202609101800__v5.39.x__Heal_Missing_EntityFields.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7b94ad01-7880-4fae-97d8-db0e934c3f5f' OR ("EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND "Name" = '__mj_Latitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "ExtendedType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7b94ad01-7880-4fae-97d8-db0e934c3f5f', '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E'), '__mj_Latitude', '__mj_Latitude', 'decimal', 5, 9, 6, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', 'GeoLatitude', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7b94ad02-7880-4fae-97d8-db0e934c3f5f' OR ("EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E' AND "Name" = '__mj_Longitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "ExtendedType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7b94ad02-7880-4fae-97d8-db0e934c3f5f', '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E'), '__mj_Longitude', '__mj_Longitude', 'decimal', 5, 9, 6, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', 'GeoLongitude', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8f910bcc-a121-481b-9ff0-ae33e5bdbb87' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'Activity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8f910bcc-a121-481b-9ff0-ae33e5bdbb87', '232C27E0-0AAC-450B-B902-251EF20A2802', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802'), 'Activity', 'Activity', 'nvarchar', 1000, 0, 0, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '99ee4347-a71c-4687-ab14-ece54ccbbdcd' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'Activity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('99ee4347-a71c-4687-ab14-ece54ccbbdcd', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894'), 'Activity', 'Activity', 'nvarchar', 1000, 0, 0, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

/* ----------------------------------------------------------------------------- */
/* Update entity timestamps */
/* ----------------------------------------------------------------------------- */
UPDATE "__mj"."Entity" SET "__mj_UpdatedAt" = NOW()
WHERE
  "ID" IN (
    '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', /* Addresses */
    '232C27E0-0AAC-450B-B902-251EF20A2802', /* Activity Files */
    '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Activity Links */
  );

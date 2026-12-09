-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608140700__v5.34.x__Layered_Base_Views_EntityFields.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_BizAppsCommon;
SET search_path TO __mj_BizAppsCommon, public;
SET standard_conforming_strings = on;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '929b0dcf-729b-4b17-ac2e-18e5671473e7' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressLine1')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('929b0dcf-729b-4b17-ac2e-18e5671473e7', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 19, 'PrimaryAddressLine1', 'Primary Address Line 1', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '946e9fd4-7cda-4722-865a-4377c84055de' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressLine2')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('946e9fd4-7cda-4722-865a-4377c84055de', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 20, 'PrimaryAddressLine2', 'Primary Address Line 2', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f469b1e3-fe73-4b08-93b3-8ebc58742a35' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressCity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f469b1e3-fe73-4b08-93b3-8ebc58742a35', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 21, 'PrimaryAddressCity', 'Primary Address City', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ea2cae4f-d869-4769-b956-1897f1b570a6' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressState')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ea2cae4f-d869-4769-b956-1897f1b570a6', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 22, 'PrimaryAddressState', 'Primary Address State', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a0464431-b896-4ee6-ac99-3352e650164f' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressPostalCode')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a0464431-b896-4ee6-ac99-3352e650164f', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 23, 'PrimaryAddressPostalCode', 'Primary Address Postal Code', NULL, 'nvarchar', 40, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '60e759aa-6aae-486a-b99b-3b0d34af0b9c' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressCountry')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('60e759aa-6aae-486a-b99b-3b0d34af0b9c', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 24, 'PrimaryAddressCountry', 'Primary Address Country', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '634bb0a2-6b45-4198-b9a9-496bab064494' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryAddressType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('634bb0a2-6b45-4198-b9a9-496bab064494', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 25, 'PrimaryAddressType', 'Primary Address Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5bf9e694-1cef-435f-b4c0-eebcbcec4d83' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryEmail')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5bf9e694-1cef-435f-b4c0-eebcbcec4d83', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 26, 'PrimaryEmail', 'Primary Email', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ce25e78e-0730-4b37-bf9f-5ad3086455fe' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'PrimaryPhone')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ce25e78e-0730-4b37-bf9f-5ad3086455fe', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 27, 'PrimaryPhone', 'Primary Phone', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e2b2a2e0-c54e-4cf6-9dba-e8f2610d50b9' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'ActivePersonCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e2b2a2e0-c54e-4cf6-9dba-e8f2610d50b9', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 28, 'ActivePersonCount', 'Active Person Count', NULL, 'int', 4, 10, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5dc1422c-a059-48a0-8139-04a05fbecbba' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = 'ChildOrgCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5dc1422c-a059-48a0-8139-04a05fbecbba', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 29, 'ChildOrgCount', 'Child Org Count', NULL, 'int', 4, 10, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b8e4bfef-df50-4de7-9202-1b95ff662f51' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressLine1')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b8e4bfef-df50-4de7-9202-1b95ff662f51', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 21, 'PrimaryAddressLine1', 'Primary Address Line 1', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '83c29103-8c1c-4483-99a4-3c9a002cf6db' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressLine2')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('83c29103-8c1c-4483-99a4-3c9a002cf6db', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 22, 'PrimaryAddressLine2', 'Primary Address Line 2', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'df8cc5b5-f424-4b3c-8d37-4e6c247477aa' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressCity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('df8cc5b5-f424-4b3c-8d37-4e6c247477aa', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 23, 'PrimaryAddressCity', 'Primary Address City', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f847d2da-3f4a-48c9-8db1-add65d33b6cf' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressState')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f847d2da-3f4a-48c9-8db1-add65d33b6cf', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 24, 'PrimaryAddressState', 'Primary Address State', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '649c5408-a3c4-4290-b543-9bff661ebced' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressPostalCode')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('649c5408-a3c4-4290-b543-9bff661ebced', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 25, 'PrimaryAddressPostalCode', 'Primary Address Postal Code', NULL, 'nvarchar', 40, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f7613583-6b36-4589-b6d5-d6a6cac04657' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressCountry')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f7613583-6b36-4589-b6d5-d6a6cac04657', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 26, 'PrimaryAddressCountry', 'Primary Address Country', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '805a2011-2d53-4008-86ab-026b516ae51a' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressLatitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('805a2011-2d53-4008-86ab-026b516ae51a', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 27, 'PrimaryAddressLatitude', 'Primary Address Latitude', NULL, 'decimal', 5, 9, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8d7d598f-67a8-4b97-869a-4f31b1832a9d' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressLongitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8d7d598f-67a8-4b97-869a-4f31b1832a9d', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 28, 'PrimaryAddressLongitude', 'Primary Address Longitude', NULL, 'decimal', 5, 9, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0aa8e2bb-850a-4470-9667-6556b3eacb96' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryAddressType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0aa8e2bb-850a-4470-9667-6556b3eacb96', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 29, 'PrimaryAddressType', 'Primary Address Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2c5f0735-bcce-4ffe-a225-df937dace682' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryEmail')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2c5f0735-bcce-4ffe-a225-df937dace682', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 30, 'PrimaryEmail', 'Primary Email', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2470ef76-2225-4ac3-958b-a01b3a48b910' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'PrimaryPhone')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2470ef76-2225-4ac3-958b-a01b3a48b910', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 31, 'PrimaryPhone', 'Primary Phone', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b938e862-cc06-4826-9ee0-ffe36eb7c5ac' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'CurrentOrganizationID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b938e862-cc06-4826-9ee0-ffe36eb7c5ac', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 32, 'CurrentOrganizationID', 'Current Organization ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0904a337-b7d5-4ef5-a431-d780f5ea6140' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'CurrentOrganizationName')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0904a337-b7d5-4ef5-a431-d780f5ea6140', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 33, 'CurrentOrganizationName', 'Current Organization Name', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '272efe15-04a0-4421-82d1-272c18d9edd2' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = 'CurrentJobTitle')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('272efe15-04a0-4421-82d1-272c18d9edd2', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 34, 'CurrentJobTitle', 'Current Job Title', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8fa94804-739d-4acf-80b3-a9b09320d244' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = '__mj_Latitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8fa94804-739d-4acf-80b3-a9b09320d244', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 18, '__mj_Latitude', 'Mj Latitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '9534920d-7eb0-441a-93ca-e732cfa9141b' OR ("EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54' AND "Name" = '__mj_Longitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9534920d-7eb0-441a-93ca-e732cfa9141b', 'C70448F9-9792-41D7-A82C-784B66429D54' /* Entity: MJ_BizApps_Common: Organizations */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54') + 19, '__mj_Longitude', 'Mj Longitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dcbafe92-f383-4836-929c-59f6d1b8438a' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = '__mj_Latitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dcbafe92-f383-4836-929c-59f6d1b8438a', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 21, '__mj_Latitude', 'Mj Latitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '38138f10-0416-49e1-a6b8-f13f03819d15' OR ("EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND "Name" = '__mj_Longitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('38138f10-0416-49e1-a6b8-f13f03819d15', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' /* Entity: MJ_BizApps_Common: People */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F') + 22, '__mj_Longitude', 'Mj Longitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

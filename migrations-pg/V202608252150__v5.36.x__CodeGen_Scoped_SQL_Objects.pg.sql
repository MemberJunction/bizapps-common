-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608252150__v5.36.x__CodeGen_Scoped_SQL_Objects.sql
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
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a77e31c4-88df-4a47-8d5e-66d9d772027a' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a77e31c4-88df-4a47-8d5e-66d9d772027a', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7d436256-f1ba-4c03-8f90-f368e1ccaf0e' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'StartedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7d436256-f1ba-4c03-8f90-f368e1ccaf0e', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 3, 'StartedAt', 'Started At', 'Sort key for every timeline. Instant events use the date/time of the event.', 'datetimeoffset', 10, 34, 7, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '68ad9d59-4f16-4e52-a13a-93e2664bfeff' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'EndedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('68ad9d59-4f16-4e52-a13a-93e2664bfeff', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 4, 'EndedAt', 'Ended At', 'End of a meeting/call. Leave null for a point-in-time log. Must be >= StartedAt when set. Duration is derived; do not store it.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0c5459b1-2a7c-4b61-bb47-66f11e8da353' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Title')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0c5459b1-2a7c-4b61-bb47-66f11e8da353', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 5, 'Title', 'Title', 'Subject / one-line card title (e.g. Called Jane about renewal).', 'nvarchar', 1000, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '64dd388e-5094-417d-8f4b-ea5de773d736' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Status')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('64dd388e-5094-417d-8f4b-ea5de773d736', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 8, 'Status', 'Status', 'Logged (default for a past event), Scheduled, Completed, Cancelled, or Failed.', 'nvarchar', 40, 0, 0, FALSE, 'Logged', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f143d296-772a-4e87-81ee-7d542c5ae6d0' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Outcome')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f143d296-772a-4e87-81ee-7d542c5ae6d0', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 9, 'Outcome', 'Outcome', 'Optional disposition: Connected, LeftVoicemail, NoAnswer, NoShow, Bounced, Interested, NotInterested. A filter, not a type.', 'nvarchar', 80, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '36846e42-d608-46b0-b914-63b113bddb48' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Visibility')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('36846e42-d608-46b0-b914-63b113bddb48', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 10, 'Visibility', 'Visibility', 'Internal (anyone who can read a Regarding record) or Private (LoggedByUserID only, until a PermissionEngine domain exists). Manual default is Internal; synced mail should default Private in the engine.', 'nvarchar', 40, 0, 0, FALSE, 'Internal', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '59ed2435-0a40-48df-b907-8ed46bde7594' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Source')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('59ed2435-0a40-48df-b907-8ed46bde7594', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 11, 'Source', 'Source', 'How the row was written: Manual, System, or Integration.', 'nvarchar', 40, 0, 0, FALSE, 'Manual', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd52954ad-1668-4d93-8eb5-0a9430e9dd46' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'SourceSystem')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d52954ad-1668-4d93-8eb5-0a9430e9dd46', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 12, 'SourceSystem', 'Source System', 'Provider name for idempotent sync (Microsoft365, Gmail, Zoom). Required when ExternalID is set.', 'nvarchar', 160, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1dd06bda-9a1a-499e-921a-75f7421e8886' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ExternalID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1dd06bda-9a1a-499e-921a-75f7421e8886', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 13, 'ExternalID', 'External ID', 'Provider message/event id. Unique with SourceSystem where set — never dedup by subject.', 'nvarchar', 800, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5387bcae-7cf0-417a-9a90-00a724980cd8' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ExternalThreadID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5387bcae-7cf0-417a-9a90-00a724980cd8', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 14, 'ExternalThreadID', 'External Thread ID', 'Email or calendar thread id used to group replies.', 'nvarchar', 800, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e9908ffa-72f7-4f3c-99b1-18697cfa92a2' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'LoggedByUserID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e9908ffa-72f7-4f3c-99b1-18697cfa92a2', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 16, 'LoggedByUserID', 'Logged By User ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'E1238F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'be249655-29f6-4b9f-9c65-b75818f1d943' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Location')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('be249655-29f6-4b9f-9c65-b75818f1d943', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 17, 'Location', 'Location', 'Meeting place as text. Optional AddressID is the structured location.', 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4d848bc2-b12b-4ecc-a5ac-11519b3962c3' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'AddressID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4d848bc2-b12b-4ecc-a5ac-11519b3962c3', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 18, 'AddressID', 'Address ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '929ab16d-299d-4942-b2a9-b907c0273122' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('929ab16d-299d-4942-b2a9-b907c0273122', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 21, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c70a8646-f64d-40a8-ba96-6dac95f980d0' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c70a8646-f64d-40a8-ba96-6dac95f980d0', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 22, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'afac551b-ea9a-4bdf-9f54-bb7b47e3e79f' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'LoggedByUser')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('afac551b-ea9a-4bdf-9f54-bb7b47e3e79f', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 24, 'LoggedByUser', 'Logged By User', NULL, 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6060d1ad-ed2c-4465-b52a-df4c07783cf2' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Address')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6060d1ad-ed2c-4465-b52a-df4c07783cf2', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 25, 'Address', 'Address', NULL, 'nvarchar', 510, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd70b6ee4-51d2-40f5-a8fa-7ecd8f1e6477' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivityType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d70b6ee4-51d2-40f5-a8fa-7ecd8f1e6477', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 16, 'ActivityType', 'Activity Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

/* SQL text to update existing entity fields from schema */
/* SQL text to set default column width where needed */
/* SQL text to insert entity field value with ID b3bbf531-de64-4de8-bccc-9006c967e7e4 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b3bbf531-de64-4de8-bccc-9006c967e7e4',
    'F73D370A-4708-4E90-AF7F-6194848DF918',
    1,
    'Generic',
    'Generic',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 784b01d2-ba32-4036-8955-6da7decfef17 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '784b01d2-ba32-4036-8955-6da7decfef17',
    'F73D370A-4708-4E90-AF7F-6194848DF918',
    2,
    'Gmail',
    'Gmail',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d4311757-4335-43d4-9b43-22957bcc5e54 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd4311757-4335-43d4-9b43-22957bcc5e54',
    'F73D370A-4708-4E90-AF7F-6194848DF918',
    3,
    'Microsoft365',
    'Microsoft365',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 387db63f-ef88-462d-9d4c-dabac48bae0e */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '387db63f-ef88-462d-9d4c-dabac48bae0e',
    'F73D370A-4708-4E90-AF7F-6194848DF918',
    4,
    'Zoom',
    'Zoom',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID F73D370A-4708-4E90-AF7F-6194848DF918 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'F73D370A-4708-4E90-AF7F-6194848DF918';
/* SQL text to insert entity field value with ID 39a427c3-e0a2-490f-b847-a777172250bd */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '39a427c3-e0a2-490f-b847-a777172250bd',
    'C66A81AA-25FF-461B-8C8D-F8E99382F5A0',
    1,
    'Active',
    'Active',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID acc3df3f-8ca1-4644-9253-3d9ae2843318 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'acc3df3f-8ca1-4644-9253-3d9ae2843318',
    'C66A81AA-25FF-461B-8C8D-F8E99382F5A0',
    2,
    'Disabled',
    'Disabled',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID ee12ddf0-07bc-4362-ab54-286ddfc7a58a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'ee12ddf0-07bc-4362-ab54-286ddfc7a58a',
    'C66A81AA-25FF-461B-8C8D-F8E99382F5A0',
    3,
    'Error',
    'Error',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 53cbbe3d-233a-49ac-98c3-31334c93a57a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '53cbbe3d-233a-49ac-98c3-31334c93a57a',
    'C66A81AA-25FF-461B-8C8D-F8E99382F5A0',
    4,
    'Paused',
    'Paused',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID C66A81AA-25FF-461B-8C8D-F8E99382F5A0 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'C66A81AA-25FF-461B-8C8D-F8E99382F5A0';
/* SQL text to insert entity field value with ID 45818c5c-358b-41b3-9b8d-1f1a3540a783 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '45818c5c-358b-41b3-9b8d-1f1a3540a783',
    '1F569493-170C-42FB-BD80-821BEB6C75ED',
    1,
    'Bidirectional',
    'Bidirectional',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 09dfe203-c804-4937-ab89-97f8a142fe4e */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '09dfe203-c804-4937-ab89-97f8a142fe4e',
    '1F569493-170C-42FB-BD80-821BEB6C75ED',
    2,
    'Inbound',
    'Inbound',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID c3eb3b62-2b90-4c9a-9bf7-5180d9d9ced5 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'c3eb3b62-2b90-4c9a-9bf7-5180d9d9ced5',
    '1F569493-170C-42FB-BD80-821BEB6C75ED',
    3,
    'Outbound',
    'Outbound',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 1F569493-170C-42FB-BD80-821BEB6C75ED */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '1F569493-170C-42FB-BD80-821BEB6C75ED';
/* SQL text to insert entity field value with ID a0381323-d458-4e44-a0cd-928a67972b78 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a0381323-d458-4e44-a0cd-928a67972b78',
    '55B36A7F-5704-4F3E-8271-FF127FF080E0',
    1,
    'Inbound',
    'Inbound',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID ac00a083-2bfc-49a6-901b-73a345eda5bd */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'ac00a083-2bfc-49a6-901b-73a345eda5bd',
    '55B36A7F-5704-4F3E-8271-FF127FF080E0',
    2,
    'Internal',
    'Internal',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 531e25cc-681a-4e28-ae3e-e43d574495a6 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '531e25cc-681a-4e28-ae3e-e43d574495a6',
    '55B36A7F-5704-4F3E-8271-FF127FF080E0',
    3,
    'Outbound',
    'Outbound',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 55B36A7F-5704-4F3E-8271-FF127FF080E0 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '55B36A7F-5704-4F3E-8271-FF127FF080E0';
/* SQL text to insert entity field value with ID 91815dd6-869a-4f6e-a24b-7d404af16690 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '91815dd6-869a-4f6e-a24b-7d404af16690',
    '64DD388E-5094-417D-8F4B-EA5DE773D736',
    1,
    'Cancelled',
    'Cancelled',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 5b1a9497-1fa3-4eaf-8fff-b00e763f9598 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '5b1a9497-1fa3-4eaf-8fff-b00e763f9598',
    '64DD388E-5094-417D-8F4B-EA5DE773D736',
    2,
    'Completed',
    'Completed',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 5a4b218b-9be7-4716-94c4-5cbc4bf75b12 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '5a4b218b-9be7-4716-94c4-5cbc4bf75b12',
    '64DD388E-5094-417D-8F4B-EA5DE773D736',
    3,
    'Failed',
    'Failed',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 000f5ae1-f9fe-4a59-80dd-7134c829a023 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '000f5ae1-f9fe-4a59-80dd-7134c829a023',
    '64DD388E-5094-417D-8F4B-EA5DE773D736',
    4,
    'Logged',
    'Logged',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 268b9db8-d20e-4ffd-81e7-52dcfc91a462 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '268b9db8-d20e-4ffd-81e7-52dcfc91a462',
    '64DD388E-5094-417D-8F4B-EA5DE773D736',
    5,
    'Scheduled',
    'Scheduled',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 64DD388E-5094-417D-8F4B-EA5DE773D736 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '64DD388E-5094-417D-8F4B-EA5DE773D736';
/* SQL text to insert entity field value with ID d531fa66-ea94-4946-b4e8-10c7ed4bbeb2 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd531fa66-ea94-4946-b4e8-10c7ed4bbeb2',
    '36846E42-D608-46B0-B914-63B113BDDB48',
    1,
    'Internal',
    'Internal',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d4e764b6-f4e4-4892-b213-9e6ecda82599 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd4e764b6-f4e4-4892-b213-9e6ecda82599',
    '36846E42-D608-46B0-B914-63B113BDDB48',
    2,
    'Private',
    'Private',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 36846E42-D608-46B0-B914-63B113BDDB48 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '36846E42-D608-46B0-B914-63B113BDDB48';
/* SQL text to insert entity field value with ID 94c238bd-dcc1-40b9-8170-52e121beaaca */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '94c238bd-dcc1-40b9-8170-52e121beaaca',
    '59ED2435-0A40-48DF-B907-8ED46BDE7594',
    1,
    'Integration',
    'Integration',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID fe036b1b-71af-4359-b2f9-f4013c6359d9 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'fe036b1b-71af-4359-b2f9-f4013c6359d9',
    '59ED2435-0A40-48DF-B907-8ED46BDE7594',
    2,
    'Manual',
    'Manual',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 38c77831-e0fa-4ca9-824c-b35853e04a83 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '38c77831-e0fa-4ca9-824c-b35853e04a83',
    '59ED2435-0A40-48DF-B907-8ED46BDE7594',
    3,
    'System',
    'System',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 59ED2435-0A40-48DF-B907-8ED46BDE7594 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '59ED2435-0A40-48DF-B907-8ED46BDE7594';
/* SQL text to insert entity field value with ID b40c6d83-f62d-4446-8ff5-7af1b490bef6 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b40c6d83-f62d-4446-8ff5-7af1b490bef6',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    1,
    'Bounced',
    'Bounced',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID bd3e47b2-533c-4593-9b96-d28dc1e14063 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'bd3e47b2-533c-4593-9b96-d28dc1e14063',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    2,
    'Connected',
    'Connected',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 457de93e-f051-4908-9143-cb9ae534542b */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '457de93e-f051-4908-9143-cb9ae534542b',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    3,
    'Interested',
    'Interested',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID b3c367ed-0f5c-4aec-90c7-932ae9aa33c8 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b3c367ed-0f5c-4aec-90c7-932ae9aa33c8',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    4,
    'LeftVoicemail',
    'LeftVoicemail',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d136b35b-fce2-497d-b835-66a35a91c76a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd136b35b-fce2-497d-b835-66a35a91c76a',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    5,
    'NoAnswer',
    'NoAnswer',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d411e5fe-e61f-486f-8f82-04cd0d825085 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd411e5fe-e61f-486f-8f82-04cd0d825085',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    6,
    'NoShow',
    'NoShow',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 19f1302b-2b67-4f4d-a359-ab9c3598e01c */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '19f1302b-2b67-4f4d-a359-ab9c3598e01c',
    'F143D296-772A-4E87-81EE-7D542C5AE6D0',
    7,
    'NotInterested',
    'NotInterested',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID F143D296-772A-4E87-81EE-7D542C5AE6D0 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'F143D296-772A-4E87-81EE-7D542C5AE6D0';
/* SQL text to insert entity field value with ID 0a26469f-2af2-4020-abeb-c39feef30b21 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '0a26469f-2af2-4020-abeb-c39feef30b21',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    1,
    'Attendee',
    'Attendee',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 09aa9b42-3dc8-44de-a6ed-02a4f7822b0a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '09aa9b42-3dc8-44de-a6ed-02a4f7822b0a',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    2,
    'Bcc',
    'Bcc',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 3cb151d6-8125-43f5-a640-ec48b2a06747 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '3cb151d6-8125-43f5-a640-ec48b2a06747',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    3,
    'Cc',
    'Cc',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID c9416130-7c84-4ff0-8efc-abf49fc5aa6a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'c9416130-7c84-4ff0-8efc-abf49fc5aa6a',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    4,
    'From',
    'From',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d4f740db-d800-42be-9c27-c6467791e574 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd4f740db-d800-42be-9c27-c6467791e574',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    5,
    'LoggedFor',
    'LoggedFor',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID cf5e65af-2173-4c61-9861-009c25ee70bb */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'cf5e65af-2173-4c61-9861-009c25ee70bb',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    6,
    'Organizer',
    'Organizer',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 8d833df8-1ed4-40dd-aa9f-7218dcf0a084 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '8d833df8-1ed4-40dd-aa9f-7218dcf0a084',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    7,
    'Participant',
    'Participant',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID b3e7aaf3-57e7-4ab8-bbd8-5e01aa11eaa6 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b3e7aaf3-57e7-4ab8-bbd8-5e01aa11eaa6',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    8,
    'Regarding',
    'Regarding',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID b269bd90-b785-4e41-9a9a-914d312642a8 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'b269bd90-b785-4e41-9a9a-914d312642a8',
    'FF3B032B-00DF-4B00-98C2-E83C4E634DF5',
    9,
    'To',
    'To',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID FF3B032B-00DF-4B00-98C2-E83C4E634DF5 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'FF3B032B-00DF-4B00-98C2-E83C4E634DF5';
/* SQL text to insert entity field value with ID 6864a7c8-6296-497f-8665-829f8695d869 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '6864a7c8-6296-497f-8665-829f8695d869',
    '4C13D5F6-4517-474B-B7EB-4455553B741D',
    1,
    'Email',
    'Email',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d424aef5-e5f5-41b3-a7ef-09ada9ac959b */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd424aef5-e5f5-41b3-a7ef-09ada9ac959b',
    '4C13D5F6-4517-474B-B7EB-4455553B741D',
    2,
    'ExternalUser',
    'ExternalUser',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 48e34d25-800c-44f9-9734-ffdc12009a6f */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '48e34d25-800c-44f9-9734-ffdc12009a6f',
    '4C13D5F6-4517-474B-B7EB-4455553B741D',
    3,
    'Phone',
    'Phone',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 4C13D5F6-4517-474B-B7EB-4455553B741D */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '4C13D5F6-4517-474B-B7EB-4455553B741D';
/* SQL text to insert entity field value with ID 2a6459ca-b896-4585-8395-5c6d4c27cc35 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '2a6459ca-b896-4585-8395-5c6d4c27cc35',
    '201F0A1C-B553-4C4F-AF83-A3BFB4979143',
    1,
    'Attachment',
    'Attachment',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID e747bd15-b295-4494-9392-76da19be3150 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'e747bd15-b295-4494-9392-76da19be3150',
    '201F0A1C-B553-4C4F-AF83-A3BFB4979143',
    2,
    'Body',
    'Body',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID fcf1b873-15b0-4597-b11a-06b337baa53a */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'fcf1b873-15b0-4597-b11a-06b337baa53a',
    '201F0A1C-B553-4C4F-AF83-A3BFB4979143',
    3,
    'Ics',
    'Ics',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 201F0A1C-B553-4C4F-AF83-A3BFB4979143 */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '201F0A1C-B553-4C4F-AF83-A3BFB4979143';
/* SQL text to insert entity field value with ID 803445a0-9720-4777-8dba-79d0909c8a37 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '803445a0-9720-4777-8dba-79d0909c8a37',
    'D4794101-7846-413E-8858-6EB0C756206F',
    1,
    'Exclude',
    'Exclude',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID 1110a66a-8b08-48c0-bd63-74f5e19ddfe7 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    '1110a66a-8b08-48c0-bd63-74f5e19ddfe7',
    'D4794101-7846-413E-8858-6EB0C756206F',
    2,
    'Include',
    'Include',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID D4794101-7846-413E-8858-6EB0C756206F */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = 'D4794101-7846-413E-8858-6EB0C756206F';
/* SQL text to insert entity field value with ID a98f6343-bcef-4eed-baa8-db66ede4ed59 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a98f6343-bcef-4eed-baa8-db66ede4ed59',
    '082DF2CA-E47E-4FF3-969A-A6B8D090A39A',
    1,
    'Inbound',
    'Inbound',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID d99f5ca7-a42d-472b-b250-614c2d415cc8 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'd99f5ca7-a42d-472b-b250-614c2d415cc8',
    '082DF2CA-E47E-4FF3-969A-A6B8D090A39A',
    2,
    'Internal',
    'Internal',
    NOW(),
    NOW()
  );
/* SQL text to insert entity field value with ID a5eb38cf-8f7b-4517-b4a0-981d4c448532 */
INSERT INTO "__mj"."EntityFieldValue" (
  "ID",
  "EntityFieldID",
  "Sequence",
  "Value",
  "Code",
  "__mj_CreatedAt",
  "__mj_UpdatedAt"
)
VALUES
  (
    'a5eb38cf-8f7b-4517-b4a0-981d4c448532',
    '082DF2CA-E47E-4FF3-969A-A6B8D090A39A',
    3,
    'Outbound',
    'Outbound',
    NOW(),
    NOW()
  );
/* SQL text to update ValueListType for entity field ID 082DF2CA-E47E-4FF3-969A-A6B8D090A39A */
UPDATE "__mj"."EntityField" SET "ValueListType" = 'List'
WHERE
  "ID" = '082DF2CA-E47E-4FF3-969A-A6B8D090A39A';
/* Create Entity Relationship: MJ_BizApps_Common: Activities -> MJ_BizApps_Common: Activities (One To Many via ParentActivityID) */;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'd107ada6-7936-4552-90aa-46769514c711') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d107ada6-7936-4552-90aa-46769514c711', '72E55425-8822-4E70-A075-116219CA5A5D', '72E55425-8822-4E70-A075-116219CA5A5D', 'ParentActivityID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '8ef06cc0-7dda-48a6-a21f-c4e77d3556c0') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8ef06cc0-7dda-48a6-a21f-c4e77d3556c0', '72E55425-8822-4E70-A075-116219CA5A5D', '232C27E0-0AAC-450B-B902-251EF20A2802', 'ActivityID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '3609b0ed-0e93-44f4-90e4-8b4cc4e4e9e9') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3609b0ed-0e93-44f4-90e4-8b4cc4e4e9e9', '72E55425-8822-4E70-A075-116219CA5A5D', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'ActivityID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '26a85a44-c969-4260-88c0-b882c6a8554f') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('26a85a44-c969-4260-88c0-b882c6a8554f', 'C22591BB-B33A-439C-9567-5494A7B71D8A', '72E55425-8822-4E70-A075-116219CA5A5D', 'ActivitySyncConnectionID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'b0b10252-170e-4d0d-a7ef-acf729f18ded') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b0b10252-170e-4d0d-a7ef-acf729f18ded', 'C22591BB-B33A-439C-9567-5494A7B71D8A', '21B78371-132C-4507-AED8-D44E366468F2', 'ActivitySyncConnectionID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '6e00d32e-5a86-4999-a7c3-4727b50cf13e') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6e00d32e-5a86-4999-a7c3-4727b50cf13e', 'E0238F34-2837-EF11-86D4-6045BDEE16E6', '9C48DF77-E4A1-4ADB-AABF-916F5798B894', 'EntityID', 'One To Many', TRUE, TRUE, 86, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'ed7dc265-4734-42d0-82e2-59c3358854fe') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ed7dc265-4734-42d0-82e2-59c3358854fe', 'E1238F34-2837-EF11-86D4-6045BDEE16E6', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'OwnerUserID', 'One To Many', TRUE, TRUE, 114, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '395d49c8-90dc-45d0-acab-c1bcd9dc4190') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('395d49c8-90dc-45d0-acab-c1bcd9dc4190', 'E1238F34-2837-EF11-86D4-6045BDEE16E6', '72E55425-8822-4E70-A075-116219CA5A5D', 'LoggedByUserID', 'One To Many', TRUE, TRUE, 115, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '078ce2c6-bc56-497d-9053-47ad1f3721e7') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('078ce2c6-bc56-497d-9053-47ad1f3721e7', '29248F34-2837-EF11-86D4-6045BDEE16E6', '232C27E0-0AAC-450B-B902-251EF20A2802', 'FileID', 'One To Many', TRUE, TRUE, 10, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'fb8c1891-14cd-4eb1-9518-bc5875504b67') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fb8c1891-14cd-4eb1-9518-bc5875504b67', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'ParentID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'e87f74fb-d7d9-41f3-8599-643acd06e4c9') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e87f74fb-d7d9-41f3-8599-643acd06e4c9', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', '72E55425-8822-4E70-A075-116219CA5A5D', 'ActivityTypeID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'b0ee93dc-8187-4493-90b0-df9ed4c5a5d6') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b0ee93dc-8187-4493-90b0-df9ed4c5a5d6', '8B748643-85FF-4B07-B3B6-B12EC7A399E6', '21B78371-132C-4507-AED8-D44E366468F2', 'ActivityTypeID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'a84c4fb7-b289-48f2-b3dd-5d9afd24cc84') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a84c4fb7-b289-48f2-b3dd-5d9afd24cc84', '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E', '72E55425-8822-4E70-A075-116219CA5A5D', 'AddressID', 'One To Many', TRUE, TRUE, 5, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '15085e8a-f107-4d09-8e95-d809d886a855' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'RootParentActivityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('15085e8a-f107-4d09-8e95-d809d886a855', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 27, 'RootParentActivityID', 'Root Parent Activity ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e1b95f39-7f1d-4359-9d83-e56903210bed' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivityIDDepth')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e1b95f39-7f1d-4359-9d83-e56903210bed', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 28, 'ParentActivityIDDepth', 'Parent Activity ID Depth', NULL, 'int', 4, 10, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '26d7d771-7b58-4efe-bda9-3e332ca8b0e5' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivityIDPath')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('26d7d771-7b58-4efe-bda9-3e332ca8b0e5', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 29, 'ParentActivityIDPath', 'Parent Activity ID Path', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6498dc84-5a50-43aa-a894-af0217adeb70' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivityIDIsLeaf')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6498dc84-5a50-43aa-a894-af0217adeb70', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 30, 'ParentActivityIDIsLeaf', 'Parent Activity ID Is Leaf', NULL, 'bit', 1, 1, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c3b07ce4-a244-4c3d-bd57-eed427a44d23' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivityIDChildCount')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c3b07ce4-a244-4c3d-bd57-eed427a44d23', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 31, 'ParentActivityIDChildCount', 'Parent Activity ID Child Count', NULL, 'int', 4, 10, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7dad09c3-0203-4de1-8655-d882d3bc5875' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7dad09c3-0203-4de1-8655-d882d3bc5875', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 24, 'ParentActivity', 'Parent Activity', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c5ad14b9-deb5-41ae-b1e7-0e928085ae39' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = '__mj_Latitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c5ad14b9-deb5-41ae-b1e7-0e928085ae39', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 28, '__mj_Latitude', 'Mj Latitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'baa8c311-ee92-4f3b-bb5f-000810af4894' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = '__mj_Longitude')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('baa8c311-ee92-4f3b-bb5f-000810af4894', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 29, '__mj_Longitude', 'Mj Longitude', NULL, 'decimal', 9, 10, 6, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- ===================== CodeGen (native PG, baked) =====================

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_type_id"
    ON "__mj_bizappscommon"."Activity" ("ActivityTypeID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_parent_activity_id"
    ON "__mj_bizappscommon"."Activity" ("ParentActivityID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_activity_sync_connection_id"
    ON "__mj_bizappscommon"."Activity" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_logged_by_user_id"
    ON "__mj_bizappscommon"."Activity" ("LoggedByUserID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_address_id"
    ON "__mj_bizappscommon"."Activity" ("AddressID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: vwActivities
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activities
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Activity
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivities"
AS
SELECT
    a.*,
    mjBizAppsCommonActivityType_ActivityTypeID."Name" AS "ActivityType",
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    MJUser_LoggedByUserID."Name" AS "LoggedByUser",
    mjBizAppsCommonAddress_AddressID."Line1" AS "Address"
FROM
    "__mj_bizappscommon"."Activity" AS a
INNER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    "a"."ActivityTypeID" = mjBizAppsCommonActivityType_ActivityTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
INNER JOIN
    "__mj"."User" AS MJUser_LoggedByUserID
  ON
    "a"."LoggedByUserID" = MJUser_LoggedByUserID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Address" AS mjBizAppsCommonAddress_AddressID
  ON
    "a"."AddressID" = mjBizAppsCommonAddress_AddressID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivities'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivities'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivities" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivities" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivity"(
    p_activitytypeid UUID,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Activity"
        (
            "ID",
            "ActivityTypeID",
                "Description",
                "Direction",
                "ParentActivityID",
                "ActivitySyncConnectionID",
                "Details",
                "StartedAt",
                "EndedAt",
                "Title",
                "Status",
                "Outcome",
                "Visibility",
                "Source",
                "SourceSystem",
                "ExternalID",
                "ExternalThreadID",
                "LoggedByUserID",
                "Location",
                "AddressID"
        )
    VALUES
        (
            v_new_id,
            p_activitytypeid,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                p_direction,
                CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, NULL) END,
                CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, NULL) END,
                CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, NULL) END,
                p_startedat,
                CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, NULL) END,
                p_title,
                COALESCE(p_status, 'Logged'),
                CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, NULL) END,
                COALESCE(p_visibility, 'Internal'),
                COALESCE(p_source, 'Manual'),
                CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, NULL) END,
                CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, NULL) END,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                p_loggedbyuserid,
                CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, NULL) END,
                CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivity" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivity"(
    p_activitytypeid UUID DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_parentactivityid_clear boolean DEFAULT false,
    p_parentactivityid UUID DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_details_clear boolean DEFAULT false,
    p_details TEXT DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_title varchar(500) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_outcome_clear boolean DEFAULT false,
    p_outcome varchar(40) DEFAULT NULL,
    p_visibility varchar(20) DEFAULT NULL,
    p_source varchar(20) DEFAULT NULL,
    p_sourcesystem_clear boolean DEFAULT false,
    p_sourcesystem varchar(80) DEFAULT NULL,
    p_externalid_clear boolean DEFAULT false,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_loggedbyuserid UUID DEFAULT NULL,
    p_location_clear boolean DEFAULT false,
    p_location varchar(500) DEFAULT NULL,
    p_addressid_clear boolean DEFAULT false,
    p_addressid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivities" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Activity"
    SET
        "ActivityTypeID" = COALESCE(p_activitytypeid, "ActivityTypeID"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Direction" = COALESCE(p_direction, "Direction"),
        "ParentActivityID" = CASE WHEN p_parentactivityid_clear = true THEN NULL ELSE COALESCE(p_parentactivityid, "ParentActivityID") END,
        "ActivitySyncConnectionID" = CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID") END,
        "Details" = CASE WHEN p_details_clear = true THEN NULL ELSE COALESCE(p_details, "Details") END,
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "EndedAt" = CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, "EndedAt") END,
        "Title" = COALESCE(p_title, "Title"),
        "Status" = COALESCE(p_status, "Status"),
        "Outcome" = CASE WHEN p_outcome_clear = true THEN NULL ELSE COALESCE(p_outcome, "Outcome") END,
        "Visibility" = COALESCE(p_visibility, "Visibility"),
        "Source" = COALESCE(p_source, "Source"),
        "SourceSystem" = CASE WHEN p_sourcesystem_clear = true THEN NULL ELSE COALESCE(p_sourcesystem, "SourceSystem") END,
        "ExternalID" = CASE WHEN p_externalid_clear = true THEN NULL ELSE COALESCE(p_externalid, "ExternalID") END,
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "LoggedByUserID" = COALESCE(p_loggedbyuserid, "LoggedByUserID"),
        "Location" = CASE WHEN p_location_clear = true THEN NULL ELSE COALESCE(p_location, "Location") END,
        "AddressID" = CASE WHEN p_addressid_clear = true THEN NULL ELSE COALESCE(p_addressid, "AddressID") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivities"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivity" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity" ON "__mj_bizappscommon"."Activity";

CREATE TRIGGER "trg_update_activity"
BEFORE UPDATE ON "__mj_bizappscommon"."Activity"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Activity
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivity'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivity"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."Activity"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivity" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_activity_sync_connection_id"
    ON "__mj_bizappscommon"."ActivitySyncRule" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_activity_type_id"
    ON "__mj_bizappscommon"."ActivitySyncRule" ("ActivityTypeID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: vwActivitySyncRules
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Rules
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRule
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRules"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    mjBizAppsCommonActivityType_ActivityTypeID."Name" AS "ActivityType"
FROM
    "__mj_bizappscommon"."ActivitySyncRule" AS a
INNER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    "a"."ActivityTypeID" = mjBizAppsCommonActivityType_ActivityTypeID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRules'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRules'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRules" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spCreateActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule"(
    p_id UUID DEFAULT NULL,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_action varchar(20) DEFAULT NULL,
    p_activitytypeid_clear boolean DEFAULT false,
    p_activitytypeid UUID DEFAULT NULL,
    p_direction_clear boolean DEFAULT false,
    p_direction varchar(20) DEFAULT NULL,
    p_datefrom_clear boolean DEFAULT false,
    p_datefrom TIMESTAMPTZ DEFAULT NULL,
    p_dateto_clear boolean DEFAULT false,
    p_dateto TIMESTAMPTZ DEFAULT NULL,
    p_includeattachments BOOLEAN DEFAULT NULL,
    p_filter_clear boolean DEFAULT false,
    p_filter TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRules" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRule"
        (
            "ID",
            "ActivitySyncConnectionID",
                "Name",
                "IsEnabled",
                "Sequence",
                "Action",
                "ActivityTypeID",
                "Direction",
                "DateFrom",
                "DateTo",
                "IncludeAttachments",
                "Filter"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncconnectionid,
                p_name,
                COALESCE(p_isenabled, TRUE),
                COALESCE(p_sequence, 0),
                COALESCE(p_action, 'Include'),
                CASE WHEN p_activitytypeid_clear = true THEN NULL ELSE COALESCE(p_activitytypeid, NULL) END,
                CASE WHEN p_direction_clear = true THEN NULL ELSE COALESCE(p_direction, NULL) END,
                CASE WHEN p_datefrom_clear = true THEN NULL ELSE COALESCE(p_datefrom, NULL) END,
                CASE WHEN p_dateto_clear = true THEN NULL ELSE COALESCE(p_dateto, NULL) END,
                COALESCE(p_includeattachments, FALSE),
                CASE WHEN p_filter_clear = true THEN NULL ELSE COALESCE(p_filter, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRules"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spUpdateActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule"(
    p_id UUID,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_action varchar(20) DEFAULT NULL,
    p_activitytypeid_clear boolean DEFAULT false,
    p_activitytypeid UUID DEFAULT NULL,
    p_direction_clear boolean DEFAULT false,
    p_direction varchar(20) DEFAULT NULL,
    p_datefrom_clear boolean DEFAULT false,
    p_datefrom TIMESTAMPTZ DEFAULT NULL,
    p_dateto_clear boolean DEFAULT false,
    p_dateto TIMESTAMPTZ DEFAULT NULL,
    p_includeattachments BOOLEAN DEFAULT NULL,
    p_filter_clear boolean DEFAULT false,
    p_filter TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRules" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRule"
    SET
        "ActivitySyncConnectionID" = COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID"),
        "Name" = COALESCE(p_name, "Name"),
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled"),
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "Action" = COALESCE(p_action, "Action"),
        "ActivityTypeID" = CASE WHEN p_activitytypeid_clear = true THEN NULL ELSE COALESCE(p_activitytypeid, "ActivityTypeID") END,
        "Direction" = CASE WHEN p_direction_clear = true THEN NULL ELSE COALESCE(p_direction, "Direction") END,
        "DateFrom" = CASE WHEN p_datefrom_clear = true THEN NULL ELSE COALESCE(p_datefrom, "DateFrom") END,
        "DateTo" = CASE WHEN p_dateto_clear = true THEN NULL ELSE COALESCE(p_dateto, "DateTo") END,
        "IncludeAttachments" = COALESCE(p_includeattachments, "IncludeAttachments"),
        "Filter" = CASE WHEN p_filter_clear = true THEN NULL ELSE COALESCE(p_filter, "Filter") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRules"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRule table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_rule" ON "__mj_bizappscommon"."ActivitySyncRule";

CREATE TRIGGER "trg_update_activity_sync_rule"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRule"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spDeleteActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRule"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Types
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_type_parent_id"
    ON "__mj_bizappscommon"."ActivityType" ("ParentID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Types
-- Item: vwActivityTypes
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Types
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivityType
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivityTypes"
AS
SELECT
    a.*,
    mjBizAppsCommonActivityType_ParentID."Name" AS "Parent"
FROM
    "__mj_bizappscommon"."ActivityType" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjBizAppsCommonActivityType_ParentID
  ON
    "a"."ParentID" = mjBizAppsCommonActivityType_ParentID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivityTypes'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivityTypes'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivityTypes" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivityTypes" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivityTypes" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivityTypes" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Types
-- Item: spCreateActivityType
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivityType"(
    p_id UUID DEFAULT NULL,
    p_code varchar(50) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_parentid_clear boolean DEFAULT false,
    p_parentid UUID DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_color_clear boolean DEFAULT false,
    p_color varchar(30) DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityTypes" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivityType"
        (
            "ID",
            "Code",
                "Name",
                "Description",
                "ParentID",
                "IconClass",
                "Color",
                "Sequence",
                "IsSystem",
                "IsActive"
        )
    VALUES
        (
            v_new_id,
            p_code,
                p_name,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, NULL) END,
                CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, NULL) END,
                CASE WHEN p_color_clear = true THEN NULL ELSE COALESCE(p_color, NULL) END,
                COALESCE(p_sequence, 0),
                COALESCE(p_issystem, FALSE),
                COALESCE(p_isactive, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityTypes"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivityType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivityType" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Types
-- Item: spUpdateActivityType
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivityType"(
    p_id UUID,
    p_code varchar(50) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_parentid_clear boolean DEFAULT false,
    p_parentid UUID DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_color_clear boolean DEFAULT false,
    p_color varchar(30) DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityTypes" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivityType"
    SET
        "Code" = COALESCE(p_code, "Code"),
        "Name" = COALESCE(p_name, "Name"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "ParentID" = CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, "ParentID") END,
        "IconClass" = CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, "IconClass") END,
        "Color" = CASE WHEN p_color_clear = true THEN NULL ELSE COALESCE(p_color, "Color") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "IsSystem" = COALESCE(p_issystem, "IsSystem"),
        "IsActive" = COALESCE(p_isactive, "IsActive")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityTypes"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivityType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivityType" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivityType table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_type"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_type" ON "__mj_bizappscommon"."ActivityType";

CREATE TRIGGER "trg_update_activity_type"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivityType"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_type"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Types
-- Item: spDeleteActivityType
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivityType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivityType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivityType"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivityType"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivityType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivityType" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Contact Methods
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_contact_method_person_id"
    ON "__mj_bizappscommon"."ContactMethod" ("PersonID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_contact_method_organization_id"
    ON "__mj_bizappscommon"."ContactMethod" ("OrganizationID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_contact_method_contact_type_id"
    ON "__mj_bizappscommon"."ContactMethod" ("ContactTypeID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Contact Methods
-- Item: vwContactMethods
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Contact Methods
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ContactMethod
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwContactMethods"
AS
SELECT
    c.*,
    mjBizAppsCommonPerson_PersonID."DisplayName" AS "Person",
    mjBizAppsCommonOrganization_OrganizationID."Name" AS "Organization",
    mjBizAppsCommonContactType_ContactTypeID."Name" AS "ContactType"
FROM
    "__mj_bizappscommon"."ContactMethod" AS c
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_PersonID
  ON
    "c"."PersonID" = mjBizAppsCommonPerson_PersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_OrganizationID
  ON
    "c"."OrganizationID" = mjBizAppsCommonOrganization_OrganizationID."ID"
INNER JOIN
    "__mj_bizappscommon"."ContactType" AS mjBizAppsCommonContactType_ContactTypeID
  ON
    "c"."ContactTypeID" = mjBizAppsCommonContactType_ContactTypeID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwContactMethods'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwContactMethods'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwContactMethods" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwContactMethods" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwContactMethods" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwContactMethods" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Contact Methods
-- Item: spCreateContactMethod
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ContactMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateContactMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateContactMethod"(
    p_id UUID DEFAULT NULL,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_organizationid_clear boolean DEFAULT false,
    p_organizationid UUID DEFAULT NULL,
    p_contacttypeid UUID DEFAULT NULL,
    p_value varchar(500) DEFAULT NULL,
    p_label_clear boolean DEFAULT false,
    p_label varchar(100) DEFAULT NULL,
    p_isprimary BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwContactMethods" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ContactMethod"
        (
            "ID",
            "PersonID",
                "OrganizationID",
                "ContactTypeID",
                "Value",
                "Label",
                "IsPrimary"
        )
    VALUES
        (
            v_new_id,
            CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, NULL) END,
                CASE WHEN p_organizationid_clear = true THEN NULL ELSE COALESCE(p_organizationid, NULL) END,
                p_contacttypeid,
                p_value,
                CASE WHEN p_label_clear = true THEN NULL ELSE COALESCE(p_label, NULL) END,
                COALESCE(p_isprimary, FALSE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwContactMethods"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateContactMethod" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateContactMethod" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Contact Methods
-- Item: spUpdateContactMethod
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ContactMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateContactMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateContactMethod"(
    p_id UUID,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_organizationid_clear boolean DEFAULT false,
    p_organizationid UUID DEFAULT NULL,
    p_contacttypeid UUID DEFAULT NULL,
    p_value varchar(500) DEFAULT NULL,
    p_label_clear boolean DEFAULT false,
    p_label varchar(100) DEFAULT NULL,
    p_isprimary BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwContactMethods" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ContactMethod"
    SET
        "PersonID" = CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, "PersonID") END,
        "OrganizationID" = CASE WHEN p_organizationid_clear = true THEN NULL ELSE COALESCE(p_organizationid, "OrganizationID") END,
        "ContactTypeID" = COALESCE(p_contacttypeid, "ContactTypeID"),
        "Value" = COALESCE(p_value, "Value"),
        "Label" = CASE WHEN p_label_clear = true THEN NULL ELSE COALESCE(p_label, "Label") END,
        "IsPrimary" = COALESCE(p_isprimary, "IsPrimary")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwContactMethods"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateContactMethod" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateContactMethod" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ContactMethod table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_contact_method"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_contact_method" ON "__mj_bizappscommon"."ContactMethod";

CREATE TRIGGER "trg_update_contact_method"
BEFORE UPDATE ON "__mj_bizappscommon"."ContactMethod"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_contact_method"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Contact Methods
-- Item: spDeleteContactMethod
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ContactMethod
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteContactMethod'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteContactMethod"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ContactMethod"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteContactMethod" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_organization_type_id"
    ON "__mj_bizappscommon"."Organization" ("OrganizationTypeID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_organization_parent_id"
    ON "__mj_bizappscommon"."Organization" ("ParentID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: vwOrganizationsGenerated
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Organizations
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Organization
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwOrganizationsGenerated"
AS
SELECT
    o.*,
    mjBizAppsCommonOrganizationType_OrganizationTypeID."Name" AS "OrganizationType",
    mjBizAppsCommonOrganization_ParentID."Name" AS "Parent"
FROM
    "__mj_bizappscommon"."Organization" AS o
LEFT OUTER JOIN
    "__mj_bizappscommon"."OrganizationType" AS mjBizAppsCommonOrganizationType_OrganizationTypeID
  ON
    "o"."OrganizationTypeID" = mjBizAppsCommonOrganizationType_OrganizationTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_ParentID
  ON
    "o"."ParentID" = mjBizAppsCommonOrganization_ParentID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwOrganizationsGenerated'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwOrganizationsGenerated'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwOrganizationsGenerated" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;

DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwOrganizations"') IS NOT NULL THEN
    EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_Integration";';
  END IF;
END
$if_view_exists$;


DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwOrganizations"') IS NOT NULL THEN
    EXECUTE 'SELECT "__mj"."spRebindLayeredOuterView"(''__mj_bizappscommon'', ''vwOrganizations'', ''vwOrganizationsGenerated'');';
  END IF;
END
$if_view_exists$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: Permissions for vwOrganizations
-- ============================================================
DO $if_view_exists$
BEGIN
  IF to_regclass('"__mj_bizappscommon"."vwOrganizations"') IS NOT NULL THEN
    EXECUTE 'GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwOrganizations" TO "cdp_Integration";';
  END IF;
END
$if_view_exists$;


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: spCreateOrganization
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Organization
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateOrganization'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateOrganization"(
    p_id UUID DEFAULT NULL,
    p_name varchar(255) DEFAULT NULL,
    p_legalname_clear boolean DEFAULT false,
    p_legalname varchar(255) DEFAULT NULL,
    p_organizationtypeid_clear boolean DEFAULT false,
    p_organizationtypeid UUID DEFAULT NULL,
    p_parentid_clear boolean DEFAULT false,
    p_parentid UUID DEFAULT NULL,
    p_website_clear boolean DEFAULT false,
    p_website varchar(1000) DEFAULT NULL,
    p_logourl_clear boolean DEFAULT false,
    p_logourl varchar(1000) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_email_clear boolean DEFAULT false,
    p_email varchar(255) DEFAULT NULL,
    p_phone_clear boolean DEFAULT false,
    p_phone varchar(50) DEFAULT NULL,
    p_foundeddate_clear boolean DEFAULT false,
    p_foundeddate date DEFAULT NULL,
    p_taxid_clear boolean DEFAULT false,
    p_taxid varchar(50) DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizations" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Organization"
        (
            "ID",
            "Name",
                "LegalName",
                "OrganizationTypeID",
                "ParentID",
                "Website",
                "LogoURL",
                "Description",
                "Email",
                "Phone",
                "FoundedDate",
                "TaxID",
                "Status"
        )
    VALUES
        (
            v_new_id,
            p_name,
                CASE WHEN p_legalname_clear = true THEN NULL ELSE COALESCE(p_legalname, NULL) END,
                CASE WHEN p_organizationtypeid_clear = true THEN NULL ELSE COALESCE(p_organizationtypeid, NULL) END,
                CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, NULL) END,
                CASE WHEN p_website_clear = true THEN NULL ELSE COALESCE(p_website, NULL) END,
                CASE WHEN p_logourl_clear = true THEN NULL ELSE COALESCE(p_logourl, NULL) END,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, NULL) END,
                CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, NULL) END,
                CASE WHEN p_foundeddate_clear = true THEN NULL ELSE COALESCE(p_foundeddate, NULL) END,
                CASE WHEN p_taxid_clear = true THEN NULL ELSE COALESCE(p_taxid, NULL) END,
                COALESCE(p_status, 'Active')
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizations"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganization" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateOrganization" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: spUpdateOrganization
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Organization
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateOrganization'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateOrganization"(
    p_id UUID,
    p_name varchar(255) DEFAULT NULL,
    p_legalname_clear boolean DEFAULT false,
    p_legalname varchar(255) DEFAULT NULL,
    p_organizationtypeid_clear boolean DEFAULT false,
    p_organizationtypeid UUID DEFAULT NULL,
    p_parentid_clear boolean DEFAULT false,
    p_parentid UUID DEFAULT NULL,
    p_website_clear boolean DEFAULT false,
    p_website varchar(1000) DEFAULT NULL,
    p_logourl_clear boolean DEFAULT false,
    p_logourl varchar(1000) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_email_clear boolean DEFAULT false,
    p_email varchar(255) DEFAULT NULL,
    p_phone_clear boolean DEFAULT false,
    p_phone varchar(50) DEFAULT NULL,
    p_foundeddate_clear boolean DEFAULT false,
    p_foundeddate date DEFAULT NULL,
    p_taxid_clear boolean DEFAULT false,
    p_taxid varchar(50) DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwOrganizations" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Organization"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "LegalName" = CASE WHEN p_legalname_clear = true THEN NULL ELSE COALESCE(p_legalname, "LegalName") END,
        "OrganizationTypeID" = CASE WHEN p_organizationtypeid_clear = true THEN NULL ELSE COALESCE(p_organizationtypeid, "OrganizationTypeID") END,
        "ParentID" = CASE WHEN p_parentid_clear = true THEN NULL ELSE COALESCE(p_parentid, "ParentID") END,
        "Website" = CASE WHEN p_website_clear = true THEN NULL ELSE COALESCE(p_website, "Website") END,
        "LogoURL" = CASE WHEN p_logourl_clear = true THEN NULL ELSE COALESCE(p_logourl, "LogoURL") END,
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "Email" = CASE WHEN p_email_clear = true THEN NULL ELSE COALESCE(p_email, "Email") END,
        "Phone" = CASE WHEN p_phone_clear = true THEN NULL ELSE COALESCE(p_phone, "Phone") END,
        "FoundedDate" = CASE WHEN p_foundeddate_clear = true THEN NULL ELSE COALESCE(p_foundeddate, "FoundedDate") END,
        "TaxID" = CASE WHEN p_taxid_clear = true THEN NULL ELSE COALESCE(p_taxid, "TaxID") END,
        "Status" = COALESCE(p_status, "Status")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwOrganizations"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganization" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateOrganization" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Organization table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_organization" ON "__mj_bizappscommon"."Organization";

CREATE TRIGGER "trg_update_organization"
BEFORE UPDATE ON "__mj_bizappscommon"."Organization"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_organization"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Organizations
-- Item: spDeleteOrganization
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Organization
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteOrganization'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteOrganization"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
    v_rec RECORD;
BEGIN
    -- Cascade: Set MJ_BizApps_Common: Contact Methods.OrganizationID to NULL
    FOR v_rec IN
        SELECT "ID"
        FROM "__mj_bizappscommon"."ContactMethod"
        WHERE "OrganizationID" = p_id
    LOOP
        -- Update related record to set FK to NULL
        UPDATE "__mj_bizappscommon"."ContactMethod"
        SET "OrganizationID" = NULL
        WHERE "ID" = v_rec."ID";
    END LOOP;

        -- Cascade: Set MJ_BizApps_Common: Organizations.ParentID to NULL
    FOR v_rec IN
        SELECT "ID"
        FROM "__mj_bizappscommon"."Organization"
        WHERE "ParentID" = p_id
    LOOP
        -- Update related record to set FK to NULL
        UPDATE "__mj_bizappscommon"."Organization"
        SET "ParentID" = NULL
        WHERE "ID" = v_rec."ID";
    END LOOP;

        -- Cascade: Set MJ_BizApps_Common: Relationships.FromOrganizationID to NULL
    FOR v_rec IN
        SELECT "ID"
        FROM "__mj_bizappscommon"."Relationship"
        WHERE "FromOrganizationID" = p_id
    LOOP
        -- Update related record to set FK to NULL
        UPDATE "__mj_bizappscommon"."Relationship"
        SET "FromOrganizationID" = NULL
        WHERE "ID" = v_rec."ID";
    END LOOP;

        -- Cascade: Set MJ_BizApps_Common: Relationships.ToOrganizationID to NULL
    FOR v_rec IN
        SELECT "ID"
        FROM "__mj_bizappscommon"."Relationship"
        WHERE "ToOrganizationID" = p_id
    LOOP
        -- Update related record to set FK to NULL
        UPDATE "__mj_bizappscommon"."Relationship"
        SET "ToOrganizationID" = NULL
        WHERE "ID" = v_rec."ID";
    END LOOP;

    
    DELETE FROM "__mj_bizappscommon"."Organization"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteOrganization" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_relationship_type_id"
    ON "__mj_bizappscommon"."Relationship" ("RelationshipTypeID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_from_person_id"
    ON "__mj_bizappscommon"."Relationship" ("FromPersonID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_from_organization_id"
    ON "__mj_bizappscommon"."Relationship" ("FromOrganizationID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_to_person_id"
    ON "__mj_bizappscommon"."Relationship" ("ToPersonID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_relationship_to_organization_id"
    ON "__mj_bizappscommon"."Relationship" ("ToOrganizationID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: vwRelationships
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Relationships
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  Relationship
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwRelationships"
AS
SELECT
    r.*,
    mjBizAppsCommonRelationshipType_RelationshipTypeID."Name" AS "RelationshipType",
    mjBizAppsCommonPerson_FromPersonID."DisplayName" AS "FromPerson",
    mjBizAppsCommonOrganization_FromOrganizationID."Name" AS "FromOrganization",
    mjBizAppsCommonPerson_ToPersonID."DisplayName" AS "ToPerson",
    mjBizAppsCommonOrganization_ToOrganizationID."Name" AS "ToOrganization"
FROM
    "__mj_bizappscommon"."Relationship" AS r
INNER JOIN
    "__mj_bizappscommon"."RelationshipType" AS mjBizAppsCommonRelationshipType_RelationshipTypeID
  ON
    "r"."RelationshipTypeID" = mjBizAppsCommonRelationshipType_RelationshipTypeID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_FromPersonID
  ON
    "r"."FromPersonID" = mjBizAppsCommonPerson_FromPersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_FromOrganizationID
  ON
    "r"."FromOrganizationID" = mjBizAppsCommonOrganization_FromOrganizationID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_ToPersonID
  ON
    "r"."ToPersonID" = mjBizAppsCommonPerson_ToPersonID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Organization" AS mjBizAppsCommonOrganization_ToOrganizationID
  ON
    "r"."ToOrganizationID" = mjBizAppsCommonOrganization_ToOrganizationID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwRelationships'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwRelationships'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwRelationships" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwRelationships" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spCreateRelationship
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateRelationship"(
    p_id UUID DEFAULT NULL,
    p_relationshiptypeid UUID DEFAULT NULL,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid UUID DEFAULT NULL,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid UUID DEFAULT NULL,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid UUID DEFAULT NULL,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid UUID DEFAULT NULL,
    p_title_clear boolean DEFAULT false,
    p_title varchar(255) DEFAULT NULL,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwRelationships" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."Relationship"
        (
            "ID",
            "RelationshipTypeID",
                "FromPersonID",
                "FromOrganizationID",
                "ToPersonID",
                "ToOrganizationID",
                "Title",
                "StartDate",
                "EndDate",
                "Status",
                "Notes"
        )
    VALUES
        (
            v_new_id,
            p_relationshiptypeid,
                CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, NULL) END,
                CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, NULL) END,
                CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, NULL) END,
                CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, NULL) END,
                CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, NULL) END,
                CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, NULL) END,
                CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, NULL) END,
                COALESCE(p_status, 'Active'),
                CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwRelationships"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateRelationship" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateRelationship" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spUpdateRelationship
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateRelationship"(
    p_id UUID,
    p_relationshiptypeid UUID DEFAULT NULL,
    p_frompersonid_clear boolean DEFAULT false,
    p_frompersonid UUID DEFAULT NULL,
    p_fromorganizationid_clear boolean DEFAULT false,
    p_fromorganizationid UUID DEFAULT NULL,
    p_topersonid_clear boolean DEFAULT false,
    p_topersonid UUID DEFAULT NULL,
    p_toorganizationid_clear boolean DEFAULT false,
    p_toorganizationid UUID DEFAULT NULL,
    p_title_clear boolean DEFAULT false,
    p_title varchar(255) DEFAULT NULL,
    p_startdate_clear boolean DEFAULT false,
    p_startdate date DEFAULT NULL,
    p_enddate_clear boolean DEFAULT false,
    p_enddate date DEFAULT NULL,
    p_status varchar(50) DEFAULT NULL,
    p_notes_clear boolean DEFAULT false,
    p_notes TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwRelationships" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."Relationship"
    SET
        "RelationshipTypeID" = COALESCE(p_relationshiptypeid, "RelationshipTypeID"),
        "FromPersonID" = CASE WHEN p_frompersonid_clear = true THEN NULL ELSE COALESCE(p_frompersonid, "FromPersonID") END,
        "FromOrganizationID" = CASE WHEN p_fromorganizationid_clear = true THEN NULL ELSE COALESCE(p_fromorganizationid, "FromOrganizationID") END,
        "ToPersonID" = CASE WHEN p_topersonid_clear = true THEN NULL ELSE COALESCE(p_topersonid, "ToPersonID") END,
        "ToOrganizationID" = CASE WHEN p_toorganizationid_clear = true THEN NULL ELSE COALESCE(p_toorganizationid, "ToOrganizationID") END,
        "Title" = CASE WHEN p_title_clear = true THEN NULL ELSE COALESCE(p_title, "Title") END,
        "StartDate" = CASE WHEN p_startdate_clear = true THEN NULL ELSE COALESCE(p_startdate, "StartDate") END,
        "EndDate" = CASE WHEN p_enddate_clear = true THEN NULL ELSE COALESCE(p_enddate, "EndDate") END,
        "Status" = COALESCE(p_status, "Status"),
        "Notes" = CASE WHEN p_notes_clear = true THEN NULL ELSE COALESCE(p_notes, "Notes") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwRelationships"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateRelationship" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateRelationship" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Relationship table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_relationship"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_relationship" ON "__mj_bizappscommon"."Relationship";

CREATE TRIGGER "trg_update_relationship"
BEFORE UPDATE ON "__mj_bizappscommon"."Relationship"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_relationship"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Relationships
-- Item: spDeleteRelationship
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR Relationship
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteRelationship'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteRelationship"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."Relationship"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteRelationship" TO "cdp_Integration";

-- =============================================================================
-- Native PostgreSQL Hierarchy Metadata Functions (CodeGen TVF equivalents)
-- =============================================================================

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."fnOrganizationParentID_GetHierarchyMeta"(
    p_RecordID UUID,
    p_ParentID UUID
)
RETURNS TABLE (
    "RootID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
)
LANGUAGE sql
STABLE
AS $function$
    WITH RECURSIVE anc AS (
        SELECT o."ID", o."ParentID", o."Name"::TEXT AS "Path", 0 AS "Depth", ARRAY[o."ID"] AS "Visited"
        FROM ${flyway:defaultSchema}."Organization" AS o
        WHERE o."ID" = p_RecordID
        UNION ALL
        SELECT p."ID", p."ParentID", p."Name"::TEXT || ' / ' || a."Path", a."Depth" + 1, a."Visited" || p."ID"
        FROM ${flyway:defaultSchema}."Organization" AS p
        JOIN anc AS a ON a."ParentID" = p."ID"
        WHERE NOT (p."ID" = ANY(a."Visited"))
          AND a."Depth" < 50
    ),
    top_row AS (
        SELECT "ID" AS "RootID", "Depth", "Path"
        FROM anc
        ORDER BY "Depth" DESC
        LIMIT 1
    ),
    children AS (
        SELECT COUNT(*)::INTEGER AS "ChildCount"
        FROM ${flyway:defaultSchema}."Organization" AS c
        WHERE c."ParentID" = p_RecordID
    )
    SELECT
        t."RootID",
        t."Depth",
        t."Path",
        (ch."ChildCount" = 0) AS "IsLeaf",
        ch."ChildCount"
    FROM top_row AS t
    CROSS JOIN children AS ch;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."fnOrganizationParentID_GetHierarchyMeta"(UUID, UUID) TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."fnActivityParentActivityID_GetHierarchyMeta"(
    p_RecordID UUID,
    p_ParentID UUID
)
RETURNS TABLE (
    "RootID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
)
LANGUAGE sql
STABLE
AS $function$
    WITH RECURSIVE anc AS (
        SELECT a."ID", a."ParentActivityID", a."Title"::TEXT AS "Path", 0 AS "Depth", ARRAY[a."ID"] AS "Visited"
        FROM ${flyway:defaultSchema}."Activity" AS a
        WHERE a."ID" = p_RecordID
        UNION ALL
        SELECT p."ID", p."ParentActivityID", p."Title"::TEXT || ' / ' || c."Path", c."Depth" + 1, c."Visited" || p."ID"
        FROM ${flyway:defaultSchema}."Activity" AS p
        JOIN anc AS c ON c."ParentActivityID" = p."ID"
        WHERE NOT (p."ID" = ANY(c."Visited"))
          AND c."Depth" < 50
    ),
    top_row AS (
        SELECT "ID" AS "RootID", "Depth", "Path"
        FROM anc
        ORDER BY "Depth" DESC
        LIMIT 1
    ),
    children AS (
        SELECT COUNT(*)::INTEGER AS "ChildCount"
        FROM ${flyway:defaultSchema}."Activity" AS ch
        WHERE ch."ParentActivityID" = p_RecordID
    )
    SELECT
        t."RootID",
        t."Depth",
        t."Path",
        (ch."ChildCount" = 0) AS "IsLeaf",
        ch."ChildCount"
    FROM top_row AS t
    CROSS JOIN children AS ch;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."fnActivityParentActivityID_GetHierarchyMeta"(UUID, UUID) TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."fnActivityTypeParentID_GetHierarchyMeta"(
    p_RecordID UUID,
    p_ParentID UUID
)
RETURNS TABLE (
    "RootID" UUID,
    "Depth" INTEGER,
    "Path" TEXT,
    "IsLeaf" BOOLEAN,
    "ChildCount" INTEGER
)
LANGUAGE sql
STABLE
AS $function$
    WITH RECURSIVE anc AS (
        SELECT a."ID", a."ParentID", a."Name"::TEXT AS "Path", 0 AS "Depth", ARRAY[a."ID"] AS "Visited"
        FROM ${flyway:defaultSchema}."ActivityType" AS a
        WHERE a."ID" = p_RecordID
        UNION ALL
        SELECT p."ID", p."ParentID", p."Name"::TEXT || ' / ' || c."Path", c."Depth" + 1, c."Visited" || p."ID"
        FROM ${flyway:defaultSchema}."ActivityType" AS p
        JOIN anc AS c ON c."ParentID" = p."ID"
        WHERE NOT (p."ID" = ANY(c."Visited"))
          AND c."Depth" < 50
    ),
    top_row AS (
        SELECT "ID" AS "RootID", "Depth", "Path"
        FROM anc
        ORDER BY "Depth" DESC
        LIMIT 1
    ),
    children AS (
        SELECT COUNT(*)::INTEGER AS "ChildCount"
        FROM ${flyway:defaultSchema}."ActivityType" AS ch
        WHERE ch."ParentID" = p_RecordID
    )
    SELECT
        t."RootID",
        t."Depth",
        t."Path",
        (ch."ChildCount" = 0) AS "IsLeaf",
        ch."ChildCount"
    FROM top_row AS t
    CROSS JOIN children AS ch;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."fnActivityTypeParentID_GetHierarchyMeta"(UUID, UUID) TO "cdp_UI", "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608251531__v5.36.x__Activity_CodeGen_Objects.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`, with hand-finished CRUD functions for ActivityFile
-- and ActivityLink appended at the bottom. Applies standalone via `mj migrate`.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'c22591bb-b33a-439c-9567-5494a7b71d8a') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c22591bb-b33a-439c-9567-5494a7b71d8a', 'MJ_BizApps_Common: Activity Sync Connections', 'Activity Sync Connections', 'A mailbox, calendar, or other provider connection that writes Activities. CredentialsRef is an MJ Credentials engine key — never a secret at rest.', NULL, 'ActivitySyncConnection', 'vwActivitySyncConnections', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'c22591bb-b33a-439c-9567-5494a7b71d8a') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'c22591bb-b33a-439c-9567-5494a7b71d8a', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c22591bb-b33a-439c-9567-5494a7b71d8a' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c22591bb-b33a-439c-9567-5494a7b71d8a', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c22591bb-b33a-439c-9567-5494a7b71d8a' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c22591bb-b33a-439c-9567-5494a7b71d8a', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c22591bb-b33a-439c-9567-5494a7b71d8a' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c22591bb-b33a-439c-9567-5494a7b71d8a', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '72e55425-8822-4e70-a075-116219ca5a5d') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('72e55425-8822-4e70-a075-116219ca5a5d', 'MJ_BizApps_Common: Activities', 'Activities', 'One interaction that happened between people, about records. Timeline card — not a blob store, not a task, not field-level audit. Duration is derived from StartedAt/EndedAt.', NULL, 'Activity', 'vwActivities', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '72e55425-8822-4e70-a075-116219ca5a5d', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('72e55425-8822-4e70-a075-116219ca5a5d', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('72e55425-8822-4e70-a075-116219ca5a5d', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('72e55425-8822-4e70-a075-116219ca5a5d', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '9c48df77-e4a1-4adb-aabf-916f5798b894') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9c48df77-e4a1-4adb-aabf-916f5798b894', 'MJ_BizApps_Common: Activity Links', 'Activity Links', 'Attaches an Activity to a resolved MJ record (EntityID + RecordID) or an unresolved identity (email/phone/external user) the matcher has not stamped yet. Role says whether the link is Regarding, a participant, or an email/meeting mailbox role.', NULL, 'ActivityLink', 'vwActivityLinks', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '9c48df77-e4a1-4adb-aabf-916f5798b894') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '9c48df77-e4a1-4adb-aabf-916f5798b894', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '9c48df77-e4a1-4adb-aabf-916f5798b894' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9c48df77-e4a1-4adb-aabf-916f5798b894', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '9c48df77-e4a1-4adb-aabf-916f5798b894' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9c48df77-e4a1-4adb-aabf-916f5798b894', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '9c48df77-e4a1-4adb-aabf-916f5798b894' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9c48df77-e4a1-4adb-aabf-916f5798b894', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '232c27e0-0aac-450b-b902-251ef20a2802') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('232c27e0-0aac-450b-b902-251ef20a2802', 'MJ_BizApps_Common: Activity Files', 'Activity Files', 'Join from an Activity to an MJ File. Kind Body is the full MIME/HTML (at most one per activity); Attachment and Ics are extras. Deleting the activity drops the join, not the File.', NULL, 'ActivityFile', 'vwActivityFiles', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '232c27e0-0aac-450b-b902-251ef20a2802') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '232c27e0-0aac-450b-b902-251ef20a2802', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '232c27e0-0aac-450b-b902-251ef20a2802' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('232c27e0-0aac-450b-b902-251ef20a2802', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '232c27e0-0aac-450b-b902-251ef20a2802' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('232c27e0-0aac-450b-b902-251ef20a2802', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '232c27e0-0aac-450b-b902-251ef20a2802' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('232c27e0-0aac-450b-b902-251ef20a2802', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '21b78371-132c-4507-aed8-d44e366468f2') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21b78371-132c-4507-aed8-d44e366468f2', 'MJ_BizApps_Common: Activity Sync Rules', 'Activity Sync Rules', 'Include/exclude rule for an ActivitySyncConnection: type, direction, date window, attachments, plus a JSON Filter (folders, domains, participant-must-match-ContactMethod).', NULL, 'ActivitySyncRule', 'vwActivitySyncRules', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '21b78371-132c-4507-aed8-d44e366468f2') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '21b78371-132c-4507-aed8-d44e366468f2', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '21b78371-132c-4507-aed8-d44e366468f2' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21b78371-132c-4507-aed8-d44e366468f2', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '21b78371-132c-4507-aed8-d44e366468f2' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21b78371-132c-4507-aed8-d44e366468f2', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '21b78371-132c-4507-aed8-d44e366468f2' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21b78371-132c-4507-aed8-d44e366468f2', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '8b748643-85ff-4b07-b3b6-b12ec7a399e6') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b748643-85ff-4b07-b3b6-b12ec7a399e6', 'MJ_BizApps_Common: Activity Types', 'Activity Types', 'Lookup of interaction channels (Email, Call, Meeting, Note, SMS, Chat). Hierarchy is picker-only; direction lives on Activity. Code is the stable key — sync and code target Code, never Name.', NULL, 'ActivityType', 'vwActivityTypes', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '8b748643-85ff-4b07-b3b6-b12ec7a399e6') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '8b748643-85ff-4b07-b3b6-b12ec7a399e6', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '8b748643-85ff-4b07-b3b6-b12ec7a399e6' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b748643-85ff-4b07-b3b6-b12ec7a399e6', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '8b748643-85ff-4b07-b3b6-b12ec7a399e6' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b748643-85ff-4b07-b3b6-b12ec7a399e6', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '8b748643-85ff-4b07-b3b6-b12ec7a399e6' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b748643-85ff-4b07-b3b6-b12ec7a399e6', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

ALTER TABLE __mj_bizappscommon."Activity"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW() /* SQL text to update existing entities from schema */ /* SQL text to add special date field __mj_CreatedAt to entity __mj_BizAppsCommon.Activity */;

ALTER TABLE __mj_bizappscommon."Activity"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityFile"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityFile"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivitySyncConnection"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivitySyncConnection"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityLink"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityLink"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityType"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivityType"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivitySyncRule"
ADD COLUMN "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

ALTER TABLE __mj_bizappscommon."ActivitySyncRule"
ADD COLUMN "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW();

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '79a0584e-e51e-44ed-86c0-e10087be3d70' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ActivityTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('79a0584e-e51e-44ed-86c0-e10087be3d70', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 2, 'ActivityTypeID', 'Activity Type ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a874bb02-9463-4c6c-a9e1-6f8e43e8190d' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a874bb02-9463-4c6c-a9e1-6f8e43e8190d', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 6, 'Description', 'Description', 'Notes or a short excerpt. Not the full email body — that lives on an ActivityFile of Kind Body.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '55b36a7f-5704-4f3e-8271-ff127ff080e0' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Direction')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('55b36a7f-5704-4f3e-8271-ff127ff080e0', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 7, 'Direction', 'Direction', 'Inbound, Outbound, or Internal. Channel lives on ActivityType; direction lives here so inbound email is a filter, not a type explosion.', 'nvarchar', 40, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a26e5b16-23bf-4081-990f-b72c6cf59db9' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ParentActivityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a26e5b16-23bf-4081-990f-b72c6cf59db9', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 15, 'ParentActivityID', 'Parent Activity ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '72E55425-8822-4E70-A075-116219CA5A5D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5d5aa28b-8cbc-4a15-a10b-f4b7e9dfef86' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ActivitySyncConnectionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5d5aa28b-8cbc-4a15-a10b-f4b7e9dfef86', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 19, 'ActivitySyncConnectionID', 'Activity Sync Connection ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1b2f4190-4aab-4477-a858-ef64945f9c24' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'Details')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1b2f4190-4aab-4477-a858-ef64945f9c24', '72E55425-8822-4E70-A075-116219CA5A5D' /* Entity: MJ_BizApps_Common: Activities */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 20, 'Details', 'Details', 'JSON extras that are not query predicates: MessageID, InReplyTo, MeetingURL, Mailbox, Folder, CalendarEventID. See ActivityDetails.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3d63cd58-38b5-4feb-a9aa-3cdcf2cbf175' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3d63cd58-38b5-4feb-a9aa-3cdcf2cbf175', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7937a593-4d16-4e5b-aa61-ddf7ec7d6093' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'ActivityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7937a593-4d16-4e5b-aa61-ddf7ec7d6093', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 2, 'ActivityID', 'Activity ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '72E55425-8822-4E70-A075-116219CA5A5D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '509a0c21-fcb7-4d1f-bcb1-dbef43be23f3' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'FileID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('509a0c21-fcb7-4d1f-bcb1-dbef43be23f3', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 3, 'FileID', 'File ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '29248F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '201f0a1c-b553-4c4f-af83-a3bfb4979143' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'Kind')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('201f0a1c-b553-4c4f-af83-a3bfb4979143', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 4, 'Kind', 'Kind', 'Body (full MIME/HTML, at most one per activity), Attachment, or Ics.', 'nvarchar', 40, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '132dfcbd-ce91-4a32-a566-abb115af2ace' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('132dfcbd-ce91-4a32-a566-abb115af2ace', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 5, 'Sequence', 'Sequence', 'Display order of attachments.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3c7439f8-688c-42a2-8423-9ebe50be7719' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3c7439f8-688c-42a2-8423-9ebe50be7719', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 6, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '520d61ca-c60d-43cf-bd82-400e8839eb8a' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('520d61ca-c60d-43cf-bd82-400e8839eb8a', '232C27E0-0AAC-450B-B902-251EF20A2802' /* Entity: MJ_BizApps_Common: Activity Files */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 7, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7652bff2-ede4-4e6d-9789-c3df01d6d909' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7652bff2-ede4-4e6d-9789-c3df01d6d909', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd06c399c-6939-4bc0-950c-93e4899405ac' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d06c399c-6939-4bc0-950c-93e4899405ac', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 2, 'Name', 'Name', 'Display name of the connection (e.g. Amith / Microsoft 365).', 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f73d370a-4708-4e90-af7f-6194848df918' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Provider')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f73d370a-4708-4e90-af7f-6194848df918', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 3, 'Provider', 'Provider', 'Microsoft365, Gmail, Zoom, or Generic. Widen the CHECK when a new first-class provider lands.', 'nvarchar', 80, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c66a81aa-25ff-461b-8c8d-f8e99382f5a0' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Status')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c66a81aa-25ff-461b-8c8d-f8e99382f5a0', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 4, 'Status', 'Status', 'Active, Paused, Error, or Disabled.', 'nvarchar', 40, 0, 0, FALSE, 'Active', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1f569493-170c-42fb-bd80-821beb6c75ed' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Direction')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1f569493-170c-42fb-bd80-821beb6c75ed', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 5, 'Direction', 'Direction', 'Inbound (pull into CRM), Outbound, or Bidirectional.', 'nvarchar', 40, 0, 0, FALSE, 'Inbound', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c875e212-006c-44f9-9a31-d19f78d5146b' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'OwnerUserID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c875e212-006c-44f9-9a31-d19f78d5146b', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 6, 'OwnerUserID', 'Owner User ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'E1238F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f3bbb1a4-f50d-40ef-9faa-f0fd13e6fc97' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'CredentialsRef')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f3bbb1a4-f50d-40ef-9faa-f0fd13e6fc97', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 7, 'CredentialsRef', 'Credentials Ref', 'MJ Credentials engine key. NEVER a secret value at rest.', 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '57d01c0f-01da-4b55-a748-ca4b445062e1' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Mailbox')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('57d01c0f-01da-4b55-a748-ca4b445062e1', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 8, 'Mailbox', 'Mailbox', 'Mailbox address this connection reads (jane@acme.com).', 'nvarchar', 640, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd799893a-f650-4f86-a1ea-3b8bba7cabfc' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LastSyncAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d799893a-f650-4f86-a1ea-3b8bba7cabfc', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 9, 'LastSyncAt', 'Last Sync At', 'When the engine last completed a sync for this connection.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6f07727c-d449-4b90-b81c-ae0d8e3944a9' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'LastError')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6f07727c-d449-4b90-b81c-ae0d8e3944a9', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 10, 'LastError', 'Last Error', 'Most recent sync error, if Status is Error.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3213a7a7-6404-4f89-9752-55874e53d6fd' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'Settings')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3213a7a7-6404-4f89-9752-55874e53d6fd', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 11, 'Settings', 'Settings', 'JSON provider extras (TenantID, MailboxFolder, CalendarID, IncludeCalendar, IncludeMail). See ActivitySyncConnectionSettings.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7d785fbb-268a-4ac6-811d-a6c2f70cd300' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7d785fbb-268a-4ac6-811d-a6c2f70cd300', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 12, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1d637687-5d39-403f-90b5-e063cdfed790' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1d637687-5d39-403f-90b5-e063cdfed790', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 13, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e257ea9a-b9c9-4294-a189-0b84575fbd9e' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e257ea9a-b9c9-4294-a189-0b84575fbd9e', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2263ec18-32ff-4e2c-a277-78fbeca31ea0' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'ActivityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2263ec18-32ff-4e2c-a277-78fbeca31ea0', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 2, 'ActivityID', 'Activity ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '72E55425-8822-4E70-A075-116219CA5A5D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ff3b032b-00df-4b00-98c2-e83c4e634df5' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'Role')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ff3b032b-00df-4b00-98c2-e83c4e634df5', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 3, 'Role', 'Role', 'Why this record is on the activity: Regarding (what it is about), Participant, From/To/Cc/Bcc, Organizer/Attendee, or LoggedFor (the mailbox it was filed under).', 'nvarchar', 60, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '771d21dd-7aab-42e3-bc00-f147b7767d99' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'EntityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('771d21dd-7aab-42e3-bc00-f147b7767d99', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 4, 'EntityID', 'Entity ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'E0238F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5a697780-0a1a-4335-840e-90f6e8b1f432' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'RecordID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5a697780-0a1a-4335-840e-90f6e8b1f432', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 5, 'RecordID', 'Record ID', 'Primary key of the resolved record. NVARCHAR so composite keys work. Required with EntityID; must be null when the link is an unresolved identity.', 'nvarchar', 900, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4c13d5f6-4517-474b-b7eb-4455553b741d' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'IdentityKind')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4c13d5f6-4517-474b-b7eb-4455553b741d', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 6, 'IdentityKind', 'Identity Kind', 'Email, Phone, or ExternalUser. Set with IdentityValue when the participant has not been matched to a Person/Org yet.', 'nvarchar', 40, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd578e3d7-d0a9-49fd-a85e-b15c56bb9c2b' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'IdentityValue')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d578e3d7-d0a9-49fd-a85e-b15c56bb9c2b', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 7, 'IdentityValue', 'Identity Value', 'The unmatched address, phone, or provider user id. A later matcher stamps EntityID/RecordID from ContactMethod.Value and clears these.', 'nvarchar', 640, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '23a67789-b252-492c-bbba-796d9ba49c3b' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('23a67789-b252-492c-bbba-796d9ba49c3b', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 8, 'Sequence', 'Sequence', 'Display order within a role (To, then Cc, …).', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd59a3d4c-7fb5-47ca-9ae9-4f123a73801d' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d59a3d4c-7fb5-47ca-9ae9-4f123a73801d', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 9, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fc8e7cc0-d6ac-4655-9e3c-8156e62030ab' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fc8e7cc0-d6ac-4655-9e3c-8156e62030ab', '9C48DF77-E4A1-4ADB-AABF-916F5798B894' /* Entity: MJ_BizApps_Common: Activity Links */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 10, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '949600de-a026-42b7-af7c-606e9264a457' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('949600de-a026-42b7-af7c-606e9264a457', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ad452f63-2c28-483e-8116-179f12fcb127' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Code')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad452f63-2c28-483e-8116-179f12fcb127', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 2, 'Code', 'Code', 'Stable key targeted by sync and code (Email, Call, Meeting, Note, SMS, Chat). Unique. Names can be renamed; codes cannot.', 'nvarchar', 100, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '94794eca-d49c-49be-9b15-6964f56d102c' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('94794eca-d49c-49be-9b15-6964f56d102c', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 3, 'Name', 'Name', 'Display name for the picker and timeline.', 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e6b2e3b6-533b-432b-8c98-cab9e5a790bd' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e6b2e3b6-533b-432b-8c98-cab9e5a790bd', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 4, 'Description', 'Description', 'Optional longer description of the type.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e5c6bfb4-2982-484e-a283-afc12fdf6d70' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'ParentID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e5c6bfb4-2982-484e-a283-afc12fdf6d70', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 5, 'ParentID', 'Parent ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '17a88f9a-bbcf-43a9-a9e9-82364fe94028' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'IconClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('17a88f9a-bbcf-43a9-a9e9-82364fe94028', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 6, 'IconClass', 'Icon Class', 'Font Awesome class for timeline chrome (e.g. fa-solid fa-envelope).', 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '97e4ee8b-d54f-4519-9b6b-9991c23647ad' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Color')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('97e4ee8b-d54f-4519-9b6b-9991c23647ad', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 7, 'Color', 'Color', 'Optional categorical color for timeline chrome. Not a design-token — this is stored per type.', 'nvarchar', 60, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7928b9af-6a80-4f64-a963-79d0d3d7a747' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7928b9af-6a80-4f64-a963-79d0d3d7a747', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 8, 'Sequence', 'Sequence', 'Picker sort order. Lower first.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '55edfbc9-1d32-40fd-82ae-c72356afb173' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'IsSystem')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('55edfbc9-1d32-40fd-82ae-c72356afb173', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 9, 'IsSystem', 'Is System', '1 = seeded system type the sync engine may assume (Email, Call, Meeting, Note, SMS, Chat). Clients add children with IsSystem = 0.', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1a981989-0cf0-4d90-87e2-bc6c31424527' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1a981989-0cf0-4d90-87e2-bc6c31424527', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 10, 'IsActive', 'Is Active', '0 hides the type from the picker without deleting historical activities.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'cd1a740b-5f6e-46a6-ad18-6dbec020298b' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cd1a740b-5f6e-46a6-ad18-6dbec020298b', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 11, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '681106f6-2b5d-416a-8d20-6f8b49e42705' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('681106f6-2b5d-416a-8d20-6f8b49e42705', '8B748643-85FF-4B07-B3B6-B12EC7A399E6' /* Entity: MJ_BizApps_Common: Activity Types */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 12, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e1b36b74-715b-4e9d-9258-614ff7101ffe' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e1b36b74-715b-4e9d-9258-614ff7101ffe', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '59023ecb-98ad-4950-b328-c1384aa89e32' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivitySyncConnectionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('59023ecb-98ad-4950-b328-c1384aa89e32', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 2, 'ActivitySyncConnectionID', 'Activity Sync Connection ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f1702a65-5058-4203-81fd-7bca32fa800d' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f1702a65-5058-4203-81fd-7bca32fa800d', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 3, 'Name', 'Name', 'Display name of the rule.', 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e13550d7-7d7e-41d0-a80d-3a19801854b2' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'IsEnabled')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e13550d7-7d7e-41d0-a80d-3a19801854b2', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 4, 'IsEnabled', 'Is Enabled', '0 skips the rule without deleting it.', 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'af9411c8-092e-4ce2-9154-5233819ca56d' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('af9411c8-092e-4ce2-9154-5233819ca56d', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 5, 'Sequence', 'Sequence', 'Evaluation order within the connection. Lower first.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd4794101-7846-413e-8858-6eb0c756206f' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'Action')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d4794101-7846-413e-8858-6eb0c756206f', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 6, 'Action', 'Action', 'Include or Exclude matching items. With no rules, the engine syncs everything the connection can see.', 'nvarchar', 40, 0, 0, FALSE, 'Include', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '551e82a3-0c8c-42a1-82fe-c0194883e318' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivityTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('551e82a3-0c8c-42a1-82fe-c0194883e318', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 7, 'ActivityTypeID', 'Activity Type ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '8B748643-85FF-4B07-B3B6-B12EC7A399E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '082df2ca-e47e-4ff3-969a-a6b8d090a39a' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'Direction')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('082df2ca-e47e-4ff3-969a-a6b8d090a39a', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 8, 'Direction', 'Direction', 'Optional direction filter (Inbound / Outbound / Internal). Null = any.', 'nvarchar', 40, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4a9bd72c-c439-457d-8f76-b655f8c7cbf6' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'DateFrom')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4a9bd72c-c439-457d-8f76-b655f8c7cbf6', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 9, 'DateFrom', 'Date From', 'Inclusive lower bound of the sync window. Null = no lower bound.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '09a7cd6f-f752-4b2a-a91f-09fc926e4cc3' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'DateTo')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('09a7cd6f-f752-4b2a-a91f-09fc926e4cc3', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 10, 'DateTo', 'Date To', 'Inclusive upper bound of the sync window. Null = no upper bound.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1b5e756e-b7b5-43c8-bcc9-d4219331d68a' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'IncludeAttachments')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1b5e756e-b7b5-43c8-bcc9-d4219331d68a', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 11, 'IncludeAttachments', 'Include Attachments', '1 = also pull attachments into ActivityFile rows.', 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'af4d4277-fa14-4ab6-84bd-a232458c9783' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'Filter')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('af4d4277-fa14-4ab6-84bd-a232458c9783', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 12, 'Filter', 'Filter', 'JSON match extras: Folders, ExcludeFolders, Domains, ExcludeDomains, ParticipantMustMatchContactMethod, SubjectContains, SubjectExcludes. See ActivitySyncRuleFilter.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '552e9653-cd6d-4ae2-9ece-97d1f826a059' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('552e9653-cd6d-4ae2-9ece-97d1f826a059', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 13, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a29d4b01-5a2b-466b-84bd-bff484743805' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a29d4b01-5a2b-466b-84bd-bff484743805', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, (SELECT COALESCE(MAX("Sequence"), 0) FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 14, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;


-- ============================================================
-- Recreate Base Views and CRUD Functions for ActivityFile and ActivityLink
-- ============================================================
CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivityFiles" AS
SELECT
    a.*,
    "MJFile_FileID"."Name" AS "File"
FROM
    "__mj_bizappscommon"."ActivityFile" AS a
INNER JOIN
    ${mjSchema}."File" AS "MJFile_FileID"
  ON
    a."FileID" = "MJFile_FileID"."ID";
GRANT SELECT ON "__mj_bizappscommon"."vwActivityFiles" TO "cdp_UI", "cdp_Developer", "cdp_Integration";

CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivityLinks" AS
SELECT
    a.*,
    "MJEntity_EntityID"."Name" AS "Entity"
FROM
    "__mj_bizappscommon"."ActivityLink" AS a
LEFT OUTER JOIN
    ${mjSchema}."Entity" AS "MJEntity_EntityID"
  ON
    a."EntityID" = "MJEntity_EntityID"."ID";
GRANT SELECT ON "__mj_bizappscommon"."vwActivityLinks" TO "cdp_UI", "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spCreateActivityFile'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivityFile"(
    p_id uuid DEFAULT NULL,
    p_activityid uuid DEFAULT NULL,
    p_fileid uuid DEFAULT NULL,
    p_kind character varying(20) DEFAULT NULL,
    p_sequence integer DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityFiles" AS $$
DECLARE
    v_new_id UUID := COALESCE(p_id, gen_random_uuid());
BEGIN
    INSERT INTO "__mj_bizappscommon"."ActivityFile" (
        "ID", "ActivityID", "FileID", "Kind", "Sequence"
    ) VALUES (
        v_new_id,
        p_activityid,
        p_fileid,
        p_kind,
        COALESCE(p_sequence, 0)
    );

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityFiles"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivityFile" TO "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spUpdateActivityFile'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivityFile"(
    p_id uuid,
    p_activityid uuid DEFAULT NULL,
    p_fileid uuid DEFAULT NULL,
    p_kind character varying(20) DEFAULT NULL,
    p_sequence integer DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityFiles" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivityFile"
    SET
        "ActivityID" = COALESCE(p_activityid, "ActivityID"),
        "FileID" = COALESCE(p_fileid, "FileID"),
        "Kind" = COALESCE(p_kind, "Kind"),
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "__mj_UpdatedAt" = NOW()
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityFiles"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivityFile" TO "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spDeleteActivityFile'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivityFile"(
    p_id uuid
) RETURNS TABLE("ID" uuid) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN
    DELETE FROM "__mj_bizappscommon"."ActivityFile"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;
    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::uuid AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivityFile" TO "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spCreateActivityLink'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivityLink"(
    p_id uuid DEFAULT NULL,
    p_activityid uuid DEFAULT NULL,
    p_role character varying(30) DEFAULT NULL,
    p_entityid_clear BOOLEAN DEFAULT FALSE,
    p_entityid uuid DEFAULT NULL,
    p_recordid_clear BOOLEAN DEFAULT FALSE,
    p_recordid character varying(450) DEFAULT NULL,
    p_identitykind_clear BOOLEAN DEFAULT FALSE,
    p_identitykind character varying(20) DEFAULT NULL,
    p_identityvalue_clear BOOLEAN DEFAULT FALSE,
    p_identityvalue character varying(320) DEFAULT NULL,
    p_sequence integer DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityLinks" AS $$
DECLARE
    v_new_id UUID := COALESCE(p_id, gen_random_uuid());
BEGIN
    INSERT INTO "__mj_bizappscommon"."ActivityLink" (
        "ID", "ActivityID", "Role", "EntityID", "RecordID", "IdentityKind", "IdentityValue", "Sequence"
    ) VALUES (
        v_new_id,
        p_activityid,
        p_role,
        CASE WHEN p_entityid_clear THEN NULL ELSE p_entityid END,
        CASE WHEN p_recordid_clear THEN NULL ELSE p_recordid END,
        CASE WHEN p_identitykind_clear THEN NULL ELSE p_identitykind END,
        CASE WHEN p_identityvalue_clear THEN NULL ELSE p_identityvalue END,
        COALESCE(p_sequence, 0)
    );

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityLinks"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivityLink" TO "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spUpdateActivityLink'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivityLink"(
    p_id uuid,
    p_activityid uuid DEFAULT NULL,
    p_role character varying(30) DEFAULT NULL,
    p_entityid_clear BOOLEAN DEFAULT FALSE,
    p_entityid uuid DEFAULT NULL,
    p_recordid_clear BOOLEAN DEFAULT FALSE,
    p_recordid character varying(450) DEFAULT NULL,
    p_identitykind_clear BOOLEAN DEFAULT FALSE,
    p_identitykind character varying(20) DEFAULT NULL,
    p_identityvalue_clear BOOLEAN DEFAULT FALSE,
    p_identityvalue character varying(320) DEFAULT NULL,
    p_sequence integer DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivityLinks" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivityLink"
    SET
        "ActivityID" = COALESCE(p_activityid, "ActivityID"),
        "Role" = COALESCE(p_role, "Role"),
        "EntityID" = CASE WHEN p_entityid_clear THEN NULL ELSE COALESCE(p_entityid, "EntityID") END,
        "RecordID" = CASE WHEN p_recordid_clear THEN NULL ELSE COALESCE(p_recordid, "RecordID") END,
        "IdentityKind" = CASE WHEN p_identitykind_clear THEN NULL ELSE COALESCE(p_identitykind, "IdentityKind") END,
        "IdentityValue" = CASE WHEN p_identityvalue_clear THEN NULL ELSE COALESCE(p_identityvalue, "IdentityValue") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "__mj_UpdatedAt" = NOW()
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivityLinks"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivityLink" TO "cdp_Developer", "cdp_Integration";

DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p
             JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE p.proname = 'spDeleteActivityLink'
               AND n.nspname = '__mj_bizappscommon'
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivityLink"(
    p_id uuid
) RETURNS TABLE("ID" uuid) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN
    DELETE FROM "__mj_bizappscommon"."ActivityLink"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;
    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::uuid AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivityLink" TO "cdp_Developer", "cdp_Integration";


-- @mj-pg-provenance: split-bake v1 source=V202612071335__v5.71.x__Enable_SoftDelete_And_RecordMerge_People_Organizations.sql source-sha256=7e2c5ebf3f6995737559e438585dd9168a78a77da5a4b5b4d297cc75cc41baf9 mode=hand-authored
-- =============================================================================
-- PostgreSQL counterpart of V202612071335__v5.71.x__Enable_SoftDelete_And_RecordMerge_People_Organizations.sql
-- =============================================================================

CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

ALTER TABLE __mj_bizappscommon."Person"
    ADD COLUMN IF NOT EXISTS "__mj_DeletedAt" TIMESTAMPTZ NULL;

ALTER TABLE __mj_bizappscommon."Organization"
    ADD COLUMN IF NOT EXISTS "__mj_DeletedAt" TIMESTAMPTZ NULL;

DROP INDEX IF EXISTS __mj_bizappscommon."UQ_Person_LinkedUserID";
CREATE UNIQUE INDEX "UQ_Person_LinkedUserID"
    ON __mj_bizappscommon."Person" ("LinkedUserID")
    WHERE "LinkedUserID" IS NOT NULL AND "__mj_DeletedAt" IS NULL;

DROP INDEX IF EXISTS __mj_bizappscommon."UQ_Organization_LinkedCompanyID";
CREATE UNIQUE INDEX "UQ_Organization_LinkedCompanyID"
    ON __mj_bizappscommon."Organization" ("LinkedCompanyID")
    WHERE "LinkedCompanyID" IS NOT NULL AND "__mj_DeletedAt" IS NULL;

UPDATE __mj."Entity"
SET "DeleteType" = 'Soft',
    "AllowDeleteAPI" = TRUE,
    "AllowRecordMerge" = TRUE,
    "AllowDirectSQLDelete" = FALSE,
    "__mj_UpdatedAt" = NOW() AT TIME ZONE 'UTC'
WHERE "Name" IN (
    'MJ_BizApps_Common: People',
    'MJ_BizApps_Common: Organizations'
);

INSERT INTO __mj."EntityField"
(
    "ID", "EntityID", "Sequence", "Name", "DisplayName", "Description",
    "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue",
    "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "RelatedEntityID",
    "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI",
    "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey",
    "IsUnique", "RelatedEntityDisplayType", "IncludeInGeneratedForm"
)
SELECT
    '8a4c5f21-6e30-4c92-9b7a-1d8e4f0a2b11'::uuid,
    '7a94ada9-7880-4fae-97d8-db0e934c3f5f'::uuid,
    COALESCE((SELECT MAX("Sequence") FROM __mj."EntityField" WHERE "EntityID" = '7a94ada9-7880-4fae-97d8-db0e934c3f5f'::uuid), 0) + 1,
    '__mj_DeletedAt', 'Deleted At',
    'Timestamp when this record was soft-deleted (NULL when active).',
    'timestamptz', 8, 0, 0, TRUE, NULL,
    FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM __mj."EntityField"
    WHERE "EntityID" = '7a94ada9-7880-4fae-97d8-db0e934c3f5f'::uuid AND "Name" = '__mj_DeletedAt'
);

INSERT INTO __mj."EntityField"
(
    "ID", "EntityID", "Sequence", "Name", "DisplayName", "Description",
    "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue",
    "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "RelatedEntityID",
    "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI",
    "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey",
    "IsUnique", "RelatedEntityDisplayType", "IncludeInGeneratedForm"
)
SELECT
    '9b5d6a32-7f41-4da3-ac8b-2e9f5a1b3c22'::uuid,
    'c70448f9-9792-41d7-a82c-784b66429d54'::uuid,
    COALESCE((SELECT MAX("Sequence") FROM __mj."EntityField" WHERE "EntityID" = 'c70448f9-9792-41d7-a82c-784b66429d54'::uuid), 0) + 1,
    '__mj_DeletedAt', 'Deleted At',
    'Timestamp when this record was soft-deleted (NULL when active).',
    'timestamptz', 8, 0, 0, TRUE, NULL,
    FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', TRUE
WHERE NOT EXISTS (
    SELECT 1 FROM __mj."EntityField"
    WHERE "EntityID" = 'c70448f9-9792-41d7-a82c-784b66429d54'::uuid AND "Name" = '__mj_DeletedAt'
);

WITH ordered AS (
    SELECT
        "ID",
        ROW_NUMBER() OVER (
            PARTITION BY "EntityID"
            ORDER BY CASE WHEN "IsVirtual" = FALSE THEN 0 ELSE 1 END, "Sequence", "Name"
        ) AS new_seq
    FROM __mj."EntityField"
    WHERE "EntityID" IN (
        '7a94ada9-7880-4fae-97d8-db0e934c3f5f'::uuid,
        'c70448f9-9792-41d7-a82c-784b66429d54'::uuid
    )
)
UPDATE __mj."EntityField" ef
SET "Sequence" = o.new_seq
FROM ordered o
WHERE ef."ID" = o."ID"
  AND ef."Sequence" <> o.new_seq;

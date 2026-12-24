-- ============================================================================
-- PostgreSQL only, written by hand (not converter output; no T-SQL counterpart).
--
-- Fix PostgreSQL Entity.SchemaName casing and restore pruned EntityField /
-- EntityFieldValue metadata for the three Contact Method Consent entities.
-- Follows MJ precedent: V202612101000__v6.3.x__Restore_Pruned_Virtual_EntityFields.pg-only.sql.
-- ============================================================================
-- Root cause:
--   V202611061600__v5.61.x__Contact_Method_Consent.pg.sql inserted mixed-case
--   SchemaName = '__mj_BizAppsCommon' into ${mjSchema}."Entity" for:
--     * MJ_BizApps_Common: Consent Purposes                (2fb1367b-6f20-45be-af8d-ab205ddb6452)
--     * MJ_BizApps_Common: Contact Method Consents         (3c3827e7-d90c-4c0f-8e41-2c2a17dafd31)
--     * MJ_BizApps_Common: Contact Method Consent Histories(ca348384-97e9-4a6f-a28b-56dc169c0051)
--   while PostgreSQL folded the unquoted schema DDL to lowercase
--   '__mj_bizappscommon'.
--
-- Two failure modes on PostgreSQL hosts running MJ v6.1.0+ (commit 4c14b3f6723,
-- where PostgreSQLDialect.QuoteSchema began double-quoting both schema and object):
--   1. Runtime reads fail with: relation "__mj_BizAppsCommon.vwConsentPurposes" does not exist.
--   2. Repeatable R__RefreshMetadata.pg-only.sql runs spDeleteUnneededEntityFields,
--      which joins Entity.SchemaName against lowercase pg_namespace.nspname via
--      vwSQLTablesAndEntities, sees zero matching columns for the 3 mixed-case
--      entities, and deletes all 27 EntityField rows and all 11 EntityFieldValue
--      rows on already-installed hosts. Because spUpdateExistingEntityFieldsFromSchema
--      only updates existing rows, lowercasing SchemaName alone leaves upgraded
--      hosts with 0 EntityField rows and breaks ContactPreferenceEngine.SetConsent.
--
-- Idempotency and apply-time rules:
--   * A row is skipped when its ID, or its (EntityID, Name) / (EntityFieldID, Value),
--     already exists, so EntityField and EntityFieldValue inserts are no-ops on a
--     fresh install.
--   * Steps 3, 4, and 5 resolve each live EntityField.ID by natural key (EntityID, Name)
--     at apply time so hosts that already recreated the fields under different UUIDs
--     (e.g. after manual SchemaName lowercasing + CodeGen) never hit an FK violation.
--   * Values match a fresh install at Common head (verified against SQL Server).
--   * Sequence is evaluated at apply time via COALESCE(MAX("Sequence"), 0) + 1
--     (see MJ migrations/CLAUDE.md for why literal Sequence values are forbidden).
--   * Order inside this file: (1) lowercase SchemaName, (2) restore missing rows
--     and field metadata, (3) run spUpdateExistingEntityFieldsFromSchema scoped to
--     the 3 consent entity IDs so the refresh sees the corrected lowercase SchemaName
--     and never prunes again.
-- ============================================================================
SET standard_conforming_strings = on;

-- 1. Normalize Entity.SchemaName from mixed-case to lowercase '__mj_bizappscommon'
UPDATE ${mjSchema}."Entity"
SET "SchemaName" = LOWER("SchemaName"),
    "__mj_UpdatedAt" = NOW()
WHERE "ID" IN (
    '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid,
    '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid,
    'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid
)
  AND "SchemaName" <> LOWER("SchemaName");

-- 2. Idempotently restore any EntityField rows pruned by R__RefreshMetadata
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '63580dc7-71eb-464a-9d9b-69ca81e53e18' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '63580dc7-71eb-464a-9d9b-69ca81e53e18',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ID',
        'ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        FALSE,
        'gen_random_uuid()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'db56ea60-777b-4a0e-abdb-c32089f26ebb' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ContactMethodID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'db56ea60-777b-4a0e-abdb-c32089f26ebb',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ContactMethodID',
        'Contact Method ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        FALSE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        '32C45078-D33B-4760-9BE5-0DF7F483F591',
        'ID',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '428c56b9-02b4-4042-b3ec-6d94fb052fc7' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ConsentPurposeID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '428c56b9-02b4-4042-b3ec-6d94fb052fc7',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ConsentPurposeID',
        'Consent Purpose ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452',
        'ID',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'cc1dfbb8-63bc-42ce-a127-36081c6c1f88' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'RequestingOrganizationID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'cc1dfbb8-63bc-42ce-a127-36081c6c1f88',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'RequestingOrganizationID',
        'Requesting Organization ID',
        'The organization that asked for this consent, when the person answered differently for different organizations. Null means the answer applies to anyone on the installation. This is not the owner of the contact method; that is ContactMethod.PersonID or ContactMethod.OrganizationID.',
        'UUID',
        16,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'C70448F9-9792-41D7-A82C-784B66429D54',
        'ID',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '9be6252d-83c6-4635-956c-9098df0e3267' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ConsentStatus')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '9be6252d-83c6-4635-956c-9098df0e3267',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ConsentStatus',
        'Consent Status',
        'The current consent: Not Specified, Opted In or Opted Out.',
        'TEXT',
        40,
        0,
        0,
        FALSE,
        'Not Specified',
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '8ee39d4d-0833-44e0-89a4-ad99417228b0' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = '__mj_CreatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '8ee39d4d-0833-44e0-89a4-ad99417228b0',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        '__mj_CreatedAt',
        'Created At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f181e819-0dd8-4d42-b5ce-09ff372059ac' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = '__mj_UpdatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f181e819-0dd8-4d42-b5ce-09ff372059ac',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        '__mj_UpdatedAt',
        'Updated At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f0de470d-3ca4-4984-868c-d2e40e70da6d' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'ID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f0de470d-3ca4-4984-868c-d2e40e70da6d',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'ID',
        'ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        FALSE,
        'gen_random_uuid()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'd7390a2a-889b-4e17-8acd-6e84473159db' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'ContactMethodConsentID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'd7390a2a-889b-4e17-8acd-6e84473159db',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'ContactMethodConsentID',
        'Contact Method Consent ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        FALSE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31',
        'ID',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f3731712-44b4-49e6-ae78-6427358aca2f' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'NewConsentStatus')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f3731712-44b4-49e6-ae78-6427358aca2f',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'NewConsentStatus',
        'New Consent Status',
        'The consent status this change set: Not Specified, Opted In or Opted Out.',
        'TEXT',
        40,
        0,
        0,
        FALSE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '4f09cf64-7ab8-4c54-ab0b-76abb393fce8' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'ConsentStatusAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '4f09cf64-7ab8-4c54-ab0b-76abb393fce8',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'ConsentStatusAt',
        'Consent Status At',
        'When the change took effect in the real world (the unsubscribe click, the form submission, the import''s own date), not when this row was saved. The row with the latest value is the current status.',
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '3c7ec1d1-f253-4860-9d9b-3be7263bf939' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'ConsentSource')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '3c7ec1d1-f253-4860-9d9b-3be7263bf939',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'ConsentSource',
        'Consent Source',
        'Where the change came from: Web Form, Unsubscribe Link, Import, Staff or Other. Defaults to Staff, for a change made by a person in the app. The specifics, such as which system an import came from or what Other was, go in ConsentDetails.',
        'TEXT',
        100,
        0,
        0,
        FALSE,
        'Staff',
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '49a2005b-27b9-4c8a-84c9-50148f4b9284' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'RecordedByUserID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '49a2005b-27b9-4c8a-84c9-50148f4b9284',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'RecordedByUserID',
        'Recorded By User ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'E1238F34-2837-EF11-86D4-6045BDEE16E6',
        'ID',
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'bb5dd18b-b73d-4c65-bf5b-936c1674f35a' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'ConsentDetails')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'bb5dd18b-b73d-4c65-bf5b-936c1674f35a',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'ConsentDetails',
        'Consent Details',
        'The specifics of the change: which system an import came from, what an Other source was, or evidence such as a form ID or the unsubscribe email''s message ID.',
        'TEXT',
        -1,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'b05d0298-ef0f-4725-a66b-5c6489c1aceb' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = '__mj_CreatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'b05d0298-ef0f-4725-a66b-5c6489c1aceb',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        '__mj_CreatedAt',
        'Created At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '4b667580-df5e-4b1c-bc4a-0a306f8e2a0e' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = '__mj_UpdatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '4b667580-df5e-4b1c-bc4a-0a306f8e2a0e',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        '__mj_UpdatedAt',
        'Updated At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '7071f4ce-e586-4b98-aa23-fecf40b4eb85' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = 'ID')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '7071f4ce-e586-4b98-aa23-fecf40b4eb85',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        'ID',
        'ID',
        NULL,
        'UUID',
        16,
        0,
        0,
        FALSE,
        'gen_random_uuid()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '0efc615d-26a6-4583-97d0-e92d643b4ded' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = 'Name')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '0efc615d-26a6-4583-97d0-e92d643b4ded',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        'Name',
        'Name',
        'Display name of the purpose, unique within the installation.',
        'TEXT',
        200,
        0,
        0,
        FALSE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        TRUE,
        TRUE,
        FALSE,
        TRUE,
        FALSE,
        TRUE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '822c3037-da30-41ef-b10d-b9e545d328f7' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = 'Description')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '822c3037-da30-41ef-b10d-b9e545d328f7',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        'Description',
        'Description',
        'What kinds of messages this purpose covers.',
        'TEXT',
        -1,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'c2d551f0-e612-47be-895c-e9e2d46acd1d' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = 'Sequence')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'c2d551f0-e612-47be-895c-e9e2d46acd1d',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        'Sequence',
        'Sequence',
        'Sort order in dropdown lists. Lower values appear first.',
        'INTEGER',
        4,
        10,
        0,
        FALSE,
        '(0)',
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '664cccaa-627f-4345-ae53-e37c28731a33' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = 'IsActive')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '664cccaa-627f-4345-ae53-e37c28731a33',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        'IsActive',
        'Is Active',
        'Whether this purpose is offered for new consents. Inactive purposes are hidden from dropdowns but preserved for existing records.',
        'BOOLEAN',
        1,
        1,
        0,
        FALSE,
        '(1)',
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f2df4de8-3bdd-4eba-a349-b2efc2d7c362' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = '__mj_CreatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f2df4de8-3bdd-4eba-a349-b2efc2d7c362',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        '__mj_CreatedAt',
        'Created At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'c22f89cd-2eef-4ff7-bf60-58ccb001354d' OR ("EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452' AND "Name" = '__mj_UpdatedAt')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'c22f89cd-2eef-4ff7-bf60-58ccb001354d',
        '2FB1367B-6F20-45BE-AF8D-AB205DDB6452', -- "Entity": "MJ_BizApps_Common": "Consent" "Purposes"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '2FB1367B-6F20-45BE-AF8D-AB205DDB6452'),
        '__mj_UpdatedAt',
        'Updated At',
        NULL,
        'TIMESTAMPTZ',
        10,
        34,
        7,
        FALSE,
        'NOW()',
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'c220d85b-7d94-4573-8303-4707c8cc3365' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ContactMethod')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'c220d85b-7d94-4573-8303-4707c8cc3365',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ContactMethod',
        'Contact Method',
        NULL,
        'TEXT',
        1000,
        0,
        0,
        FALSE,
        NULL,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '394380cc-b0f8-44f0-8f50-46f3f071bf0f' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'ConsentPurpose')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        '394380cc-b0f8-44f0-8f50-46f3f071bf0f',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'ConsentPurpose',
        'Consent Purpose',
        NULL,
        'TEXT',
        200,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f2e5756b-f4e8-4fc7-9aa4-a6675516f5c2' OR ("EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31' AND "Name" = 'RequestingOrganization')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'f2e5756b-f4e8-4fc7-9aa4-a6675516f5c2',
        '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consents"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = '3C3827E7-D90C-4C0F-8E41-2C2A17DAFD31'),
        'RequestingOrganization',
        'Requesting Organization',
        NULL,
        'TEXT',
        510,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'fc1a8169-146e-402e-b165-f70524dfcfc6' OR ("EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051' AND "Name" = 'RecordedByUser')
    ) THEN
        INSERT INTO ${mjSchema}."EntityField"
        (
        "ID",
        "EntityID",
        "Sequence",
        "Name",
        "DisplayName",
        "Description",
        "Type",
        "Length",
        "Precision",
        "Scale",
        "AllowsNull",
        "DefaultValue",
        "AutoIncrement",
        "AllowUpdateAPI",
        "IsVirtual",
        "IsComputed",
        "RelatedEntityID",
        "RelatedEntityFieldName",
        "IsNameField",
        "IncludeInUserSearchAPI",
        "IncludeRelatedEntityNameFieldInBaseView",
        "DefaultInView",
        "IsPrimaryKey",
        "IsUnique",
        "RelatedEntityDisplayType",
        "__mj_CreatedAt",
        "__mj_UpdatedAt"
        )
        VALUES
        (
        'fc1a8169-146e-402e-b165-f70524dfcfc6',
        'CA348384-97E9-4A6F-A28B-56DC169C0051', -- "Entity": "MJ_BizApps_Common": "Contact" "Method" "Consent" "Histories"
        (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'CA348384-97E9-4A6F-A28B-56DC169C0051'),
        'RecordedByUser',
        'Recorded By User',
        NULL,
        'TEXT',
        200,
        0,
        0,
        TRUE,
        NULL,
        FALSE,
        FALSE,
        TRUE,
        FALSE,
        NULL,
        NULL,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        FALSE,
        'Search',
        NOW(),
        NOW()
        );
    END IF;
END $$;

-- 3. Idempotently restore EntityFieldValue rows resolved by live (EntityID, Name)
DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '074b1447-88b9-427e-ad98-9f963a13dc0d'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Not Specified')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('074b1447-88b9-427e-ad98-9f963a13dc0d'::uuid, v_ef_id, 1, 'Not Specified', 'Not Specified', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '62392435-049d-4c73-ae34-bdc63c76bd50'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Opted In')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('62392435-049d-4c73-ae34-bdc63c76bd50'::uuid, v_ef_id, 2, 'Opted In', 'Opted In', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = 'edf117d1-f532-4862-b995-37d39459ce6f'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Opted Out')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('edf117d1-f532-4862-b995-37d39459ce6f'::uuid, v_ef_id, 3, 'Opted Out', 'Opted Out', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = 'b5b7fece-5e09-441a-a045-3f21c0eacb51'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Not Specified')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('b5b7fece-5e09-441a-a045-3f21c0eacb51'::uuid, v_ef_id, 1, 'Not Specified', 'Not Specified', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = 'c98dc43c-d2e4-4bcf-ac60-a5b286554f9e'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Opted In')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('c98dc43c-d2e4-4bcf-ac60-a5b286554f9e'::uuid, v_ef_id, 2, 'Opted In', 'Opted In', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = 'd9fe48fa-2ea7-4274-a1e0-73ad047091a4'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Opted Out')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('d9fe48fa-2ea7-4274-a1e0-73ad047091a4'::uuid, v_ef_id, 3, 'Opted Out', 'Opted Out', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '43af6502-cd4e-435f-ba1f-a3a88f54b5e2'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Import')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('43af6502-cd4e-435f-ba1f-a3a88f54b5e2'::uuid, v_ef_id, 1, 'Import', 'Import', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '846b4635-1d55-4af9-9806-417516527a1e'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Other')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('846b4635-1d55-4af9-9806-417516527a1e'::uuid, v_ef_id, 2, 'Other', 'Other', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '1400345b-1b40-4cf2-a19b-377e2919e5ce'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Staff')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('1400345b-1b40-4cf2-a19b-377e2919e5ce'::uuid, v_ef_id, 3, 'Staff', 'Staff', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '49a5d87d-3428-45c9-83be-ca6a499d9fcb'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Unsubscribe Link')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('49a5d87d-3428-45c9-83be-ca6a499d9fcb'::uuid, v_ef_id, 4, 'Unsubscribe Link', 'Unsubscribe Link', NOW(), NOW());
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource'
    LIMIT 1;

    IF v_ef_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityFieldValue"
        WHERE "ID" = '0d69f41e-5398-4978-832a-aacf47bfb2b5'::uuid OR ("EntityFieldID" = v_ef_id AND "Value" = 'Web Form')
    ) THEN
        INSERT INTO ${mjSchema}."EntityFieldValue"
            ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('0d69f41e-5398-4978-832a-aacf47bfb2b5'::uuid, v_ef_id, 5, 'Web Form', 'Web Form', NOW(), NOW());
    END IF;
END $$;

-- 4. Re-apply ValueListType, IsNameField, DefaultInView, and Category metadata by live (EntityID, Name)
UPDATE ${mjSchema}."EntityField" SET "ValueListType"='List'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentStatus';

UPDATE ${mjSchema}."EntityField" SET "ValueListType"='List'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus';

UPDATE ${mjSchema}."EntityField" SET "ValueListType"='List'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource';

UPDATE ${mjSchema}."EntityField"
               SET "IsNameField" = TRUE
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus'
   AND "AutoUpdateIsNameField" = TRUE;

UPDATE ${mjSchema}."EntityField"
               SET "DefaultInView" = TRUE
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'RecordedByUser'
   AND "AutoUpdateDefaultInView" = TRUE;

UPDATE ${mjSchema}."EntityField"
               SET "DefaultInView" = TRUE
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ContactMethod'
   AND "AutoUpdateDefaultInView" = TRUE;

UPDATE ${mjSchema}."EntityField"
               SET "DefaultInView" = TRUE
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentPurpose'
   AND "AutoUpdateDefaultInView" = TRUE;

UPDATE ${mjSchema}."EntityField"
               SET "DefaultInView" = TRUE
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'RequestingOrganization'
   AND "AutoUpdateDefaultInView" = TRUE;

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = 'ID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Purpose Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = 'Name';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Purpose Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = 'Description';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Purpose Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = 'Sequence';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Purpose Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = 'IsActive';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = '__mj_CreatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '2fb1367b-6f20-45be-af8d-ab205ddb6452'::uuid AND "Name" = '__mj_UpdatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent History Details',
   "GeneratedFormSection" = 'Category',
   "DisplayName" = 'Contact Method Consent'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ContactMethodConsentID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent History Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'NewConsentStatus';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent History Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentStatusAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent History Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentSource';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent History Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'ConsentDetails';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Audit Information',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'RecordedByUserID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Audit Information',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'RecordedByUser';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = '__mj_CreatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = '__mj_UpdatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Contact Association',
   "GeneratedFormSection" = 'Category',
   "DisplayName" = 'Contact Method'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ContactMethodID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentPurposeID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'RequestingOrganizationID';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentStatus';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = '__mj_CreatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'System Metadata',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = '__mj_UpdatedAt';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Contact Association',
   "GeneratedFormSection" = 'Category',
   "DisplayName" = 'Contact Method Details'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ContactMethod';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentPurpose';

UPDATE ${mjSchema}."EntityField"
SET 
   "Category" = 'Consent Details',
   "GeneratedFormSection" = 'Category'
WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'RequestingOrganization';

-- 5. Re-apply RelatedEntityNameFieldMap on the 4 foreign-key fields by live (EntityID, Name)
DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = 'ca348384-97e9-4a6f-a28b-56dc169c0051'::uuid AND "Name" = 'RecordedByUserID'
    LIMIT 1;

    IF v_ef_id IS NOT NULL THEN
        PERFORM ${mjSchema}."spUpdateEntityFieldRelatedEntityNameFieldMap"(v_ef_id, 'RecordedByUser');
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ContactMethodID'
    LIMIT 1;

    IF v_ef_id IS NOT NULL THEN
        PERFORM ${mjSchema}."spUpdateEntityFieldRelatedEntityNameFieldMap"(v_ef_id, 'ContactMethod');
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'ConsentPurposeID'
    LIMIT 1;

    IF v_ef_id IS NOT NULL THEN
        PERFORM ${mjSchema}."spUpdateEntityFieldRelatedEntityNameFieldMap"(v_ef_id, 'ConsentPurpose');
    END IF;
END $$;

DO $$
DECLARE
    v_ef_id UUID;
BEGIN
    SELECT "ID" INTO v_ef_id
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = '3c3827e7-d90c-4c0f-8e41-2c2a17dafd31'::uuid AND "Name" = 'RequestingOrganizationID'
    LIMIT 1;

    IF v_ef_id IS NOT NULL THEN
        PERFORM ${mjSchema}."spUpdateEntityFieldRelatedEntityNameFieldMap"(v_ef_id, 'RequestingOrganization');
    END IF;
END $$;

-- 6. Synchronize Sequence (1..N), Type, Length, IsUnique, and catalog attributes for the 3 consent entities
DO $$
BEGIN
    IF to_regprocedure('${mjSchema}."spUpdateExistingEntityFieldsFromSchema"(text,text,text)') IS NOT NULL THEN
        PERFORM ${mjSchema}."spUpdateExistingEntityFieldsFromSchema"(
            'sys,staging',
            '2fb1367b-6f20-45be-af8d-ab205ddb6452,3c3827e7-d90c-4c0f-8e41-2c2a17dafd31,ca348384-97e9-4a6f-a28b-56dc169c0051',
            '__mj_bizappscommon'
        );
    END IF;
END $$;

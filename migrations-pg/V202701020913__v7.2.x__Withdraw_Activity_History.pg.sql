-- Keep the audit events but remove their content in the withdrawal transaction.
-- Only the trigger can use the owner's permission to update RecordChange.
CREATE FUNCTION __mj_bizappscommon."trgActivity_WithdrawHistory_func"()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog
AS $withdraw$
BEGIN
    UPDATE ${mjSchema}."RecordChange"
       SET "FullRecordJSON" = '{}', "ChangesJSON" = '{}',
           "ChangesDescription" = '(withdrawn by the mailbox owner)',
           "ChangeContext" = NULL, "ErrorLog" = NULL, "Comments" = NULL, "RestoreReason" = NULL
     WHERE "EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d'::uuid
       AND lower("RecordID") IN (NEW."ID"::text, 'id|' || NEW."ID"::text);
    RETURN NEW;
END;
$withdraw$;
REVOKE ALL ON FUNCTION __mj_bizappscommon."trgActivity_WithdrawHistory_func"() FROM PUBLIC;

CREATE TRIGGER "trgActivity_WithdrawHistory"
AFTER UPDATE OF "ExternalID" ON __mj_bizappscommon."Activity"
FOR EACH ROW
WHEN (lower(OLD."ExternalID") IS DISTINCT FROM lower(NEW."ExternalID")
      AND lower(NEW."ExternalID") = 'withdrawn:' || NEW."ID"::text
      AND NEW."Title" = '(withdrawn by the mailbox owner)'
      AND NEW."Description" IS NULL AND NEW."Details" IS NULL
      AND NEW."Location" IS NULL AND NEW."Visibility" = 'Private'
      AND NEW."ExternalThreadID" IS NULL AND NEW."ICalUID" IS NULL
      AND NEW."SentimentScore" IS NULL AND NEW."MeaningfulnessScore" IS NULL
      AND NEW."MeaningfulnessScoredAt" IS NULL AND NEW."MeaningfulnessReason" IS NULL)
EXECUTE FUNCTION __mj_bizappscommon."trgActivity_WithdrawHistory_func"();

-- Existing withdrawals have no marker transition. Scrub only the rows selected
-- by this one-time backfill, without relaxing the runtime trigger.
WITH withdrawn AS (
    UPDATE __mj_bizappscommon."Activity"
       SET "SentimentScore" = NULL, "MeaningfulnessScore" = NULL,
           "MeaningfulnessScoredAt" = NULL, "MeaningfulnessReason" = NULL
     WHERE lower("ExternalID") = 'withdrawn:' || "ID"::text
       AND "Title" = '(withdrawn by the mailbox owner)'
       AND "Description" IS NULL AND "Details" IS NULL
       AND "Location" IS NULL AND "Visibility" = 'Private'
       AND "ExternalThreadID" IS NULL AND "ICalUID" IS NULL
    RETURNING "ID"
)
UPDATE ${mjSchema}."RecordChange" rc
   SET "FullRecordJSON" = '{}', "ChangesJSON" = '{}',
       "ChangesDescription" = '(withdrawn by the mailbox owner)',
       "ChangeContext" = NULL, "ErrorLog" = NULL, "Comments" = NULL, "RestoreReason" = NULL
  FROM withdrawn a
 WHERE rc."EntityID" = '72e55425-8822-4e70-a075-116219ca5a5d'::uuid
   AND lower(rc."RecordID") IN (a."ID"::text, 'id|' || a."ID"::text);

-- PostgreSQL missed seven virtual fields from V202608251531__v5.36.x__Activity_CodeGen_Objects.sql.
-- A full entity Load during withdrawal rejects view columns absent from EntityField.
-- Replay the original CodeGen rows converted by MJ CLI 6.3.0-edge.8, preserving their IDs.


















































-- ===================== Data (INSERT/UPDATE/DELETE) =====================

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '63d1a1e1-e4c1-441e-a842-f0bf750fb3eb' OR ("EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6' AND "Name" = 'Parent')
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
        '63d1a1e1-e4c1-441e-a842-f0bf750fb3eb',
        '8B748643-85FF-4B07-B3B6-B12EC7A399E6', -- "Entity": "MJ_BizApps_Common": "Activity" "Types"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '8B748643-85FF-4B07-B3B6-B12EC7A399E6') + 13,
        'Parent',
        'Parent',
        NULL,
        'nvarchar',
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'd779c72f-296e-4513-bf35-35bb87616782' OR ("EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802' AND "Name" = 'File')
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
        'd779c72f-296e-4513-bf35-35bb87616782',
        '232C27E0-0AAC-450B-B902-251EF20A2802', -- "Entity": "MJ_BizApps_Common": "Activity" "Files"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '232C27E0-0AAC-450B-B902-251EF20A2802') + 8,
        'File',
        'File',
        NULL,
        'nvarchar',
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '500acc4c-6ed6-43b1-81d8-c73a1eb0a483' OR ("EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND "Name" = 'Entity')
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
        '500acc4c-6ed6-43b1-81d8-c73a1eb0a483',
        '9C48DF77-E4A1-4ADB-AABF-916F5798B894', -- "Entity": "MJ_BizApps_Common": "Activity" "Links"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '9C48DF77-E4A1-4ADB-AABF-916F5798B894') + 11,
        'Entity',
        'Entity',
        NULL,
        'nvarchar',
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '8673c6df-0291-480e-9a7e-1d3a05f1bd99' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivitySyncConnection')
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
        '8673c6df-0291-480e-9a7e-1d3a05f1bd99',
        '21B78371-132C-4507-AED8-D44E366468F2', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Rules"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2') + 15,
        'ActivitySyncConnection',
        'Activity Sync Connection',
        NULL,
        'nvarchar',
        400,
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'e4e58df3-bdab-4d12-9346-4eed2ddf053a' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'OwnerUser')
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
        'e4e58df3-bdab-4d12-9346-4eed2ddf053a',
        'C22591BB-B33A-439C-9567-5494A7B71D8A', -- "Entity": "MJ_BizApps_Common": "Activity" "Sync" "Connections"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A') + 14,
        'OwnerUser',
        'Owner User',
        NULL,
        'nvarchar',
        200,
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f4d298bf-193c-4ab9-b144-65b5a851bd5c' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ActivityType')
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
        'f4d298bf-193c-4ab9-b144-65b5a851bd5c',
        '72E55425-8822-4E70-A075-116219CA5A5D', -- "Entity": "MJ_BizApps_Common": "Activities"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 23,
        'ActivityType',
        'Activity Type',
        NULL,
        'nvarchar',
        200,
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
        SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '4ee99682-5b0b-4481-a03a-9ea576739044' OR ("EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D' AND "Name" = 'ActivitySyncConnection')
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
        '4ee99682-5b0b-4481-a03a-9ea576739044',
        '72E55425-8822-4E70-A075-116219CA5A5D', -- "Entity": "MJ_BizApps_Common": "Activities"
        (SELECT COALESCE(MAX("Sequence"), 0) FROM ${mjSchema}."EntityField" WHERE "EntityID" = '72E55425-8822-4E70-A075-116219CA5A5D') + 26,
        'ActivitySyncConnection',
        'Activity Sync Connection',
        NULL,
        'nvarchar',
        400,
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

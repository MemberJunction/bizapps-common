-- =============================================================================
-- Migration: V202608261015__v5.36.x__Activity_RelatedName_EntityFields.pg.sql
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DO $$
DECLARE
    v_LinksID UUID := '9C48DF77-E4A1-4ADB-AABF-916F5798B894'; -- MJ_BizApps_Common: Activity Links
    v_FilesID UUID := '232C27E0-0AAC-450B-B902-251EF20A2802'; -- MJ_BizApps_Common: Activity Files
BEGIN
    -- Activity Links: view order ... __mj_UpdatedAt, Activity, Entity
    UPDATE ${mjSchema}."EntityField"
    SET "Sequence" = 12
    WHERE "EntityID" = v_LinksID
      AND "Name" = 'Entity'
      AND "Sequence" = 11;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '99ee4347-a71c-4687-ab14-ece54ccbbdcd' OR ("EntityID" = v_LinksID AND "Name" = 'Activity')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('99ee4347-a71c-4687-ab14-ece54ccbbdcd', v_LinksID, 11, 'Activity', 'Activity', 'nvarchar', 1000, 0, 0, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;

    -- Activity Files: view order ... __mj_UpdatedAt, Activity, File
    UPDATE ${mjSchema}."EntityField"
    SET "Sequence" = 9
    WHERE "EntityID" = v_FilesID
      AND "Name" = 'File'
      AND "Sequence" = 8;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '8f910bcc-a121-481b-9ff0-ae33e5bdbb87' OR ("EntityID" = v_FilesID AND "Name" = 'Activity')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('8f910bcc-a121-481b-9ff0-ae33e5bdbb87', v_FilesID, 8, 'Activity', 'Activity', 'nvarchar', 1000, 0, 0, FALSE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;
END $$;

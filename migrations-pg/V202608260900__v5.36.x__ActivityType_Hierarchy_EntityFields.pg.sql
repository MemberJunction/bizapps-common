-- =============================================================================
-- Migration: V202608260900__v5.36.x__ActivityType_Hierarchy_EntityFields.pg.sql
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DO $$
DECLARE
    v_EntityID UUID := '8B748643-85FF-4B07-B3B6-B12EC7A399E6'; -- MJ_BizApps_Common: Activity Types
BEGIN
    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '41bb0737-cd9e-4940-b11b-fd298cf7eaae' OR ("EntityID" = v_EntityID AND "Name" = 'RootParentID')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('41bb0737-cd9e-4940-b11b-fd298cf7eaae', v_EntityID, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_EntityID), 'RootParentID', 'Root Parent ID', 'uniqueidentifier', 16, 0, 0, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'd46b9d6e-e723-4741-a738-bb86d47107c2' OR ("EntityID" = v_EntityID AND "Name" = 'ParentIDDepth')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('d46b9d6e-e723-4741-a738-bb86d47107c2', v_EntityID, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_EntityID), 'ParentIDDepth', 'Parent ID Depth', 'int', 4, 10, 0, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = '4e37bf81-3d28-4ced-a7ca-a38876a4808b' OR ("EntityID" = v_EntityID AND "Name" = 'ParentIDPath')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('4e37bf81-3d28-4ced-a7ca-a38876a4808b', v_EntityID, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_EntityID), 'ParentIDPath', 'Parent ID Path', 'nvarchar', -1, 0, 0, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'f897cd8f-80f1-4f53-8be7-11a1d508a8ec' OR ("EntityID" = v_EntityID AND "Name" = 'ParentIDIsLeaf')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('f897cd8f-80f1-4f53-8be7-11a1d508a8ec', v_EntityID, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_EntityID), 'ParentIDIsLeaf', 'Parent ID Is Leaf', 'bit', 1, 1, 0, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;

    IF NOT EXISTS (SELECT 1 FROM ${mjSchema}."EntityField" WHERE "ID" = 'fad7998a-e1cd-4344-9616-dca3641ca12c' OR ("EntityID" = v_EntityID AND "Name" = 'ParentIDChildCount')) THEN
        INSERT INTO ${mjSchema}."EntityField"
            ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Type", "Length", "Precision", "Scale", "AllowsNull", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt")
        VALUES
            ('fad7998a-e1cd-4344-9616-dca3641ca12c', v_EntityID, (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM ${mjSchema}."EntityField" WHERE "EntityID" = v_EntityID), 'ParentIDChildCount', 'Parent ID Child Count', 'int', 4, 10, 0, TRUE, FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
    END IF;
END $$;

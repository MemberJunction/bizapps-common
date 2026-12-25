-- =============================================================================
-- v5.71.x — Enable Soft Delete & Record Merge on People and Organizations
-- =============================================================================
-- Enables MJ record merging (including IS-A-aware merges with extending app
-- subtypes such as Sales Contacts and Sales Accounts) on:
--   - MJ_BizApps_Common: People        ([${flyway:defaultSchema}].[Person])
--   - MJ_BizApps_Common: Organizations ([${flyway:defaultSchema}].[Organization])
--
-- Changes:
--   1. Adds nullable [__mj_DeletedAt] DATETIMEOFFSET column to Person and
--      Organization (required by MJ soft delete / CodeGen).
--   2. Rebuilds filtered unique indexes UQ_Person_LinkedUserID and
--      UQ_Organization_LinkedCompanyID to exclude soft-deleted rows
--      (AND [__mj_DeletedAt] IS NULL).
--   3. Updates [${mjSchema}].[Entity] metadata for both entities to:
--        DeleteType = 'Soft', AllowDeleteAPI = 1, AllowRecordMerge = 1,
--        AllowDirectSQLDelete = 0.
--   4. Inserts EntityField metadata rows for __mj_DeletedAt on both entities
--      and compacts Sequence numbers so base columns stay strictly contiguous
--      before virtual fields.
--   5. Rebuilds vwOrganizationsGenerated, vwPeopleGenerated (with WHERE
--      __mj_DeletedAt IS NULL), spDeletePerson, and spDeleteOrganization,
--      and refreshes layered views vwOrganizations and vwPeople.
-- =============================================================================

-- 1. Add __mj_DeletedAt to Person and Organization
IF COL_LENGTH(N'[${flyway:defaultSchema}].[Person]', N'__mj_DeletedAt') IS NULL
BEGIN
    ALTER TABLE [${flyway:defaultSchema}].[Person]
        ADD [__mj_DeletedAt] DATETIMEOFFSET NULL;
END
GO

IF COL_LENGTH(N'[${flyway:defaultSchema}].[Organization]', N'__mj_DeletedAt') IS NULL
BEGIN
    ALTER TABLE [${flyway:defaultSchema}].[Organization]
        ADD [__mj_DeletedAt] DATETIMEOFFSET NULL;
END
GO

-- 2. Exclude soft-deleted rows from UQ_Person_LinkedUserID and UQ_Organization_LinkedCompanyID
IF EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'UQ_Person_LinkedUserID'
      AND object_id = OBJECT_ID(N'[${flyway:defaultSchema}].[Person]')
)
BEGIN
    DROP INDEX [UQ_Person_LinkedUserID] ON [${flyway:defaultSchema}].[Person];
END
GO

CREATE UNIQUE NONCLUSTERED INDEX [UQ_Person_LinkedUserID]
    ON [${flyway:defaultSchema}].[Person] ([LinkedUserID])
    WHERE [LinkedUserID] IS NOT NULL AND [__mj_DeletedAt] IS NULL;
GO

IF EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = N'UQ_Organization_LinkedCompanyID'
      AND object_id = OBJECT_ID(N'[${flyway:defaultSchema}].[Organization]')
)
BEGIN
    DROP INDEX [UQ_Organization_LinkedCompanyID] ON [${flyway:defaultSchema}].[Organization];
END
GO

CREATE UNIQUE NONCLUSTERED INDEX [UQ_Organization_LinkedCompanyID]
    ON [${flyway:defaultSchema}].[Organization] ([LinkedCompanyID])
    WHERE [LinkedCompanyID] IS NOT NULL AND [__mj_DeletedAt] IS NULL;
GO

-- 3. Enable Soft Delete + Record Merge on People and Organizations entities
UPDATE [${mjSchema}].[Entity]
SET [DeleteType] = N'Soft',
    [AllowDeleteAPI] = 1,
    [AllowRecordMerge] = 1,
    [AllowDirectSQLDelete] = 0,
    [__mj_UpdatedAt] = GETUTCDATE()
WHERE [Name] IN (
    N'MJ_BizApps_Common: People',
    N'MJ_BizApps_Common: Organizations'
);
GO

-- 4. Insert __mj_DeletedAt EntityField metadata rows & keep Sequences contiguous
IF NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityField]
    WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [Name] = N'__mj_DeletedAt'
)
BEGIN
    INSERT INTO [${mjSchema}].[EntityField]
    (
        [ID], [EntityID], [Sequence], [Name], [DisplayName], [Description],
        [Type], [Length], [Precision], [Scale], [AllowsNull], [DefaultValue],
        [AutoIncrement], [AllowUpdateAPI], [IsVirtual], [RelatedEntityID],
        [RelatedEntityFieldName], [IsNameField], [IncludeInUserSearchAPI],
        [IncludeRelatedEntityNameFieldInBaseView], [DefaultInView], [IsPrimaryKey],
        [IsUnique], [RelatedEntityDisplayType], [IncludeInGeneratedForm]
    )
    VALUES
    (
        '8a4c5f21-6e30-4c92-9b7a-1d8e4f0a2b11',
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
        (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
        N'__mj_DeletedAt', N'Deleted At',
        N'Timestamp when this record was soft-deleted (NULL when active).',
        N'datetimeoffset', 10, 34, 7, 1, NULL,
        0, 0, 0, NULL, NULL, 0, 0, 0, 0, 0, 0, N'Search', 1
    );
END
GO

IF NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityField]
    WHERE [EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [Name] = N'__mj_DeletedAt'
)
BEGIN
    INSERT INTO [${mjSchema}].[EntityField]
    (
        [ID], [EntityID], [Sequence], [Name], [DisplayName], [Description],
        [Type], [Length], [Precision], [Scale], [AllowsNull], [DefaultValue],
        [AutoIncrement], [AllowUpdateAPI], [IsVirtual], [RelatedEntityID],
        [RelatedEntityFieldName], [IsNameField], [IncludeInUserSearchAPI],
        [IncludeRelatedEntityNameFieldInBaseView], [DefaultInView], [IsPrimaryKey],
        [IsUnique], [RelatedEntityDisplayType], [IncludeInGeneratedForm]
    )
    VALUES
    (
        '9b5d6a32-7f41-4da3-ac8b-2e9f5a1b3c22',
        'C70448F9-9792-41D7-A82C-784B66429D54',
        (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'),
        N'__mj_DeletedAt', N'Deleted At',
        N'Timestamp when this record was soft-deleted (NULL when active).',
        N'datetimeoffset', 10, 34, 7, 1, NULL,
        0, 0, 0, NULL, NULL, 0, 0, 0, 0, 0, 0, N'Search', 1
    );
END
GO

-- Compact Sequence numbers for People and Organizations (base fields before virtual fields, 1..N)
;WITH Ordered AS (
    SELECT
        [ID],
        ROW_NUMBER() OVER (
            PARTITION BY [EntityID]
            ORDER BY CASE WHEN [IsVirtual] = 0 THEN 0 ELSE 1 END, [Sequence], [Name]
        ) AS NewSeq
    FROM [${mjSchema}].[EntityField]
    WHERE [EntityID] IN (
        '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
        'C70448F9-9792-41D7-A82C-784B66429D54'
    )
)
UPDATE ef
SET ef.[Sequence] = o.NewSeq
FROM [${mjSchema}].[EntityField] ef
INNER JOIN Ordered o ON ef.[ID] = o.[ID]
WHERE ef.[Sequence] <> o.NewSeq;
GO

-- 5. Rebuild vwOrganizationsGenerated and vwPeopleGenerated with soft-delete filter
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizationsGenerated]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwOrganizationsGenerated];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwOrganizationsGenerated]
AS
SELECT
    o.*,
    mjBizAppsCommonOrganizationType_OrganizationTypeID.[Name] AS [OrganizationType],
    mjBizAppsCommonOrganization_ParentID.[Name] AS [Parent],
    MJCompany_LinkedCompanyID.[Name] AS [LinkedCompany],
    hier_ParentID.RootID AS [RootParentID],
    hier_ParentID.Depth AS [ParentIDDepth],
    hier_ParentID.Path AS [ParentIDPath],
    hier_ParentID.IsLeaf AS [ParentIDIsLeaf],
    hier_ParentID.ChildCount AS [ParentIDChildCount]
FROM
    [${flyway:defaultSchema}].[Organization] AS o
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[OrganizationType] AS mjBizAppsCommonOrganizationType_OrganizationTypeID
  ON
    [o].[OrganizationTypeID] = mjBizAppsCommonOrganizationType_OrganizationTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Organization] AS mjBizAppsCommonOrganization_ParentID
  ON
    [o].[ParentID] = mjBizAppsCommonOrganization_ParentID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Company] AS MJCompany_LinkedCompanyID
  ON
    [o].[LinkedCompanyID] = MJCompany_LinkedCompanyID.[ID]
OUTER APPLY
    [${flyway:defaultSchema}].[fnOrganizationParentID_GetHierarchyMeta]([o].[ID], [o].[ParentID]) AS hier_ParentID
WHERE
    o.[__mj_DeletedAt] IS NULL
GO

EXEC sp_refreshview '${flyway:defaultSchema}.vwOrganizationsGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwOrganizations]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwOrganizations'';';
END
GO

IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeopleGenerated]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwPeopleGenerated];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwPeopleGenerated]
AS
SELECT
    p.*,
    MJUser_LinkedUserID.[Name] AS [LinkedUser],
    mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[Name] AS [SeniorityLevel],
    mjBizAppsCommonPerson_SupervisorPersonID.[DisplayName] AS [SupervisorPerson]
FROM
    [${flyway:defaultSchema}].[Person] AS p
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_LinkedUserID
  ON
    [p].[LinkedUserID] = MJUser_LinkedUserID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[SeniorityLevel] AS mjBizAppsCommonSeniorityLevel_SeniorityLevelID
  ON
    [p].[SeniorityLevelID] = mjBizAppsCommonSeniorityLevel_SeniorityLevelID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Person] AS mjBizAppsCommonPerson_SupervisorPersonID
  ON
    [p].[SupervisorPersonID] = mjBizAppsCommonPerson_SupervisorPersonID.[ID]
WHERE
    p.[__mj_DeletedAt] IS NULL
GO

EXEC sp_refreshview '${flyway:defaultSchema}.vwPeopleGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwPeople'';';
END
GO

-- 6. Update spDeletePerson and spDeleteOrganization to soft-delete
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeletePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeletePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeletePerson]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE
        [${flyway:defaultSchema}].[Person]
    SET
        __mj_DeletedAt = GETUTCDATE()
    WHERE
        [ID] = @ID
        AND __mj_DeletedAt IS NULL;

    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID];
    ELSE
        SELECT @ID AS [ID];
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeletePerson] TO [cdp_Integration];
GO

IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteOrganization]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganization];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteOrganization]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE
        [${flyway:defaultSchema}].[Organization]
    SET
        __mj_DeletedAt = GETUTCDATE()
    WHERE
        [ID] = @ID
        AND __mj_DeletedAt IS NULL;

    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID];
    ELSE
        SELECT @ID AS [ID];
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteOrganization] TO [cdp_Integration];
GO

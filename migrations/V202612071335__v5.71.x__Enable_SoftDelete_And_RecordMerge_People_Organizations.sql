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
--      (AND [__mj_DeletedAt] IS NULL), preventing unique-key collisions when
--      a merged loser retains a LinkedUserID or LinkedCompanyID.
--   3. Updates [${mjSchema}].[Entity] metadata for both entities to:
--        DeleteType = 'Soft', AllowDeleteAPI = 1, AllowRecordMerge = 1,
--        AllowDirectSQLDelete = 0 (satisfies CK_Entity_AllowRecordMerge and
--        CK_Entity_AllowDirectSQLDelete_RequiresHardDelete).
--   4. Updates spDeletePerson and spDeleteOrganization to soft-delete rows by
--      setting [__mj_DeletedAt] = GETUTCDATE() when [__mj_DeletedAt] IS NULL.
--
-- Post-migration step:
--   Run `mj codegen` on `next` (after MJ #7122 / #7322) to regenerate
--   vwPeopleGenerated, vwOrganizationsGenerated, EntityField rows for
--   __mj_DeletedAt, and Entities/GraphQL/Angular files.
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

-- 4. Update spDeletePerson and spDeleteOrganization to soft-delete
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

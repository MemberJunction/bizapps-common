-- =============================================================================
-- Migration: V202612170000__v6.0.x__MJ_6_3_Consolidated_Edge.sql
-- Description: Consolidated MJ 6.3 edge-only migration for BizApps Common (v6.0.x).
--
-- Distills the four MJ 6.3 edge-only migrations into a single migration stamped
-- +1 week after the latest 6.2-line migration (V202612091715__v5.72.x__Metadata_Sync.sql)
-- so that:
--   1. Hosts upgrading from 6.2 (v5.x) to 6.3 (v6.0.x) apply this single migration
--      strictly in order (outOfOrder = false).
--   2. A 7-day timestamp band (202612091716..202612162359) remains open for any
--      emergency lts/6.2 security migration.
--
-- Consolidated sources (verified 0-diff schema + __mj metadata parity on both
-- SQL Server 2022 and PostgreSQL 17):
--   1. V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain.sql
--   2. V202611261245__v6.3.x__Activity_ArtifactID.sql
--   3. V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.sql
--   4. V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey.sql
-- =============================================================================

-- =============================================================================
-- Section 1: Person Supervisor Reporting Chain (from V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain)
-- =============================================================================

-- =============================================================================
-- Migration: V202611211215__v5.69.x__Person_Supervisor_Reporting_Chain.sql
-- Description: Add People.SupervisorPersonID (nullable self-referential FK to
--              Person.ID with index), create cycle-safe recursive reporting view
--              vwPersonReportingChain (PersonID, SupervisorPersonID, Depth), and
--              create SyncEmployeesToPeople stored procedure to atomically sync
--              SupervisorPersonID and dated 'Reports To' Relationship rows.
-- =============================================================================

ALTER TABLE [${flyway:defaultSchema}].[Person]
    ADD [SupervisorPersonID] UNIQUEIDENTIFIER NULL;
GO

ALTER TABLE [${flyway:defaultSchema}].[Person]
    ADD CONSTRAINT [FK_Person_SupervisorPerson]
        FOREIGN KEY ([SupervisorPersonID]) REFERENCES [${flyway:defaultSchema}].[Person]([ID]);
GO

CREATE NONCLUSTERED INDEX [IDX_AUTO_MJ_FKEY_Person_SupervisorPersonID]
    ON [${flyway:defaultSchema}].[Person] ([SupervisorPersonID]);
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional self-referential foreign key to the Person record who directly supervises this person.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Person',
    @level2type = N'COLUMN', @level2name = N'SupervisorPersonID';
GO

-- -----------------------------------------------------------------------------
-- Recursive reporting chain view: (PersonID, SupervisorPersonID, Depth)
-- Depth = 1 is direct supervisor, Depth = 2 is skip-level supervisor, etc.
-- Path tracking (VisitedPath) + Depth < 100 prevent infinite recursion if cyclic
-- supervisor data ever exists in the table.
-- -----------------------------------------------------------------------------
CREATE OR ALTER VIEW [${flyway:defaultSchema}].[vwPersonReportingChain]
AS
WITH [ReportingChain] AS (
    SELECT
        p.[ID] AS [PersonID],
        p.[SupervisorPersonID] AS [SupervisorPersonID],
        1 AS [Depth],
        CAST(
            '/' + LOWER(CAST(p.[ID] AS NVARCHAR(36))) + '/' + LOWER(CAST(p.[SupervisorPersonID] AS NVARCHAR(36))) + '/'
            AS NVARCHAR(MAX)
        ) AS [VisitedPath]
    FROM
        [${flyway:defaultSchema}].[Person] AS p
    WHERE
        p.[SupervisorPersonID] IS NOT NULL
        AND p.[SupervisorPersonID] <> p.[ID]

    UNION ALL

    SELECT
        rc.[PersonID] AS [PersonID],
        sup.[SupervisorPersonID] AS [SupervisorPersonID],
        rc.[Depth] + 1 AS [Depth],
        CAST(
            rc.[VisitedPath] + LOWER(CAST(sup.[SupervisorPersonID] AS NVARCHAR(36))) + '/'
            AS NVARCHAR(MAX)
        ) AS [VisitedPath]
    FROM
        [ReportingChain] AS rc
    INNER JOIN
        [${flyway:defaultSchema}].[Person] AS sup
        ON sup.[ID] = rc.[SupervisorPersonID]
    WHERE
        sup.[SupervisorPersonID] IS NOT NULL
        AND CHARINDEX('/' + LOWER(CAST(sup.[SupervisorPersonID] AS NVARCHAR(36))) + '/', rc.[VisitedPath]) = 0
        AND rc.[Depth] < 100
)
SELECT
    [PersonID],
    [SupervisorPersonID],
    [Depth]
FROM
    [ReportingChain];
GO

GRANT SELECT ON [${flyway:defaultSchema}].[vwPersonReportingChain] TO [cdp_UI], [cdp_Developer], [cdp_Integration];
GO

-- -----------------------------------------------------------------------------
-- SyncEmployeesToPeople
-- Atomically synchronizes __mj.Employee records to __mj_BizAppsCommon.Person,
-- populates/updates Person.SupervisorPersonID from Employee.SupervisorID, and
-- maintains dated 'Reports To' Relationship rows (ending outdated active rows
-- and inserting new active rows).
-- -----------------------------------------------------------------------------
CREATE OR ALTER PROCEDURE [${flyway:defaultSchema}].[SyncEmployeesToPeople]
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @StartedTransaction BIT = 0;
    IF @@TRANCOUNT = 0
    BEGIN
        BEGIN TRANSACTION;
        SET @StartedTransaction = 1;
    END

    BEGIN TRY
        DECLARE @SyncDate DATE = CAST(GETUTCDATE() AS DATE);
        DECLARE @ReportsToTypeID UNIQUEIDENTIFIER;
        DECLARE @PeopleEntityID UNIQUEIDENTIFIER;

        SELECT TOP 1 @PeopleEntityID = e.[ID]
        FROM [${mjSchema}].[Entity] AS e
        WHERE e.[Name] = N'MJ_BizApps_Common: People';

        SELECT TOP 1 @ReportsToTypeID = rt.[ID]
        FROM [${flyway:defaultSchema}].[RelationshipType] AS rt
        WHERE LOWER(LTRIM(RTRIM(rt.[Name]))) = N'reports to';

        IF @ReportsToTypeID IS NULL
        BEGIN
            SET @ReportsToTypeID = 'F1449971-6488-49E3-8F5B-823EB3E8CB11';
            INSERT INTO [${flyway:defaultSchema}].[RelationshipType] (
                [ID],
                [Name],
                [Description],
                [Category],
                [IsDirectional],
                [ForwardLabel],
                [ReverseLabel],
                [IsActive]
            )
            VALUES (
                @ReportsToTypeID,
                N'Reports To',
                N'Direct reporting line between a person and their supervisor',
                N'PersonToPerson',
                1,
                N'reports to',
                N'supervises',
                1
            );
        END

        -- Resolve each Employee row to a matching Person (via User link or Email)
        DECLARE @EmployeeMatch TABLE (
            [EmployeeID] UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
            [SupervisorEmployeeID] UNIQUEIDENTIFIER NULL,
            [FirstName] NVARCHAR(100) NOT NULL,
            [LastName] NVARCHAR(100) NOT NULL,
            [Title] NVARCHAR(200) NULL,
            [Email] NVARCHAR(255) NULL,
            [Phone] NVARCHAR(50) NULL,
            [Active] BIT NOT NULL,
            [PersonID] UNIQUEIDENTIFIER NULL,
            [LinkedUserID] UNIQUEIDENTIFIER NULL
        );

        INSERT INTO @EmployeeMatch (
            [EmployeeID],
            [SupervisorEmployeeID],
            [FirstName],
            [LastName],
            [Title],
            [Email],
            [Phone],
            [Active],
            [PersonID],
            [LinkedUserID]
        )
        SELECT
            emp.[ID],
            emp.[SupervisorID],
            emp.[FirstName],
            emp.[LastName],
            emp.[Title],
            NULLIF(LTRIM(RTRIM(emp.[Email])), N''),
            NULLIF(LTRIM(RTRIM(emp.[Phone])), N''),
            emp.[Active],
            COALESCE(userLinkedPerson.[ID], userDirectPerson.[ID], emailPerson.[ID]),
            matchedUser.[ID]
        FROM [${mjSchema}].[Employee] AS emp
        OUTER APPLY (
            SELECT TOP 1
                u.[ID],
                TRY_CAST(u.[LinkedEntityRecordID] AS UNIQUEIDENTIFIER) AS [LinkedPersonID],
                u.[LinkedEntityID]
            FROM [${mjSchema}].[User] AS u
            WHERE u.[EmployeeID] = emp.[ID]
            ORDER BY u.[IsActive] DESC, u.[__mj_CreatedAt] ASC
        ) AS matchedUser
        OUTER APPLY (
            SELECT TOP 1 p.[ID]
            FROM [${flyway:defaultSchema}].[Person] AS p
            WHERE matchedUser.[LinkedPersonID] IS NOT NULL
              AND p.[ID] = matchedUser.[LinkedPersonID]
              AND (
                  @PeopleEntityID IS NULL
                  OR matchedUser.[LinkedEntityID] = @PeopleEntityID
                  OR EXISTS (
                      SELECT 1
                      FROM [${mjSchema}].[Entity] AS subE
                      WHERE subE.[ID] = matchedUser.[LinkedEntityID]
                        AND subE.[ParentID] = @PeopleEntityID
                  )
              )
        ) AS userLinkedPerson
        OUTER APPLY (
            SELECT TOP 1 p.[ID]
            FROM [${flyway:defaultSchema}].[Person] AS p
            WHERE matchedUser.[ID] IS NOT NULL
              AND p.[LinkedUserID] = matchedUser.[ID]
        ) AS userDirectPerson
        OUTER APPLY (
            SELECT TOP 1 p.[ID]
            FROM [${flyway:defaultSchema}].[Person] AS p
            WHERE NULLIF(LTRIM(RTRIM(emp.[Email])), N'') IS NOT NULL
              AND LOWER(LTRIM(RTRIM(p.[Email]))) = LOWER(LTRIM(RTRIM(emp.[Email])))
            ORDER BY
                CASE WHEN p.[Status] = N'Active' THEN 0 ELSE 1 END,
                p.[__mj_CreatedAt] ASC
        ) AS emailPerson;

        -- Insert Person records for active employees that do not yet have a Person
        DECLARE @NewPeople TABLE (
            [EmployeeID] UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
            [PersonID] UNIQUEIDENTIFIER NOT NULL
        );

        INSERT INTO @NewPeople ([EmployeeID], [PersonID])
        SELECT
            m.[EmployeeID],
            NEWID()
        FROM @EmployeeMatch AS m
        WHERE m.[PersonID] IS NULL
          AND m.[Active] = 1;

        INSERT INTO [${flyway:defaultSchema}].[Person] (
            [ID],
            [FirstName],
            [LastName],
            [Title],
            [Email],
            [Phone],
            [LinkedUserID],
            [Status]
        )
        SELECT
            np.[PersonID],
            m.[FirstName],
            m.[LastName],
            m.[Title],
            m.[Email],
            m.[Phone],
            CASE
                WHEN m.[LinkedUserID] IS NOT NULL
                     AND NOT EXISTS (
                         SELECT 1
                         FROM [${flyway:defaultSchema}].[Person] AS existingByUser
                         WHERE existingByUser.[LinkedUserID] = m.[LinkedUserID]
                     )
                THEN m.[LinkedUserID]
                ELSE NULL
            END,
            N'Active'
        FROM @EmployeeMatch AS m
        INNER JOIN @NewPeople AS np
            ON np.[EmployeeID] = m.[EmployeeID];

        UPDATE m
        SET m.[PersonID] = np.[PersonID]
        FROM @EmployeeMatch AS m
        INNER JOIN @NewPeople AS np
            ON np.[EmployeeID] = m.[EmployeeID];

        -- Deduplicate by PersonID and resolve each Person's TargetSupervisorPersonID
        DECLARE @PersonSupervisorSync TABLE (
            [PersonID] UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
            [TargetSupervisorPersonID] UNIQUEIDENTIFIER NULL
        );

        ;WITH [RankedEmployeePerPerson] AS (
            SELECT
                m.[PersonID],
                CASE
                    WHEN sup.[PersonID] IS NOT NULL AND sup.[PersonID] <> m.[PersonID]
                        THEN sup.[PersonID]
                    ELSE NULL
                END AS [TargetSupervisorPersonID],
                ROW_NUMBER() OVER (
                    PARTITION BY m.[PersonID]
                    ORDER BY m.[Active] DESC, m.[EmployeeID] ASC
                ) AS [RowNum]
            FROM @EmployeeMatch AS m
            LEFT OUTER JOIN @EmployeeMatch AS sup
                ON sup.[EmployeeID] = m.[SupervisorEmployeeID]
            WHERE m.[PersonID] IS NOT NULL
        )
        INSERT INTO @PersonSupervisorSync ([PersonID], [TargetSupervisorPersonID])
        SELECT
            r.[PersonID],
            r.[TargetSupervisorPersonID]
        FROM [RankedEmployeePerPerson] AS r
        WHERE r.[RowNum] = 1;

        -- Update Person.SupervisorPersonID wherever it differs from the employee hierarchy
        UPDATE p
        SET p.[SupervisorPersonID] = s.[TargetSupervisorPersonID]
        FROM [${flyway:defaultSchema}].[Person] AS p
        INNER JOIN @PersonSupervisorSync AS s
            ON s.[PersonID] = p.[ID]
        WHERE (p.[SupervisorPersonID] IS NULL AND s.[TargetSupervisorPersonID] IS NOT NULL)
           OR (p.[SupervisorPersonID] IS NOT NULL AND s.[TargetSupervisorPersonID] IS NULL)
           OR (p.[SupervisorPersonID] <> s.[TargetSupervisorPersonID]);

        -- Close out outdated active 'Reports To' relationships for synced people
        UPDATE r
        SET r.[Status] = N'Ended',
            r.[EndDate] = COALESCE(r.[EndDate], @SyncDate)
        FROM [${flyway:defaultSchema}].[Relationship] AS r
        INNER JOIN @PersonSupervisorSync AS s
            ON s.[PersonID] = r.[FromPersonID]
        WHERE r.[RelationshipTypeID] = @ReportsToTypeID
          AND r.[Status] = N'Active'
          AND (
              s.[TargetSupervisorPersonID] IS NULL
              OR r.[ToPersonID] IS NULL
              OR r.[ToPersonID] <> s.[TargetSupervisorPersonID]
          );

        -- Insert new active 'Reports To' relationships when missing
        INSERT INTO [${flyway:defaultSchema}].[Relationship] (
            [ID],
            [RelationshipTypeID],
            [FromPersonID],
            [FromOrganizationID],
            [ToPersonID],
            [ToOrganizationID],
            [StartDate],
            [EndDate],
            [Status],
            [Notes]
        )
        SELECT
            NEWID(),
            @ReportsToTypeID,
            s.[PersonID],
            NULL,
            s.[TargetSupervisorPersonID],
            NULL,
            @SyncDate,
            NULL,
            N'Active',
            N'Synced from MJ: Employees supervisor hierarchy'
        FROM @PersonSupervisorSync AS s
        WHERE s.[TargetSupervisorPersonID] IS NOT NULL
          AND NOT EXISTS (
              SELECT 1
              FROM [${flyway:defaultSchema}].[Relationship] AS r
              WHERE r.[RelationshipTypeID] = @ReportsToTypeID
                AND r.[FromPersonID] = s.[PersonID]
                AND r.[ToPersonID] = s.[TargetSupervisorPersonID]
                AND r.[Status] = N'Active'
          );

        IF @StartedTransaction = 1 AND @@TRANCOUNT > 0
            COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @StartedTransaction = 1 AND @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        ELSE IF @@TRANCOUNT > 0 AND XACT_STATE() = -1
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[SyncEmployeesToPeople] TO [cdp_Developer], [cdp_Integration];
GO






















































-- =============================================================================
-- GENERATED BY MemberJunction CodeGen — DO NOT EDIT BY HAND
-- =============================================================================

/* SQL text to insert 1 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'd327403d-481d-4c07-9d8d-0c6628578b61' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPersonID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'd327403d-481d-4c07-9d8d-0c6628578b61',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPersonID',
            'Supervisor',
            'Optional self-referential foreign key to the Person record who directly supervises this person.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;
GO

/* Create Entity Relationship: MJ_BizApps_Common: People -> MJ_BizApps_Common: People (One To Many via SupervisorPersonID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '7e1cc753-8dc8-4583-98cc-d464615ef304' OR ([EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [RelatedEntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [RelatedEntityJoinField] = 'SupervisorPersonID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('7e1cc753-8dc8-4583-98cc-d464615ef304', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'SupervisorPersonID', 'One To Many', 1, 1, (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityRelationship] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'), GETUTCDATE(), GETUTCDATE())
   END;
GO

/* SQL text to update entity field related entity name field map for entity field ID D327403D-481D-4C07-9D8D-0C6628578B61 */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='D327403D-481D-4C07-9D8D-0C6628578B61', @RelatedEntityNameFieldMap='SupervisorPerson';
GO

/* Base View SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: vwPeopleGenerated
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: People
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Person
-----               PRIMARY KEY: ID
------------------------------------------------------------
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
GO
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPeople] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;

/* Refresh layered base view for MJ_BizApps_Common: People after its inner view changed */
EXEC sp_refreshview '${flyway:defaultSchema}.vwPeopleGenerated';
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'EXEC sp_refreshview ''${flyway:defaultSchema}.vwPeople'';';
END
GO

/* Base View Permissions SQL for MJ_BizApps_Common: People */
IF OBJECT_ID('[${flyway:defaultSchema}].[vwPeople]', 'V') IS NOT NULL
BEGIN
    EXEC sp_executesql N'REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwPeople] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwPeople] TO [cdp_UI], [cdp_Developer], [cdp_Integration]';
END;
GO

/* spCreate SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: spCreatePerson
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Person
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreatePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreatePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreatePerson]
    @ID uniqueidentifier = NULL,
    @FirstName nvarchar(100),
    @LastName nvarchar(100),
    @MiddleName_Clear bit = 0,
    @MiddleName nvarchar(100) = NULL,
    @Prefix_Clear bit = 0,
    @Prefix nvarchar(20) = NULL,
    @Suffix_Clear bit = 0,
    @Suffix nvarchar(20) = NULL,
    @PreferredName_Clear bit = 0,
    @PreferredName nvarchar(100) = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(200) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @DateOfBirth_Clear bit = 0,
    @DateOfBirth date = NULL,
    @Gender_Clear bit = 0,
    @Gender nvarchar(50) = NULL,
    @PhotoURL_Clear bit = 0,
    @PhotoURL nvarchar(MAX) = NULL,
    @Bio_Clear bit = 0,
    @Bio nvarchar(MAX) = NULL,
    @LinkedUserID_Clear bit = 0,
    @LinkedUserID uniqueidentifier = NULL,
    @Status nvarchar(50) = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @SupervisorPersonID_Clear bit = 0,
    @SupervisorPersonID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Person]
            (
                [ID],
                [FirstName],
                [LastName],
                [MiddleName],
                [Prefix],
                [Suffix],
                [PreferredName],
                [Title],
                [Email],
                [Phone],
                [DateOfBirth],
                [Gender],
                [PhotoURL],
                [Bio],
                [LinkedUserID],
                [Status],
                [SeniorityLevelID],
                [SupervisorPersonID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @FirstName,
                @LastName,
                CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, NULL) END,
                CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, NULL) END,
                CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, NULL) END,
                CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, NULL) END,
                CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, NULL) END,
                CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, NULL) END,
                CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, NULL) END,
                CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Person]
            (
                [FirstName],
                [LastName],
                [MiddleName],
                [Prefix],
                [Suffix],
                [PreferredName],
                [Title],
                [Email],
                [Phone],
                [DateOfBirth],
                [Gender],
                [PhotoURL],
                [Bio],
                [LinkedUserID],
                [Status],
                [SeniorityLevelID],
                [SupervisorPersonID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @FirstName,
                @LastName,
                CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, NULL) END,
                CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, NULL) END,
                CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, NULL) END,
                CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, NULL) END,
                CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, NULL) END,
                CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, NULL) END,
                CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, NULL) END,
                CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, NULL) END,
                CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, NULL) END,
                CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, NULL) END,
                CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, NULL) END,
                CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, NULL) END,
                ISNULL(@Status, 'Active'),
                CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, NULL) END,
                CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    SELECT * FROM [${flyway:defaultSchema}].[vwPeople] WHERE [ID] = (SELECT [ID] FROM @InsertedRow)
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreatePerson] TO [cdp_Developer], [cdp_Integration];
GO

/* spUpdate SQL for MJ_BizApps_Common: People */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: People
-- Item: spUpdatePerson
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Person
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdatePerson]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdatePerson];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdatePerson]
    @ID uniqueidentifier,
    @FirstName nvarchar(100) = NULL,
    @LastName nvarchar(100) = NULL,
    @MiddleName_Clear bit = 0,
    @MiddleName nvarchar(100) = NULL,
    @Prefix_Clear bit = 0,
    @Prefix nvarchar(20) = NULL,
    @Suffix_Clear bit = 0,
    @Suffix nvarchar(20) = NULL,
    @PreferredName_Clear bit = 0,
    @PreferredName nvarchar(100) = NULL,
    @Title_Clear bit = 0,
    @Title nvarchar(200) = NULL,
    @Email_Clear bit = 0,
    @Email nvarchar(255) = NULL,
    @Phone_Clear bit = 0,
    @Phone nvarchar(50) = NULL,
    @DateOfBirth_Clear bit = 0,
    @DateOfBirth date = NULL,
    @Gender_Clear bit = 0,
    @Gender nvarchar(50) = NULL,
    @PhotoURL_Clear bit = 0,
    @PhotoURL nvarchar(MAX) = NULL,
    @Bio_Clear bit = 0,
    @Bio nvarchar(MAX) = NULL,
    @LinkedUserID_Clear bit = 0,
    @LinkedUserID uniqueidentifier = NULL,
    @Status nvarchar(50) = NULL,
    @SeniorityLevelID_Clear bit = 0,
    @SeniorityLevelID uniqueidentifier = NULL,
    @SupervisorPersonID_Clear bit = 0,
    @SupervisorPersonID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Person]
    SET
        [FirstName] = ISNULL(@FirstName, [FirstName]),
        [LastName] = ISNULL(@LastName, [LastName]),
        [MiddleName] = CASE WHEN @MiddleName_Clear = 1 THEN NULL ELSE ISNULL(@MiddleName, [MiddleName]) END,
        [Prefix] = CASE WHEN @Prefix_Clear = 1 THEN NULL ELSE ISNULL(@Prefix, [Prefix]) END,
        [Suffix] = CASE WHEN @Suffix_Clear = 1 THEN NULL ELSE ISNULL(@Suffix, [Suffix]) END,
        [PreferredName] = CASE WHEN @PreferredName_Clear = 1 THEN NULL ELSE ISNULL(@PreferredName, [PreferredName]) END,
        [Title] = CASE WHEN @Title_Clear = 1 THEN NULL ELSE ISNULL(@Title, [Title]) END,
        [Email] = CASE WHEN @Email_Clear = 1 THEN NULL ELSE ISNULL(@Email, [Email]) END,
        [Phone] = CASE WHEN @Phone_Clear = 1 THEN NULL ELSE ISNULL(@Phone, [Phone]) END,
        [DateOfBirth] = CASE WHEN @DateOfBirth_Clear = 1 THEN NULL ELSE ISNULL(@DateOfBirth, [DateOfBirth]) END,
        [Gender] = CASE WHEN @Gender_Clear = 1 THEN NULL ELSE ISNULL(@Gender, [Gender]) END,
        [PhotoURL] = CASE WHEN @PhotoURL_Clear = 1 THEN NULL ELSE ISNULL(@PhotoURL, [PhotoURL]) END,
        [Bio] = CASE WHEN @Bio_Clear = 1 THEN NULL ELSE ISNULL(@Bio, [Bio]) END,
        [LinkedUserID] = CASE WHEN @LinkedUserID_Clear = 1 THEN NULL ELSE ISNULL(@LinkedUserID, [LinkedUserID]) END,
        [Status] = ISNULL(@Status, [Status]),
        [SeniorityLevelID] = CASE WHEN @SeniorityLevelID_Clear = 1 THEN NULL ELSE ISNULL(@SeniorityLevelID, [SeniorityLevelID]) END,
        [SupervisorPersonID] = CASE WHEN @SupervisorPersonID_Clear = 1 THEN NULL ELSE ISNULL(@SupervisorPersonID, [SupervisorPersonID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwPeople] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwPeople]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdatePerson] TO [cdp_Developer], [cdp_Integration];
GO

/* SQL text to insert 1 new virtual entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '915fd715-b7e6-429a-928f-2421706467f5' OR (EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND Name = 'SupervisorPerson')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '915fd715-b7e6-429a-928f-2421706467f5',
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', -- Entity: MJ_BizApps_Common: People
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'),
            'SupervisorPerson',
            'Supervisor Name',
            NULL,
            'nvarchar',
            250,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;
GO

-- UPDATE Entity Field Category Info MJ_BizApps_Common: People.SupervisorPersonID
UPDATE [${mjSchema}].[EntityField]
SET
   Category = 'Professional and Profile',
   GeneratedFormSection = 'Category',
   DisplayName = 'Supervisor'
WHERE
   ID = 'D327403D-481D-4C07-9D8D-0C6628578B61';

-- UPDATE Entity Field Category Info MJ_BizApps_Common: People.SupervisorPerson
UPDATE [${mjSchema}].[EntityField]
SET
   Category = 'Professional and Profile',
   GeneratedFormSection = 'Category',
   DisplayName = 'Supervisor Name'
WHERE
   ID = '915FD715-B7E6-429A-928F-2421706467F5';
GO

-- ---- People field permissions: MJ snapshot rule on this host's permissions ----
-- 7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F is MJ_BizApps_Common: People.
;WITH RoleVerbs AS (
    SELECT ep.RoleID,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') <> N'Deny' AND ep.CanRead   = 1 THEN 1 ELSE 0 END) AS AllowRead,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') <> N'Deny' AND ep.CanUpdate = 1 THEN 1 ELSE 0 END) AS AllowUpdate,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') <> N'Deny' AND ep.CanCreate = 1 THEN 1 ELSE 0 END) AS AllowCreate,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') =  N'Deny' AND ep.CanRead   = 1 THEN 1 ELSE 0 END) AS DenyRead,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') =  N'Deny' AND ep.CanUpdate = 1 THEN 1 ELSE 0 END) AS DenyUpdate,
           MAX(CASE WHEN ISNULL(LTRIM(RTRIM(ep.[Type])), N'Allow') =  N'Deny' AND ep.CanCreate = 1 THEN 1 ELSE 0 END) AS DenyCreate
    FROM [${mjSchema}].[EntityPermission] ep
    WHERE ep.EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
    GROUP BY ep.RoleID
),
RoleAccess AS (
    SELECT RoleID,
           CASE WHEN AllowUpdate = 1 AND DenyUpdate = 0 THEN 1 ELSE 0 END AS RoleCanUpdate,
           CASE WHEN AllowCreate = 1 AND DenyCreate = 0 THEN 1 ELSE 0 END AS RoleCanCreate
    FROM RoleVerbs
    WHERE AllowRead = 1 AND DenyRead = 0
)
INSERT INTO [${mjSchema}].[EntityFieldPermission] (EntityFieldID, RoleID, ReadAccess, UpdateAccess, CreateAccess)
SELECT ef.ID,
       ra.RoleID,
       N'Allow',
       CASE WHEN ef.AllowUpdateAPI = 1 AND ra.RoleCanUpdate = 1 THEN N'Allow' ELSE N'No Access' END,
       CASE WHEN ef.AllowUpdateAPI = 1 AND ra.RoleCanCreate = 1 THEN N'Allow' ELSE N'No Access' END
FROM [${mjSchema}].[EntityField] ef
CROSS JOIN RoleAccess ra
WHERE ef.EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
  AND ef.IsPrimaryKey = 0
  AND ef.IsSoftPrimaryKey = 0
  AND LEFT(ef.Name, 5) <> N'__mj_'
  AND NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityFieldPermission] x
      WHERE x.EntityFieldID = ef.ID AND x.RoleID = ra.RoleID
  );
GO

-- =============================================================================
-- Section 2: Activity ArtifactID (from V202611261245__v6.3.x__Activity_ArtifactID)
-- =============================================================================

-- =============================================================================
-- Migration: V202611261245__v6.3.x__Activity_ArtifactID.sql
-- Description: Add nullable Activity.ArtifactID foreign key referencing
--              [__mj].[Artifact]([ID]) with a filtered nonclustered index
--              (WHERE [ArtifactID] IS NOT NULL) so Common.Activity remains a
--              fast Category B hybrid spine (ArtifactID stays NULL for quick
--              notes, calls, meetings, and emails; populated only on opt-in
--              MJ Doc link/expansion). Never drops, renames, or narrows
--              Description, Details, or any existing column.
-- =============================================================================

ALTER TABLE [${flyway:defaultSchema}].[Activity]
    ADD [ArtifactID] UNIQUEIDENTIFIER NULL;
GO

ALTER TABLE [${flyway:defaultSchema}].[Activity]
    ADD CONSTRAINT [FK_Activity_Artifact]
        FOREIGN KEY ([ArtifactID]) REFERENCES [${mjSchema}].[Artifact]([ID]);
GO

CREATE NONCLUSTERED INDEX [IDX_AUTO_MJ_FKEY_Activity_ArtifactID]
    ON [${flyway:defaultSchema}].[Activity] ([ArtifactID])
    WHERE [ArtifactID] IS NOT NULL;
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Activity',
    @level2type = N'COLUMN', @level2name = N'ArtifactID';
GO























































-- =============================================================================
-- GENERATED BY MemberJunction CodeGen — DO NOT EDIT BY HAND
-- =============================================================================

/* SQL text to insert 1 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'c5fc4267-5216-4260-9252-7a3469109cff' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'ArtifactID')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            'c5fc4267-5216-4260-9252-7a3469109cff',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'ArtifactID',
            'Artifact ID',
            'Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc.',
            'uniqueidentifier',
            16,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
            0,
            'F48D2341-8667-40BB-BCA8-87D7F80E16CD',
            'ID',
            0,
            0,
            1,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;
GO

/* Create Entity Relationship: MJ: Artifacts -> MJ_BizApps_Common: Activities (One To Many via ArtifactID) */
   IF NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityRelationship] WHERE [ID] = '4a953b15-558e-485c-998c-8b3ea5c3868e' OR ([EntityID] = 'F48D2341-8667-40BB-BCA8-87D7F80E16CD' AND [RelatedEntityID] = '72E55425-8822-4E70-A075-116219CA5A5D' AND [RelatedEntityJoinField] = 'ArtifactID')
   )
   BEGIN
      INSERT INTO [${mjSchema}].[EntityRelationship] ([ID], [EntityID], [RelatedEntityID], [RelatedEntityJoinField], [Type], [BundleInAPI], [DisplayInForm], [Sequence], [__mj_CreatedAt], [__mj_UpdatedAt])
                    VALUES ('4a953b15-558e-485c-998c-8b3ea5c3868e', 'F48D2341-8667-40BB-BCA8-87D7F80E16CD', '72E55425-8822-4E70-A075-116219CA5A5D', 'ArtifactID', 'One To Many', 1, 1, 6, GETUTCDATE(), GETUTCDATE())
   END;

/* SQL text to update entity field related entity name field map for entity field ID C5FC4267-5216-4260-9252-7A3469109CFF */
EXEC [${mjSchema}].[spUpdateEntityFieldRelatedEntityNameFieldMap] @EntityFieldID='C5FC4267-5216-4260-9252-7A3469109CFF', @RelatedEntityNameFieldMap='Artifact';
GO

/* Base View SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: vwActivities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activities
-----               SCHEMA:      ${flyway:defaultSchema}
-----               BASE TABLE:  Activity
-----               PRIMARY KEY: ID
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[vwActivities]', 'V') IS NOT NULL
    DROP VIEW [${flyway:defaultSchema}].[vwActivities];
GO

CREATE VIEW [${flyway:defaultSchema}].[vwActivities]
AS
SELECT
    a.*,
    mjBizAppsCommonActivityType_ActivityTypeID.[Name] AS [ActivityType],
    mjBizAppsCommonActivity_ParentActivityID.[Title] AS [ParentActivity],
    MJUser_LoggedByUserID.[Name] AS [LoggedByUser],
    mjBizAppsCommonAddress_AddressID.[DisplayName] AS [Address],
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[Name] AS [ActivitySyncConnection],
    MJArtifact_ArtifactID.[Name] AS [Artifact],
    hier_ParentActivityID.RootID AS [RootParentActivityID],
    hier_ParentActivityID.Depth AS [ParentActivityIDDepth],
    hier_ParentActivityID.Path AS [ParentActivityIDPath],
    hier_ParentActivityID.IsLeaf AS [ParentActivityIDIsLeaf],
    hier_ParentActivityID.ChildCount AS [ParentActivityIDChildCount]
FROM
    [${flyway:defaultSchema}].[Activity] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivityType] AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    [a].[ActivityTypeID] = mjBizAppsCommonActivityType_ActivityTypeID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ParentActivityID
  ON
    [a].[ParentActivityID] = mjBizAppsCommonActivity_ParentActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[User] AS MJUser_LoggedByUserID
  ON
    [a].[LoggedByUserID] = MJUser_LoggedByUserID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Address] AS mjBizAppsCommonAddress_AddressID
  ON
    [a].[AddressID] = mjBizAppsCommonAddress_AddressID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncConnection] AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    [a].[ActivitySyncConnectionID] = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[Artifact] AS MJArtifact_ArtifactID
  ON
    [a].[ArtifactID] = MJArtifact_ArtifactID.[ID]
OUTER APPLY
    [${flyway:defaultSchema}].[fnActivityParentActivityID_GetHierarchyMeta]([a].[ID], [a].[ParentActivityID]) AS hier_ParentActivityID
GO
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* Base View Permissions SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: Permissions for vwActivities
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Developer]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_Integration]
REVOKE SELECT ON [${flyway:defaultSchema}].[vwActivities] FROM [cdp_UI]
GRANT SELECT ON [${flyway:defaultSchema}].[vwActivities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spCreateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- CREATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spCreateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spCreateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spCreateActivity]
    @ID uniqueidentifier = NULL,
    @ActivityTypeID uniqueidentifier,
    @StartedAt datetimeoffset,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500),
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20),
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
        -- User provided a value, use it
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ID],
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID,
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END
            )
    END
    ELSE
    BEGIN
        -- No value provided, let database use its default (e.g., NEWSEQUENTIALID())
        INSERT INTO [${flyway:defaultSchema}].[Activity]
            (
                [ActivityTypeID],
                [StartedAt],
                [EndedAt],
                [Title],
                [Description],
                [Direction],
                [Status],
                [Outcome],
                [Visibility],
                [Source],
                [SourceSystem],
                [ExternalID],
                [ExternalThreadID],
                [ParentActivityID],
                [LoggedByUserID],
                [Location],
                [AddressID],
                [ActivitySyncConnectionID],
                [Details],
                [SentimentScore],
                [ArtifactID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivityTypeID,
                @StartedAt,
                CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, NULL) END,
                @Title,
                CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, NULL) END,
                @Direction,
                ISNULL(@Status, 'Logged'),
                CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, NULL) END,
                ISNULL(@Visibility, 'Internal'),
                ISNULL(@Source, 'Manual'),
                CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, NULL) END,
                CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, NULL) END,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, NULL) END,
                @LoggedByUserID,
                CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, NULL) END,
                CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, NULL) END,
                CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, NULL) END,
                CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, NULL) END,
                CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, NULL) END,
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END
            )
    END
    -- return the new record from the base view, which might have some calculated fields
    SELECT * FROM [${flyway:defaultSchema}].[vwActivities] WHERE [ID] = (SELECT [ID] FROM @InsertedRow)
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spCreate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];

/* spUpdate SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spUpdateActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- UPDATE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spUpdateActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity]
    @ID uniqueidentifier,
    @ActivityTypeID uniqueidentifier = NULL,
    @StartedAt datetimeoffset = NULL,
    @EndedAt_Clear bit = 0,
    @EndedAt datetimeoffset = NULL,
    @Title nvarchar(500) = NULL,
    @Description_Clear bit = 0,
    @Description nvarchar(MAX) = NULL,
    @Direction nvarchar(20) = NULL,
    @Status nvarchar(20) = NULL,
    @Outcome_Clear bit = 0,
    @Outcome nvarchar(40) = NULL,
    @Visibility nvarchar(20) = NULL,
    @Source nvarchar(20) = NULL,
    @SourceSystem_Clear bit = 0,
    @SourceSystem nvarchar(80) = NULL,
    @ExternalID_Clear bit = 0,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @ParentActivityID_Clear bit = 0,
    @ParentActivityID uniqueidentifier = NULL,
    @LoggedByUserID uniqueidentifier = NULL,
    @Location_Clear bit = 0,
    @Location nvarchar(500) = NULL,
    @AddressID_Clear bit = 0,
    @AddressID uniqueidentifier = NULL,
    @ActivitySyncConnectionID_Clear bit = 0,
    @ActivitySyncConnectionID uniqueidentifier = NULL,
    @Details_Clear bit = 0,
    @Details nvarchar(MAX) = NULL,
    @SentimentScore_Clear bit = 0,
    @SentimentScore decimal(4, 3) = NULL,
    @ArtifactID_Clear bit = 0,
    @ArtifactID uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE
        [${flyway:defaultSchema}].[Activity]
    SET
        [ActivityTypeID] = ISNULL(@ActivityTypeID, [ActivityTypeID]),
        [StartedAt] = ISNULL(@StartedAt, [StartedAt]),
        [EndedAt] = CASE WHEN @EndedAt_Clear = 1 THEN NULL ELSE ISNULL(@EndedAt, [EndedAt]) END,
        [Title] = ISNULL(@Title, [Title]),
        [Description] = CASE WHEN @Description_Clear = 1 THEN NULL ELSE ISNULL(@Description, [Description]) END,
        [Direction] = ISNULL(@Direction, [Direction]),
        [Status] = ISNULL(@Status, [Status]),
        [Outcome] = CASE WHEN @Outcome_Clear = 1 THEN NULL ELSE ISNULL(@Outcome, [Outcome]) END,
        [Visibility] = ISNULL(@Visibility, [Visibility]),
        [Source] = ISNULL(@Source, [Source]),
        [SourceSystem] = CASE WHEN @SourceSystem_Clear = 1 THEN NULL ELSE ISNULL(@SourceSystem, [SourceSystem]) END,
        [ExternalID] = CASE WHEN @ExternalID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalID, [ExternalID]) END,
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [ParentActivityID] = CASE WHEN @ParentActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ParentActivityID, [ParentActivityID]) END,
        [LoggedByUserID] = ISNULL(@LoggedByUserID, [LoggedByUserID]),
        [Location] = CASE WHEN @Location_Clear = 1 THEN NULL ELSE ISNULL(@Location, [Location]) END,
        [AddressID] = CASE WHEN @AddressID_Clear = 1 THEN NULL ELSE ISNULL(@AddressID, [AddressID]) END,
        [ActivitySyncConnectionID] = CASE WHEN @ActivitySyncConnectionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncConnectionID, [ActivitySyncConnectionID]) END,
        [Details] = CASE WHEN @Details_Clear = 1 THEN NULL ELSE ISNULL(@Details, [Details]) END,
        [SentimentScore] = CASE WHEN @SentimentScore_Clear = 1 THEN NULL ELSE ISNULL(@SentimentScore, [SentimentScore]) END,
        [ArtifactID] = CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, [ArtifactID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    -- Check if the update was successful
    IF @@ROWCOUNT = 0
        -- Nothing was updated, return no rows, but column structure from base view intact, semantically correct this way.
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivities] WHERE 1=0
    ELSE
        -- Return the updated record so the caller can see the updated values and any calculated fields
        SELECT
                                        *
                                    FROM
                                        [${flyway:defaultSchema}].[vwActivities]
                                    WHERE
                                        [ID] = @ID
                                    
END
GO

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration]
GO

------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the Activity table
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[trgUpdateActivity]', 'TR') IS NOT NULL
    DROP TRIGGER [${flyway:defaultSchema}].[trgUpdateActivity];
GO
CREATE TRIGGER [${flyway:defaultSchema}].trgUpdateActivity
ON [${flyway:defaultSchema}].[Activity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE([__mj_UpdatedAt])
    BEGIN
        UPDATE
            [${flyway:defaultSchema}].[Activity]
        SET
            __mj_UpdatedAt = GETUTCDATE()
        FROM
            [${flyway:defaultSchema}].[Activity] AS _organicTable
        INNER JOIN
            INSERTED AS I ON
            _organicTable.[ID] = I.[ID];
    END
END;
GO

/* spUpdate Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration];

/* spDelete SQL for MJ_BizApps_Common: Activities */
-----------------------------------------------------------------
-- SQL Code Generation
-- Entity: MJ_BizApps_Common: Activities
-- Item: spDeleteActivity
--
-- This was generated by the MemberJunction CodeGen tool.
-- This file should NOT be edited by hand.
-----------------------------------------------------------------

------------------------------------------------------------
----- DELETE PROCEDURE FOR Activity
------------------------------------------------------------
IF OBJECT_ID('[${flyway:defaultSchema}].[spDeleteActivity]', 'P') IS NOT NULL
    DROP PROCEDURE [${flyway:defaultSchema}].[spDeleteActivity];
GO

CREATE PROCEDURE [${flyway:defaultSchema}].[spDeleteActivity]
    @ID uniqueidentifier
AS
BEGIN
    SET NOCOUNT ON;

    DELETE FROM
        [${flyway:defaultSchema}].[Activity]
    WHERE
        [ID] = @ID


    -- Check if the delete was successful
    IF @@ROWCOUNT = 0
        SELECT NULL AS [ID] -- Return NULL for all primary key fields to indicate no record was deleted
    ELSE
        SELECT @ID AS [ID] -- Return the primary key values to indicate we successfully deleted the record
END
GO
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] TO [cdp_Developer], [cdp_Integration];

/* spDelete Permissions for MJ_BizApps_Common: Activities */

REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Developer]
REVOKE EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] FROM [cdp_Integration]
GRANT EXECUTE ON [${flyway:defaultSchema}].[spDeleteActivity] TO [cdp_Developer], [cdp_Integration];
GO

/* SQL text to insert 1 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '0f6231a0-d75a-4e7d-8126-9b1392f7dc2a' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'Artifact')) BEGIN
         INSERT INTO [${mjSchema}].[EntityField]
         (
            [ID],
            [EntityID],
            [Sequence],
            [Name],
            [DisplayName],
            [Description],
            [Type],
            [Length],
            [Precision],
            [Scale],
            [AllowsNull],
            [DefaultValue],
            [AutoIncrement],
            [AllowUpdateAPI],
            [IsVirtual],
            [IsComputed],
            [RelatedEntityID],
            [RelatedEntityFieldName],
            [IsNameField],
            [IncludeInUserSearchAPI],
            [IncludeRelatedEntityNameFieldInBaseView],
            [DefaultInView],
            [IsPrimaryKey],
            [IsUnique],
            [RelatedEntityDisplayType],
            [__mj_CreatedAt],
            [__mj_UpdatedAt]
         )
         VALUES
         (
            '0f6231a0-d75a-4e7d-8126-9b1392f7dc2a',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'Artifact',
            'Artifact',
            NULL,
            'nvarchar',
            510,
            0,
            0,
            1,
            NULL,
            0,
            0,
            1,
            0,
            NULL,
            NULL,
            0,
            0,
            0,
            0,
            0,
            0,
            'Search',
            GETUTCDATE(),
            GETUTCDATE()
         )
      END;
GO

-- =============================================================================
-- Section 3: RecordAccess Common Closures, Projections, and RLS (from V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS)
-- =============================================================================

-- =============================================================================
-- Migration: V202612080900__v6.3.x__RecordAccess_Common_Closures_Projections_And_RLS.sql
-- Slice 5A: bizapps-common Record Access Framework Adoption
-- =============================================================================
-- Plan: plans/mj-core-record-access-framework.md (Section 6.4 & Section 7 Slice 5)
--
-- Scope:
--   1. Least-privilege SELECT grants for [mj_rls_trigger_exec] on Common source tables.
--   2. Persisted computed [RecordUUID] column + filtered index on [ActivityLink]
--      matching MJ Core CompositeKey ('ID|<uuid>' + raw UUID) extraction.
--   3. Cycle-safe, deadlock-free hierarchy closure triggers into __mj.RecordHierarchyClosure:
--        - Person.SupervisorPersonID  (Scope = 'Reporting',   MaxDepth = 32)
--        - Organization.ParentID      (Scope = 'Membership',  MaxDepth = 32)
--        - Activity.ParentActivityID  (Scope = 'Containment', Visibility <> 'Private', MaxDepth = 32)
--   4. User <-> Person <-> Organization PrincipalGroupMember projection triggers:
--        - Person.LinkedUserID -> PrincipalType = 'Person' ('Reporting', TierLevel = 0)
--        - Relationship (Person <-> Organization) -> PrincipalType = 'Organization' ('Membership', TierLevel = 1)
--        - Organization.LinkedCompanyID <-> Employee -> PrincipalType = 'Organization' ('Membership', TierLevel = 1)
--   5. Tier-1 EntityAccessPolicy grant projection trigger on Activity.LoggedByUserID
--      -> __mj.RecordAccessGrant (SourceKind = 'Owner', InheritUpHierarchy = 1, PropagatesToLinked = 0).
--   6. Atomic transaction: idempotent closure, PrincipalGroupMember, and RecordAccessGrant
--      backfill followed immediately by flipping Entity.RecordAccessModel = 'RecordGrant'
--      (and HasContainmentClosure = 1 on Activities).
--   7. Mark vwPersonReportingChain as retired from RLS (retained for legacy reporting only).
-- =============================================================================

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- -----------------------------------------------------------------------------
-- 1. Least-privilege SELECT grants for [mj_rls_trigger_exec]
-- -----------------------------------------------------------------------------
IF DATABASE_PRINCIPAL_ID(N'mj_rls_trigger_exec') IS NOT NULL
BEGIN
    GRANT SELECT ON [${flyway:defaultSchema}].[Person] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${flyway:defaultSchema}].[Organization] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${flyway:defaultSchema}].[Relationship] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${flyway:defaultSchema}].[RelationshipType] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${flyway:defaultSchema}].[Activity] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${flyway:defaultSchema}].[ActivityLink] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${mjSchema}].[User] TO [mj_rls_trigger_exec];
    GRANT SELECT ON [${mjSchema}].[Employee] TO [mj_rls_trigger_exec];
END;
GO

-- -----------------------------------------------------------------------------
-- 2. Persisted computed [RecordUUID] + filtered index on [ActivityLink]
-- -----------------------------------------------------------------------------
IF NOT EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'[${flyway:defaultSchema}].[ActivityLink]')
      AND name = N'RecordUUID'
)
BEGIN
    ALTER TABLE [${flyway:defaultSchema}].[ActivityLink]
        ADD [RecordUUID] AS TRY_CONVERT(
            UNIQUEIDENTIFIER,
            CASE
                WHEN LEN(LTRIM(RTRIM([RecordID]))) = 39
                 AND UPPER(LEFT(LTRIM(RTRIM([RecordID])), 3)) = N'ID|'
                    THEN SUBSTRING(LTRIM(RTRIM([RecordID])), 4, 36)
                WHEN LEN(LTRIM(RTRIM([RecordID]))) = 36
                    THEN LTRIM(RTRIM([RecordID]))
                ELSE NULL
            END
        ) PERSISTED;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'[${flyway:defaultSchema}].[ActivityLink]')
      AND name = N'IDX_ActivityLink_EntityID_RecordUUID'
)
BEGIN
    CREATE NONCLUSTERED INDEX [IDX_ActivityLink_EntityID_RecordUUID]
        ON [${flyway:defaultSchema}].[ActivityLink] ([EntityID], [RecordUUID])
        INCLUDE ([ActivityID], [Role])
        WHERE [EntityID] IS NOT NULL;
END;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.fn_listextendedproperty(
        N'MS_Description',
        N'SCHEMA', N'${flyway:defaultSchema}',
        N'TABLE', N'ActivityLink',
        N'COLUMN', N'RecordUUID'
    )
)
BEGIN
    EXEC sp_addextendedproperty
        @name = N'MS_Description',
        @value = N'Persisted computed UUID extracted deterministically from RecordID (raw UUID or ''ID|<uuid>'' CompositeKey format) for indexed RecordAccessGrant RLS seeks.',
        @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
        @level1type = N'TABLE', @level1name = N'ActivityLink',
        @level2type = N'COLUMN', @level2name = N'RecordUUID';
END;
GO

IF OBJECT_ID(N'[${flyway:defaultSchema}].[vwActivityLinks]', N'V') IS NOT NULL
BEGIN
    EXEC sp_refreshview N'[${flyway:defaultSchema}].[vwActivityLinks]';
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityField]
    WHERE [ID] = '4ed775e0-cc02-4bff-b76c-0d1caae2ee53'
       OR ([EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894' AND [Name] = N'RecordUUID')
)
BEGIN
    INSERT INTO [${mjSchema}].[EntityField]
    ([ID], [EntityID], [Sequence], [Name], [DisplayName], [Description], [Type], [Length], [Precision], [Scale],
     [AllowsNull], [DefaultValue], [AutoIncrement], [AllowUpdateAPI], [IsVirtual], [IsComputed],
     [RelatedEntityID], [RelatedEntityFieldName], [IsNameField], [IncludeInUserSearchAPI],
     [IncludeRelatedEntityNameFieldInBaseView], [DefaultInView], [IsPrimaryKey], [IsUnique],
     [RelatedEntityDisplayType], [__mj_CreatedAt], [__mj_UpdatedAt])
    VALUES
    ('4ed775e0-cc02-4bff-b76c-0d1caae2ee53', '9C48DF77-E4A1-4ADB-AABF-916F5798B894',
     (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894'),
     N'RecordUUID', N'Record UUID',
     N'Persisted computed UUID extracted deterministically from RecordID (raw UUID or ''ID|<uuid>'' CompositeKey format) for indexed RecordAccessGrant RLS seeks.',
     N'uniqueidentifier', 16, 0, 0, 1, NULL, 0, 0, 1, 1, NULL, NULL, 0, 0, 0, 0, 0, 0, N'Search', GETUTCDATE(), GETUTCDATE());
END;
GO

-- -----------------------------------------------------------------------------
-- 3a. Hierarchy closure trigger: Person.SupervisorPersonID ('Reporting')
--     EntityID = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgPerson_SupervisorPersonID_HierarchyClosure]
ON [${flyway:defaultSchema}].[Person]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = i.[SupervisorPersonID])
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: People (SupervisorPersonID): a record cannot be its own ancestor.', 1;

    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    IF @IsUpdate = 1
    BEGIN
        IF NOT UPDATE([SupervisorPersonID])
            RETURN;
    END;

    DECLARE @LockRes INT;
    EXEC @LockRes = sp_getapplock
        @Resource = N'MJ_RHC:7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F:Reporting',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 30000;
    IF @LockRes < 0
        THROW 50002, N'Failed to acquire hierarchy closure lock for MJ_BizApps_Common: People (SupervisorPersonID).', 1;

    IF @IsUpdate = 1
    BEGIN
        IF NOT EXISTS (
            SELECT 1
            FROM inserted AS i
            INNER JOIN deleted AS d ON i.[ID] = d.[ID]
            WHERE i.[SupervisorPersonID] <> d.[SupervisorPersonID]
               OR (i.[SupervisorPersonID] IS NULL AND d.[SupervisorPersonID] IS NOT NULL)
               OR (i.[SupervisorPersonID] IS NOT NULL AND d.[SupervisorPersonID] IS NULL)
        )
            RETURN;
    END;

    DECLARE @DeletedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    DECLARE @InsertedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @MovedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @Reattach TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    INSERT INTO @DeletedIds (ID)
    SELECT d.[ID] FROM deleted AS d
    WHERE NOT EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = d.[ID]);

    INSERT INTO @InsertedIds (ID, NewParentID)
    SELECT i.[ID], i.[SupervisorPersonID] FROM inserted AS i
    WHERE NOT EXISTS (SELECT 1 FROM deleted AS d WHERE d.[ID] = i.[ID]);

    INSERT INTO @MovedIds (ID, NewParentID)
    SELECT i.[ID], i.[SupervisorPersonID]
    FROM inserted AS i
    INNER JOIN deleted AS d ON i.[ID] = d.[ID]
    WHERE i.[SupervisorPersonID] <> d.[SupervisorPersonID]
       OR (i.[SupervisorPersonID] IS NULL AND d.[SupervisorPersonID] IS NOT NULL)
       OR (i.[SupervisorPersonID] IS NOT NULL AND d.[SupervisorPersonID] IS NULL);

    INSERT INTO @Reattach (ChildID, NewParentID)
    SELECT [ID], [NewParentID] FROM @InsertedIds WHERE [NewParentID] IS NOT NULL
    UNION ALL
    SELECT [ID], [NewParentID] FROM @MovedIds WHERE [NewParentID] IS NOT NULL;

    IF EXISTS (SELECT 1 FROM @Reattach WHERE ChildID = NewParentID)
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: People (SupervisorPersonID): a record cannot be its own ancestor.', 1;

    IF EXISTS (SELECT 1 FROM @DeletedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
          AND rhc.[InheritanceScope] = N'Reporting'
          AND (
              EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[AncestorUUID])
              OR EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[DescendantUUID])
          );
    END;

    IF EXISTS (SELECT 1 FROM @MovedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
          AND rhc.[InheritanceScope] = N'Reporting'
          AND rhc.[Depth] > 0
          AND EXISTS (
              SELECT 1
              FROM @MovedIds AS m
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS up
                  ON up.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
                 AND up.[InheritanceScope] = N'Reporting'
                 AND up.[DescendantUUID] = m.ID
                 AND up.[AncestorUUID] = rhc.[AncestorUUID]
                 AND up.[Depth] > 0
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dn
                  ON dn.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
                 AND dn.[InheritanceScope] = N'Reporting'
                 AND dn.[AncestorUUID] = m.ID
                 AND dn.[DescendantUUID] = rhc.[DescendantUUID]
          );
    END;

    IF EXISTS (SELECT 1 FROM @InsertedIds)
    BEGIN
        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            ins.ID,
            ins.ID,
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            0,
            N'Reporting'
        FROM @InsertedIds AS ins
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
              AND ex.[InheritanceScope] = N'Reporting'
              AND ex.[AncestorKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
              AND ex.[DescendantKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
        );
    END;

    DECLARE @Wave TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    WHILE EXISTS (SELECT 1 FROM @Reattach)
    BEGIN
        DELETE FROM @Wave;

        INSERT INTO @Wave (ChildID, NewParentID)
        SELECT r.ChildID, r.NewParentID
        FROM @Reattach AS r
        WHERE NOT EXISTS (SELECT 1 FROM @Reattach AS r2 WHERE r2.ChildID = r.NewParentID);

        IF NOT EXISTS (SELECT 1 FROM @Wave)
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: People (SupervisorPersonID): cyclic parent chain.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS ex
                ON ex.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
               AND ex.[InheritanceScope] = N'Reporting'
               AND ex.[AncestorUUID] = w.ChildID
               AND ex.[DescendantUUID] = w.NewParentID
        )
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: People (SupervisorPersonID): target parent is within subtree.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
                ON anc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
               AND anc.[InheritanceScope] = N'Reporting'
               AND anc.[DescendantUUID] = w.NewParentID
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
                ON dsc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
               AND dsc.[InheritanceScope] = N'Reporting'
               AND dsc.[AncestorUUID] = w.ChildID
            WHERE anc.[Depth] + 1 + dsc.[Depth] > 32
        )
            THROW 50001, N'Hierarchy maximum depth (32) exceeded in MJ_BizApps_Common: People (SupervisorPersonID).', 1;

        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            anc.[AncestorUUID],
            dsc.[DescendantUUID],
            anc.[AncestorKey],
            dsc.[DescendantKey],
            MIN(anc.[Depth] + 1 + dsc.[Depth]),
            N'Reporting'
        FROM @Wave AS w
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
            ON anc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
           AND anc.[InheritanceScope] = N'Reporting'
           AND anc.[DescendantUUID] = w.NewParentID
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
            ON dsc.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
           AND dsc.[InheritanceScope] = N'Reporting'
           AND dsc.[AncestorUUID] = w.ChildID
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
              AND ex.[InheritanceScope] = N'Reporting'
              AND ex.[AncestorKey] = anc.[AncestorKey]
              AND ex.[DescendantKey] = dsc.[DescendantKey]
        )
        GROUP BY anc.[AncestorUUID], dsc.[DescendantUUID], anc.[AncestorKey], dsc.[DescendantKey];

        DELETE r FROM @Reattach AS r INNER JOIN @Wave AS w ON w.ChildID = r.ChildID;
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 3b. Hierarchy closure trigger: Organization.ParentID ('Membership')
--     EntityID = 'C70448F9-9792-41D7-A82C-784B66429D54'
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgOrganization_ParentID_HierarchyClosure]
ON [${flyway:defaultSchema}].[Organization]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = i.[ParentID])
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Organizations (ParentID): a record cannot be its own ancestor.', 1;

    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    IF @IsUpdate = 1
    BEGIN
        IF NOT UPDATE([ParentID])
            RETURN;
    END;

    DECLARE @LockRes INT;
    EXEC @LockRes = sp_getapplock
        @Resource = N'MJ_RHC:C70448F9-9792-41D7-A82C-784B66429D54:Membership',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 30000;
    IF @LockRes < 0
        THROW 50002, N'Failed to acquire hierarchy closure lock for MJ_BizApps_Common: Organizations (ParentID).', 1;

    IF @IsUpdate = 1
    BEGIN
        IF NOT EXISTS (
            SELECT 1
            FROM inserted AS i
            INNER JOIN deleted AS d ON i.[ID] = d.[ID]
            WHERE i.[ParentID] <> d.[ParentID]
               OR (i.[ParentID] IS NULL AND d.[ParentID] IS NOT NULL)
               OR (i.[ParentID] IS NOT NULL AND d.[ParentID] IS NULL)
        )
            RETURN;
    END;

    DECLARE @DeletedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    DECLARE @InsertedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @MovedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @Reattach TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    INSERT INTO @DeletedIds (ID)
    SELECT d.[ID] FROM deleted AS d
    WHERE NOT EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = d.[ID]);

    INSERT INTO @InsertedIds (ID, NewParentID)
    SELECT i.[ID], i.[ParentID] FROM inserted AS i
    WHERE NOT EXISTS (SELECT 1 FROM deleted AS d WHERE d.[ID] = i.[ID]);

    INSERT INTO @MovedIds (ID, NewParentID)
    SELECT i.[ID], i.[ParentID]
    FROM inserted AS i
    INNER JOIN deleted AS d ON i.[ID] = d.[ID]
    WHERE i.[ParentID] <> d.[ParentID]
       OR (i.[ParentID] IS NULL AND d.[ParentID] IS NOT NULL)
       OR (i.[ParentID] IS NOT NULL AND d.[ParentID] IS NULL);

    INSERT INTO @Reattach (ChildID, NewParentID)
    SELECT [ID], [NewParentID] FROM @InsertedIds WHERE [NewParentID] IS NOT NULL
    UNION ALL
    SELECT [ID], [NewParentID] FROM @MovedIds WHERE [NewParentID] IS NOT NULL;

    IF EXISTS (SELECT 1 FROM @Reattach WHERE ChildID = NewParentID)
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Organizations (ParentID): a record cannot be its own ancestor.', 1;

    IF EXISTS (SELECT 1 FROM @DeletedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
          AND rhc.[InheritanceScope] = N'Membership'
          AND (
              EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[AncestorUUID])
              OR EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[DescendantUUID])
          );
    END;

    IF EXISTS (SELECT 1 FROM @MovedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
          AND rhc.[InheritanceScope] = N'Membership'
          AND rhc.[Depth] > 0
          AND EXISTS (
              SELECT 1
              FROM @MovedIds AS m
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS up
                  ON up.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
                 AND up.[InheritanceScope] = N'Membership'
                 AND up.[DescendantUUID] = m.ID
                 AND up.[AncestorUUID] = rhc.[AncestorUUID]
                 AND up.[Depth] > 0
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dn
                  ON dn.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
                 AND dn.[InheritanceScope] = N'Membership'
                 AND dn.[AncestorUUID] = m.ID
                 AND dn.[DescendantUUID] = rhc.[DescendantUUID]
          );
    END;

    IF EXISTS (SELECT 1 FROM @InsertedIds)
    BEGIN
        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            'C70448F9-9792-41D7-A82C-784B66429D54',
            ins.ID,
            ins.ID,
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            0,
            N'Membership'
        FROM @InsertedIds AS ins
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
              AND ex.[InheritanceScope] = N'Membership'
              AND ex.[AncestorKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
              AND ex.[DescendantKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
        );
    END;

    DECLARE @Wave TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    WHILE EXISTS (SELECT 1 FROM @Reattach)
    BEGIN
        DELETE FROM @Wave;

        INSERT INTO @Wave (ChildID, NewParentID)
        SELECT r.ChildID, r.NewParentID
        FROM @Reattach AS r
        WHERE NOT EXISTS (SELECT 1 FROM @Reattach AS r2 WHERE r2.ChildID = r.NewParentID);

        IF NOT EXISTS (SELECT 1 FROM @Wave)
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Organizations (ParentID): cyclic parent chain.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS ex
                ON ex.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
               AND ex.[InheritanceScope] = N'Membership'
               AND ex.[AncestorUUID] = w.ChildID
               AND ex.[DescendantUUID] = w.NewParentID
        )
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Organizations (ParentID): target parent is within subtree.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
                ON anc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
               AND anc.[InheritanceScope] = N'Membership'
               AND anc.[DescendantUUID] = w.NewParentID
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
                ON dsc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
               AND dsc.[InheritanceScope] = N'Membership'
               AND dsc.[AncestorUUID] = w.ChildID
            WHERE anc.[Depth] + 1 + dsc.[Depth] > 32
        )
            THROW 50001, N'Hierarchy maximum depth (32) exceeded in MJ_BizApps_Common: Organizations (ParentID).', 1;

        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            'C70448F9-9792-41D7-A82C-784B66429D54',
            anc.[AncestorUUID],
            dsc.[DescendantUUID],
            anc.[AncestorKey],
            dsc.[DescendantKey],
            MIN(anc.[Depth] + 1 + dsc.[Depth]),
            N'Membership'
        FROM @Wave AS w
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
            ON anc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
           AND anc.[InheritanceScope] = N'Membership'
           AND anc.[DescendantUUID] = w.NewParentID
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
            ON dsc.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
           AND dsc.[InheritanceScope] = N'Membership'
           AND dsc.[AncestorUUID] = w.ChildID
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
              AND ex.[InheritanceScope] = N'Membership'
              AND ex.[AncestorKey] = anc.[AncestorKey]
              AND ex.[DescendantKey] = dsc.[DescendantKey]
        )
        GROUP BY anc.[AncestorUUID], dsc.[DescendantUUID], anc.[AncestorKey], dsc.[DescendantKey];

        DELETE r FROM @Reattach AS r INNER JOIN @Wave AS w ON w.ChildID = r.ChildID;
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 3c. Hierarchy closure trigger: Activity.ParentActivityID ('Containment')
--     Suppresses Depth > 0 ancestor edges when Visibility = 'Private'.
--     EntityID = '72E55425-8822-4E70-A075-116219CA5A5D'
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgActivity_ParentActivityID_HierarchyClosure]
ON [${flyway:defaultSchema}].[Activity]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = i.[ParentActivityID])
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): a record cannot be its own ancestor.', 1;

    DECLARE @IsUpdate BIT = CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted) THEN 1 ELSE 0 END;

    IF @IsUpdate = 1
    BEGIN
        IF NOT (UPDATE([ParentActivityID]) OR UPDATE([Visibility]))
            RETURN;
    END;

    DECLARE @LockRes INT;
    EXEC @LockRes = sp_getapplock
        @Resource = N'MJ_RHC:72E55425-8822-4E70-A075-116219CA5A5D:Containment',
        @LockMode = 'Exclusive',
        @LockOwner = 'Transaction',
        @LockTimeout = 30000;
    IF @LockRes < 0
        THROW 50002, N'Failed to acquire hierarchy closure lock for MJ_BizApps_Common: Activities (ParentActivityID).', 1;

    IF EXISTS (SELECT 1 FROM inserted) AND (NOT EXISTS (SELECT 1 FROM deleted) OR UPDATE([ParentActivityID]))
    BEGIN
        DECLARE @HasPhysicalCycle BIT = 0;
        ;WITH _phys_anc AS (
            SELECT
                i.[ID] AS StartID,
                i.[ParentActivityID] AS AncID,
                CONVERT(NVARCHAR(MAX), LOWER(CONVERT(NVARCHAR(36), i.[ID]))) AS VisitedPath
            FROM inserted AS i
            WHERE i.[ParentActivityID] IS NOT NULL
              AND (
                  NOT EXISTS (SELECT 1 FROM deleted AS d WHERE d.[ID] = i.[ID])
                  OR EXISTS (
                      SELECT 1 FROM deleted AS d
                      WHERE d.[ID] = i.[ID]
                        AND (d.[ParentActivityID] <> i.[ParentActivityID] OR d.[ParentActivityID] IS NULL)
                  )
              )
            UNION ALL
            SELECT
                p.StartID,
                t.[ParentActivityID] AS AncID,
                p.VisitedPath + N',' + LOWER(CONVERT(NVARCHAR(36), p.AncID))
            FROM _phys_anc AS p
            INNER JOIN [${flyway:defaultSchema}].[Activity] AS t ON t.[ID] = p.AncID
            WHERE t.[ParentActivityID] IS NOT NULL
              AND p.AncID <> p.StartID
              AND CHARINDEX(LOWER(CONVERT(NVARCHAR(36), p.AncID)), p.VisitedPath) = 0
        )
        SELECT @HasPhysicalCycle = CASE WHEN EXISTS (SELECT 1 FROM _phys_anc WHERE AncID = StartID) THEN 1 ELSE 0 END
        OPTION (MAXRECURSION 0);
        IF @HasPhysicalCycle = 1
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): target parent is within subtree.', 1;
    END;

    IF @IsUpdate = 1
    BEGIN
        IF NOT EXISTS (
            SELECT 1
            FROM inserted AS i
            INNER JOIN deleted AS d ON i.[ID] = d.[ID]
            CROSS APPLY (
                SELECT
                    CASE WHEN i.[Visibility] <> N'Private' THEN i.[ParentActivityID] ELSE NULL END AS NewEff,
                    CASE WHEN d.[Visibility] <> N'Private' THEN d.[ParentActivityID] ELSE NULL END AS OldEff
            ) AS eff
            WHERE eff.NewEff <> eff.OldEff
               OR (eff.NewEff IS NULL AND eff.OldEff IS NOT NULL)
               OR (eff.NewEff IS NOT NULL AND eff.OldEff IS NULL)
        )
            RETURN;
    END;

    DECLARE @DeletedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);
    DECLARE @InsertedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @MovedIds TABLE (ID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NULL);
    DECLARE @Reattach TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    INSERT INTO @DeletedIds (ID)
    SELECT d.[ID] FROM deleted AS d
    WHERE NOT EXISTS (SELECT 1 FROM inserted AS i WHERE i.[ID] = d.[ID]);

    INSERT INTO @InsertedIds (ID, NewParentID)
    SELECT i.[ID], CASE WHEN i.[Visibility] <> N'Private' THEN i.[ParentActivityID] ELSE NULL END
    FROM inserted AS i
    WHERE NOT EXISTS (SELECT 1 FROM deleted AS d WHERE d.[ID] = i.[ID]);

    INSERT INTO @MovedIds (ID, NewParentID)
    SELECT i.[ID], eff.NewEff
    FROM inserted AS i
    INNER JOIN deleted AS d ON i.[ID] = d.[ID]
    CROSS APPLY (
        SELECT
            CASE WHEN i.[Visibility] <> N'Private' THEN i.[ParentActivityID] ELSE NULL END AS NewEff,
            CASE WHEN d.[Visibility] <> N'Private' THEN d.[ParentActivityID] ELSE NULL END AS OldEff
    ) AS eff
    WHERE eff.NewEff <> eff.OldEff
       OR (eff.NewEff IS NULL AND eff.OldEff IS NOT NULL)
       OR (eff.NewEff IS NOT NULL AND eff.OldEff IS NULL);

    INSERT INTO @Reattach (ChildID, NewParentID)
    SELECT [ID], [NewParentID] FROM @InsertedIds WHERE [NewParentID] IS NOT NULL
    UNION ALL
    SELECT [ID], [NewParentID] FROM @MovedIds WHERE [NewParentID] IS NOT NULL;

    IF EXISTS (SELECT 1 FROM @Reattach WHERE ChildID = NewParentID)
        THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): a record cannot be its own ancestor.', 1;

    IF EXISTS (SELECT 1 FROM @DeletedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
          AND rhc.[InheritanceScope] = N'Containment'
          AND (
              EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[AncestorUUID])
              OR EXISTS (SELECT 1 FROM @DeletedIds AS del WHERE del.ID = rhc.[DescendantUUID])
          );
    END;

    IF EXISTS (SELECT 1 FROM @MovedIds)
    BEGIN
        DELETE rhc
        FROM [${mjSchema}].[RecordHierarchyClosure] AS rhc
        WHERE rhc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
          AND rhc.[InheritanceScope] = N'Containment'
          AND rhc.[Depth] > 0
          AND EXISTS (
              SELECT 1
              FROM @MovedIds AS m
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS up
                  ON up.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
                 AND up.[InheritanceScope] = N'Containment'
                 AND up.[DescendantUUID] = m.ID
                 AND up.[AncestorUUID] = rhc.[AncestorUUID]
                 AND up.[Depth] > 0
              INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dn
                  ON dn.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
                 AND dn.[InheritanceScope] = N'Containment'
                 AND dn.[AncestorUUID] = m.ID
                 AND dn.[DescendantUUID] = rhc.[DescendantUUID]
          );
    END;

    IF EXISTS (SELECT 1 FROM @InsertedIds)
    BEGIN
        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            '72E55425-8822-4E70-A075-116219CA5A5D',
            ins.ID,
            ins.ID,
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            LOWER(CONVERT(NVARCHAR(36), ins.ID)),
            0,
            N'Containment'
        FROM @InsertedIds AS ins
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
              AND ex.[InheritanceScope] = N'Containment'
              AND ex.[AncestorKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
              AND ex.[DescendantKey] = LOWER(CONVERT(NVARCHAR(36), ins.ID))
        );
    END;

    DECLARE @Wave TABLE (ChildID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY, NewParentID UNIQUEIDENTIFIER NOT NULL);

    WHILE EXISTS (SELECT 1 FROM @Reattach)
    BEGIN
        DELETE FROM @Wave;

        INSERT INTO @Wave (ChildID, NewParentID)
        SELECT r.ChildID, r.NewParentID
        FROM @Reattach AS r
        WHERE NOT EXISTS (SELECT 1 FROM @Reattach AS r2 WHERE r2.ChildID = r.NewParentID);

        IF NOT EXISTS (SELECT 1 FROM @Wave)
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): cyclic parent chain.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS ex
                ON ex.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
               AND ex.[InheritanceScope] = N'Containment'
               AND ex.[AncestorUUID] = w.ChildID
               AND ex.[DescendantUUID] = w.NewParentID
        )
            THROW 50001, N'Hierarchy cycle detected in MJ_BizApps_Common: Activities (ParentActivityID): target parent is within subtree.', 1;

        IF EXISTS (
            SELECT 1
            FROM @Wave AS w
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
                ON anc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
               AND anc.[InheritanceScope] = N'Containment'
               AND anc.[DescendantUUID] = w.NewParentID
            INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
                ON dsc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
               AND dsc.[InheritanceScope] = N'Containment'
               AND dsc.[AncestorUUID] = w.ChildID
            WHERE anc.[Depth] + 1 + dsc.[Depth] > 32
        )
            THROW 50001, N'Hierarchy maximum depth (32) exceeded in MJ_BizApps_Common: Activities (ParentActivityID).', 1;

        INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
            ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
        SELECT
            '72E55425-8822-4E70-A075-116219CA5A5D',
            anc.[AncestorUUID],
            dsc.[DescendantUUID],
            anc.[AncestorKey],
            dsc.[DescendantKey],
            MIN(anc.[Depth] + 1 + dsc.[Depth]),
            N'Containment'
        FROM @Wave AS w
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS anc
            ON anc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
           AND anc.[InheritanceScope] = N'Containment'
           AND anc.[DescendantUUID] = w.NewParentID
        INNER JOIN [${mjSchema}].[RecordHierarchyClosure] AS dsc
            ON dsc.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
           AND dsc.[InheritanceScope] = N'Containment'
           AND dsc.[AncestorUUID] = w.ChildID
        WHERE NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[RecordHierarchyClosure] AS ex
            WHERE ex.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
              AND ex.[InheritanceScope] = N'Containment'
              AND ex.[AncestorKey] = anc.[AncestorKey]
              AND ex.[DescendantKey] = dsc.[DescendantKey]
        )
        GROUP BY anc.[AncestorUUID], dsc.[DescendantUUID], anc.[AncestorKey], dsc.[DescendantKey];

        DELETE r FROM @Reattach AS r INNER JOIN @Wave AS w ON w.ChildID = r.ChildID;
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 4a. PrincipalGroupMember projection trigger: Person <-> User (+ cascade Relationship -> Org)
--     People EntityID        = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
--     Organizations EntityID = 'C70448F9-9792-41D7-A82C-784B66429D54'
--     Relationships EntityID = '709CA9DA-B124-4155-BE39-E857EF672D82'
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgPerson_ProjectPrincipalGroupMember]
ON [${flyway:defaultSchema}].[Person]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE([LinkedUserID]) OR UPDATE([Status]))
            RETURN;
    END;

    DECLARE @AffectedPeople TABLE (
        PersonID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        SourceKey NVARCHAR(250) NOT NULL
    );

    INSERT INTO @AffectedPeople (PersonID, SourceKey)
    SELECT DISTINCT src.[ID], LOWER(CONVERT(NVARCHAR(36), src.[ID]))
    FROM (
        SELECT [ID] FROM deleted
        UNION ALL
        SELECT [ID] FROM inserted
    ) AS src;

    -- Refresh direct Person -> User membership
    DELETE pgm
    FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
    INNER JOIN @AffectedPeople AS ap ON pgm.[SourceRecordKey] = ap.SourceKey
    WHERE pgm.[SourceEntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
      AND pgm.[PrincipalType] = N'Person';

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO [${mjSchema}].[PrincipalGroupMember]
            ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
             [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
        SELECT
            N'Person',
            i.[ID],
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            N'Reporting',
            N'User',
            i.[LinkedUserID],
            0,
            '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
            LOWER(CONVERT(NVARCHAR(36), i.[ID])),
            1,
            NULL
        FROM inserted AS i
        WHERE i.[LinkedUserID] IS NOT NULL
          AND i.[LinkedUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'
          AND i.[Status] = N'Active';
    END;

    -- Cascade refresh Person <-> Organization Relationship memberships for affected People
    DECLARE @AffectedRel TABLE (
        RelID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
        SourceKey NVARCHAR(250) NOT NULL
    );

    INSERT INTO @AffectedRel (RelID, SourceKey)
    SELECT DISTINCT r.[ID], LOWER(CONVERT(NVARCHAR(36), r.[ID]))
    FROM [${flyway:defaultSchema}].[Relationship] AS r
    WHERE EXISTS (SELECT 1 FROM @AffectedPeople AS ap WHERE ap.PersonID = r.[FromPersonID] OR ap.PersonID = r.[ToPersonID]);

    IF EXISTS (SELECT 1 FROM @AffectedRel)
    BEGIN
        DELETE pgm
        FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
        INNER JOIN @AffectedRel AS ar ON pgm.[SourceRecordKey] = ar.SourceKey
        WHERE pgm.[SourceEntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82'
          AND pgm.[PrincipalType] = N'Organization';

        DECLARE @TodayUtc DATE = CAST(GETUTCDATE() AS DATE);

        INSERT INTO [${mjSchema}].[PrincipalGroupMember]
            ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
             [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
        SELECT
            N'Organization',
            COALESCE(r.[ToOrganizationID], r.[FromOrganizationID]),
            'C70448F9-9792-41D7-A82C-784B66429D54',
            N'Membership',
            N'User',
            p.[LinkedUserID],
            1,
            '709CA9DA-B124-4155-BE39-E857EF672D82',
            ar.SourceKey,
            1,
            CASE WHEN r.[EndDate] IS NOT NULL THEN DATEADD(DAY, 1, CAST(r.[EndDate] AS DATETIMEOFFSET(7))) ELSE NULL END
        FROM @AffectedRel AS ar
        INNER JOIN [${flyway:defaultSchema}].[Relationship] AS r ON r.[ID] = ar.RelID
        INNER JOIN [${flyway:defaultSchema}].[RelationshipType] AS rt
            ON rt.[ID] = r.[RelationshipTypeID]
           AND rt.[IsActive] = 1
           AND rt.[Category] = N'PersonToOrganization'
           AND rt.[Name] IN (N'Employee', N'Board Member', N'Member')
        INNER JOIN [${flyway:defaultSchema}].[Person] AS p
            ON p.[ID] = COALESCE(r.[FromPersonID], r.[ToPersonID])
        WHERE r.[Status] = N'Active'
          AND (r.[StartDate] IS NULL OR r.[StartDate] <= @TodayUtc)
          AND (r.[EndDate] IS NULL OR r.[EndDate] >= @TodayUtc)
          AND (
              (r.[FromPersonID] IS NOT NULL AND r.[ToOrganizationID] IS NOT NULL)
              OR (r.[ToPersonID] IS NOT NULL AND r.[FromOrganizationID] IS NOT NULL)
          )
          AND p.[Status] = N'Active'
          AND p.[LinkedUserID] IS NOT NULL
          AND p.[LinkedUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 4b. PrincipalGroupMember projection trigger: Relationship (Person <-> Org)
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgRelationship_ProjectPrincipalGroupMember]
ON [${flyway:defaultSchema}].[Relationship]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (
            UPDATE([FromPersonID]) OR UPDATE([ToPersonID])
            OR UPDATE([FromOrganizationID]) OR UPDATE([ToOrganizationID])
            OR UPDATE([RelationshipTypeID]) OR UPDATE([Status])
            OR UPDATE([StartDate]) OR UPDATE([EndDate])
        )
            RETURN;
    END;

    DECLARE @AffectedKeys TABLE (SourceKey NVARCHAR(250) NOT NULL PRIMARY KEY);

    INSERT INTO @AffectedKeys (SourceKey)
    SELECT DISTINCT LOWER(CONVERT(NVARCHAR(36), src.[ID]))
    FROM (
        SELECT [ID] FROM deleted
        UNION ALL
        SELECT [ID] FROM inserted
    ) AS src;

    DELETE pgm
    FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
    INNER JOIN @AffectedKeys AS ak ON pgm.[SourceRecordKey] = ak.SourceKey
    WHERE pgm.[SourceEntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82'
      AND pgm.[PrincipalType] = N'Organization';

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        DECLARE @TodayUtc DATE = CAST(GETUTCDATE() AS DATE);

        INSERT INTO [${mjSchema}].[PrincipalGroupMember]
            ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
             [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
        SELECT
            N'Organization',
            COALESCE(i.[ToOrganizationID], i.[FromOrganizationID]),
            'C70448F9-9792-41D7-A82C-784B66429D54',
            N'Membership',
            N'User',
            p.[LinkedUserID],
            1,
            '709CA9DA-B124-4155-BE39-E857EF672D82',
            LOWER(CONVERT(NVARCHAR(36), i.[ID])),
            1,
            CASE WHEN i.[EndDate] IS NOT NULL THEN DATEADD(DAY, 1, CAST(i.[EndDate] AS DATETIMEOFFSET(7))) ELSE NULL END
        FROM inserted AS i
        INNER JOIN [${flyway:defaultSchema}].[RelationshipType] AS rt
            ON rt.[ID] = i.[RelationshipTypeID]
           AND rt.[IsActive] = 1
           AND rt.[Category] = N'PersonToOrganization'
           AND rt.[Name] IN (N'Employee', N'Board Member', N'Member')
        INNER JOIN [${flyway:defaultSchema}].[Person] AS p
            ON p.[ID] = COALESCE(i.[FromPersonID], i.[ToPersonID])
        WHERE i.[Status] = N'Active'
          AND (i.[StartDate] IS NULL OR i.[StartDate] <= @TodayUtc)
          AND (i.[EndDate] IS NULL OR i.[EndDate] >= @TodayUtc)
          AND (
              (i.[FromPersonID] IS NOT NULL AND i.[ToOrganizationID] IS NOT NULL)
              OR (i.[ToPersonID] IS NOT NULL AND i.[FromOrganizationID] IS NOT NULL)
          )
          AND p.[Status] = N'Active'
          AND p.[LinkedUserID] IS NOT NULL
          AND p.[LinkedUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 4c. PrincipalGroupMember projection trigger: Organization.LinkedCompanyID <-> Employee -> User
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgOrganization_ProjectPrincipalGroupMember]
ON [${flyway:defaultSchema}].[Organization]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE([LinkedCompanyID]) OR UPDATE([Status]))
            RETURN;
    END;

    DECLARE @AffectedOrgs TABLE (OrgID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);

    INSERT INTO @AffectedOrgs (OrgID)
    SELECT DISTINCT src.[ID]
    FROM (
        SELECT [ID] FROM deleted
        UNION ALL
        SELECT [ID] FROM inserted
    ) AS src;

    DELETE pgm
    FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
    INNER JOIN @AffectedOrgs AS ao ON pgm.[PrincipalID] = ao.OrgID
    WHERE pgm.[SourceEntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND pgm.[PrincipalType] = N'Organization';

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO [${mjSchema}].[PrincipalGroupMember]
            ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
             [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
        SELECT DISTINCT
            N'Organization',
            i.[ID],
            'C70448F9-9792-41D7-A82C-784B66429D54',
            N'Membership',
            N'User',
            u.[ID],
            1,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            LOWER(CONVERT(NVARCHAR(36), i.[ID])) + N'|u|' + LOWER(CONVERT(NVARCHAR(36), u.[ID])),
            1,
            NULL
        FROM inserted AS i
        INNER JOIN [${mjSchema}].[Employee] AS e
            ON e.[CompanyID] = i.[LinkedCompanyID]
           AND e.[Active] = 1
        INNER JOIN [${mjSchema}].[User] AS u
            ON u.[EmployeeID] = e.[ID]
           AND u.[IsActive] = 1
        WHERE i.[LinkedCompanyID] IS NOT NULL
          AND i.[Status] = N'Active'
          AND u.[ID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 4d. PrincipalGroupMember live sync on __mj.Employee (CompanyID, Active)
--     Keeps Organization.LinkedCompanyID memberships in sync when employees move
--     between companies or are deactivated/deleted.
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${mjSchema}].[trgCommon_Employee_ProjectOrgPrincipalGroupMember]
ON [${mjSchema}].[Employee]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE([CompanyID]) OR UPDATE([Active]))
            RETURN;
    END;

    DECLARE @AffectedOrgs TABLE (OrgID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);

    INSERT INTO @AffectedOrgs (OrgID)
    SELECT DISTINCT o.[ID]
    FROM [${flyway:defaultSchema}].[Organization] AS o
    WHERE o.[LinkedCompanyID] IN (
        SELECT [CompanyID] FROM deleted WHERE [CompanyID] IS NOT NULL
        UNION
        SELECT [CompanyID] FROM inserted WHERE [CompanyID] IS NOT NULL
    );

    IF NOT EXISTS (SELECT 1 FROM @AffectedOrgs)
        RETURN;

    DELETE pgm
    FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
    INNER JOIN @AffectedOrgs AS ao ON pgm.[PrincipalID] = ao.OrgID
    WHERE pgm.[SourceEntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND pgm.[PrincipalType] = N'Organization';

    INSERT INTO [${mjSchema}].[PrincipalGroupMember]
        ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
         [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
    SELECT DISTINCT
        N'Organization',
        o.[ID],
        'C70448F9-9792-41D7-A82C-784B66429D54',
        N'Membership',
        N'User',
        u.[ID],
        1,
        'C70448F9-9792-41D7-A82C-784B66429D54',
        LOWER(CONVERT(NVARCHAR(36), o.[ID])) + N'|u|' + LOWER(CONVERT(NVARCHAR(36), u.[ID])),
        1,
        NULL
    FROM @AffectedOrgs AS ao
    INNER JOIN [${flyway:defaultSchema}].[Organization] AS o
        ON o.[ID] = ao.OrgID
       AND o.[Status] = N'Active'
       AND o.[LinkedCompanyID] IS NOT NULL
    INNER JOIN [${mjSchema}].[Employee] AS e
        ON e.[CompanyID] = o.[LinkedCompanyID]
       AND e.[Active] = 1
    INNER JOIN [${mjSchema}].[User] AS u
        ON u.[EmployeeID] = e.[ID]
       AND u.[IsActive] = 1
    WHERE u.[ID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
END;
GO

-- -----------------------------------------------------------------------------
-- 4e. PrincipalGroupMember live sync on __mj.User (EmployeeID, IsActive)
--     Keeps Organization.LinkedCompanyID memberships in sync when user-employee
--     links or active status change.
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${mjSchema}].[trgCommon_User_ProjectOrgPrincipalGroupMember]
ON [${mjSchema}].[User]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE([EmployeeID]) OR UPDATE([IsActive]))
            RETURN;
    END;

    DECLARE @AffectedUsers TABLE (UserID UNIQUEIDENTIFIER NOT NULL PRIMARY KEY);

    INSERT INTO @AffectedUsers (UserID)
    SELECT DISTINCT src.[ID]
    FROM (
        SELECT [ID] FROM deleted
        UNION ALL
        SELECT [ID] FROM inserted
    ) AS src;

    DELETE pgm
    FROM [${mjSchema}].[PrincipalGroupMember] AS pgm
    INNER JOIN @AffectedUsers AS au ON pgm.[MemberID] = au.UserID
    WHERE pgm.[SourceEntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND pgm.[PrincipalType] = N'Organization'
      AND pgm.[MemberType] = N'User';

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO [${mjSchema}].[PrincipalGroupMember]
            ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
             [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
        SELECT DISTINCT
            N'Organization',
            o.[ID],
            'C70448F9-9792-41D7-A82C-784B66429D54',
            N'Membership',
            N'User',
            u.[ID],
            1,
            'C70448F9-9792-41D7-A82C-784B66429D54',
            LOWER(CONVERT(NVARCHAR(36), o.[ID])) + N'|u|' + LOWER(CONVERT(NVARCHAR(36), u.[ID])),
            1,
            NULL
        FROM inserted AS u
        INNER JOIN [${mjSchema}].[Employee] AS e
            ON e.[ID] = u.[EmployeeID]
           AND e.[Active] = 1
        INNER JOIN [${flyway:defaultSchema}].[Organization] AS o
            ON o.[LinkedCompanyID] = e.[CompanyID]
           AND o.[Status] = N'Active'
        WHERE u.[IsActive] = 1
          AND u.[EmployeeID] IS NOT NULL
          AND u.[ID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 5. Tier-1 EntityAccessPolicy trigger: Activity.LoggedByUserID -> RecordAccessGrant
--    EntityID = '72E55425-8822-4E70-A075-116219CA5A5D'
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
CREATE OR ALTER TRIGGER [${flyway:defaultSchema}].[trgActivity_ProjectEntityAccessPolicy]
ON [${flyway:defaultSchema}].[Activity]
WITH EXECUTE AS N'mj_rls_trigger_exec'
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE([ID]) OR UPDATE([LoggedByUserID]) OR UPDATE([Visibility]))
            RETURN;
    END;

    DECLARE @AffectedKeys TABLE (SourceKey NVARCHAR(250) NOT NULL PRIMARY KEY);

    INSERT INTO @AffectedKeys (SourceKey)
    SELECT DISTINCT LOWER(CONVERT(NVARCHAR(36), src.[ID]))
    FROM (
        SELECT [ID] FROM deleted
        UNION ALL
        SELECT [ID] FROM inserted
    ) AS src;

    DELETE rag
    FROM [${mjSchema}].[RecordAccessGrant] AS rag
    INNER JOIN @AffectedKeys AS ak ON rag.[SourceRecordKey] = ak.SourceKey
    WHERE rag.[SourceEntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
      AND rag.[SourceKind] = N'Owner';

    IF EXISTS (SELECT 1 FROM inserted)
    BEGIN
        INSERT INTO [${mjSchema}].[RecordAccessGrant]
            ([EntityID], [RecordUUID], [RecordKey], [PrincipalType], [PrincipalID],
             [CanRead], [CanUpdate], [CanDelete], [CanShare],
             [MaxVisibilityTier], [InheritUpHierarchy], [PropagatesToLinked],
             [SourceKind], [SourceEntityID], [SourceRecordKey], [ExpiresAt])
        SELECT
            '72E55425-8822-4E70-A075-116219CA5A5D',
            i.[ID],
            LOWER(CONVERT(NVARCHAR(36), i.[ID])),
            N'User',
            i.[LoggedByUserID],
            1,
            1,
            1,
            0,
            CASE i.[Visibility]
                WHEN N'Private' THEN CAST(0 AS TINYINT)
                WHEN N'Internal' THEN CAST(1 AS TINYINT)
                ELSE CAST(0 AS TINYINT)
            END,
            1,
            0,
            N'Owner',
            '72E55425-8822-4E70-A075-116219CA5A5D',
            LOWER(CONVERT(NVARCHAR(36), i.[ID])),
            NULL
        FROM inserted AS i
        WHERE i.[LoggedByUserID] IS NOT NULL
          AND i.[LoggedByUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';
    END;
END;
GO

-- -----------------------------------------------------------------------------
-- 6. Atomic Backfill-Before-Flip Transaction
--    Backfills all 3 closures, all 3 PrincipalGroupMember sources, and Activity
--    RecordAccessGrants before flipping Entity.RecordAccessModel = 'RecordGrant'.
-- -----------------------------------------------------------------------------
SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 6a. Backfill MJ_BizApps_Common: People (SupervisorPersonID, 'Reporting')
DECLARE @PersonWalk TABLE (
    AncestorUUID   UNIQUEIDENTIFIER NOT NULL,
    DescendantUUID UNIQUEIDENTIFIER NOT NULL,
    Depth          INT NOT NULL,
    IsCycle        BIT NOT NULL
);

;WITH PersonWalk AS (
    SELECT
        p.[ID] AS AncestorUUID,
        p.[ID] AS DescendantUUID,
        0 AS Depth,
        CASE WHEN p.[SupervisorPersonID] = p.[ID] THEN 1 ELSE 0 END AS IsCycle
    FROM [${flyway:defaultSchema}].[Person] AS p
    UNION ALL
    SELECT
        w.AncestorUUID,
        c.[ID] AS DescendantUUID,
        w.Depth + 1,
        CASE WHEN c.[ID] = w.AncestorUUID THEN 1 ELSE 0 END AS IsCycle
    FROM PersonWalk AS w
    INNER JOIN [${flyway:defaultSchema}].[Person] AS c
        ON c.[SupervisorPersonID] = w.DescendantUUID
    WHERE w.Depth < 33 AND w.IsCycle = 0
)
INSERT INTO @PersonWalk (AncestorUUID, DescendantUUID, Depth, IsCycle)
SELECT AncestorUUID, DescendantUUID, Depth, IsCycle
FROM PersonWalk
OPTION (MAXRECURSION 100);

IF EXISTS (SELECT 1 FROM @PersonWalk WHERE IsCycle = 1 OR Depth > 32)
    THROW 50001, N'Hierarchy integrity violation in MJ_BizApps_Common: People (SupervisorPersonID) backfill: cycle or depth > 32 detected.', 1;

DELETE FROM [${mjSchema}].[RecordHierarchyClosure]
WHERE [EntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F'
  AND [InheritanceScope] = N'Reporting';

INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
    ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
SELECT
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
    w.AncestorUUID,
    w.DescendantUUID,
    LOWER(CONVERT(NVARCHAR(36), w.AncestorUUID)),
    LOWER(CONVERT(NVARCHAR(36), w.DescendantUUID)),
    MIN(w.Depth),
    N'Reporting'
FROM @PersonWalk AS w
WHERE w.IsCycle = 0 AND w.Depth <= 32
GROUP BY w.AncestorUUID, w.DescendantUUID;

-- 6b. Backfill MJ_BizApps_Common: Organizations (ParentID, 'Membership')
DECLARE @OrgWalk TABLE (
    AncestorUUID   UNIQUEIDENTIFIER NOT NULL,
    DescendantUUID UNIQUEIDENTIFIER NOT NULL,
    Depth          INT NOT NULL,
    IsCycle        BIT NOT NULL
);

;WITH OrgWalk AS (
    SELECT
        o.[ID] AS AncestorUUID,
        o.[ID] AS DescendantUUID,
        0 AS Depth,
        CASE WHEN o.[ParentID] = o.[ID] THEN 1 ELSE 0 END AS IsCycle
    FROM [${flyway:defaultSchema}].[Organization] AS o
    UNION ALL
    SELECT
        w.AncestorUUID,
        c.[ID] AS DescendantUUID,
        w.Depth + 1,
        CASE WHEN c.[ID] = w.AncestorUUID THEN 1 ELSE 0 END AS IsCycle
    FROM OrgWalk AS w
    INNER JOIN [${flyway:defaultSchema}].[Organization] AS c
        ON c.[ParentID] = w.DescendantUUID
    WHERE w.Depth < 33 AND w.IsCycle = 0
)
INSERT INTO @OrgWalk (AncestorUUID, DescendantUUID, Depth, IsCycle)
SELECT AncestorUUID, DescendantUUID, Depth, IsCycle
FROM OrgWalk
OPTION (MAXRECURSION 100);

IF EXISTS (SELECT 1 FROM @OrgWalk WHERE IsCycle = 1 OR Depth > 32)
    THROW 50001, N'Hierarchy integrity violation in MJ_BizApps_Common: Organizations (ParentID) backfill: cycle or depth > 32 detected.', 1;

DELETE FROM [${mjSchema}].[RecordHierarchyClosure]
WHERE [EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
  AND [InheritanceScope] = N'Membership';

INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
    ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
SELECT
    'C70448F9-9792-41D7-A82C-784B66429D54',
    w.AncestorUUID,
    w.DescendantUUID,
    LOWER(CONVERT(NVARCHAR(36), w.AncestorUUID)),
    LOWER(CONVERT(NVARCHAR(36), w.DescendantUUID)),
    MIN(w.Depth),
    N'Membership'
FROM @OrgWalk AS w
WHERE w.IsCycle = 0 AND w.Depth <= 32
GROUP BY w.AncestorUUID, w.DescendantUUID;

-- 6c. Backfill MJ_BizApps_Common: Activities (ParentActivityID, 'Containment', Visibility <> 'Private')
DECLARE @ActWalk TABLE (
    AncestorUUID   UNIQUEIDENTIFIER NOT NULL,
    DescendantUUID UNIQUEIDENTIFIER NOT NULL,
    Depth          INT NOT NULL,
    IsCycle        BIT NOT NULL
);

;WITH ActWalk AS (
    SELECT
        a.[ID] AS AncestorUUID,
        a.[ID] AS DescendantUUID,
        0 AS Depth,
        CASE WHEN a.[ParentActivityID] = a.[ID] THEN 1 ELSE 0 END AS IsCycle
    FROM [${flyway:defaultSchema}].[Activity] AS a
    UNION ALL
    SELECT
        w.AncestorUUID,
        c.[ID] AS DescendantUUID,
        w.Depth + 1,
        CASE WHEN c.[ID] = w.AncestorUUID THEN 1 ELSE 0 END AS IsCycle
    FROM ActWalk AS w
    INNER JOIN [${flyway:defaultSchema}].[Activity] AS c
        ON c.[ParentActivityID] = w.DescendantUUID
       AND c.[Visibility] <> N'Private'
    WHERE w.Depth < 33 AND w.IsCycle = 0
)
INSERT INTO @ActWalk (AncestorUUID, DescendantUUID, Depth, IsCycle)
SELECT AncestorUUID, DescendantUUID, Depth, IsCycle
FROM ActWalk
OPTION (MAXRECURSION 100);

IF EXISTS (SELECT 1 FROM @ActWalk WHERE IsCycle = 1 OR Depth > 32)
    THROW 50001, N'Hierarchy integrity violation in MJ_BizApps_Common: Activities (ParentActivityID) backfill: cycle or depth > 32 detected.', 1;

DELETE FROM [${mjSchema}].[RecordHierarchyClosure]
WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND [InheritanceScope] = N'Containment';

INSERT INTO [${mjSchema}].[RecordHierarchyClosure]
    ([EntityID], [AncestorUUID], [DescendantUUID], [AncestorKey], [DescendantKey], [Depth], [InheritanceScope])
SELECT
    '72E55425-8822-4E70-A075-116219CA5A5D',
    w.AncestorUUID,
    w.DescendantUUID,
    LOWER(CONVERT(NVARCHAR(36), w.AncestorUUID)),
    LOWER(CONVERT(NVARCHAR(36), w.DescendantUUID)),
    MIN(w.Depth),
    N'Containment'
FROM @ActWalk AS w
WHERE w.IsCycle = 0 AND w.Depth <= 32
GROUP BY w.AncestorUUID, w.DescendantUUID;

-- 6d. Backfill User <-> Person <-> Organization PrincipalGroupMember rows
DELETE FROM [${mjSchema}].[PrincipalGroupMember]
WHERE ([SourceEntityID] = '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F' AND [PrincipalType] = N'Person')
   OR ([SourceEntityID] = '709CA9DA-B124-4155-BE39-E857EF672D82' AND [PrincipalType] = N'Organization')
   OR ([SourceEntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54' AND [PrincipalType] = N'Organization');

INSERT INTO [${mjSchema}].[PrincipalGroupMember]
    ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
     [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
SELECT
    N'Person',
    p.[ID],
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
    N'Reporting',
    N'User',
    p.[LinkedUserID],
    0,
    '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F',
    LOWER(CONVERT(NVARCHAR(36), p.[ID])),
    1,
    NULL
FROM [${flyway:defaultSchema}].[Person] AS p
WHERE p.[LinkedUserID] IS NOT NULL
  AND p.[LinkedUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008'
  AND p.[Status] = N'Active';

DECLARE @BackfillTodayUtc DATE = CAST(GETUTCDATE() AS DATE);

INSERT INTO [${mjSchema}].[PrincipalGroupMember]
    ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
     [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
SELECT
    N'Organization',
    COALESCE(r.[ToOrganizationID], r.[FromOrganizationID]),
    'C70448F9-9792-41D7-A82C-784B66429D54',
    N'Membership',
    N'User',
    p.[LinkedUserID],
    1,
    '709CA9DA-B124-4155-BE39-E857EF672D82',
    LOWER(CONVERT(NVARCHAR(36), r.[ID])),
    1,
    CASE WHEN r.[EndDate] IS NOT NULL THEN DATEADD(DAY, 1, CAST(r.[EndDate] AS DATETIMEOFFSET(7))) ELSE NULL END
FROM [${flyway:defaultSchema}].[Relationship] AS r
INNER JOIN [${flyway:defaultSchema}].[RelationshipType] AS rt
    ON rt.[ID] = r.[RelationshipTypeID]
   AND rt.[IsActive] = 1
   AND rt.[Category] = N'PersonToOrganization'
   AND rt.[Name] IN (N'Employee', N'Board Member', N'Member')
INNER JOIN [${flyway:defaultSchema}].[Person] AS p
    ON p.[ID] = COALESCE(r.[FromPersonID], r.[ToPersonID])
WHERE r.[Status] = N'Active'
  AND (r.[StartDate] IS NULL OR r.[StartDate] <= @BackfillTodayUtc)
  AND (r.[EndDate] IS NULL OR r.[EndDate] >= @BackfillTodayUtc)
  AND (
      (r.[FromPersonID] IS NOT NULL AND r.[ToOrganizationID] IS NOT NULL)
      OR (r.[ToPersonID] IS NOT NULL AND r.[FromOrganizationID] IS NOT NULL)
  )
  AND p.[Status] = N'Active'
  AND p.[LinkedUserID] IS NOT NULL
  AND p.[LinkedUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';

INSERT INTO [${mjSchema}].[PrincipalGroupMember]
    ([PrincipalType], [PrincipalID], [PrincipalHierarchyEntityID], [PrincipalHierarchyScope],
     [MemberType], [MemberID], [TierLevel], [SourceEntityID], [SourceRecordKey], [IsActive], [ExpiresAt])
SELECT DISTINCT
    N'Organization',
    o.[ID],
    'C70448F9-9792-41D7-A82C-784B66429D54',
    N'Membership',
    N'User',
    u.[ID],
    1,
    'C70448F9-9792-41D7-A82C-784B66429D54',
    LOWER(CONVERT(NVARCHAR(36), o.[ID])) + N'|u|' + LOWER(CONVERT(NVARCHAR(36), u.[ID])),
    1,
    NULL
FROM [${flyway:defaultSchema}].[Organization] AS o
INNER JOIN [${mjSchema}].[Employee] AS e
    ON e.[CompanyID] = o.[LinkedCompanyID]
   AND e.[Active] = 1
INNER JOIN [${mjSchema}].[User] AS u
    ON u.[EmployeeID] = e.[ID]
   AND u.[IsActive] = 1
WHERE o.[LinkedCompanyID] IS NOT NULL
  AND o.[Status] = N'Active'
  AND u.[ID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';

-- 6e. Backfill Activity Owner RecordAccessGrant rows
DELETE FROM [${mjSchema}].[RecordAccessGrant]
WHERE [SourceEntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND [SourceKind] = N'Owner';

INSERT INTO [${mjSchema}].[RecordAccessGrant]
    ([EntityID], [RecordUUID], [RecordKey], [PrincipalType], [PrincipalID],
     [CanRead], [CanUpdate], [CanDelete], [CanShare],
     [MaxVisibilityTier], [InheritUpHierarchy], [PropagatesToLinked],
     [SourceKind], [SourceEntityID], [SourceRecordKey], [ExpiresAt])
SELECT
    '72E55425-8822-4E70-A075-116219CA5A5D',
    a.[ID],
    LOWER(CONVERT(NVARCHAR(36), a.[ID])),
    N'User',
    a.[LoggedByUserID],
    1,
    1,
    1,
    0,
    CASE a.[Visibility]
        WHEN N'Private' THEN CAST(0 AS TINYINT)
        WHEN N'Internal' THEN CAST(1 AS TINYINT)
        ELSE CAST(0 AS TINYINT)
    END,
    1,
    0,
    N'Owner',
    '72E55425-8822-4E70-A075-116219CA5A5D',
    LOWER(CONVERT(NVARCHAR(36), a.[ID])),
    NULL
FROM [${flyway:defaultSchema}].[Activity] AS a
WHERE a.[LoggedByUserID] IS NOT NULL
  AND a.[LoggedByUserID] <> '273910DF-28F1-45C1-A8F8-6E9AD8E5F008';

-- 6f. Atomic Entity.RecordAccessModel flip (strictly after backfill completes)
UPDATE [${mjSchema}].[Entity]
   SET [RecordAccessModel] = N'RecordGrant',
       [HasContainmentClosure] = 1
 WHERE [ID] = '72E55425-8822-4E70-A075-116219CA5A5D';

UPDATE [${mjSchema}].[Entity]
   SET [RecordAccessModel] = N'RecordGrant',
       [HasContainmentClosure] = 0
 WHERE [ID] = '9C48DF77-E4A1-4ADB-AABF-916F5798B894';

COMMIT TRANSACTION;
GO

-- -----------------------------------------------------------------------------
-- 7. Retire vwPersonReportingChain from RLS usage (document on view)
-- -----------------------------------------------------------------------------
IF EXISTS (
    SELECT 1
    FROM sys.fn_listextendedproperty(
        N'MS_Description',
        N'SCHEMA', N'${flyway:defaultSchema}',
        N'VIEW', N'vwPersonReportingChain',
        DEFAULT, DEFAULT
    )
)
BEGIN
    EXEC sp_updateextendedproperty
        @name = N'MS_Description',
        @value = N'RETIRED FROM RLS: Do not reference in RowLevelSecurityFilter predicates. Reporting-chain RLS is backed natively by __mj.RecordHierarchyClosure (Reporting) and __mj.vwUserEffectivePrincipals.',
        @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
        @level1type = N'VIEW', @level1name = N'vwPersonReportingChain';
END
ELSE
BEGIN
    EXEC sp_addextendedproperty
        @name = N'MS_Description',
        @value = N'RETIRED FROM RLS: Do not reference in RowLevelSecurityFilter predicates. Reporting-chain RLS is backed natively by __mj.RecordHierarchyClosure (Reporting) and __mj.vwUserEffectivePrincipals.',
        @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
        @level1type = N'VIEW', @level1name = N'vwPersonReportingChain';
END;
GO

-- =============================================================================
-- Section 4: Organization LinkedCompanyID UniqueKey (from V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey)
-- =============================================================================

-- =============================================================================
-- Migration: V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey.sql
-- Description: Register UQ_Organization_LinkedCompanyID in MJ's EntityUniqueKey on
--              hosts that installed V202611201420 on MJ 6.2.
--
-- V202611201420 adds the unique index and inserts its EntityUniqueKey row only when
-- that table exists. MJ adds EntityUniqueKey in 6.3, so on a 6.2 host the insert is
-- skipped. MJ's own 6.3 migration seeds only core keys, and hosts exclude this schema
-- from CodeGen, so nothing adds the row when such a host moves to MJ 6.3. This
-- migration adds it.
--
-- Edge-only (release-lines.json): it needs MJ 6.3's EntityUniqueKey table.
--
-- The NOT EXISTS is a data condition, not a rerun guard: a host that installed
-- V202611201420 on MJ 6.3 already has the row with this ID, a host that installed it
-- on 6.2 does not, and both run this file once.
-- =============================================================================

INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition])
SELECT 'fb65ca12-a867-400a-9b19-9a2eb1b594dc',
       'C70448F9-9792-41D7-A82C-784B66429D54',
       'UQ_Organization_LinkedCompanyID',
       'LinkedCompanyID',
       '([LinkedCompanyID] IS NOT NULL)'
WHERE NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityUniqueKey]
    WHERE [EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND [Name] = 'UQ_Organization_LinkedCompanyID'
);
GO

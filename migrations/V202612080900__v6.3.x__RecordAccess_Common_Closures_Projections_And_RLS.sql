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

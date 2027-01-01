-- =============================================================================
-- Migration: V202612311200__v7.2.x__Activity_Meaningfulness_Score.sql
-- Description: Add additive MeaningfulnessScore DECIMAL(3, 2) NULL (bounded 0..5
--              via CK_Activity_MeaningfulnessScore), MeaningfulnessScoredAt
--              DATETIMEOFFSET NULL, and MeaningfulnessReason NVARCHAR(250) NULL
--              (strictly non-PII/non-content structural summary) to Activity,
--              register EntityField metadata, and refresh vwActivities,
--              spCreateActivity, and spUpdateActivity in-place while preserving
--              existing object grants.
-- =============================================================================

ALTER TABLE [${flyway:defaultSchema}].[Activity]
    ADD [MeaningfulnessScore] DECIMAL(3, 2) NULL,
        [MeaningfulnessScoredAt] DATETIMEOFFSET NULL,
        [MeaningfulnessReason] NVARCHAR(250) NULL;
GO

ALTER TABLE [${flyway:defaultSchema}].[Activity]
    ADD CONSTRAINT [CK_Activity_MeaningfulnessScore]
        CHECK ([MeaningfulnessScore] IS NULL OR ([MeaningfulnessScore] >= 0.00 AND [MeaningfulnessScore] <= 5.00));
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Activity',
    @level2type = N'COLUMN', @level2name = N'MeaningfulnessScore';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Activity',
    @level2type = N'COLUMN', @level2name = N'MeaningfulnessScoredAt';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. "Project meeting with 4 participants" or "Automated scheduling confirmation"). Must never copy private message bodies, email addresses, or personal data.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Activity',
    @level2type = N'COLUMN', @level2name = N'MeaningfulnessReason';
GO


















































-- =============================================================================
-- CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND.
-- =============================================================================

/* SQL text to insert 3 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '25935E12-5F22-46AB-96E2-299445F3C306' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'MeaningfulnessScore')) BEGIN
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
            '25935E12-5F22-46AB-96E2-299445F3C306',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'MeaningfulnessScore',
            'Meaningfulness Score',
            'Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline.',
            'decimal',
            5,
            3,
            2,
            1,
            NULL,
            0,
            1,
            0,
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

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '04D0FD95-BE63-475D-AFAE-7C7075A20DA9' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'MeaningfulnessScoredAt')) BEGIN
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
            '04D0FD95-BE63-475D-AFAE-7C7075A20DA9',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'MeaningfulnessScoredAt',
            'Meaningfulness Scored At',
            'UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored.',
            'datetimeoffset',
            10,
            34,
            7,
            1,
            NULL,
            0,
            1,
            0,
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

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'MeaningfulnessReason')) BEGIN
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
            '4FAE8625-F58F-41E9-9DA8-316E0D78F2AB',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'MeaningfulnessReason',
            'Meaningfulness Reason',
            'Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. "Project meeting with 4 participants" or "Automated scheduling confirmation"). Must never copy private message bodies, email addresses, or personal data.',
            'nvarchar',
            500,
            0,
            0,
            1,
            NULL,
            0,
            1,
            0,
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

/* Capture fresh-install objects BEFORE CREATE OR ALTER so existing GRANT/DENY/REVOKE decisions are NEVER overwritten */
CREATE TABLE #FreshObjects ([ObjectName] SYSNAME NOT NULL PRIMARY KEY);
IF OBJECT_ID(N'[${flyway:defaultSchema}].[vwActivities]', N'V') IS NULL INSERT INTO #FreshObjects VALUES (N'vwActivities');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spCreateActivity]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spCreateActivity');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spUpdateActivity]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spUpdateActivity');
GO

/* Base View SQL for MJ_BizApps_Common: Activities (in-place CREATE OR ALTER preserves existing grants) */
CREATE OR ALTER VIEW [${flyway:defaultSchema}].[vwActivities]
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

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'vwActivities')
    GRANT SELECT ON [${flyway:defaultSchema}].[vwActivities] TO [cdp_UI], [cdp_Developer], [cdp_Integration];
GO

/* spCreate SQL for MJ_BizApps_Common: Activities (in-place CREATE OR ALTER preserves custom grants) */
CREATE OR ALTER PROCEDURE [${flyway:defaultSchema}].[spCreateActivity]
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
    @ArtifactID uniqueidentifier = NULL,
    @IsAutoReply bit = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL,
    @MeaningfulnessScore_Clear bit = 0,
    @MeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulnessScoredAt_Clear bit = 0,
    @MeaningfulnessScoredAt datetimeoffset = NULL,
    @MeaningfulnessReason_Clear bit = 0,
    @MeaningfulnessReason nvarchar(250) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER)

    IF @ID IS NOT NULL
    BEGIN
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
                [ArtifactID],
                [IsAutoReply],
                [ICalUID],
                [MeaningfulnessScore],
                [MeaningfulnessScoredAt],
                [MeaningfulnessReason]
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
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END,
                ISNULL(@IsAutoReply, 0),
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N'') END,
                CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, NULL) END,
                CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, NULL) END,
                CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, NULL) END
            )
    END
    ELSE
    BEGIN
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
                [ArtifactID],
                [IsAutoReply],
                [ICalUID],
                [MeaningfulnessScore],
                [MeaningfulnessScoredAt],
                [MeaningfulnessReason]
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
                CASE WHEN @ArtifactID_Clear = 1 THEN NULL ELSE ISNULL(@ArtifactID, NULL) END,
                ISNULL(@IsAutoReply, 0),
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N'') END,
                CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, NULL) END,
                CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, NULL) END,
                CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, NULL) END
            )
    END

    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT * FROM [${flyway:defaultSchema}].[vwActivities] WHERE [ID] = @__mj_InsertedID
END
GO

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'spCreateActivity')
    GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivity] TO [cdp_UI], [cdp_Developer], [cdp_Integration];
GO

/* spUpdate SQL for MJ_BizApps_Common: Activities (in-place CREATE OR ALTER preserves custom grants) */
CREATE OR ALTER PROCEDURE [${flyway:defaultSchema}].[spUpdateActivity]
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
    @ArtifactID uniqueidentifier = NULL,
    @IsAutoReply bit = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL,
    @MeaningfulnessScore_Clear bit = 0,
    @MeaningfulnessScore decimal(3, 2) = NULL,
    @MeaningfulnessScoredAt_Clear bit = 0,
    @MeaningfulnessScoredAt datetimeoffset = NULL,
    @MeaningfulnessReason_Clear bit = 0,
    @MeaningfulnessReason nvarchar(250) = NULL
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
        [IsAutoReply] = ISNULL(@IsAutoReply, [IsAutoReply]),
        [ICalUID] = CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N''), [ICalUID]) END,
        [MeaningfulnessScore] = CASE WHEN @MeaningfulnessScore_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScore, [MeaningfulnessScore]) END,
        [MeaningfulnessScoredAt] = CASE WHEN @MeaningfulnessScoredAt_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessScoredAt, [MeaningfulnessScoredAt]) END,
        [MeaningfulnessReason] = CASE WHEN @MeaningfulnessReason_Clear = 1 THEN NULL ELSE ISNULL(@MeaningfulnessReason, [MeaningfulnessReason]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE
        [ID] = @ID

    IF @@ROWCOUNT = 0
        SELECT TOP 0 * FROM [${flyway:defaultSchema}].[vwActivities] WHERE 1=0
    ELSE
        SELECT * FROM [${flyway:defaultSchema}].[vwActivities] WHERE [ID] = @ID
END
GO

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'spUpdateActivity')
    GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivity] TO [cdp_Developer], [cdp_Integration];
GO

DROP TABLE #FreshObjects;
GO

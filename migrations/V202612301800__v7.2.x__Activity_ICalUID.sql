-- =============================================================================
-- Migration: V202612301800__v7.2.x__Activity_ICalUID.sql
-- Description: Add additive ICalUID NVARCHAR(255) NULL column, backfill
--              existing non-withdrawn calendar activities deterministically,
--              add unique filtered index UQ_Activity_ICalUID_StartedAt on
--              (ICalUID, StartedAt) WHERE ICalUID IS NOT NULL, register
--              EntityField/EntityIndex metadata, and update vwActivities,
--              spCreateActivity, and spUpdateActivity in-place (preserving
--              custom object grants).
-- =============================================================================

ALTER TABLE [${flyway:defaultSchema}].[Activity]
    ADD [ICalUID] NVARCHAR(255) COLLATE Latin1_General_BIN2 NULL;
GO

-- Deterministic historical backfill for non-withdrawn Meeting rows whose JSON Details
-- carry an iCalUId (including >255-char and >4000-char UIDs keyed via <head>~sha256:<hex>).
-- H1 + H2 + M2 + M4: Materializes ASCII-trimmed, ASCII-lowercased UIDs into a UTF-8 collated column
-- (`VARCHAR(MAX) COLLATE Latin1_General_100_CI_AS_SC_UTF8`) for exact UTF-8 SHA-256 parity with
-- PostgreSQL & Node, computes `NormICalUID` into a binary-collated `NVARCHAR(255) COLLATE Latin1_General_BIN2`
-- column so `ROW_NUMBER()` partition equality and `UQ_Activity_ICalUID_StartedAt` never collapse
-- distinct Unicode UIDs (e.g. É vs é) under case-insensitive collations!
CREATE TABLE #ICalBackfill (
    [ID] UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    [RawICalUID] NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NOT NULL,
    [Utf8ICalUID] VARCHAR(MAX) COLLATE Latin1_General_100_CI_AS_SC_UTF8 NOT NULL,
    [NormICalUID] NVARCHAR(255) COLLATE Latin1_General_BIN2 NULL,
    [StartedAt] DATETIMEOFFSET NOT NULL,
    [__mj_CreatedAt] DATETIMEOFFSET NOT NULL
);

INSERT INTO #ICalBackfill ([ID], [RawICalUID], [Utf8ICalUID], [StartedAt], [__mj_CreatedAt])
SELECT
    a.[ID],
    v.[NormRaw],
    v.[NormRaw],
    a.[StartedAt],
    a.[__mj_CreatedAt]
FROM [${flyway:defaultSchema}].[Activity] AS a
INNER JOIN [${flyway:defaultSchema}].[ActivityType] AS t
    ON t.[ID] = a.[ActivityTypeID]
CROSS APPLY OPENJSON(a.[Details]) WITH (
    [iCalUId] NVARCHAR(MAX) N'$.iCalUId'
) AS j
CROSS APPLY (
    SELECT TRANSLATE(
        TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM j.[iCalUId]) COLLATE Latin1_General_BIN2,
        N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2,
        N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2
    ) COLLATE DATABASE_DEFAULT AS [NormRaw]
) AS v
WHERE a.[ICalUID] IS NULL
  AND LOWER(t.[Code]) = N'meeting'
  AND (a.[ExternalID] IS NULL OR a.[ExternalID] NOT LIKE N'withdrawn:%')
  AND a.[Details] IS NOT NULL
  AND ISJSON(a.[Details]) = 1
  AND LEFT(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM a.[Details]), 1) = N'{'
  AND NULLIF(v.[NormRaw], N'') IS NOT NULL;

UPDATE #ICalBackfill
SET [NormICalUID] = CASE
    WHEN DATALENGTH([RawICalUID]) / 2 <= 255 THEN [RawICalUID]
    ELSE
        CASE
            WHEN UNICODE(SUBSTRING([RawICalUID] COLLATE Latin1_General_BIN2, 183, 1)) BETWEEN 55296 AND 56319
                THEN LEFT([RawICalUID] COLLATE Latin1_General_BIN2, 182)
            ELSE LEFT([RawICalUID] COLLATE Latin1_General_BIN2, 183)
        END
        + N'~sha256:'
        + LOWER(CONVERT(NVARCHAR(64), HASHBYTES('SHA2_256', [Utf8ICalUID]), 2))
END;

WITH [Candidates] AS (
    SELECT
        b.[ID],
        b.[NormICalUID],
        b.[StartedAt],
        ROW_NUMBER() OVER (
            PARTITION BY b.[NormICalUID], b.[StartedAt]
            ORDER BY b.[__mj_CreatedAt] ASC, b.[ID] ASC
        ) AS [RowNum]
    FROM #ICalBackfill AS b
    WHERE b.[NormICalUID] IS NOT NULL
      AND NOT EXISTS (
          SELECT 1
          FROM [${flyway:defaultSchema}].[Activity] AS existing
          WHERE existing.[ICalUID] = b.[NormICalUID]
            AND existing.[StartedAt] = b.[StartedAt]
      )
)
UPDATE a
SET a.[ICalUID] = c.[NormICalUID]
FROM [${flyway:defaultSchema}].[Activity] AS a
INNER JOIN [Candidates] AS c
    ON a.[ID] = c.[ID]
WHERE c.[RowNum] = 1;

DROP TABLE #ICalBackfill;
GO

CREATE UNIQUE NONCLUSTERED INDEX [UQ_Activity_ICalUID_StartedAt]
    ON [${flyway:defaultSchema}].[Activity] ([ICalUID], [StartedAt])
    WHERE [ICalUID] IS NOT NULL;
GO

ALTER TABLE [${flyway:defaultSchema}].[ActivitySyncRunDetail]
    ADD [ICalUID] NVARCHAR(255) COLLATE Latin1_General_BIN2 NULL;
GO

CREATE NONCLUSTERED INDEX [IX_ActivitySyncRunDetail_ICalUID]
    ON [${flyway:defaultSchema}].[ActivitySyncRunDetail] ([ICalUID])
    WHERE [ICalUID] IS NOT NULL;
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'ActivitySyncRunDetail',
    @level2type = N'COLUMN', @level2name = N'ICalUID';
GO

EXEC sp_addextendedproperty
    @name = N'MS_Description',
    @value = N'Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities.',
    @level0type = N'SCHEMA', @level0name = N'${flyway:defaultSchema}',
    @level1type = N'TABLE', @level1name = N'Activity',
    @level2type = N'COLUMN', @level2name = N'ICalUID';
GO


















































-- =============================================================================
-- CODEGEN OUTPUT — GENERATED CODE BELOW THIS LINE. DO NOT EDIT BY HAND.
-- =============================================================================

/* SQL text to insert 1 new entity field(s) */

      IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityField] WHERE ID = 'E73DFA5E-E3EB-40C8-AB6F-44AAEB551ECE' OR (EntityID = '72E55425-8822-4E70-A075-116219CA5A5D' AND Name = 'ICalUID')) BEGIN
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
            'E73DFA5E-E3EB-40C8-AB6F-44AAEB551ECE',
            '72E55425-8822-4E70-A075-116219CA5A5D', -- Entity: MJ_BizApps_Common: Activities
            (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'),
            'ICalUID',
            'iCal UID',
            'Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities.',
            'nvarchar',
            510,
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

/* SQL text to register unique filtered index UQ_Activity_ICalUID_StartedAt */
INSERT INTO [${mjSchema}].[EntityIndex]
    ([ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique], [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions], [Source], [Status], [Description])
SELECT
    'E85E854A-EAA0-4AE7-971D-23AD56224A64',
    '72E55425-8822-4E70-A075-116219CA5A5D',
    'UQ_Activity_ICalUID_StartedAt',
    'BTree',
    'NONCLUSTERED',
    1,
    0,
    0,
    '([ICalUID] IS NOT NULL)',
    0,
    'Database',
    'Active',
    'Enforces unique calendar occurrence identity across mailboxes by (ICalUID, StartedAt) when ICalUID is populated.'
WHERE NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityIndex] existing
    WHERE existing.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
      AND existing.[Name] = 'UQ_Activity_ICalUID_StartedAt'
);

INSERT INTO [${mjSchema}].[EntityIndexField]
    ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection])
SELECT
    'E17FBB45-FF69-4B49-A2A4-314102D84EE8',
    ei.[ID],
    ef.[ID],
    NULL,
    1,
    'Key',
    'ASC'
FROM [${mjSchema}].[EntityIndex] ei
INNER JOIN [${mjSchema}].[EntityField] ef
    ON ef.[EntityID] = ei.[EntityID] AND ef.[Name] = 'ICalUID'
WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND ei.[Name] = 'UQ_Activity_ICalUID_StartedAt'
  AND ei.[Status] = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField
      WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1
  );

INSERT INTO [${mjSchema}].[EntityIndexField]
    ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection])
SELECT
    '527105A7-F8A7-4004-A828-C63419CCC78F',
    ei.[ID],
    ef.[ID],
    NULL,
    2,
    'Key',
    'ASC'
FROM [${mjSchema}].[EntityIndex] ei
INNER JOIN [${mjSchema}].[EntityField] ef
    ON ef.[EntityID] = ei.[EntityID] AND ef.[Name] = 'StartedAt'
WHERE ei.[EntityID] = '72E55425-8822-4E70-A075-116219CA5A5D'
  AND ei.[Name] = 'UQ_Activity_ICalUID_StartedAt'
  AND ei.[Status] = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField
      WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 2
  );

IF OBJECT_ID('[${mjSchema}].[EntityUniqueKey]', 'U') IS NOT NULL
BEGIN
    EXEC(N'
        IF NOT EXISTS (
            SELECT 1 FROM [${mjSchema}].[EntityUniqueKey]
            WHERE [EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
              AND [Name] = ''UQ_Activity_ICalUID_StartedAt''
        )
        BEGIN
            INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition])
            VALUES (
                ''d5e10f65-df83-4329-ba6f-dd87876d5e3f'',
                ''72E55425-8822-4E70-A075-116219CA5A5D'',
                ''UQ_Activity_ICalUID_StartedAt'',
                ''ICalUID,StartedAt'',
                ''([ICalUID] IS NOT NULL)''
            );
        END
    ');
END
GO

/* Capture fresh-install objects BEFORE CREATE OR ALTER so existing GRANT/DENY/REVOKE decisions are NEVER overwritten (H1) */
CREATE TABLE #FreshObjects ([ObjectName] SYSNAME NOT NULL PRIMARY KEY);
IF OBJECT_ID(N'[${flyway:defaultSchema}].[vwActivities]', N'V') IS NULL INSERT INTO #FreshObjects VALUES (N'vwActivities');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spCreateActivity]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spCreateActivity');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spUpdateActivity]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spUpdateActivity');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[vwActivitySyncRunDetails]', N'V') IS NULL INSERT INTO #FreshObjects VALUES (N'vwActivitySyncRunDetails');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spCreateActivitySyncRunDetail');
IF OBJECT_ID(N'[${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]', N'P') IS NULL INSERT INTO #FreshObjects VALUES (N'spUpdateActivitySyncRunDetail');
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
    @ICalUID nvarchar(255) = NULL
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
                [ICalUID]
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
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N'') END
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
                [ICalUID]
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
                CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N'') END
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
    @ICalUID nvarchar(255) = NULL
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

-- ===================== ActivitySyncRunDetail.ICalUID CodeGen Metadata & Objects =====================

IF NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityField]
    WHERE [ID] = '873FCBFF-9053-4009-BB53-A495D1C3DAE6'
       OR ([EntityID] = 'ac16b066-9460-44f5-b027-3fd397e61f34' AND [Name] = 'ICalUID')
)
BEGIN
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
        '873FCBFF-9053-4009-BB53-A495D1C3DAE6',
        'ac16b066-9460-44f5-b027-3fd397e61f34',
        (SELECT COALESCE(MAX([Sequence]), 0) + 1 FROM [${mjSchema}].[EntityField] WHERE [EntityID] = 'ac16b066-9460-44f5-b027-3fd397e61f34'),
        N'ICalUID',
        N'iCal UID',
        N'Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items.',
        N'nvarchar',
        510,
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
        N'Search',
        GETUTCDATE(),
        GETUTCDATE()
    );
END;
GO

IF NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityIndex]
    WHERE [EntityID] = 'ac16b066-9460-44f5-b027-3fd397e61f34' AND [Name] = 'IX_ActivitySyncRunDetail_ICalUID'
)
INSERT INTO [${mjSchema}].[EntityIndex]
(
    [ID], [EntityID], [Name], [IndexType], [NativeType], [IsUnique],
    [IsPrimaryKey], [IsClustered], [FilterDefinition], [HasExpressions],
    [Source], [Status], [Description]
)
VALUES
(
    '397D261B-0946-4624-AC12-7FFE650F73D0',
    'ac16b066-9460-44f5-b027-3fd397e61f34',
    N'IX_ActivitySyncRunDetail_ICalUID',
    N'BTree',
    N'NONCLUSTERED',
    0,
    0,
    0,
    N'([ICalUID] IS NOT NULL)',
    0,
    N'Database',
    N'Active',
    N'Filtered index on ActivitySyncRunDetail.ICalUID for O(1) cross-mailbox calendar consent correlation.'
);

INSERT INTO [${mjSchema}].[EntityIndexField]
    ([ID], [EntityIndexID], [EntityFieldID], [Expression], [Sequence], [Role], [SortDirection])
SELECT
    '5D505607-65D2-422A-86EA-097A63CD6570',
    ei.[ID],
    ef.[ID],
    NULL,
    1,
    'Key',
    'ASC'
FROM [${mjSchema}].[EntityIndex] ei
INNER JOIN [${mjSchema}].[EntityField] ef
    ON ef.[EntityID] = ei.[EntityID] AND ef.[Name] = 'ICalUID'
WHERE ei.[EntityID] = 'ac16b066-9460-44f5-b027-3fd397e61f34'
  AND ei.[Name] = 'IX_ActivitySyncRunDetail_ICalUID'
  AND ei.[Status] = 'Active'
  AND NOT EXISTS (
      SELECT 1 FROM [${mjSchema}].[EntityIndexField] existingField
      WHERE existingField.[EntityIndexID] = ei.[ID] AND existingField.[Sequence] = 1
  );
GO

CREATE OR ALTER VIEW [${flyway:defaultSchema}].[vwActivitySyncRunDetails]
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID.[Name] AS [ActivitySyncRule],
    mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID.[IdentityValue] AS [ActivitySyncExclusion],
    mjBizAppsCommonActivity_ActivityID.[Title] AS [Activity],
    MJEncryptionKey_EncryptionKeyID.[Name] AS [EncryptionKey]
FROM
    [${flyway:defaultSchema}].[ActivitySyncRunDetail] AS a
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncRule] AS mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID
  ON
    [a].[ActivitySyncRuleID] = mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[ActivitySyncExclusion] AS mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID
  ON
    [a].[ActivitySyncExclusionID] = mjBizAppsCommonActivitySyncExclusion_ActivitySyncExclusionID.[ID]
LEFT OUTER JOIN
    [${flyway:defaultSchema}].[Activity] AS mjBizAppsCommonActivity_ActivityID
  ON
    [a].[ActivityID] = mjBizAppsCommonActivity_ActivityID.[ID]
LEFT OUTER JOIN
    [${mjSchema}].[EncryptionKey] AS MJEncryptionKey_EncryptionKeyID
  ON
    [a].[EncryptionKeyID] = MJEncryptionKey_EncryptionKeyID.[ID];
GO

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'vwActivitySyncRunDetails')
    GRANT SELECT ON [${flyway:defaultSchema}].[vwActivitySyncRunDetails] TO [cdp_UI], [cdp_Developer], [cdp_Integration];
GO

CREATE OR ALTER PROCEDURE [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail]
    @ID uniqueidentifier = NULL,
    @ActivitySyncRunID uniqueidentifier,
    @ExternalID nvarchar(400),
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20),
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @InsertedRow TABLE ([ID] UNIQUEIDENTIFIER);
    DECLARE @NormICalUID nvarchar(255) = CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N'') END;

    IF @ID IS NOT NULL
    BEGIN
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ID], [ActivitySyncRunID], [ExternalID], [ExternalThreadID], [OccurredAt],
                [Decision], [DecidedByStage], [ActivitySyncRuleID], [ActivitySyncExclusionID],
                [Reason], [Confidence], [AIPromptRunID], [ActivityID],
                [CapturedContent], [EncryptionKeyID], [ICalUID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ID, @ActivitySyncRunID, @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                @NormICalUID
            );
    END
    ELSE
    BEGIN
        INSERT INTO [${flyway:defaultSchema}].[ActivitySyncRunDetail]
            (
                [ActivitySyncRunID], [ExternalID], [ExternalThreadID], [OccurredAt],
                [Decision], [DecidedByStage], [ActivitySyncRuleID], [ActivitySyncExclusionID],
                [Reason], [Confidence], [AIPromptRunID], [ActivityID],
                [CapturedContent], [EncryptionKeyID], [ICalUID]
            )
        OUTPUT INSERTED.[ID] INTO @InsertedRow
        VALUES
            (
                @ActivitySyncRunID, @ExternalID,
                CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, NULL) END,
                CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, NULL) END,
                @Decision,
                CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, NULL) END,
                CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, NULL) END,
                CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, NULL) END,
                CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, NULL) END,
                CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, NULL) END,
                CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, NULL) END,
                CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, NULL) END,
                CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, NULL) END,
                CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, NULL) END,
                @NormICalUID
            );
    END

    DECLARE @__mj_InsertedID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM @InsertedRow);
    SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @__mj_InsertedID;
END
GO

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'spCreateActivitySyncRunDetail')
    GRANT EXECUTE ON [${flyway:defaultSchema}].[spCreateActivitySyncRunDetail] TO [cdp_Developer], [cdp_Integration];
GO

CREATE OR ALTER PROCEDURE [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail]
    @ID uniqueidentifier,
    @ActivitySyncRunID uniqueidentifier = NULL,
    @ExternalID nvarchar(400) = NULL,
    @ExternalThreadID_Clear bit = 0,
    @ExternalThreadID nvarchar(400) = NULL,
    @OccurredAt_Clear bit = 0,
    @OccurredAt datetimeoffset = NULL,
    @Decision nvarchar(20) = NULL,
    @DecidedByStage_Clear bit = 0,
    @DecidedByStage nvarchar(100) = NULL,
    @ActivitySyncRuleID_Clear bit = 0,
    @ActivitySyncRuleID uniqueidentifier = NULL,
    @ActivitySyncExclusionID_Clear bit = 0,
    @ActivitySyncExclusionID uniqueidentifier = NULL,
    @Reason_Clear bit = 0,
    @Reason nvarchar(MAX) = NULL,
    @Confidence_Clear bit = 0,
    @Confidence decimal(5, 4) = NULL,
    @AIPromptRunID_Clear bit = 0,
    @AIPromptRunID uniqueidentifier = NULL,
    @ActivityID_Clear bit = 0,
    @ActivityID uniqueidentifier = NULL,
    @CapturedContent_Clear bit = 0,
    @CapturedContent nvarchar(MAX) = NULL,
    @EncryptionKeyID_Clear bit = 0,
    @EncryptionKeyID uniqueidentifier = NULL,
    @ICalUID_Clear bit = 0,
    @ICalUID nvarchar(255) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE [${flyway:defaultSchema}].[ActivitySyncRunDetail]
    SET
        [ActivitySyncRunID] = ISNULL(@ActivitySyncRunID, [ActivitySyncRunID]),
        [ExternalID] = ISNULL(@ExternalID, [ExternalID]),
        [ExternalThreadID] = CASE WHEN @ExternalThreadID_Clear = 1 THEN NULL ELSE ISNULL(@ExternalThreadID, [ExternalThreadID]) END,
        [OccurredAt] = CASE WHEN @OccurredAt_Clear = 1 THEN NULL ELSE ISNULL(@OccurredAt, [OccurredAt]) END,
        [Decision] = ISNULL(@Decision, [Decision]),
        [DecidedByStage] = CASE WHEN @DecidedByStage_Clear = 1 THEN NULL ELSE ISNULL(@DecidedByStage, [DecidedByStage]) END,
        [ActivitySyncRuleID] = CASE WHEN @ActivitySyncRuleID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncRuleID, [ActivitySyncRuleID]) END,
        [ActivitySyncExclusionID] = CASE WHEN @ActivitySyncExclusionID_Clear = 1 THEN NULL ELSE ISNULL(@ActivitySyncExclusionID, [ActivitySyncExclusionID]) END,
        [Reason] = CASE WHEN @Reason_Clear = 1 THEN NULL ELSE ISNULL(@Reason, [Reason]) END,
        [Confidence] = CASE WHEN @Confidence_Clear = 1 THEN NULL ELSE ISNULL(@Confidence, [Confidence]) END,
        [AIPromptRunID] = CASE WHEN @AIPromptRunID_Clear = 1 THEN NULL ELSE ISNULL(@AIPromptRunID, [AIPromptRunID]) END,
        [ActivityID] = CASE WHEN @ActivityID_Clear = 1 THEN NULL ELSE ISNULL(@ActivityID, [ActivityID]) END,
        [CapturedContent] = CASE WHEN @CapturedContent_Clear = 1 THEN NULL ELSE ISNULL(@CapturedContent, [CapturedContent]) END,
        [EncryptionKeyID] = CASE WHEN @EncryptionKeyID_Clear = 1 THEN NULL ELSE ISNULL(@EncryptionKeyID, [EncryptionKeyID]) END,
        [ICalUID] = CASE WHEN @ICalUID_Clear = 1 THEN NULL ELSE ISNULL(NULLIF(TRANSLATE(TRIM(N' ' + NCHAR(9) + NCHAR(10) + NCHAR(13) FROM @ICalUID) COLLATE Latin1_General_BIN2, N'ABCDEFGHIJKLMNOPQRSTUVWXYZ' COLLATE Latin1_General_BIN2, N'abcdefghijklmnopqrstuvwxyz' COLLATE Latin1_General_BIN2) COLLATE DATABASE_DEFAULT, N''), [ICalUID]) END,
        [__mj_UpdatedAt] = GETUTCDATE()
    WHERE [ID] = @ID;

    IF @@ROWCOUNT = 0
        SELECT TOP 0 [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE 1=0;
    ELSE
        SELECT [ID], [__mj_CreatedAt], [__mj_UpdatedAt] FROM [${flyway:defaultSchema}].[ActivitySyncRunDetail] WHERE [ID] = @ID;
END
GO

IF EXISTS (SELECT 1 FROM #FreshObjects WHERE [ObjectName] = N'spUpdateActivitySyncRunDetail')
    GRANT EXECUTE ON [${flyway:defaultSchema}].[spUpdateActivitySyncRunDetail] TO [cdp_Developer];
GO

DROP TABLE #FreshObjects;
GO

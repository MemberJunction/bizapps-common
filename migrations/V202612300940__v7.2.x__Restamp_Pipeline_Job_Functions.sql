-- =============================================================================
-- Migration: V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql
-- Description: One-time data fix. Restamp PersonJobFunction rows written by the
--              "Job Function and Seniority Derivation" pipeline before its
--              Feature Pipeline output mapping stamped rows Source = 'Derived'.
--
-- Until this release the pipeline's child mapping did not set Source, so every
-- row it wrote took the column default 'Manual'. The upgraded Feature Pipeline
-- reconciles its child rows on (PersonID, JobFunctionID) and treats any row
-- whose Source is not 'Derived' as human-owned (never updated or deleted).
--
-- Ownership safety: a person may enter Source = 'Manual' with a populated
-- Confidence, recreate a function after an earlier prediction or dry run, OR
-- edit a pipeline-created row in place (e.g. changing JobFunctionID, Sequence,
-- or Confidence on the generated form). Therefore this migration ONLY restamps
-- a row when ALL FOUR hold:
--   1. Source = 'Manual' AND Confidence IS NOT NULL.
--   2. The row was never updated after insertion (__mj_UpdatedAt = __mj_CreatedAt
--      AND no RecordChange with Type = 'Update' exists for its ID).
--   3. Its exact PersonJobFunction.ID appears in writeBack.createdChildIDs (or
--      legacy writeBack.createdChildID) of a Succeeded, non-DryRun
--      ProcessRunDetail belonging to Record Process
--      7E030001-A101-4B01-8C01-000000000001 for the same PersonID.
--   4. That same ProcessRunDetail's output.Functions array contains an item
--      matching the row's current (JobFunctionID, Sequence, Confidence), using
--      untruncated JSON_VALUE and TRY_CONVERT so malformed or overflowing
--      historical payloads can never abort deployment or match via truncation.
-- Any edited, dry-run, challenger, manual, or ambiguous row retains 'Manual'.
--
-- Data only: no DDL changes, no CodeGen output follows.
-- Idempotent: a second run matches zero rows.
-- =============================================================================

UPDATE pjf
   SET [Source] = N'Derived'
  FROM [${flyway:defaultSchema}].[PersonJobFunction] pjf
 WHERE pjf.[Source] = N'Manual'
   AND pjf.[Confidence] IS NOT NULL
   AND pjf.[__mj_UpdatedAt] = pjf.[__mj_CreatedAt]
   AND NOT EXISTS (
       SELECT 1
         FROM [${mjSchema}].[RecordChange] rc
        WHERE rc.[Type] = N'Update'
          AND (
              LOWER(rc.[RecordID]) = LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
              OR LOWER(rc.[RecordID]) = N'id|' + LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
          )
   )
   AND EXISTS (
       SELECT 1
         FROM [${mjSchema}].[ProcessRunDetail] prd
         INNER JOIN [${mjSchema}].[ProcessRun] pr
            ON pr.[ID] = prd.[ProcessRunID]
        WHERE pr.[RecordProcessID] = '7E030001-A101-4B01-8C01-000000000001'
          AND pr.[DryRun] = 0
          AND prd.[Status] = N'Succeeded'
          AND (
              LOWER(prd.[RecordID]) = LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
              OR LOWER(prd.[RecordID]) = N'id|' + LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
          )
          AND (
              EXISTS (
                  SELECT 1
                    FROM OPENJSON(
                        CASE
                            WHEN ISJSON(prd.[ResultPayload]) = 1
                             AND JSON_QUERY(prd.[ResultPayload], N'$.writeBack.createdChildIDs') LIKE N'[[]%'
                            THEN JSON_QUERY(prd.[ResultPayload], N'$.writeBack.createdChildIDs')
                            ELSE N'[]'
                        END
                    ) child_id
                   WHERE LOWER(child_id.[value]) = LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
              )
              OR (
                  CASE
                      WHEN ISJSON(prd.[ResultPayload]) = 1
                      THEN LOWER(ISNULL(JSON_VALUE(prd.[ResultPayload], N'$.writeBack.createdChildID'), N''))
                      ELSE N''
                  END = LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
              )
          )
          AND EXISTS (
              SELECT 1
                FROM OPENJSON(
                    CASE
                        WHEN ISJSON(prd.[ResultPayload]) = 1
                         AND JSON_QUERY(prd.[ResultPayload], N'$.output.Functions') LIKE N'[[]%'
                        THEN JSON_QUERY(prd.[ResultPayload], N'$.output.Functions')
                        ELSE N'[]'
                    END
                ) fn
               WHERE ISJSON(fn.[value]) = 1
                 AND LOWER(ISNULL(JSON_VALUE(fn.[value], N'$.JobFunctionID'), N'')) = LOWER(CAST(pjf.[JobFunctionID] AS NVARCHAR(36)))
                 AND TRY_CONVERT(INT, JSON_VALUE(fn.[value], N'$.Sequence')) = pjf.[Sequence]
                 AND TRY_CONVERT(DECIMAL(5, 4), JSON_VALUE(fn.[value], N'$.Confidence')) = pjf.[Confidence]
          )
   );
GO

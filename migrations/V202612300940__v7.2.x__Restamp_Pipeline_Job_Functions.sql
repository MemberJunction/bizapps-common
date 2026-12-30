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
--      matching the row's current (JobFunctionID, Sequence, Confidence).
-- Every JSON input is sanitized via a single CASE WHEN ISJSON(...) = 1 before
-- JSON_QUERY / JSON_VALUE / OPENJSON is invoked (no AND-ordering assumptions,
-- no OPENJSON...WITH truncation or cast errors; TRY_CONVERT handles numeric
-- mismatches/overflow without throwing).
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
         CROSS APPLY (
             SELECT CASE
                        WHEN ISJSON(prd.[ResultPayload]) = 1
                        THEN prd.[ResultPayload]
                        ELSE N'{}'
                    END AS [SafePayload]
         ) sp
         CROSS APPLY (
             SELECT JSON_QUERY(sp.[SafePayload], N'$.writeBack.createdChildIDs') AS [CreatedChildIDs],
                    JSON_VALUE(sp.[SafePayload], N'$.writeBack.createdChildID')  AS [CreatedChildID],
                    JSON_QUERY(sp.[SafePayload], N'$.output.Functions')          AS [FunctionsJson]
         ) jq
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
                            WHEN jq.[CreatedChildIDs] LIKE N'[[]%'
                            THEN jq.[CreatedChildIDs]
                            ELSE N'[]'
                        END
                    ) child_id
                   WHERE LOWER(ISNULL(child_id.[value], N'')) = LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
              )
              OR LOWER(ISNULL(jq.[CreatedChildID], N'')) = LOWER(CAST(pjf.[ID] AS NVARCHAR(36)))
          )
          AND EXISTS (
              SELECT 1
                FROM OPENJSON(
                    CASE
                        WHEN jq.[FunctionsJson] LIKE N'[[]%'
                        THEN jq.[FunctionsJson]
                        ELSE N'[]'
                    END
                ) fn
                CROSS APPLY (
                    SELECT CASE
                               WHEN ISJSON(fn.[value]) = 1
                               THEN fn.[value]
                               ELSE N'{}'
                           END AS [SafeElem]
                ) fe
               WHERE LOWER(ISNULL(JSON_VALUE(fe.[SafeElem], N'$.JobFunctionID'), N'')) = LOWER(CAST(pjf.[JobFunctionID] AS NVARCHAR(36)))
                 AND TRY_CONVERT(INT, JSON_VALUE(fe.[SafeElem], N'$.Sequence')) = pjf.[Sequence]
                 AND TRY_CONVERT(DECIMAL(5, 4), JSON_VALUE(fe.[SafeElem], N'$.Confidence')) = pjf.[Confidence]
          )
   );
GO

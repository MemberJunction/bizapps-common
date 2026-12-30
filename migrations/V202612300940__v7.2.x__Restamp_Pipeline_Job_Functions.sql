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
-- Ownership safety: a person may also enter Source = 'Manual' with a populated
-- Confidence via the PersonJobFunction form. Therefore this migration ONLY
-- restamps rows with POSITIVE historical pipeline ownership from Record Process
-- 7E030001-A101-4B01-8C01-000000000001 (either a Pipeline FeatureValue row for
-- JobFunctions or a Succeeded ProcessRunDetail payload matching BOTH PersonID
-- and JobFunctionID). Ambiguous rows without pipeline evidence keep 'Manual'.
--
-- Data only: no DDL changes, no CodeGen output follows.
-- Idempotent: a second run matches zero rows.
-- =============================================================================

UPDATE pjf
   SET [Source] = N'Derived'
  FROM [${flyway:defaultSchema}].[PersonJobFunction] pjf
 WHERE pjf.[Source] = N'Manual'
   AND pjf.[Confidence] IS NOT NULL
   AND (
       EXISTS (
           SELECT 1
             FROM [${mjSchema}].[FeatureValue] fv
            WHERE fv.[RecordProcessID] = '7E030001-A101-4B01-8C01-000000000001'
              AND fv.[FeatureName] = N'JobFunctions'
              AND fv.[Source] = N'Pipeline'
              AND (
                  LOWER(fv.[RecordID]) = LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
                  OR LOWER(fv.[RecordID]) = N'id|' + LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
              )
              AND LOWER(ISNULL(fv.[ValueJSON], N'')) LIKE N'%' + LOWER(CAST(pjf.[JobFunctionID] AS NVARCHAR(36))) + N'%'
       )
       OR EXISTS (
           SELECT 1
             FROM [${mjSchema}].[ProcessRunDetail] prd
             INNER JOIN [${mjSchema}].[ProcessRun] pr
                ON pr.[ID] = prd.[ProcessRunID]
            WHERE pr.[RecordProcessID] = '7E030001-A101-4B01-8C01-000000000001'
              AND prd.[Status] = N'Succeeded'
              AND (
                  LOWER(prd.[RecordID]) = LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
                  OR LOWER(prd.[RecordID]) = N'id|' + LOWER(CAST(pjf.[PersonID] AS NVARCHAR(36)))
              )
              AND LOWER(ISNULL(prd.[ResultPayload], N'')) LIKE N'%' + LOWER(CAST(pjf.[JobFunctionID] AS NVARCHAR(36))) + N'%'
       )
   );
GO

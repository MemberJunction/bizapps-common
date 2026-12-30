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
-- Without this restamp, previously derived rows would remain frozen as Manual.
--
-- The pipeline always populated Confidence; manual entries via the UI leave
-- Confidence NULL, so rows entered by people retain Source = 'Manual'.
--
-- Data only: no DDL changes, no CodeGen output follows.
-- Idempotent: a second run matches zero rows.
-- =============================================================================

UPDATE [${flyway:defaultSchema}].[PersonJobFunction]
   SET [Source] = N'Derived'
 WHERE [Source] = N'Manual' AND [Confidence] IS NOT NULL;
GO

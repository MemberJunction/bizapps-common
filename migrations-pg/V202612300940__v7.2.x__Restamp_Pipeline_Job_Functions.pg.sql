-- =============================================================================
-- Migration: V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.pg.sql
-- PostgreSQL counterpart of migrations/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql.
--
-- One-time data fix: restamp PersonJobFunction rows written by the
-- "Job Function and Seniority Derivation" pipeline before its Feature Pipeline
-- output mapping stamped rows Source = 'Derived'.
--
-- Ownership safety: requires exact row-creation provenance matching pjf."ID"
-- inside writeBack.createdChildIDs (or legacy writeBack.createdChildID) of a
-- Succeeded, non-DryRun ProcessRunDetail for Record Process
-- 7E030001-A101-4B01-8C01-000000000001. Dry runs, shadow challengers, and any
-- manual or ambiguous rows keep 'Manual'.
--
-- Data only: no DDL changes, idempotent.
-- =============================================================================

UPDATE ${flyway:defaultSchema}."PersonJobFunction" pjf
   SET "Source" = 'Derived'
 WHERE pjf."Source" = 'Manual'
   AND pjf."Confidence" IS NOT NULL
   AND EXISTS (
       SELECT 1
         FROM ${mjSchema}."ProcessRunDetail" prd
         INNER JOIN ${mjSchema}."ProcessRun" pr
            ON pr."ID" = prd."ProcessRunID"
        WHERE pr."RecordProcessID" = '7E030001-A101-4B01-8C01-000000000001'
          AND pr."DryRun" = FALSE
          AND prd."Status" = 'Succeeded'
          AND (
              LOWER(prd."RecordID") = LOWER(pjf."PersonID"::text)
              OR LOWER(prd."RecordID") = 'id|' || LOWER(pjf."PersonID"::text)
          )
          AND prd."ResultPayload" IS JSON OBJECT
          AND (
              (
                  jsonb_typeof((prd."ResultPayload"::jsonb) -> 'writeBack' -> 'createdChildIDs') = 'array'
                  AND EXISTS (
                      SELECT 1
                        FROM jsonb_array_elements_text((prd."ResultPayload"::jsonb) -> 'writeBack' -> 'createdChildIDs') AS child_id(val)
                       WHERE LOWER(child_id.val) = LOWER(pjf."ID"::text)
                  )
              )
              OR LOWER(COALESCE((prd."ResultPayload"::jsonb) -> 'writeBack' ->> 'createdChildID', '')) = LOWER(pjf."ID"::text)
          )
   );

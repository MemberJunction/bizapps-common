-- =============================================================================
-- Migration: V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.pg.sql
-- PostgreSQL counterpart of migrations/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql.
--
-- One-time data fix: restamp PersonJobFunction rows written by the
-- "Job Function and Seniority Derivation" pipeline before its Feature Pipeline
-- output mapping stamped rows Source = 'Derived'.
--
-- Ownership safety: requires ALL FOUR invariants before restamping:
--   1. Source = 'Manual' AND Confidence IS NOT NULL.
--   2. Never edited in place ("__mj_UpdatedAt" = "__mj_CreatedAt" AND no
--      RecordChange row with Type = 'Update' exists for pjf."ID").
--   3. Exact pjf."ID" match inside writeBack.createdChildIDs (or legacy
--      writeBack.createdChildID) of a Succeeded, non-DryRun ProcessRunDetail
--      for Record Process 7E030001-A101-4B01-8C01-000000000001 and same PersonID.
--   4. Matching (JobFunctionID, Sequence, Confidence) item inside that same
--      ProcessRunDetail's output.Functions array.
-- Any manually corrected, dry-run, challenger, manual, or ambiguous row retains
-- Source = 'Manual'.
--
-- Data only: no DDL changes, idempotent.
-- =============================================================================

UPDATE ${flyway:defaultSchema}."PersonJobFunction" pjf
   SET "Source" = 'Derived'
 WHERE pjf."Source" = 'Manual'
   AND pjf."Confidence" IS NOT NULL
   AND pjf."__mj_UpdatedAt" = pjf."__mj_CreatedAt"
   AND NOT EXISTS (
       SELECT 1
         FROM ${mjSchema}."RecordChange" rc
        WHERE rc."Type" = 'Update'
          AND (
              LOWER(rc."RecordID") = LOWER(pjf."ID"::text)
              OR LOWER(rc."RecordID") = 'id|' || LOWER(pjf."ID"::text)
          )
   )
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
          AND jsonb_typeof((prd."ResultPayload"::jsonb) -> 'output' -> 'Functions') = 'array'
          AND EXISTS (
              SELECT 1
                FROM jsonb_array_elements((prd."ResultPayload"::jsonb) -> 'output' -> 'Functions') AS fn(elem)
               WHERE LOWER(COALESCE(fn.elem ->> 'JobFunctionID', '')) = LOWER(pjf."JobFunctionID"::text)
                 AND (fn.elem ->> 'Sequence') ~ '^[0-9]+$'
                 AND (fn.elem ->> 'Sequence')::int = pjf."Sequence"
                 AND (fn.elem ->> 'Confidence') ~ '^[0-9]+(\.[0-9]+)?$'
                 AND ROUND((fn.elem ->> 'Confidence')::numeric, 4) = pjf."Confidence"
          )
   );

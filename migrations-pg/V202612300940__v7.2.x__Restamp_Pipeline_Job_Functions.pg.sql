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
--      ProcessRunDetail's output.Functions array, with every JSON and numeric
--      conversion guarded inside CASE expressions and arbitrary-precision
--      numeric comparisons so malformed/overflowing historical payloads or
--      planner predicate reordering can never abort deployment.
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
          AND (
              EXISTS (
                  SELECT 1
                    FROM jsonb_array_elements_text(
                        CASE
                            WHEN prd."ResultPayload" IS JSON OBJECT
                             AND jsonb_typeof((prd."ResultPayload"::jsonb) -> 'writeBack' -> 'createdChildIDs') = 'array'
                            THEN (prd."ResultPayload"::jsonb) -> 'writeBack' -> 'createdChildIDs'
                            ELSE '[]'::jsonb
                        END
                    ) AS child_id(val)
                   WHERE LOWER(child_id.val) = LOWER(pjf."ID"::text)
              )
              OR (
                  CASE
                      WHEN prd."ResultPayload" IS JSON OBJECT
                      THEN LOWER(COALESCE((prd."ResultPayload"::jsonb) -> 'writeBack' ->> 'createdChildID', ''))
                      ELSE ''
                  END = LOWER(pjf."ID"::text)
              )
          )
          AND EXISTS (
              SELECT 1
                FROM jsonb_array_elements(
                    CASE
                        WHEN prd."ResultPayload" IS JSON OBJECT
                         AND jsonb_typeof((prd."ResultPayload"::jsonb) -> 'output' -> 'Functions') = 'array'
                        THEN (prd."ResultPayload"::jsonb) -> 'output' -> 'Functions'
                        ELSE '[]'::jsonb
                    END
                ) AS fn(elem)
               WHERE jsonb_typeof(fn.elem) = 'object'
                 AND LOWER(COALESCE(fn.elem ->> 'JobFunctionID', '')) = LOWER(pjf."JobFunctionID"::text)
                 AND CASE
                         WHEN (fn.elem ->> 'Sequence') ~ '^[0-9]+$'
                         THEN (fn.elem ->> 'Sequence')::numeric = pjf."Sequence"::numeric
                         ELSE FALSE
                     END
                 AND CASE
                         WHEN (fn.elem ->> 'Confidence') ~ '^[0-9]+(\.[0-9]+)?$'
                         THEN ROUND((fn.elem ->> 'Confidence')::numeric, 4) = pjf."Confidence"
                         ELSE FALSE
                     END
          )
   );

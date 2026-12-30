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
-- Uses imperative PL/pgSQL with an explicit EXCEPTION block around jsonb and
-- numeric parsing so malformed JSON, non-representable jsonb values (such as
-- 1e1000000 or NUL escapes), overflowing sequences, or planner predicate
-- reordering can never abort deployment.
--
-- Data only: no DDL changes, idempotent.
-- =============================================================================

DO $$
DECLARE
    v_target_rp    CONSTANT UUID := '7E030001-A101-4B01-8C01-000000000001';
    v_pjf          RECORD;
    v_prd          RECORD;
    v_payload      JSONB;
    v_writeback    JSONB;
    v_child_ids    JSONB;
    v_functions    JSONB;
    v_id_matched   BOOLEAN;
    v_fn_matched   BOOLEAN;
    v_elem         JSONB;
    v_seq_text     TEXT;
    v_conf_text    TEXT;
    v_matched_run  BOOLEAN;
BEGIN
    FOR v_pjf IN
        SELECT pjf."ID",
               pjf."PersonID",
               pjf."JobFunctionID",
               pjf."Sequence",
               pjf."Confidence"
          FROM ${flyway:defaultSchema}."PersonJobFunction" pjf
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
    LOOP
        v_matched_run := FALSE;

        FOR v_prd IN
            SELECT prd."ResultPayload"
              FROM ${mjSchema}."ProcessRunDetail" prd
              INNER JOIN ${mjSchema}."ProcessRun" pr
                 ON pr."ID" = prd."ProcessRunID"
             WHERE pr."RecordProcessID" = v_target_rp
               AND pr."DryRun" = FALSE
               AND prd."Status" = 'Succeeded'
               AND prd."ResultPayload" IS NOT NULL
               AND (
                   LOWER(prd."RecordID") = LOWER(v_pjf."PersonID"::text)
                   OR LOWER(prd."RecordID") = 'id|' || LOWER(v_pjf."PersonID"::text)
               )
        LOOP
            BEGIN
                v_payload := v_prd."ResultPayload"::jsonb;
            EXCEPTION
                WHEN data_exception THEN
                    CONTINUE;
            END;

            IF jsonb_typeof(v_payload) <> 'object' THEN
                CONTINUE;
            END IF;

            v_writeback := v_payload -> 'writeBack';
            IF jsonb_typeof(v_writeback) <> 'object' THEN
                CONTINUE;
            END IF;

            v_id_matched := FALSE;
            v_child_ids := v_writeback -> 'createdChildIDs';
            IF jsonb_typeof(v_child_ids) = 'array' THEN
                SELECT EXISTS (
                    SELECT 1
                      FROM jsonb_array_elements_text(v_child_ids) AS child_id(val)
                     WHERE LOWER(child_id.val) = LOWER(v_pjf."ID"::text)
                ) INTO v_id_matched;
            END IF;

            IF NOT v_id_matched
               AND jsonb_typeof(v_writeback -> 'createdChildID') = 'string'
               AND LOWER(v_writeback ->> 'createdChildID') = LOWER(v_pjf."ID"::text)
            THEN
                v_id_matched := TRUE;
            END IF;

            IF NOT v_id_matched THEN
                CONTINUE;
            END IF;

            v_functions := v_payload -> 'output' -> 'Functions';
            IF jsonb_typeof(v_functions) <> 'array' THEN
                CONTINUE;
            END IF;

            v_fn_matched := FALSE;
            FOR v_elem IN
                SELECT elem FROM jsonb_array_elements(v_functions) AS elem
            LOOP
                IF jsonb_typeof(v_elem) <> 'object' THEN
                    CONTINUE;
                END IF;
                IF LOWER(COALESCE(v_elem ->> 'JobFunctionID', '')) <> LOWER(v_pjf."JobFunctionID"::text) THEN
                    CONTINUE;
                END IF;

                v_seq_text := v_elem ->> 'Sequence';
                v_conf_text := v_elem ->> 'Confidence';
                IF v_seq_text IS NULL OR v_conf_text IS NULL THEN
                    CONTINUE;
                END IF;
                IF v_seq_text !~ '^[0-9]+$' OR v_conf_text !~ '^[0-9]+(\.[0-9]+)?$' THEN
                    CONTINUE;
                END IF;

                BEGIN
                    IF v_seq_text::numeric = v_pjf."Sequence"::numeric
                       AND ROUND(v_conf_text::numeric, 4) = v_pjf."Confidence"
                    THEN
                        v_fn_matched := TRUE;
                        EXIT;
                    END IF;
                EXCEPTION
                    WHEN data_exception THEN
                        CONTINUE;
                END;
            END LOOP;

            IF v_fn_matched THEN
                v_matched_run := TRUE;
                EXIT;
            END IF;
        END LOOP;

        IF v_matched_run THEN
            UPDATE ${flyway:defaultSchema}."PersonJobFunction"
               SET "Source" = 'Derived'
             WHERE "ID" = v_pjf."ID"
               AND "Source" = 'Manual';
        END IF;
    END LOOP;
END $$;

-- =============================================================================
-- Migration: V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.pg.sql
-- PostgreSQL counterpart of migrations/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql.
--
-- One-time data fix: restamp PersonJobFunction rows written by the
-- "Job Function and Seniority Derivation" pipeline before its Feature Pipeline
-- output mapping stamped rows Source = 'Derived'.
--
-- Ownership safety: requires positive historical pipeline evidence from Record
-- Process 7E030001-A101-4B01-8C01-000000000001 (FeatureValue or Succeeded
-- ProcessRunDetail matching BOTH PersonID and JobFunctionID). Legitimate Manual
-- assignments with populated Confidence and no pipeline provenance keep 'Manual'.
--
-- Data only: no DDL changes, idempotent.
-- =============================================================================

UPDATE ${flyway:defaultSchema}."PersonJobFunction" pjf
   SET "Source" = 'Derived'
 WHERE pjf."Source" = 'Manual'
   AND pjf."Confidence" IS NOT NULL
   AND (
       EXISTS (
           SELECT 1
             FROM ${mjSchema}."FeatureValue" fv
            WHERE fv."RecordProcessID" = '7E030001-A101-4B01-8C01-000000000001'
              AND fv."FeatureName" = 'JobFunctions'
              AND fv."Source" = 'Pipeline'
              AND (
                  LOWER(fv."RecordID") = LOWER(pjf."PersonID"::text)
                  OR LOWER(fv."RecordID") = 'id|' || LOWER(pjf."PersonID"::text)
              )
              AND POSITION(LOWER(pjf."JobFunctionID"::text) IN LOWER(COALESCE(fv."ValueJSON", ''))) > 0
       )
       OR EXISTS (
           SELECT 1
             FROM ${mjSchema}."ProcessRunDetail" prd
             INNER JOIN ${mjSchema}."ProcessRun" pr
                ON pr."ID" = prd."ProcessRunID"
            WHERE pr."RecordProcessID" = '7E030001-A101-4B01-8C01-000000000001'
              AND prd."Status" = 'Succeeded'
              AND (
                  LOWER(prd."RecordID") = LOWER(pjf."PersonID"::text)
                  OR LOWER(prd."RecordID") = 'id|' || LOWER(pjf."PersonID"::text)
              )
              AND POSITION(LOWER(pjf."JobFunctionID"::text) IN LOWER(COALESCE(prd."ResultPayload", ''))) > 0
       )
   );

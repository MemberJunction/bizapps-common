-- =============================================================================
-- Migration: V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.pg.sql
-- PostgreSQL counterpart of migrations/V202612300940__v7.2.x__Restamp_Pipeline_Job_Functions.sql.
--
-- One-time data fix: restamp PersonJobFunction rows written by the
-- "Job Function and Seniority Derivation" pipeline before its Feature Pipeline
-- output mapping stamped rows Source = 'Derived'.
--
-- Data only: no DDL changes, idempotent.
-- =============================================================================

UPDATE ${flyway:defaultSchema}."PersonJobFunction"
   SET "Source" = 'Derived'
 WHERE "Source" = 'Manual' AND "Confidence" IS NOT NULL;

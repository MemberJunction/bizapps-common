-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608260845__v5.36.x__Organizations_CascadeDeletes_Off.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

/* Shipped Open App entities must not have CascadeDeletes = 1. */
/* V202605131500 turned it on for Organizations so CodeGen would emit cascade */
/* cleanup in spDeleteOrganization; on a joined DB that walk included Orders. */
/* Do not edit that historical V. This flip plus the stripped delete proc in */
/* V202608252150 restores consumer-blind deletes: FK violations if children exist. */
UPDATE "__mj"."Entity" SET "CascadeDeletes" = FALSE
WHERE
  "Name" = 'MJ_BizApps_Common: Organizations' AND "CascadeDeletes" = TRUE;

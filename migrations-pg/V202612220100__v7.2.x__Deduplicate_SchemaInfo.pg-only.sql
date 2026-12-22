-- ============================================================================
-- PostgreSQL-only forward migration: deduplicate SchemaInfo and normalize
-- Entity.SchemaName casing for __mj_bizappscommon
-- ============================================================================
-- 1. Ensures __mj."SchemaInfo" contains a single canonical row for
--    __mj_bizappscommon (ID 0a9f0fdd-cd4d-4892-ba45-85722b982032) with
--    CanonicalSchemaName = '__mj_BizAppsCommon' and EntityNamePrefix =
--    'MJ_BizApps_Common: ', removing the duplicate mixed-case row
--    (870e2e72-9916-479c-82e0-e4548a7a9d06) and any other case-variant rows.
-- 2. Normalizes mixed-case Entity.SchemaName values ('__mj_BizAppsCommon',
--    introduced by V202611061600 for the three Consent entities) to the
--    physical lowercase PostgreSQL schema name '__mj_bizappscommon' so
--    vwEntities joins cleanly to SchemaInfo and emits valid CodeNames.
--
-- Safe and idempotent on both fresh PostgreSQL installs and upgraded databases.
-- ============================================================================

SET standard_conforming_strings = on;

DO $mj$
DECLARE
  v_canonical_id CONSTANT UUID := '0a9f0fdd-cd4d-4892-ba45-85722b982032'::uuid;
  v_keep_id UUID;
BEGIN
  SELECT "ID"
    INTO v_keep_id
    FROM ${mjSchema}."SchemaInfo"
   WHERE LOWER("SchemaName") = '__mj_bizappscommon'
   ORDER BY
     ("ID" = v_canonical_id) DESC,
     ("EntityNamePrefix" IS NOT NULL) DESC,
     ("SchemaName" = '__mj_bizappscommon') DESC,
     "__mj_CreatedAt" ASC,
     "ID" ASC
   LIMIT 1;

  IF v_keep_id IS NULL THEN
    INSERT INTO ${mjSchema}."SchemaInfo" (
      "ID",
      "SchemaName",
      "EntityIDMin",
      "EntityIDMax",
      "Comments",
      "Description",
      "EntityNamePrefix",
      "EntityNameSuffix",
      "CanonicalSchemaName"
    )
    VALUES (
      v_canonical_id,
      '__mj_bizappscommon',
      1,
      1000000,
      NULL,
      'Common business application entities shared across apps: Person, Organization, Address, ContactMethod, Relationship',
      'MJ_BizApps_Common: ',
      NULL,
      '__mj_BizAppsCommon'
    )
    ON CONFLICT ("ID") DO NOTHING;
  ELSE
    DELETE FROM ${mjSchema}."SchemaInfo"
     WHERE LOWER("SchemaName") = '__mj_bizappscommon'
       AND "ID" <> v_keep_id;

    UPDATE ${mjSchema}."SchemaInfo"
       SET "SchemaName"          = '__mj_bizappscommon',
           "CanonicalSchemaName" = '__mj_BizAppsCommon',
           "EntityIDMin"         = 1,
           "EntityIDMax"         = 1000000,
           "EntityNamePrefix"    = 'MJ_BizApps_Common: ',
           "EntityNameSuffix"    = NULL,
           "Comments"            = CASE
                                     WHEN "Comments" = 'Auto-created by CodeGen. Please update EntityIDMin and EntityIDMax to appropriate values for this schema.'
                                     THEN NULL
                                     ELSE "Comments"
                                   END,
           "__mj_UpdatedAt"      = NOW() AT TIME ZONE 'UTC'
     WHERE "ID" = v_keep_id;
  END IF;

  UPDATE ${mjSchema}."Entity"
     SET "SchemaName"     = '__mj_bizappscommon',
         "__mj_UpdatedAt" = NOW() AT TIME ZONE 'UTC'
   WHERE LOWER("SchemaName") = '__mj_bizappscommon'
     AND "SchemaName" <> '__mj_bizappscommon';
END $mj$;

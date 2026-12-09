-- =============================================================================
-- Migration: V202609092230__v5.41.x__ActivitySync_Describe_Exclusion_Window_And_IsActive.pg.sql
-- Description: Describe ActivitySyncExclusion.IsEnabled/EffectiveFrom/EffectiveTo
--              and ActivitySyncProviderType.IsActive via COMMENT ON COLUMN and
--              mirror to EntityField.Description where AutoUpdateDescription = TRUE.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

COMMENT ON COLUMN ${flyway:defaultSchema}."ActivitySyncExclusion"."IsEnabled" IS
    'Whether this exclusion is in force. Unchecked, it is ignored entirely and the messages it names are qualified as if it did not exist.';

COMMENT ON COLUMN ${flyway:defaultSchema}."ActivitySyncExclusion"."EffectiveFrom" IS
    'Start of the window of MESSAGES this exclusion covers, matched against the item''s own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no lower bound. This is deliberately different from ActivitySyncConnection.StartAt, which is evaluated against the clock: setting this to today does not mean "exclude from today onwards", it means "exclude messages dated today or later", so a later backfill of older mail is not covered by it. Item time is also what keeps a re-run reproducible, so the run log can answer which rule excluded a message and give the same answer next time.';

COMMENT ON COLUMN ${flyway:defaultSchema}."ActivitySyncExclusion"."EffectiveTo" IS
    'End of the window of MESSAGES this exclusion covers, matched against the item''s own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no upper bound. Inclusive of the instant given, matching how ActivitySyncRule DateFrom/DateTo compare. See EffectiveFrom for why this is item time rather than clock time.';

COMMENT ON COLUMN ${flyway:defaultSchema}."ActivitySyncProviderType"."IsActive" IS
    'Whether this connector type may run. Unchecked, every connection using it refuses on its next fleet tick and reports Status = Error with the reason, rather than appearing to sync -- and each returns to Active by itself once the type is re-enabled and a run succeeds. Nothing is read from any mailbox while it is off.';

-- Mirror column comments into EntityField.Description where AutoUpdateDescription = TRUE
UPDATE ${mjSchema}."EntityField" AS ef
SET "Description" = col_description(c.oid, a.attnum),
    "__mj_UpdatedAt" = NOW()
FROM ${mjSchema}."Entity" AS e
JOIN pg_namespace AS n ON LOWER(n.nspname) = LOWER(e."SchemaName")
JOIN pg_class AS c ON c.relnamespace = n.oid AND c.relname = e."BaseTable"
JOIN pg_attribute AS a ON a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped
WHERE ef."EntityID" = e."ID"
  AND a.attname = ef."Name"
  AND LOWER(e."SchemaName") = LOWER('${flyway:defaultSchema}')
  AND ef."AutoUpdateDescription" = TRUE
  AND col_description(c.oid, a.attnum) IS NOT NULL
  AND (
      (e."BaseTable" = 'ActivitySyncExclusion'    AND ef."Name" IN ('IsEnabled', 'EffectiveFrom', 'EffectiveTo'))
   OR (e."BaseTable" = 'ActivitySyncProviderType' AND ef."Name" = 'IsActive')
  );

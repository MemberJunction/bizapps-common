-- Run after a fresh install as the non-superuser database owner, without
-- pre-existing schema grants. Fail even if Skyway reports every file applied.
DO $verify$
BEGIN
    IF (SELECT rolsuper FROM pg_roles WHERE rolname = current_user)
       OR NOT pg_has_role(current_user, 'mj_rls_bypass', 'MEMBER') THEN
        RAISE EXCEPTION 'Expected a non-superuser member of mj_rls_bypass';
    END IF;
    IF has_schema_privilege('mj_rls_bypass', '__mj_bizappscommon', 'CREATE')
       OR has_schema_privilege('mj_rls_bypass', '__mj', 'CREATE') THEN
        RAISE EXCEPTION 'Temporary CREATE privilege was not revoked';
    END IF;
    IF (SELECT count(*) FROM pg_proc
        WHERE pronamespace = '__mj_bizappscommon'::regnamespace
          AND proowner = 'mj_rls_bypass'::regrole AND prorettype = 'trigger'::regtype) < 9 THEN
        RAISE EXCEPTION 'Expected all nine ownership transfers';
    END IF;
    IF NOT EXISTS (SELECT FROM pg_index
                   WHERE indexrelid = '__mj."UQ_SchemaInfo_EntityNamePrefixSuffix"'::regclass
                     AND indnullsnotdistinct) THEN
        RAISE EXCEPTION 'SchemaInfo prefix uniqueness must include NULL suffixes';
    END IF;
    IF (SELECT count(*) FROM __mj."SchemaInfo" WHERE lower("SchemaName") = '__mj_bizappscommon') <> 1
       OR NOT EXISTS (SELECT FROM __mj."SchemaInfo"
                      WHERE "SchemaName" = '__mj_bizappscommon'
                        AND "CanonicalSchemaName" = '__mj_BizAppsCommon'
                        AND "EntityNamePrefix" = 'MJ_BizApps_Common: ' AND "EntityNameSuffix" IS NULL) THEN
        RAISE EXCEPTION 'Expected one canonical Common schema and prefix';
    END IF;
    IF EXISTS (
        SELECT FROM __mj."Entity" e
        JOIN information_schema.columns c ON c.table_schema = e."SchemaName" AND c.table_name = e."BaseView"
        LEFT JOIN __mj."EntityField" f ON f."EntityID" = e."ID" AND f."Name" = c.column_name
        WHERE e."SchemaName" = '__mj_bizappscommon' AND e."BaseTable" LIKE 'Activity%' AND f."ID" IS NULL
    ) THEN
        RAISE EXCEPTION 'An Activity view column would fail BaseEntity.Load because its field metadata is missing';
    END IF;
END;
$verify$;

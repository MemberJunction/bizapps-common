/** @type {import('@memberjunction/config').MJConfig} */
module.exports = {
  /**
   * MemberJunction v3.0 Minimal Distribution Configuration
   *
   * This config leverages the minimal configuration system where most settings
   * come from package defaults:
   * - Database settings → Environment variables (via config schema defaults)
   * - CodeGen settings → DEFAULT_CODEGEN_CONFIG (@memberjunction/codegen-lib)
   *
   * You only need to specify:
   * 1. Environment variables in .env file (database, auth)
   * 2. Deployment-specific settings (output paths, commands) - BELOW
   * 3. Any settings you want to override from the defaults
   */

  // ============================================================================
  // DEPLOYMENT-SPECIFIC CONFIGURATION (Required)
  // ============================================================================

  /**
   * Output paths for code generation
   * These are specific to this distribution's directory structure
   */
  entityPackageName: '@mj-biz-apps/common-entities',

  /**
   * Soft foreign key declarations consumed by `mj codegen` so a rebuild-from-zero
   * re-applies metadata-only FKs (such as vwPeople.CurrentOrganizationID -> Organization.ID)
   * without creating database constraints or altering vwPeople.
   */
  additionalSchemaInfo: 'codegen-schema-info.json',

  output: [
    { type: 'SQL', directory: './SQL Scripts/generated', appendOutputCode: true },
    {
      type: 'Angular',
      directory: './packages/Angular/src/lib/generated',
      options: [{ name: 'maxComponentsPerModule', value: 20 }],
    },
    { type: 'GraphQLServer', directory: './packages/Server/src/generated' },
    { type: 'ActionSubclasses', directory: './packages/Actions/src/generated' },
    { type: 'EntitySubclasses', directory: './packages/Entities/src/generated' },
    { type: 'DBSchemaJSON', directory: './Schema Files' },
  ],

  /**
   * Build commands to run after code generation
   * These are specific to this distribution's package structure
   */
  commands: [
    {
      workingDirectory: './packages/Entities',
      command: 'pnpm',
      args: ['run', 'build'],
      when: 'after',
    },
    {
      workingDirectory: './packages/Actions',
      command: 'pnpm',
      args: ['run', 'build'],
      when: 'after',
    },
    {
      workingDirectory: './packages/Server',
      command: 'pnpm',
      args: ['run', 'build'],
      when: 'after',
    },
    {
      workingDirectory: './packages/Angular',
      command: 'pnpm',
      args: ['run', 'build'],
      when: 'after',
    },
  ],

  // ============================================================================
  // OPTIONAL OVERRIDES
  // ============================================================================
  // Everything below this line is OPTIONAL. These settings have sensible defaults
  // in DEFAULT_SERVER_CONFIG and DEFAULT_CODEGEN_CONFIG.
  //
  // Uncomment and modify only if you need to override the defaults.
  // ============================================================================

  // ---------------------------------------------------------------------------
  // CodeGen Settings Overrides
  // ---------------------------------------------------------------------------
  // Default: [
  //   { name: 'mj_core_schema', value: '__mj' },
  //   { name: 'skip_database_generation', value: false },
  //   { name: 'recompile_mj_views', value: true },
  //   { name: 'auto_index_foreign_keys', value: true },
  // ]
  // settings: [
  //   { name: 'mj_core_schema', value: '__mj' },
  //   { name: 'skip_database_generation', value: false },
  //   { name: 'recompile_mj_views', value: true },
  //   { name: 'auto_index_foreign_keys', value: true },
  // ],

  // ---------------------------------------------------------------------------
  // Logging Overrides
  // ---------------------------------------------------------------------------
  // Default: { log: true, logFile: 'codegen.output.log', console: true }
  // logging: {
  //   log: true,
  //   logFile: 'codegen.output.log',
  //   console: true,
  // },

  // ---------------------------------------------------------------------------
  // New Entity Defaults Overrides
  // ---------------------------------------------------------------------------
  // Default v3.x settings for new entities
  testing: {
    checkModules: ['@mj-biz-apps/common-integration-tests'],
  },

  newEntityDefaults: {
    NameRulesBySchema: [
      { SchemaName: '${mj_core_schema}', EntityNamePrefix: 'MJ: ' },
      // BizApps family convention: prefix this app's entities so their MJ
      // entity names are globally unambiguous, e.g. 'MJ_BizApps_Common: People'.
      // Required before CodeGen on new tables (Activities) or they land unprefixed
      // and metadata/ lookups for 'MJ_BizApps_Common: Activity Types' miss.
      { SchemaName: '__mj_BizAppsCommon', EntityNamePrefix: 'MJ_BizApps_Common: ', EntityNameSuffix: '' },
    ],
  },

  // Allow-list: CodeGen this app's schema only (MJ >= 5.50 includeSchemas).
  // Unnamed schemas — core, siblings, never-seen client schemas — are excluded.
  includeSchemas: ['__mj_BizAppsCommon'],
  // Empty on purpose. includeSchemas is the scope; mj app install may append
  // here on a consumer host, so keep the key.
  excludeSchemas: [],
  /**
   * Schema → npm for peer entity classes this emit does NOT generate
   * (embeds + related-record collections). Distinct from:
   *   includeSchemas     — what this run generates
   *   entityPackageName  — the npm package this run writes (string form)
   * Core (__mj) always comes from @memberjunction/core-entities; do not list it.
   * Common is a leaf — no sibling Open Apps to import.
   */
  entityImportPackages: {},
  // excludeTables: [
  //   { schema: '%', table: 'sys%' },
  //   { schema: '%', table: 'flyway_schema_history' }
  // ],

  // ---------------------------------------------------------------------------
  // AI-Powered Advanced Generation Features
  // ---------------------------------------------------------------------------
  // Default v3.x: Several features enabled by default
  // advancedGeneration: {
  //   enableAdvancedGeneration: true,
  //   features: [
  //     { name: 'EntityNames', enabled: false },
  //     { name: 'DefaultInViewFields', enabled: true },
  //     { name: 'EntityDescriptions', enabled: false },
  //     { name: 'SmartFieldIdentification', enabled: true },
  //     { name: 'TransitiveJoinIntelligence', enabled: true },
  //     { name: 'FormLayoutGeneration', enabled: true },
  //     { name: 'ParseCheckConstraints', enabled: true },
  //   ],
  // },

  // ---------------------------------------------------------------------------
  // Migrations source
  // ---------------------------------------------------------------------------
  // `pnpm run mj:migrate` passes no --dir, so `mj migrate` reads this location and,
  // with DB_PLATFORM=postgresql, swaps it to ./migrations-pg. An explicit --dir
  // turns that swap off. Leave `mjRepoVersion` unset here: when it is set and no
  // --dir is given, `mj migrate` fetches MJ core's migrations instead of this repo's.
  migrationsLocation: 'filesystem:./migrations',

  // ---------------------------------------------------------------------------
  // SQL Output (for migrations)
  // ---------------------------------------------------------------------------
  // Default v3.x: enabled: true, folderPath: './migrations/v3/'
  // EntityField INSERTs from `mj codegen` land here when it runs from this repo's
  // root, not from MJ. Keep this the only SQLOutput key: a second one silently
  // replaces this one.
  SQLOutput: {
    enabled: true,
    folderPath: './migrations/codegen/',
    appendToFile: false,
    convertCoreSchemaToFlywayMigrationFile: true,
    omitRecurringScriptsFromLog: true,
    schemaPlaceholders: [
      // Order matters: more-specific schemas must come first because
      // substitution is run sequentially with a greedy regex. If '__mj'
      // were listed first, it would also match the '__mj' prefix of
      // '__mj_BizAppsCommon', producing '${mjSchema}_BizAppsCommon'.
      { schema: '__mj_BizAppsCommon', placeholder: '${flyway:defaultSchema}' },
      { schema: '__mj', placeholder: '${mjSchema}' }
    ]
  },

  // ---------------------------------------------------------------------------
  // Force Regeneration Options
  // ---------------------------------------------------------------------------
  // Default: All false (only regenerate on schema changes)
  // forceRegeneration: {
  //   enabled: false,
  //   baseViews: false,
  //   spCreate: false,
  //   spUpdate: false,
  //   spDelete: false,
  //   allStoredProcedures: false,
  //   indexes: false,
  //   fullTextSearch: false,
  // },

  // ---------------------------------------------------------------------------
  // Database Connection Overrides
  // ---------------------------------------------------------------------------
  // These come from DEFAULT_SERVER_CONFIG with environment variable defaults
  // dbHost: process.env.DB_HOST ?? 'localhost',
  // dbPort: process.env.DB_PORT ? parseInt(process.env.DB_PORT, 10) : 1433,
  // dbDatabase: process.env.DB_DATABASE,
  // dbUsername: process.env.DB_USERNAME,
  // dbPassword: process.env.DB_PASSWORD,
  // codeGenLogin: process.env.CODEGEN_DB_USERNAME,
  // codeGenPassword: process.env.CODEGEN_DB_PASSWORD,

  // ---------------------------------------------------------------------------
  // Server Settings Overrides
  // ---------------------------------------------------------------------------
  // These come from DEFAULT_SERVER_CONFIG
  // graphqlPort: process.env.GRAPHQL_PORT ?? 4000,
  // mjCoreSchema: process.env.MJ_CORE_SCHEMA ?? '__mj',
};

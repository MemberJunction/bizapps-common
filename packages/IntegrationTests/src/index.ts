/**
 * @mj-biz-apps/common-integration-tests — GraphQL-wire checks for the party directory.
 *
 * Importing this module registers every bundle on IntegrationCheckRegistry.
 * The standalone runner (`test-harnesses/integration.mjs`) and `mj test`
 * both load this package after `bootstrapIntegrationClient`, so every
 * Save / RunView / Load goes through MJAPI.
 *
 * BUNDLES
 *   common-world         CW1–CW3   commit COM-WORLD, verify all 99 canonical IDs, emit world-manifest.common.json
 *   people               P1–P5     person CRUD, filters, RunViews batch, entity_object
 *   organizations        O1–O3     hierarchy, every shipped type, denormalized type filter
 *   contacts-addresses   CA1–CA3   address links, contact exclusivity, primary email
 *   relationships        R1–R4     employment, exclusivity, person-to-person, status
 *   activities           A1–A8     types, regarding/xor/unresolved links, ExternalID, sync, ArtifactID hybrid, MeaningfulnessScore
 *   activity-sync        AS-*      Common.SyncActivities over GraphQL on a sandbox host (fixture mail + calendar)
 *   party-lookup         PL1–PL3   party lookup queries: prefix, email/website domain, literal wildcards
 *   sender-identities    SI1–SI3   company sender identities: normalisation, duplicates, single default
 *   company-org-mirror   CM1–CM4   MJ: Companies -> Organization mirroring, LinkedCompanyID uniqueness, Sync RPC
 *   consent-bridge       CB1–CB2   ContactPreferenceEngine wide opt-out cascade, MatchedIDs, null public attribution
 *   user-employee-person-sync UES1–UES4 opt-in Users/Employees -> People sync (DryRun, link/create/dedup, conflicts, status)
 */
import { LoadGeneratedEntities } from '@mj-biz-apps/common-entities';

LoadGeneratedEntities();

export * from './entity-names.js';
export * from './wire.js';
export * from './world/world.js';
export * from './world/canonical-ids.js';
export * from './world/export-world-manifest.js';
export * from './world/load-world.js';
export * from './world/activity-hybrid-world.js';
export * from './checks/common-world.checks.js';
export * from './checks/people.checks.js';
export * from './checks/organizations.checks.js';
export * from './checks/contacts-addresses.checks.js';
export * from './checks/relationships.checks.js';
export * from './checks/activities.checks.js';
export * from './checks/activity-sync.checks.js';
export * from './checks/activity-sync-consent.checks.js';
export * from './checks/activity-sync-standing.checks.js';
export * from './checks/party-lookup.checks.js';
export * from './checks/sender-identities.checks.js';
export * from './checks/company-org-mirror.checks.js';
export * from './checks/consent-bridge.checks.js';
export * from './checks/user-employee-person-sync.checks.js';
export * from './checks/hiring-signals-and-position-changes.checks.js';

export function LoadCommonIntegrationTests(): void {
    // side-effect import is the registration
}

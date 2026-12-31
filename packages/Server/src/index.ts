/**
 * BizApps Common Server Bootstrap
 *
 * Server-side bootstrap package for the BizApps Common Open App.
 * Ensures all entity subclasses, action subclasses, and GraphQL resolvers
 * are registered with the MJ class factory.
 */

// Import entity and action packages to trigger @RegisterClass decorators
import '@mj-biz-apps/common-entities';
import '@mj-biz-apps/common-actions';

// Server-side entity subclasses — must come after common-entities so
// @RegisterClass auto-increment gives these higher priority
import '@mj-biz-apps/common-core-entities-server';
import { LoadActivitySyncEngine } from '@mj-biz-apps/common-activity-sync';
import { LoadSyncActivitiesAction } from './custom/sync-activities.action.js';
import { LoadLogActivityAction } from './custom/log-activity.action.js';
import { LoadGetPartySignalsAction } from './custom/get-party-signals.action.js';
import { LoadGraphTransportFactory } from './custom/graph-transport-factory.js';
import { LoadLiveMailboxPolicyFromEnv } from './custom/live-mailbox-policy.js';
import { LoadActivitySyncSandboxFromEnv } from './custom/activity-sync-sandbox.js';
import { LoadActivityContentCipher } from './custom/activity-content-cipher.js';
import { LoadBizAppsCommonConsentBridge } from './custom/consent-bridge.js';
import { LoadBizAppsCommonInboxMessageActions } from './custom/inbox-message-actions.js';
import { LoadCommonPersonCommunicationPrincipal } from './custom/person-communication-principal.js';
import { LoadJobFunctionSeniorityInferProcessor } from './custom/job-function-seniority.processor.js';
import { LoadCommonRecordDigestProviders } from './custom/record-digest-providers.js';

// Import generated GraphQL resolvers
import './generated/generated.js';

// Import generated class registrations manifest
import { CLASS_REGISTRATIONS } from './generated/class-registrations-manifest.js';

// Re-export the manifest for consumers
export { CLASS_REGISTRATIONS } from './generated/class-registrations-manifest.js';

import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';

const __dirname = fileURLToPath(new URL('.', import.meta.url));

/** Absolute paths to the generated resolver files, for use with createMJServer() */
export const RESOLVER_PATHS = [resolve(__dirname, 'generated/generated.{js,ts}')];

/**
 * Bootstrap function called by DynamicPackageLoader during MJAPI startup.
 * The static imports above handle all registration; this function ensures
 * the module is fully evaluated.
 */
export function LoadBizAppsCommonServer(): void {
    // Static imports above ensure all classes are registered.
    // This function exists as the startupExport entry point for DynamicPackageLoader.
    LoadActivitySyncEngine();
    LoadSyncActivitiesAction();
    LoadLogActivityAction();
    // The one server-side answer to "which organizations and people are our customers", unioned
    // from every query apps ship in the Party Signals category. Explorer uses the client store;
    // Skip, agents, MCP and reports come through here so the two definitions cannot drift.
    LoadGetPartySignalsAction();
    // Registers the seam that turns a connection's CredentialsRef into a live Graph transport.
    // Nothing about this enables a live read on its own — the provider still refuses until this
    // host attests that its app registration is scoped.
    LoadGraphTransportFactory();
    // And that attestation, when this deployment has one. Absent, every live read stays refused;
    // partially configured, this THROWS during bootstrap rather than leaving a misleading refusal.
    LoadLiveMailboxPolicyFromEnv();
    // Wraps the factory above so a `sandbox:` CredentialsRef is never looked up as a credential, and
    // is served from fixtures when ACTIVITY_SYNC_SANDBOX_DIR is set. Must follow both calls above: it
    // wraps the registered factory and refuses to start on a host that also allows live fetch.
    LoadActivitySyncSandboxFromEnv();
    // And the cipher that protects content captured from messages the engine declined to ingest.
    // Registering it turns nothing on: retention is off unless a policy asks for it. What it does is
    // make the engine's refusal, when a policy DOES ask, be about the policy rather than about this
    // host being half-wired.
    LoadActivityContentCipher();
    // Registers the communication consent bridge connecting Common's ContactPreferenceEngine
    // to MemberJunction Core's BaseCommunicationConsentBridge seam.
    LoadBizAppsCommonConsentBridge();
    // Registers BizApps Common's Axis 5 Inbox contextual message actions (link Person, link Organization,
    // log manual communication with explicit consent) with MJGlobal ClassFactory.
    LoadBizAppsCommonInboxMessageActions();
    // Registers MJ_BizApps_Common: People's communication principal driver so MJ Communications
    // resolves Person.Email + active ContactMethod endpoints without changing non-principal callers.
    LoadCommonPersonCommunicationPrincipal();
    // Registers the pre-cache structural validator for the Job Function & Seniority Feature Pipelines.
    LoadJobFunctionSeniorityInferProcessor();
    // Registers BizApps Common's Record Digest source providers (`common.person.relationships`,
    // `common.party.activities`, `common.org.people`, `common.org.relationships`).
    LoadCommonRecordDigestProviders();
}

export { SyncActivitiesAction, LoadSyncActivitiesAction } from './custom/sync-activities.action.js';
export {
    DEFAULT_SERVER_LIMITS,
    SERVER_LIMITS_BOUNDS,
    ResolveServerLimits,
    RegisterServerLimits,
    ResetServerLimits,
    GetRegisteredServerLimits,
    type ServerLimitBounds,
    type ServerRunawayGuardsConfig,
    type ServerTuningConfig,
    type ServerLimitsConfig,
    type ServerLimitsOverride,
} from './custom/limits.config.js';
export { LogActivityAction, LoadLogActivityAction } from './custom/log-activity.action.js';
export { GetPartySignalsAction, LoadGetPartySignalsAction } from './custom/get-party-signals.action.js';
export { GraphTransportFactory, LoadGraphTransportFactory } from './custom/graph-transport-factory.js';
export {
    ENV_SANDBOX_DIR,
    LoadActivitySyncSandboxFromEnv,
    SANDBOX_DISABLED_REFUSAL,
    SANDBOX_REF_PREFIX,
    SandboxAwareTransportFactory,
    SandboxNoEmployeeSource,
    SandboxOwnedAccountsSource,
    SandboxUnreadableSource,
} from './custom/activity-sync-sandbox.js';
export { MJActivityContentCipher, LoadActivityContentCipher } from './custom/activity-content-cipher.js';
export {
    BIZAPPS_COMMON_BRIDGE_KEY,
    BizAppsCommonConsentBridge,
    LoadBizAppsCommonConsentBridge,
    MapCoreConsentSource,
} from './custom/consent-bridge.js';
export {
    LoadLiveMailboxPolicyFromEnv,
    ENV_GROUP,
    ENV_ACCEPTED_RISK,
    ENV_CONFIRMED_BY,
    ENV_CONFIRMED_AT,
} from './custom/live-mailbox-policy.js';
export {
    LinkMessageToPersonAction,
    LinkMessageToOrganizationAction,
    LogPersonCommunicationAction,
    LoadBizAppsCommonInboxMessageActions,
} from './custom/inbox-message-actions.js';
export {
    COMMON_PERSON_PRINCIPAL_DRIVER_CLASS,
    CommonPersonCommunicationPrincipal,
    LoadCommonPersonCommunicationPrincipal,
    computePersonEndpointHash,
    normalizePersonEndpointAddress,
    type NormalizedPersonEndpointAddress,
} from './custom/person-communication-principal.js';
export {
    JobFunctionSeniorityInferProcessor,
    LoadJobFunctionSeniorityInferProcessor,
    ValidateJobFunctionSeniorityPayload,
    JOB_FUNCTION_SENIORITY_PROCESSOR_KEY,
    MIN_CLASSIFICATION_CONFIDENCE,
    type ValidatedJobFunctionItem,
    type JobFunctionSeniorityValidationOutcome,
} from './custom/job-function-seniority.processor.js';
export {
    COMMON_DIGEST_OWNER_APP,
    COMMON_DIGEST_TYPE_KEYS,
    COMMON_DIGEST_PROVIDER_KEYS,
    SanitizeDigestEvidenceText,
    CommonPersonRelationshipsDigestProvider,
    CommonPartyActivitiesDigestProvider,
    CommonOrgPeopleDigestProvider,
    CommonOrgRelationshipsDigestProvider,
    CreateCommonRecordDigestProviders,
    RegisterCommonRecordDigestProviders,
    LoadCommonRecordDigestProviders,
    type RecordDigestSourceKindLike,
    type RecordDigestTrustTierLike,
    type RecordDigestIdentityStatusLike,
    type RecordDigestLimitReasonLike,
    type RecordDigestEpochScopeKindLike,
    type RecordDigestBuildLimitsLike,
    type RecordDigestProfileInputLike,
    type RecordDigestTypeSourceLike,
    type RecordDigestTypeLike,
    type RecordDigestEvidenceItemLike,
    type RecordDigestDisambiguationCandidateLike,
    type RecordDigestRevocationDependencyLike,
    type RecordDigestSourceEstimateLike,
    type RecordDigestSourceValidationResultLike,
    type RecordDigestCollectionContextLike,
    type RecordDigestCollectionResultLike,
    type RecordDigestSourceProviderContract,
    type RecordDigestSourceProviderRegistryLike,
} from './custom/record-digest-providers.js';
export {
    COMMON_MOVER_ENTITIES,
    COMMON_EMPLOYEE_RELATIONSHIP_TYPE_ID,
    COMMON_EMAIL_CONTACT_TYPE_ID,
    COMMON_LINKEDIN_CONTACT_TYPE_ID,
    DEFAULT_MOVER_SYNC_PROVIDER,
    CommonApolloMoverSyncAdapter,
    CommonAmbiguousOrganizationError,
    NormalizeEmailAddress,
    NormalizeLinkedInProfilePath,
    NormalizeOrganizationDomain,
    type CommonPersonMatchChannel,
    type CommonStoredEmploymentRelationship,
    type CommonStoredPersonRecord,
    type CommonStoredOrganizationRecord,
    type CommonPersonFieldPatch,
    type CommonOrganizationFieldPatch,
    type CommonCreatePersonInput,
    type CommonCreatePersonResult,
    type CommonRotatePrimaryEmailInput,
    type CommonEndEmploymentRelationshipsInput,
    type CommonCreateEmploymentRelationshipInput,
    type CommonRecentExternalMatchInfo,
    type CommonRawPersonMoveEvent,
    type EmployerMoveClassificationStatus,
    type PersonEmployerMovedEvent,
    type PersonEmployerMovedListener,
    type RelationshipClassificationOverride,
    type RelationshipClassificationCallback,
    type RelationshipClassificationPreservationGuard,
    type CommonSyncTransactionRunner,
    type AmbiguousOrganizationErrorFactory,
    type CommonExternalIdentityRecord,
    type CommonExternalIdentityStore,
    type CommonExternalIdentityMapping,
    type CommonMoverSyncProvider,
    type CommonApolloMoverSyncAdapterConfig,
} from './custom/apollo-mover-sync-adapter.js';

/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
export * from './generated/entity_subclasses'
export * from './generated/queries/index.js';
export type {
    ActivityDetails,
    ActivitySyncConnectionSettings,
    ActivitySyncRuleFilter,
} from './activity-json-types';

export * from './business-day.js';
export * from './common-engine.js';
export * from './party-signals.js';
export * from './business-time-zone-engine.js';
export * from './external-field-limits.js';
export * from './person-user-link.js';
export * from './sender-identity.js';
export * from './CompanySenderIdentityEntity.js';
export * from './contact-method-consent-entity.js';
export * from './provider-utils.js';
export * from './consent-reconciliation.js';
export * from './contact-preference-engine.js';
export * from './company-organization-mirror.js';
export * from './company-organization-sync.operation.js';
export * from './reporting-chain.js';
export * from './limits.config.js';
export * from './PersonEntity.js';
export * from './activity-withdrawal.js';
export * from './sql-error-utils.js';
export * from './external-identity-driver.js';

/**
 * This function is used to force the generated entities to be loaded. This is necessary because of the way that tree shaking works in webpack.
 * If you don't import this function and execute it, then the generated entities will not be included in the build. This is because the entities are not directly
 * referenced in this file, so webpack doesn't know that they are needed. By importing this function and calling it, webpack will include the generated entities
 * in the build.
 * 
 * @export
 * @returns {void}
 * @example
 * import { LoadGeneratedEntities } from 'mj_core'
 * LoadGeneratedEntities()
 */
export function LoadGeneratedEntities() {
} 
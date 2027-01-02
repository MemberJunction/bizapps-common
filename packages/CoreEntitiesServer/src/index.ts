/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 *
 * @mj-biz-apps/common-core-entities-server
 *
 * Server-side entity subclasses for BizApps Common entities.
 * These classes override Save() and Delete() to add lifecycle hooks
 * (User auto-linking, default role assignment, etc.) that only run on the server.
 *
 * Import this package from your server bootstrap to ensure @RegisterClass
 * decorators fire at startup.
 */

export { PersonEntityServer } from './PersonEntityServer.js';
export { OrganizationEntityServer } from './OrganizationEntityServer.js';
export { ActivityEntityServer } from './ActivityEntityServer.js';
export { ActivityLinkEntityServer, KeyMatchesPrimaryKeys } from './ActivityLinkEntityServer.js';
export { ActivitySyncConnectionEntityServer } from './ActivitySyncConnectionEntityServer.js';
export {
    CompanyOrganizationMirrorEntityServer,
    MirrorCompanyToOrganization,
    SyncCompaniesToOrganizationsServerOperation,
    TryMirrorCompanyToOrganization,
    TryUnlinkOrganizationForDeletedCompany,
    UnlinkOrganizationForDeletedCompany,
    type CompanyDeleteUnlinkServerOptions,
    type CompanyMirrorSource,
} from './CompanyOrganizationMirrorServer.js';
export {
    CALENDAR_WATERMARK_KEY,
    CONNECTION_ROUTING_FIELDS,
    ENGINE_POSITION_KEYS,
    ChangedRoutingFields,
    SettingsWithoutWatermark,
} from './activity-sync-connection-routing.js';
export { IsOwnerUser, IsSystemUser, SYSTEM_USER_ID } from './entity-guards.js';
export { CheckPartyDeleteDependencies, RefuseDelete } from './party-delete-guard.js';

/**
 * Unified Inbox notifications for Activity Sync health transitions.
 *
 * Emits `'Common: Activity Sync Failed'` via `@memberjunction/notifications` (`NotificationEngine`)
 * to the connection owner and integration administrators when an Activity Sync connection hits
 * auth expiration or reaches consecutive sync failures, and auto-stamps `ActionCompletedAt` on
 * open failure notifications when a failing connection recovers to healthy.
 *
 * Error isolation: every notification query, dispatch, and completion write is isolated so a
 * notification failure can never break sync error handling or connection health stamping.
 *
 * Forward compatibility: `ExtendedSendNotificationParams` carries Wave 4 Unified Inbox fields
 * (`priority`, `needsAction`, `sourceApplicationId`, `resourceEntityName`) while remaining
 * assignable to MJ 6.3.0-edge.4's `SendNotificationParams`, and `ActionCompletedAt` is only
 * queried/stamped when present in `EntityInfo.Fields`.
 */
import {
    LogError,
    RunView,
    type BaseEntity,
    type EntityInfo,
    type IMetadataProvider,
    type UserInfo,
} from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import type { NotificationResult, SendNotificationParams } from '@memberjunction/notifications';

import { ACTIVITY_SYNC_ENTITIES } from './entity-names.js';
import { RequireUUID } from './sql.js';

/** Notification type seeded by BizApps Common in `metadata/notification-types/`. */
export const ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE = 'Common: Activity Sync Failed';

/** Canonical BizApps Common Application ID from `metadata/applications/.common-application.json`. */
export const COMMON_APPLICATION_ID = '5CD45116-9CDB-4050-A6C2-755803478056';

/** Default consecutive non-dry-run failed runs required before alerting on non-auth errors. */
export const DEFAULT_CONSECUTIVE_FAILURE_THRESHOLD = 3;

const USER_NOTIFICATIONS_ENTITY = 'MJ: User Notifications';
const USERS_ENTITY = 'MJ: Users';
const USER_ROLES_ENTITY = 'MJ: User Roles';
const COMMON_APPLICATION_NAME = 'Common';
const ACTION_COMPLETED_AT_FIELD = 'ActionCompletedAt';

/** Non-human MJ built-in accounts excluded from failure alert recipients. */
const SYSTEM_USER_ID = 'ECAFCCEC-6A37-EF11-86D4-000D3A4E707E';
const ANONYMOUS_USER_ID = '75B43269-6A37-EF11-86D4-000D3A4E707E';

/** Bounded query cap for admin / open-notification lookups. */
const MAX_NOTIFICATION_LOOKUP_ROWS = 100;

/** Max characters included in the notification message error summary. */
const MAX_NOTIFICATION_ERROR_SUMMARY_CHARS = 400;

/** Unified Inbox notification priority values (MJ 6.3.0-edge.10+). */
export type NotificationPriority = 'Low' | 'Normal' | 'High' | 'Urgent';

/**
 * Forward-compatible extension of `@memberjunction/notifications`'s `SendNotificationParams`.
 * Compiles cleanly against MJ 6.3.0-edge.4 while activating Wave 4 Unified Inbox fields
 * (`priority`, `needsAction`, `sourceApplicationId`, `resourceEntityName`) on MJ 6.3.0-edge.10+.
 */
export interface ExtendedSendNotificationParams extends SendNotificationParams {
    priority?: NotificationPriority;
    needsAction?: boolean;
    sourceApplicationId?: string;
    resourceEntityName?: string;
}

export type SyncFailureTriggerReason = 'auth_expiration' | 'consecutive_failures';

export interface SyncConnectionNotificationContext {
    ConnectionID: string;
    ConnectionName?: string | null;
    Mailbox?: string | null;
    OwnerUserID?: string | null;
    PreviousStatus?: string | null;
    PreviousLastError?: string | null;
    CurrentStatus?: string | null;
}

/** Injectable notification dispatcher (defaults to lazy `NotificationEngine.Instance`). */
export type SyncNotificationDispatcher = (
    params: ExtendedSendNotificationParams,
    contextUser: UserInfo,
    provider: IMetadataProvider,
) => Promise<NotificationResult>;

export interface ActivitySyncNotificationOptions {
    /** Consecutive non-dry-run failed runs before alerting on non-auth errors (default 3). */
    ConsecutiveFailureThreshold?: number;
    /** Optional dispatcher override for tests or host customization. */
    Dispatch?: SyncNotificationDispatcher;
}

export interface NotifySyncFailureResult {
    Notified: boolean;
    Reason: SyncFailureTriggerReason | null;
    ConsecutiveFailures: number;
    RecipientUserIds: string[];
    SkippedDuplicateUserIds: string[];
    Errors: string[];
}

export interface CompleteSyncFailureNotificationsResult {
    Supported: boolean;
    CompletedCount: number;
    Errors: string[];
}

interface RecentRunRow {
    ID?: string;
    Status?: string | null;
    IsDryRun?: boolean | null;
}

interface UserRow {
    ID: string;
    IsActive?: boolean | null;
}

interface UserRoleRow {
    UserID: string;
}

interface OpenNotificationRow {
    ID: string;
    UserID?: string | null;
}

type LoadableNotificationEntity = BaseEntity & {
    Load?: (id: string) => Promise<boolean>;
};

/**
 * Auth / credential / token expiration signatures across Microsoft Graph, Azure AD, OAuth2,
 * Gmail, and the MJ Credentials engine.
 */
const AUTH_EXPIRATION_PATTERNS: readonly RegExp[] = [
    /\b401\b/,
    /\b403\b/,
    /\bunauthorized\b/i,
    /\bforbidden\b/i,
    /\binvalid_grant\b/i,
    /\binvalid_client\b/i,
    /\binvalid_token\b/i,
    /\binvalidauthenticationtoken\b/i,
    /\binteraction_required\b/i,
    /\baadsts\d+\b/i,
    /\baccess\s+denied\b/i,
    /\bauthentication\s+(failed|error|expired|required)\b/i,
    /\bre-?authenticate\b/i,
    /\btoken\b.{0,40}\b(expir\w*|invalid|revoked)\b/i,
    /\b(expir\w*|invalid|revoked)\b.{0,40}\btoken\b/i,
    /\bauth(entication|orization)?\b.{0,40}\bexpir\w*\b/i,
    /\bclient\s*secret\b.{0,40}\b(expir\w*|invalid|missing)\b/i,
    /\bcertificate\b.{0,40}\bexpir\w*\b/i,
    /\bcredential(?:s)?\b.{0,40}\b(missing|not\s+found|invalid|expir\w*|revoked)\b/i,
    /\bcredentialsref\b/i,
];

const UUID_PATTERN = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Returns true when an Activity Sync error message indicates authentication expiration,
 * revoked/expired OAuth tokens, or invalid/missing credentials.
 */
export function IsAuthExpirationError(errorMessage: string | null | undefined): boolean {
    if (!errorMessage) return false;
    const text = errorMessage.trim();
    if (!text) return false;
    return AUTH_EXPIRATION_PATTERNS.some((pattern) => pattern.test(text));
}

/**
 * Counts consecutive leading `'Failed'` runs from a newest-first list of run rows,
 * ignoring dry runs. Stops at the first `'Completed'` (non-failed) run.
 */
export function CountLeadingFailedRuns(runs: ReadonlyArray<RecentRunRow>): number {
    let consecutive = 0;
    for (const run of runs) {
        if (run.IsDryRun === true) continue;
        if (run.Status === 'Failed') {
            consecutive++;
        } else if (run.Status === 'Completed') {
            break;
        }
    }
    return consecutive;
}

/** Looks up `EntityInfo` for `entityName` from a metadata provider without assuming optional methods. */
function findEntityInfo(provider: IMetadataProvider | null | undefined, entityName: string): EntityInfo | undefined {
    if (!provider) return undefined;
    if (typeof provider.EntityByName === 'function') {
        const direct = provider.EntityByName(entityName);
        if (direct) return direct;
    }
    if (Array.isArray(provider.Entities)) {
        const target = entityName.toLowerCase();
        return provider.Entities.find((e) => e.Name.toLowerCase() === target);
    }
    return undefined;
}

/**
 * Safely checks whether `MJ: User Notifications` exposes `ActionCompletedAt` in `EntityInfo.Fields`.
 * Returns `false` on MJ 6.3.0-edge.4 (before Wave 4 schema) and `true` on MJ 6.3.0-edge.10+.
 */
export function HasActionCompletedAtField(provider: IMetadataProvider | null | undefined): boolean {
    const info = findEntityInfo(provider, USER_NOTIFICATIONS_ENTITY);
    if (!info || !Array.isArray(info.Fields)) return false;
    return info.Fields.some((f) => f.Name.toLowerCase() === ACTION_COMPLETED_AT_FIELD.toLowerCase());
}

/** Resolves the BizApps Common `ApplicationID` from provider metadata, falling back to its seeded UUID. */
export function ResolveCommonApplicationId(provider: IMetadataProvider | null | undefined): string {
    if (provider && Array.isArray(provider.Applications)) {
        const app = provider.Applications.find(
            (a) => typeof a.Name === 'string' && a.Name.trim().toLowerCase() === COMMON_APPLICATION_NAME.toLowerCase(),
        );
        if (app?.ID) return app.ID;
    }
    return COMMON_APPLICATION_ID;
}

function createRunView(provider?: IMetadataProvider): RunView {
    if (provider && typeof RunView.FromMetadataProvider === 'function') {
        return RunView.FromMetadataProvider(provider);
    }
    return new RunView();
}

function isNonHumanSystemAccount(userId: string): boolean {
    return UUIDsEqual(userId, SYSTEM_USER_ID) || UUIDsEqual(userId, ANONYMOUS_USER_ID);
}

function summarizeError(errorMessage: string | null | undefined): string {
    const cleaned = (errorMessage ?? '').replace(/\s+/g, ' ').trim();
    if (!cleaned) return 'Activity sync run failed.';
    if (cleaned.length <= MAX_NOTIFICATION_ERROR_SUMMARY_CHARS) return cleaned;
    return `${cleaned.slice(0, MAX_NOTIFICATION_ERROR_SUMMARY_CHARS - 1).trimEnd()}…`;
}

function formatConnectionLabel(connection: SyncConnectionNotificationContext): string {
    const name = connection.ConnectionName?.trim();
    const mailbox = connection.Mailbox?.trim();
    if (name && mailbox && !name.toLowerCase().includes(mailbox.toLowerCase())) {
        return `${name} (${mailbox})`;
    }
    return name || mailbox || connection.ConnectionID;
}

/**
 * Builds forward-compatible `ExtendedSendNotificationParams` for `'Common: Activity Sync Failed'`.
 */
export function BuildActivitySyncFailureNotificationParams(input: {
    userId: string;
    connection: SyncConnectionNotificationContext;
    reason: SyncFailureTriggerReason;
    consecutiveFailures: number;
    errorMessage: string | null | undefined;
    sourceApplicationId: string;
}): ExtendedSendNotificationParams {
    const label = formatConnectionLabel(input.connection);
    const errorSummary = summarizeError(input.errorMessage);
    const isAuth = input.reason === 'auth_expiration';

    const title = isAuth
        ? `Activity Sync authentication expired: ${label}`
        : `Activity Sync failing (${input.consecutiveFailures} consecutive runs): ${label}`;

    const message = isAuth
        ? `Activity Sync connection "${label}" failed authentication and needs to be re-authenticated before mail/calendar sync can resume. Last error: ${errorSummary}`
        : `Activity Sync connection "${label}" has failed ${input.consecutiveFailures} consecutive sync runs and requires attention. Last error: ${errorSummary}`;

    return {
        userId: input.userId,
        typeNameOrId: ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE,
        title,
        message,
        priority: 'High',
        needsAction: true,
        sourceApplicationId: input.sourceApplicationId,
        resourceEntityName: ACTIVITY_SYNC_ENTITIES.Connections,
        resourceRecordId: input.connection.ConnectionID,
        resourceConfiguration: {
            Entity: ACTIVITY_SYNC_ENTITIES.Connections,
            PrimaryKey: { ID: input.connection.ConnectionID },
            ConnectionID: input.connection.ConnectionID,
            ConnectionName: input.connection.ConnectionName ?? null,
            Mailbox: input.connection.Mailbox ?? null,
            FailureReason: input.reason,
            ConsecutiveFailures: input.consecutiveFailures,
        },
        templateData: {
            connectionId: input.connection.ConnectionID,
            connectionName: label,
            mailbox: input.connection.Mailbox ?? '',
            failureReason: input.reason,
            consecutiveFailures: input.consecutiveFailures,
            errorMessage: errorSummary,
        },
    };
}

/**
 * Default dispatcher using `@memberjunction/notifications` (`NotificationEngine.Instance`).
 * Imported lazily so lightweight/offline callers that do not initialize `NotificationEngine`
 * do not pay module-load coupling unless a failure notification is actually dispatched.
 */
export async function DispatchViaNotificationEngine(
    params: ExtendedSendNotificationParams,
    contextUser: UserInfo,
    provider: IMetadataProvider,
): Promise<NotificationResult> {
    const { NotificationEngine } = await import('@memberjunction/notifications');
    const engine = NotificationEngine.Instance;
    if (!engine.Loaded) {
        await engine.Config(false, contextUser, provider);
    }
    return engine.SendNotification(params, contextUser);
}

/**
 * Resolves unique human recipient user IDs for an Activity Sync failure alert:
 * 1. The connection owner (`ActivitySyncConnection.OwnerUserID`), when set.
 * 2. Active `Owner`-type users (`MJ: Users.Type = 'Owner'`) and users in `'Integration'` or
 *    `'Administrator'` roles (`MJ: User Roles`).
 *
 * Non-human system/anonymous accounts are excluded, and lookup failures are isolated so an
 * owner notification still proceeds even if admin role lookup fails.
 */
export async function ResolveSyncFailureRecipientIds(
    ownerUserId: string | null | undefined,
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<string[]> {
    const byNorm = new Map<string, string>();
    const addCandidate = (candidate: string | null | undefined): void => {
        if (!candidate) return;
        const trimmed = candidate.trim();
        if (!trimmed || !UUID_PATTERN.test(trimmed)) return;
        if (isNonHumanSystemAccount(trimmed)) return;
        const key = NormalizeUUID(trimmed);
        if (!byNorm.has(key)) {
            byNorm.set(key, trimmed);
        }
    };

    addCandidate(ownerUserId);

    const rv = createRunView(provider);
    try {
        const ownersRes = await rv.RunView<UserRow>(
            {
                EntityName: USERS_ENTITY,
                ExtraFilter: "Type = 'Owner'",
                Fields: ['ID', 'IsActive'],
                MaxRows: MAX_NOTIFICATION_LOOKUP_ROWS,
                ResultType: 'simple',
            },
            contextUser,
        );
        if (ownersRes.Success) {
            for (const row of ownersRes.Results ?? []) {
                if (row.IsActive !== false) {
                    addCandidate(row.ID);
                }
            }
        }
    } catch (err) {
        LogError(`ActivitySyncNotifications: owner-admin lookup failed: ${err}`);
    }

    try {
        const rolesRes = await rv.RunView<UserRoleRow>(
            {
                EntityName: USER_ROLES_ENTITY,
                ExtraFilter: "Role IN ('Integration', 'Administrator')",
                Fields: ['UserID'],
                MaxRows: MAX_NOTIFICATION_LOOKUP_ROWS,
                ResultType: 'simple',
            },
            contextUser,
        );
        if (rolesRes.Success) {
            for (const row of rolesRes.Results ?? []) {
                addCandidate(row.UserID);
            }
        }
    } catch (err) {
        LogError(`ActivitySyncNotifications: integration-admin role lookup failed: ${err}`);
    }

    return [...byNorm.values()];
}

async function countRecentConsecutiveFailedRuns(
    connectionID: string,
    threshold: number,
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<number> {
    const rv = createRunView(provider);
    const res = await rv.RunView<RecentRunRow>(
        {
            EntityName: ACTIVITY_SYNC_ENTITIES.Runs,
            ExtraFilter:
                `ActivitySyncConnectionID = '${RequireUUID(connectionID, 'ActivitySyncConnectionID')}' ` +
                "AND Status IN ('Completed', 'Failed')",
            OrderBy: 'StartedAt DESC',
            Fields: ['ID', 'Status', 'IsDryRun'],
            MaxRows: Math.max(threshold * 3, 10),
            ResultType: 'simple',
            CacheLocal: false,
        },
        contextUser,
    );
    if (!res.Success) {
        LogError(`ActivitySyncNotifications: failed to read recent runs for ${connectionID}: ${res.ErrorMessage}`);
        return 0;
    }
    return CountLeadingFailedRuns(res.Results ?? []);
}

async function findOpenNotificationRecipientKeys(
    connectionID: string,
    provider: IMetadataProvider,
    contextUser: UserInfo,
): Promise<Set<string>> {
    const openKeys = new Set<string>();
    try {
        const hasActionCompletedAt = HasActionCompletedAtField(provider);
        const openClause = hasActionCompletedAt ? 'ActionCompletedAt IS NULL' : 'Unread = 1';
        const rv = createRunView(provider);
        const res = await rv.RunView<OpenNotificationRow>(
            {
                EntityName: USER_NOTIFICATIONS_ENTITY,
                ExtraFilter:
                    `NotificationType = '${ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE}' ` +
                    `AND ResourceRecordID = '${RequireUUID(connectionID, 'ActivitySyncConnectionID')}' ` +
                    `AND ${openClause}`,
                Fields: ['ID', 'UserID'],
                MaxRows: MAX_NOTIFICATION_LOOKUP_ROWS,
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (res.Success) {
            for (const row of res.Results ?? []) {
                if (row.UserID) {
                    openKeys.add(NormalizeUUID(row.UserID));
                }
            }
        }
    } catch (err) {
        LogError(`ActivitySyncNotifications: open-notification dedup lookup failed for ${connectionID}: ${err}`);
    }
    return openKeys;
}

/**
 * Evaluates a failed Activity Sync connection health stamp and emits `'Common: Activity Sync Failed'`
 * through `NotificationEngine` when the failure is an auth/credential expiration OR when the
 * connection has reached the consecutive-failure threshold (default 3).
 *
 * Completely error-isolated: catches and logs all errors and never throws.
 */
export async function NotifyActivitySyncFailureIfNeeded(
    connection: SyncConnectionNotificationContext,
    errorMessage: string | null | undefined,
    provider: IMetadataProvider,
    contextUser: UserInfo,
    options?: ActivitySyncNotificationOptions,
): Promise<NotifySyncFailureResult> {
    const outcome: NotifySyncFailureResult = {
        Notified: false,
        Reason: null,
        ConsecutiveFailures: 0,
        RecipientUserIds: [],
        SkippedDuplicateUserIds: [],
        Errors: [],
    };

    try {
        // Respect explicit operator pauses/disables made while the run was in flight.
        if (connection.CurrentStatus === 'Paused' || connection.CurrentStatus === 'Disabled') {
            return outcome;
        }

        const threshold = Math.max(
            1,
            Math.trunc(options?.ConsecutiveFailureThreshold ?? DEFAULT_CONSECUTIVE_FAILURE_THRESHOLD),
        );
        const isAuth = IsAuthExpirationError(errorMessage);

        let consecutiveFailures = 1;
        if (isAuth) {
            outcome.Reason = 'auth_expiration';
            outcome.ConsecutiveFailures = 1;
        } else {
            consecutiveFailures = await countRecentConsecutiveFailedRuns(
                connection.ConnectionID,
                threshold,
                provider,
                contextUser,
            );
            outcome.ConsecutiveFailures = consecutiveFailures;
            if (consecutiveFailures < threshold) {
                return outcome;
            }
            outcome.Reason = 'consecutive_failures';
        }

        const recipients = await ResolveSyncFailureRecipientIds(connection.OwnerUserID, provider, contextUser);
        if (recipients.length === 0) {
            return outcome;
        }

        const openRecipientKeys = await findOpenNotificationRecipientKeys(
            connection.ConnectionID,
            provider,
            contextUser,
        );
        const sourceApplicationId = ResolveCommonApplicationId(provider);
        const dispatch = options?.Dispatch ?? DispatchViaNotificationEngine;

        for (const recipientId of recipients) {
            if (openRecipientKeys.has(NormalizeUUID(recipientId))) {
                outcome.SkippedDuplicateUserIds.push(recipientId);
                continue;
            }

            const params = BuildActivitySyncFailureNotificationParams({
                userId: recipientId,
                connection,
                reason: outcome.Reason,
                consecutiveFailures: outcome.ConsecutiveFailures,
                errorMessage,
                sourceApplicationId,
            });

            try {
                const res = await dispatch(params, contextUser, provider);
                if (res.success) {
                    outcome.RecipientUserIds.push(recipientId);
                } else {
                    const detail = res.errors?.join('; ') || 'NotificationEngine reported failure.';
                    outcome.Errors.push(`Recipient ${recipientId}: ${detail}`);
                    LogError(
                        `ActivitySyncNotifications: failed to notify user ${recipientId} for connection ` +
                            `${connection.ConnectionID}: ${detail}`,
                    );
                }
            } catch (err) {
                const detail = err instanceof Error ? err.message : String(err);
                outcome.Errors.push(`Recipient ${recipientId}: ${detail}`);
                LogError(
                    `ActivitySyncNotifications: dispatch threw for user ${recipientId} on connection ` +
                        `${connection.ConnectionID}: ${detail}`,
                );
            }
        }

        outcome.Notified = outcome.RecipientUserIds.length > 0;
        return outcome;
    } catch (err) {
        const detail = err instanceof Error ? err.message : String(err);
        outcome.Errors.push(detail);
        LogError(`ActivitySyncNotifications.NotifyActivitySyncFailureIfNeeded failed: ${detail}`);
        return outcome;
    }
}

function stampActionCompletedAtOnEntity(notification: BaseEntity, completedAt: Date): boolean {
    if (notification.EntityInfo && Array.isArray(notification.EntityInfo.Fields)) {
        const hasField = notification.EntityInfo.Fields.some(
            (f) => f.Name.toLowerCase() === ACTION_COMPLETED_AT_FIELD.toLowerCase(),
        );
        if (!hasField) return false;
    }
    if (typeof notification.Set === 'function') {
        notification.Set(ACTION_COMPLETED_AT_FIELD, completedAt);
        return true;
    }
    (notification as unknown as Record<string, unknown>)[ACTION_COMPLETED_AT_FIELD] = completedAt;
    return true;
}

/**
 * Safely auto-stamps `ActionCompletedAt` on open `'Common: Activity Sync Failed'` notifications
 * for a connection that has recovered to healthy/succeeded.
 *
 * Checks `EntityInfo.Fields` for `ActionCompletedAt` before issuing any query or write, so hosts
 * on MJ 6.3.0-edge.4 cleanly no-op while MJ 6.3.0-edge.10+ automatically resolve the inbox action.
 *
 * Completely error-isolated: catches and logs all errors and never throws.
 */
export async function CompleteActivitySyncFailureNotifications(
    connectionID: string,
    provider: IMetadataProvider,
    contextUser: UserInfo,
    completedAt: Date = new Date(),
): Promise<CompleteSyncFailureNotificationsResult> {
    const outcome: CompleteSyncFailureNotificationsResult = {
        Supported: false,
        CompletedCount: 0,
        Errors: [],
    };

    try {
        if (!HasActionCompletedAtField(provider)) {
            return outcome;
        }
        outcome.Supported = true;

        const rv = createRunView(provider);
        const res = await rv.RunView<OpenNotificationRow>(
            {
                EntityName: USER_NOTIFICATIONS_ENTITY,
                ExtraFilter:
                    `NotificationType = '${ACTIVITY_SYNC_FAILED_NOTIFICATION_TYPE}' ` +
                    `AND ResourceRecordID = '${RequireUUID(connectionID, 'ActivitySyncConnectionID')}' ` +
                    `AND ${ACTION_COMPLETED_AT_FIELD} IS NULL`,
                Fields: ['ID'],
                MaxRows: MAX_NOTIFICATION_LOOKUP_ROWS,
                ResultType: 'simple',
                CacheLocal: false,
            },
            contextUser,
        );
        if (!res.Success) {
            const detail = res.ErrorMessage || 'Failed to query open Activity Sync failure notifications.';
            outcome.Errors.push(detail);
            LogError(`ActivitySyncNotifications: ${detail}`);
            return outcome;
        }

        for (const row of res.Results ?? []) {
            try {
                const notification = await provider.GetEntityObject<LoadableNotificationEntity>(
                    USER_NOTIFICATIONS_ENTITY,
                    contextUser,
                );
                let loaded = false;
                if (typeof notification.Load === 'function') {
                    loaded = await notification.Load(row.ID);
                } else {
                    const { CompositeKey } = await import('@memberjunction/core');
                    loaded = await notification.InnerLoad(CompositeKey.FromID(row.ID));
                }
                if (!loaded) continue;
                if (!stampActionCompletedAtOnEntity(notification, completedAt)) continue;
                if (await notification.Save()) {
                    outcome.CompletedCount++;
                } else {
                    const why = notification.LatestResult?.CompleteMessage ?? 'Save returned false.';
                    outcome.Errors.push(`Notification ${row.ID}: ${why}`);
                    LogError(
                        `ActivitySyncNotifications: failed to stamp ActionCompletedAt on notification ` +
                            `${row.ID} for connection ${connectionID}: ${why}`,
                    );
                }
            } catch (err) {
                const detail = err instanceof Error ? err.message : String(err);
                outcome.Errors.push(`Notification ${row.ID}: ${detail}`);
                LogError(
                    `ActivitySyncNotifications: error stamping ActionCompletedAt on notification ` +
                        `${row.ID} for connection ${connectionID}: ${detail}`,
                );
            }
        }
        return outcome;
    } catch (err) {
        const detail = err instanceof Error ? err.message : String(err);
        outcome.Errors.push(detail);
        LogError(`ActivitySyncNotifications.CompleteActivitySyncFailureNotifications failed: ${detail}`);
        return outcome;
    }
}

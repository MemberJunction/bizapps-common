# BizApps Common — Notifications & Unified Inbox Guide

> **Developer reference for BizApps Common's integration with MemberJunction's Unified Inbox (`@memberjunction/notifications`), Activity Sync failure classification, recipient resolution, open-notification deduplication, automatic recovery completion, and testing.**

---

## 1. Overview & Architecture

BizApps Common integrates with MemberJunction's Unified Inbox through [`@memberjunction/notifications`](https://github.com/MemberJunction/MJ) (`NotificationEngine`) from the Activity Sync subsystem (`@mj-biz-apps/common-activity-sync`).

Whenever `ActivitySyncEngine.stampConnectionHealth()` records the outcome of a sync run on `MJ_BizApps_Common: Activity Sync Connections`, it delegates to [`packages/ActivitySync/src/sync-notifications.ts`](../packages/ActivitySync/src/sync-notifications.ts):

```mermaid
flowchart LR
    RUN["ActivitySyncEngine.Run()\n(ActivitySyncEngine.ts)"] --> HEALTH["stampConnectionHealth()\n(saves Status & LastError)"]

    HEALTH -->|success = false| EVAL["NotifyActivitySyncFailureIfNeeded()\n(sync-notifications.ts)"]
    EVAL --> GUARD{"Status is Paused\nor Disabled?"}
    GUARD -->|Yes| SKIP1["No-op (respect operator pause)"]
    GUARD -->|No| CLASS{"IsAuthExpirationError()\nOR Leading Failed Runs >= 3?"}
    CLASS -->|No| SKIP2["No-op (transient single failure)"]
    CLASS -->|Yes| RECIP["ResolveSyncFailureRecipientIds()\n(Owner + Active Owners +\nIntegration / Administrator Roles)"]
    RECIP --> DEDUP["findOpenNotificationRecipientKeys()\n(Skip recipients with existing\nopen notification for ConnectionID)"]
    DEDUP --> NE["DispatchViaNotificationEngine()\n(lazy NotificationEngine.Instance)"]
    NE --> INBOX["MJ Explorer Unified Inbox\n+ User-Preference Channels"]

    HEALTH -->|success = true &\nrecovering from Error/LastError| COMP["CompleteActivitySyncFailureNotifications()\n(stamps ActionCompletedAt when supported)"]
    COMP --> INBOX
```

### Key Architectural Properties

- **Lazy `NotificationEngine` loading:** `DispatchViaNotificationEngine` dynamically imports `@memberjunction/notifications` and runs `engine.Config(false, contextUser, provider)` only when `!engine.Loaded`, so lightweight/offline callers that never emit a failure alert pay zero module-load coupling.
- **Forward-compatible Edge 10 contract:** `ExtendedSendNotificationParams` extends `SendNotificationParams` with Unified Inbox fields (`priority`, `needsAction`, `sourceApplicationId`, `resourceEntityName`) while compiling cleanly against `>=6.3.0-edge.4 <6.4.0`. Similarly, `HasActionCompletedAtField(provider)` inspects `EntityInfo.Fields` on `MJ: User Notifications` so hosts on `6.3.0-edge.4` cleanly fall back (`Unread = 1` for dedup, no-op on completion) while `6.3.0-edge.10+` hosts activate full `ActionCompletedAt` lifecycle tracking.
- **Full error isolation:** Both `NotifyActivitySyncFailureIfNeeded` and `CompleteActivitySyncFailureNotifications` catch and log every lookup, dispatch, and entity-save error (`LogError`), never throwing into `ActivitySyncEngine` or interfering with connection health stamping. Per-recipient dispatch errors are isolated so one failed recipient never blocks notifying remaining recipients.
- **Application attribution:** `ResolveCommonApplicationId(provider)` resolves the `Common` application ID from `provider.Applications`, falling back to the seeded canonical UUID `COMMON_APPLICATION_ID = '5CD45116-9CDB-4050-A6C2-755803478056'` (`metadata/applications/.common-application.json`).

---

## 2. Notification Types

BizApps Common currently ships **1** notification type across the entire repository, defined declaratively in [`metadata/notification-types/.common-notification-types.json`](../metadata/notification-types/.common-notification-types.json) (configured by [`metadata/notification-types/.mj-sync.json`](../metadata/notification-types/.mj-sync.json) and ordered in [`metadata/.mj-sync.json`](../metadata/.mj-sync.json)).

| Type Name | Trigger | Recipients | Priority | NeedsAction | Default Channels | Card Driver | Code Location |
|---|---|---|---|---|---|---|---|
| `Common: Activity Sync Failed` | `ActivitySyncEngine.stampConnectionHealth()` records a failed run on an active/errored `ActivitySyncConnection` (not `Paused` or `Disabled`) and **either** `IsAuthExpirationError(errorMessage)` matches immediately **or** `CountLeadingFailedRuns()` reaches `ConsecutiveFailureThreshold` (default `3` non-dry-run failures). | Connection owner (`ActivitySyncConnection.OwnerUserID`) **plus** active `Owner`-type users (`MJ: Users.Type = 'Owner'`) and users holding the `'Integration'` or `'Administrator'` role (`MJ: User Roles`), excluding `System` and `Anonymous` accounts. | `High` | `true` | In-App: `true`, Email: `true`, SMS: `false` | Default Unified Inbox card *(no custom `CardDriver`)* | `packages/ActivitySync/src/sync-notifications.ts`, `packages/ActivitySync/src/ActivitySyncEngine.ts` |

### Seeded Metadata Reference

| Field | Value |
|---|---|
| `ID` | `B3FB8F02-08A6-49F6-AA01-7AFAEE6E8E80` |
| `Name` | `Common: Activity Sync Failed` |
| `DefaultInApp` / `DefaultEmail` / `DefaultSMS` | `true` / `true` / `false` |
| `AllowUserPreference` | `true` |
| `DefaultPriority` | `High` |
| `DefaultNeedsAction` | `true` |
| `Priority` *(sort order)* | `10` |
| `AutoExpireDays` | `30` |
| `Icon` / `Color` | `fa-plug-circle-exclamation` / `#D97706` |
| `WrapInBrandKit` | `true` |

---

## 3. App-Specific Deep Dive: Activity Sync Failure & Recovery Lifecycle

All logic lives in [`packages/ActivitySync/src/sync-notifications.ts`](../packages/ActivitySync/src/sync-notifications.ts) (exported from [`packages/ActivitySync/src/index.ts`](../packages/ActivitySync/src/index.ts)) and is wired into `ActivitySyncEngine.stampConnectionHealth()` in [`packages/ActivitySync/src/ActivitySyncEngine.ts`](../packages/ActivitySync/src/ActivitySyncEngine.ts).

### 3.1 Operator-Pause Guard

Before classifying any failure, `NotifyActivitySyncFailureIfNeeded` checks `connection.CurrentStatus`:
- If `CurrentStatus === 'Paused'` or `CurrentStatus === 'Disabled'`, it returns immediately with `Notified: false`. Because `stampConnectionHealth` reloads the connection row fresh and never overwrites `Paused`/`Disabled`, an operator who intentionally paused or disabled a broken mailbox while a run was in flight will not be paged.

### 3.2 Failure Classification (`auth_expiration` vs. `consecutive_failures`)

Failures are classified into two trigger reasons (`SyncFailureTriggerReason`):

1. **Immediate alert on auth/credential expiration (`reason = 'auth_expiration'`):**
   `IsAuthExpirationError(errorMessage)` matches against 20 regex signatures in `AUTH_EXPIRATION_PATTERNS` covering Microsoft Graph, Azure AD (`AADSTS\d+`), OAuth2 (`invalid_grant`, `invalid_client`, `invalid_token`, `invalidauthenticationtoken`, `interaction_required`), HTTP `401`/`403` (`unauthorized`, `forbidden`, `access denied`), expired/revoked tokens, expired client secrets or certificates, and missing/invalid MJ Credentials (`credentialsref`). Auth failures alert on the **first** failed run (`consecutiveFailures = 1`) because retrying cannot self-heal expired credentials.
2. **Threshold alert on non-auth errors (`reason = 'consecutive_failures'`):**
   For transient network, throttling, or provider errors, `countRecentConsecutiveFailedRuns` queries `MJ_BizApps_Common: Activity Sync Runs` (`Status IN ('Completed', 'Failed')`, `OrderBy: 'StartedAt DESC'`, `MaxRows: Math.max(threshold * 3, 10)`, `CacheLocal: false`). `CountLeadingFailedRuns` counts leading `'Failed'` runs while:
   - **Ignoring dry runs** (`IsDryRun === true`), so manual test dry-runs neither inflate nor break the failure streak.
   - **Stopping at the first `'Completed'` run**, resetting the streak after any healthy run.
   - Alerting only when `consecutiveFailures >= threshold` (`DEFAULT_CONSECUTIVE_FAILURE_THRESHOLD = 3`, configurable via `ActivitySyncNotificationOptions.ConsecutiveFailureThreshold`, clamped to `>= 1`).

### 3.3 Recipient Resolution (`ResolveSyncFailureRecipientIds`)

Recipients are assembled into a UUID-normalized map (`NormalizeUUID`) in three isolated steps (each bounded by `MAX_NOTIFICATION_LOOKUP_ROWS = 100`):
1. `ActivitySyncConnection.OwnerUserID` (when present and a valid UUID).
2. Active `Owner`-type users from `MJ: Users` (`ExtraFilter: "Type = 'Owner'"`, filtering `IsActive !== false`).
3. Role holders from `MJ: User Roles` (`ExtraFilter: "Role IN ('Integration', 'Administrator')"`).

**Built-in exclusions & fault tolerance:**
- Non-human MJ built-in accounts are always excluded: `SYSTEM_USER_ID` (`ECAFCCEC-6A37-EF11-86D4-000D3A4E707E`) and `ANONYMOUS_USER_ID` (`75B43269-6A37-EF11-86D4-000D3A4E707E`).
- Each lookup (`MJ: Users` and `MJ: User Roles`) is wrapped in its own `try/catch`, so an admin-lookup failure never prevents notifying the connection owner.

### 3.4 Payload & Deep Linking (`BuildActivitySyncFailureNotificationParams`)

- **Title:**
  - `auth_expiration`: `Activity Sync authentication expired: <ConnectionLabel>`
  - `consecutive_failures`: `Activity Sync failing (<N> consecutive runs): <ConnectionLabel>`
  - `<ConnectionLabel>` formats as `Name (Mailbox)` (omitting the parenthetical if `Name` already contains `Mailbox`), falling back to `Name`, `Mailbox`, or `ConnectionID`.
- **Message:** Explains whether re-authentication or general attention is needed, plus a whitespace-normalized `Last error:` summary capped at `MAX_NOTIFICATION_ERROR_SUMMARY_CHARS = 400`.
- **Deep link & structured data:**
  - `resourceEntityName`: `'MJ_BizApps_Common: Activity Sync Connections'` (`ACTIVITY_SYNC_ENTITIES.Connections`)
  - `resourceRecordId`: `connection.ConnectionID`
  - `resourceConfiguration`: `{ Entity, PrimaryKey: { ID }, ConnectionID, ConnectionName, Mailbox, FailureReason, ConsecutiveFailures }`
  - `templateData`: `{ connectionId, connectionName, mailbox, failureReason, consecutiveFailures, errorMessage }`

### 3.5 Automatic Recovery Completion (`CompleteActivitySyncFailureNotifications`)

When a sync run succeeds (`success === true`) in `ActivitySyncEngine.stampConnectionHealth()`:
- If the connection was previously healthy (`previousStatus !== 'Error' && !previousLastError`), **no query** is issued against `MJ: User Notifications` (zero overhead on ordinary healthy runs).
- If the connection is recovering (`previousStatus === 'Error' || Boolean(previousLastError)`), `CompleteActivitySyncFailureNotifications(connectionID, provider, user)` runs:
  1. Checks `HasActionCompletedAtField(provider)`; if `ActionCompletedAt` is absent (pre-Edge-10 schema), returns `{ Supported: false, CompletedCount: 0, Errors: [] }` without querying.
  2. Queries open rows in `MJ: User Notifications` matching `NotificationType = 'Common: Activity Sync Failed' AND ResourceRecordID = '<ConnectionID>' AND ActionCompletedAt IS NULL` (`MaxRows: 100`, `CacheLocal: false`).
  3. Loads each notification entity, stamps `ActionCompletedAt = completedAt`, and saves it so the Unified Inbox automatically marks the action completed across every notified recipient.

---

## 4. Deduplication Rules & Internal vs. External Boundary

### Deduplication & Cooldown Rules

| Rule | Exact Implementation | Effect |
|---|---|---|
| **Open-notification deduplication (active-alert cooldown)** | `findOpenNotificationRecipientKeys(connectionID, provider, contextUser)` queries `MJ: User Notifications` filtered by `NotificationType = 'Common: Activity Sync Failed' AND ResourceRecordID = '<ConnectionID>' AND <openClause>` where `<openClause>` is `ActionCompletedAt IS NULL` on Edge 10+ hosts or `Unread = 1` on pre-Edge-10 hosts (`CacheLocal: false`, `MaxRows: 100`). | Instead of a brittle time-only cooldown, a recipient with an already-open failure alert for that connection is placed in `SkippedDuplicateUserIds` and **not** re-notified on subsequent hourly failures. A new alert is only emitted after the prior alert is resolved (auto-completed on recovery via `ActionCompletedAt`, or marked read on pre-Edge-10 hosts). |
| **Recipient UUID normalization** | `ResolveSyncFailureRecipientIds` keys candidates by `NormalizeUUID(id)` | A user who is both `OwnerUserID` and holds the `Integration` or `Administrator` role receives at most **one** notification. |
| **Transient-failure suppression** | `CountLeadingFailedRuns` vs. `DEFAULT_CONSECUTIVE_FAILURE_THRESHOLD = 3` | One-off or two-off non-auth hiccups do not alert; dry runs (`IsDryRun = true`) are ignored. |
| **Healthy-run zero-query fast path** | `stampConnectionHealth` checks `previousStatus === 'Error' \|\| Boolean(previousLastError)` | Ordinary healthy runs never touch `MJ: User Notifications`. |

### Internal vs. External Boundary

| Boundary | Engine / Package | Usage in BizApps Common |
|---|---|---|
| **Internal user notifications** | **`NotificationEngine`** (`@memberjunction/notifications`) | Sends `Common: Activity Sync Failed` to internal MJ Users (connection owner + `Owner` / `Integration` / `Administrator` users). Respects per-user notification preferences and renders in MJ Explorer's Unified Inbox. |
| **External communications** | **`CommunicationEngine`** / **`BaseCommunicationProvider`** | BizApps Common does **not** send outbound external emails or messages via `CommunicationEngine.SendSingleMessage`. Its references to `@memberjunction/communication-types` (`packages/ActivitySync/src/providers/GraphCommunicationTransport.ts`, `GraphCalendarTransport.ts`, `packages/Server/src/custom/graph-transport-factory.ts`) resolve Microsoft Graph `BaseCommunicationProvider` instances strictly for **inbound read-only ingestion** of mailbox/calendar items into `MJ_BizApps_Common: Activities`. Outbound consent records (`ContactMethodConsents`) are stored in Common for downstream apps to enforce when sending external communications. |

---

## 5. Testing & Verification in MJ Explorer

### 5.1 Sync & Verify Notification Type Metadata

Push the notification type metadata into a running host database:

```bash
npx mj sync push --dir ./metadata --include notification-types --ci
```

In **MJ Explorer**:
1. Open **Admin → Notifications → User Notification Types** (`MJ: User Notification Types`).
2. Confirm **`Common: Activity Sync Failed`** (`ID: B3FB8F02-08A6-49F6-AA01-7AFAEE6E8E80`) exists with `DefaultInApp = true`, `DefaultEmail = true`, `DefaultSMS = false`, `AllowUserPreference = true`, `DefaultPriority = High`, `DefaultNeedsAction = true`, `AutoExpireDays = 30`, `Icon = fa-plug-circle-exclamation`, `Color = #D97706`.

### 5.2 Trigger & Verify in the Unified Inbox UI

1. **Immediate auth-expiration alert:** Run `Common.SyncActivities` (or `ActivitySyncEngine.Run()`) against an active `ActivitySyncConnection` whose credential is expired/revoked or returns HTTP `401`/`403`/`invalid_grant`. Verify:
   - The connection transitions `Status` to `Error`.
   - `Common: Activity Sync Failed` appears immediately in the Unified Inbox (`Priority: High`, `NeedsAction: true`, sourced to `Common`, deep-linking to the `Activity Sync Connections` record) for `OwnerUserID` and integration admins.
   - Running a second failed sync while that alert is still open does **not** create a duplicate card.
2. **Consecutive-failure alert:** Trigger 3 consecutive non-dry-run non-auth failures on an active connection. Verify failures 1 and 2 stay silent and failure 3 emits the alert.
3. **Auto-resolution on recovery:** Fix the credential and run a successful sync on that `Error` connection. Verify `Status` returns to `Active`, `LastError` clears to `null`, and the open Unified Inbox card(s) automatically receive `ActionCompletedAt` (on Edge 10+ hosts).

### 5.3 Local Unit Test Commands

Run the Activity Sync notification test suite directly from the repo root:

```bash
# ActivitySync notification unit tests (classification, recipient resolution, dedup, ActionCompletedAt completion, metadata check)
pnpm --filter @mj-biz-apps/common-activity-sync exec vitest run src/__tests__/sync-notifications.test.ts

# Full ActivitySync package typecheck + unit tests
pnpm --filter @mj-biz-apps/common-activity-sync test

# Full repository unit test suite
pnpm run test
```

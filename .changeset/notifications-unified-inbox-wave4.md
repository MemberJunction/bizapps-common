---
"@mj-biz-apps/common-activity-sync": minor
"@mj-biz-apps/common-server": patch
---

Add `Common: Activity Sync Failed` notification type metadata under `metadata/notification-types/` (`DefaultPriority: "High"`, `DefaultNeedsAction: true`, `WrapInBrandKit: true`) and wire `ActivitySyncEngine` to emit failure alerts via `@memberjunction/notifications` (`NotificationEngine`) on auth/credential expiration or consecutive sync failures to the connection owner and active integration administrators. Passes forward-compatible Wave 4 Unified Inbox fields (`priority`, `needsAction`, `sourceApplicationId`, `resourceEntityName`, `resourceRecordId`, `resourceConfiguration`), deduplicates against open alerts, auto-stamps `ActionCompletedAt` safely (guarded by `EntityInfo.Fields` inspection) when a failing connection recovers to healthy, and isolates all notification errors from sync error handling.

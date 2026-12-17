---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-activity-sync": minor
---

Add per-connection overlap lock/lease on `ActivitySyncConnection` (`LockedAt`, `LockToken`, `LockedByInstance`, `LockExpiresAt`) and `Activity.IsAutoReply` (`BIT NOT NULL DEFAULT 0`):
- `ActivitySyncEngine` acquires a token-scoped overlap lock (default 20-minute lease matching the hourly job's `MaxRuntimeMinutes`, configured in `limits.config.ts`) via dialect-neutral conditional `ExecuteSQL` (mirroring `ScheduledJobEngine`) once per connection in `RunConnections` (or in standalone `Run`), renews it after `Fetch`, after `Gather`, throttled every 60 s in the item loop, and before finalization/position stamping (`setAsideStuckItems`, extensions, consent sweep, calendar backfill, and surface watermark), aborting via `failClosed` without stamping health if the lock is lost, and conditionally releases it in `finally`.
- On contention (`Locked: true`), no failed `ActivitySyncRun` is written, `stampConnectionHealth` is skipped, `FleetRunResult.Success` is not cleared, and `FleetRunResult.Locked` counts skipped connections (reported in the action summary when non-zero).
- Adds `Activity.IsAutoReply` (`BIT NOT NULL DEFAULT 0`) schema column and edit-mode checkbox in `ActivityIdentityComponent`; the automated-reply header detector is deferred pending real-mailbox header verification.

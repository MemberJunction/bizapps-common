---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-activity-sync": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-server": minor
---

Add additive `Activity.ICalUID` (`NVARCHAR(255) NULL` / `VARCHAR(255) NULL`, historical backfill, and unique filtered index `UQ_Activity_ICalUID_StartedAt`) across SQL Server and PostgreSQL, canonicalize `ICalUID` across ORM and stored procedures, upgrade `ActivitySyncEngine` / `MSGraphCalendarSyncProvider` / `ActivityWriter` / `DatabaseConsentStore` to deduplicate calendar activities across multiple internal mailboxes by `ICalUID` (with recurring occurrence disambiguation and fallback to provider `ExternalID` when `ICalUID` is absent), and expose consumer-blind `ProjectMeetingToActivityTimeline(...)` for downstream apps to project customer-facing meetings onto the CRM Activity timeline with `ICalUID` deduplication, visibility enforcement, and withdrawal-safe enrichment.

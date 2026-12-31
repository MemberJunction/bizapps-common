# Activity `ICalUID` Deduplication & Meeting Timeline Projection

## Overview

`[__mj_BizAppsCommon].[Activity]` carries an additive nullable `ICalUID NVARCHAR(255) NULL` (`VARCHAR(255) NULL` on PostgreSQL) column backed by a **unique filtered index** `UQ_Activity_ICalUID_StartedAt` on `(ICalUID, StartedAt) WHERE ICalUID IS NOT NULL` across both SQL Server and PostgreSQL.

This column serves two complementary roles in the MemberJunction CRM Activity timeline:

1. **Multi-Mailbox Calendar Deduplication (`ActivitySyncEngine` / `MSGraphCalendarSyncProvider`):**
   - Microsoft Graph assigns each attendee's mailbox a distinct mailbox-local `event.id`, while all copies of the same calendar invitation share the RFC 5545 `iCalUId`.
   - `MapGraphEvent` extracts `iCalUId` onto `NormalizedItem.ICalUID`.
   - `ICalUIDKey(...)` normalizes values by stripping ASCII whitespace and folding ASCII `A–Z` to `a–z` (preserving non-ASCII Unicode distinctions) before storage, lookup, and hashing, backed by `NVARCHAR(255) COLLATE Latin1_General_BIN2` on SQL Server and `VARCHAR(255)` on PostgreSQL so both engines have identical binary equality and uniqueness semantics. Values `<= 255` UTF-16 code units are stored verbatim (ASCII-folded); longer Exchange/Google UIDs become `<head>~sha256:<hex>` fitted to `<= 255` UTF-16 code units without splitting UTF-16 surrogate pairs. Raw original casing stays preserved inside `Activity.Details`.
   - `ActivityWriter` executes separate batched lookups for exact `(SourceSystem, ExternalID)` (`MaxRows: 1`) and `ICalUID` occurrence matches (time-windowed by `StartedAt ± 60s` for recurring series so the 51st+ occurrence never drops out of the candidate window), serializes concurrent in-process writes via a keyed mutex, performs a transactional recheck before insert, and handles cross-process unique constraint conflicts (`UQ_Activity_ICalUID_StartedAt` / `UQ_Activity_External`) gracefully.
   - Historical calendar rows written prior to `Activity.ICalUID` are backfilled deterministically during migration (excluding withdrawn rows and deduplicating pre-existing duplicates safely) and lazily repaired on exact-ID replay.
   - Tagged recurring calendar occurrences disambiguate `StableExternalId` by `@<StartedAt ISO>`, and `DatabaseConsentStore.ConsentedActivities` correlates across both `ExternalID` and `ICalUID` so projected-first + tagged-second meetings remain bound to consent & withdrawal.
   - Withdrawing a consented activity clears `ICalUID` alongside prefixing `ExternalID` with `withdrawn:`, releasing the dedupe key cleanly.

2. **Consumer-Blind Meeting Timeline Projection (`ProjectMeetingToActivityTimeline`):**
   - Exported from `@mj-biz-apps/common-activity-sync`.
   - Any downstream workspace can project customer-facing meetings onto `MJ_BizApps_Common: Activities` (`ActivityType = 'Meeting'`) with `ICalUID`, participants (`Person`, `Organization`, or unresolved `Email`), and polymorphic `Regarding` links.
   - If a matching `Activity` already exists (matched by `ICalUID`, `(SourceSystem, ExternalID)`, or prior `Regarding` source link), `ProjectMeetingToActivityTimeline` non-destructively enriches that row inside a transaction coordinated with `Withdraw`—revalidating withdrawal status inside the transaction, filling missing `Details` keys without clobbering existing nested properties, preserving existing descriptions unless `OverwriteDescription: true` is passed, deduplicating `ActivityLink` rows including `Role`, and never creating a duplicate timeline card.

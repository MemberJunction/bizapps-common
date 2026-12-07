---
"@mj-biz-apps/common-activity-sync": minor
---

Activity Sync: four connection settings for standing-consent Outlook sync (#518).

- `Settings.Consent.StandingIgnoresSensitivity` (Tagged only, default `false`): a standing grant is not refused for a Personal/Private/Confidential mark. Bounces, receipts, automatic replies, drafts, the skip tag, exclusions and Exclude rules still keep an item out; reply continuation still yields to a Private mark. On MJ 6.2 the probe sends two requests per window instead of three (the ORDINARY query and the control that guards it).
- `Settings.CalendarBackfill` (`{"From":"2022-01-01"}`): a resumable, page-capped backfill of meetings older than the rolling window, ending where the rolling window begins. Progress is kept in `Settings.CalendarBackfill.Progress`.
- `Settings.Visibility` (`"Private"` | `"Internal"`, default `"Private"`): who may see synced activities. Any other value stops the run before the mailbox is read.
- Withdrawal also clears `Activity.Location`.

API: `StandingRefusal` and `MarkUnreadable` take a required `ignoresSensitivity` argument, and `WriteActivityInput.Visibility` is required.

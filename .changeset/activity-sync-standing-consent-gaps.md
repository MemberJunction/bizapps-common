---
"@mj-biz-apps/common-activity-sync": minor
---

Activity Sync: four connection settings for standing-consent Outlook sync (#518).

- `Settings.Consent.StandingIgnoresSensitivity` (Tagged only, default `false`): a standing grant is not refused for a Personal/Private/Confidential mark. Bounces, receipts, automatic replies, drafts, the skip tag, exclusions and Exclude rules still keep an item out; reply continuation still yields to a Private mark. On MJ 6.2 the probe sends two requests per window instead of three (the ORDINARY query and the control that guards it).
- `Settings.CalendarBackfill` (`{"From":"2022-01-01"}`, Tagged only): a resumable, page-capped backfill of meetings older than the rolling window, ending where the rolling window begins. Progress is kept in `Settings.CalendarBackfill.Progress`. It is one pass: once it has passed a meeting, untagging or skip-tagging that meeting does not withdraw it. It is refused on KnownContact connections, which never read the Private mark.
- `Settings.Visibility` (`"Private"` | `"Internal"`, default `"Private"`): the visibility written on new synced activities. Any other value stops the run before the mailbox is read. It applies to new rows only: rows already synced keep the value they were written with. The value is a label until #347 lands: nothing on the server filters on it yet, so every user with the UI role can read synced rows either way.
- Withdrawal also clears `Activity.Location`. The Record Changes history of a withdrawn row still holds its original values (#521).

API: `StandingRefusal` and `MarkUnreadable` take a required `ignoresSensitivity` argument, and `WriteActivityInput.Visibility` is required.

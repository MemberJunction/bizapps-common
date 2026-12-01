---
"@mj-biz-apps/common-activity-sync": minor
---

Activity Sync reads the Private mark of mail on MJ 6.2, so standing consent can capture untagged email on an owned-account domain there, not only meetings. MJ 6.2's `GetMessages` drops `ContextData.Expand`, so mail arrived without PidTagSensitivity and every standing grant on mail was refused as unreadable. The Graph transport now asks Graph which messages of the same window (or lookup) are marked Personal, Private or Confidential (`SENSITIVE_MAIL_FILTER`, sent as `ContextData.Filter`, which 6.2 forwards) and records the answer on each payload as `@mj.probedSensitivity`. A failed probe, or a full probe page, leaves the mail unmarked: it still fails closed and the run says why. On an MJ that forwards `$expand` nothing changes and no extra request is made.

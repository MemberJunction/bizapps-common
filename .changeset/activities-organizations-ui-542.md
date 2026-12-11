---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-ng": minor
"@mj-biz-apps/common-activity-sync": patch
---

Fix the Activities, Organizations and People screens on large hosts (#542).

- Activities page: the page scrolls; the timeline is a server-side feed paged with Load more; the KPI figures are database counts for the current filter; search runs in the database over the text columns, and an email address or domain finds the activities linked to those people, organizations or addresses; withdrawn activities are left out; a failed load shows an error with Try again instead of an empty list. The page query follows `IX_Activity_StartedAt` so it stops after one page, and the counts load after the timeline.
- Activity drawer: shows Visibility, the mailbox, the people and records grouped by role (by record name), and the full body.
- Activity record: the Thread panel shows only for an activity in a thread and walks the thread on indexed columns (the old panel filtered on the computed `RootParentActivityID`: 17 s per record at 350k activities); Participants shows record names and an error state instead of "none" when it fails.
- Organization and Person records gain an Activities section. The org chart draws the organization's own parent and subsidiaries instead of the first 1,000 organizations by name.
- Organizations and People lists have one search box; hierarchy bookkeeping fields are hidden from the generated forms.
- Directory: the people-per-day query no longer reads a table function in FROM, which MJ 6.3's query relation gate refused.
- `@mj-biz-apps/common-entities` exports the withdrawal marker (`ACTIVITY_WITHDRAWN_EXTERNAL_ID_PREFIX`, `IsWithdrawnActivity`, `NotWithdrawnActivityFilter`).

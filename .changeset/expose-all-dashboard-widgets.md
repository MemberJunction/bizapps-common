---
"@mj-biz-apps/common-ng": minor
---

Expose four additional compiled Home and dashboard widgets alongside `CommonRecentActivityWidget` and `CommonPeopleDirectoryWidget`:

- `CommonDirectorySummaryWidget` — party headline counts, top organization type, and data completeness queues backed by saved query `Common: Directory Dashboard Summary`.
- `CommonOrganizationDirectoryWidget` — bounded organization directory with type, location, active staff count, and status filter.
- `CommonActivitySummaryWidget` — window-scoped activity KPI counts (total, inbound, outbound, scheduled) and preview list backed by a single batched `RunViews` call.
- `CommonActivitySyncHealthWidget` — Activity Sync connection status, latest run pairing, active lock indicator, and error alerts.

Register all four widgets in `MJ: Components` metadata (`metadata/applications/.common-application.json`), export them and their tree-shaking retention helpers from `public-api.ts`, and expand widget unit tests to verify discovery metadata parity.

---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-server": minor
---

Add opt-in one-way User & Employee to Person synchronization (`UserEmployeePersonSyncService`, on-demand `Common.SyncUsersAndEmployeesToPeople` Action with `DryRun` preview and conflict-safe reporting, and a `Disabled`-by-default hourly Scheduled Job) plus dual-DB `Activity.MeaningfulnessScore` (0-5 CHECK-constrained `DECIMAL(3,2)` / `NUMERIC(3,2)`), `MeaningfulnessScoredAt`, and non-PII `MeaningfulnessReason` columns with regenerated entity/GraphQL types, `ActivityMeaningfulnessInferProcessor` privacy sanitizer, and a one-click-enable Knowledge Hub Feature Pipeline (`Activity Meaningfulness Scoring`).

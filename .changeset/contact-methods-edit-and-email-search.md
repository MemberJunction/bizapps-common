---
"@mj-biz-apps/common-ng": minor
---

Keep Contact Methods and Job Functions visible in edit mode on People and Organization forms by removing `Variant="related-entity"` (which the form shell hides when no `mj-join-grid` is present) and aligning `PersonJobFunctionsPanel` `contributionKey` with `SectionKey`. Also change `Person.Email` `UserSearchPredicateAPI` metadata from `Exact` to `BeginsWith` (served by `IX_Person_Email` on SQL Server).

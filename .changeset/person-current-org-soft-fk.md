---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-ng": minor
---

`People.CurrentOrganizationID` is now a declared soft foreign key to `Organizations`, so `People` forms render it as a clickable record link and relationship-aware queries and filter pickers can traverse `People -> Organizations` directly.

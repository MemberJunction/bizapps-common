---
'@mj-biz-apps/common-entities': minor
---

Add PostgreSQL migration counterparts for all 31 previously unconverted v5.34.x–v5.52.x migrations (100% T-SQL ↔ PostgreSQL migration parity) and add `V202612091715__v5.72.x__Metadata_Sync.sql` (+ `.pg.sql`) shipping the `People.CurrentOrganizationID` soft-FK metadata.

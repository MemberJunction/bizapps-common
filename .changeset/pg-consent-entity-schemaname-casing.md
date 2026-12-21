---
"@mj-biz-apps/common-entities": minor
---

Fix PostgreSQL `Entity.SchemaName` casing for the three Contact Method Consent entities (`ConsentPurpose`, `ContactMethodConsent`, `ContactMethodConsentHistory`), restore any `EntityField` / `EntityFieldValue` metadata pruned by `R__RefreshMetadata.pg-only.sql` on upgraded PostgreSQL hosts running MJ v6.1.0+, and add CI + `pg-finalize.mjs` guards to prevent recurrence.

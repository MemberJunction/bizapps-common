---
"@mj-biz-apps/common-server": minor
---

Add canonical `common.person.professional` and `common.organization.profile` Record Digest Types, declarative source metadata, and core `bizapps-common` Record Digest source providers (`common.person.relationships`, `common.party.activities`, `common.org.people`, `common.org.relationships`) enforcing MJ's shared-digest audience rule (pre-query read-RLS skip on related entities including `Activities` and `Activity Links`, fail-closed handling on missing/unloaded metadata, counterpart-entity read/RLS checks for surfaced names, `BuildUser ∩ ReaderRole` entity and field-level security including encrypted/denied columns across all four providers) and hard execution budgets.

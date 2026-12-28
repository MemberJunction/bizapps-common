---
"@mj-biz-apps/common-entities": minor
---

Add PostgreSQL-only forward migration (`V202612220100__v7.2.x__Deduplicate_SchemaInfo.pg-only.sql`) to remove the duplicate `__mj_BizAppsCommon` `SchemaInfo` row, ensure exactly one canonical `__mj_bizappscommon` row remains on fresh installs and upgrades, and normalize mixed-case `Entity.SchemaName` rows (`ConsentPurpose`, `ContactMethodConsent`, `ContactMethodConsentHistory`) so `vwEntities` resolves cleanly on PostgreSQL.

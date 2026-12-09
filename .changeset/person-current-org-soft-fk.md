---
"@mj-biz-apps/common-entities": patch
"@mj-biz-apps/common-ng": patch
---

Declare `People.CurrentOrganizationID` (virtual column projected by `vwPeople`) as a soft foreign key to `MJ_BizApps_Common: Organizations.ID` in both `metadata/entity-fields/.person-current-org-soft-fk.json` and `codegen-schema-info.json`, and regenerate the `People` entity form (`LinkType="Record"`), entity JSDoc, and Zod schema description.

---
"@mj-biz-apps/common-entities": minor
---

Curate `(Default)` view columns for `MJ_BizApps_Common: People` (6 columns: `DisplayName`, `Title`, `CurrentOrganizationName`, `PrimaryEmail`, `PrimaryPhone`, `Status` with explicit column widths) and `MJ_BizApps_Common: Organizations` (7 columns: `Name`, `OrganizationType`, `Website`, `PrimaryPhone`, `PrimaryAddressCity`, `PrimaryAddressCountry`, `Status`), hiding redundant/duplicate fields and pinning `AutoUpdateDefaultInView: false` so CodeGen preserves these defaults.

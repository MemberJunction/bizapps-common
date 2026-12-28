---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-server": minor
---

Enable MJ Core soft delete (`DeleteType = 'Soft'`, `__mj_DeletedAt`) and record merge (`AllowRecordMerge = 1`) on `MJ_BizApps_Common: People` and `MJ_BizApps_Common: Organizations`, with filtered unique indexes (`UQ_Person_LinkedUserID`, `UQ_Organization_LinkedCompanyID`) and server-side soft-delete dependency guards in `PersonEntityServer` and `OrganizationEntityServer`.

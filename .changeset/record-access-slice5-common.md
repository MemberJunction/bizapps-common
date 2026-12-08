---
"@mj-biz-apps/common-server": minor
---

Implement Record Access Slice 5A for `bizapps-common`: `MaintainClosure` triggers and backfill on `Person.SupervisorPersonID`, `Organization.ParentID`, and `Activity.ParentActivityID`; persisted/stored computed `RecordUUID` on `ActivityLink`; `User <-> Person <-> Organization` `PrincipalGroupMember` sync; declarative `EntityAccessPolicy` metadata; template-generated `Native / Native` RLS filters on `Activity` and `ActivityLink`; and atomic backfill-before-flip to `RecordAccessModel = 'RecordGrant'`.

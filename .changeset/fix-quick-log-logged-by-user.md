---
"@mj-biz-apps/common-ng": patch
---

Populate `Activity.LoggedByUserID` from the active user in `SaveQuickActivity` and fail closed when no user is signed in, fixing `Common → Activities → Quick Log` client-side `BaseEntity.Validate()` (`Logged By User cannot be null`).

---
"@mj-biz-apps/common-server": minor
---

Register `MJ_BizApps_Common: People` as an MJ Communication Principal (`CommonPersonCommunicationPrincipal` in `@mj-biz-apps/common-server`, plus declarative `MJ: Communication Principals` and `MJ: Entity Communication Message Types` / `MJ: Entity Communication Fields` metadata). Resolves `Person.Email` at priority 1 followed by active Email `ContactMethod` rows (`IsPrimary DESC, __mj_CreatedAt ASC`), upserts `MJ: Communication Endpoints` and `MJ: Communication Endpoint Principals`, and resolves `FullName` from `DisplayName` (falling back to `FirstName` + `LastName`).

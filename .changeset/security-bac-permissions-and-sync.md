---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-server": minor
---

Harden default `UI` role entity permissions across BizApps Common and enforce strict authorization on `BizAppsCommon.SyncCompaniesToOrganizations`:

- **Scoped `UI` permissions & RLS filters (SEC-12):** Add declarative `metadata/row-level-security-filters/.security-rls-filters.json` and `metadata/entities/.security-ui-permissions.json` scoping `UI` reads on `Activity Sync Connections`, `Activity Sync Runs`, `Activity Sync Connection Rule Sets`, `Activity Sync Rules`, and `Activity Files` to the owning user, and revoking unfiltered `UI` reads on `Activity Sync Rule Sets`, `Activity Sync Exclusions`, `Addresses`, `Address Links`, and `Company Sender Identities`.
- **Company-to-Organization sync authorization (SEC-53):** Restrict `SyncCompaniesToOrganizationsServerOperation` to `Owner`, `Developer`, and `System` users and validate `CompanyID` as a strict UUID before querying `MJ: Companies`.

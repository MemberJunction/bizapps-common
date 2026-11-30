---
"@mj-biz-apps/common-ng": patch
---

Migrate 6 audited read-only header/overview `BaseFormPanel` panels (`ActivityHeaderPanel`, `OrganizationHeaderPanel`, `PersonHeaderPanel`, `ActivityContentPanel`, `ActivityFilesPanel`, `ActivityLinksPanel`) and their identity strips to compose `@memberjunction/ui-primitives-core/angular` (`mj-surface`, `mj-card`, `mj-badge`, `mj-row`, `mj-icon`), harden `RunView` scope/UUID/`CurrentUser` guards and `LogError` reporting, and preserve all `ClassFactory` registrations. Audited and skipped 6 interactive/specialized panels untouched (`ActivityHierarchyPanel`, `ActivityTypeHierarchyPanel`, `CompanySenderIdentitiesPanel`, `OrganizationAddressesPanel`, `OrganizationContactMethodsPanel`, `OrganizationHierarchyPanel`).

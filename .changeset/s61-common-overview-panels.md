---
"@mj-biz-apps/common-ng": patch
---

Migrate read-only BizApps Common header and overview `BaseFormPanel` components (`ActivityHeaderPanel`, `OrganizationHeaderPanel`, `PersonHeaderPanel`, `ActivityContentPanel`, `ActivityLinksPanel`, `ActivityFilesPanel`, and `OrganizationStaffPanel`, along with `ActivityIdentityComponent`, `OrganizationIdentityComponent`, and `PersonIdentityComponent`) to `@memberjunction/ui-primitives-core/angular` (`<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>`, `<mj-icon>`) with fail-closed missing-record/user states, Vitest DOM/registration parity specs, and Playwright before/after verification.

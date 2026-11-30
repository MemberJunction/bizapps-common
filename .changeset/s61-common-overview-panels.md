---
"@mj-biz-apps/common-ng": patch
---

Migrate 5 in-scope read-only BizApps Common header and overview `BaseFormPanel` components (`ActivityHeaderPanel`, `OrganizationHeaderPanel`, `PersonHeaderPanel`, `ActivityContentPanel`, and `ActivityLinksPanel`, along with `ActivityIdentityComponent`, `OrganizationIdentityComponent`, and `PersonIdentityComponent`) to `@memberjunction/ui-primitives-core/angular` (`<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>`, `<mj-icon>`) with fail-closed missing-record/user states, Vitest DOM/registration parity specs, and Playwright before/after verification.

# BizApps Common — Release Fortress Regression Tests

Native MemberJunction `MJ: Tests` (`Computer Use`) metadata for Stage B Level 1 UI regression checks (`bizapps-common`).

## Tests

- `REG-COMMON-0001`: Smoke check covering `CommonPeopleResource` and `CommonOrganizationsResource` using persisted `COM-WORLD` records seeded by `IT-COMMON-0001` (`noTeardown: true`).
- `REG-COMMON-0002`: Coverage across Contacts/Addresses, `CommonRelationshipGraphResource`, and `CommonActivitiesResource` using persisted `COM-WORLD` records.

## `world-manifest.common.json` Variable Resolution

Tests reference persisted records through MemberJunction's `ResolveWorldVariables` / `world-vars.mjs` syntax:
- `{{world.records.mj-bizapps-common.people.nora-calhoun}}`
- `{{world.records.mj-bizapps-common.organizations.riv}}`
- `{{world.records.mj-bizapps-common.organizations.bcp}}`
- `{{world.records.mj-bizapps-common.addresses.bcp-hq}}`
- `{{world.records.mj-bizapps-common.relationships.nora-calhoun-riv}}`

Zero record UUIDs are hardcoded in regression test definitions; unresolved placeholders fail closed before launching the browser.

## `noTeardown` World Semantics

Layer 1 regression runs assume `IT-COMMON-0001` has already seeded `COM-WORLD` with `noTeardown: true` and emitted `world-manifest.common.json`.

## Test Lifecycle & `CK_Test_Status`

Test IDs (`REG-COMMON-*`) are **append-only** and enforced by `pnpm run check:test-ids` (`.github/scripts/check-test-ids.mjs`). Never delete, rename, or reuse an existing test ID or `primaryKey.ID`.

`MJ: Tests.Status` (`CK_Test_Status`) permits only `Pending`, `Active`, or `Disabled`. To retire a test, set `"Status": "Disabled"` with a non-empty `"Configuration": { "deprecatedReason": "..." }` (and optional `"supersededBy": "REG-COMMON-XXXX"`).

## Playwright Bridge Target

`packages/Angular/playwright/verify-limits-render.mjs` is the standalone Playwright limits-rendering harness targeted to migrate onto MemberJunction's `PlaywrightTestDriver` once that driver ships on `next`.

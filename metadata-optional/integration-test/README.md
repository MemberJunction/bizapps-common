# BizApps Common — Release Fortress Integration Tests

Native MemberJunction `MJ: Tests` metadata for Stage B Level 1 (`bizapps-common`).

## Tests

- `IT-COMMON-0001`: Seeds the canonical `COM-WORLD` party directory via the `common-world` bundle (`transport: "client"`) with **`noTeardown: true`**. Check `common-world.CW3` verifies all 99 canonical record IDs in the database and writes `world-manifest.common.json` (reading `worldManifestInput` / `worldManifestOutput` from the check selector's `config`) for downstream Layer 1 regression tests and Layer 2/3 consumer Open Apps.
- `IT-COMMON-0002`: Runs `people`, `organizations`, `contacts-addresses`, and `relationships` bundles from `test-harnesses/integration.mjs`.
- `IT-COMMON-0003`: Runs `activities` and `party-lookup` bundles and declares negative FLS/RLS security expectations (`Common: Accessible Activities`, `Common: Accessible Activity Links`).

## `noTeardown` World Semantics

- Only seed tests (`IT-COMMON-0001`) set `Configuration.noTeardown: true` so canonical records remain intact after the bundle finishes.
- Canonical record IDs live in `packages/IntegrationTests/src/world/canonical-ids.ts` (never `NEWID()` or random UUIDs).
- Scratch records created by `IT-COMMON-0002` / `IT-COMMON-0003` continue to clean up after themselves.

## Test Lifecycle & `CK_Test_Status`

Test IDs (`IT-COMMON-*`) are **append-only** and enforced by `pnpm run check:test-ids` (`.github/scripts/check-test-ids.mjs`). Never delete, rename, or reuse an existing test ID or `primaryKey.ID`.

`MJ: Tests.Status` (`CK_Test_Status`) permits only:
- `Pending`
- `Active`
- `Disabled`

To retire a test, set `"Status": "Disabled"` and provide a non-empty `"Configuration": { "deprecatedReason": "..." }` (plus optional `"supersededBy": "IT-COMMON-XXXX"`).

## Playwright Bridge Target

The standalone browser limits harness at `packages/Angular/playwright/verify-limits-render.mjs` is the target for migration onto MemberJunction's `PlaywrightTestDriver` once that driver ships on `next`.

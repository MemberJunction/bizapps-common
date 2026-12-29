---
"@mj-biz-apps/common-activity-sync": minor
"@mj-biz-apps/common-ng": patch
"@mj-biz-apps/common-server": minor
---

Consolidated no-decision fixes across Activity Sync, Server, Angular, and CI gates:

- **Activity Sync (#313, Refs #310):** Wire `ActivityFileSink.Store()` and `ActivityFile` linking for included items when a sink is registered (reporting an explicit issue when a provider returns no attachment candidates for an item with `HasAttachments=true`), and resolve `DefaultStorageProviderID`, `DefaultMaxAttachmentBytes`, `StorageProviderID`, and `MaxAttachmentBytes` via `ResolvePolicy` (provider type -> connection -> rule).
- **Server (#374):** Add `Common.AttachAddress` server action (with metadata in `.common-actions.json`) to create or reuse an `Address` and link it via `AddressLink` in one transaction with `AddressType` resolution and `IsPrimary` demotion.
- **Angular (#306):** Replace remaining hardcoded colours with semantic `--mj-*` tokens and add the `scripts/check-color-tokens.mjs` CI gate.
- **CI Gates (#327, #326, #319):** Trigger `mutants.yml` on `packages/(ActivitySync|Server)/src/`, lower mutant job timeout to 35m, and validate `metadata/` in `clean-room-gate.yml`.

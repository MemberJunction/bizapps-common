---
"@mj-biz-apps/common-activity-sync": minor
"@mj-biz-apps/common-ng": patch
"@mj-biz-apps/common-server": minor
---

Consolidated no-decision fixes across Activity Sync, Server, Angular, RLS metadata, and CI gates:

- **Activity Sync (#310, #313):** Wire `ActivityFileSink.Store()` and `ActivityFile` linking for included items when a sink is registered, and resolve `DefaultStorageProviderID`, `DefaultMaxAttachmentBytes`, `StorageProviderID`, and `MaxAttachmentBytes` via `ResolvePolicy` (provider type -> connection -> rule).
- **Server (#374):** Add `Common.AttachAddress` server action (with metadata in `.common-actions.json`) to create or reuse an `Address` and link it via `AddressLink` in one transaction with `AddressType` resolution and `IsPrimary` demotion.
- **RLS Metadata (#543):** Fix `Common: Accessible Activity Links` (SQL Server + PostgreSQL) so non-owners who can read an `Internal` activity can also read its unresolved (`EntityID IS NULL`) From/To/Cc links.
- **Angular (#306, #302, #304):** Replace remaining hardcoded colours with semantic `--mj-*` tokens, add `scripts/check-color-tokens.mjs` CI gate, configure Vitest `jsdom` project for `*.dom.test.ts`, and add TestBed DOM tests for `AddressEditorComponent` and `CommonDashboardPageComponent`.
- **CI Gates (#327, #326, #323, #319):** Trigger `mutants.yml` on `packages/(ActivitySync|Server)/src/`, lower mutant job timeout to 25m, add `UNREGISTERED` base-table check to `check-entityfield-drift.mjs`, and validate `metadata/` in `clean-room-gate.yml`.

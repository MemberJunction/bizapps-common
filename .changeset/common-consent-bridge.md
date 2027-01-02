---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-server": minor
"@mj-biz-apps/common-activity-sync": patch
"@mj-biz-apps/common-ng": patch
---

Register `BizAppsCommonConsentBridge` (`BaseCommunicationConsentBridge`, key `bizapps-common`) in `@mj-biz-apps/common-server`, add `ContactMethodConsentEntityServer` in `@mj-biz-apps/common-core-entities-server`, and extend `ContactPreferenceEngine` and shared consent reconciliation/provider utilities in `@mj-biz-apps/common-entities`:

- **`BizAppsCommonConsentBridge` (`@mj-biz-apps/common-server`):**
  - Evaluates external consent for `MJ_BizApps_Common: People` and `MJ_BizApps_Common: Organizations` using the caller's `contextUser`, fail-closed multi-method roll-up (`max(ConsentStatusAt)` when multiple methods are opted out, `min(ConsentStatusAt)` when every method is opted in), and exact-row-first scope resolution. On topic-named checks (`PreferenceID != null`), a Common `'Opted Out'` still blocks the send (enforcing Common opt-outs on Marketing sends), while `'Opted In'` is never returned for a topic so MJ Core's `CommunicationPrincipalPreference` remains the sole topic opt-in authority; inbound topic events (`OnConsentChanged` with `PreferenceID != null`) continue to write nothing to Common.
  - Synchronizes inbound unsubscribe-all and class-level `OnConsentChanged` events to Common under an isolated database provider (`WithIsolatedConsentWriteProvider`), with least-privilege catalog/sender reads as the caller (retrying once on transient failure, never widening to a null organization), resilience on log/channel lookup failures for `'Opted Out'`, non-widening `'Opted In'` guards (unmapped sender, time-limited `ExpiresAt`, unresolved channel), `NormalizeEndpointAddress` address matching, and explicit `RecordedByUserID` attribution (`null` only for public/recipient/webhook routes under the real System user).
- **`ContactPreferenceEngine` & shared helpers (`@mj-biz-apps/common-entities`):**
  - `ResolveConsentForScope` evaluates exact `(Purpose, Org)` first, then compares `(Purpose, null)` and `(null, Org)` with `'Opted Out'` winning over `'Opted In'`, then general `(null, null)`. `'Not Specified'` never hides a wider decided status (`'Opted Out'` or `'Opted In'`): resolution looks past `'Not Specified'` rows to the wider scope.
  - Arrival-order-invariant wide opt-out cascade (closing every narrower non-`'Opted Out'` row whose latest history is not strictly newer) and wider opt-out lookup (checking all `'Opted Out'` history entries `>= at`, with `__mj_UpdatedAt` fallback for undated opt-outs), serialized on a parent `ContactMethod` row lock inside an isolated transaction on database providers (skipping SQL row locks on client providers such as `GraphQLDataProvider`).
  - Exported `IsUniqueConstraintError` (`@mj-biz-apps/common-entities/sql-error-utils`) and `IsDatabaseProvider` / `IsInAmbientTransaction` / `WithIsolatedConsentWriteProvider` (`@mj-biz-apps/common-entities/provider-utils`).
  - Additive API: `RecordedByUserID` and `Provider` on `SetConsentArgs`, optional `recordedByUserID` and `provider` on `OptOutByValue`, and `MatchedIDs` on `OptOutByValueResult`.
- **`ContactMethodConsentEntityServer` (`@mj-biz-apps/common-core-entities-server`):**
  - Enforces wide opt-out cascade, wider opt-out checks, older-dated history preservation, scope/method widening reconciliation, ambient-transaction joining, and rollback/post-save retry safety on direct saves.
- **`ContactMethodListComponent` (`@mj-biz-apps/common-ng`):**
  - Keeps general consent rows before specific purpose rows in the `Consents` collection order (leaving history timestamp assignment to the server) and writes only consent choices changed since the edit form opened so unrelated edits do not overwrite concurrent opt-outs.
- **`ActivitySync` (`@mj-biz-apps/common-activity-sync`):**
  - Reuses `@mj-biz-apps/common-entities/sql-error-utils` and `@mj-biz-apps/common-entities/provider-utils` directly without re-exporting.

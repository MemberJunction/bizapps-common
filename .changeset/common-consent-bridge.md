---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-server": minor
"@mj-biz-apps/common-activity-sync": patch
---

Register `BizAppsCommonConsentBridge` (`BaseCommunicationConsentBridge`, key `'bizapps-common'`) in `LoadBizAppsCommonServer()` to enforce BizApps Common `ContactMethodConsent` opt-outs during MemberJunction Core communication compliance checks and synchronize Core consent changes back into `ContactMethodConsent` and `ContactMethodConsentHistory`:

- Unconditional wide opt-out cascade inside `ContactPreferenceEngine.SetConsent` (wrapped in `RunInEntityTransaction` on transactional providers) so wide opt-outs close older narrower `'Opted In'` rows while preserving strictly newer narrower `'Opted In'` rows, plus unique-constraint concurrency retry using a shared `IsUniqueConstraintError` helper (`@mj-biz-apps/common-entities/sql-error-utils`, reused by `ActivityWriter`). Note: `@mj-biz-apps/common-entities` now declares an explicit `exports` map (`"."`, `"./sql-error-utils"`, `"./package.json"`), which restricts unlisted deep imports into `dist/`.
- Normalized principal-record address matching via `@memberjunction/communication-engine`'s `NormalizeEndpointAddress` on both `Opted Out` and `Opted In` (handling mixed-case emails on PostgreSQL and formatted phone numbers on both SQL Server and PostgreSQL) alongside additive `OptOutByValueResult.MatchedIDs`.
- Non-widening `Opted In` guards for unmapped `PreferenceID`, unmapped/missing `SenderID`, and time-limited `ExpiresAt != null` opt-ins, plus exhaustive `IsPublicConsentSource` classification recording `RecordedByUserID = null` on unauthenticated public/webhook routes under the System user and `contextUser.ID` on authenticated calls.

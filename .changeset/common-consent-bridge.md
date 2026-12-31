---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-server": minor
---

Register `BizAppsCommonConsentBridge` (`BaseCommunicationConsentBridge`, key `'bizapps-common'`) in `LoadBizAppsCommonServer()` to enforce BizApps Common `ContactMethodConsent` opt-outs during MemberJunction Core communication compliance checks and synchronize Core consent changes back into `ContactMethodConsent` and `ContactMethodConsentHistory` with recency enforcement, echo-loop prevention, non-widening unmapped `Opted In` handling, and optional `RecordedByUserID` attribution on `ContactPreferenceEngine.SetConsent` / `OptOutByValue`.

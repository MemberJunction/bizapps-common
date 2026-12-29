---
"@mj-biz-apps/common-server": patch
---

Add Axis 5 `BaseInboxMessageAction` plugins (`LinkMessageToPersonAction`, `LinkMessageToOrganizationAction`, `LogPersonCommunicationAction`) registered via `LoadBizAppsCommonServer()` so MJ Inbox automatically offers 1-click Person/Organization linking and explicit-consent CRM timeline logging strictly under the caller's `ContextUser`.

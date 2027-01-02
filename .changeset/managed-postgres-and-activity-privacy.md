---
"@mj-biz-apps/common-activity-sync": minor
"@mj-biz-apps/common-core-entities-server": minor
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-server": minor
---

Require MJ 6.3.0-edge.8 for temporary PostgreSQL schema grants on managed hosts. Use lowercase migration history on new PostgreSQL installations.

Add opt-in, rule-set-scoped phrase redaction for Activity Sync. Withdrawal now clears derived scores and scrubs Record Change payloads, including earlier withdrawals. The server reserves the `withdrawn:` prefix for consent withdrawals. Pause Activity writes and sync until the updated server, worker and migrations are all deployed.

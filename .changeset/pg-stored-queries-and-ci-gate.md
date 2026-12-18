---
"@mj-biz-apps/common-entities": minor
---

Add PostgreSQL counterparts (`.pg.sql` and `MJ: Query SQLs` entries) for all five stored queries under `metadata/queries/`, remove SQL Server schema brackets from the Job Function & Seniority `ScopeFilter` and `packages/IntegrationTests/src/sandbox-sync.ts` subquery filters, and add a self-tested CI parity guard (`.github/scripts/check-pg-query-parity.mjs`) wired into `.github/workflows/repo-checks.yml`.

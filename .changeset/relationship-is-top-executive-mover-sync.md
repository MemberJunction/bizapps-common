---
"@mj-biz-apps/common-entities": minor
"@mj-biz-apps/common-server": minor
---

Add structured `Relationship.IsTopExecutive` classification and generic mover-safe enrichment sync adapter:

- Add additive `Relationship.IsTopExecutive BIT NOT NULL DEFAULT (0)` column with paired SQL Server and PostgreSQL migrations, view refreshes (`vwRelationshipsGenerated` + `vwRelationships`), CRUD procedure updates, and generated ORM/GraphQL schema types.
- Extend the Relationship Job Function & Seniority Feature Pipeline (`818BCBB4-36DB-4CB8-A959-E7A68748C537`) prompt, output mapping, pre-cache validator (`JobFunctionSeniorityInferProcessor`), and golden-set test suite (`EVAL-COMMON-0002`, expanded with 28 new positive/negative `IsTopExecutive` edge cases to 64 total cases).
- Export `CommonApolloMoverSyncAdapter` bridging MemberJunction's `ApolloPersonSyncEngine` (`IApolloPersonStoreAdapter`) to BizApps Common's `Person`, `Organization`, `Relationship`, `ContactMethod`, and optional multi-provider `PersonExternalIdentity` entities, with mover-safe end-dating (`Status = 'Ended'`), historical email preservation, and a structured `OnPersonEmployerMoved` hook carrying `{ personId, originOrganizationId, destinationOrganizationId, newRelationshipId, jobFunctionCode, seniorityLevelCode, isTopExecutive }`.

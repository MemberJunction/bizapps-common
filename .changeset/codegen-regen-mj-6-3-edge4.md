---
"@mj-biz-apps/common-entities": minor
---

Regeneration-only `@memberjunction/cli@6.3.0-edge.4` CodeGen catch-up on `next` (no schema DDL changes):
- Captures verbatim `EntityUniqueKey`, `EntityIndex`, `EntityFieldValue`, base view, FK index, and CRUD stored-procedure updates emitted by `6.3.0-edge.4` in `migrations/V202612171200__v7.1.x__MJ_6_3_Edge4_CodeGen_Regen.sql` (PostgreSQL twin is release work per `CLAUDE.md`).
- Regenerates `packages/Server/src/generated/graphql-schemas/__mj_BizAppsCommon.ts` (removes legacy per-entity `Run<E>View*` / `<E>(pk)` read operations and `Run<E>ViewResult` wrapper types dropped by `@memberjunction/codegen-lib@6.3.0-edge.4`; zero hand-written callers found in Common, Sales, Marketing, `aidp-next`, or `edge5-browser-host`).
- Regenerates entity/schema outputs and generated Angular form templates from the same CLI run, appends an entity-scoped `spUpdateExistingEntityFieldsFromSchema` call for the 3 entities whose virtual view-joined columns became nullable (`AllowsNull` 0 → 1) after base-view regeneration (5 fields total), and adds the matching `|| ''` null guard in `contact-method-list.component.ts`.
- Note: `packages/Entities/src/generated/queries/` emitted by `6.3.0-edge.4` is intentionally omitted (pending owner decision on whether to declare `@memberjunction/core-entities` in `@mj-biz-apps/common-entities` or add an upstream CodeGen opt-out switch).

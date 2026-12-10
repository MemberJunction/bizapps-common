---
"@mj-biz-apps/common-entities": minor
---

Distill the four MJ 6.3 edge-only migrations into a single consolidated migration pair (`V202612170000__v7.0.x__MJ_6_3_Consolidated_Edge.sql` and `.pg.sql`), update `changes.yml` with band-aware migration timestamp watermarks, and add the standalone `prepare-metadata-sync.yml` workflow.

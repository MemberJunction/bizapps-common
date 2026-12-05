---
'@mj-biz-apps/common-entities': minor
---

PostgreSQL baseline `B202612041710__v6.3.x__Baseline.pg.sql`, covering every migration through v5.69 and the 6.3 edge-only migrations. A fresh PostgreSQL install runs only this file and is complete without `mj codegen`: views, CRUD functions, triggers and grants are CodeGen's native PostgreSQL output. Fresh installs skip the released PostgreSQL files that do not apply on an empty database (v5.54 to v5.61 and v5.69). Existing installs are unaffected.

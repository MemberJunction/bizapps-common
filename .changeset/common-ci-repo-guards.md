---
"@mj-biz-apps/common-entities": patch
"@mj-biz-apps/common-server": patch
---

Harden repository and CI guards: reject exact own-package version pins (#342), allow `refs/tags/` expressions and catch REST merges in `check-release-pushes` (#339, #334), reject shallow clones, `.mj-sync.json` defaults drift, and boilerplate-only seeds in `check-release-seed-cadence` (#337, #336, #335), remove unused `simple-git` devDependency (#332), tighten nested-delete and layered-view unit guards (#328, #325), and add local `lint:entityfield-sequence` / `lint:no-prune` scripts (#322).

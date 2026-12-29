---
"@mj-biz-apps/common-ng": patch
---

Render clickable `bizapps-stat-tile` elements as a native `<button type="button">` and inert tiles as a `<div>`, removing hand-built `role`, `tabindex`, and keyboard activation/Space-scroll handlers while keeping `Clickable` override precedence, em-dash rendering, and `<mj-stat-tile>` composition (#309).

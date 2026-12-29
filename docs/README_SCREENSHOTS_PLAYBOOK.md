# README Screenshots Playbook — The More Cheese Showcase Standard (`bizapps-common`)

This playbook documents the repeatable, 100% public-safe, zero-PII marketing screenshot pipeline for **`MemberJunction/bizapps-common`** (`v6.3`), built on the shared **International Cheese Federation (ICF / More Cheese)** showcase universe.

---

## Why This Pattern Exists

Hand-captured README screenshots drift rapidly: demo data breaks, UI regressions slip into production, and refreshing 8 screenshots becomes a manual chore. The **More Cheese Showcase Standard** turns documentation imagery into an automated, deterministic engineering workflow that doubles as a **live full-stack UX & visual regression audit**:

1. **Idempotent Domain Seed (`pnpm run seed:showcase`)** — populates a rich, cohesive International Cheese Federation (ICF) directory (chapters, member creameries, master cheesemakers, contact methods, communication consents, relationships, and timeline activities) with zero PII.
2. **Live Full-Stack Verification (`pnpm run test:integration:live`)** — verifies CRUD, GraphQL wire multi-persona reads, and live-LLM `Chief of Staff` execution against the exact same database.
3. **Deterministic HiDPI Capture (`pnpm run screenshots:refresh`)** — drives Chromium via `playwright-cli` at `1440×900` (`@2x`), asserts `0` console errors after every frame, and optimizes every PNG under `500 KB`.
4. **Mandatory 7-Point Visual QA Loop** — every captured PNG is inspected visually; any UI polish defect is fixed in Angular/server code before committing.

---

## Pipeline Architecture

```mermaid
flowchart LR
    A["1. Isolated DB + Stack (MJAPI :4135 + Explorer :4205)"] --> B["2. Seed More Cheese ICF World (pnpm run seed:showcase)"]
    B --> C["3. Live Integration Suite (pnpm run test:integration:live)"]
    C --> D["4. Playwright HiDPI Capture (pnpm run screenshots:refresh)"]
    D --> E{"5. 7-Point Visual QA (0 errors, <500KB, crisp UI)"}
    E -- "Polish Needed" --> F["Fix Angular / Server / Seed & Rebuild"]
    F --> D
    E -- "All Frames Spotless" --> G["6. Commit docs/images/readme/, README.md & SHOWCASE_GUIDE.md"]
```

---

## Running the Two-Command Refresh

### 1. Boot an Isolated Stack

Use a dedicated SQL Server database (`READ_COMMITTED_SNAPSHOT ON`) with local dev auth configured for the public-safe ICF presenter account:

```bash
MJ_DEV_AUTH_ENABLED=true
MJ_DEV_AUTH_DEFAULT_EMAIL=claire.dubois@morecheese.org
```

### 2. Re-Seed & Capture

```bash
# Step 1: Idempotently populate the ICF More Cheese party directory
pnpm run seed:showcase

# Step 2: Capture & optimize all 8 HiDPI screenshots (0 console errors asserted)
pnpm run screenshots:refresh -- --url http://localhost:4205 --out docs/images/readme
```

---

## The 7-Point Visual QA Rubric

Every screenshot must pass all 7 gates before entering `docs/images/readme/`:

| # | Gate | Reject Immediately If Found |
|---|---|---|
| 1 | **Zero Console & Runtime Errors** | Any red toast, GraphQL error banner, or non-zero `console error` count |
| 2 | **Zero Raw UUIDs or Placeholders** | Raw GUIDs instead of names, `"undefined"`, `"null"`, `"NaN"`, `Test 123` |
| 3 | **Zero Clipping or Overflow** | Cropped buttons at `1440px`, overlapping headers, broken multi-line badges |
| 4 | **Rich, Realistic ICF Density** | Empty grids, blank relationship graph, single-row toy tables |
| 5 | **100% Public-Safe Personas** | Any real PII or proprietary company/email names (must show `Claire Dubois` / `CD` and `@morecheese.org`) |
| 6 | **Crisp Typography & Spacing** | Cramped detail panels, truncated titles, overlapping overlays |
| 7 | **Fast GitHub Rendering (`< 500 KB`)** | Bloated multi-megabyte raw PNGs that slow down `README.md` loads |

---
name: refresh-readme-screenshots
description: Deterministically re-seed the International Cheese Federation (More Cheese) party directory, boot the isolated BizApps Common stack, capture 8 HiDPI marketing screenshots for README.md and docs/SHOWCASE_GUIDE.md, optimize them under 500 KB, and run the 7-point visual QA checklist.
---

# Refresh README Screenshots (`bizapps-common`)

Use this skill whenever UI views, directory dashboards, identity headers, relationship graphs, activity timelines, or Chief of Staff directory experiences change in `MemberJunction/bizapps-common` and the flagship visuals in `docs/images/readme/` + `README.md` + `docs/SHOWCASE_GUIDE.md` need a fresh capture.

This skill follows the reusable **BizApps More Cheese Showcase Standard** documented in [`docs/README_SCREENSHOTS_PLAYBOOK.md`](../../../docs/README_SCREENSHOTS_PLAYBOOK.md) — zero hand-cropping, zero PII, and zero proprietary leaks.

---

## Prerequisites

1. **Isolated workspace & database** (never run showcase seeds against a developer's primary DB):
   - Dedicated SQL Server database with `READ_COMMITTED_SNAPSHOT ON` (e.g. `MJ_MoreCheese_Pod1_4205`).
   - MJ core and `bizapps-common` migrations applied + `metadata/` pushed via `mj sync push` from a staging copy (never leave `"sync"` diffs in git).
2. **Live servers running** against the isolated database:
   - `MJAPI` running with local dev auth (`MJ_DEV_AUTH_ENABLED=true`, `MJ_DEV_AUTH_DEFAULT_EMAIL=claire.dubois@morecheese.org`) and active LLM vendor key(s) for Shot 08.
   - `MJExplorer` serving with `AUTH_TYPE: 'local'` pointed at that `MJAPI` port (default example: `http://localhost:4205`).
3. **Playwright CLI** (`playwright-cli`) installed on PATH or in `~/.nvm/versions/node/*/bin/playwright-cli`, plus `sharp` or macOS `sips` (auto-used to keep every PNG `< 500 KB`).

---

## Step-by-Step Procedure

### Step 1 — Seed (or Re-Seed) the More Cheese (ICF) Party Directory

Run the idempotent seed script from the `bizapps-common` repository root:

```bash
pnpm run seed:showcase
```

This idempotently populates the International Cheese Federation (ICF) showcase dataset:
- **7 ICF MJ Users** including auto-login presenter `Claire Dubois` (`claire.dubois@morecheese.org`, initials `CD`) and supporting/RLS accounts (`bianca.fonseca@morecheese.org`, `sofia.morales@morecheese.org`, etc.).
- **16 ICF Organizations** with multi-level `ParentID` hierarchy (ICF HQ → 4 Regional Chapters + 11 member creameries, cooperatives, subsidiaries, and reference laboratories).
- **16 ICF People** with crisp SVG monogram avatars, seniority levels, job functions, reporting chains, contact methods, and explicit Marketing/Transactional consent statuses (`Opted In`, `Opted Out`, `Not Specified`).
- **26+ Typed Relationships** powering the interactive Relationship Network Graph and **10 Unified Timeline Activities** (8 `Internal` + 2 `Private` for visibility verification).

### Step 2 — Run the Automated HiDPI Capture Script

```bash
pnpm run screenshots:refresh -- \
  --url http://localhost:4205 \
  --out docs/images/readme
```

Optional flags:
- `--mirror /abs/path/to/dir` — copy every optimized PNG to a second review directory.
- `--only 1,3,6` — re-capture specific shot numbers after a targeted UI polish.
- `--skip-chat-llm` — capture Shots 01–07 only when running without live LLM keys (never skip Shot 08 for release README refreshes).

Canonical 8-shot manifest:

| File | Surface |
|---|---|
| `01-directory-command-center.png` | Common Directory Dashboard — ICF Party KPIs, Coverage & Activity Overview |
| `02-people-directory.png` | People Directory — ICF Master Cheesemakers, Leaders & Linked Users |
| `03-person-profile-contacts-consent.png` | Person Detail Form — Identity Header, Contact Methods, Consent & Relationships |
| `04-organizations-directory.png` | Organizations Directory — ICF Chapters, Creameries & Accredited Labs |
| `05-organization-hierarchy-tree.png` | Organization Detail — ICF HQ Parent/Child Regional Chapter Hierarchy Tree |
| `06-relationship-network-graph.png` | Interactive Relationship Network Graph — Multi-Party Ties |
| `07-unified-activity-timeline.png` | Unified Activity Timeline — Meetings, Calls, Emails & Inspection Notes |
| `08-chief-of-staff-directory-copilot.png` | Live Chief of Staff AI Directory Copilot (`/app/chat` grounded ICF briefing) |

### Step 3 — Mandatory Visual QA Inspection (NEVER Skip!)

Inspect **every PNG** (`docs/images/readme/01..08.png`) visually with your image viewer / `read_file` tool against all 7 quality gates:

1. **Zero errors or broken states**: No red banners, toast errors, blank tables, or loading spinners (`0` console errors enforced by script).
2. **Zero raw UUIDs or placeholder strings**: Every person, organization, address, contact, and activity shows human display names — never `"undefined"`, `"null"`, or `"NaN"`.
3. **Zero text clipping or overflow**: Action buttons, identity headers, badges, and graph controls fit cleanly within `1440×900`.
4. **Authentic More Cheese / ICF content only**: Logged-in avatar shows `CD` (`Claire Dubois`); zero real PII or proprietary company names anywhere.
5. **Rich visual density**: Multi-level chapter hierarchy, dense relationship graph, and populated activity timeline.
6. **Grounded live AI briefing (Shot 08)**: Chief of Staff cites real seeded ICF chapters, Bianca Fonseca / Alpine Heritage Creamery, marketing opt-outs, and recent touchpoints.
7. **Fast GitHub rendering (`< 500 KB`)**: Every PNG is crisp HiDPI and under `500 KB`.

### Step 4 — Verify Public Cleanliness & Commit

1. Verify zero proprietary or internal company names or email domains appear in `README.md`, `docs/`, `scripts/`, `.claude/`, `.agents/`, or `test-harnesses/` (all showcase accounts must use `@morecheese.org`).
2. Stage explicitly (`git add docs/images/readme/*.png README.md docs/SHOWCASE_GUIDE.md`) — never commit `.env`, `mj.config.cjs`, or `metadata/` `"sync"` blocks.

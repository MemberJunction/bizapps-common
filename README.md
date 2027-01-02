<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://github.com/MemberJunction/MJ/raw/main/MJ_logo_dark.png">
    <source media="(prefers-color-scheme: light)" srcset="https://github.com/MemberJunction/MJ/raw/main/MJ_logo.webp">
    <img alt="MemberJunction" src="https://github.com/MemberJunction/MJ/raw/main/MJ_logo.webp" width="220">
  </picture>
</p>

<h1 align="center">MemberJunction BizApps — Common (v6.3)</h1>

<p align="center">
  <strong>The shared party directory, organizational hierarchy, communication consent, relationship graph, and unified activity timeline for every MemberJunction Open App.</strong>
</p>

<p align="center">
  <a href="#visual-tour">Visual Tour</a> &middot;
  <a href="docs/BUILT_IN_VIEWS.md">Built-In Views</a> &middot;
  <a href="docs/NOTIFICATIONS.md">Notifications</a> &middot;
  <a href="docs/external-identities-hiring-signals-and-position-changes.md">External Identities &amp; Hiring Signals</a> &middot;
  <a href="docs/SHOWCASE_GUIDE.md">More Cheese Showcase Guide</a> &middot;
  <a href="#architecture">Architecture</a> &middot;
  <a href="#quick-start">Quick Start</a> &middot;
  <a href="#testing--verification">Testing</a> &middot;
  <a href="#refreshing-readme-screenshots">Screenshot Skill</a>
</p>

<p align="center">
  <img alt="MJ Version" src="https://img.shields.io/badge/MemberJunction-6.3%2B-blue?style=flat-square" />
  <img alt="Angular" src="https://img.shields.io/badge/Angular-21-DD0031?style=flat-square&logo=angular&logoColor=white" />
  <img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-5.9-3178C6?style=flat-square&logo=typescript&logoColor=white" />
  <img alt="Databases" src="https://img.shields.io/badge/SQL_Server_%26_PostgreSQL-Dual_Dialect-336791?style=flat-square" />
  <a href="./LICENSE"><img alt="License: BUSL-1.1" src="https://img.shields.io/badge/License-BUSL--1.1-green?style=flat-square" /></a>
</p>

![BizApps Common Directory Command Center — ICF Party Overview](docs/images/readme/01-directory-command-center.png)

> **Interactive Functional Walkthrough:** Explore the full end-to-end **International Cheese Federation (More Cheese)** persona journeys, AI Chief of Staff prompts, consent & visibility architecture, and live test matrix in **[`docs/SHOWCASE_GUIDE.md`](docs/SHOWCASE_GUIDE.md)**.

---

## Why BizApps Common?

Every business application — CRM, collaboration portals, committees, voting, task management, orders, and strategic planning — needs a single source of truth for **who people are**, **how organizations nest**, **how they connect**, **whether you may contact them**, and **what happened across every touchpoint**.

Instead of duplicating `Contacts` and `Accounts` in every silo, **BizApps Common (`__mj_BizAppsCommon`)** ships as the foundational **MemberJunction Open App** that every downstream BizApps application builds on:

| Pillar | What Ships Out of the Box |
|---|---|
| **Unified Party Directory** | `People` and `Organizations` with rich identity headers, `LinkedUserID` MJ user binding, `SupervisorPersonID` reporting chains, `Job Functions`, `Seniority Levels`, and multi-level `ParentID` organization hierarchies |
| **Polymorphic Addresses & Contact Methods** | Shared `Addresses` + `AddressLinks` attached to any MJ entity, plus typed `ContactMethods` (Email, Phone, LinkedIn, Website) with primary-per-type enforcement |
| **Auditable Communication Consent** | `ContactMethodConsents` + immutable `ContactMethodConsentHistories` tracking `Opted In`, `Opted Out`, and `Not Specified` per `ConsentPurpose` (`Marketing`, `Transactional`) and requesting organization |
| **Interactive Relationship Network Graph** | Directional `Relationships` (`Employee`, `Board Member`, `Member`, `Partner`, `Vendor`, `Consultant`, `Reports To`) rendered in Force, Hierarchy, and Circular network layouts |
| **Unified Cross-App Activity Timeline** | `Activities` + polymorphic `ActivityLinks` + optional `MJ Docs` (`ArtifactID`) + pluggable mailbox/calendar sync (`ActivitySyncConnections`, `ActivitySyncRuleSets`) with `Internal` vs `Private` visibility |
| **External Identities, Hiring Signals & Position Changes** | Metadata-driven `ExternalIdentities` (`BaseExternalIdentity` drivers for Apollo & LinkedIn), prioritized `OrganizationJobsPages` + `OrganizationJobPostings` + `OrganizationJobCrawlRuns` (3-layer member board filter, 2-miss close guard, 180-day repost linking), and `Activity.MeaningfulnessScore` warmth-gated `PersonPositionChangeEvents` ([guide](docs/external-identities-hiring-signals-and-position-changes.md)) |
| **AI Chief of Staff Integration** | Native **`Common Directory & Activity`** skill with RLS-safe `Get Records` / `Get Record` + `Common.GetPartySignals` + `Common.LogActivity` actions for grounded executive briefings |

---

## Visual Tour

> All screenshots below are captured automatically at `1440×900` HiDPI (`@2x`) from the repeatable, 100% public-safe **International Cheese Federation (More Cheese)** showcase dataset (`pnpm run seed:showcase` + `pnpm run screenshots:refresh`).

### 1. Directory Command Center
Staff and executives land on the operational **Directory** dashboard showing live party metrics, chapter & creamery coverage, quick creation triggers, and recent directory momentum.

![Common Directory Command Center](docs/images/readme/01-directory-command-center.png)

### 2. People Directory
Browse and filter every person across the federation — staff, board chairs, master cheesemakers, researchers, and outside reviewers — complete with avatar monograms, current organization, primary contact details, and active status.

![People Directory](docs/images/readme/02-people-directory.png)

### 3. Person Profile, Contact Methods, Consent & Relationships
Opening any person (e.g., *Bianca Fonseca*, Standards Chair at *Alpine Heritage Creamery*) brings together the **Identity Header**, `<bizapps-contact-method-list>`, Marketing/Transactional consent state, `<bizapps-address-editor>`, and `<bizapps-relationship-list>` in one cohesive workspace.

![Person Detail — Contacts, Consent & Relationships](docs/images/readme/03-person-profile-contacts-consent.png)

### 4. Organizations Directory
Manage trade associations, regional chapters, member creameries, cooperatives, LLCs, and accredited laboratories with type badges, websites, cities, and monogram branding.

![Organizations Directory](docs/images/readme/04-organizations-directory.png)

### 5. Organization Detail & Multi-Level Hierarchy Tree
Opening *International Cheese Federation* reveals `<bizapps-org-hierarchy-tree>` displaying the live parent-child hierarchy across all four regional chapters (*Europe & Alpine*, *North America*, *Asia-Pacific*, *Iberia & Latin America*) alongside headquarters addresses and cross-org ties.

![Organization Detail & Hierarchy Tree](docs/images/readme/05-organization-hierarchy-tree.png)

### 6. Interactive Relationship Network Graph
Explore multi-party affiliations visually in **Force**, **Hierarchy**, or **Circular** layouts — seeing how board members, chapters, creameries, research labs, and cold-chain partners connect in real time.

![Interactive Relationship Network Graph](docs/images/readme/06-relationship-network-graph.png)

### 7. Unified Activity Timeline
Track meetings, calls, emails, site inspection notes, and automated entity events across every party on one chronological timeline with instant **Quick Log**, type filters, and period controls.

![Unified Activity Timeline](docs/images/readme/07-unified-activity-timeline.png)

### 8. Chief of Staff AI Directory Copilot
Ask natural-language directory questions in `/app/chat` — the **`Common Directory & Activity`** Chief of Staff skill queries live `MJ_BizApps_Common` entities under the caller's exact permissions to deliver grounded ICF briefings with zero unintended mutations.

![Chief of Staff AI Directory Copilot](docs/images/readme/08-chief-of-staff-directory-copilot.png)

---

## Architecture

```mermaid
flowchart TB
    subgraph UI["BizApps Common Angular App (@mj-biz-apps/common-ng)"]
        DIR["Directory Command Center · People · Organizations · Activities"]
        GRAPH["Interactive Relationship Graph (Force · Hierarchy · Circular)"]
        WIDGETS["Reusable Widgets: Address Editor · Contact Method List · Relationship List · Org Hierarchy Tree"]
    end

    subgraph Server["Domain & Server Layer (@mj-biz-apps/common-entities · core-entities-server · actions · server)"]
        ENT["Typed BaseEntity Subclasses + Zod Schemas + Reporting Chain & Contact Preference Engines"]
        SYNC["ActivitySync Engine (Microsoft365 · Gmail · Zoom · RuleSets · Exclusions)"]
        ACT["Typed Actions: Common.GetPartySignals · Common.LogActivity · Common.SyncActivities"]
        COS["Chief of Staff Skill: Common Directory & Activity (RLS-Safe Get Records + Get Record)"]
    end

    subgraph Schema["Dual-Dialect Schema (__mj_BizAppsCommon — SQL Server & PostgreSQL)"]
        PARTY["People · Organizations · Relationships · JobFunctions · SeniorityLevels"]
        REACH["Addresses · AddressLinks · ContactMethods · ContactMethodConsents"]
        ACTDB["Activities · ActivityLinks · ActivityFiles · ActivitySync*"]
    end

    subgraph Downstream["Downstream BizApps Open Apps"]
        APPS["Collaboration · Tasks · Voting · Planning · Committees · Orders · Sales · Contracts"]
    end

    UI --> Server
    Server --> Schema
    Downstream --> Schema
    Downstream --> WIDGETS
```

### Package Map

| Package | NPM Name | Role |
|---|---|---|
| `packages/Entities` | `@mj-biz-apps/common-entities` | Generated `BaseEntity` subclasses, Zod schemas, `ReportingChain`, `ContactPreferenceEngine`, `PersonUserLink` |
| `packages/CoreEntitiesServer` | `@mj-biz-apps/common-core-entities-server` | Server-authoritative entity subclasses (`Activity` immutability, consent history auditing, primary invariants) |
| `packages/ActivitySync` | `@mj-biz-apps/common-activity-sync` | Pluggable mailbox/calendar ingestion contracts, rule-set evaluation, exclusion filters, and [content redaction and withdrawal](docs/activity-sync-privacy.md) |
| `packages/Actions` | `@mj-biz-apps/common-actions` | Generated typed action wrappers |
| `packages/Server` | `@mj-biz-apps/common-server` | Server bootstrap (`LoadBizAppsCommonServer`), GraphQL resolvers, `Common.GetPartySignals`, `Common.LogActivity` |
| `packages/Angular` | `@mj-biz-apps/common-ng` | Explorer `Common` application (5 tabs), custom forms, and 15+ standalone reusable UI widgets |
| `packages/IntegrationTests` | `@mj-biz-apps/common-integration-tests` | GraphQL-wire integration bundles (`common-world`, `people`, `organizations`, `contacts-addresses`, `relationships`, `activities`) |

---

## Installation & Quick Start

Install as a MemberJunction Open App (`>=6.3.0-edge.1 <7.0.0`):

```bash
mj app install https://github.com/MemberJunction/bizapps-common
```

Or run locally in a MemberJunction workspace:

```bash
# 1. Build all packages
pnpm run build:packages

# 2. Run all unit tests across 7 packages
pnpm run test

# 3. Apply SQL Server migrations & push metadata (from a staging copy)
pnpm run mj:migrate
npx mj sync push --dir ./metadata --ci

# 4. Seed the International Cheese Federation (More Cheese) showcase world
pnpm run seed:showcase
```

---

## Testing & Verification

| Command | What It Verifies |
|---|---|
| `pnpm run test` | Fast Vitest unit suites across `Entities`, `ActivitySync`, `Server`, `Angular`, and `IntegrationTests` |
| `pnpm run test:integration` | GraphQL-wire integration bundles against a live `MJAPI` (`common-world`, `people`, `organizations`, `contacts-addresses`, `relationships`, `activities`, `party-lookup`, `sender-identities`) |
| `pnpm run test:integration:live` | End-to-end live full-stack suite against `MJAPI` + seeded More Cheese DB: **(1)** Org hierarchy, Person, AddressLink, Consent, Relationship & Activity CRUD with clean teardown; **(2)** multi-persona GraphQL wire reads across `Claire Dubois`, `Bianca Fonseca`, and `Sofia Morales`; **(3)** live-LLM `Chief of Staff` execution verifying `Common Directory & Activity` skill activation, grounded ICF answers, real token usage, and zero mutations |
| `pnpm run check:uuid` | Verifies all hand-written TS compares record IDs with `UUIDsEqual` for SQL Server / PostgreSQL parity |

---

## Refreshing README Screenshots

Refresh all 8 screenshots in `docs/images/readme/` deterministically whenever UI views evolve:

```bash
# 1. Re-seed the idempotent International Cheese Federation (More Cheese) party directory
pnpm run seed:showcase

# 2. Capture & optimize all 8 HiDPI (1440x900 @2x, < 500 KB) PNGs with 0-console-error assertions
pnpm run screenshots:refresh -- --url http://localhost:4205 --out docs/images/readme
```

- **Reusable Agent Skill**: [`.claude/skills/refresh-readme-screenshots/SKILL.md`](.claude/skills/refresh-readme-screenshots/SKILL.md) (mirrored in [`.agents/skills/refresh-readme-screenshots/SKILL.md`](.agents/skills/refresh-readme-screenshots/SKILL.md))
- **Playbook & 7-Point Visual QA Rubric**: [`docs/README_SCREENSHOTS_PLAYBOOK.md`](docs/README_SCREENSHOTS_PLAYBOOK.md)
- **Notifications & Unified Inbox Guide**: [`docs/NOTIFICATIONS.md`](docs/NOTIFICATIONS.md)
- **Full Functional Walkthrough**: [`docs/SHOWCASE_GUIDE.md`](docs/SHOWCASE_GUIDE.md)

---

## License

Business Source License 1.1 — see [LICENSE](./LICENSE) for details.

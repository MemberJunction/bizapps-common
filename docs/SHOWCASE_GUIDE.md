# BizApps Common — More Cheese (ICF) Showcase Guide

> **Public-Safe Functional & Architectural Walkthrough** for **`MemberJunction/bizapps-common` (`v6.3`)** powered by the fictional **International Cheese Federation (ICF / More Cheese)** world.

---

## 1. The More Cheese Showcase Universe

To demonstrate how **BizApps Common** acts as the single party-directory backbone for an entire association and every downstream MemberJunction Open App, `pnpm run seed:showcase` populates a realistic, 100% public-safe federation:

- **Managing Director (Presenter Auto-Login)**: **Claire Dubois** (`claire.dubois@morecheese.org`, initials `CD`) — Managing Director, International Cheese Federation (Geneva HQ).
- **17 Organizations in a Multi-Level Hierarchy**:
  - Root: **International Cheese Federation (`ICF`)** (`Association`, Geneva)
  - 4 Regional Chapters (`ParentID -> ICF`): **ICF Europe & Alpine Chapter** (Zurich), **ICF North America Chapter** (Madison, WI), **ICF Asia-Pacific Chapter** (Sapporo), and **ICF Iberia & Latin America Chapter** (Toledo)
  - 12 Member Creameries, Cooperatives, Subsidiaries & Labs: *Alpine Heritage Creamery* → *Gruyères Affinage Cellars*, *Nordic Farmstead Collective* → *Nordic Cold-Chain Trading*, *Val d'Aosta Caseificio Cooperativo*, *Hokkaido Meadow Dairy Guild*, *Manchego Artisans Cooperative*, *Aegean Ewe's Milk Guild*, *Highland Raw-Milk Creamery*, *Loire Valley Chèvre Collective*, *Vermont Pasture & Cave Affineurs*, and *Dairy Microbiology Reference Institute (DMRI)*.
- **16 Leaders, Master Cheesemakers & Reviewers**: Linked to active MJ users where applicable, complete with `SeniorityLevelID`, `PersonJobFunctions`, `SupervisorPersonID` chains, physical addresses, typed `ContactMethods`, and explicit Marketing/Transactional `ContactMethodConsents`.
- **30 Typed Relationships & 10 Unified Timeline Activities**: Covering employment, board governance, chapter memberships, lab partnerships, cold-chain vendors, and recent cross-party meetings/calls/inspections (including `Private` executive drafts for visibility verification).

---

## 2. Guided Feature Walkthrough

### Journey A — Operational Directory Oversight (`Directory`, `People`, `Organizations`)

1. Open **`/app/common`** to land on the **Directory Command Center** with live federation KPIs and quick entry points.

![Directory Command Center](./images/readme/01-directory-command-center.png)

2. Switch to **People** to search across all 16 ICF leaders, filter by status or organization, or launch a new person record.

![People Directory](./images/readme/02-people-directory.png)

3. Double-click **Bianca Fonseca** to open the **Person Detail Form**, showcasing `<bizapps-person-identity>`, `<bizapps-contact-method-list>`, Marketing & Transactional consent badges, `<bizapps-address-editor>`, and directional affiliations via `<bizapps-relationship-list>`.

![Person Profile — Contacts, Consent & Relationships](./images/readme/03-person-profile-contacts-consent.png)

4. Switch to **Organizations** and open **International Cheese Federation** to inspect `<bizapps-org-hierarchy-tree>` rendering ICF HQ and all four regional chapters in a clickable hierarchy.

![Organizations Directory](./images/readme/04-organizations-directory.png)

![Organization Hierarchy Tree](./images/readme/05-organization-hierarchy-tree.png)

---

### Journey B — Visual Network Discovery (`Relationships`)

Navigate to the **Relationships** tab to launch `<bizapps-common-relationship-graph>`. Toggle between **Force**, **Hierarchy**, and **Circular** layouts, zoom in on hubs such as *International Cheese Federation* or *Claire Dubois*, and inspect directional edge labels (`Board Member`, `Employee`, `Member`, `Partner`, `Vendor`, `Consultant`, `Reports To`).

![Interactive Relationship Network Graph](./images/readme/06-relationship-network-graph.png)

---

### Journey C — Unified Cross-App Activity Timeline (`Activities`)

Navigate to **Activities** to review meetings, calls, emails, and site inspection notes across the entire federation. Use **Quick Log** for sub-2-second capture or open the full form to attach polymorphic `ActivityLinks` (linking one meeting simultaneously to multiple People and Organizations) or opt-in `MJ Docs` (`ArtifactID`).

![Unified Activity Timeline](./images/readme/07-unified-activity-timeline.png)

---

### Journey D — Grounded AI Briefings with Chief of Staff (`/app/chat`)

Open `/app/chat` as **Claire Dubois** (`CD`) and ask the **Chief of Staff** questions that activate the **`Common Directory & Activity`** skill:

- *"Using the Common Directory & Activity skill, list the International Cheese Federation regional chapters, identify who chairs Standards at Alpine Heritage Creamery, and summarize our most recent touchpoint there."*
- *"Which ICF leaders have opted out of Marketing consent on their primary email?"*
- *"Who reports to Claire Dubois across the ICF regional chapters?"*
- *"Log a follow-up call with Haruto Yamamoto regarding the Sapporo symposium."* *(Requires explicit user confirmation before calling `Common.LogActivity`.)*

![Chief of Staff AI Directory Copilot](./images/readme/08-chief-of-staff-directory-copilot.png)

---

## 3. Security, Privacy & Consent Architecture

- **Consent-First Outreach**: `ContactMethodConsent` separates `Marketing` vs `Transactional` consent per requesting organization (`Opted In` | `Opted Out` | `Not Specified`), and server entity hooks append an immutable audit row to `ContactMethodConsentHistory` on every status change.
- **Activity Immutability & Visibility**: `ActivityEntityServer` prevents post-creation mutation of `LoggedByUserID` so audit provenance cannot be forged. Activities distinguish `'Internal'` team touchpoints from `'Private'` user drafts (`Activity.Visibility`).
- **RLS-Safe AI Access**: The `Common Directory & Activity` Chief of Staff skill binds `Get Records`, `Get Record`, `Common.GetPartySignals`, and `Common.LogActivity` — all executing strictly under the calling user's `ContextUser` with zero raw SQL.

---

## 4. Live Integration Test Matrix (`pnpm run test:integration:live`)

| Check ID | Pillar | What Is Verified Live Against `MJAPI` + Seeded DB |
|---|---|---|
| `L1` | CRUD & Hierarchy | Creates parent + child `Organization` (`ParentID`), verifies round-trip over GraphQL `RunDynamicView` |
| `L2` | Party, Contact & Consent | Creates `Person`, `ContactMethod`, `ContactMethodConsent` (`Opted Out`), `Address`, and polymorphic `AddressLink` |
| `L3` | Relationships & Timeline | Creates directional `Relationship` + `Activity` + polymorphic `ActivityLink`, verifies GraphQL readback |
| `L4` | Teardown Hygiene | Cleanly removes every temporary test record so the showcase world stays pristine |
| `R1` | Presenter Wire Read | Verifies Claire Dubois reads `>=16` orgs, `>=16` people, `>=25` relationships, and `>=2` `Opted Out` consents |
| `R2` | Multi-Persona JWT Wire | Mints real dev JWTs for `bianca.fonseca@morecheese.org` and `sofia.morales@morecheese.org` and verifies GraphQL wire queries |
| `AI1` | Live-LLM Chief of Staff | Executes `RunAIAgent` on Chief of Staff, verifies `Common Directory & Activity` auto-activation, grounded ICF facts, `TotalTokensUsed > 0`, and `0` database mutations |

---

## 5. Reproducing Locally

```bash
# 1. Seed the idempotent ICF More Cheese dataset
pnpm run seed:showcase

# 2. Run the full live integration + LLM test suite
pnpm run test:integration:live

# 3. Capture & visually inspect all 8 HiDPI marketing screenshots
pnpm run screenshots:refresh -- --url http://localhost:4205 --out docs/images/readme
```

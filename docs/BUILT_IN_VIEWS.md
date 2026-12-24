# BizApps Common — Built-In Data Explorer Views

**BizApps Common** ships five Layer 2 built-in `MJ: User Views` out of the box so directory operators, relationship managers, and analysts get immediate geographic mapping, Master-Detail party inspection, organizational hierarchy navigation, and unified activity feeds without building views from scratch.

These views live in `metadata/user-views/.builtin-views.json` with 1:1 `UI`-role view grants in `metadata/resource-permissions/.builtin-views-permissions.json`, owned by the platform `System` user (`not.set@nowhere.com`), marked `IsShared = true`, `IsDefault = false`, and `ApprovalStatus = "Approved"`.

> **3-Layer Architecture & Authoring Standard:** See [`guides/BUILT_IN_VIEWS_GUIDE.md`](https://github.com/MemberJunction/MJ/blob/next/guides/BUILT_IN_VIEWS_GUIDE.md) in `MemberJunction/MJ` for the platform-wide Layer 1 / Layer 2 / Layer 3 placement rules, schema validation contract, and security model.

---

## Domain Workflows Covered

1. **Geographic Party & Chapter Footprint (`Map`)**: Plot active people by primary address coordinates with seniority color-coding (`People — Global Geographic Map`) and shade countries by active headcount across organizations (`Organizations — Regional Footprint Map`).
2. **Inline Party Inspection (`Grid` Master-Detail)**: Expand any person row to inspect live `BaseFormPanel` Form Contributions (`Job Functions`, `Activities`, `Addresses`) alongside `Contact Methods`, or expand any organization row to drill recursively down `ParentID` subsidiaries/chapters and inspect `Staff & Roster`, `Addresses`, `Activities`, `Contact Methods`, and `Affiliated Relationships`.
3. **Organizational Taxonomy (`Hierarchy`)**: Switch the `Organizations — Hierarchy & Staff Console` directly to its pre-configured left-to-right `Hierarchy` tree view (`ParentID`, search enabled, depth 3).
4. **Cross-App Touchpoint Audit (`Timeline`)**: Follow meetings, calls, emails, and logged events chronologically in a day-segmented feed (`Activities — Unified Touchpoint Timeline`) with instant switch to Master-Detail Grid inspection of content, participants, links, and attachments.

---

## Built-In Views Catalog

| # | View Name | Entity | Modality | Features Enabled | Business Question Answered | Stable View ID |
|---|---|---|---|---|---|---|
| 1 | **People — Global Geographic Map** | `MJ_BizApps_Common: People` | `Map` | Active filter, clustered `PrimaryAddressLatitude` / `PrimaryAddressLongitude` pins, `SeniorityLevel` color-coding, unmapped indicator, curated drill-down `GridState` | Where are our active people distributed globally, and how does seniority cluster by region? | `EB6AA79B-7CC7-4BEF-998F-322E6D90E8C4` |
| 2 | **People — Directory & Party Inspector** | `MJ_BizApps_Common: People` | `Grid` | Active filter, sticky row count, status badges, Tabbed Master-Detail (`Person Summary`, Form Contributions `Job Functions` / `Activities` / `Addresses`, and `Contact Methods` Related View) | Who is in our active directory, and what are their job functions, addresses, contact methods, and recent touchpoints? | `7F006170-EBBF-4194-BC32-892C5CA9E5F9` |
| 3 | **Organizations — Regional Footprint Map** | `MJ_BizApps_Common: Organizations` | `Map` | Active filter, country choropleth (`PrimaryAddressCountry`) shaded by `ActivePersonCount`, `OrganizationType` color-coding, curated drill-down `GridState` with headcount totals | Which countries and regions hold the largest concentration of active organizations and affiliated people? | `D17A03EE-65D9-477D-8321-283D255F0B3B` |
| 4 | **Organizations — Hierarchy & Staff Console** | `MJ_BizApps_Common: Organizations` | `Grid` | Active filter, sticky org/sub-org/headcount totals, Tabbed Master-Detail (`Organization Summary`, recursive `self-hierarchy` on `ParentID`, Form Contributions `Staff & Roster` / `Addresses` / `Activities`, `Contact Methods`, `Affiliated Relationships`) + pre-configured `Hierarchy` tree config | How do parent organizations, chapters, and subsidiaries nest, and who belongs to each organization? | `DFC6F425-0FC5-46DC-8F45-C520DAAB00E4` |
| 5 | **Activities — Unified Touchpoint Timeline** | `MJ_BizApps_Common: Activities` | `Timeline` | Day-segmented vertical feed (`StartedAt` → `EndedAt`, color-coded by `ActivityType`), plus `Grid` Master-Detail with Form Contributions (`Content & Details`, `Participants`), `Activity Links`, and `Attachments` | What touchpoints, meetings, calls, and emails have occurred across our directory day by day? | `3BD007C5-B108-45CD-92EC-F23ABAD4E13C` |

### Stable Deep-Link Pattern

Every view carries a deterministic uppercase UUID so dashboards, runbooks, and notifications can deep-link directly into Data Explorer:

```text
/app/data-explorer/Data?entity=MJ_BizApps_Common%3A%20People&viewId=7F006170-EBBF-4194-BC32-892C5CA9E5F9
/app/data-explorer/Data?entity=MJ_BizApps_Common%3A%20People&viewId=EB6AA79B-7CC7-4BEF-998F-322E6D90E8C4
/app/data-explorer/Data?entity=MJ_BizApps_Common%3A%20Organizations&viewId=D17A03EE-65D9-477D-8321-283D255F0B3B
/app/data-explorer/Data?entity=MJ_BizApps_Common%3A%20Organizations&viewId=DFC6F425-0FC5-46DC-8F45-C520DAAB00E4
/app/data-explorer/Data?entity=MJ_BizApps_Common%3A%20Activities&viewId=3BD007C5-B108-45CD-92EC-F23ABAD4E13C
```

---

## Security & Administrator Governance

Sharing built-in views with the `UI` role (`PermissionLevel = View`) **never** bypasses MemberJunction's Entity Permissions, Row-Level Security (RLS), or Field-Level Security (FLS). For example, `Activities` visibility rules (`Internal` vs `Private`) and entity `CanRead` checks still apply to every row and every Master-Detail tab.

Administrators (`User.Type = 'Owner'`) have full control over built-in views directly inside MJ Explorer:

- **Turn Off Globally:** Open the view in **Data Explorer → Configure View → Properties** (or edit the `MJ: User Views` record) and set **`IsShared = false`**. It immediately disappears for all non-owner users while preserving the stable UUID across future releases.
- **Restrict to Specific Roles:** Open **Configure View → Sharing** (`MJ: Resource Permissions`), remove the `UI` role grant, and grant `View` only to designated operational roles.
- **Customize Safely (`Save As`):** Click **Save As** on any built-in view to create a team-owned copy tailored with your organization's columns, filters, or Master-Detail panels, then optionally set `IsShared = false` on the original built-in view so users see only your custom copy.

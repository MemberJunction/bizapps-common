# @mj-biz-apps/common-ng

Angular bootstrap and reusable UI component library for the **BizApps Common** MemberJunction Open App. Provides form components, data widgets, and composed detail views for People, Organizations, and their related data (addresses, contact methods, relationships).

## Installation

```bash
npm install @mj-biz-apps/common-ng
```

**Peer dependencies:** `@angular/core >=21`, `@angular/common >=21`

## Quick Start

Import and call the bootstrap function during application initialization to register all entity classes and form components with MemberJunction's class factory:

```typescript
import { LoadBizAppsCommonClient } from '@mj-biz-apps/common-ng';

// Call during app bootstrap (e.g., in APP_INITIALIZER or main.ts)
LoadBizAppsCommonClient();
```

For NgModule-based applications, import the form modules:

```typescript
import { GeneratedFormsModule, CustomFormsModule } from '@mj-biz-apps/common-ng';

@NgModule({
    imports: [GeneratedFormsModule, CustomFormsModule]
})
export class AppModule {}
```

---

## Explorer Directory

`LoadBizAppsCommonClient()` registers five `BaseResourceComponent` drivers (each wrapped in `<mj-page-layout>`, using `NavigationService`, `ChangeDetectionStrategy.OnPush`, and `queueMicrotask`-deferred `NotifyLoadStarted()`/`NotifyLoadComplete()`) alongside live `@RegisterClass(BaseFormComponent, ...)` forms for all 30 Common entities:

- `CommonDirectoryResource` — operational dashboard (counts, gap queues, recent people)
- `CommonPeopleResource` — searchable people list
- `CommonOrganizationsResource` — searchable organization list
- `CommonRelationshipGraphResource` — relationship graph view
- `CommonActivitiesResource` — hybrid Activity dashboard (`<2s` quick capture with `ArtifactID = null`, batched linked MJ Doc badges, and opt-in link/expand/unlink drawer)

See the root README and `docs/angular-components.md` for the information architecture.

## Architecture

The package follows a three-tier component architecture:

```
Form Components (NgModule-declared, @RegisterClass)
  └── Composed Detail Views (standalone)
        └── Atomic Widgets (standalone)
```

1. **Atomic Widgets** — Small, focused, reusable standalone components that handle one concern (e.g., a header bar, a section of form fields, or a CRUD list).
2. **Composed Detail Views** — Standalone components that assemble multiple atomic widgets into a complete layout for a specific entity (Person Command Center, Organization HQ View).
3. **Form Components** — NgModule-declared components registered with MJ's class factory via `@RegisterClass`. They wrap a composed detail view inside `mj-record-form-container` to get the standard MJ form chrome (save/delete toolbar, navigation, favorites, history).

---

## Components

### Atomic Widgets — Person

| Component | Selector | Description |
|---|---|---|
| `PersonHeaderComponent` | `<bizapps-person-header>` | Dark gradient header with avatar initials, name, job title, and organization navigation link. Edit mode stacks identity fields as labeled columns (wrap each `mj-form-field`); two-across only at `≥52rem` |
| `PersonSummaryCardsComponent` | `<bizapps-person-summary-cards>` | Four metric cards showing email, phone, address count, and relationship count (lazy-loaded) |
| `PersonIdentitySectionComponent` | `<bizapps-person-identity-section>` | Section card with identity fields: name, preferred name, prefix/suffix/gender, date of birth |
| `PersonProfessionalSectionComponent` | `<bizapps-person-professional-section>` | Section card with professional fields: title, job title, organization link, email, phone, bio |

> **Note on `Person.LinkedUserID`:** `LinkedUserID` is an active optional 1:1 foreign key on `MJ_BizApps_Common: People` pointing to `MJ: Users`. Saving a `Person` does not auto-provision an MJ User; `LinkedUserID` is populated explicitly when linking a known platform user to their `Person` record (used by user-scoped agents like Chief of Staff and downstream apps like Tasks and Issues).

### Atomic Widgets — Organization

| Component | Selector | Description |
|---|---|---|
| `OrgHeaderComponent` | `<bizapps-org-header>` | Top bar with logo initial, name, type badge, status, founded year, and website action. Same edit-mode field wrapping and stacked / two-across layout as the Person header |
| `OrgIdentitySectionComponent` | `<bizapps-org-identity-section>` | Panel card with all organization detail fields: name, legal name, type, status, contacts, parent, description |
| `OrgHierarchyTreeComponent` | `<bizapps-org-hierarchy-tree>` | Self-loading tree view showing parent, current, and child organizations with navigation |

### Atomic Widgets — CRUD Data

| Component | Selector | Description |
|---|---|---|
| `AddressEditorComponent` | `<bizapps-address-editor>` | Full CRUD for addresses via the AddressLink polymorphic pattern. Compact table layout with inline editing, primary badge, and type management |
| `ContactMethodListComponent` | `<bizapps-contact-method-list>` | Full CRUD for contact methods (email, phone, social, etc.) with icon-coded types, copy-to-clipboard, and primary designation |
| `RelationshipListComponent` | `<bizapps-relationship-list>` | Grouped relationship viewer organized by category (Employment, Personal, Business) with directional label logic and navigation events |

### Dashboard & Shared Primitives Widgets

| Component | Selector | Description |
|---|---|---|
| `DashboardFilterBarComponent` | `<bizapps-dashboard-filter-bar>` | Period dropdown (this/last/next quarter, this/last year, all time, custom range) and a multi-select company picker. Holds no data: the app supplies the companies, the selection, the period and the fiscal basis, and applies what the bar emits to its own reads. App-specific filters are projected between the tags |
| `StatTileComponent` | `<bizapps-stat-tile>` | Standalone `OnPush` KPI tile composing `@memberjunction/ui-primitives-core/angular` (`<mj-stat-tile>`, `mjStatTileFooter`) with strict em-dash (`—`) rendering for `null`/`undefined`, subscription-aware `Clickable` precedence, and optional trend/delta/unit/badge passthrough |
| `StatRowComponent` | `<bizapps-stat-row>` | Standalone `OnPush` responsive stat-tile grid composing `<mj-surface>`, `<mj-badge>`, and `<mj-icon>` for muted partial-data status reporting |
| `RelatedChipsComponent` | `<bizapps-related-chips>` | Standalone `OnPush` related-record chip row composing `<mj-surface>`, `<mj-badge>`, and `<mj-icon>` with `[mjRecordLink]` preview/navigation, batched `RunViews` resolution, and generation-safe cancellation |

## Pluggable Dashboard Widgets

`@mj-biz-apps/common-ng` publishes two standalone compiled Angular `BaseDashboardPart` widgets implementing `WidgetHostProps` (`CompiledWidgetComponentInstance`) and exposing `static readonly WidgetDiscoveryMetadata`:

| Component | Registration Key (`classRegistrationKey`) | Selector | Icon | Supported Surfaces | `kind` / `sourceApp` | Default Span |
|---|---|---|---|---|---|---|
| `CommonRecentActivityWidgetComponent` | `CommonRecentActivityWidget` | `<bizapps-common-recent-activity-widget>` | `fa-solid fa-clock-rotate-left` | `['home', 'dashboard', 'mobile', 'tray']` | `'compiled-angular'` / `'Common'` | `6 × 2` |
| `CommonPeopleDirectoryWidgetComponent` | `CommonPeopleDirectoryWidget` | `<bizapps-common-people-directory-widget>` | `fa-solid fa-address-book` | `['home', 'dashboard', 'desktop-widget']` | `'compiled-angular'` / `'Common'` | `6 × 2` |

### Discovery & Tree-Shake Retention

1. Call `LoadBizAppsCommonClient()` (which invokes `LoadCommonPluggableWidgets()`) during application startup so `@RegisterClass(BaseDashboardPart, ...)` registrations stay live in `MJGlobal.Instance.ClassFactory`.
2. Discover registered compiled widgets via `DiscoverCompiledWidgets(BaseDashboardPart)` or `DiscoverPluggableWidgets(provider, surface)` from `@memberjunction/ng-dashboard-viewer`, or resolve directly via `MJGlobal.Instance.ClassFactory.GetRegistration(BaseDashboardPart, 'CommonRecentActivityWidget' | 'CommonPeopleDirectoryWidget')`.
3. Both widgets render strictly `@memberjunction/ui-primitives-core/angular` primitives (`<mj-card>`, `<mj-stat-tile>`, `<mj-metric>`, `<mj-row>`, `<mj-icon>`, `<mj-badge>`) inside `<mj-surface Level="bare" [Frameless]="true" Padding="none">` using semantic `--mj-*` design tokens and `UserInfoEngine.Instance` preference persistence (zero `localStorage` or raw color literals).
4. **Data Access**: `CommonRecentActivityWidgetComponent` issues one batched `RunViews` call (`ResultType: 'simple'`, `CacheLocal: false`, `OrderBy: '__mj_UpdatedAt DESC'`, bounded `MaxRows`) across readable Common entities (`Activities`, `People`, `Organizations`, `Relationships`) and merges client-side by timestamp. `CommonPeopleDirectoryWidgetComponent` issues one bounded `RunView` call on `MJ_BizApps_Common: People` (`ResultType: 'simple'`, `CacheLocal: false`, explicit `Fields`, `OrderBy`, optional `ExtraFilter`).

### Atomic Widgets — Hybrid Activity & Linked MJ Docs

| Component | Selector | Description |
|---|---|---|
| `ActivityComposerComponent` | `<bizapps-activity-composer>` | Standalone `OnPush` `<2s` quick-capture composer for Note, Call, Meeting, and Email activities preserving `ArtifactID = null` by default (zero auto-created Artifacts) with a collapsed opt-in MJ Doc picker |
| `ActivityArtifactBadgeComponent` | `<bizapps-activity-artifact-badge>` | Standalone `OnPush` clickable MJ Doc badge composing `<mj-surface>`, `<mj-badge>`, and `<mj-icon>` hydrated via batched `LoadActivityArtifactsByIDs` (`RunViews`, `ResultType: 'simple'`, `CacheLocal: false`, zero-call short-circuit) with graceful unavailable fallback state and `OpenDoc`/`UnlinkDoc` outputs |
| `ActivityArtifactSectionComponent` | `<bizapps-activity-artifact-section>` | Standalone `OnPush` opt-in MJ Doc link, atomic expand (`TransactionGroup` / compensating rollback), and safe unlink (preserving `Description`/`Details`) section embedded in Activity forms and drawers |

### Composed Detail Views

| Component | Selector | Description |
|---|---|---|
| `PersonDetailComponent` | `<bizapps-person-detail>` | **Command Center** layout — dark header, summary cards, two-column body with all person sections and CRUD widgets |
| `OrgDetailComponent` | `<bizapps-org-detail>` | **HQ View** layout — dark icon sidebar, header bar, two-column body with identity, hierarchy tree, and CRUD widgets |

### Form Components

| Component | Selector | Registered Entity |
|---|---|---|
| `BizAppsPersonFormComponent` | `<bizapps-person-form>` | `MJ.BizApps.Common: People` |
| `BizAppsOrganizationFormComponent` | `<bizapps-organization-form>` | `MJ.BizApps.Common: Organizations` |

### Form Panels — Read-Only Primitive Composition

Read-only `BaseFormPanel` contributions wrap their root in `<mj-surface Level="bare" [Frameless]="true" Padding="none">`, compose `@memberjunction/ui-primitives-core/angular` (`<mj-card>`, `<mj-badge>`, `<mj-row>`, `<mj-stat-tile>`, `<mj-icon>`), preserve original `BaseFormPanel` slot/`sortKey`/`replacesSectionKey` registrations verbatim, and render fail-closed empty states when `Record` or `CurrentUser` is absent:

| Panel | Registration Key | Slot (`sortKey`) | Composed Primitives |
|---|---|---|---|
| `ActivityHeaderPanel` (`ActivityIdentityComponent`) | `form-panel:Activities:header` | `before-fields` (`100`) | `<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>` |
| `OrganizationHeaderPanel` (`OrganizationIdentityComponent`) | `form-panel:Organizations:header` | `before-fields` (`100`) | `<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>` |
| `PersonHeaderPanel` (`PersonIdentityComponent`) | `form-panel:People:header` | `before-fields` (`100`) | `<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>` |
| `ActivityContentPanel` | `form-panel:Activities:content` | `after-fields` (`150`) | `<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>`, `<mj-icon>` |
| `ActivityLinksPanel` | `form-panel:Activities:links` | `after-fields` (`80`) | `<mj-surface>`, `<mj-card>`, `<mj-badge>`, `<mj-row>`, `<mj-icon>` |

All 12 candidate panels evaluated in Wave S6.1 (5 migrated <= 8 cap; 7 interactive/excluded unmodified):

| Candidate File | Panel Class | Classification | Decision |
|---|---|---|---|
| `panels/activity-header.panel.ts` | `ActivityHeaderPanel` | Read-Only Header | **Migrated** |
| `panels/organization-header.panel.ts` | `OrganizationHeaderPanel` | Read-Only Header | **Migrated** |
| `panels/person-header.panel.ts` | `PersonHeaderPanel` | Read-Only Header | **Migrated** |
| `panels/activity-content.panel.ts` | `ActivityContentPanel` | Read-Only Summary/Reader | **Migrated** |
| `panels/activity-links.panel.ts` | `ActivityLinksPanel` | Read-Only Summary Cards | **Migrated** |
| `panels/activity-files.panel.ts` | `ActivityFilesPanel` | Excluded (`outOfScope`) | Unmodified |
| `panels/activity-hierarchy.panel.ts` | `ActivityHierarchyPanel` | Interactive Hierarchy Tree | Unmodified |
| `panels/activity-type-hierarchy.panel.ts` | `ActivityTypeHierarchyPanel` | Interactive Hierarchy Tree | Unmodified |
| `panels/company-sender-identities.panel.ts` | `CompanySenderIdentitiesPanel` | Interactive CRUD Wrapper | Unmodified |
| `panels/organization-addresses.panel.ts` | `OrganizationAddressesPanel` | Interactive CRUD Wrapper | Unmodified |
| `panels/organization-contact-methods.panel.ts` | `OrganizationContactMethodsPanel` | Interactive CRUD Wrapper | Unmodified |
| `panels/organization-hierarchy.panel.ts` | `OrganizationHierarchyPanel` | Interactive Hierarchy Tree | Unmodified |

Additional CRUD and hierarchy panels (`AddressEditorComponent`, `ContactMethodListComponent`, `CompanySenderIdentitiesComponent`, `OrganizationStaffPanel`, `PersonJobFunctionsComponent`, `RelationshipListComponent`, `OrgHierarchyTreeComponent`) also remain unmodified in this slice.

---

## Usage Examples

### Standalone Widgets

All atomic widgets and composed detail views are **standalone components** that can be imported directly into any Angular component or module:

```html
<!-- Person Command Center (all-in-one) -->
<bizapps-person-detail
    [Record]="personEntity"
    [EditMode]="isEditing"
    [FormContext]="formContext"
    (Navigate)="onNavigate($event)">
</bizapps-person-detail>

<!-- Organization HQ View (all-in-one) -->
<bizapps-org-detail
    [Record]="orgEntity"
    [EditMode]="isEditing"
    [FormContext]="formContext"
    (Navigate)="onNavigate($event)">
</bizapps-org-detail>
```

### Individual Widgets

Use atomic widgets independently when you only need part of the layout:

```html
<!-- Address editor for any entity that supports the AddressLink pattern -->
<bizapps-address-editor
    EntityName="MJ.BizApps.Common: People"
    [RecordID]="personId">
</bizapps-address-editor>

<!-- Contact methods for a person -->
<bizapps-contact-method-list
    [PersonID]="personId">
</bizapps-contact-method-list>

<!-- Contact methods for an organization -->
<bizapps-contact-method-list
    [OrganizationID]="orgId">
</bizapps-contact-method-list>

<!-- Relationships for a person -->
<bizapps-relationship-list
    [PersonID]="personId"
    (Navigate)="onNavigate($event)">
</bizapps-relationship-list>

<!-- Organization hierarchy tree (self-loading) -->
<bizapps-org-hierarchy-tree
    [OrganizationID]="orgId"
    (Navigate)="onNavigate($event)">
</bizapps-org-hierarchy-tree>

<!-- Person header only -->
<bizapps-person-header
    [Record]="personEntity"
    (Navigate)="onNavigate($event)">
</bizapps-person-header>
```

---

## Inputs & Outputs Reference

### Common Inputs (Section Widgets)

| Input | Type | Default | Description |
|---|---|---|---|
| `Record` | Entity object | `undefined` | The MJ entity record to display |
| `EditMode` | `boolean` | `false` | Whether fields are editable or read-only |
| `FormContext` | `FormContext` | `undefined` | Shared form state (validation, visibility settings) |

### Common Outputs

| Output | Type | Description |
|---|---|---|
| `Navigate` | `EventEmitter<FormNavigationEvent>` | Emitted when a navigation link is clicked (org link, relationship target, hierarchy node). The parent handles actual routing. |

### AddressEditor Inputs

| Input | Type | Description |
|---|---|---|
| `EntityName` | `string` | MJ entity name (e.g. `'MJ.BizApps.Common: People'`) |
| `RecordID` | `string` | ID of the parent record |

### ContactMethodList Inputs

| Input | Type | Description |
|---|---|---|
| `PersonID` | `string \| null` | Person record ID (set one) |
| `OrganizationID` | `string \| null` | Organization record ID (set one) |

### RelationshipList Inputs

| Input | Type | Description |
|---|---|---|
| `PersonID` | `string \| null` | Person record ID (set one) |
| `OrganizationID` | `string \| null` | Organization record ID (set one) |

### OrgHierarchyTree Inputs

| Input | Type | Description |
|---|---|---|
| `OrganizationID` | `string \| null` | Organization ID to build the tree around |

### DashboardFilterBar Inputs and Outputs

| Member | Type | Description |
|---|---|---|
| `CompanyOptions` | `FilterOption[]` | Companies the picker offers, shown sorted by name |
| `[(SelectedCompanyIDs)]` | `string[]` | Selected company IDs; empty is every company |
| `[(PeriodState)]` | `DashboardPeriodState` | Selected period and, for `custom`, its two dates |
| `FiscalBasis` | `FiscalYearStartResolution` | Fiscal year start in force, from `ResolveFiscalYearStart`; shown in the period tooltip |
| `CompanyLabel` | `string` | Picker name, default `Company` |
| `ShowCompanies` | `boolean` | Hide the picker for figures that are not per company |
| `Today` | `string \| null` | Day relative periods count from; null is the business day |

Resolve the window the bar shows with `PeriodWindowOf(state, fiscalBasis.Start)`, and bound a DATE column with `PeriodSqlFilter(column, window)` (inclusive, ISO dates, null when unbounded).

### OrgHeader Outputs

| Output | Type | Description |
|---|---|---|
| `Navigate` | `EventEmitter<FormNavigationEvent>` | Parent org navigation |
| `WebsiteClick` | `EventEmitter<string>` | Emitted with the website URL when the button is clicked |

---

## Data Access Patterns

All components use MemberJunction's `RunView` / `RunViews` for data access:

- **AddressEditor**: Two-table pattern via `Address` + `AddressLink` entities. Batch-loads addresses, types, and links.
- **ContactMethodList**: Single-table CRUD on `ContactMethod` entity, with `ContactType` lookup for icons.
- **RelationshipList**: Loads `Relationship` entities with directional label logic (ForwardLabel/ReverseLabel) and groups by `RelationshipType.Category`.
- **OrgHierarchyTree**: Self-loading tree that batch-queries parent, current, and child organizations in a single `RunViews` call.
- **PersonSummaryCards**: Lazy-loads address and relationship counts via `RunViews` with `ResultType: 'simple'`.

---

## Exports

The package re-exports everything needed for consumption:

```typescript
// Bootstrap
export { LoadBizAppsCommonClient } from '@mj-biz-apps/common-ng';
export { CLASS_REGISTRATIONS } from '@mj-biz-apps/common-ng';

// Modules
export { GeneratedFormsModule } from '@mj-biz-apps/common-ng';
export { CustomFormsModule } from '@mj-biz-apps/common-ng';

// All 13 standalone components
export { PersonHeaderComponent } from '@mj-biz-apps/common-ng';
export { PersonSummaryCardsComponent } from '@mj-biz-apps/common-ng';
export { PersonIdentitySectionComponent } from '@mj-biz-apps/common-ng';
export { PersonProfessionalSectionComponent } from '@mj-biz-apps/common-ng';
export { PersonAccountSectionComponent } from '@mj-biz-apps/common-ng';
export { PersonDetailComponent } from '@mj-biz-apps/common-ng';
export { OrgHeaderComponent } from '@mj-biz-apps/common-ng';
export { OrgIdentitySectionComponent } from '@mj-biz-apps/common-ng';
export { OrgHierarchyTreeComponent, OrgTreeNode } from '@mj-biz-apps/common-ng';
export { OrgDetailComponent } from '@mj-biz-apps/common-ng';
export { AddressEditorComponent } from '@mj-biz-apps/common-ng';
export { ContactMethodListComponent } from '@mj-biz-apps/common-ng';
export { RelationshipListComponent } from '@mj-biz-apps/common-ng';
```

---

## Build

```bash
cd packages/Angular
npm run build    # Runs ngc (Angular compiler)
```

The output is written to `dist/` and consumed via the `main` and `types` fields in `package.json`.

---

## Design Decisions

- **Standalone components** for all widgets ensures maximum reusability. Each component declares its own dependencies and can be imported anywhere without requiring a shared NgModule.
- **NgModule-declared form components** are required because MJ's `@RegisterClass(BaseFormComponent, ...)` pattern expects components to be declared in a module for the class factory to resolve them.
- **No routing** in any component. Navigation events are emitted as outputs; the containing application handles routing.
- **`@if`/`@for` block syntax** used throughout (Angular 21 modern template syntax).
- **`inject()` function** used for DI instead of constructor injection.
- **PascalCase** for all public members, **camelCase** for private/protected, per MJ conventions.

import { Component, Input, Output, EventEmitter, inject, ChangeDetectorRef, QueryList, ViewChildren } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { CompositeKey, Metadata, RunView, RelatedRecordCollection } from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import { BaseFormsModule, FormNavigationEvent, RecordNavigationEvent } from '@memberjunction/ng-base-forms';
import {
    mjBizAppsCommonRelationshipEntity,
    mjBizAppsCommonRelationshipTypeEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonJobFunctionEntity,
    mjBizAppsCommonSeniorityLevelEntity,
    BusinessTimeZoneEngine,
    CommonEngine
} from '@mj-biz-apps/common-entities';
import { FormatRelationshipDateRange, RelationshipDateInputValue } from './relationship-dates';
import { PartyFieldComponent } from '../party-field/party-field.component';

/**
 * View model for a single relationship row, enriched with display-friendly
 * fields that account for the directionality of the relationship.
 *
 * Because relationships are stored with From/To sides, this model resolves
 * which label and target to show based on whether the current entity is the
 * "From" or "To" party.
 */
interface RelationshipDisplayItem {
    /** The underlying Relationship entity record. */
    Relationship: mjBizAppsCommonRelationshipEntity;

    /**
     * The human-readable label describing the relationship direction
     * (e.g., `'Employed by'` or `'Employer of'`).
     */
    DirectionLabel: string;

    /** Display name of the "other" entity in the relationship (e.g., `'Acme Corp'`). */
    TargetName: string;

    /**
     * The MemberJunction entity name for the target, used for navigation
     * (e.g., `'MJ_BizApps_Common: People'` or `'MJ_BizApps_Common: Organizations'`).
     */
    TargetEntityName: string;

    /** The primary key ID of the target record, used for navigation. */
    TargetID: string;

    /**
     * A formatted date range string for display
     * (e.g., `'Jan 2020 - Present'` or `'Mar 2018 - Dec 2023'`).
     */
    DateDisplay: string;
}

/**
 * Groups relationship display items by category for the grouped-timeline
 * layout in the template.
 */
interface CategoryGroup {
    /**
     * The raw category key from the RelationshipType
     * (e.g., `'PersonToOrganization'`, `'PersonToPerson'`).
     */
    Category: string;

    /** Human-readable group heading (e.g., `'Employment'`, `'Personal'`). */
    Label: string;

    /** Font Awesome icon class for the group header. */
    Icon: string;

    /** CSS class applied to the icon background for color theming. */
    IconClass: string;

    /** The relationship display items belonging to this category. */
    Items: RelationshipDisplayItem[];
}

/**
 * Represents a single result from the target entity search typeahead,
 * used when adding a new relationship.
 */
interface SearchResult {
    /** The primary key ID of the matched Person or Organization. */
    ID: string;

    /** The display name of the matched record. */
    Name: string;

    /** Additional detail shown below the name (e.g., Title for people, Type for orgs). */
    Detail: string;
}

/**
 * Form model for the "Add Relationship" panel.
 *
 * Fields map to the relationship entity properties plus search/selection
 * state for the target entity typeahead.
 */
interface AddFormData {
    /** The selected RelationshipType record ID. */
    TypeID: string;

    /** The current text in the target search input (for typeahead). */
    TargetSearch: string;

    /** The selected target entity's record ID (set after selection). */
    TargetID: string;

    /** The display name of the selected target entity. */
    TargetName: string;

    /** Optional title or role description for the relationship (e.g., `'CEO'`). */
    Title: string;

    /** ISO date string (`YYYY-MM-DD`) for the relationship start date. */
    StartDate: string;

    /** ISO date string (`YYYY-MM-DD`) for the relationship end date. */
    EndDate: string;

    /** Optional job function record ID for this relationship. */
    JobFunctionID: string;

    /** Optional seniority level record ID for this relationship. */
    SeniorityLevelID: string;
}

/**
 * Form model for the "Edit Relationship" inline panel.
 *
 * The target entity cannot be changed during editing -- only metadata
 * fields (type, title, dates, status) are editable.
 */
interface EditFormData {
    /** The selected RelationshipType record ID. */
    TypeID: string;

    /** Optional title or role description for the relationship. */
    Title: string;

    /** ISO date string (`YYYY-MM-DD`) for the relationship start date. */
    StartDate: string;

    /** ISO date string (`YYYY-MM-DD`) for the relationship end date. */
    EndDate: string;

    /** The current status of the relationship. */
    Status: 'Active' | 'Inactive' | 'Ended';

    /** Optional job function record ID for this relationship. */
    JobFunctionID: string;

    /** Optional seniority level record ID for this relationship. */
    SeniorityLevelID: string;
}

/**
 * Display configuration for each relationship category, mapping category
 * keys to their human-readable labels, Font Awesome icons, and CSS classes.
 *
 * Used by the template to render group headers with consistent iconography
 * and color theming.
 */
const CATEGORY_CONFIG: Record<string, { label: string; icon: string; iconClass: string }> = {
    'PersonToOrganization': { label: 'Employment', icon: 'fa-solid fa-briefcase', iconClass: 'cat-employment' },
    'PersonToPerson': { label: 'Personal', icon: 'fa-solid fa-heart', iconClass: 'cat-personal' },
    'OrganizationToOrganization': { label: 'Business', icon: 'fa-solid fa-building', iconClass: 'cat-business' },
    'Unknown': { label: 'Other', icon: 'fa-solid fa-link', iconClass: 'cat-default' },
};

/**
 * Displays and manages relationships for a Person or Organization record,
 * grouped by category (Employment, Personal, Business) in a timeline layout.
 *
 * Relationships are bidirectional: each record has From and To sides with
 * optional Person and Organization foreign keys. The component automatically
 * resolves direction labels and target names based on which side the current
 * entity occupies.
 *
 * Supports adding new relationships with a typeahead target search, inline
 * editing of relationship metadata, ending active relationships, and deletion.
 *
 * @example
 * ```html
 * <!-- For a Person -->
 * <bizapps-relationship-list
 *     [PersonID]="person.ID"
 *     (Navigate)="onNavigate($event)">
 * </bizapps-relationship-list>
 *
 * <!-- For an Organization -->
 * <bizapps-relationship-list
 *     [OrganizationID]="org.ID"
 *     (Navigate)="onNavigate($event)">
 * </bizapps-relationship-list>
 * ```
 */
@Component({
    standalone: true,
    imports: [CommonModule, FormsModule, BaseFormsModule, PartyFieldComponent],
    selector: 'bizapps-relationship-list',
    templateUrl: './relationship-list.component.html',
    styleUrls: ['./relationship-list.component.css']
})
export class RelationshipListComponent {
    private cdr = inject(ChangeDetectorRef);
    @ViewChildren(PartyFieldComponent) private partyFields?: QueryList<PartyFieldComponent>;

    /** Active draft relationship object used for the Add form link fields. */
    public DraftRelationship: mjBizAppsCommonRelationshipEntity | null = null;

    /**
     * Emitted when the user clicks a relationship target name to navigate
     * to that Person or Organization record.
     *
     * The event payload is a {@link FormNavigationEvent} (specifically a
     * {@link RecordNavigationEvent}) containing the target entity name,
     * composite key, and whether to open in a new tab.
     *
     * @fires Navigate When the user clicks a target entity link, or asks a target picker to
     *   create a new Person or Organization (a `create-related` event the host form handles)
     *
     * @example
     * ```html
     * <bizapps-relationship-list
     *     [PersonID]="person.ID"
     *     (Navigate)="onNavigate($event)">
     * </bizapps-relationship-list>
     * ```
     */
    @Output() Navigate = new EventEmitter<FormNavigationEvent>();

    /**
     * Controls whether add, edit, delete, and end-relationship actions are available.
     * When `false`, the component renders in read-only display mode.
     * Navigation links to related entities remain available regardless of this setting.
     */
    @Input() EditMode = false;

    /** Emitted after any mutation (save, delete, end-relationship) so the parent can refresh derived data. */
    @Output() DataChanged = new EventEmitter<void>();

    private _collection?: RelatedRecordCollection<mjBizAppsCommonRelationshipEntity>;
    private _incomingRelationships: mjBizAppsCommonRelationshipEntity[] = [];
    private _personID: string | null = null;
    private _organizationID: string | null = null;

    /**
     * Optional strongly-typed RelatedRecordCollection from the parent Person or Organization entity.
     * When provided, outgoing relationships are managed directly in the collection and persist atomically
     * when the parent entity is saved.
     */
    @Input()
    set Collection(value: RelatedRecordCollection<mjBizAppsCommonRelationshipEntity> | undefined) {
        this._collection = value;
        if (value) {
            this.loadData();
        }
    }
    get Collection(): RelatedRecordCollection<mjBizAppsCommonRelationshipEntity> | undefined {
        return this._collection;
    }

    /**
     * The Person record ID whose relationships should be displayed.
     *
     * Mutually exclusive with {@link OrganizationID}. Setting this triggers
     * a data reload unless the value has not changed.
     *
     * @example `'A1B2C3D4-E5F6-7890-ABCD-EF1234567890'`
     */
    @Input()
    set PersonID(value: string | null) {
        const prev = this._personID;
        this._personID = value;
        if (value && value !== prev) {
            this.loadData();
        }
    }
    get PersonID(): string | null { return this._personID; }

    /**
     * The Organization record ID whose relationships should be displayed.
     *
     * Mutually exclusive with {@link PersonID}. Setting this triggers
     * a data reload unless the value has not changed.
     *
     * @example `'B2C3D4E5-F6A7-8901-BCDE-F12345678901'`
     */
    @Input()
    set OrganizationID(value: string | null) {
        const prev = this._organizationID;
        this._organizationID = value;
        if (value && value !== prev) {
            this.loadData();
        }
    }
    get OrganizationID(): string | null { return this._organizationID; }

    /**
     * Relationships grouped by category (Employment, Personal, Business),
     * each containing an array of display items. This is the primary data
     * structure consumed by the template for rendering the grouped timeline.
     */
    GroupedRelationships: CategoryGroup[] = [];

    /**
     * All active relationship types available for selection in type dropdowns.
     * Loaded from `MJ_BizApps_Common: Relationship Types`, filtered to `IsActive=1`.
     */
    RelationshipTypes: mjBizAppsCommonRelationshipTypeEntity[] = [];

    /**
     * All active job functions available for selection.
     */
    JobFunctions: mjBizAppsCommonJobFunctionEntity[] = [];

    /**
     * All active seniority levels available for selection.
     */
    SeniorityLevels: mjBizAppsCommonSeniorityLevelEntity[] = [];

    /**
     * Progressive disclosure toggle for advanced role fields in Add Form.
     */
    ShowAddAdvanced = false;

    /**
     * Progressive disclosure toggle for advanced role fields in Edit Form.
     */
    ShowEditAdvanced = false;

    /**
     * Indicates whether the component is performing the initial data load.
     * The template shows a loading spinner while this is `true`.
     */
    Loading = false;

    /**
     * Indicates whether a save, delete, or end-relationship operation is in progress.
     * Used to disable action buttons and show spinner feedback while `true`.
     */
    Saving = false;

    /**
     * Controls visibility of the "Add Relationship" form panel. When `true`,
     * the add form is displayed below the existing relationship groups.
     */
    ShowAddForm = false;

    /**
     * The ID of the relationship currently being edited inline, or `null`
     * when not in edit mode.
     */
    EditingId: string | null = null;

    /**
     * The form model bound to the "Add Relationship" panel via two-way
     * binding. Reset to defaults each time the add form is opened.
     */
    AddForm: AddFormData = this.createEmptyAddForm();

    /**
     * The form model bound to the inline edit panel via two-way binding.
     * Populated from the existing relationship record when editing begins.
     */
    EditForm: EditFormData = this.createEmptyEditForm();

    /** Lookup map from RelationshipType ID to entity for quick access. */
    private relationshipTypeMap = new Map<string, mjBizAppsCommonRelationshipTypeEntity>();

    /** Creates a blank {@link AddFormData} with empty defaults. */
    private createEmptyAddForm(): AddFormData {
        return { TypeID: '', TargetSearch: '', TargetID: '', TargetName: '', Title: '', StartDate: '', EndDate: '', JobFunctionID: '', SeniorityLevelID: '' };
    }

    /** Creates a blank {@link EditFormData} with default status of Active. */
    private createEmptyEditForm(): EditFormData {
        return { TypeID: '', Title: '', StartDate: '', EndDate: '', Status: 'Active', JobFunctionID: '', SeniorityLevelID: '' };
    }

    /**
     * Loads relationships and relationship types from the server,
     * then groups them by category. Resets editing state before loading.
     */
    private async loadData(): Promise<void> {
        this.Loading = true;
        this.EditingId = null;
        this.ShowAddForm = false;
        this.cdr.detectChanges();

        try {
            const rv = RunView.FromMetadataProvider(Metadata.Provider);

            // Populate cached taxonomy catalogs from CommonEngine (single shared BaseEngine load)
            await CommonEngine.Instance.Config(false, Metadata.Provider.CurrentUser, Metadata.Provider);
            this.RelationshipTypes = CommonEngine.Instance.ActiveRelationshipTypes;
            this.relationshipTypeMap.clear();
            for (const rt of this.RelationshipTypes) {
                this.relationshipTypeMap.set(NormalizeUUID(rt.ID), rt);
            }
            this.JobFunctions = CommonEngine.Instance.ActiveJobFunctions;
            this.SeniorityLevels = CommonEngine.Instance.ActiveSeniorityLevels;

            let relationships: mjBizAppsCommonRelationshipEntity[] = [];

            if (this._collection) {
                if (!this._collection.IsLoaded) {
                    await this._collection.Load();
                }

                // Load incoming relationships to show complete 360-degree timeline
                let incomingFilter = '';
                if (this._personID) {
                    incomingFilter = `ToPersonID='${this._personID}'`;
                } else if (this._organizationID) {
                    incomingFilter = `ToOrganizationID='${this._organizationID}'`;
                }

                if (incomingFilter) {
                    const incResult = await rv.RunView<mjBizAppsCommonRelationshipEntity>({
                        EntityName: 'MJ_BizApps_Common: Relationships',
                        ExtraFilter: incomingFilter,
                        OrderBy: 'Status ASC, StartDate DESC',
                        ResultType: 'entity_object'
                    });
                    this._incomingRelationships = incResult.Success ? (incResult.Results as mjBizAppsCommonRelationshipEntity[]) : [];
                } else {
                    this._incomingRelationships = [];
                }

                relationships = [...this._collection.Items, ...this._incomingRelationships];
            } else {
                // Standalone mode: query both from and to
                let filter = '';
                if (this._personID) {
                    filter = `FromPersonID='${this._personID}' OR ToPersonID='${this._personID}'`;
                } else if (this._organizationID) {
                    filter = `FromOrganizationID='${this._organizationID}' OR ToOrganizationID='${this._organizationID}'`;
                } else {
                    return;
                }

                const relsResult = await rv.RunView<mjBizAppsCommonRelationshipEntity>({
                    EntityName: 'MJ_BizApps_Common: Relationships',
                    ExtraFilter: filter,
                    OrderBy: 'Status ASC, StartDate DESC',
                    ResultType: 'entity_object'
                });
                relationships = relsResult.Success ? (relsResult.Results as mjBizAppsCommonRelationshipEntity[]) : [];
            }

            this.GroupedRelationships = this.buildGroups(relationships);
        } catch (err) {
            console.error('RelationshipList: Error loading data', err);
        } finally {
            this.Loading = false;
            this.cdr.detectChanges();
        }
    }

    /** Organizes relationships into category groups with display-friendly items. */
    private buildGroups(relationships: mjBizAppsCommonRelationshipEntity[]): CategoryGroup[] {
        const groupMap = new Map<string, CategoryGroup>();

        for (const rel of relationships) {
            const relType = this.relationshipTypeMap.get(NormalizeUUID(rel.RelationshipTypeID));
            const category = relType?.Category ?? 'Unknown';
            if (!groupMap.has(category)) {
                const config = CATEGORY_CONFIG[category] || { label: category, icon: 'fa-solid fa-link', iconClass: 'cat-default' };
                groupMap.set(category, {
                    Category: category,
                    Label: config.label,
                    Icon: config.icon,
                    IconClass: config.iconClass,
                    Items: []
                });
            }

            const displayItem = this.buildDisplayItem(rel, relType);
            groupMap.get(category)!.Items.push(displayItem);
        }

        const order = ['PersonToOrganization', 'OrganizationToOrganization', 'PersonToPerson', 'Unknown'];
        const known = order.filter((cat) => groupMap.has(cat)).map((cat) => groupMap.get(cat)!);
        const extras = [...groupMap.values()].filter((group) => !order.includes(group.Category));
        return [...known, ...extras];
    }

    /** Constructs a display item from a relationship and its type, resolving direction. */
    private buildDisplayItem(
        rel: mjBizAppsCommonRelationshipEntity,
        relType: mjBizAppsCommonRelationshipTypeEntity | undefined
    ): RelationshipDisplayItem {
        // Determine direction: is the current entity on the "From" or "To" side?
        const isFromSide = this.isCurrentEntityOnFromSide(rel);

        let directionLabel: string;
        let targetName: string;
        let targetEntityName: string;
        let targetID: string;

        if (!relType) {
            directionLabel = 'Related to';
            targetName = this.getOtherSideName(rel, isFromSide);
            const target = this.getOtherSideTarget(rel, isFromSide);
            targetEntityName = target.entityName;
            targetID = target.id;
        } else if (!relType.IsDirectional) {
            directionLabel = relType.ForwardLabel || relType.Name;
            targetName = this.getOtherSideName(rel, isFromSide);
            const target = this.getOtherSideTarget(rel, isFromSide);
            targetEntityName = target.entityName;
            targetID = target.id;
        } else if (isFromSide) {
            // Current entity is "From" -> use ForwardLabel, show "To" target
            directionLabel = relType.ForwardLabel || relType.Name;
            targetName = this.getToSideName(rel);
            const target = this.getToSideTarget(rel);
            targetEntityName = target.entityName;
            targetID = target.id;
        } else {
            // Current entity is "To" -> use ReverseLabel, show "From" target
            directionLabel = relType.ReverseLabel || relType.Name;
            targetName = this.getFromSideName(rel);
            const target = this.getFromSideTarget(rel);
            targetEntityName = target.entityName;
            targetID = target.id;
        }

        return {
            Relationship: rel,
            DirectionLabel: directionLabel + ' ',
            TargetName: targetName,
            TargetEntityName: targetEntityName,
            TargetID: targetID,
            DateDisplay: FormatRelationshipDateRange(rel.StartDate, rel.EndDate, rel.Status)
        };
    }

    /** Checks whether the current entity (Person or Org) is on the "From" side. */
    private isCurrentEntityOnFromSide(rel: mjBizAppsCommonRelationshipEntity): boolean {
        if (this._personID) {
            return UUIDsEqual(rel.FromPersonID, this._personID);
        }
        if (this._organizationID) {
            return UUIDsEqual(rel.FromOrganizationID, this._organizationID);
        }
        return true;
    }

    /**
     * Returns the display name of the "To" side entity: the name that goes with whichever key is set, as
     * {@link getToSideTarget} decides. A stale name for the other kind must not win (#387).
     */
    private getToSideName(rel: mjBizAppsCommonRelationshipEntity): string {
        if (rel.ToPersonID) return rel.ToPerson || 'Unknown';
        if (rel.ToOrganizationID) return rel.ToOrganization || 'Unknown';
        return 'Unknown';
    }

    /** Returns the display name of the "From" side entity, keyed off whichever key is set (#387). */
    private getFromSideName(rel: mjBizAppsCommonRelationshipEntity): string {
        if (rel.FromPersonID) return rel.FromPerson || 'Unknown';
        if (rel.FromOrganizationID) return rel.FromOrganization || 'Unknown';
        return 'Unknown';
    }

    /** Returns the display name of whichever side is NOT the current entity. */
    private getOtherSideName(rel: mjBizAppsCommonRelationshipEntity, isFromSide: boolean): string {
        return isFromSide ? this.getToSideName(rel) : this.getFromSideName(rel);
    }

    /** Returns the entity name and ID for the "To" side. */
    private getToSideTarget(rel: mjBizAppsCommonRelationshipEntity): { entityName: string; id: string } {
        if (rel.ToPersonID) return { entityName: 'MJ_BizApps_Common: People', id: rel.ToPersonID };
        if (rel.ToOrganizationID) return { entityName: 'MJ_BizApps_Common: Organizations', id: rel.ToOrganizationID };
        return { entityName: '', id: '' };
    }

    /** Returns the entity name and ID for the "From" side. */
    private getFromSideTarget(rel: mjBizAppsCommonRelationshipEntity): { entityName: string; id: string } {
        if (rel.FromPersonID) return { entityName: 'MJ_BizApps_Common: People', id: rel.FromPersonID };
        if (rel.FromOrganizationID) return { entityName: 'MJ_BizApps_Common: Organizations', id: rel.FromOrganizationID };
        return { entityName: '', id: '' };
    }

    /** Returns the entity name and ID for whichever side is NOT the current entity. */
    private getOtherSideTarget(rel: mjBizAppsCommonRelationshipEntity, isFromSide: boolean): { entityName: string; id: string } {
        return isFromSide ? this.getToSideTarget(rel) : this.getFromSideTarget(rel);
    }

    /**
     * Emits a {@link Navigate} event to navigate to the target entity record
     * of a relationship row.
     *
     * Supports Ctrl+Click / Cmd+Click to open in a new tab.
     *
     * @param item - The relationship display item whose target should be navigated to
     * @param event - The mouse event, used to detect modifier keys for new-tab behavior
     *
     * @fires Navigate With a {@link RecordNavigationEvent} payload
     */
    onNavigateToTarget(item: RelationshipDisplayItem, event: MouseEvent): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!item.TargetEntityName || !item.TargetID) return;
        event.stopPropagation();

        const navEvent: RecordNavigationEvent = {
            Kind: 'record',
            EntityName: item.TargetEntityName,
            PrimaryKey: CompositeKey.FromKeyValuePair('ID', item.TargetID),
            OpenInNewTab: event.ctrlKey || event.metaKey
        };
        this.Navigate.emit(navEvent);
    }

    // --- Add Form ---

    /**
     * Opens the "Add Relationship" form panel.
     *
     * Resets the add form to defaults, creates a new draft relationship entity,
     * and closes any active inline edit.
     */
    async onShowAdd(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.AddForm = this.createEmptyAddForm();
        this.ShowAddForm = true;
        this.EditingId = null;

        try {
            if (this._collection) {
                this.DraftRelationship = await this._collection.Create();
                if (this._personID) {
                    this.DraftRelationship.FromPersonID = this._personID;
                } else if (this._organizationID) {
                    this.DraftRelationship.FromOrganizationID = this._organizationID;
                }
            } else {
                const md = new Metadata();
                this.DraftRelationship = await md.GetEntityObject<mjBizAppsCommonRelationshipEntity>('MJ_BizApps_Common: Relationships');
                this.DraftRelationship.NewRecord();
                if (this._personID) {
                    this.DraftRelationship.FromPersonID = this._personID;
                } else if (this._organizationID) {
                    this.DraftRelationship.FromOrganizationID = this._organizationID;
                }
            }
        } catch (err) {
            console.error('RelationshipList: Error initializing draft relationship', err);
        }

        this.cdr.detectChanges();
    }

    /**
     * Closes the "Add Relationship" form panel without saving.
     */
    onCancelAdd(): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (this._collection && this.DraftRelationship) {
            this._collection.Remove(this.DraftRelationship);
        }
        this.ShowAddForm = false;
        this.DraftRelationship = null;
        this.cdr.detectChanges();
    }

    /**
     * Handles a change to the relationship type in the add form.
     * Clears any selected target, key and name, so the link field resets for the new category.
     */
    onAddTypeChange(): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (this.DraftRelationship) {
            this.DraftRelationship.ToPersonID = null;
            this.DraftRelationship.ToOrganizationID = null;
            // The picker wrote these virtual name fields with the key; a stale person name would otherwise
            // label an organization target in collection mode (#387).
            this.DraftRelationship.Set('ToPerson', null);
            this.DraftRelationship.Set('ToOrganization', null);
        }
        // A picker that survives the type change (person to person) keeps its last search otherwise.
        this.partyFields?.forEach(field => field.ClearSearch());
        this.cdr.detectChanges();
    }

    /**
     * Returns the category key of the currently selected relationship type
     * in the add form (e.g., `'PersonToOrganization'`).
     */
    getAddCategory(): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!this.AddForm.TypeID) return '—';
        const normalized = NormalizeUUID(this.AddForm.TypeID);
        const rt = this.relationshipTypeMap.get(normalized) ||
                   this.RelationshipTypes.find(t => UUIDsEqual(t.ID, this.AddForm.TypeID));
        return rt?.Category || '—';
    }

    /**
     * Returns true if the target entity for the selected relationship category is a Person.
     */
    get IsPersonTarget(): boolean {
        const category = this.getAddCategory();
        return category === 'PersonToPerson' || category === 'OrganizationToPerson';
    }

    /**
     * Returns true if the target entity for the selected relationship category is an Organization.
     */
    get IsOrgTarget(): boolean {
        const category = this.getAddCategory();
        return category === 'PersonToOrganization' || category === 'OrganizationToOrganization';
    }

    /**
     * Converts raw category keys into friendly display labels.
     */
    getCategoryFriendlyName(category: string): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        switch (category) {
            case 'PersonToPerson': return 'Person to Person';
            case 'PersonToOrganization': return 'Person to Organization';
            case 'OrganizationToOrganization': return 'Organization to Organization';
            case 'OrganizationToPerson': return 'Organization to Person';
            default: return category || '—';
        }
    }

    /**
     * Checks if the add form has a valid target selected.
     */
    get HasValidAddTarget(): boolean {
        if (!this.DraftRelationship) return false;
        if (this.IsPersonTarget) return !!this.DraftRelationship.ToPersonID;
        if (this.IsOrgTarget) return !!this.DraftRelationship.ToOrganizationID;
        return false;
    }

    /**
     * Persists the new relationship from the add form.
     */
    async onSaveAdd(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!this.DraftRelationship || !this.AddForm.TypeID || !this.HasValidAddTarget) return;

        this.Saving = true;
        this.cdr.detectChanges();

        try {
            this.DraftRelationship.RelationshipTypeID = this.AddForm.TypeID;
            this.DraftRelationship.Title = this.AddForm.Title || null;
            this.DraftRelationship.Status = 'Active';
            this.DraftRelationship.JobFunctionID = this.AddForm.JobFunctionID || null;
            this.DraftRelationship.SeniorityLevelID = this.AddForm.SeniorityLevelID || null;

            if (this.AddForm.StartDate) {
                this.DraftRelationship.StartDate = new Date(this.AddForm.StartDate);
            }
            if (this.AddForm.EndDate) {
                this.DraftRelationship.EndDate = new Date(this.AddForm.EndDate);
            }

            if (this._collection) {
                this.ShowAddForm = false;
                this.DraftRelationship = null;
                this.GroupedRelationships = this.buildGroups([...this._collection.Items, ...this._incomingRelationships]);
                this.DataChanged.emit();
                return;
            }

            const saved = await this.DraftRelationship.Save();
            if (saved) {
                this.ShowAddForm = false;
                this.DraftRelationship = null;
                await this.loadData();
                this.DataChanged.emit();
            }
        } catch (err) {
            console.error('RelationshipList: Error adding relationship', err);
        } finally {
            this.Saving = false;
            this.cdr.detectChanges();
        }
    }

    // --- Edit ---

    /**
     * Opens the inline edit form for an existing relationship, populating
     * the form fields from the current entity data.
     *
     * Closes the add form if it is currently open.
     *
     * @param rel - The relationship entity to edit
     */
    onEdit(rel: mjBizAppsCommonRelationshipEntity): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.EditForm = {
            TypeID: rel.RelationshipTypeID,
            Title: rel.Title || '',
            StartDate: RelationshipDateInputValue(rel.StartDate),
            EndDate: RelationshipDateInputValue(rel.EndDate),
            Status: rel.Status as 'Active' | 'Inactive' | 'Ended',
            JobFunctionID: rel.JobFunctionID || '',
            SeniorityLevelID: rel.SeniorityLevelID || '',
        };
        this.ShowEditAdvanced = !!(rel.JobFunctionID || rel.SeniorityLevelID);
        this.EditingId = rel.ID;
        this.ShowAddForm = false;
        this.cdr.detectChanges();
    }

    /**
     * Cancels the current edit operation and returns to display mode.
     */
    onCancelEdit(): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.EditingId = null;
        this.cdr.detectChanges();
    }

    /**
     * Handles a change to the relationship type in the edit form.
     *
     * Triggers change detection so the category display updates.
     */
    onEditTypeChange(): void {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.cdr.detectChanges();
    }

    /**
     * Returns the category key of the currently selected relationship type
     * in the edit form (e.g., `'PersonToOrganization'`).
     */
    getEditCategory(): string {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!this.EditForm.TypeID) return '—';
        const normalized = NormalizeUUID(this.EditForm.TypeID);
        const rt = this.relationshipTypeMap.get(normalized) ||
                   this.RelationshipTypes.find(t => UUIDsEqual(t.ID, this.EditForm.TypeID));
        return rt?.Category || '—';
    }

    /**
     * Persists the edited relationship from the inline edit form.
     *
     * Locates the relationship entity within the grouped data, applies
     * the form values, saves, and reloads the list.
     */
    async onSaveEdit(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        if (!this.EditingId) return;

        this.Saving = true;
        this.cdr.detectChanges();

        try {
            // Find the relationship entity in our loaded data
            let rel: mjBizAppsCommonRelationshipEntity | undefined;
            for (const group of this.GroupedRelationships) {
                const found = group.Items.find(i => UUIDsEqual(i.Relationship.ID, this.EditingId));
                if (found) {
                    rel = found.Relationship;
                    break;
                }
            }
            if (!rel) return;

            rel.RelationshipTypeID = this.EditForm.TypeID;
            rel.Title = this.EditForm.Title || null;
            rel.Status = this.EditForm.Status;
            rel.StartDate = this.EditForm.StartDate ? new Date(this.EditForm.StartDate) : null;
            rel.EndDate = this.EditForm.EndDate ? new Date(this.EditForm.EndDate) : null;
            rel.JobFunctionID = this.EditForm.JobFunctionID || null;
            rel.SeniorityLevelID = this.EditForm.SeniorityLevelID || null;

            if (this._collection && this._collection.Items.some(i => UUIDsEqual(i.ID, rel!.ID))) {
                this.EditingId = null;
                this.GroupedRelationships = this.buildGroups([...this._collection.Items, ...this._incomingRelationships]);
                this.DataChanged.emit();
                return;
            }

            await rel.Save();
            await this.loadData();
            this.DataChanged.emit();
        } catch (err) {
            console.error('RelationshipList: Error saving edit', err);
        } finally {
            this.Saving = false;
            this.cdr.detectChanges();
        }
    }

    /**
     * Ends an active relationship by setting its status to `'Ended'` and
     * its end date to today in the business time zone. After saving, the relationship list is reloaded.
     *
     * @param rel - The active relationship entity to end
     */
    async onEndRelationship(rel: mjBizAppsCommonRelationshipEntity): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.Saving = true;
        this.cdr.detectChanges();

        try {
            rel.Status = 'Ended';
            rel.EndDate = BusinessTimeZoneEngine.Instance.TodayAsDate();

            if (this._collection && this._collection.Items.some(i => UUIDsEqual(i.ID, rel.ID))) {
                this.GroupedRelationships = this.buildGroups([...this._collection.Items, ...this._incomingRelationships]);
                this.DataChanged.emit();
                return;
            }

            await rel.Save();
            await this.loadData();
            this.DataChanged.emit();
        } catch (err) {
            console.error('RelationshipList: Error ending relationship', err);
        } finally {
            this.Saving = false;
            this.cdr.detectChanges();
        }
    }

    /**
     * Permanently deletes the given relationship record.
     *
     * After deletion, the relationship list is reloaded.
     *
     * @param rel - The relationship entity to delete
     */
    async onDelete(rel: mjBizAppsCommonRelationshipEntity): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        this.Saving = true;
        this.cdr.detectChanges();

        try {
            if (this._collection && this._collection.Items.some(i => UUIDsEqual(i.ID, rel.ID))) {
                this._collection.Remove(rel);
                this.GroupedRelationships = this.buildGroups([...this._collection.Items, ...this._incomingRelationships]);
                this.DataChanged.emit();
                return;
            }

            await rel.Delete();
            await this.loadData();
            this.DataChanged.emit();
        } catch (err) {
            console.error('RelationshipList: Error deleting relationship', err);
        } finally {
            this.Saving = false;
            this.cdr.detectChanges();
        }
    }
}

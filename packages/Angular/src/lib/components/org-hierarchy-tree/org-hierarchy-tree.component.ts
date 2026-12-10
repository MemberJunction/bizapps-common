import { Component, Input, Output, EventEmitter, inject, ChangeDetectorRef, OnInit } from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, LogError, Metadata, RunView } from '@memberjunction/core';
import { BaseFormsModule, FormNavigationEvent, RecordNavigationEvent } from '@memberjunction/ng-base-forms';
import { UserInfoEngine } from '@memberjunction/core-entities';
import { HierarchyTreeComponent, HierarchyTreeConfig } from '@memberjunction/ng-hierarchy-tree';
import { SharedGenericModule } from '@memberjunction/ng-shared-generic';
import { CommonEngine, type CommonOrganizationSummary } from '@mj-biz-apps/common-entities';
import { EscapeFilterValue } from '../../data/directory-stats';

/**
 * Represents a single node in the organization hierarchy tree outline.
 */
export interface OrgTreeNode {
    /** The unique identifier of the organization record. */
    ID: string;
    /** The display name of the organization. */
    Name: string;
    /** The organization type label (e.g. "Corporation", "Non-Profit"). */
    OrganizationType: string;
    /** Whether this node represents the currently-viewed organization. */
    IsCurrent: boolean;
    /** Child organization nodes. */
    Children: OrgTreeNode[];
}

/** Most direct subsidiaries one view shows; past it the view says so. */
export const ORG_HIERARCHY_CHILD_CAP = 200;

export type OrgHierarchyRow = Pick<CommonOrganizationSummary, 'ID' | 'Name' | 'OrganizationType' | 'ParentID'>;

/**
 * The org chart's rows: the parent (as the root), the organization and up to `cap` subsidiaries.
 * The parent's own parent is not loaded, so its ParentID is cleared; otherwise the chart would
 * look for a node it does not have. `Capped` is true when more subsidiaries exist than `cap`.
 */
export function BuildOrgChartRows(
    current: OrgHierarchyRow,
    children: readonly OrgHierarchyRow[],
    parent: OrgHierarchyRow | null,
    cap: number,
): { Rows: OrgHierarchyRow[]; Children: OrgHierarchyRow[]; Capped: boolean } {
    const shown = children.slice(0, cap);
    return {
        Rows: [
            ...(parent ? [{ ...parent, ParentID: null }] : []),
            { ...current, ParentID: parent ? current.ParentID : null },
            ...shown,
        ],
        Children: shown,
        Capped: children.length > cap,
    };
}

/**
 * Tree-view component that renders the parent/current/child org hierarchy.
 *
 * Supports both an interactive **Visual Org Chart Canvas** powered by `@memberjunction/ng-hierarchy-tree`
 * and a compact **Outline List** with segmented switcher and UserInfoEngine preference persistence.
 *
 * Both views draw the same rows: the parent, the organization and its direct subsidiaries, loaded
 * once here and handed to the chart through `Data`. Left to load on its own, the chart ran
 * `SELECT TOP 1000 * FROM vwOrganizations ORDER BY Name` and drew unrelated organizations (#542).
 * An organization with no parent and no subsidiaries shows the empty state, not a one-node chart.
 */
@Component({
    standalone: true,
    imports: [CommonModule, BaseFormsModule, HierarchyTreeComponent, SharedGenericModule],
    selector: 'bizapps-org-hierarchy-tree',
    templateUrl: './org-hierarchy-tree.component.html',
    styleUrls: ['./org-hierarchy-tree.component.css']
})
export class OrgHierarchyTreeComponent implements OnInit {
    private cdr = inject(ChangeDetectorRef);

    private _organizationID = '';

    /** Active view mode ('chart' for visual canvas, 'outline' for compact list) */
    public ViewMode: 'chart' | 'outline' = 'chart';

    @Input()
    set OrganizationID(value: string) {
        const prev = this._organizationID;
        this._organizationID = value;
        if (value && value !== prev) {
            this.loadHierarchy();
        }
    }
    get OrganizationID(): string { return this._organizationID; }

    @Output() Navigate = new EventEmitter<FormNavigationEvent>();

    public ParentNode: OrgTreeNode | null = null;
    public CurrentNode: OrgTreeNode | null = null;
    public ChildNodes: OrgTreeNode[] = [];
    public Loading = false;
    public TreeRoot: OrgTreeNode | null = null;
    /** Set when the hierarchy could not be read; the view shows it instead of "no subsidiaries". */
    public LoadError: string | null = null;
    /** True when the organization has more direct subsidiaries than `ChildCap`. */
    public ChildrenCapped = false;
    public readonly ChildCap = ORG_HIERARCHY_CHILD_CAP;
    /** The chart's rows (parent, current, subsidiaries), or null until they load. */
    public ChartData: Record<string, unknown>[] | null = null;
    private _treeConfig: HierarchyTreeConfig | null = null;
    private loadSequence = 0;

    public ngOnInit(): void {
        this.loadViewPreference();
    }

    private loadViewPreference(): void {
        const pref = UserInfoEngine.Instance.GetSetting('mj.orgHierarchy.viewMode');
        if (pref === 'outline' || pref === 'chart') {
            this.ViewMode = pref;
        }
    }

    public SetViewMode(mode: 'chart' | 'outline'): void {
        this.ViewMode = mode;
        UserInfoEngine.Instance.SetSettingDebounced('mj.orgHierarchy.viewMode', mode);
        this.cdr.detectChanges();
    }

    /** True when there is a hierarchy to draw: a parent or at least one subsidiary. */
    public get HasHierarchy(): boolean {
        return this.ParentNode !== null || this.ChildNodes.length > 0;
    }

    /** Layout only: the rows come in through `ChartData`, so the chart runs no query of its own. */
    public get treeConfig(): HierarchyTreeConfig {
        if (!this._treeConfig) {
            this._treeConfig = {
                EntityName: 'MJ_BizApps_Common: Organizations',
                ParentField: 'ParentID',
                NameField: 'Name',
                SubtitleField: 'OrganizationType',
                DefaultIcon: 'fa-solid fa-building',
                DefaultColor: 'var(--mj-brand-primary)',
                ActiveRecordID: this._organizationID || undefined,
                Height: '440px',
                ShowSearch: true,
                ShowToolbar: true
            };
        }
        return this._treeConfig;
    }

    public Retry(): void {
        void this.loadHierarchy();
    }

    private async loadHierarchy(): Promise<void> {
        const sequence = ++this.loadSequence;
        this.Loading = true;
        this.LoadError = null;
        this.ParentNode = null;
        this.CurrentNode = null;
        this.ChildNodes = [];
        this.ChildrenCapped = false;
        this.ChartData = null;
        this.TreeRoot = null;
        this._treeConfig = null;
        this.cdr.detectChanges();

        try {
            const { current, children, parent } = await this.readHierarchy(this._organizationID);
            if (sequence !== this.loadSequence) return;
            this.CurrentNode = this.buildTreeNode(current, true);
            this.TreeRoot = this.CurrentNode;
            const chart = BuildOrgChartRows(current, children, parent, ORG_HIERARCHY_CHILD_CAP);
            this.ChildrenCapped = chart.Capped;
            this.ChildNodes = chart.Children.map(org => this.buildTreeNode(org, false));
            this.ParentNode = parent ? this.buildTreeNode(parent, false) : null;
            this.ChartData = chart.Rows.map(row => ({ ...row }));
        } catch (err) {
            if (sequence !== this.loadSequence) return;
            this.LoadError = err instanceof Error ? err.message : String(err);
            LogError(`OrgHierarchyTree: could not load the hierarchy of organization ${this._organizationID}`, undefined, err);
        } finally {
            if (sequence === this.loadSequence) {
                this.Loading = false;
                this.cdr.detectChanges();
            }
        }
    }

    /** The organization, its direct subsidiaries (one past the cap) and its parent. Throws on any failure. */
    private async readHierarchy(orgID: string): Promise<{ current: OrgHierarchyRow; children: OrgHierarchyRow[]; parent: OrgHierarchyRow | null }> {
        const provider = Metadata.Provider;
        const escapedOrgID = EscapeFilterValue(orgID);
        const fields = ['ID', 'Name', 'OrganizationType', 'ParentID'];
        const [currentResult, childrenResult] = await RunView.FromMetadataProvider(provider).RunViews<OrgHierarchyRow>([
            { EntityName: 'MJ_BizApps_Common: Organizations', ExtraFilter: `ID='${escapedOrgID}'`, Fields: fields, MaxRows: 1, ResultType: 'simple' },
            {
                EntityName: 'MJ_BizApps_Common: Organizations', ExtraFilter: `ParentID='${escapedOrgID}'`, Fields: fields,
                OrderBy: 'Name ASC', MaxRows: ORG_HIERARCHY_CHILD_CAP + 1, SkipTotalRowCount: true, ResultType: 'simple'
            }
        ], provider.CurrentUser);
        if (!currentResult?.Success) throw new Error(`the organization could not be read: ${currentResult?.ErrorMessage ?? 'no result'}`);
        if (!childrenResult?.Success) throw new Error(`its subsidiaries could not be read: ${childrenResult?.ErrorMessage ?? 'no result'}`);
        const current = currentResult.Results[0];
        if (!current) throw new Error('the organization was not found, or you cannot read it');
        const parent = current.ParentID
            ? await CommonEngine.Instance.GetOrganizationByID(current.ParentID, { provider, contextUser: provider.CurrentUser })
            : null;
        return { current, children: childrenResult.Results, parent: parent ?? null };
    }

    private buildTreeNode(
        org: Pick<CommonOrganizationSummary, 'ID' | 'Name' | 'OrganizationType'>,
        isCurrent: boolean
    ): OrgTreeNode {
        return {
            ID: org.ID,
            Name: org.Name,
            OrganizationType: org.OrganizationType || '',
            IsCurrent: isCurrent,
            Children: []
        };
    }

    public OnNavigateToOrg(node: OrgTreeNode | null, event: MouseEvent): void {
        if (!node) return;
        event.stopPropagation();

        const navEvent: RecordNavigationEvent = {
            Kind: 'record',
            EntityName: 'MJ_BizApps_Common: Organizations',
            PrimaryKey: CompositeKey.FromKeyValuePair('ID', node.ID),
            OpenInNewTab: event.ctrlKey || event.metaKey
        };
        this.Navigate.emit(navEvent);
    }
}

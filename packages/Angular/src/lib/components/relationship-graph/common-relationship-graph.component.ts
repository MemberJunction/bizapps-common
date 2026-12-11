import {
    ChangeDetectionStrategy,
    ChangeDetectorRef,
    Component,
    Input,
    Output,
    EventEmitter,
    OnInit,
    OnChanges,
    SimpleChanges,
    inject
} from '@angular/core';
import { CommonModule } from '@angular/common';
import { CompositeKey, LogError, Metadata, RunView } from '@memberjunction/core';
import { SharedGenericModule } from '@memberjunction/ng-shared-generic';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
import { UserInfoEngine } from '@memberjunction/core-entities';
import type { FormNavigationEvent } from '@memberjunction/ng-base-forms';
import {
    GraphViewComponent,
    type GraphNode,
    type GraphEdge,
    type GraphLayoutMode,
    type GraphCategoryConfig,
    type HopExpandedEventArgs,
    type NodeSelectedEventArgs,
    type NodeNavigatedEventArgs,
    type LayoutChangedEventArgs,
    type ViewportTransformEventArgs
} from '@memberjunction/ng-graph-view';
import {
    COMMON_ANGULAR_LIMITS_CONFIG,
    ResolveCommonAngularLimits,
} from '../../config/limits.config';
import { COMMON_ENTITIES } from '../../data/entity-names';
import type { DirectoryRelationshipRow } from '../../data/directory-types';

/**
 * Graph node key for a party. The ID is normalized so one record is one node whether its ID
 * came from the input binding or from a row, in whatever casing the database returned.
 */
function partyNodeKey(prefix: 'person' | 'org', id: string): string {
    return `${prefix}:${NormalizeUUID(id)}`;
}

/**
 * `<bizapps-relationship-graph>` — Entity-aware relationship graph viewer for BizApps Common.
 *
 * Visualizes interconnections between People, Organizations, and linked roles.
 * Performs smart, bounded queries to load local neighborhoods without overwhelming the database.
 */
@Component({
    selector: 'bizapps-relationship-graph',
    standalone: true,
    imports: [CommonModule, GraphViewComponent, SharedGenericModule],
    changeDetection: ChangeDetectionStrategy.OnPush,
    template: `
        <div class="bizapps-rel-graph-container" [style.height]="Height">
            @if (IsLoading) {
                <div class="bizapps-rel-graph-loading">
                    <mj-loading text="Loading relationship graph…" size="medium"></mj-loading>
                </div>
            } @else if (LoadError) {
                <div class="bizapps-rel-graph-empty" role="alert">
                    <i class="fa-solid fa-triangle-exclamation" style="font-size: 32px; color: var(--mj-status-error-text);"></i>
                    <p>Couldn't load relationships. {{ LoadError }}</p>
                </div>
            } @else if (Nodes.length === 0) {
                <div class="bizapps-rel-graph-empty">
                    <i class="fa-solid fa-circle-nodes" style="font-size: 32px; color: var(--mj-text-muted);"></i>
                    <p>No mapped relationships found for this record.</p>
                </div>
            } @else {
                <mj-graph-view
                    [Nodes]="Nodes"
                    [Edges]="Edges"
                    [Categories]="GraphCategories"
                    [FocalNodeId]="FocalNodeID"
                    [LayoutMode]="LayoutMode"
                    (LayoutChanged)="OnLayoutChanged($event)"
                    (ViewportTransform)="OnViewportTransform($event)"
                    (HopExpanded)="OnHopExpanded($event)"
                    (NodeSelected)="OnNodeSelected($event)"
                    (NodeNavigated)="OnNodeNavigated($event)">
                </mj-graph-view>
            }
        </div>
    `,
    styles: [`
        :host {
            display: block;
            width: 100%;
            height: 100%;
        }

        .bizapps-rel-graph-container {
            width: 100%;
            height: 100%;
            min-height: 480px;
            position: relative;
        }

        .bizapps-rel-graph-loading,
        .bizapps-rel-graph-empty {
            display: flex;
            flex-direction: column;
            align-items: center;
            justify-content: center;
            gap: 12px;
            height: 100%;
            min-height: 360px;
            background: var(--mj-bg-surface-sunken);
            border-radius: 12px;
            border: 1px solid var(--mj-border-default);
            color: var(--mj-text-secondary);
            font-size: 13px;
        }
    `]
})
export class CommonRelationshipGraphComponent implements OnInit, OnChanges {
    private cdr = inject(ChangeDetectorRef);
    private readonly limits = ResolveCommonAngularLimits(
        inject(COMMON_ANGULAR_LIMITS_CONFIG, { optional: true }),
    );

    @Input() public PersonID?: string;
    @Input() public OrganizationID?: string;
    @Input() public Height = '100%';

    @Output() public Navigate = new EventEmitter<FormNavigationEvent>();

    public Nodes: GraphNode[] = [];
    public Edges: GraphEdge[] = [];
    public FocalNodeID?: string;
    public LayoutMode: GraphLayoutMode = 'force';
    public IsLoading = false;
    /** Why the graph failed to load, or null. A failed load is never shown as "no relationships". */
    public LoadError: string | null = null;

    public readonly GraphCategories: GraphCategoryConfig[] = [
        { Category: 'person', Label: 'Person', Color: 'var(--mj-status-success)', IconClass: 'fa-solid fa-user' },
        { Category: 'organization', Label: 'Organization', Color: 'var(--mj-brand-primary)', IconClass: 'fa-solid fa-building' }
    ];

    private static graphCache = new Map<string, { nodes: GraphNode[]; edges: GraphEdge[] }>();

    private get PrefsKey(): string {
        return this.PersonID
            ? 'mj.bizapps.common.person.graphPrefs'
            : 'mj.bizapps.common.organization.graphPrefs';
    }

    public ngOnInit(): void {
        this.LoadPrefs();
        this.LoadGraphData();
    }

    private LoadPrefs(): void {
        const raw = UserInfoEngine.Instance.GetSetting(this.PrefsKey);
        if (raw) {
            try {
                const parsed = JSON.parse(raw);
                if (parsed.LayoutMode === 'force' || parsed.LayoutMode === 'circular') {
                    this.LayoutMode = parsed.LayoutMode;
                }
            } catch (e) {
                // Keep default
            }
        }
    }

    public OnLayoutChanged(event: LayoutChangedEventArgs): void {
        this.LayoutMode = event.NewMode;
        this.SavePrefs();
    }

    public OnViewportTransform(event: ViewportTransformEventArgs): void {
        this.SavePrefs(event.Transform);
    }

    private SavePrefs(transform?: { Scale: number; PanX: number; PanY: number }): void {
        const prefs = {
            LayoutMode: this.LayoutMode,
            ...(transform ? { Scale: transform.Scale, PanX: transform.PanX, PanY: transform.PanY } : {})
        };
        UserInfoEngine.Instance.SetSettingDebounced(this.PrefsKey, JSON.stringify(prefs));
    }

    public ngOnChanges(changes: SimpleChanges): void {
        if (changes['PersonID'] || changes['OrganizationID']) {
            this.LoadGraphData();
        }
    }

    public async LoadGraphData(): Promise<void> {
        const cacheKey = this.PersonID ? partyNodeKey('person', this.PersonID) : (this.OrganizationID ? partyNodeKey('org', this.OrganizationID) : '');
        if (cacheKey && CommonRelationshipGraphComponent.graphCache.has(cacheKey)) {
            const cached = CommonRelationshipGraphComponent.graphCache.get(cacheKey)!;
            this.Nodes = [...cached.nodes];
            this.Edges = [...cached.edges];
            this.FocalNodeID = cacheKey;
            this.cdr.markForCheck();
            return;
        }

        this.IsLoading = true;
        this.LoadError = null;
        this.cdr.markForCheck();

        try {
            const rv = RunView.FromMetadataProvider(Metadata.Provider);
            let filter = '';

            if (this.PersonID) {
                this.FocalNodeID = partyNodeKey('person', this.PersonID);
                filter = `FromPersonID = '${this.PersonID}' OR ToPersonID = '${this.PersonID}'`;
            } else if (this.OrganizationID) {
                this.FocalNodeID = partyNodeKey('org', this.OrganizationID);
                filter = `FromOrganizationID = '${this.OrganizationID}' OR ToOrganizationID = '${this.OrganizationID}'`;
            }

            const result = await rv.RunView<DirectoryRelationshipRow>({
                EntityName: COMMON_ENTITIES.Relationship,
                ExtraFilter: filter || undefined,
                Fields: ['ID', 'FromPersonID', 'ToPersonID', 'FromOrganizationID', 'ToOrganizationID', 'FromPerson', 'ToPerson', 'FromOrganization', 'ToOrganization', 'RelationshipType', 'Title'],
                OrderBy: '__mj_CreatedAt DESC',
                MaxRows: this.limits.Tuning.RelationshipGraphInitialMaxRows,
                ResultType: 'simple'
            });

            if (!result.Success) {
                throw new Error(result.ErrorMessage ?? 'unknown error');
            }
            this.BuildGraphFromRelationships(result.Results ?? []);
            if (cacheKey) {
                CommonRelationshipGraphComponent.graphCache.set(cacheKey, {
                    nodes: [...this.Nodes],
                    edges: [...this.Edges]
                });
            }
        } catch (e) {
            this.LoadError = e instanceof Error ? e.message : String(e);
            LogError(`CommonRelationshipGraph: failed to load relationships for '${this.FocalNodeID}'`, undefined, e);
        } finally {
            this.IsLoading = false;
            this.cdr.markForCheck();
        }
    }

    private BuildGraphFromRelationships(rows: DirectoryRelationshipRow[]): void {
        const nodeMap = new Map<string, GraphNode>();
        const edges: GraphEdge[] = [];

        // Determine focal label from rows if available
        let focalLabel = this.PersonID ? 'Person' : 'Organization';
        if (this.PersonID) {
            const match = rows.find(r => UUIDsEqual(r.FromPersonID, this.PersonID) || UUIDsEqual(r.ToPersonID, this.PersonID));
            if (match) {
                focalLabel = (UUIDsEqual(match.FromPersonID, this.PersonID) ? match.FromPerson : match.ToPerson) || 'Person';
            }
        } else if (this.OrganizationID) {
            const match = rows.find(r => UUIDsEqual(r.FromOrganizationID, this.OrganizationID) || UUIDsEqual(r.ToOrganizationID, this.OrganizationID));
            if (match) {
                focalLabel = (UUIDsEqual(match.FromOrganizationID, this.OrganizationID) ? match.FromOrganization : match.ToOrganization) || 'Organization';
            }
        }

        // Ensure focal node exists if specified
        if (this.PersonID && !nodeMap.has(this.FocalNodeID!)) {
            nodeMap.set(this.FocalNodeID!, {
                ID: this.FocalNodeID!,
                Label: focalLabel,
                Category: 'person',
                Radius: 30,
                HopDistance: 0,
                Data: { EntityName: COMMON_ENTITIES.Person, ID: this.PersonID }
            });
        } else if (this.OrganizationID && !nodeMap.has(this.FocalNodeID!)) {
            nodeMap.set(this.FocalNodeID!, {
                ID: this.FocalNodeID!,
                Label: focalLabel,
                Category: 'organization',
                Radius: 30,
                HopDistance: 0,
                Data: { EntityName: COMMON_ENTITIES.Organization, ID: this.OrganizationID }
            });
        }

        for (const r of rows) {
            let sourceId = '';
            let targetId = '';

            // From Entity
            if (r.FromPersonID) {
                sourceId = partyNodeKey('person', r.FromPersonID);
                if (!nodeMap.has(sourceId)) {
                    nodeMap.set(sourceId, {
                        ID: sourceId,
                        Label: r.FromPerson || 'Person',
                        Category: 'person',
                        Data: { EntityName: COMMON_ENTITIES.Person, ID: r.FromPersonID }
                    });
                }
            } else if (r.FromOrganizationID) {
                sourceId = partyNodeKey('org', r.FromOrganizationID);
                if (!nodeMap.has(sourceId)) {
                    nodeMap.set(sourceId, {
                        ID: sourceId,
                        Label: r.FromOrganization || 'Organization',
                        Category: 'organization',
                        Data: { EntityName: COMMON_ENTITIES.Organization, ID: r.FromOrganizationID }
                    });
                }
            }

            // To Entity
            if (r.ToPersonID) {
                targetId = partyNodeKey('person', r.ToPersonID);
                if (!nodeMap.has(targetId)) {
                    nodeMap.set(targetId, {
                        ID: targetId,
                        Label: r.ToPerson || 'Person',
                        Category: 'person',
                        Data: { EntityName: COMMON_ENTITIES.Person, ID: r.ToPersonID }
                    });
                }
            } else if (r.ToOrganizationID) {
                targetId = partyNodeKey('org', r.ToOrganizationID);
                if (!nodeMap.has(targetId)) {
                    nodeMap.set(targetId, {
                        ID: targetId,
                        Label: r.ToOrganization || 'Organization',
                        Category: 'organization',
                        Data: { EntityName: COMMON_ENTITIES.Organization, ID: r.ToOrganizationID }
                    });
                }
            }

            if (sourceId && targetId) {
                edges.push({
                    ID: NormalizeUUID(r.ID),
                    SourceID: sourceId,
                    TargetID: targetId,
                    Label: r.RelationshipType || r.Title || 'Related',
                    Direction: 'directed',
                    Data: { EntityName: COMMON_ENTITIES.Relationship, ID: r.ID }
                });
            }
        }

        this.Nodes = Array.from(nodeMap.values());
        this.Edges = edges;
    }

    public async OnHopExpanded(event: HopExpandedEventArgs): Promise<void> {
        const rawId = event.Node.ID.split(':')[1];
        const isPerson = event.Node.Category === 'person';
        if (!rawId) return;

        try {
            const rv = RunView.FromMetadataProvider(Metadata.Provider);
            const filter = isPerson
                ? `FromPersonID = '${rawId}' OR ToPersonID = '${rawId}'`
                : `FromOrganizationID = '${rawId}' OR ToOrganizationID = '${rawId}'`;

            const result = await rv.RunView<DirectoryRelationshipRow>({
                EntityName: COMMON_ENTITIES.Relationship,
                ExtraFilter: filter,
                Fields: ['ID', 'FromPersonID', 'ToPersonID', 'FromOrganizationID', 'ToOrganizationID', 'FromPerson', 'ToPerson', 'FromOrganization', 'ToOrganization', 'RelationshipType', 'Title'],
                OrderBy: '__mj_CreatedAt DESC',
                MaxRows: this.limits.Tuning.RelationshipGraphHopMaxRows,
                ResultType: 'simple'
            });

            if (!result.Success) {
                throw new Error(result.ErrorMessage ?? 'unknown error');
            }
            this.AppendIncrementalRelationships(result.Results ?? [], event.CurrentDepth);
        } catch (e) {
            // The graph already drawn stays; only this hop is missing, so it is logged, not shown.
            LogError(`CommonRelationshipGraph: failed to expand '${event.Node.ID}'`, undefined, e);
        }
    }

    private AppendIncrementalRelationships(rows: DirectoryRelationshipRow[], depth: number): void {
        const nodeMap = new Map<string, GraphNode>(this.Nodes.map(n => [n.ID, n]));
        const edgeMap = new Map<string, GraphEdge>(this.Edges.map(e => [e.ID, e]));

        for (const r of rows) {
            let sourceId = '';
            let targetId = '';

            if (r.FromPersonID) {
                sourceId = partyNodeKey('person', r.FromPersonID);
                if (!nodeMap.has(sourceId)) {
                    nodeMap.set(sourceId, {
                        ID: sourceId,
                        Label: r.FromPerson || 'Person',
                        Category: 'person',
                        HopDistance: depth,
                        Data: { EntityName: COMMON_ENTITIES.Person, ID: r.FromPersonID }
                    });
                }
            } else if (r.FromOrganizationID) {
                sourceId = partyNodeKey('org', r.FromOrganizationID);
                if (!nodeMap.has(sourceId)) {
                    nodeMap.set(sourceId, {
                        ID: sourceId,
                        Label: r.FromOrganization || 'Organization',
                        Category: 'organization',
                        HopDistance: depth,
                        Data: { EntityName: COMMON_ENTITIES.Organization, ID: r.FromOrganizationID }
                    });
                }
            }

            if (r.ToPersonID) {
                targetId = partyNodeKey('person', r.ToPersonID);
                if (!nodeMap.has(targetId)) {
                    nodeMap.set(targetId, {
                        ID: targetId,
                        Label: r.ToPerson || 'Person',
                        Category: 'person',
                        HopDistance: depth,
                        Data: { EntityName: COMMON_ENTITIES.Person, ID: r.ToPersonID }
                    });
                }
            } else if (r.ToOrganizationID) {
                targetId = partyNodeKey('org', r.ToOrganizationID);
                if (!nodeMap.has(targetId)) {
                    nodeMap.set(targetId, {
                        ID: targetId,
                        Label: r.ToOrganization || 'Organization',
                        Category: 'organization',
                        HopDistance: depth,
                        Data: { EntityName: COMMON_ENTITIES.Organization, ID: r.ToOrganizationID }
                    });
                }
            }

            const edgeId = NormalizeUUID(r.ID);
            if (sourceId && targetId && !edgeMap.has(edgeId)) {
                edgeMap.set(edgeId, {
                    ID: edgeId,
                    SourceID: sourceId,
                    TargetID: targetId,
                    Label: r.RelationshipType || r.Title || 'Related',
                    Direction: 'directed',
                    Data: { EntityName: COMMON_ENTITIES.Relationship, ID: r.ID }
                });
            }
        }

        this.Nodes = Array.from(nodeMap.values());
        this.Edges = Array.from(edgeMap.values());
        this.cdr.markForCheck();
    }

    public OnNodeSelected(_event: NodeSelectedEventArgs): void {
        // Telemetry or UI hook if needed
    }

    public OnNodeNavigated(event: NodeNavigatedEventArgs): void {
        const entityName = event.EntityName || (event.Node?.Category === 'person' ? COMMON_ENTITIES.Person : COMMON_ENTITIES.Organization);
        const pk = CompositeKey.FromID(event.RecordID);
        this.Navigate.emit({
            Kind: 'record',
            EntityName: entityName,
            PrimaryKey: pk,
            OpenInNewTab: false
        });
    }
}

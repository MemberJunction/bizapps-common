import { ChangeDetectionStrategy, Component, Input } from '@angular/core';
import { RunView, type RunViewParams } from '@memberjunction/core';
import { RegisterClass } from '@memberjunction/global';
import { BaseDashboardPart, BuildWidgetDiscoveryFromCompiledClass } from '@memberjunction/ng-dashboard-viewer';
import {
    MJBadgeComponent,
    MJCardBodyDirective,
    MJCardComponent,
    MJCardFooterDirective,
    MJCardHeaderDirective,
    MJIconComponent,
    MJMetricComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJRowTrailingDirective,
    MJStatTileComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import type {
    mjBizAppsCommonActivityEntity,
    mjBizAppsCommonOrganizationEntity,
    mjBizAppsCommonPersonEntity,
    mjBizAppsCommonRelationshipEntity,
} from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    BaseCommonWidgetComponent,
    COMMON_WIDGET_CATEGORY,
    COMMON_WIDGET_SOURCE_APP,
    clampBoundedInteger,
    formatRelativeTime,
    parseTimestampMs,
    stripMarkdownPreview,
    type CommonPrimitiveIconName,
    type CommonPrimitiveTone,
    type CommonWidgetDiscoveryMetadata,
    type CommonWidgetSettingsSchema,
    type CommonWidgetStandardSurface,
    type CommonWidgetSurface,
} from '../common-widget-base';

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonRecentActivityWidgetComponent}. */
export const COMMON_RECENT_ACTIVITY_WIDGET_CLASS = 'CommonRecentActivityWidget' as const;

/** Default maximum number of merged activity items displayed in the widget list. */
export const DEFAULT_RECENT_ACTIVITY_MAX_ITEMS = 6;

/** Upper bound on configurable `maxItems` per-placement setting and per-entity query `MaxRows`. */
export const MAX_RECENT_ACTIVITY_ITEMS_CAP = 25;

/** Supported surfaces declared for {@link CommonRecentActivityWidgetComponent}. */
export const COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'mobile',
    'tray',
];

const BASE_RECENT_ACTIVITY_SURFACES: readonly CommonWidgetStandardSurface[] = [
    'home',
    'dashboard',
    'tray',
];

/** Filter scope options for {@link CommonRecentActivityWidgetComponent}. */
export type RecentActivityEntityScope = 'all' | 'activities' | 'directory';

/** Record source kind within the merged Common Recent Activity feed. */
export type RecentActivityRecordKind = 'Activity' | 'Person' | 'Organization' | 'Relationship';

/** Narrow projected row for `MJ_BizApps_Common: Activities` (`ResultType: 'simple'`). */
export type RecentActivityRecordRow = Pick<
    mjBizAppsCommonActivityEntity,
    'ID' | 'Title' | 'ActivityType' | 'Direction' | 'Status'
> & {
    StartedAt?: mjBizAppsCommonActivityEntity['StartedAt'] | string | null;
    __mj_UpdatedAt?: mjBizAppsCommonActivityEntity['__mj_UpdatedAt'] | string | null;
    __mj_CreatedAt?: mjBizAppsCommonActivityEntity['__mj_CreatedAt'] | string | null;
};

/** Narrow projected row for `MJ_BizApps_Common: People` (`ResultType: 'simple'`). */
export type RecentPersonRecordRow = Pick<
    mjBizAppsCommonPersonEntity,
    'ID' | 'DisplayName' | 'FirstName' | 'LastName' | 'Title' | 'Status' | 'CurrentOrganizationName'
> & {
    __mj_UpdatedAt?: mjBizAppsCommonPersonEntity['__mj_UpdatedAt'] | string | null;
    __mj_CreatedAt?: mjBizAppsCommonPersonEntity['__mj_CreatedAt'] | string | null;
};

/** Narrow projected row for `MJ_BizApps_Common: Organizations` (`ResultType: 'simple'`). */
export type RecentOrganizationRecordRow = Pick<
    mjBizAppsCommonOrganizationEntity,
    'ID' | 'Name' | 'OrganizationType' | 'Status' | 'PrimaryAddressCity'
> & {
    __mj_UpdatedAt?: mjBizAppsCommonOrganizationEntity['__mj_UpdatedAt'] | string | null;
    __mj_CreatedAt?: mjBizAppsCommonOrganizationEntity['__mj_CreatedAt'] | string | null;
};

/** Narrow projected row for `MJ_BizApps_Common: Relationships` (`ResultType: 'simple'`). */
export type RecentRelationshipRecordRow = Pick<
    mjBizAppsCommonRelationshipEntity,
    | 'ID'
    | 'RelationshipType'
    | 'Title'
    | 'Status'
    | 'FromPerson'
    | 'FromOrganization'
    | 'ToPerson'
    | 'ToOrganization'
> & {
    __mj_UpdatedAt?: mjBizAppsCommonRelationshipEntity['__mj_UpdatedAt'] | string | null;
    __mj_CreatedAt?: mjBizAppsCommonRelationshipEntity['__mj_CreatedAt'] | string | null;
};

/** Explicit `Fields` projections for the single batched `RunViews` query. */
export const RECENT_ACTIVITY_QUERY_FIELDS = {
    Activity: [
        'ID',
        'Title',
        'ActivityType',
        'Direction',
        'Status',
        'StartedAt',
        '__mj_UpdatedAt',
        '__mj_CreatedAt',
    ] satisfies ReadonlyArray<keyof RecentActivityRecordRow>,
    Person: [
        'ID',
        'DisplayName',
        'FirstName',
        'LastName',
        'Title',
        'Status',
        'CurrentOrganizationName',
        '__mj_UpdatedAt',
        '__mj_CreatedAt',
    ] satisfies ReadonlyArray<keyof RecentPersonRecordRow>,
    Organization: [
        'ID',
        'Name',
        'OrganizationType',
        'Status',
        'PrimaryAddressCity',
        '__mj_UpdatedAt',
        '__mj_CreatedAt',
    ] satisfies ReadonlyArray<keyof RecentOrganizationRecordRow>,
    Relationship: [
        'ID',
        'RelationshipType',
        'Title',
        'Status',
        'FromPerson',
        'FromOrganization',
        'ToPerson',
        'ToOrganization',
        '__mj_UpdatedAt',
        '__mj_CreatedAt',
    ] satisfies ReadonlyArray<keyof RecentRelationshipRecordRow>,
} as const;

/** Normalized row rendered inside {@link CommonRecentActivityWidgetComponent}. */
export interface CommonRecentActivityItem {
    readonly TrackKey: string;
    readonly RecordID: string;
    readonly EntityName: string;
    readonly Kind: RecentActivityRecordKind;
    readonly Title: string;
    readonly Subtitle: string;
    readonly BadgeLabel: string;
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly TimestampMs: number;
    readonly RelativeTimeLabel: string;
}

/** Input accepted by {@link BuildRecentActivitySummary}. */
export interface RecentActivityComputationInput {  // case-violation-ok-legacy-back-compat: Legacy exported type contract (>14d) — renaming breaks consumers
    readonly activities: readonly RecentActivityRecordRow[];
    readonly people: readonly RecentPersonRecordRow[];
    readonly organizations: readonly RecentOrganizationRecordRow[];
    readonly relationships: readonly RecentRelationshipRecordRow[];
    readonly maxItems?: number;
    readonly hasLoadedOnce?: boolean;
    readonly nowMs?: number;
}

/** Deterministic view model rendered by {@link CommonRecentActivityWidgetComponent}. */
export interface CommonRecentActivitySummary {
    readonly HasLoadedOnce: boolean;
    readonly TotalMergedCount: number;
    readonly ActivitiesCount: number;
    readonly DirectoryCount: number;
    readonly VisibleItems: readonly CommonRecentActivityItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const RECENT_ACTIVITY_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common Recent Activity Settings',
    properties: {
        maxItems: {
            type: 'integer',
            title: 'Maximum items shown',
            description: 'Maximum number of recent Common records rendered in the timeline.',
            minimum: 1,
            maximum: MAX_RECENT_ACTIVITY_ITEMS_CAP,
            default: DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
        },
        entityScope: {
            type: 'string',
            title: 'Record scope',
            description: 'Filter between all Common updates, Activities only, or Directory updates.',
            enum: ['all', 'activities', 'directory'],
            default: 'all',
        },
    },
    additionalProperties: false,
};

const BASE_RECENT_ACTIVITY_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    {
        Name: COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
        Title: 'Common Recent Activity',
        Description:
            'Latest updates across Common activities, people, organizations, and relationships.',
        Icon: 'fa-solid fa-clock-rotate-left',
        SupportedSurfaces: BASE_RECENT_ACTIVITY_SURFACES,
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [
            {
                name: 'maxItems',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
                description: 'Maximum number of recent Common records displayed.',
            },
            {
                name: 'entityScope',
                type: 'string',
                required: false,
                defaultValue: 'all',
                description: 'Scope of Common entities queried (all, activities, or directory).',
            },
        ],
        SettingsSchema: RECENT_ACTIVITY_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonRecentActivityWidgetComponent}. */
export const COMMON_RECENT_ACTIVITY_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_RECENT_ACTIVITY_DISCOVERY,
    SupportedSurfaces: COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES,
    id: COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    title: 'Common Recent Activity',
    description:
        'Latest updates across Common activities, people, organizations, and relationships.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-clock-rotate-left',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    supportedSurfaces: COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

function resolveActivityTone(status: mjBizAppsCommonActivityEntity['Status']): CommonPrimitiveTone {
    switch (status) {
        case 'Completed':
        case 'Logged':
            return 'success';
        case 'Failed':
        case 'Cancelled':
            return 'error';
        case 'Scheduled':
            return 'info';
        default:
            return 'neutral';
    }
}

function resolveActivityIcon(status: mjBizAppsCommonActivityEntity['Status']): CommonPrimitiveIconName {
    switch (status) {
        case 'Completed':
        case 'Logged':
            return 'check';
        case 'Failed':
        case 'Cancelled':
            return 'alert-triangle';
        default:
            return 'activity';
    }
}

function resolveDirectoryStatusTone(status: string | null | undefined): CommonPrimitiveTone {
    switch (status) {
        case 'Active':
            return 'success';
        case 'Inactive':
        case 'Ended':
            return 'warning';
        case 'Dissolved':
        case 'Deceased':
            return 'error';
        default:
            return 'neutral';
    }
}

function buildPersonDisplayName(row: RecentPersonRecordRow): string {
    const display = stripMarkdownPreview(row.DisplayName);
    if (display) return display;
    const joined = stripMarkdownPreview(`${row.FirstName ?? ''} ${row.LastName ?? ''}`);
    return joined || 'Unnamed Person';
}

function buildRelationshipTitle(row: RecentRelationshipRecordRow): string {
    const title = stripMarkdownPreview(row.Title);
    const fromParty = stripMarkdownPreview(row.FromPerson || row.FromOrganization);
    const toParty = stripMarkdownPreview(row.ToPerson || row.ToOrganization);
    if (fromParty && toParty) {
        return `${fromParty} → ${toParty}`;
    }
    if (title) return title;
    const relType = stripMarkdownPreview(row.RelationshipType);
    return relType || 'Relationship Update';
}

/**
 * Pure client-side merger and formatter that combines bounded simple-row results across
 * Common entities, sorts descending by `__mj_UpdatedAt` (falling back to `__mj_CreatedAt` / `StartedAt`),
 * and caps the visible rows to `maxItems`.
 */
export function BuildRecentActivitySummary(
    input: RecentActivityComputationInput,
): CommonRecentActivitySummary {
    const nowMs = input.nowMs ?? Date.now();
    const maxItems = clampBoundedInteger(
        input.maxItems,
        DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
        1,
        MAX_RECENT_ACTIVITY_ITEMS_CAP,
    );

    const merged: CommonRecentActivityItem[] = [];

    for (const row of input.activities) {
        const ts =
            parseTimestampMs(row.__mj_UpdatedAt) ||
            parseTimestampMs(row.__mj_CreatedAt) ||
            parseTimestampMs(row.StartedAt);
        const typeLabel = stripMarkdownPreview(row.ActivityType) || 'Activity';
        const directionLabel = stripMarkdownPreview(row.Direction);
        const subtitleParts = [typeLabel, directionLabel].filter(Boolean);
        merged.push({
            TrackKey: `Activity:${row.ID}`,
            RecordID: row.ID,
            EntityName: COMMON_ENTITIES.Activity,
            Kind: 'Activity',
            Title: stripMarkdownPreview(row.Title) || typeLabel,
            Subtitle: subtitleParts.join(' · ') || 'Common Activity',
            BadgeLabel: row.Status || 'Logged',
            Tone: resolveActivityTone(row.Status),
            IconName: resolveActivityIcon(row.Status),
            TimestampMs: ts,
            RelativeTimeLabel: formatRelativeTime(ts, nowMs),
        });
    }

    for (const row of input.people) {
        const ts = parseTimestampMs(row.__mj_UpdatedAt) || parseTimestampMs(row.__mj_CreatedAt);
        const rolePart = stripMarkdownPreview(row.Title);
        const orgPart = stripMarkdownPreview(row.CurrentOrganizationName);
        const subtitleParts = [rolePart, orgPart].filter(Boolean);
        merged.push({
            TrackKey: `Person:${row.ID}`,
            RecordID: row.ID,
            EntityName: COMMON_ENTITIES.Person,
            Kind: 'Person',
            Title: buildPersonDisplayName(row),
            Subtitle: subtitleParts.join(' · ') || 'Person record',
            BadgeLabel: 'Person',
            Tone: resolveDirectoryStatusTone(row.Status),
            IconName: 'user',
            TimestampMs: ts,
            RelativeTimeLabel: formatRelativeTime(ts, nowMs),
        });
    }

    for (const row of input.organizations) {
        const ts = parseTimestampMs(row.__mj_UpdatedAt) || parseTimestampMs(row.__mj_CreatedAt);
        const typePart = stripMarkdownPreview(row.OrganizationType);
        const cityPart = stripMarkdownPreview(row.PrimaryAddressCity);
        const subtitleParts = [typePart, cityPart].filter(Boolean);
        merged.push({
            TrackKey: `Organization:${row.ID}`,
            RecordID: row.ID,
            EntityName: COMMON_ENTITIES.Organization,
            Kind: 'Organization',
            Title: stripMarkdownPreview(row.Name) || 'Unnamed Organization',
            Subtitle: subtitleParts.join(' · ') || 'Organization record',
            BadgeLabel: 'Org',
            Tone: resolveDirectoryStatusTone(row.Status),
            IconName: 'chart-line',
            TimestampMs: ts,
            RelativeTimeLabel: formatRelativeTime(ts, nowMs),
        });
    }

    for (const row of input.relationships) {
        const ts = parseTimestampMs(row.__mj_UpdatedAt) || parseTimestampMs(row.__mj_CreatedAt);
        const typePart = stripMarkdownPreview(row.RelationshipType);
        const statusPart = stripMarkdownPreview(row.Status);
        const subtitleParts = [typePart, statusPart].filter(Boolean);
        merged.push({
            TrackKey: `Relationship:${row.ID}`,
            RecordID: row.ID,
            EntityName: COMMON_ENTITIES.Relationship,
            Kind: 'Relationship',
            Title: buildRelationshipTitle(row),
            Subtitle: subtitleParts.join(' · ') || 'Relationship record',
            BadgeLabel: 'Link',
            Tone: resolveDirectoryStatusTone(row.Status),
            IconName: 'info',
            TimestampMs: ts,
            RelativeTimeLabel: formatRelativeTime(ts, nowMs),
        });
    }

    merged.sort((a, b) => {
        if (b.TimestampMs !== a.TimestampMs) {
            return b.TimestampMs - a.TimestampMs;
        }
        return a.TrackKey.localeCompare(b.TrackKey);
    });

    const visibleItems = merged.slice(0, maxItems);
    const activitiesCount = input.activities.length;
    const directoryCount = input.people.length + input.organizations.length + input.relationships.length;
    const totalMergedCount = merged.length;

    return {
        HasLoadedOnce: Boolean(input.hasLoadedOnce),
        TotalMergedCount: totalMergedCount,
        ActivitiesCount: activitiesCount,
        DirectoryCount: directoryCount,
        VisibleItems: visibleItems,
        HeaderBadgeText: totalMergedCount > 0 ? `${totalMergedCount} recent` : '0 recent',
        HeaderTone: totalMergedCount > 0 ? 'info' : 'neutral',
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget rendering a merged stream of
 * recent Common record updates (Activities, People, Organizations, Relationships) using
 * a single batched `RunViews` request and `@memberjunction/ui-primitives-core/angular` primitives.
 */
@RegisterClass(BaseDashboardPart, COMMON_RECENT_ACTIVITY_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-recent-activity-widget',
    templateUrl: './common-recent-activity-widget.component.html',
    styleUrls: ['./common-recent-activity-widget.component.css'],
    changeDetection: ChangeDetectionStrategy.OnPush,
    imports: [
        MJSurfaceComponent,
        MJCardComponent,
        MJCardHeaderDirective,
        MJCardBodyDirective,
        MJCardFooterDirective,
        MJStatTileComponent,
        MJMetricComponent,
        MJRowComponent,
        MJRowLeadingDirective,
        MJRowContentDirective,
        MJRowTrailingDirective,
        MJBadgeComponent,
        MJIconComponent,
    ],
})
export class CommonRecentActivityWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonRecentActivityWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_RECENT_ACTIVITY_WIDGET_METADATA;

    @Input() public MaxItems: number = DEFAULT_RECENT_ACTIVITY_MAX_ITEMS;
    @Input() public EntityScope: RecentActivityEntityScope = 'all';

    public Summary: CommonRecentActivitySummary = BuildRecentActivitySummary({
        activities: [],
        people: [],
        organizations: [],
        relationships: [],
        hasLoadedOnce: false,
    });

    public get EffectiveMaxItems(): number {
        return this.readSettingInt(
            'maxItems',
            DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
            this.MaxItems,
            1,
            MAX_RECENT_ACTIVITY_ITEMS_CAP,
        );
    }

    public get EffectiveEntityScope(): RecentActivityEntityScope {
        const raw = this.readSettingString('entityScope', this.EntityScope, 'all');
        if (raw === 'activities' || raw === 'directory' || raw === 'all') {
            return raw;
        }
        return 'all';
    }

    public get HeaderStatusText(): string {
        if (this.IsLoading && !this.Summary.HasLoadedOnce) {
            return 'Loading';
        }
        if (this.ErrorMessage) {
            return 'Error';
        }
        return this.Summary.HeaderBadgeText;
    }

    public get HeaderStatusTone(): CommonPrimitiveTone {
        if (this.IsLoading && !this.Summary.HasLoadedOnce) {
            return 'neutral';
        }
        if (this.ErrorMessage) {
            return 'error';
        }
        return this.Summary.HeaderTone;
    }

    public get TotalCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.TotalMergedCount;
    }

    public get ActivitiesCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ActivitiesCount;
    }

    public get DirectoryCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.DirectoryCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnOpenItem(item: CommonRecentActivityItem): void {
        this.openEntityRecord(item.EntityName, item.RecordID);
    }

    public async loadContent(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildRecentActivitySummary({
                activities: [],
                people: [],
                organizations: [],
                relationships: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        const maxItems = this.EffectiveMaxItems;
        const scope = this.EffectiveEntityScope;

        const batchEntries: Array<{
            kind: RecentActivityRecordKind;
            params: RunViewParams;
        }> = [];

        if (
            (scope === 'all' || scope === 'activities') &&
            this.canReadEntity(provider, COMMON_ENTITIES.Activity, effectiveUser)
        ) {
            batchEntries.push({
                kind: 'Activity',
                params: {
                    EntityName: COMMON_ENTITIES.Activity,
                    Fields: [...RECENT_ACTIVITY_QUERY_FIELDS.Activity],
                    OrderBy: '__mj_UpdatedAt DESC',
                    MaxRows: maxItems,
                    ResultType: 'simple',
                    CacheLocal: false,
                },
            });
        }

        if (scope === 'all' || scope === 'directory') {
            if (this.canReadEntity(provider, COMMON_ENTITIES.Person, effectiveUser)) {
                batchEntries.push({
                    kind: 'Person',
                    params: {
                        EntityName: COMMON_ENTITIES.Person,
                        Fields: [...RECENT_ACTIVITY_QUERY_FIELDS.Person],
                        OrderBy: '__mj_UpdatedAt DESC',
                        MaxRows: maxItems,
                        ResultType: 'simple',
                        CacheLocal: false,
                    },
                });
            }
            if (this.canReadEntity(provider, COMMON_ENTITIES.Organization, effectiveUser)) {
                batchEntries.push({
                    kind: 'Organization',
                    params: {
                        EntityName: COMMON_ENTITIES.Organization,
                        Fields: [...RECENT_ACTIVITY_QUERY_FIELDS.Organization],
                        OrderBy: '__mj_UpdatedAt DESC',
                        MaxRows: maxItems,
                        ResultType: 'simple',
                        CacheLocal: false,
                    },
                });
            }
            if (this.canReadEntity(provider, COMMON_ENTITIES.Relationship, effectiveUser)) {
                batchEntries.push({
                    kind: 'Relationship',
                    params: {
                        EntityName: COMMON_ENTITIES.Relationship,
                        Fields: [...RECENT_ACTIVITY_QUERY_FIELDS.Relationship],
                        OrderBy: '__mj_UpdatedAt DESC',
                        MaxRows: maxItems,
                        ResultType: 'simple',
                        CacheLocal: false,
                    },
                });
            }
        }

        if (batchEntries.length === 0) {
            this.Summary = BuildRecentActivitySummary({
                activities: [],
                people: [],
                organizations: [],
                relationships: [],
                maxItems,
                hasLoadedOnce: true,
            });
            this.setError('You do not have permission to read recent Common activity records.');
            return;
        }

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const rv = RunView.FromMetadataProvider(provider);
            const results = await rv.RunViews(
                batchEntries.map((entry) => entry.params),
                effectiveUser,
            );
            if (this.isDestroyed) return;

            if (!Array.isArray(results) || results.length === 0) {
                throw new Error('Recent Common activity query returned no results.');
            }

            const anySucceeded = results.some((r) => r.Success);
            if (!anySucceeded) {
                const firstFailure = results.find((r) => !r.Success);
                throw new Error(
                    firstFailure?.ErrorMessage || 'Recent Common activity records could not be loaded.',
                );
            }

            let activities: RecentActivityRecordRow[] = [];
            let people: RecentPersonRecordRow[] = [];
            let organizations: RecentOrganizationRecordRow[] = [];
            let relationships: RecentRelationshipRecordRow[] = [];

            for (let i = 0; i < batchEntries.length; i++) {
                const entry = batchEntries[i];
                const res = results[i];
                if (!res?.Success || !Array.isArray(res.Results)) continue;

                if (entry.kind === 'Activity') {
                    activities = res.Results as RecentActivityRecordRow[];
                } else if (entry.kind === 'Person') {
                    people = res.Results as RecentPersonRecordRow[];
                } else if (entry.kind === 'Organization') {
                    organizations = res.Results as RecentOrganizationRecordRow[];
                } else if (entry.kind === 'Relationship') {
                    relationships = res.Results as RecentRelationshipRecordRow[];
                }
            }

            this.Summary = BuildRecentActivitySummary({
                activities,
                people,
                organizations,
                relationships,
                maxItems,
                hasLoadedOnce: true,
            });
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildRecentActivitySummary({
                activities: [],
                people: [],
                organizations: [],
                relationships: [],
                maxItems,
                hasLoadedOnce: true,
            });
            this.setError(
                err instanceof Error ? err.message : 'Unable to load recent Common activity.',
            );
            return;
        } finally {
            if (!this.isDestroyed) {
                this.setLoading(false);
            }
        }
    }
}

/**
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonRecentActivityWidget')`
 * stays live in client bundles.
 */
export function LoadCommonRecentActivityWidget(): void {
    void CommonRecentActivityWidgetComponent;
}

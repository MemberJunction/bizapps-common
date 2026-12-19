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
import type { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    BaseCommonWidgetComponent,
    COMMON_WIDGET_CATEGORY,
    COMMON_WIDGET_SOURCE_APP,
    clampBoundedInteger,
    stripMarkdownPreview,
    type CommonPrimitiveIconName,
    type CommonPrimitiveTone,
    type CommonWidgetDiscoveryMetadata,
    type CommonWidgetSettingsSchema,
    type CommonWidgetSurface,
} from '../common-widget-base';

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonOrganizationDirectoryWidgetComponent}. */
export const COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS = 'CommonOrganizationDirectoryWidget' as const;

/** Default maximum number of organizations displayed inside the widget list. */
export const DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS = 6;

/** Upper bound on configurable `maxItems` per-placement setting and query `MaxRows`. */
export const MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP = 25;

/** Supported surfaces declared for {@link CommonOrganizationDirectoryWidgetComponent}. */
export const COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'desktop-widget',
];

/** Status filter options for {@link CommonOrganizationDirectoryWidgetComponent}. */
export type OrganizationDirectoryStatusFilter = 'Active' | 'All';

/** Narrow projected row for `MJ_BizApps_Common: Organizations` (`ResultType: 'simple'`). */
export type OrganizationDirectoryWidgetRow = Pick<
    mjBizAppsCommonOrganizationEntity,
    | 'ID'
    | 'Name'
    | 'OrganizationType'
    | 'Status'
    | 'Website'
    | 'Email'
    | 'PrimaryEmail'
    | 'Phone'
    | 'PrimaryPhone'
    | 'PrimaryAddressCity'
    | 'PrimaryAddressState'
    | 'ActivePersonCount'
> & {
    __mj_UpdatedAt?: mjBizAppsCommonOrganizationEntity['__mj_UpdatedAt'] | string | null;
};

/** Explicit `Fields` projection requested with `ResultType: 'simple'`. */
export const ORGANIZATION_DIRECTORY_QUERY_FIELDS: ReadonlyArray<keyof OrganizationDirectoryWidgetRow> = [
    'ID',
    'Name',
    'OrganizationType',
    'Status',
    'Website',
    'Email',
    'PrimaryEmail',
    'Phone',
    'PrimaryPhone',
    'PrimaryAddressCity',
    'PrimaryAddressState',
    'ActivePersonCount',
    '__mj_UpdatedAt',
];

/** Deterministic sort order for Organization Directory reads. */
export const ORGANIZATION_DIRECTORY_ORDER_BY = 'Name ASC';

/** Presentation view model for one organization `<mj-row>` inside {@link CommonOrganizationDirectoryWidgetComponent}. */
export interface CommonOrganizationDirectoryItem {
    readonly ID: string;
    readonly Name: string;
    readonly Subtitle: string;
    readonly Status: mjBizAppsCommonOrganizationEntity['Status'];
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly HasWebsite: boolean;
    readonly ActivePersonCount: number;
}

/** Input accepted by {@link BuildOrganizationDirectorySummary}. */
export interface OrganizationDirectoryComputationInput {
    readonly organizations: readonly OrganizationDirectoryWidgetRow[];
    readonly maxItems?: number;
    readonly hasLoadedOnce?: boolean;
}

/** Deterministic view model rendered by {@link CommonOrganizationDirectoryWidgetComponent}. */
export interface CommonOrganizationDirectorySummary {
    readonly HasLoadedOnce: boolean;
    readonly TotalShownCount: number;
    readonly ActiveCount: number;
    readonly WithWebsiteCount: number;
    readonly VisibleOrganizations: readonly CommonOrganizationDirectoryItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const ORGANIZATION_DIRECTORY_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common Organization Directory Settings',
    properties: {
        maxItems: {
            type: 'integer',
            title: 'Maximum organizations shown',
            description: 'Maximum number of organization directory rows rendered.',
            minimum: 1,
            maximum: MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
            default: DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
        },
        statusFilter: {
            type: 'string',
            title: 'Status filter',
            description: 'Filter between Active organizations only or All statuses.',
            enum: ['Active', 'All'],
            default: 'Active',
        },
    },
    additionalProperties: false,
};

const BASE_ORGANIZATION_DIRECTORY_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    {
        Name: COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
        Title: 'Common Organization Directory',
        Description:
            'Directory of organizations with type, location, active staff count, and status.',
        Icon: 'fa-solid fa-building',
        SupportedSurfaces: ['home', 'dashboard', 'desktop-widget'],
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [
            {
                name: 'maxItems',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
                description: 'Maximum number of directory organizations displayed.',
            },
            {
                name: 'statusFilter',
                type: 'string',
                required: false,
                defaultValue: 'Active',
                description: 'Filter by organization status (Active or All).',
            },
            {
                name: 'extraFilter',
                type: 'string',
                required: false,
                defaultValue: '',
                description: 'Optional SQL ExtraFilter applied to the Organizations query.',
            },
        ],
        SettingsSchema: ORGANIZATION_DIRECTORY_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonOrganizationDirectoryWidgetComponent}. */
export const COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_ORGANIZATION_DIRECTORY_DISCOVERY,
    SupportedSurfaces: COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES,
    id: COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    title: 'Common Organization Directory',
    description:
        'Directory of organizations with type, location, active staff count, and status.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-building',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    supportedSurfaces: COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

/**
 * Builds the optional `ExtraFilter` clause for {@link CommonOrganizationDirectoryWidgetComponent}
 * from `statusFilter` and an optional custom `extraFilter`.
 */
export function BuildOrganizationDirectoryExtraFilter(
    statusFilter: OrganizationDirectoryStatusFilter,
    extraFilter?: string | null,
): string | undefined {
    const clauses: string[] = [];
    if (statusFilter === 'Active') {
        clauses.push("Status = 'Active'");
    }
    const trimmedExtra = extraFilter?.trim() ?? '';
    if (trimmedExtra.length > 0) {
        clauses.push(`(${trimmedExtra})`);
    }
    if (clauses.length === 0) {
        return undefined;
    }
    return clauses.join(' AND ');
}

function resolveOrganizationTone(
    status: mjBizAppsCommonOrganizationEntity['Status'],
): CommonPrimitiveTone {
    switch (status) {
        case 'Active':
            return 'success';
        case 'Inactive':
            return 'warning';
        case 'Dissolved':
            return 'error';
        default:
            return 'neutral';
    }
}

function resolveOrganizationIcon(
    status: mjBizAppsCommonOrganizationEntity['Status'],
): CommonPrimitiveIconName {
    return status === 'Dissolved' ? 'alert-triangle' : 'chart-line';
}

function buildLocationLabel(row: OrganizationDirectoryWidgetRow): string {
    const city = stripMarkdownPreview(row.PrimaryAddressCity);
    const state = stripMarkdownPreview(row.PrimaryAddressState);
    if (city && state) return `${city}, ${state}`;
    return city || state;
}

/**
 * Pure summary builder transforming bounded simple `Organizations` rows into deterministic view models.
 */
export function BuildOrganizationDirectorySummary(
    input: OrganizationDirectoryComputationInput,
): CommonOrganizationDirectorySummary {
    const maxItems = clampBoundedInteger(
        input.maxItems,
        DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
        1,
        MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
    );

    const cappedRows = input.organizations.slice(0, maxItems);
    const visibleOrganizations: CommonOrganizationDirectoryItem[] = cappedRows.map((row) => {
        const typeLabel = stripMarkdownPreview(row.OrganizationType);
        const locationLabel = buildLocationLabel(row);
        const staffCount =
            typeof row.ActivePersonCount === 'number' && Number.isFinite(row.ActivePersonCount)
                ? Math.max(0, Math.floor(row.ActivePersonCount))
                : 0;
        const staffLabel = staffCount > 0 ? `${staffCount} staff` : '';
        const website = stripMarkdownPreview(row.Website);
        const email = stripMarkdownPreview(row.PrimaryEmail || row.Email);
        const phone = stripMarkdownPreview(row.PrimaryPhone || row.Phone);
        const subtitleParts = [typeLabel, locationLabel, staffLabel].filter(Boolean);
        const fallbackSubtitle = website || email || phone || 'Organization record';
        const status: mjBizAppsCommonOrganizationEntity['Status'] = row.Status ?? 'Active';
        return {
            ID: row.ID,
            Name: stripMarkdownPreview(row.Name) || 'Unnamed Organization',
            Subtitle: subtitleParts.join(' · ') || fallbackSubtitle,
            Status: status,
            Tone: resolveOrganizationTone(status),
            IconName: resolveOrganizationIcon(status),
            HasWebsite: website.length > 0,
            ActivePersonCount: staffCount,
        };
    });

    const activeCount = visibleOrganizations.filter((o) => o.Status === 'Active').length;
    const withWebsiteCount = visibleOrganizations.filter((o) => o.HasWebsite).length;
    const totalShown = visibleOrganizations.length;

    return {
        HasLoadedOnce: Boolean(input.hasLoadedOnce),
        TotalShownCount: totalShown,
        ActiveCount: activeCount,
        WithWebsiteCount: withWebsiteCount,
        VisibleOrganizations: visibleOrganizations,
        HeaderBadgeText: totalShown > 0 ? `${totalShown} listed` : '0 listed',
        HeaderTone: totalShown > 0 ? 'info' : 'neutral',
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget rendering a bounded slice of
 * `MJ_BizApps_Common: Organizations` via a single `RunView` (`ResultType: 'simple'`, `CacheLocal: false`)
 * and `@memberjunction/ui-primitives-core/angular` primitives.
 */
@RegisterClass(BaseDashboardPart, COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-organization-directory-widget',
    templateUrl: './common-organization-directory-widget.component.html',
    styleUrls: ['./common-organization-directory-widget.component.css'],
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
export class CommonOrganizationDirectoryWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonOrganizationDirectoryWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA;

    @Input() public MaxItems: number = DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS;
    @Input() public StatusFilter: OrganizationDirectoryStatusFilter = 'Active';
    @Input() public ExtraFilter: string | null = null;

    public Summary: CommonOrganizationDirectorySummary = BuildOrganizationDirectorySummary({
        organizations: [],
        hasLoadedOnce: false,
    });

    public get EffectiveMaxItems(): number {
        return this.readSettingInt(
            'maxItems',
            DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
            this.MaxItems,
            1,
            MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
        );
    }

    public get EffectiveStatusFilter(): OrganizationDirectoryStatusFilter {
        const raw = this.readSettingString('statusFilter', this.StatusFilter, 'Active');
        return raw === 'All' ? 'All' : 'Active';
    }

    public get EffectiveExtraFilter(): string | undefined {
        const customFilter = this.readSettingString('extraFilter', this.ExtraFilter, '');
        return BuildOrganizationDirectoryExtraFilter(this.EffectiveStatusFilter, customFilter);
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

    public get ListedCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.TotalShownCount;
    }

    public get ActiveCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ActiveCount;
    }

    public get WithWebsiteCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.WithWebsiteCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnOpenOrganization(orgId: string): void {
        this.openEntityRecord(COMMON_ENTITIES.Organization, orgId);
    }

    public async loadContent(): Promise<void> {
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildOrganizationDirectorySummary({
                organizations: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        if (!this.canReadEntity(provider, COMMON_ENTITIES.Organization, effectiveUser)) {
            this.Summary = BuildOrganizationDirectorySummary({
                organizations: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('You do not have permission to read Organization directory records.');
            return;
        }

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const maxItems = this.EffectiveMaxItems;
            const extraFilter = this.EffectiveExtraFilter;
            const params: RunViewParams = {
                EntityName: COMMON_ENTITIES.Organization,
                Fields: [...ORGANIZATION_DIRECTORY_QUERY_FIELDS],
                OrderBy: ORGANIZATION_DIRECTORY_ORDER_BY,
                MaxRows: maxItems,
                ResultType: 'simple',
                CacheLocal: false,
                ...(extraFilter ? { ExtraFilter: extraFilter } : {}),
            };

            const rv = RunView.FromMetadataProvider(provider);
            const result = await rv.RunView<OrganizationDirectoryWidgetRow>(params, effectiveUser);
            if (this.isDestroyed) return;

            if (!result.Success) {
                throw new Error(
                    result.ErrorMessage || 'Organization directory records could not be loaded.',
                );
            }

            const rows = Array.isArray(result.Results) ? result.Results : [];
            this.Summary = BuildOrganizationDirectorySummary({
                organizations: rows,
                maxItems,
                hasLoadedOnce: true,
            });
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildOrganizationDirectorySummary({
                organizations: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError(
                err instanceof Error ? err.message : 'Unable to load Organization directory.',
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
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonOrganizationDirectoryWidget')`
 * stays live in client bundles.
 */
export function LoadCommonOrganizationDirectoryWidget(): void {
    void CommonOrganizationDirectoryWidgetComponent;
}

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
import type { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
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

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonPeopleDirectoryWidgetComponent}. */
export const COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS = 'CommonPeopleDirectoryWidget' as const;

/** Default maximum number of people displayed inside the widget list. */
export const DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS = 6;

/** Upper bound on configurable `maxItems` per-placement setting and query `MaxRows`. */
export const MAX_PEOPLE_DIRECTORY_ITEMS_CAP = 25;

/** Supported surfaces declared for {@link CommonPeopleDirectoryWidgetComponent}. */
export const COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'desktop-widget',
];

/** Status filter options for {@link CommonPeopleDirectoryWidgetComponent}. */
export type PeopleDirectoryStatusFilter = 'Active' | 'All';

/** Narrow projected row for `MJ_BizApps_Common: People` (`ResultType: 'simple'`). */
export type PeopleDirectoryWidgetRow = Pick<
    mjBizAppsCommonPersonEntity,
    | 'ID'
    | 'DisplayName'
    | 'FirstName'
    | 'LastName'
    | 'Title'
    | 'Status'
    | 'Email'
    | 'PrimaryEmail'
    | 'Phone'
    | 'PrimaryPhone'
    | 'CurrentOrganizationName'
    | 'CurrentOrganizationID'
> & {
    __mj_UpdatedAt?: mjBizAppsCommonPersonEntity['__mj_UpdatedAt'] | string | null;
};

/** Explicit `Fields` projection requested with `ResultType: 'simple'`. */
export const PEOPLE_DIRECTORY_QUERY_FIELDS: ReadonlyArray<keyof PeopleDirectoryWidgetRow> = [
    'ID',
    'DisplayName',
    'FirstName',
    'LastName',
    'Title',
    'Status',
    'Email',
    'PrimaryEmail',
    'Phone',
    'PrimaryPhone',
    'CurrentOrganizationName',
    'CurrentOrganizationID',
    '__mj_UpdatedAt',
];

/** Deterministic sort order for People Directory reads. */
export const PEOPLE_DIRECTORY_ORDER_BY = 'DisplayName ASC, LastName ASC, FirstName ASC';

/** Presentation view model for one person `<mj-row>` inside {@link CommonPeopleDirectoryWidgetComponent}. */
export interface CommonPeopleDirectoryItem {
    readonly ID: string;
    readonly DisplayName: string;
    readonly Subtitle: string;
    readonly ContactLine: string;
    readonly Status: mjBizAppsCommonPersonEntity['Status'];
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly HasEmail: boolean;
}

/** Input accepted by {@link BuildPeopleDirectorySummary}. */
export interface PeopleDirectoryComputationInput {  // case-violation-ok-legacy-back-compat: Legacy exported type contract (>14d) — renaming breaks consumers
    readonly people: readonly PeopleDirectoryWidgetRow[];
    readonly maxItems?: number;
    readonly hasLoadedOnce?: boolean;
}

/** Deterministic view model rendered by {@link CommonPeopleDirectoryWidgetComponent}. */
export interface CommonPeopleDirectorySummary {
    readonly HasLoadedOnce: boolean;
    readonly TotalShownCount: number;
    readonly ActiveCount: number;
    readonly ReachableCount: number;
    readonly VisiblePeople: readonly CommonPeopleDirectoryItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const PEOPLE_DIRECTORY_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common People Directory Settings',
    properties: {
        maxItems: {
            type: 'integer',
            title: 'Maximum people shown',
            description: 'Maximum number of directory contact rows rendered.',
            minimum: 1,
            maximum: MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
            default: DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
        },
        statusFilter: {
            type: 'string',
            title: 'Status filter',
            description: 'Filter between Active contacts only or All statuses.',
            enum: ['Active', 'All'],
            default: 'Active',
        },
    },
    additionalProperties: false,
};

const BASE_PEOPLE_DIRECTORY_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    {
        Name: COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
        Title: 'Common People Directory',
        Description:
            'Directory of people with role, organization affiliation, and primary contact status.',
        Icon: 'fa-solid fa-address-book',
        SupportedSurfaces: ['home', 'dashboard', 'desktop-widget'],
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [
            {
                name: 'maxItems',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
                description: 'Maximum number of directory contacts displayed.',
            },
            {
                name: 'statusFilter',
                type: 'string',
                required: false,
                defaultValue: 'Active',
                description: 'Filter by person status (Active or All).',
            },
            {
                name: 'extraFilter',
                type: 'string',
                required: false,
                defaultValue: '',
                description: 'Optional SQL ExtraFilter applied to the People query.',
            },
        ],
        SettingsSchema: PEOPLE_DIRECTORY_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonPeopleDirectoryWidgetComponent}. */
export const COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_PEOPLE_DIRECTORY_DISCOVERY,
    SupportedSurfaces: COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES,
    id: COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    title: 'Common People Directory',
    description:
        'Directory of people with role, organization affiliation, and primary contact status.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-address-book',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    supportedSurfaces: COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

/**
 * Builds the optional `ExtraFilter` clause for {@link CommonPeopleDirectoryWidgetComponent}
 * from `statusFilter` and an optional custom `extraFilter`.
 */
export function BuildPeopleDirectoryExtraFilter(
    statusFilter: PeopleDirectoryStatusFilter,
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

function resolvePersonTone(status: mjBizAppsCommonPersonEntity['Status']): CommonPrimitiveTone {
    switch (status) {
        case 'Active':
            return 'success';
        case 'Inactive':
            return 'warning';
        case 'Deceased':
            return 'error';
        default:
            return 'neutral';
    }
}

function resolvePersonIcon(
    status: mjBizAppsCommonPersonEntity['Status'],
): CommonPrimitiveIconName {
    if (status === 'Deceased') {
        return 'alert-triangle';
    }
    return 'user';
}

function buildPersonName(row: PeopleDirectoryWidgetRow): string {
    const display = stripMarkdownPreview(row.DisplayName);
    if (display) return display;
    const joined = stripMarkdownPreview(`${row.FirstName ?? ''} ${row.LastName ?? ''}`);
    return joined || 'Unnamed Person';
}

/**
 * Pure summary builder transforming bounded simple `People` rows into deterministic view models.
 */
export function BuildPeopleDirectorySummary(
    input: PeopleDirectoryComputationInput,
): CommonPeopleDirectorySummary {
    const maxItems = clampBoundedInteger(
        input.maxItems,
        DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
        1,
        MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
    );

    const cappedRows = input.people.slice(0, maxItems);
    const visiblePeople: CommonPeopleDirectoryItem[] = cappedRows.map((row) => {
        const title = stripMarkdownPreview(row.Title);
        const org = stripMarkdownPreview(row.CurrentOrganizationName);
        const email = stripMarkdownPreview(row.PrimaryEmail || row.Email);
        const phone = stripMarkdownPreview(row.PrimaryPhone || row.Phone);
        const subtitleParts = [title, org].filter(Boolean);
        const contactLine = email || phone || 'No primary contact';
        const status: mjBizAppsCommonPersonEntity['Status'] = row.Status ?? 'Active';
        return {
            ID: row.ID,
            DisplayName: buildPersonName(row),
            Subtitle: subtitleParts.join(' · ') || contactLine,
            ContactLine: contactLine,
            Status: status,
            Tone: resolvePersonTone(status),
            IconName: resolvePersonIcon(status),
            HasEmail: email.length > 0,
        };
    });

    const activeCount = visiblePeople.filter((p) => p.Status === 'Active').length;
    const reachableCount = visiblePeople.filter((p) => p.HasEmail).length;
    const totalShown = visiblePeople.length;

    return {
        HasLoadedOnce: Boolean(input.hasLoadedOnce),
        TotalShownCount: totalShown,
        ActiveCount: activeCount,
        ReachableCount: reachableCount,
        VisiblePeople: visiblePeople,
        HeaderBadgeText: totalShown > 0 ? `${totalShown} listed` : '0 listed',
        HeaderTone: totalShown > 0 ? 'info' : 'neutral',
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget rendering a bounded, searchable
 * directory slice of `MJ_BizApps_Common: People` via a single `RunView` (`ResultType: 'simple'`)
 * and `@memberjunction/ui-primitives-core/angular` primitives.
 */
@RegisterClass(BaseDashboardPart, COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-people-directory-widget',
    templateUrl: './common-people-directory-widget.component.html',
    styleUrls: ['./common-people-directory-widget.component.css'],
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
export class CommonPeopleDirectoryWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonPeopleDirectoryWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA;

    @Input() public MaxItems: number = DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS;
    @Input() public StatusFilter: PeopleDirectoryStatusFilter = 'Active';
    @Input() public ExtraFilter: string | null = null;

    public Summary: CommonPeopleDirectorySummary = BuildPeopleDirectorySummary({
        people: [],
        hasLoadedOnce: false,
    });

    public get EffectiveMaxItems(): number {
        return this.readSettingInt(
            'maxItems',
            DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
            this.MaxItems,
            1,
            MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
        );
    }

    public get EffectiveStatusFilter(): PeopleDirectoryStatusFilter {
        const raw = this.readSettingString('statusFilter', this.StatusFilter, 'Active');
        return raw === 'All' ? 'All' : 'Active';
    }

    public get EffectiveExtraFilter(): string | undefined {
        const customFilter = this.readSettingString('extraFilter', this.ExtraFilter, '');
        return BuildPeopleDirectoryExtraFilter(this.EffectiveStatusFilter, customFilter);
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

    public get ReachableCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ReachableCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnOpenPerson(personId: string): void {
        this.openEntityRecord(COMMON_ENTITIES.Person, personId);
    }

    public async loadContent(): Promise<void> {  // case-violation-ok-legacy-back-compat: Legacy public API (>14d) — preserved for backwards compatibility
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildPeopleDirectorySummary({
                people: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        if (!this.canReadEntity(provider, COMMON_ENTITIES.Person, effectiveUser)) {
            this.Summary = BuildPeopleDirectorySummary({
                people: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('You do not have permission to read People directory records.');
            return;
        }

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const maxItems = this.EffectiveMaxItems;
            const extraFilter = this.EffectiveExtraFilter;
            const params: RunViewParams = {
                EntityName: COMMON_ENTITIES.Person,
                Fields: [...PEOPLE_DIRECTORY_QUERY_FIELDS],
                OrderBy: PEOPLE_DIRECTORY_ORDER_BY,
                MaxRows: maxItems,
                ResultType: 'simple',
                CacheLocal: false,
                ...(extraFilter ? { ExtraFilter: extraFilter } : {}),
            };

            const rv = RunView.FromMetadataProvider(provider);
            const result = await rv.RunView<PeopleDirectoryWidgetRow>(params, effectiveUser);
            if (this.isDestroyed) return;

            if (!result.Success) {
                throw new Error(
                    result.ErrorMessage || 'People directory records could not be loaded.',
                );
            }

            const rows = Array.isArray(result.Results) ? result.Results : [];
            this.Summary = BuildPeopleDirectorySummary({
                people: rows,
                maxItems,
                hasLoadedOnce: true,
            });
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildPeopleDirectorySummary({
                people: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError(
                err instanceof Error ? err.message : 'Unable to load People directory.',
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
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonPeopleDirectoryWidget')`
 * stays live in client bundles.
 */
export function LoadCommonPeopleDirectoryWidget(): void {
    void CommonPeopleDirectoryWidgetComponent;
}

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
import { NotWithdrawnActivityFilter, type mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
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

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonActivitySummaryWidgetComponent}. */
export const COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS = 'CommonActivitySummaryWidget' as const;

/** Default lookback window (days) for activity KPI counts and preview list. */
export const DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS = 30;

/** Upper bound on configurable `windowDays`. */
export const MAX_ACTIVITY_SUMMARY_WINDOW_DAYS = 365;

/** Default number of preview activity rows rendered beneath the KPI tiles. */
export const DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS = 4;

/** Upper bound on configurable `maxItems` preview rows. */
export const MAX_ACTIVITY_SUMMARY_ITEMS_CAP = 10;

/** Supported surfaces declared for {@link CommonActivitySummaryWidgetComponent}. */
export const COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'mobile',
    'tray',
];

const BASE_ACTIVITY_SUMMARY_SURFACES: readonly CommonWidgetStandardSurface[] = [
    'home',
    'dashboard',
    'tray',
];

/** Narrow projected row for `MJ_BizApps_Common: Activities` (`ResultType: 'simple'`). */
export type ActivitySummaryPreviewRow = Pick<
    mjBizAppsCommonActivityEntity,
    'ID' | 'Title' | 'ActivityType' | 'Direction' | 'Status'
> & {
    StartedAt?: mjBizAppsCommonActivityEntity['StartedAt'] | string | null;
};

/** Explicit `Fields` projection requested for the bounded activity preview leg. */
export const ACTIVITY_SUMMARY_QUERY_FIELDS: ReadonlyArray<keyof ActivitySummaryPreviewRow> = [
    'ID',
    'Title',
    'ActivityType',
    'Direction',
    'Status',
    'StartedAt',
];

/** One preview row rendered inside {@link CommonActivitySummaryWidgetComponent}. */
export interface CommonActivitySummaryItem {
    readonly ID: string;
    readonly Title: string;
    readonly Subtitle: string;
    readonly BadgeLabel: string;
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly RelativeTimeLabel: string;
}

/** Input accepted by {@link BuildActivitySummaryModel}. */
export interface ActivitySummaryComputationInput {
    readonly totalCount: number;
    readonly inboundCount: number;
    readonly outboundCount: number;
    readonly scheduledCount: number;
    readonly previewRows: readonly ActivitySummaryPreviewRow[];
    readonly windowDays?: number;
    readonly maxItems?: number;
    readonly hasLoadedOnce?: boolean;
    readonly nowMs?: number;
}

/** Deterministic view model rendered by {@link CommonActivitySummaryWidgetComponent}. */
export interface CommonActivitySummaryModel {
    readonly HasLoadedOnce: boolean;
    readonly WindowDays: number;
    readonly TotalCount: number;
    readonly InboundCount: number;
    readonly OutboundCount: number;
    readonly ScheduledCount: number;
    readonly PreviewItems: readonly CommonActivitySummaryItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const ACTIVITY_SUMMARY_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common Activity Summary Settings',
    properties: {
        windowDays: {
            type: 'integer',
            title: 'Window (days)',
            description: 'Number of days included in the activity KPI counts.',
            minimum: 1,
            maximum: MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
            default: DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
        },
        maxItems: {
            type: 'integer',
            title: 'Maximum preview items',
            description: 'Maximum number of recent activities shown beneath the KPIs.',
            minimum: 1,
            maximum: MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
            default: DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
        },
    },
    additionalProperties: false,
};

const BASE_ACTIVITY_SUMMARY_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    {
        Name: COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
        Title: 'Common Activity Summary',
        Description:
            'Activity volume, direction breakdown, and scheduled interactions for a selected time window.',
        Icon: 'fa-solid fa-bolt',
        SupportedSurfaces: BASE_ACTIVITY_SUMMARY_SURFACES,
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [
            {
                name: 'windowDays',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
                description: 'Lookback window in days for the activity counts.',
            },
            {
                name: 'maxItems',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
                description: 'Maximum number of preview rows displayed.',
            },
        ],
        SettingsSchema: ACTIVITY_SUMMARY_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonActivitySummaryWidgetComponent}. */
export const COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_ACTIVITY_SUMMARY_DISCOVERY,
    SupportedSurfaces: COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES,
    id: COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    title: 'Common Activity Summary',
    description:
        'Activity volume, direction breakdown, and scheduled interactions for a selected time window.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-bolt',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    supportedSurfaces: COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

/**
 * Builds the `ExtraFilter` clause scoping `MJ_BizApps_Common: Activities` to the active lookback
 * window (`IX_Activity_StartedAt`) while excluding withdrawn records.
 */
export function BuildActivitySummaryWindowFilter(
    windowDays: number,
    nowMs: number = Date.now(),
): string {
    const safeDays = clampBoundedInteger(
        windowDays,
        DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
        1,
        MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
    );
    const cutoff = new Date(nowMs - safeDays * 86_400_000);
    const isoDate = cutoff.toISOString().slice(0, 10);
    return `${NotWithdrawnActivityFilter()} AND StartedAt >= '${isoDate}'`;
}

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

function resolveActivityIcon(
    status: mjBizAppsCommonActivityEntity['Status'],
): CommonPrimitiveIconName {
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

/**
 * Pure builder converting batched `count_only` figures and bounded preview rows into a
 * deterministic widget view model.
 */
export function BuildActivitySummaryModel(
    input: ActivitySummaryComputationInput,
): CommonActivitySummaryModel {
    const nowMs = input.nowMs ?? Date.now();
    const windowDays = clampBoundedInteger(
        input.windowDays,
        DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
        1,
        MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
    );
    const maxItems = clampBoundedInteger(
        input.maxItems,
        DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
        1,
        MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
    );

    const previewItems: CommonActivitySummaryItem[] = input.previewRows
        .slice(0, maxItems)
        .map((row) => {
            const typeLabel = stripMarkdownPreview(row.ActivityType) || 'Activity';
            const dirLabel = stripMarkdownPreview(row.Direction);
            const ts = parseTimestampMs(row.StartedAt);
            return {
                ID: row.ID,
                Title: stripMarkdownPreview(row.Title) || typeLabel,
                Subtitle: [typeLabel, dirLabel].filter(Boolean).join(' · ') || 'Common Activity',
                BadgeLabel: row.Status || 'Logged',
                Tone: resolveActivityTone(row.Status),
                IconName: resolveActivityIcon(row.Status),
                RelativeTimeLabel: formatRelativeTime(ts, nowMs),
            };
        });

    const totalCount = Math.max(0, Math.floor(input.totalCount));
    const inboundCount = Math.max(0, Math.floor(input.inboundCount));
    const outboundCount = Math.max(0, Math.floor(input.outboundCount));
    const scheduledCount = Math.max(0, Math.floor(input.scheduledCount));

    return {
        HasLoadedOnce: Boolean(input.hasLoadedOnce),
        WindowDays: windowDays,
        TotalCount: totalCount,
        InboundCount: inboundCount,
        OutboundCount: outboundCount,
        ScheduledCount: scheduledCount,
        PreviewItems: previewItems,
        HeaderBadgeText: `${totalCount} in ${windowDays}d`,
        HeaderTone: totalCount > 0 ? 'info' : 'neutral',
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget rendering exact window-scoped
 * activity counts and recent activity preview rows in a single batched `RunViews` call.
 */
@RegisterClass(BaseDashboardPart, COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-activity-summary-widget',
    templateUrl: './common-activity-summary-widget.component.html',
    styleUrls: ['./common-activity-summary-widget.component.css'],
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
export class CommonActivitySummaryWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonActivitySummaryWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA;

    @Input() public WindowDays: number = DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS;
    @Input() public MaxItems: number = DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS;

    public Summary: CommonActivitySummaryModel = BuildActivitySummaryModel({
        totalCount: 0,
        inboundCount: 0,
        outboundCount: 0,
        scheduledCount: 0,
        previewRows: [],
        hasLoadedOnce: false,
    });

    public get EffectiveWindowDays(): number {
        return this.readSettingInt(
            'windowDays',
            DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
            this.WindowDays,
            1,
            MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
        );
    }

    public get EffectiveMaxItems(): number {
        return this.readSettingInt(
            'maxItems',
            DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
            this.MaxItems,
            1,
            MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
        );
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
        return this.Summary.TotalCount;
    }

    public get OutboundCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.OutboundCount;
    }

    public get ScheduledCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ScheduledCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnOpenActivity(activityId: string): void {
        this.openEntityRecord(COMMON_ENTITIES.Activity, activityId);
    }

    public async loadContent(): Promise<void> {
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildActivitySummaryModel({
                totalCount: 0,
                inboundCount: 0,
                outboundCount: 0,
                scheduledCount: 0,
                previewRows: [],
                windowDays: this.EffectiveWindowDays,
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        if (!this.canReadEntity(provider, COMMON_ENTITIES.Activity, effectiveUser)) {
            this.Summary = BuildActivitySummaryModel({
                totalCount: 0,
                inboundCount: 0,
                outboundCount: 0,
                scheduledCount: 0,
                previewRows: [],
                windowDays: this.EffectiveWindowDays,
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('You do not have permission to read Activity summary records.');
            return;
        }

        const windowDays = this.EffectiveWindowDays;
        const maxItems = this.EffectiveMaxItems;
        const baseFilter = BuildActivitySummaryWindowFilter(windowDays);

        const batch: RunViewParams[] = [
            {
                EntityName: COMMON_ENTITIES.Activity,
                ExtraFilter: baseFilter,
                ResultType: 'count_only',
                CacheLocal: false,
            },
            {
                EntityName: COMMON_ENTITIES.Activity,
                ExtraFilter: `${baseFilter} AND Direction = 'Inbound'`,
                ResultType: 'count_only',
                CacheLocal: false,
            },
            {
                EntityName: COMMON_ENTITIES.Activity,
                ExtraFilter: `${baseFilter} AND Direction = 'Outbound'`,
                ResultType: 'count_only',
                CacheLocal: false,
            },
            {
                EntityName: COMMON_ENTITIES.Activity,
                ExtraFilter: `${baseFilter} AND Status = 'Scheduled'`,
                ResultType: 'count_only',
                CacheLocal: false,
            },
            {
                EntityName: COMMON_ENTITIES.Activity,
                Fields: [...ACTIVITY_SUMMARY_QUERY_FIELDS],
                ExtraFilter: baseFilter,
                OrderBy: 'StartedAt DESC, ID ASC',
                MaxRows: maxItems,
                SkipTotalRowCount: true,
                ResultType: 'simple',
                CacheLocal: false,
            },
        ];

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const rv = RunView.FromMetadataProvider(provider);
            const results = await rv.RunViews(batch, effectiveUser);
            if (this.isDestroyed) return;

            if (!Array.isArray(results) || results.length < 5) {
                throw new Error('Activity summary query returned incomplete results.');
            }

            const firstFailure = results.find((r) => !r.Success);
            if (firstFailure && results.every((r) => !r.Success)) {
                throw new Error(
                    firstFailure.ErrorMessage || 'Activity summary could not be loaded.',
                );
            }

            const previewRows = (
                results[4]?.Success && Array.isArray(results[4].Results) ? results[4].Results : []
            ) as ActivitySummaryPreviewRow[];

            this.Summary = BuildActivitySummaryModel({
                totalCount: results[0]?.Success ? (results[0].TotalRowCount ?? 0) : 0,
                inboundCount: results[1]?.Success ? (results[1].TotalRowCount ?? 0) : 0,
                outboundCount: results[2]?.Success ? (results[2].TotalRowCount ?? 0) : 0,
                scheduledCount: results[3]?.Success ? (results[3].TotalRowCount ?? 0) : 0,
                previewRows,
                windowDays,
                maxItems,
                hasLoadedOnce: true,
            });
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildActivitySummaryModel({
                totalCount: 0,
                inboundCount: 0,
                outboundCount: 0,
                scheduledCount: 0,
                previewRows: [],
                windowDays,
                maxItems,
                hasLoadedOnce: true,
            });
            this.setError(
                err instanceof Error ? err.message : 'Unable to load Activity summary.',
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
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonActivitySummaryWidget')`
 * stays live in client bundles.
 */
export function LoadCommonActivitySummaryWidget(): void {
    void CommonActivitySummaryWidgetComponent;
}

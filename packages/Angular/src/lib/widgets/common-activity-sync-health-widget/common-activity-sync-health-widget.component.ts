import { ChangeDetectionStrategy, Component, Input } from '@angular/core';
import { RunView, type RunViewParams } from '@memberjunction/core';
import { NormalizeUUID, RegisterClass } from '@memberjunction/global';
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
    mjBizAppsCommonActivitySyncConnectionEntity,
    mjBizAppsCommonActivitySyncRunEntity,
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

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonActivitySyncHealthWidgetComponent}. */
export const COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS = 'CommonActivitySyncHealthWidget' as const;

/** Default maximum number of sync connections displayed inside the widget list. */
export const DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS = 6;

/** Upper bound on configurable `maxItems` per-placement setting and query `MaxRows`. */
export const MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP = 25;

/** Upper bound on recent run rows fetched to pair with visible connections. */
export const MAX_ACTIVITY_SYNC_RUNS_CAP = 50;

/** Supported surfaces declared for {@link CommonActivitySyncHealthWidgetComponent}. */
export const COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'mobile',
    'tray',
];

const BASE_ACTIVITY_SYNC_HEALTH_SURFACES: readonly CommonWidgetStandardSurface[] = [
    'home',
    'dashboard',
    'tray',
];

/** Narrow projected row for `MJ_BizApps_Common: Activity Sync Connections` (`ResultType: 'simple'`). */
export type ActivitySyncConnectionWidgetRow = Pick<
    mjBizAppsCommonActivitySyncConnectionEntity,
    | 'ID'
    | 'Name'
    | 'Status'
    | 'Direction'
    | 'Mailbox'
    | 'ActivitySyncProviderType'
    | 'Provider'
    | 'LastError'
> & {
    LastSyncAt?: mjBizAppsCommonActivitySyncConnectionEntity['LastSyncAt'] | string | null;
    LockedAt?: mjBizAppsCommonActivitySyncConnectionEntity['LockedAt'] | string | null;
    LockExpiresAt?: mjBizAppsCommonActivitySyncConnectionEntity['LockExpiresAt'] | string | null;
    __mj_UpdatedAt?: mjBizAppsCommonActivitySyncConnectionEntity['__mj_UpdatedAt'] | string | null;
};

/** Narrow projected row for `MJ_BizApps_Common: Activity Sync Runs` (`ResultType: 'simple'`). */
export type ActivitySyncRunWidgetRow = Pick<
    mjBizAppsCommonActivitySyncRunEntity,
    | 'ID'
    | 'ActivitySyncConnectionID'
    | 'ActivitySyncConnection'
    | 'Status'
    | 'TriggerType'
    | 'IsDryRun'
    | 'Fetched'
    | 'Included'
    | 'Failed'
    | 'ErrorMessage'
> & {
    StartedAt?: mjBizAppsCommonActivitySyncRunEntity['StartedAt'] | string | null;
    EndedAt?: mjBizAppsCommonActivitySyncRunEntity['EndedAt'] | string | null;
};

/** Explicit `Fields` projections requested in the single batched `RunViews` query. */
export const ACTIVITY_SYNC_HEALTH_QUERY_FIELDS = {
    Connection: [
        'ID',
        'Name',
        'Status',
        'Direction',
        'Mailbox',
        'ActivitySyncProviderType',
        'Provider',
        'LastSyncAt',
        'LastError',
        'LockedAt',
        'LockExpiresAt',
        '__mj_UpdatedAt',
    ] satisfies ReadonlyArray<keyof ActivitySyncConnectionWidgetRow>,
    Run: [
        'ID',
        'ActivitySyncConnectionID',
        'ActivitySyncConnection',
        'Status',
        'TriggerType',
        'IsDryRun',
        'StartedAt',
        'EndedAt',
        'Fetched',
        'Included',
        'Failed',
        'ErrorMessage',
    ] satisfies ReadonlyArray<keyof ActivitySyncRunWidgetRow>,
} as const;

/** Normalized row rendered inside {@link CommonActivitySyncHealthWidgetComponent}. */
export interface CommonActivitySyncConnectionItem {
    readonly ID: string;
    readonly Name: string;
    readonly Subtitle: string;
    readonly BadgeLabel: string;
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly RelativeTimeLabel: string;
    readonly Status: mjBizAppsCommonActivitySyncConnectionEntity['Status'];
    readonly HasError: boolean;
    readonly IsLocked: boolean;
    readonly LatestRunStatus: mjBizAppsCommonActivitySyncRunEntity['Status'] | null;
}

/** Input accepted by {@link BuildActivitySyncHealthSummary}. */
export interface ActivitySyncHealthComputationInput {
    readonly connections: readonly ActivitySyncConnectionWidgetRow[];
    readonly runs: readonly ActivitySyncRunWidgetRow[];
    readonly maxItems?: number;
    readonly hasLoadedOnce?: boolean;
    readonly nowMs?: number;
}

/** Deterministic view model rendered by {@link CommonActivitySyncHealthWidgetComponent}. */
export interface CommonActivitySyncHealthSummary {
    readonly HasLoadedOnce: boolean;
    readonly TotalCount: number;
    readonly ActiveCount: number;
    readonly ErrorCount: number;
    readonly PausedCount: number;
    readonly VisibleConnections: readonly CommonActivitySyncConnectionItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const ACTIVITY_SYNC_HEALTH_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common Activity Sync Health Settings',
    properties: {
        maxItems: {
            type: 'integer',
            title: 'Maximum connections shown',
            description: 'Maximum number of Activity Sync connections rendered.',
            minimum: 1,
            maximum: MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP,
            default: DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
        },
    },
    additionalProperties: false,
};

const BASE_ACTIVITY_SYNC_HEALTH_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    {
        Name: COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
        Title: 'Common Activity Sync Health',
        Description:
            'Live status of Activity Sync connections, latest run outcomes, and error alerts.',
        Icon: 'fa-solid fa-arrows-rotate',
        SupportedSurfaces: BASE_ACTIVITY_SYNC_HEALTH_SURFACES,
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [
            {
                name: 'maxItems',
                type: 'number',
                required: false,
                defaultValue: DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
                description: 'Maximum number of sync connections displayed.',
            },
        ],
        SettingsSchema: ACTIVITY_SYNC_HEALTH_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonActivitySyncHealthWidgetComponent}. */
export const COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_ACTIVITY_SYNC_HEALTH_DISCOVERY,
    SupportedSurfaces: COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES,
    id: COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    title: 'Common Activity Sync Health',
    description:
        'Live status of Activity Sync connections, latest run outcomes, and error alerts.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-arrows-rotate',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    supportedSurfaces: COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

function resolveConnectionTone(
    status: mjBizAppsCommonActivitySyncConnectionEntity['Status'],
    latestRunStatus: mjBizAppsCommonActivitySyncRunEntity['Status'] | null,
): CommonPrimitiveTone {
    if (status === 'Error' || latestRunStatus === 'Failed') {
        return 'error';
    }
    if (status === 'Paused') {
        return 'warning';
    }
    if (status === 'Disabled') {
        return 'neutral';
    }
    if (latestRunStatus === 'Running') {
        return 'info';
    }
    return 'success';
}

function resolveConnectionIcon(tone: CommonPrimitiveTone): CommonPrimitiveIconName {
    switch (tone) {
        case 'error':
        case 'warning':
            return 'alert-triangle';
        case 'info':
            return 'activity';
        case 'success':
            return 'check';
        default:
            return 'minus';
    }
}

function buildLatestRunByConnection(
    runs: readonly ActivitySyncRunWidgetRow[],
): Map<string, ActivitySyncRunWidgetRow> {
    const map = new Map<string, ActivitySyncRunWidgetRow>();
    for (const run of runs) {
        if (!run.ActivitySyncConnectionID) continue;
        const key = NormalizeUUID(run.ActivitySyncConnectionID);
        const existing = map.get(key);
        if (!existing) {
            map.set(key, run);
            continue;
        }
        const runTs = parseTimestampMs(run.StartedAt);
        const existingTs = parseTimestampMs(existing.StartedAt);
        if (runTs > existingTs) {
            map.set(key, run);
        }
    }
    return map;
}

function isConnectionLocked(row: ActivitySyncConnectionWidgetRow, nowMs: number): boolean {
    const lockedAtMs = parseTimestampMs(row.LockedAt);
    if (lockedAtMs <= 0) {
        return false;
    }
    const expiresAtMs = parseTimestampMs(row.LockExpiresAt);
    return expiresAtMs <= 0 || expiresAtMs > nowMs;
}

/**
 * Pure transformer combining Activity Sync connections with their latest run into a
 * deterministic health view model.
 */
export function BuildActivitySyncHealthSummary(
    input: ActivitySyncHealthComputationInput,
): CommonActivitySyncHealthSummary {
    const nowMs = input.nowMs ?? Date.now();
    const maxItems = clampBoundedInteger(
        input.maxItems,
        DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
        1,
        MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP,
    );

    const latestRuns = buildLatestRunByConnection(input.runs);
    const allItems: CommonActivitySyncConnectionItem[] = input.connections.map((conn) => {
        const latestRun = latestRuns.get(NormalizeUUID(conn.ID)) ?? null;
        const latestRunStatus = latestRun?.Status ?? null;
        const tone = resolveConnectionTone(conn.Status, latestRunStatus);
        const providerLabel = stripMarkdownPreview(conn.ActivitySyncProviderType || conn.Provider);
        const mailboxLabel = stripMarkdownPreview(conn.Mailbox);
        const locked = isConnectionLocked(conn, nowMs);
        const hasError = conn.Status === 'Error' || latestRunStatus === 'Failed';
        const ts =
            parseTimestampMs(latestRun?.EndedAt) ||
            parseTimestampMs(latestRun?.StartedAt) ||
            parseTimestampMs(conn.LastSyncAt) ||
            parseTimestampMs(conn.__mj_UpdatedAt);

        const subtitleParts: string[] = [];
        if (providerLabel) subtitleParts.push(providerLabel);
        if (mailboxLabel) subtitleParts.push(mailboxLabel);
        if (locked) subtitleParts.push('Syncing');
        if (hasError) {
            const errText = stripMarkdownPreview(conn.LastError || latestRun?.ErrorMessage);
            if (errText) subtitleParts.push(errText);
        } else if (latestRun && latestRun.Included > 0) {
            subtitleParts.push(`${latestRun.Included} synced`);
        }

        const badgeLabel =
            conn.Status === 'Error'
                ? 'Error'
                : latestRunStatus === 'Failed'
                  ? 'Run failed'
                  : latestRunStatus === 'Running'
                    ? 'Running'
                    : conn.Status;

        return {
            ID: conn.ID,
            Name: stripMarkdownPreview(conn.Name) || 'Unnamed Connection',
            Subtitle: subtitleParts.join(' · ') || conn.Direction || 'Sync connection',
            BadgeLabel: badgeLabel,
            Tone: tone,
            IconName: resolveConnectionIcon(tone),
            RelativeTimeLabel: ts > 0 ? formatRelativeTime(ts, nowMs) : 'Never',
            Status: conn.Status,
            HasError: hasError,
            IsLocked: locked,
            LatestRunStatus: latestRunStatus,
        };
    });

    const totalCount = allItems.length;
    const activeCount = allItems.filter((item) => item.Status === 'Active').length;
    const errorCount = allItems.filter((item) => item.HasError).length;
    const pausedCount = allItems.filter((item) => item.Status === 'Paused').length;

    const headerBadgeText =
        totalCount === 0
            ? 'No connections'
            : errorCount > 0
              ? `${errorCount} error${errorCount === 1 ? '' : 's'}`
              : pausedCount > 0
                ? `${pausedCount} paused`
                : 'Healthy';

    const headerTone: CommonPrimitiveTone =
        totalCount === 0
            ? 'neutral'
            : errorCount > 0
              ? 'error'
              : pausedCount > 0
                ? 'warning'
                : 'success';

    return {
        HasLoadedOnce: Boolean(input.hasLoadedOnce),
        TotalCount: totalCount,
        ActiveCount: activeCount,
        ErrorCount: errorCount,
        PausedCount: pausedCount,
        VisibleConnections: allItems.slice(0, maxItems),
        HeaderBadgeText: headerBadgeText,
        HeaderTone: headerTone,
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget displaying Activity Sync connection
 * status and latest run health via a single batched `RunViews` request.
 */
@RegisterClass(BaseDashboardPart, COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-activity-sync-health-widget',
    templateUrl: './common-activity-sync-health-widget.component.html',
    styleUrls: ['./common-activity-sync-health-widget.component.css'],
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
export class CommonActivitySyncHealthWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonActivitySyncHealthWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA;

    @Input() public MaxItems: number = DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS;

    public Summary: CommonActivitySyncHealthSummary = BuildActivitySyncHealthSummary({
        connections: [],
        runs: [],
        hasLoadedOnce: false,
    });

    public get EffectiveMaxItems(): number {
        return this.readSettingInt(
            'maxItems',
            DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
            this.MaxItems,
            1,
            MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP,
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

    public get ActiveCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ActiveCount;
    }

    public get ErrorCountDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ErrorCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnOpenConnection(connectionId: string): void {
        this.openEntityRecord(COMMON_ENTITIES.ActivitySyncConnection, connectionId);
    }

    public async loadContent(): Promise<void> {
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildActivitySyncHealthSummary({
                connections: [],
                runs: [],
                maxItems: this.EffectiveMaxItems,
                hasLoadedOnce: true,
            });
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        const maxItems = this.EffectiveMaxItems;
        const canReadConnections = this.canReadEntity(
            provider,
            COMMON_ENTITIES.ActivitySyncConnection,
            effectiveUser,
        );
        if (!canReadConnections) {
            this.Summary = BuildActivitySyncHealthSummary({
                connections: [],
                runs: [],
                maxItems,
                hasLoadedOnce: true,
            });
            this.setError('You do not have permission to read Activity Sync connections.');
            return;
        }

        const batch: RunViewParams[] = [
            {
                EntityName: COMMON_ENTITIES.ActivitySyncConnection,
                Fields: [...ACTIVITY_SYNC_HEALTH_QUERY_FIELDS.Connection],
                OrderBy: '__mj_UpdatedAt DESC',
                MaxRows: maxItems,
                ResultType: 'simple',
                CacheLocal: false,
            },
        ];

        const canReadRuns = this.canReadEntity(
            provider,
            COMMON_ENTITIES.ActivitySyncRun,
            effectiveUser,
        );
        if (canReadRuns) {
            batch.push({
                EntityName: COMMON_ENTITIES.ActivitySyncRun,
                Fields: [...ACTIVITY_SYNC_HEALTH_QUERY_FIELDS.Run],
                OrderBy: 'StartedAt DESC',
                MaxRows: Math.min(maxItems * 3, MAX_ACTIVITY_SYNC_RUNS_CAP),
                ResultType: 'simple',
                CacheLocal: false,
            });
        }

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const rv = RunView.FromMetadataProvider(provider);
            const results = await rv.RunViews(batch, effectiveUser);
            if (this.isDestroyed) return;

            const connectionRes = results?.[0];
            if (!connectionRes?.Success) {
                throw new Error(
                    connectionRes?.ErrorMessage ||
                        'Activity Sync connections could not be loaded.',
                );
            }

            const connections = (
                Array.isArray(connectionRes.Results) ? connectionRes.Results : []
            ) as ActivitySyncConnectionWidgetRow[];
            const runRes = canReadRuns ? results?.[1] : undefined;
            const runs = (
                runRes?.Success && Array.isArray(runRes.Results) ? runRes.Results : []
            ) as ActivitySyncRunWidgetRow[];

            this.Summary = BuildActivitySyncHealthSummary({
                connections,
                runs,
                maxItems,
                hasLoadedOnce: true,
            });
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildActivitySyncHealthSummary({
                connections: [],
                runs: [],
                maxItems,
                hasLoadedOnce: true,
            });
            this.setError(
                err instanceof Error
                    ? err.message
                    : 'Unable to load Activity Sync connection health.',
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
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonActivitySyncHealthWidget')`
 * stays live in client bundles.
 */
export function LoadCommonActivitySyncHealthWidget(): void {
    void CommonActivitySyncHealthWidgetComponent;
}

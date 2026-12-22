import {
    CommonActivitySummaryWidgetComponent,
    LoadCommonActivitySummaryWidget,
} from './common-activity-summary-widget/common-activity-summary-widget.component';
import {
    CommonActivitySyncHealthWidgetComponent,
    LoadCommonActivitySyncHealthWidget,
} from './common-activity-sync-health-widget/common-activity-sync-health-widget.component';
import {
    CommonDirectorySummaryWidgetComponent,
    LoadCommonDirectorySummaryWidget,
} from './common-directory-summary-widget/common-directory-summary-widget.component';
import {
    CommonOrganizationDirectoryWidgetComponent,
    LoadCommonOrganizationDirectoryWidget,
} from './common-organization-directory-widget/common-organization-directory-widget.component';
import {
    CommonPeopleDirectoryWidgetComponent,
    LoadCommonPeopleDirectoryWidget,
} from './common-people-directory-widget/common-people-directory-widget.component';
import {
    CommonRecentActivityWidgetComponent,
    LoadCommonRecentActivityWidget,
} from './common-recent-activity-widget/common-recent-activity-widget.component';

export {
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
    type CommonWidgetHostContext,
    type CommonWidgetHostProps,
    type CommonWidgetInvokeActionRequest,
    type CommonWidgetInvokeActionResult,
    type CommonWidgetJsonObject,
    type CommonWidgetJsonValue,
    type CommonWidgetNotifyRequest,
    type CommonWidgetOpenRecordRequest,
    type CommonWidgetSettingsSchema,
    type CommonWidgetSizeClass,
    type CommonWidgetStandardSizeClass,
    type CommonWidgetStandardSurface,
    type CommonWidgetSurface,
} from './common-widget-base';

export {
    BuildRecentActivitySummary,
    COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES,
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    COMMON_RECENT_ACTIVITY_WIDGET_METADATA,
    CommonRecentActivityWidgetComponent,
    DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
    LoadCommonRecentActivityWidget,
    MAX_RECENT_ACTIVITY_ITEMS_CAP,
    RECENT_ACTIVITY_QUERY_FIELDS,
    type CommonRecentActivityItem,
    type CommonRecentActivitySummary,
    type RecentActivityComputationInput,
    type RecentActivityEntityScope,
    type RecentActivityRecordKind,
    type RecentActivityRecordRow,
    type RecentOrganizationRecordRow,
    type RecentPersonRecordRow,
    type RecentRelationshipRecordRow,
} from './common-recent-activity-widget/common-recent-activity-widget.component';

export {
    BuildPeopleDirectoryExtraFilter,
    BuildPeopleDirectorySummary,
    COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA,
    CommonPeopleDirectoryWidgetComponent,
    DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
    LoadCommonPeopleDirectoryWidget,
    MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
    PEOPLE_DIRECTORY_ORDER_BY,
    PEOPLE_DIRECTORY_QUERY_FIELDS,
    type CommonPeopleDirectoryItem,
    type CommonPeopleDirectorySummary,
    type PeopleDirectoryComputationInput,
    type PeopleDirectoryStatusFilter,
    type PeopleDirectoryWidgetRow,
} from './common-people-directory-widget/common-people-directory-widget.component';

export {
    BuildDirectorySummaryModel,
    COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA,
    CommonDirectorySummaryWidgetComponent,
    DIRECTORY_SUMMARY_QUERY_CATEGORY,
    DIRECTORY_SUMMARY_QUERY_NAME,
    LoadCommonDirectorySummaryWidget,
    type CommonDirectorySummaryModel,
    type CommonDirectorySummaryRowItem,
    type DirectorySummaryQueryRow,
} from './common-directory-summary-widget/common-directory-summary-widget.component';

export {
    BuildOrganizationDirectoryExtraFilter,
    BuildOrganizationDirectorySummary,
    COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA,
    CommonOrganizationDirectoryWidgetComponent,
    DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
    LoadCommonOrganizationDirectoryWidget,
    MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
    ORGANIZATION_DIRECTORY_ORDER_BY,
    ORGANIZATION_DIRECTORY_QUERY_FIELDS,
    type CommonOrganizationDirectoryItem,
    type CommonOrganizationDirectorySummary,
    type OrganizationDirectoryComputationInput,
    type OrganizationDirectoryStatusFilter,
    type OrganizationDirectoryWidgetRow,
} from './common-organization-directory-widget/common-organization-directory-widget.component';

export {
    ACTIVITY_SUMMARY_QUERY_FIELDS,
    BuildActivitySummaryModel,
    BuildActivitySummaryWindowFilter,
    COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA,
    CommonActivitySummaryWidgetComponent,
    DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
    DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
    LoadCommonActivitySummaryWidget,
    MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
    MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
    type ActivitySummaryComputationInput,
    type ActivitySummaryPreviewRow,
    type CommonActivitySummaryItem,
    type CommonActivitySummaryModel,
} from './common-activity-summary-widget/common-activity-summary-widget.component';

export {
    ACTIVITY_SYNC_HEALTH_QUERY_FIELDS,
    BuildActivitySyncHealthSummary,
    COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA,
    CommonActivitySyncHealthWidgetComponent,
    DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
    LoadCommonActivitySyncHealthWidget,
    MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP,
    MAX_ACTIVITY_SYNC_RUNS_CAP,
    type ActivitySyncConnectionWidgetRow,
    type ActivitySyncHealthComputationInput,
    type ActivitySyncRunWidgetRow,
    type CommonActivitySyncConnectionItem,
    type CommonActivitySyncHealthSummary,
} from './common-activity-sync-health-widget/common-activity-sync-health-widget.component';

/**
 * Tree-shaking retention helper invoked by `LoadBizAppsCommonClient()` so all
 * pluggable compiled Angular widgets remain registered in `MJGlobal.Instance.ClassFactory`.
 */
export function LoadCommonPluggableWidgets(): void {
    void CommonRecentActivityWidgetComponent;
    void CommonPeopleDirectoryWidgetComponent;
    void CommonDirectorySummaryWidgetComponent;
    void CommonOrganizationDirectoryWidgetComponent;
    void CommonActivitySummaryWidgetComponent;
    void CommonActivitySyncHealthWidgetComponent;
    LoadCommonRecentActivityWidget();
    LoadCommonPeopleDirectoryWidget();
    LoadCommonDirectorySummaryWidget();
    LoadCommonOrganizationDirectoryWidget();
    LoadCommonActivitySummaryWidget();
    LoadCommonActivitySyncHealthWidget();
}

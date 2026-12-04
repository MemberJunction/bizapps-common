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

/**
 * Tree-shaking retention helper invoked by `LoadBizAppsCommonClient()` so both
 * pluggable compiled Angular widgets remain registered in `MJGlobal.Instance.ClassFactory`.
 */
export function LoadCommonPluggableWidgets(): void {
    void CommonRecentActivityWidgetComponent;
    void CommonPeopleDirectoryWidgetComponent;
    LoadCommonRecentActivityWidget();
    LoadCommonPeopleDirectoryWidget();
}

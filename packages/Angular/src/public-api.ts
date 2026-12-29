/**
 * BizApps Common Angular Bootstrap
 *
 * Client-side bootstrap package for the BizApps Common Open App.
 * Imports all entity classes and form components to ensure @RegisterClass
 * decorators fire and components are available to MJ's class factory.
 */

// Import entity package to trigger @RegisterClass decorators for entity subclasses
import '@mj-biz-apps/common-entities';

import { GeneratedFormsModule } from './lib/generated/generated-forms.module';
import { CustomFormsModule } from './lib/custom/custom-forms.module';

// Import class registrations manifest
import { CLASS_REGISTRATIONS } from './lib/generated/class-registrations-manifest';

// Re-export for consumers
export { CLASS_REGISTRATIONS } from './lib/generated/class-registrations-manifest';
export { GeneratedFormsModule, CustomFormsModule };
export { mjBizAppsCommonAddressLinkFormComponent } from './lib/generated/Entities/mjBizAppsCommonAddressLink/mjbizappscommonaddresslink.form.component';

// Reusable UI components
export { AddressEditorComponent } from './lib/components/address-editor/address-editor.component';
export { ContactMethodListComponent } from './lib/components/contact-method-list/contact-method-list.component';
export { RelationshipListComponent } from './lib/components/relationship-list/relationship-list.component';
export { OrgHierarchyTreeComponent, OrgTreeNode } from './lib/components/org-hierarchy-tree/org-hierarchy-tree.component';
export { CommonRelationshipGraphComponent } from './lib/components/relationship-graph/common-relationship-graph.component';
export { StatTileComponent, type StatTileTone } from './lib/components/stat-tile/stat-tile.component';
export { StatRowComponent } from './lib/components/stat-tile/stat-row.component';
export { PartyFieldComponent, type PartyOption, type PartySearchError } from './lib/components/party-field/party-field.component';
export {
    PARTY_LOOKUP_QUERIES,
    PartyLookupParamsFor,
    type PartyKind,
    type PartyLookupParams,
} from './lib/components/party-field/party-lookup-term';
export { RelatedChipsComponent } from './lib/components/related-chips/related-chips.component';

// Dashboard filter bar: period + company, plus the pure period and ID-list rules it applies.
export { DashboardFilterBarComponent } from './lib/components/dashboard-filter-bar/dashboard-filter-bar.component';
export {
    BusinessToday,
    CALENDAR_YEAR_START,
    DEFAULT_PERIOD,
    DayLabel,
    DescribeFiscalBasis,
    FiscalQuarterOf,
    FiscalYearOf,
    FormatWindow,
    IsoDay,
    MonthDayLabel,
    MonthDayText,
    PENDING_FISCAL_BASIS,
    PERIOD_OPTIONS,
    PeriodKeyOf,
    PeriodParameters,
    PeriodPhrase,
    PeriodSqlFilter,
    ResolveFiscalYearStart,
    ResolvePeriod,
    WithinWindow,
    type CustomRange,
    type FiscalBasis,
    type FiscalYearStart,
    type FiscalYearStartResolution,
    type PeriodKey,
    type PeriodWindow,
} from './lib/components/dashboard-filter-bar/dashboard-period';
export {
    DEFAULT_PERIOD_STATE,
    NormalizePeriodState,
    PERIOD_PARAM,
    ParsePeriodParams,
    ParsePeriodStateJSON,
    PeriodStateParams,
    PeriodWindowOf,
    SamePeriodState,
    type DashboardPeriodState,
} from './lib/components/dashboard-filter-bar/dashboard-period-state';
export {
    CleanIDs,
    HasID,
    SameIDs,
    SelectionLabel,
    SortedOptions,
    ToggleID,
    type FilterOption,
} from './lib/components/dashboard-filter-bar/dashboard-id-lists';
export {
    FilterForRelatedLink,
    LabelForRelatedLink,
    PrimaryKeyFieldFor,
    RelatedChipNavigation,
    ResolveRelatedChip,
    ResolveRelatedChips,
    type BizAppsRelatedLink,
    type RelatedChipClick,
    type RelatedLinkBatchReader,
    type RelatedLinkEntity,
    type RelatedLinkReadParams,
    type RelatedLinkReadResult,
    type RelatedLinkReader,
    type ResolvedRelatedChip,
} from './lib/components/related-chips/related-links';
export { PersonIdentityComponent } from './lib/components/identity-header/person-identity.component';
export { PersonJobFunctionsComponent } from './lib/components/person-job-functions/person-job-functions.component';
export { PersonJobFunctionsPanel } from './lib/custom/panels/person-job-functions.panel';
export { CompanySenderIdentitiesComponent } from './lib/components/company-sender-identities/company-sender-identities.component';
export { CompanySenderIdentitiesPanel } from './lib/custom/panels/company-sender-identities.panel';
export { OrganizationIdentityComponent } from './lib/components/identity-header/organization-identity.component';
export { ActivityIdentityComponent } from './lib/components/identity-header/activity-identity.component';
export { ActivityArtifactBadgeComponent } from './lib/components/activity-artifact-badge/activity-artifact-badge.component';
export { ActivityArtifactSectionComponent } from './lib/components/activity-artifact-section/activity-artifact-section.component';
export {
    ActivityComposerComponent,
    type ActivityComposerSavedEvent,
    type QuickActivityTypeOption,
} from './lib/components/activity-composer/activity-composer.component';
export {
    MJ_ARTIFACT_ENTITIES,
    ARTIFACT_BADGE_FIELDS,
    ARTIFACT_PICKER_FIELDS,
    StripActivityMarkdownExcerpt,
    CollectDistinctValidArtifactIDs,
    LoadActivityArtifactsByIDs,
    ResolveActivityArtifactBadge,
    SearchLinkableArtifacts,
    SaveQuickActivity,
    LinkExistingArtifactToActivity,
    UnlinkArtifactFromActivity,
    ExpandActivityToArtifact,
    OpenLinkedArtifact,
    type ActivityArtifactSummary,
    type ActivityArtifactBadgeState,
    type ActivityQuickCaptureInput,
    type ActivityQuickCaptureResult,
    type ActivityArtifactActionResult,
    type ExpandActivityToArtifactOptions,
} from './lib/data/activity-artifact';
export { ActivityTypeHierarchyPanel } from './lib/custom/panels/activity-type-hierarchy.panel';
export { ActivityHierarchyPanel } from './lib/custom/panels/activity-hierarchy.panel';
export { ActivityHeaderPanel } from './lib/custom/panels/activity-header.panel';
export { ActivityLinksPanel } from './lib/custom/panels/activity-links.panel';
export { ActivityFilesPanel } from './lib/custom/panels/activity-files.panel';
export { ActivityContentPanel } from './lib/custom/panels/activity-content.panel';
export { OrganizationStaffPanel } from './lib/custom/panels/organization-staff.panel';
export {
    OrganizationStaffContributor,
    DiscoverOrganizationStaffContributors,
    RunStaffContributors,
    LoadOrganizationStaff,
    CommonStaffFigures,
    type OrganizationStaffMember,
    type OrganizationStaffRequest,
    type StaffFigure,
    type StaffColumn,
    type StaffCell,
    type StaffContribution,
    type StaffContributorResult,
} from './lib/data/organization-staff';

// Directory dashboard + People / Organizations lists / Graph / Activities (Explorer Custom nav)
import './lib/sections/common-sections.component';
import { LoadCommonSectionResources } from './lib/sections/common-sections.component';
import { LoadPartyLookupStrategies } from './lib/data/party-lookup-strategy';
import { LoadCommonPluggableWidgets } from './lib/widgets';
export {
    LoadCommonSectionResources,
    CommonDirectoryResource,
    CommonPeopleResource,
    CommonOrganizationsResource,
    CommonRelationshipGraphResource,
    CommonActivitiesResource
} from './lib/sections/common-sections.component';
export {
    ACTIVITY_SUMMARY_QUERY_FIELDS,
    ACTIVITY_SYNC_HEALTH_QUERY_FIELDS,
    BaseCommonWidgetComponent,
    BuildActivitySummaryModel,
    BuildActivitySummaryWindowFilter,
    BuildActivitySyncHealthSummary,
    BuildDirectorySummaryModel,
    BuildOrganizationDirectoryExtraFilter,
    BuildOrganizationDirectorySummary,
    BuildPeopleDirectoryExtraFilter,
    BuildPeopleDirectorySummary,
    BuildRecentActivitySummary,
    COMMON_ACTIVITY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SUMMARY_WIDGET_CLASS,
    COMMON_ACTIVITY_SUMMARY_WIDGET_METADATA,
    COMMON_ACTIVITY_SYNC_HEALTH_SUPPORTED_SURFACES,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_CLASS,
    COMMON_ACTIVITY_SYNC_HEALTH_WIDGET_METADATA,
    COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES,
    COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA,
    COMMON_ORGANIZATION_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_CLASS,
    COMMON_ORGANIZATION_DIRECTORY_WIDGET_METADATA,
    COMMON_PEOPLE_DIRECTORY_SUPPORTED_SURFACES,
    COMMON_PEOPLE_DIRECTORY_WIDGET_CLASS,
    COMMON_PEOPLE_DIRECTORY_WIDGET_METADATA,
    COMMON_RECENT_ACTIVITY_SUPPORTED_SURFACES,
    COMMON_RECENT_ACTIVITY_WIDGET_CLASS,
    COMMON_RECENT_ACTIVITY_WIDGET_METADATA,
    COMMON_WIDGET_CATEGORY,
    COMMON_WIDGET_SOURCE_APP,
    CommonActivitySummaryWidgetComponent,
    CommonActivitySyncHealthWidgetComponent,
    CommonDirectorySummaryWidgetComponent,
    CommonOrganizationDirectoryWidgetComponent,
    CommonPeopleDirectoryWidgetComponent,
    CommonRecentActivityWidgetComponent,
    DEFAULT_ACTIVITY_SUMMARY_MAX_ITEMS,
    DEFAULT_ACTIVITY_SUMMARY_WINDOW_DAYS,
    DEFAULT_ACTIVITY_SYNC_HEALTH_MAX_ITEMS,
    DEFAULT_ORGANIZATION_DIRECTORY_MAX_ITEMS,
    DEFAULT_PEOPLE_DIRECTORY_MAX_ITEMS,
    DEFAULT_RECENT_ACTIVITY_MAX_ITEMS,
    DIRECTORY_SUMMARY_QUERY_CATEGORY,
    DIRECTORY_SUMMARY_QUERY_NAME,
    LoadCommonActivitySummaryWidget,
    LoadCommonActivitySyncHealthWidget,
    LoadCommonDirectorySummaryWidget,
    LoadCommonOrganizationDirectoryWidget,
    LoadCommonPeopleDirectoryWidget,
    LoadCommonPluggableWidgets,
    LoadCommonRecentActivityWidget,
    MAX_ACTIVITY_SUMMARY_ITEMS_CAP,
    MAX_ACTIVITY_SUMMARY_WINDOW_DAYS,
    MAX_ACTIVITY_SYNC_HEALTH_ITEMS_CAP,
    MAX_ACTIVITY_SYNC_RUNS_CAP,
    MAX_ORGANIZATION_DIRECTORY_ITEMS_CAP,
    MAX_PEOPLE_DIRECTORY_ITEMS_CAP,
    MAX_RECENT_ACTIVITY_ITEMS_CAP,
    ORGANIZATION_DIRECTORY_ORDER_BY,
    ORGANIZATION_DIRECTORY_QUERY_FIELDS,
    PEOPLE_DIRECTORY_ORDER_BY,
    PEOPLE_DIRECTORY_QUERY_FIELDS,
    RECENT_ACTIVITY_QUERY_FIELDS,
    type ActivitySummaryComputationInput,
    type ActivitySummaryPreviewRow,
    type ActivitySyncConnectionWidgetRow,
    type ActivitySyncHealthComputationInput,
    type ActivitySyncRunWidgetRow,
    type CommonActivitySummaryItem,
    type CommonActivitySummaryModel,
    type CommonActivitySyncConnectionItem,
    type CommonActivitySyncHealthSummary,
    type CommonDirectorySummaryModel,
    type CommonDirectorySummaryRowItem,
    type CommonOrganizationDirectoryItem,
    type CommonOrganizationDirectorySummary,
    type CommonPeopleDirectoryItem,
    type CommonPeopleDirectorySummary,
    type CommonPrimitiveIconName,
    type CommonPrimitiveTone,
    type CommonRecentActivityItem,
    type CommonRecentActivitySummary,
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
    type DirectorySummaryQueryRow,
    type OrganizationDirectoryComputationInput,
    type OrganizationDirectoryStatusFilter,
    type OrganizationDirectoryWidgetRow,
    type PeopleDirectoryComputationInput,
    type PeopleDirectoryStatusFilter,
    type PeopleDirectoryWidgetRow,
    type RecentActivityComputationInput,
    type RecentActivityEntityScope,
    type RecentActivityRecordKind,
    type RecentActivityRecordRow,
    type RecentOrganizationRecordRow,
    type RecentPersonRecordRow,
    type RecentRelationshipRecordRow,
} from './lib/widgets';
export { CommonDashboardPageComponent } from './lib/pages/common-dashboard.page';
export { CommonPeoplePageComponent } from './lib/pages/people-list.page';
export { CommonOrganizationsPageComponent } from './lib/pages/organizations-list.page';
export { CommonActivitiesPageComponent } from './lib/pages/activities-dashboard.page';

// Party pickers. The Party Signals contract itself lives in @mj-biz-apps/common-entities; these are
// the client-side reader, the per-instance settings, and the selling-company field.
export { PartySignalStore } from './lib/data/party-signal-store';
export {
    PartyLookupStrategy,
    OrganizationLookupStrategy,
    PersonLookupStrategy,
    LoadPartyLookupStrategies,
} from './lib/data/party-lookup-strategy';
export { RankPartyMatches, type RosterLookup } from './lib/data/rank-party-matches';
export { CommonSettings, COMMON_SETTING } from './lib/data/common-settings';
export { SellingCompanyFieldComponent } from './lib/components/selling-company-field/selling-company-field.component';
export { SellingCompanyConfirm } from './lib/components/selling-company-field/selling-company-confirm';
export {
    COMMON_ANGULAR_LIMITS_CONFIG,
    COMMON_ANGULAR_LIMITS_BOUNDS,
    DEFAULT_COMMON_ANGULAR_LIMITS,
    RegisterCommonAngularLimits,
    ResetCommonAngularLimits,
    GetRegisteredCommonAngularLimits,
    ResolveCommonAngularLimits,
    ResolveCommonAngularLimitsWithProvenance,
    type CommonAngularLimitBounds,
    type CommonAngularRunawayGuardsConfig,
    type CommonAngularResourceGuardsConfig,
    type CommonAngularTuningConfig,
    type CommonAngularUxConfig,
    type CommonAngularLimitsConfig,
    type CommonAngularLimitsOverride,
    type CommonAngularLimitKeyPath,
    type CommonAngularLimitsSourceTier,
    type CommonAngularLimitProvenance,
    type CommonAngularLimitsResolutionResult,
} from './lib/config/limits.config';

/**
 * Bootstrap function called during MJExplorer initialization.
 * Static imports above handle all registration.
 */
export function LoadBizAppsCommonClient(): void {
    void CLASS_REGISTRATIONS;
    void GeneratedFormsModule;
    void CustomFormsModule;
    LoadCommonSectionResources();
    // Registers the party picker against Organizations and People, so every foreign key pointing
    // at either one offers customers first without the consuming app knowing this exists.
    LoadPartyLookupStrategies();
    LoadCommonPluggableWidgets();
}

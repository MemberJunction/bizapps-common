import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RunQuery } from '@memberjunction/core';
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
import { COMMON_ENTITIES } from '../../data/entity-names';
import {
    BaseCommonWidgetComponent,
    COMMON_WIDGET_CATEGORY,
    COMMON_WIDGET_SOURCE_APP,
    type CommonPrimitiveIconName,
    type CommonPrimitiveTone,
    type CommonWidgetDiscoveryMetadata,
    type CommonWidgetSettingsSchema,
    type CommonWidgetSurface,
} from '../common-widget-base';

/** Registered `BaseDashboardPart` ClassFactory key for {@link CommonDirectorySummaryWidgetComponent}. */
export const COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS = 'CommonDirectorySummaryWidget' as const;

/** Saved query executed by {@link CommonDirectorySummaryWidgetComponent}. */
export const DIRECTORY_SUMMARY_QUERY_NAME = 'Common: Directory Dashboard Summary' as const;

/** Category path for {@link DIRECTORY_SUMMARY_QUERY_NAME}. */
export const DIRECTORY_SUMMARY_QUERY_CATEGORY = 'Common' as const;

/** Supported surfaces declared for {@link CommonDirectorySummaryWidgetComponent}. */
export const COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES: readonly CommonWidgetSurface[] = [
    'home',
    'dashboard',
    'desktop-widget',
];

/** Scalar row returned by `Common: Directory Dashboard Summary`. */
export interface DirectorySummaryQueryRow {
    TotalPeople?: number | string | null;
    ActivePeople?: number | string | null;
    PeopleMissingEmail?: number | string | null;
    PeopleMissingOrganization?: number | string | null;
    AttentionEmailPersonID?: string | null;
    AttentionEmailName?: string | null;
    AttentionEmailOrg?: string | null;
    TotalOrganizations?: number | string | null;
    ActiveOrganizations?: number | string | null;
    OrganizationsMissingType?: number | string | null;
    OrganizationsMissingWebsite?: number | string | null;
    AttentionTypeOrgID?: string | null;
    AttentionTypeOrgName?: string | null;
    AttentionTypeWebsite?: string | null;
    OrgTypeMixJson?: string | null;
    RelationshipCount?: number | string | null;
}

/** One data-completeness row rendered inside {@link CommonDirectorySummaryWidgetComponent}. */
export interface CommonDirectorySummaryRowItem {
    readonly TrackKey: string;
    readonly Title: string;
    readonly Subtitle: string;
    readonly BadgeLabel: string;
    readonly Tone: CommonPrimitiveTone;
    readonly IconName: CommonPrimitiveIconName;
    readonly EntityName: string | null;
    readonly RecordID: string | null;
}

/** Deterministic view model rendered by {@link CommonDirectorySummaryWidgetComponent}. */
export interface CommonDirectorySummaryModel {
    readonly HasLoadedOnce: boolean;
    readonly ActivePeopleCount: number;
    readonly TotalPeopleCount: number;
    readonly ActiveOrganizationCount: number;
    readonly TotalOrganizationCount: number;
    readonly RelationshipCount: number;
    readonly TotalGapCount: number;
    readonly TopOrgTypeLabel: string | null;
    readonly Rows: readonly CommonDirectorySummaryRowItem[];
    readonly HeaderBadgeText: string;
    readonly HeaderTone: CommonPrimitiveTone;
}

const DIRECTORY_SUMMARY_SETTINGS_SCHEMA: CommonWidgetSettingsSchema = {
    type: 'object',
    title: 'Common Directory Summary Settings',
    properties: {},
    additionalProperties: false,
};

const BASE_DIRECTORY_SUMMARY_DISCOVERY = BuildWidgetDiscoveryFromCompiledClass(
    COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    {
        Name: COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
        Title: 'Common Directory Summary',
        Description:
            'Headline counts, organization type mix, and data completeness gaps across the Common party directory.',
        Icon: 'fa-solid fa-gauge-high',
        SupportedSurfaces: ['home', 'dashboard', 'desktop-widget'],
        DefaultSizeClass: 'md',
        DefaultColSpan: 6,
        DefaultRowSpan: 2,
        Properties: [],
        SettingsSchema: DIRECTORY_SUMMARY_SETTINGS_SCHEMA,
    },
);

/** Canonical discovery metadata for {@link CommonDirectorySummaryWidgetComponent}. */
export const COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA: CommonWidgetDiscoveryMetadata = {
    ...BASE_DIRECTORY_SUMMARY_DISCOVERY,
    SupportedSurfaces: COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES,
    id: COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    title: 'Common Directory Summary',
    description:
        'Headline counts, organization type mix, and data completeness gaps across the Common party directory.',
    category: COMMON_WIDGET_CATEGORY,
    icon: 'fa-solid fa-gauge-high',
    kind: 'compiled-angular',
    classRegistrationKey: COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS,
    supportedSurfaces: COMMON_DIRECTORY_SUMMARY_SUPPORTED_SURFACES,
    defaultSizeClass: 'md',
    defaultSpan: {
        colSpan: 6,
        rowSpan: 2,
    },
    sourceApp: COMMON_WIDGET_SOURCE_APP,
};

function toCount(value: number | string | null | undefined): number {
    if (value === null || value === undefined || value === '') return 0;
    const parsed = Number(value);
    return Number.isFinite(parsed) && parsed >= 0 ? Math.floor(parsed) : 0;
}

function toCleanText(value: string | null | undefined): string | null {
    if (typeof value !== 'string') return null;
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
}

interface OrgTypeMixEntry {
    Label?: string;
    Value?: number | string;
}

function parseTopOrgType(rawJson: string | null | undefined): string | null {
    const clean = toCleanText(rawJson);
    if (!clean) return null;
    try {
        const parsed = JSON.parse(clean) as OrgTypeMixEntry[];
        if (!Array.isArray(parsed) || parsed.length === 0) return null;
        const sorted = [...parsed]
            .map((entry) => ({
                label: toCleanText(entry.Label) ?? 'Unspecified',
                value: toCount(entry.Value),
            }))
            .sort((a, b) => b.value - a.value);
        const top = sorted[0];
        return top && top.value > 0 ? `${top.label} (${top.value})` : null;
    } catch {
        return null;
    }
}

/**
 * Pure transformer converting one row of `Common: Directory Dashboard Summary` into a
 * deterministic widget view model.
 */
export function BuildDirectorySummaryModel(
    row: DirectorySummaryQueryRow | null | undefined,
    hasLoadedOnce: boolean,
): CommonDirectorySummaryModel {
    if (!row) {
        return {
            HasLoadedOnce: hasLoadedOnce,
            ActivePeopleCount: 0,
            TotalPeopleCount: 0,
            ActiveOrganizationCount: 0,
            TotalOrganizationCount: 0,
            RelationshipCount: 0,
            TotalGapCount: 0,
            TopOrgTypeLabel: null,
            Rows: [],
            HeaderBadgeText: hasLoadedOnce ? 'No data' : 'Loading',
            HeaderTone: 'neutral',
        };
    }

    const activePeople = toCount(row.ActivePeople);
    const totalPeople = toCount(row.TotalPeople);
    const activeOrgs = toCount(row.ActiveOrganizations);
    const totalOrgs = toCount(row.TotalOrganizations);
    const relationships = toCount(row.RelationshipCount);
    const missingEmail = toCount(row.PeopleMissingEmail);
    const missingOrg = toCount(row.PeopleMissingOrganization);
    const missingType = toCount(row.OrganizationsMissingType);
    const missingWebsite = toCount(row.OrganizationsMissingWebsite);
    const totalGaps = missingEmail + missingOrg + missingType + missingWebsite;

    const attentionPersonId = toCleanText(row.AttentionEmailPersonID);
    const attentionPersonName = toCleanText(row.AttentionEmailName);
    const attentionPersonOrg = toCleanText(row.AttentionEmailOrg);
    const attentionOrgId = toCleanText(row.AttentionTypeOrgID);
    const attentionOrgName = toCleanText(row.AttentionTypeOrgName);
    const attentionOrgSite = toCleanText(row.AttentionTypeWebsite);

    const rows: CommonDirectorySummaryRowItem[] = [
        {
            TrackKey: 'gap:people-email',
            Title: 'People without email',
            Subtitle:
                missingEmail > 0 && attentionPersonName
                    ? `Latest: ${attentionPersonName}${attentionPersonOrg ? ` · ${attentionPersonOrg}` : ''}`
                    : 'Every active person has an email on file',
            BadgeLabel: String(missingEmail),
            Tone: missingEmail > 0 ? 'warning' : 'success',
            IconName: missingEmail > 0 ? 'alert-triangle' : 'check',
            EntityName: missingEmail > 0 && attentionPersonId ? COMMON_ENTITIES.Person : null,
            RecordID: missingEmail > 0 ? attentionPersonId : null,
        },
        {
            TrackKey: 'gap:people-org',
            Title: 'People without an organization',
            Subtitle:
                missingOrg > 0
                    ? 'Active contacts not linked to a current organization'
                    : 'Every active person is linked to an organization',
            BadgeLabel: String(missingOrg),
            Tone: missingOrg > 0 ? 'info' : 'success',
            IconName: missingOrg > 0 ? 'info' : 'check',
            EntityName: null,
            RecordID: null,
        },
        {
            TrackKey: 'gap:orgs-type',
            Title: 'Organizations without a type',
            Subtitle:
                missingType > 0 && attentionOrgName
                    ? `Latest: ${attentionOrgName}${attentionOrgSite ? ` · ${attentionOrgSite}` : ''}`
                    : 'Every active organization has a classification',
            BadgeLabel: String(missingType),
            Tone: missingType > 0 ? 'warning' : 'success',
            IconName: missingType > 0 ? 'alert-triangle' : 'check',
            EntityName: missingType > 0 && attentionOrgId ? COMMON_ENTITIES.Organization : null,
            RecordID: missingType > 0 ? attentionOrgId : null,
        },
        {
            TrackKey: 'gap:orgs-website',
            Title: 'Organizations without a website',
            Subtitle:
                missingWebsite > 0
                    ? 'Active organizations missing a primary URL'
                    : 'Every active organization lists a website',
            BadgeLabel: String(missingWebsite),
            Tone: missingWebsite > 0 ? 'neutral' : 'success',
            IconName: missingWebsite > 0 ? 'info' : 'check',
            EntityName: null,
            RecordID: null,
        },
    ];

    return {
        HasLoadedOnce: hasLoadedOnce,
        ActivePeopleCount: activePeople,
        TotalPeopleCount: totalPeople,
        ActiveOrganizationCount: activeOrgs,
        TotalOrganizationCount: totalOrgs,
        RelationshipCount: relationships,
        TotalGapCount: totalGaps,
        TopOrgTypeLabel: parseTopOrgType(row.OrgTypeMixJson),
        Rows: rows,
        HeaderBadgeText: totalGaps > 0 ? `${totalGaps} gaps` : 'Complete',
        HeaderTone: totalGaps > 0 ? 'warning' : 'success',
    };
}

/**
 * Standalone compiled Angular `BaseDashboardPart` widget exposing headline counts and
 * data-completeness queues from saved query `Common: Directory Dashboard Summary`
 * using `@memberjunction/ui-primitives-core/angular` primitives.
 */
@RegisterClass(BaseDashboardPart, COMMON_DIRECTORY_SUMMARY_WIDGET_CLASS)
@Component({
    standalone: true,
    selector: 'bizapps-common-directory-summary-widget',
    templateUrl: './common-directory-summary-widget.component.html',
    styleUrls: ['./common-directory-summary-widget.component.css'],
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
export class CommonDirectorySummaryWidgetComponent extends BaseCommonWidgetComponent {
    /** Canonical discovery metadata for {@link CommonDirectorySummaryWidgetComponent}. */
    public static readonly WidgetDiscoveryMetadata: CommonWidgetDiscoveryMetadata =
        COMMON_DIRECTORY_SUMMARY_WIDGET_METADATA;

    public Summary: CommonDirectorySummaryModel = BuildDirectorySummaryModel(null, false);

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

    public get ActivePeopleDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ActivePeopleCount;
    }

    public get ActiveOrgsDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.ActiveOrganizationCount;
    }

    public get RelationshipsDisplay(): number | string {
        if (!this.Summary.HasLoadedOnce || this.ErrorMessage) {
            return '—';
        }
        return this.Summary.RelationshipCount;
    }

    public Refresh(): void {
        void this.loadContent();
    }

    public OnSelectRow(item: CommonDirectorySummaryRowItem): void {
        if (item.EntityName && item.RecordID) {
            this.openEntityRecord(item.EntityName, item.RecordID);
        }
    }

    public async loadContent(): Promise<void> {
        const provider = this.resolveProvider();
        if (!provider) {
            this.Summary = BuildDirectorySummaryModel(null, true);
            this.setError('Metadata provider is not initialized.');
            return;
        }

        const effectiveUser = provider.CurrentUser;
        const canReadAll =
            this.canReadEntity(provider, COMMON_ENTITIES.Person, effectiveUser) &&
            this.canReadEntity(provider, COMMON_ENTITIES.Organization, effectiveUser) &&
            this.canReadEntity(provider, COMMON_ENTITIES.Relationship, effectiveUser);
        if (!canReadAll) {
            this.Summary = BuildDirectorySummaryModel(null, true);
            this.setError('You do not have permission to read Common directory summary counts.');
            return;
        }

        this.ErrorMessage = null;
        this.setLoading(true);

        try {
            const rq = new RunQuery();
            const result = await rq.RunQuery(
                {
                    QueryName: DIRECTORY_SUMMARY_QUERY_NAME,
                    CategoryPath: DIRECTORY_SUMMARY_QUERY_CATEGORY,
                },
                effectiveUser,
            );
            if (this.isDestroyed) return;

            if (!result?.Success) {
                throw new Error(
                    result?.ErrorMessage || 'Directory summary counts could not be loaded.',
                );
            }

            const firstRow = (Array.isArray(result.Results) ? result.Results[0] : null) as
                | DirectorySummaryQueryRow
                | null
                | undefined;

            this.Summary = BuildDirectorySummaryModel(firstRow ?? null, true);
            this.emitDataChanged(this.Summary);
        } catch (err) {
            if (this.isDestroyed) return;
            this.Summary = BuildDirectorySummaryModel(null, true);
            this.setError(
                err instanceof Error ? err.message : 'Unable to load Common directory summary.',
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
 * Tree-shaking retention helper ensuring `@RegisterClass(BaseDashboardPart, 'CommonDirectorySummaryWidget')`
 * stays live in client bundles.
 */
export function LoadCommonDirectorySummaryWidget(): void {
    void CommonDirectorySummaryWidgetComponent;
}

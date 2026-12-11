import { LogError, Metadata, RunQuery, RunView } from '@memberjunction/core';
import { AddDays, BusinessTimeZoneEngine, FromCalendarDay, type CalendarDay } from '@mj-biz-apps/common-entities';
import { ResolveCommonAngularLimits, type CommonAngularLimitsOverride } from '../config/limits.config';
import { COMMON_ENTITIES } from './entity-names';
import type {
    DirectoryAttentionItem,
    DirectoryBarRow,
    DirectoryDayBar,
    DirectoryOrganizationRow,
    DirectoryPersonRow,
    DirectoryQueue,
    DirectoryRelationshipRow,
} from './directory-types';

const DIRECTORY_SUMMARY_QUERY = 'Common: Directory Dashboard Summary';
/**
 * The "people added" bars, read apart from the summary: the business-day function it calls cannot
 * be inlined by SQL Server and would make the whole summary single-threaded (see the SQL file).
 */
const DIRECTORY_PEOPLE_PER_DAY_QUERY = 'Common: Directory People Per Day';
const DIRECTORY_SUMMARY_CATEGORY = 'Common';

export interface DirectoryDashboardSummary {
    ActivePeopleCount: number;
    TotalPeopleCount: number;
    ActiveOrganizationCount: number;
    TotalOrganizationCount: number;
    RelationshipCount: number;
    PeopleMissingEmail: number;
    PeopleMissingOrganization: number;
    OrganizationsMissingType: number;
    OrganizationsMissingWebsite: number;
    PeoplePerDay: DirectoryDayBar[];
    /** True when the per-day query failed: the bars are unknown, not seven zeros. */
    PeoplePerDayReadFailed: boolean;
    OrganizationTypeMix: DirectoryBarRow[];
    WorthALook: DirectoryAttentionItem[];
    Queues: DirectoryQueue[];
}

function num(v: unknown): number {
    return v === null || v === undefined || v === '' ? 0 : Number(v);
}

function str(v: unknown): string | null {
    if (v === null || v === undefined) return null;
    const s = String(v).trim();
    return s.length ? s : null;
}

/**
 * Short weekday of the business day `daysAgo` before `today`: the day the query's PeopleAddedD<n>
 * counts (fnBusinessDayOf against fnBusinessToday). A CalendarDay is UTC midnight, so it is formatted
 * in UTC; the zone was already applied when `today` was resolved.
 */
function businessWeekday(today: CalendarDay, daysAgo: number): string {
    return FromCalendarDay(AddDays(today, -daysAgo)).toLocaleDateString('en-US', { weekday: 'short', timeZone: 'UTC' });
}

/**
 * The first row of a saved query in the Common category, or `null` when the query fails, throws or
 * returns nothing. A throw (a dropped connection, a gateway timeout) is logged and reported the same
 * way as a failed result, so callers have one failure case to handle.
 */
async function loadSingleRow(queryName: string): Promise<Record<string, unknown> | null> {
    try {
        const result = await new RunQuery().RunQuery({
            QueryName: queryName,
            CategoryPath: DIRECTORY_SUMMARY_CATEGORY,
        });
        if (!result?.Success) {
            LogError(`${queryName} failed — ${result?.ErrorMessage ?? 'unknown error'}`);
            return null;
        }
        return ((result.Results ?? [])[0] as Record<string, unknown> | undefined) ?? null;
    } catch (e) {
        LogError(`${queryName} failed — ${e instanceof Error ? e.message : String(e)}`);
        return null;
    }
}

/**
 * The dashboard's headline figures. `null` when the summary query fails. When only the per-day
 * query fails, the summary is still returned, with no bars: the headline counts do not depend on it.
 */
export async function LoadDirectoryDashboardSummary(): Promise<DirectoryDashboardSummary | null> {
    const [row, days] = await Promise.all([
        loadSingleRow(DIRECTORY_SUMMARY_QUERY),
        loadSingleRow(DIRECTORY_PEOPLE_PER_DAY_QUERY),
    ]);
    if (!row) {
        return null;
    }

    const queues: DirectoryQueue[] = [
        {
            Label: 'People without email',
            Note: 'Hard to reach, and every other app asks for it',
            Count: num(row['PeopleMissingEmail']),
            Icon: 'fa-solid fa-envelope',
            Tone: 'warning',
            PageId: 'people',
        },
        {
            Label: 'People without an organization',
            Note: 'Not linked to a current employer or member org',
            Count: num(row['PeopleMissingOrganization']),
            Icon: 'fa-solid fa-building-user',
            Tone: 'info',
            PageId: 'people',
        },
        {
            Label: 'Organizations without a type',
            Note: 'Company, chapter, vendor — the directory cannot sort them',
            Count: num(row['OrganizationsMissingType']),
            Icon: 'fa-solid fa-tags',
            Tone: 'warning',
            PageId: 'organizations',
        },
        {
            Label: 'Organizations without a website',
            Note: 'The first thing a person looks up',
            Count: num(row['OrganizationsMissingWebsite']),
            Icon: 'fa-solid fa-globe',
            Tone: 'neutral',
            PageId: 'organizations',
        },
    ];

    const mixRaw = str(row['OrgTypeMixJson']);
    let mix: DirectoryBarRow[] = [];
    if (mixRaw) {
        try {
            const parsed = JSON.parse(mixRaw) as Array<{ Label?: string; Value?: number }>;
            mix = parsed
                .map((item) => ({ Label: item.Label || 'Unspecified', Value: num(item.Value) }))
                .sort((a, b) => b.Value - a.Value);
        } catch (e) {
            LogError(`Common: Directory Dashboard Summary OrgTypeMixJson parse failed — ${e}`);
        }
    }

    const worth: DirectoryAttentionItem[] = [];
    const emailId = str(row['AttentionEmailPersonID']);
    if (emailId && num(row['PeopleMissingEmail']) > 0) {
        const name = str(row['AttentionEmailName']) || 'Someone';
        const org = str(row['AttentionEmailOrg']);
        worth.push({
            Kind: 'person',
            RecordID: emailId,
            Tone: 'warning',
            Icon: 'fa-solid fa-envelope',
            Headline: `${name} has no email.`,
            Detail: org ? `Active at ${org}.` : 'No organization on file either.',
        });
    }
    const typeId = str(row['AttentionTypeOrgID']);
    if (typeId && num(row['OrganizationsMissingType']) > 0) {
        const name = str(row['AttentionTypeOrgName']) || 'An organization';
        const site = str(row['AttentionTypeWebsite']);
        worth.push({
            Kind: 'organization',
            RecordID: typeId,
            Tone: 'warning',
            Icon: 'fa-solid fa-tags',
            Headline: `${name} has no organization type.`,
            Detail: site ? site : 'No website on file either.',
        });
    }

    const today = BusinessTimeZoneEngine.Instance.Today();
    return {
        ActivePeopleCount: num(row['ActivePeople']),
        TotalPeopleCount: num(row['TotalPeople']),
        ActiveOrganizationCount: num(row['ActiveOrganizations']),
        TotalOrganizationCount: num(row['TotalOrganizations']),
        RelationshipCount: num(row['RelationshipCount']),
        PeopleMissingEmail: num(row['PeopleMissingEmail']),
        PeopleMissingOrganization: num(row['PeopleMissingOrganization']),
        OrganizationsMissingType: num(row['OrganizationsMissingType']),
        OrganizationsMissingWebsite: num(row['OrganizationsMissingWebsite']),
        PeoplePerDay: days
            ? [6, 5, 4, 3, 2, 1, 0].map((ago) => ({
                  Label: businessWeekday(today, ago),
                  Value: num(days[`PeopleAddedD${ago}`]),
                  Current: ago === 0,
              }))
            : [],
        PeoplePerDayReadFailed: !days,
        OrganizationTypeMix: mix,
        WorthALook: worth,
        Queues: queues.filter((q) => q.Count > 0),
    };
}

const PERSON_FIELDS = [
    'ID',
    'DisplayName',
    'FirstName',
    'LastName',
    'Email',
    'PrimaryEmail',
    'Phone',
    'PrimaryPhone',
    'Status',
    'Title',
    'CurrentOrganizationName',
    'CurrentOrganizationID',
    'PrimaryAddressCity',
    '__mj_CreatedAt',
] as const;

const ORGANIZATION_FIELDS = [
    'ID',
    'Name',
    'LegalName',
    'Status',
    'OrganizationType',
    'OrganizationTypeID',
    'Website',
    'Email',
    'Phone',
    'Parent',
    'PrimaryAddressCity',
    '__mj_CreatedAt',
] as const;

const RELATIONSHIP_FIELDS = [
    'ID',
    'RelationshipType',
    'Title',
    'Status',
    'FromPerson',
    'FromOrganization',
    'ToPerson',
    'ToOrganization',
    'FromPersonID',
    'ToPersonID',
    'FromOrganizationID',
    'ToOrganizationID',
    '__mj_CreatedAt',
] as const;

/** Cheap directory load — one round trip, no aggregates. */
export async function LoadDirectorySnapshot(limitsOverride?: CommonAngularLimitsOverride | null): Promise<{
    People: DirectoryPersonRow[];
    Organizations: DirectoryOrganizationRow[];
    Relationships: DirectoryRelationshipRow[];
}> {
    const limits = ResolveCommonAngularLimits(limitsOverride);
    const rv = RunView.FromMetadataProvider(Metadata.Provider);
    const [people, orgs, relationships] = await rv.RunViews([
        {
            EntityName: COMMON_ENTITIES.Person,
            Fields: [...PERSON_FIELDS],
            OrderBy: '__mj_CreatedAt DESC',
            MaxRows: limits.ResourceGuards.DirectorySnapshotPeopleMaxRows,
            ResultType: 'simple',
        },
        {
            EntityName: COMMON_ENTITIES.Organization,
            Fields: [...ORGANIZATION_FIELDS],
            OrderBy: '__mj_CreatedAt DESC',
            MaxRows: limits.ResourceGuards.DirectorySnapshotOrganizationsMaxRows,
            ResultType: 'simple',
        },
        {
            EntityName: COMMON_ENTITIES.Relationship,
            Fields: [...RELATIONSHIP_FIELDS],
            OrderBy: '__mj_CreatedAt DESC',
            MaxRows: limits.ResourceGuards.DirectorySnapshotRelationshipsMaxRows,
            ResultType: 'simple',
        },
    ]);

    return {
        People: (people.Success ? people.Results : []) as DirectoryPersonRow[],
        Organizations: (orgs.Success ? orgs.Results : []) as DirectoryOrganizationRow[],
        Relationships: (relationships.Success ? relationships.Results : []) as DirectoryRelationshipRow[],
    };
}

/**
 * @param filter A trusted, pre-escaped SQL fragment passed verbatim as `ExtraFilter` — NEVER raw
 * user text. Build it with {@link EscapeFilterValue}/{@link EscapeLikeValue} from
 * `./directory-stats` (e.g. `` `FirstName LIKE '%${EscapeLikeValue(term)}%'` ``); quote characters
 * in unescaped input break the query, and the server evaluates whatever arrives here.
 */
export async function SearchPeople(
    filter: string | undefined,
    limitsOverride?: CommonAngularLimitsOverride | null,
): Promise<DirectoryPersonRow[]> {
    const limits = ResolveCommonAngularLimits(limitsOverride);
    const rv = RunView.FromMetadataProvider(Metadata.Provider);
    const result = await rv.RunView<DirectoryPersonRow>({
        EntityName: COMMON_ENTITIES.Person,
        Fields: [...PERSON_FIELDS],
        ExtraFilter: filter,
        OrderBy: 'LastName, FirstName',
        MaxRows: limits.Tuning.DirectorySearchPeopleMaxRows,
        ResultType: 'simple',
    });
    return result.Success ? result.Results : [];
}

/**
 * @param filter A trusted, pre-escaped SQL fragment passed verbatim as `ExtraFilter` — NEVER raw
 * user text. See {@link SearchPeople} for the escaping contract.
 */
export async function SearchOrganizations(
    filter: string | undefined,
    limitsOverride?: CommonAngularLimitsOverride | null,
): Promise<DirectoryOrganizationRow[]> {
    const limits = ResolveCommonAngularLimits(limitsOverride);
    const rv = RunView.FromMetadataProvider(Metadata.Provider);
    const result = await rv.RunView<DirectoryOrganizationRow>({
        EntityName: COMMON_ENTITIES.Organization,
        Fields: [...ORGANIZATION_FIELDS],
        ExtraFilter: filter,
        OrderBy: 'Name',
        MaxRows: limits.Tuning.DirectorySearchOrganizationsMaxRows,
        ResultType: 'simple',
    });
    return result.Success ? result.Results : [];
}

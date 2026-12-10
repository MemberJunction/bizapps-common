/**
 * The Activities page's server-side feed (#542 items 2, 3, 4, 5). Before this, the page loaded the
 * newest 250 activities once and counted, filtered and searched them in the browser: every figure
 * described the window, older activities could not be found, and a failed load read as "no data".
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import { CommonEngine, type mjBizAppsCommonActivityTypeEntity } from '@mj-biz-apps/common-entities';
import { BuildActivityFeedFilter, FindLinkedActivityIDs, LoadActivityFeedCounts, LoadActivityFeedPage, type ActivityFeedQuery } from '../activity-feed';
import type { PeriodWindow } from '../../components/dashboard-filter-bar/dashboard-period';

const ALL_TIME: PeriodWindow = { Key: 'alltime', Label: 'All time', Start: null, End: null };
const PERSON_ENTITY_ID = 'AAAAAAAA-0000-4000-8000-000000000001';
const ORG_ENTITY_ID = 'AAAAAAAA-0000-4000-8000-000000000002';

function result<T>(rows: T[], total = rows.length, success = true, error = ''): RunViewResult<T> {
    return { Success: success, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: total, ExecutionTime: 1, ErrorMessage: error };
}

function provider(): IMetadataProvider {
    const entities: Record<string, string> = {
        'MJ_BizApps_Common: People': PERSON_ENTITY_ID,
        'MJ_BizApps_Common: Organizations': ORG_ENTITY_ID,
    };
    const stub: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1' } as UserInfo,
        EntityByName: (name: string) => (entities[name] ? ({ ID: entities[name], Name: name }) : undefined) as ReturnType<IMetadataProvider['EntityByName']>,
    };
    return stub as IMetadataProvider;
}

function mockViews(runViews: (p: RunViewParams[]) => RunViewResult[], runView?: (p: RunViewParams) => RunViewResult) {
    const batches: RunViewParams[][] = [];
    const singles: RunViewParams[] = [];
    vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
        RunViews: vi.fn(async (p: RunViewParams[]) => { batches.push(p); return runViews(p); }),
        RunView: vi.fn(async (p: RunViewParams) => { singles.push(p); return runView ? runView(p) : result([]); }),
    } as Partial<RunView> as RunView);
    return { batches, singles };
}

function mockActivityTypes(types: Array<Pick<mjBizAppsCommonActivityTypeEntity, 'ID' | 'Name' | 'Code'>>): void {
    vi.spyOn(CommonEngine.Instance, 'ActivityTypes', 'get').mockReturnValue(types as mjBizAppsCommonActivityTypeEntity[]);
}

const baseQuery: ActivityFeedQuery = { TypeKey: 'all', Window: ALL_TIME, Search: '', LinkedMatchCap: 100 };

afterEach(() => vi.restoreAllMocks());

describe('BuildActivityFeedFilter', () => {
    it('always leaves withdrawn activities out, keeping activities with no ExternalID', () => {
        const filter = BuildActivityFeedFilter(baseQuery, []);
        expect(filter).toBe(`(ExternalID IS NULL OR ExternalID NOT LIKE 'withdrawn:%')`);
    });

    it('bounds the period by StartedAt, with an inclusive end day', () => {
        const filter = BuildActivityFeedFilter({ ...baseQuery, Window: { ...ALL_TIME, Start: '2026-10-01', End: '2026-12-31' } }, []);
        expect(filter).toContain(`StartedAt >= '2026-10-01'`);
        // A plain date literal: DATEADD/CAST are T-SQL only.
        expect(filter).toContain(`StartedAt < '2027-01-01'`);
    });

    it('searches every text column server-side, with LIKE wildcards and quotes escaped', () => {
        const filter = BuildActivityFeedFilter({ ...baseQuery, Search: `50%_o'brien` }, []) ?? '';
        for (const column of ['Title', 'Description', 'Outcome', 'Location']) {
            expect(filter).toContain(`${column} LIKE N'%50[%][_]o''brien%'`);
        }
    });

    it('matches a participant search by linked activity, not by text', () => {
        const filter = BuildActivityFeedFilter({ ...baseQuery, Search: 'alice@contoso.example' }, ['ID-1', 'ID-2']);
        expect(filter).toContain(`ID IN ('ID-1', 'ID-2')`);
        // ORing text with the ID list made SQL Server re-read MJ's OPENJSON list per row: 27 s under RLS.
        expect(filter).not.toContain('LIKE N');
    });

    it('searches text for a domain-shaped term that names no one', () => {
        expect(BuildActivityFeedFilter({ ...baseQuery, Search: 'contract.pdf' }, [])).toContain(`Title LIKE N'%contract.pdf%'`);
    });

    it('matches type chips by Activity Type ID, and matches nothing when no type fits the chip', () => {
        mockActivityTypes([{ ID: 'T-CALL', Name: 'Call', Code: 'Call' }, { ID: 'T-MAIL', Name: 'Email', Code: 'Email' }]);
        expect(BuildActivityFeedFilter({ ...baseQuery, TypeKey: 'call' }, [])).toContain(`ActivityTypeID IN ('t-call')`);
        expect(BuildActivityFeedFilter({ ...baseQuery, TypeKey: 'meeting' }, [])).toBeNull();
    });
});

describe('LoadActivityFeedPage', () => {
    const filter = { ExtraFilter: `(ExternalID IS NULL OR ExternalID NOT LIKE 'withdrawn:%')`, LinkedMatchesCapped: false, TypeKey: 'all' as const };

    it('reads one page in index order and asks for no total, so it stops after the page', async () => {
        const { singles, batches } = mockViews(() => [], () => result([{ ID: 'A1' }, { ID: 'A2' }]));
        const page = await LoadActivityFeedPage(filter, 50, 2, provider());
        expect(page).toEqual({ Rows: [{ ID: 'A1' }, { ID: 'A2' }], MayHaveMore: true });
        expect(batches).toHaveLength(0);
        // ID ASC follows IX_Activity_StartedAt + the clustered PK; ID DESC sorted 350k rows under RLS (15.7 s).
        expect(singles[0]).toMatchObject({ OrderBy: 'StartedAt DESC, ID ASC', StartRow: 50, MaxRows: 2, SkipTotalRowCount: true, ResultType: 'simple' });
    });

    it('runs no query for a filter that can match nothing', async () => {
        const { singles } = mockViews(() => []);
        expect(await LoadActivityFeedPage({ ExtraFilter: null, LinkedMatchesCapped: false, TypeKey: 'all' }, 0, 50, provider())).toEqual({ Rows: [], MayHaveMore: false });
        expect(singles).toHaveLength(0);
    });

    it('throws, naming the query, when the page fails (#542 item 4)', async () => {
        mockViews(() => [], () => result([], 0, false, 'Timeout expired'));
        await expect(LoadActivityFeedPage(filter, 0, 50, provider())).rejects.toThrow('the activity page query failed: Timeout expired');
    });
});

describe('LoadActivityFeedCounts', () => {
    const filter = { ExtraFilter: 'F', LinkedMatchesCapped: false, TypeKey: 'all' as const };

    it('reports database counts for the filter, not the number of loaded rows (#542 item 2)', async () => {
        mockActivityTypes([{ ID: 'T-CALL', Name: 'Call', Code: 'Call' }, { ID: 'T-MEET', Name: 'Meeting', Code: 'Meeting' }]);
        const { batches } = mockViews(() => [result([], 350_748), result([], 35_074), result([], 20_000), result([], 7_517)]);
        expect(await LoadActivityFeedCounts(filter, provider())).toEqual({ Total: 350_748, Calls: 35_074, Meetings: 20_000, Scheduled: 7_517 });
        // One round trip for the four counts, all on the same filter.
        expect(batches).toHaveLength(1);
        expect(batches[0].map((p) => p.ResultType)).toEqual(['count_only', 'count_only', 'count_only', 'count_only']);
        expect(batches[0].map((p) => p.ExtraFilter)).toEqual(['F', `F AND ActivityTypeID IN ('t-call')`, `F AND ActivityTypeID IN ('t-meet')`, `F AND Status = 'Scheduled'`]);
    });

    it('sends no count a type chip already decides: with Calls chosen, calls are the total and meetings 0', async () => {
        mockActivityTypes([{ ID: 'T-CALL', Name: 'Call', Code: 'Call' }, { ID: 'T-MEET', Name: 'Meeting', Code: 'Meeting' }]);
        const { batches } = mockViews((p) => p.map((_, i) => result([], [900, 40][i])));
        expect(await LoadActivityFeedCounts({ ...filter, TypeKey: 'call' }, provider())).toEqual({ Total: 900, Calls: 900, Meetings: 0, Scheduled: 40 });
        expect(batches[0].map((p) => p.ExtraFilter)).toEqual(['F', `F AND Status = 'Scheduled'`]);
    });

    it('throws, naming the count, when one fails', async () => {
        mockActivityTypes([{ ID: 'T-CALL', Name: 'Call', Code: 'Call' }, { ID: 'T-MEET', Name: 'Meeting', Code: 'Meeting' }]);
        mockViews(() => [result([]), result([], 0, false, 'Timeout expired'), result([]), result([])]);
        await expect(LoadActivityFeedCounts(filter, provider())).rejects.toThrow('the call count query failed: Timeout expired');
    });
});

describe('FindLinkedActivityIDs', () => {
    it('runs no query for a term that is neither an email address nor a domain', async () => {
        const { batches, singles } = mockViews(() => []);
        expect(await FindLinkedActivityIDs('quarterly review', 100, provider())).toEqual({ IDs: [], Capped: false });
        expect(batches).toHaveLength(0);
        expect(singles).toHaveLength(0);
    });

    it('finds activities by email address through people and unresolved identities, two-step (#542 item 3)', async () => {
        const { batches, singles } = mockViews(
            () => [result([{ ID: 'P-1' }]), result([]), result([{ ActivityID: 'a-unresolved' }])],
            () => result([{ ActivityID: 'A-PERSON' }]),
        );
        const found = await FindLinkedActivityIDs('Alice@Contoso.example', 100, provider());
        expect(found.IDs.sort()).toEqual(['a-person', 'a-unresolved']);
        const [people, orgs, identities] = batches[0];
        expect(people.ExtraFilter).toBe(`Email = 'alice@contoso.example'`);
        // An address names one person, not their whole organization.
        expect(orgs.ExtraFilter).toBe('1 = 0');
        expect(identities.ExtraFilter).toBe(`IdentityKind = 'Email' AND IdentityValue = 'alice@contoso.example'`);
        // Step 2 reads links by (EntityID, RecordID): no subquery over an RLS-filtered view.
        expect(singles[0]).toMatchObject({
            ExtraFilter: `(EntityID = '${PERSON_ENTITY_ID}' AND RecordID IN ('P-1'))`,
            OrderBy: '__mj_CreatedAt DESC',
            SkipTotalRowCount: true,
        });
        expect(singles[0].ExtraFilter).not.toMatch(/SELECT/i);
    });

    it('finds activities by domain through people, organizations and addresses at that domain', async () => {
        const { batches, singles } = mockViews(
            () => [result([{ ID: 'P-1' }]), result([{ ID: 'O-1' }]), result([])],
            () => result([{ ActivityID: 'A-1' }]),
        );
        await FindLinkedActivityIDs('contoso.example', 100, provider());
        expect(batches[0][0].ExtraFilter).toBe(`EmailDomain = 'contoso.example'`);
        expect(batches[0][1].ExtraFilter).toBe(`WebsiteDomain = 'contoso.example'`);
        expect(batches[0][2].ExtraFilter).toBe(`IdentityKind = 'Email' AND IdentityValue LIKE N'%@contoso.example'`);
        expect(singles[0].ExtraFilter).toContain(`(EntityID = '${ORG_ENTITY_ID}' AND RecordID IN ('O-1'))`);
    });

    it('reads one link past the cap, and exactly cap matches are not capped', async () => {
        const { singles } = mockViews(() => [result([{ ID: 'P-1' }]), result([]), result([])], () => result([{ ActivityID: 'A-1' }, { ActivityID: 'A-2' }]));
        expect(await FindLinkedActivityIDs('contoso.example', 2, provider())).toEqual({ IDs: ['a-1', 'a-2'], Capped: false });
        expect(singles[0].MaxRows).toBe(3);
    });

    it('says when the cap bound', async () => {
        mockViews(() => [result([{ ID: 'P-1' }]), result([]), result([])], () => result([{ ActivityID: 'A-1' }, { ActivityID: 'A-2' }, { ActivityID: 'A-3' }]));
        expect(await FindLinkedActivityIDs('contoso.example', 2, provider())).toEqual({ IDs: ['a-1', 'a-2'], Capped: true });
    });

    it('stays capped when duplicate links (To and Cc) shrink a cut list below the cap', async () => {
        mockViews(() => [result([{ ID: 'P-1' }]), result([]), result([])], () => result([{ ActivityID: 'A-1' }, { ActivityID: 'a-1' }, { ActivityID: 'A-2' }]));
        expect(await FindLinkedActivityIDs('contoso.example', 2, provider())).toEqual({ IDs: ['a-1', 'a-2'], Capped: true });
    });

    it('is capped when a party lookup returned more than the cap, and not at exactly the cap', async () => {
        mockViews(() => [result([{ ID: 'P-1' }, { ID: 'P-2' }, { ID: 'P-3' }]), result([]), result([])], () => result([{ ActivityID: 'A-1' }]));
        expect((await FindLinkedActivityIDs('contoso.example', 2, provider())).Capped).toBe(true);
        vi.restoreAllMocks();
        const { batches } = mockViews(() => [result([{ ID: 'P-1' }, { ID: 'P-2' }]), result([]), result([])], () => result([{ ActivityID: 'A-1' }]));
        expect((await FindLinkedActivityIDs('contoso.example', 2, provider())).Capped).toBe(false);
        expect(batches[0].map((p) => p.MaxRows)).toEqual([3, 3, 3]);
    });

    it('orders links whose dates arrive as Date objects, as MJ returns them', async () => {
        mockViews(
            () => [result([{ ID: 'P-1' }]), result([]), result([{ ActivityID: 'OLD', __mj_CreatedAt: new Date('2025-01-01T00:00:00Z') }])],
            () => result([{ ActivityID: 'NEW', __mj_CreatedAt: new Date('2026-12-01T00:00:00Z') }]),
        );
        expect((await FindLinkedActivityIDs('contoso.example', 1, provider())).IDs).toEqual(['new']);
    });

    it('keeps the newest links of both kinds under the cap, not every unresolved address first', async () => {
        mockViews(
            () => [result([{ ID: 'P-1' }]), result([]), result([
                { ActivityID: 'OLD-1', __mj_CreatedAt: '2025-01-02T00:00:00Z' }, { ActivityID: 'OLD-2', __mj_CreatedAt: '2025-01-01T00:00:00Z' },
            ])],
            () => result([{ ActivityID: 'NEW-1', __mj_CreatedAt: '2026-12-01T00:00:00Z' }, { ActivityID: 'NEW-2', __mj_CreatedAt: '2026-11-01T00:00:00Z' }]),
        );
        expect(await FindLinkedActivityIDs('contoso.example', 2, provider())).toEqual({ IDs: ['new-1', 'new-2'], Capped: true });
    });
});

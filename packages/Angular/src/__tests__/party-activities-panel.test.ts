/**
 * The Activities section on a Person or Organization record (#542 item 12, review of #544): paging
 * must end when the activities run out, a reload must not inherit a stale "Loading…", and a row
 * click must go through the form's navigation like every other panel.
 */
import '@angular/compiler';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import type { FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { PartyActivitiesComponent } from '../lib/custom/panels/party-activities.panel';
import type { PartyActivityRow } from '../lib/data/party-activities';

const PEOPLE = 'MJ_BizApps_Common: People';
const PERSON_ID = 'B0000000-0000-4000-8000-000000000001';

type Row = PartyActivityRow | { ActivityID: string };

function result(rows: Row[], total = rows.length): RunViewResult<Row> {
    return { Success: true, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: total, ExecutionTime: 1, ErrorMessage: '' };
}

function activity(n: number): PartyActivityRow {
    return { ID: `A0000000-0000-4000-8000-00000000000${n}`, Title: `Row ${n}`, StartedAt: '2026-11-26T15:00:00Z', Direction: 'Internal', Status: 'Logged', ActivityType: 'Note', Visibility: 'Internal' };
}

function provider(): IMetadataProvider {
    const stub: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1' } as UserInfo,
        EntityByName: (name: string) => ({ ID: 'E-' + name, Name: name }) as ReturnType<IMetadataProvider['EntityByName']>,
    };
    return stub as IMetadataProvider;
}

/** Links come back at once; each activity page is answered by `pages`, in order. */
function mockViews(pages: Array<() => Promise<RunViewResult<Row>>>): RunViewParams[] {
    const calls: RunViewParams[] = [];
    let page = 0;
    vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
        RunView: vi.fn(async (p: RunViewParams) => {
            calls.push(p);
            if (p.EntityName === 'MJ_BizApps_Common: Activity Links') return result([1, 2, 3].map((n) => ({ ActivityID: activity(n).ID })));
            return pages[page++]();
        }),
    } as Partial<RunView> as RunView);
    return calls;
}

async function loaded(pages: Array<() => Promise<RunViewResult<Row>>>): Promise<{ panel: PartyActivitiesComponent; calls: RunViewParams[] }> {
    const calls = mockViews(pages);
    const panel = new PartyActivitiesComponent();
    panel.Provider = provider();
    panel.EntityName = PEOPLE;
    panel.RecordID = PERSON_ID;
    await panel.Reload();
    return { panel, calls };
}

afterEach(() => vi.restoreAllMocks());

describe('PartyActivitiesComponent', () => {
    it('reads the links without asking MJ for a total it never uses', async () => {
        const { calls } = await loaded([async () => result([activity(1)], 3)]);
        expect(calls[0]).toMatchObject({ EntityName: 'MJ_BizApps_Common: Activity Links', SkipTotalRowCount: true });
    });

    it('stops offering Load more when a page comes back empty, even if the first total was higher', async () => {
        const { panel } = await loaded([async () => result([activity(1)], 3), async () => result([], 0)]);
        await panel.LoadMore();
        expect(panel.Rows).toHaveLength(1);
        expect(panel.Total).toBe(1);
    });

    it('takes the newest total from each page', async () => {
        const { panel } = await loaded([async () => result([activity(1)], 3), async () => result([activity(2)], 2)]);
        await panel.LoadMore();
        expect(panel.Total).toBe(2);
    });

    it('does not show a stale "Loading…" after a reload while Load more was in flight', async () => {
        let release: (r: RunViewResult<Row>) => void = () => undefined;
        const { panel } = await loaded([
            async () => result([activity(1)], 3),
            () => new Promise<RunViewResult<Row>>((resolve) => { release = resolve; }),
            async () => result([activity(1)], 3),
        ]);
        const more = panel.LoadMore();
        await panel.Reload();
        expect(panel.IsLoadingMore).toBe(false);
        release(result([activity(2)], 3));
        await more;
        expect(panel.Rows).toHaveLength(1);
    });

    it('opens a row through the form navigation event', async () => {
        const { panel } = await loaded([async () => result([activity(1)], 1)]);
        const events: FormNavigationEvent[] = [];
        panel.Navigate.subscribe((e: FormNavigationEvent) => events.push(e));
        panel.Open(panel.Rows[0]);
        expect(events).toHaveLength(1);
        expect(events[0]).toMatchObject({ Kind: 'record', EntityName: 'MJ_BizApps_Common: Activities' });
    });
});

/**
 * The Thread panel's loader (#542 items 6, 7, D). The old panel filtered vwActivities on the
 * computed RootParentActivityID: 17 s and 68M logical reads at 350k activities, for a record with
 * no thread, and the slow batch took the Participants panel down with it.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import { IsActivityInThread, LoadActivityThread, MAX_THREAD_DEPTH, MAX_THREAD_NODES, ThreadRootID, ToThreadChartRows, type ActivityThreadAnchor } from '../activity-thread';

const prov = { CurrentUser: { ID: 'u' } as UserInfo } as IMetadataProvider;

function result<T>(rows: T[], success = true): RunViewResult<T> {
    return { Success: success, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: rows.length, ExecutionTime: 1, ErrorMessage: success ? '' : 'boom' };
}

function anchor(over: Partial<ActivityThreadAnchor> = {}): ActivityThreadAnchor {
    return { ID: 'MID', ParentActivityID: 'ROOT', ParentActivityIDPath: '/ROOT/MID/', ParentActivityIDChildCount: 1, ...over };
}

afterEach(() => vi.restoreAllMocks());

describe('IsActivityInThread', () => {
    it('is false for an activity with no parent and no replies, so the panel renders nothing', () => {
        expect(IsActivityInThread(anchor({ ParentActivityID: null, ParentActivityIDChildCount: 0 }))).toBe(false);
        expect(IsActivityInThread(anchor({ ParentActivityID: null, ParentActivityIDChildCount: 2 }))).toBe(true);
        expect(IsActivityInThread(anchor())).toBe(true);
    });

    it('takes the root from the record\'s own path', () => {
        expect(ThreadRootID(anchor())).toBe('ROOT');
        expect(ThreadRootID(anchor({ ParentActivityIDPath: null }))).toBe('MID');
    });
});

describe('LoadActivityThread', () => {
    it('walks the thread down from the root on indexed columns only', async () => {
        const filters: string[] = [];
        const levels: Record<string, string[]> = { ROOT: ['MID', 'SIB'], MID: ['LEAF'] };
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
            RunViews: vi.fn(async (batch: RunViewParams[]) => batch.map((p) => {
                filters.push(p.ExtraFilter ?? '');
                if (p.ExtraFilter === `ID IN ('ROOT', 'MID')`) return result([{ ID: 'ROOT', ParentActivityID: null }, { ID: 'MID', ParentActivityID: 'ROOT' }]);
                const parents = [...(p.ExtraFilter ?? '').matchAll(/'([A-Z]+)'/g)].map((m) => m[1]);
                return result(parents.flatMap((parent) => (levels[parent] ?? []).map((ID) => ({ ID, ParentActivityID: parent }))));
            })),
        } as Partial<RunView> as RunView);

        const thread = await LoadActivityThread(anchor(), prov);
        expect(thread.Nodes.map((n) => n.ID)).toEqual(['ROOT', 'MID', 'SIB', 'LEAF']);
        expect(thread.Truncated).toBe(false);
        for (const filter of filters) {
            expect(filter).not.toContain('RootParentActivityID');
            expect(filter).toMatch(/^(ID IN \(|ParentActivityID IN \()/);
        }
    });

    it('stops at the depth cap and says so, so a parent cycle cannot loop forever', async () => {
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
            // Every level returns one more child: an endless chain.
            RunViews: vi.fn(async (batch: RunViewParams[]) => batch.map(() => result([{ ID: `N${Math.random()}`, ParentActivityID: 'X' }]))),
        } as Partial<RunView> as RunView);
        const thread = await LoadActivityThread(anchor(), prov);
        expect(thread.Truncated).toBe(true);
        expect(thread.Nodes.length).toBeLessThanOrEqual(MAX_THREAD_DEPTH + 1);
    });

    /** A fake provider: `visible` rows answer `ID IN`, `children` answers `ParentActivityID IN`. */
    function fakeThread(visible: Record<string, string | null>, children: Record<string, string[]>, batches: RunViewParams[][] = []): void {
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
            RunViews: vi.fn(async (batch: RunViewParams[]) => {
                batches.push(batch);
                return batch.map((p) => {
                    const filter = p.ExtraFilter ?? '';
                    const ids = [...filter.matchAll(/'([A-Z0-9_]+)'/g)].map((m) => m[1]);
                    if (filter.startsWith('ID IN')) {
                        return result(ids.filter((id) => id in visible).map((ID) => ({ ID, ParentActivityID: visible[ID] })));
                    }
                    const rows = ids.flatMap((parent) => (children[parent] ?? []).map((ID) => ({ ID, ParentActivityID: parent })));
                    return result(rows.slice(0, p.MaxRows ?? rows.length));
                });
            }),
        } as Partial<RunView> as RunView);
    }

    it('keeps the open record and its replies when an ancestor between it and the root is hidden by RLS', async () => {
        // A -> B -> C -> D; B is private to someone else, so neither ID IN nor ParentActivityID IN returns it.
        fakeThread({ A: null, C: 'B', D: 'C' }, { C: ['D'] });
        const thread = await LoadActivityThread(anchor({ ID: 'C', ParentActivityID: 'B', ParentActivityIDPath: '/A/B/C/' }), prov);
        expect(thread.Nodes.map((n) => n.ID)).toEqual(['A', 'C', 'D']);
        // C hangs off the nearest ancestor the user can see, so the chart draws it under A.
        expect(ToThreadChartRows(thread.Nodes, () => '').map((r) => [r.ID, r.ParentID])).toEqual([['A', null], ['C', 'A'], ['D', 'C']]);
    });

    it('lists each activity once when the parent links form a cycle', async () => {
        fakeThread({ A: 'B', B: 'A' }, { A: ['B'], B: ['A'] });
        const thread = await LoadActivityThread(anchor({ ID: 'B', ParentActivityID: 'A', ParentActivityIDPath: '/A/B/' }), prov);
        expect(thread.Nodes.map((n) => n.ID)).toEqual(['A', 'B']);
        expect(thread.Truncated).toBe(false);
    });

    it('is not truncated when the thread holds exactly the node cap', async () => {
        const replies = Array.from({ length: MAX_THREAD_NODES - 1 }, (_, i) => `R${i}`);
        fakeThread({ ROOT: null }, { ROOT: replies });
        const thread = await LoadActivityThread(anchor({ ID: 'ROOT', ParentActivityID: null, ParentActivityIDPath: '/ROOT/' }), prov);
        expect(thread.Nodes).toHaveLength(MAX_THREAD_NODES);
        expect(thread.Truncated).toBe(false);
    });

    it('is truncated when the thread holds one node past the cap', async () => {
        const replies = Array.from({ length: MAX_THREAD_NODES }, (_, i) => `R${i}`);
        fakeThread({ ROOT: null }, { ROOT: replies });
        const thread = await LoadActivityThread(anchor({ ID: 'ROOT', ParentActivityID: null, ParentActivityIDPath: '/ROOT/' }), prov);
        expect(thread.Nodes).toHaveLength(MAX_THREAD_NODES);
        expect(thread.Truncated).toBe(true);
    });

    it('never asks MJ for a total row count', async () => {
        const batches: RunViewParams[][] = [];
        fakeThread({ ROOT: null, MID: 'ROOT' }, { ROOT: ['MID'], MID: ['LEAF'] }, batches);
        await LoadActivityThread(anchor(), prov);
        expect(batches.flat().length).toBeGreaterThan(0);
        for (const p of batches.flat()) expect(p.SkipTotalRowCount).toBe(true);
    });

    it('throws with the root and level when a query fails', async () => {
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
            RunViews: vi.fn(async (batch: RunViewParams[]) => batch.map(() => result([], false))),
        } as Partial<RunView> as RunView);
        await expect(LoadActivityThread(anchor(), prov)).rejects.toThrow('rooted at ROOT (level 0): boom');
    });
});

describe('ToThreadChartRows', () => {
    const fmt = (d: Date) => d.toISOString().slice(0, 10);

    it('keeps only readable fields: the parent as ParentID, the title as Name, the start as text', () => {
        const rows = ToThreadChartRows([
            { ID: 'A', ParentActivityID: null, Title: 'Quarterly review', ActivityType: 'Meeting', StartedAt: '2026-12-10T18:29:17.136Z' },
            { ID: 'B', ParentActivityID: 'A', Title: 'Note', ActivityType: 'Note', StartedAt: new Date('2026-12-11T09:00:00Z') },
        ], fmt);
        expect(rows).toEqual([
            { ID: 'A', ParentID: null, Name: 'Quarterly review', ActivityType: 'Meeting', Started: '2026-12-10' },
            { ID: 'B', ParentID: 'A', Name: 'Note', ActivityType: 'Note', Started: '2026-12-11' },
        ]);
        expect(Object.keys(rows[0])).not.toContain('ParentActivityID');
    });

    it('leaves a missing or invalid start empty', () => {
        expect(ToThreadChartRows([{ ID: 'A', ParentActivityID: null, Title: 'T', ActivityType: 'Note', StartedAt: 'not a date' }], fmt)[0].Started).toBe('');
    });
});

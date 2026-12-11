/**
 * The org chart draws the rows the panel loaded (#542). Left to load on its own, MJ's tree ran
 * `SELECT TOP 1000 * FROM vwOrganizations ORDER BY Name` and drew unrelated organizations.
 */
import '@angular/compiler';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import { BuildOrgChartRows, ReadOrgHierarchy, type OrgHierarchyRow } from '../org-hierarchy-tree.component';

const org = (ID: string, ParentID: string | null): OrgHierarchyRow => ({ ID, Name: ID, OrganizationType: 'Corporation', ParentID });

describe('BuildOrgChartRows', () => {
    it('roots the chart at the parent, whose own parent is not loaded', () => {
        const chart = BuildOrgChartRows(org('ME', 'UP'), [org('KID', 'ME')], org('UP', 'GRANDPARENT'), 10);
        expect(chart.Rows.map((r) => [r.ID, r.ParentID])).toEqual([['UP', null], ['ME', 'UP'], ['KID', 'ME']]);
        expect(chart.Capped).toBe(false);
    });

    it('roots the chart at the organization when its parent cannot be read', () => {
        const chart = BuildOrgChartRows(org('ME', 'HIDDEN'), [org('KID', 'ME')], null, 10);
        expect(chart.Rows[0]).toMatchObject({ ID: 'ME', ParentID: null });
    });

    it('shows at most the cap of subsidiaries and says so', () => {
        const kids = ['A', 'B', 'C'].map((id) => org(id, 'ME'));
        const chart = BuildOrgChartRows(org('ME', null), kids, null, 2);
        expect(chart.Children.map((c) => c.ID)).toEqual(['A', 'B']);
        expect(chart.Rows).toHaveLength(3);
        expect(chart.Capped).toBe(true);
    });
});

describe('ReadOrgHierarchy', () => {
    const prov = { CurrentUser: { ID: 'u' } as UserInfo } as IMetadataProvider;
    const ok = <T,>(rows: T[]): RunViewResult<T> => ({ Success: true, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: rows.length, ExecutionTime: 1, ErrorMessage: '' });
    const failed = <T,>(): RunViewResult<T> => ({ ...ok<T>([]), Success: false, ErrorMessage: 'boom' });

    function fake(parent: RunViewResult<OrgHierarchyRow>, seen: RunViewParams[] = []): void {
        vi.spyOn(RunView, 'FromMetadataProvider').mockImplementation((p) => {
            expect(p).toBe(prov);
            return {
                RunViews: vi.fn(async (batch: RunViewParams[]) => {
                    seen.push(...batch);
                    return [ok([org('ME', 'UP')]), ok([org('KID', 'ME')])];
                }),
                RunView: vi.fn(async (params: RunViewParams) => {
                    seen.push(params);
                    return parent;
                }),
            } as Partial<RunView> as RunView;
        });
    }

    afterEach(() => vi.restoreAllMocks());

    it('fails when the parent read fails, instead of showing "no parent"', async () => {
        fake(failed());
        await expect(ReadOrgHierarchy('ME', prov)).rejects.toThrow('its parent organization could not be read: boom');
    });

    it('treats a parent the user cannot see as no parent', async () => {
        fake(ok([]));
        const h = await ReadOrgHierarchy('ME', prov);
        expect(h.parent).toBeNull();
        expect(h.children.map((c) => c.ID)).toEqual(['KID']);
    });

    it('reads through the given provider and never from the local cache', async () => {
        const seen: RunViewParams[] = [];
        fake(ok([org('UP', null)]), seen);
        const h = await ReadOrgHierarchy('ME', prov);
        expect(h.parent?.ID).toBe('UP');
        expect(seen).toHaveLength(3);
        for (const p of seen) expect(p.CacheLocal).toBe(false);
    });
});

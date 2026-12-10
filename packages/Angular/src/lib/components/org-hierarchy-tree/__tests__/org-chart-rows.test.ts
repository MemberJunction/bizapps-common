/**
 * The org chart draws the rows the panel loaded (#542). Left to load on its own, MJ's tree ran
 * `SELECT TOP 1000 * FROM vwOrganizations ORDER BY Name` and drew unrelated organizations.
 */
import '@angular/compiler';
import { describe, expect, it } from 'vitest';
import { BuildOrgChartRows, type OrgHierarchyRow } from '../org-hierarchy-tree.component';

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

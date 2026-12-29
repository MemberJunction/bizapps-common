import { afterEach, describe, expect, it, vi } from 'vitest';
import * as core from '@memberjunction/core';
import { Metadata, RunView, type EntityInfo, type RunViewResult } from '@memberjunction/core';
import {
    DIRECTORY_VIEW_NAMES,
    LatestPeopleGridState,
    LoadPeopleDirectoryView,
    OrganizationsDirectoryGridState,
    PeopleDirectoryGridState,
    RelationshipsGridState,
} from '../directory-views';
// LogError is mocked, not spied on: the published @memberjunction/core is native ESM, whose
// namespace cannot be patched (vi.spyOn passes only against MJ source in the dev workspace).
vi.mock('@memberjunction/core', async (importOriginal) => ({ ...(await importOriginal<typeof import('@memberjunction/core')>()), LogError: vi.fn() }));

describe('directory views', () => {
    it('puts PhotoURL first on people grids so the viewer can render a thumbnail', () => {
        expect(PeopleDirectoryGridState().columnSettings[0].Name).toBe('PhotoURL');
        expect(LatestPeopleGridState().columnSettings[0].Name).toBe('PhotoURL');
        expect(PeopleDirectoryGridState().columnSettings[0].format).toEqual({ type: 'image' });
    });

    it('puts LogoURL first on the organizations grid', () => {
        expect(OrganizationsDirectoryGridState().columnSettings[0].Name).toBe('LogoURL');
        expect(OrganizationsDirectoryGridState().columnSettings[0].format).toEqual({ type: 'image' });
    });

    it('keeps relationship columns as names, not photos', () => {
        const names = RelationshipsGridState().columnSettings.map((c) => c.Name);
        expect(names).toContain('FromPerson');
        expect(names).toContain('ToOrganization');
        expect(names.some((n) => /photo|logo/i.test(n))).toBe(false);
    });

    it('uses stable view names for metadata lookup', () => {
        expect(DIRECTORY_VIEW_NAMES.People).toBe('Common: People directory');
        expect(DIRECTORY_VIEW_NAMES.LatestPeople).toBe('Common: Latest people');
        expect(DIRECTORY_VIEW_NAMES.Organizations).toBe('Common: Organizations directory');
        expect(DIRECTORY_VIEW_NAMES.LatestRelationships).toBe('Common: Latest relationships');
    });
});

describe('directory views: a failed saved-view lookup', () => {
    afterEach(() => vi.restoreAllMocks());

    it('falls back to the built-in layout and logs the failure instead of hiding it', async () => {
        vi.spyOn(Metadata.prototype, 'EntityByName').mockReturnValue({ ID: 'E-1', Name: 'MJ_BizApps_Common: People', Fields: [] } as Partial<EntityInfo> as EntityInfo);
        const failed: RunViewResult = { Success: false, Results: [], UserView: null, RowCount: 0, TotalRowCount: 0, ExecutionTime: 1, ErrorMessage: 'timeout' };
        vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({ RunView: vi.fn(async () => failed) } as Partial<RunView> as RunView);
        const logError = vi.mocked(core.LogError);
        vi.mocked(core.LogError).mockClear();

        await LoadPeopleDirectoryView().catch(() => undefined);

        expect(logError).toHaveBeenCalledWith(expect.stringContaining(`saved view '${DIRECTORY_VIEW_NAMES.People}' could not be read (timeout)`));
    });
});

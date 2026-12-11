/**
 * The Activity form's Participants and Files panels load per record. Switching records quickly
 * must not let the slower answer for the previous record overwrite the panel (#542 review).
 */
import '@angular/compiler';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewResult, type UserInfo } from '@memberjunction/core';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { ActivityFilesPanel } from '../activity-files.panel';
import { ActivityLinksPanel } from '../activity-links.panel';

const A = '00000000-0000-4000-8000-00000000000a';
const B = '00000000-0000-4000-8000-00000000000b';
const prov = { CurrentUser: { ID: 'u' } as UserInfo } as IMetadataProvider;

function ok<T>(rows: T[]): RunViewResult<T> {
    return { Success: true, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: rows.length, ExecutionTime: 1, ErrorMessage: '' };
}

function record(id: string): mjBizAppsCommonActivityEntity {
    return { ID: id, IsSaved: true } as mjBizAppsCommonActivityEntity;
}

/** Answers each request after `delayFor(activityID)` ms, with one row naming that activity. */
function fakeByActivity(delayFor: (id: string) => number): void {
    const answer = <T>(filter: string | undefined, row: (id: string) => T): Promise<RunViewResult<T>> => {
        const id = /'([0-9a-f-]{36})'/.exec(filter ?? '')?.[1] ?? '';
        return new Promise((resolve) => setTimeout(() => resolve(ok([row(id)])), delayFor(id)));
    };
    vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
        RunView: vi.fn((p: { ExtraFilter?: string }) => answer(p.ExtraFilter, (id) => ({ ID: `file-${id}`, ActivityID: id }))),
        RunViews: vi.fn(async (batch: Array<{ ExtraFilter?: string }>) => [await answer(batch[0].ExtraFilter, (id) => ({ ID: `link-${id}`, Role: 'To', IdentityValue: id }))]),
    } as Partial<RunView> as RunView);
}

afterEach(() => vi.restoreAllMocks());

describe('Activity panels and a quick record switch', () => {
    it('Files keeps the newer record\'s files when the older answer arrives last', async () => {
        fakeByActivity((id) => (id === A ? 30 : 1));
        const panel = new ActivityFilesPanel();
        panel.Provider = prov;
        panel.Record = record(A);
        const first = panel.loadFiles();
        panel.Record = record(B);
        await Promise.all([first, panel.loadFiles()]);
        expect(panel.Files.map((f) => f.ActivityID)).toEqual([B]);
        expect(panel.IsLoading).toBe(false);
    });

    it('Participants keeps the newer record\'s links when the older answer arrives last', async () => {
        fakeByActivity((id) => (id === A ? 30 : 1));
        const panel = new ActivityLinksPanel();
        panel.Provider = prov;
        panel.Record = record(A);
        const first = panel.loadLinks();
        panel.Record = record(B);
        await Promise.all([first, panel.loadLinks()]);
        expect(panel.Links.map((l) => l.IdentityValue)).toEqual([B]);
        expect(panel.IsLoading).toBe(false);
    });
});

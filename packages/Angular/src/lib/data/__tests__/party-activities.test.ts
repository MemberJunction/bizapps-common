/**
 * The Activities section on a Person or Organization record (#542 item 12) reads the party's
 * links first, then pages the activities. The link read is capped; these tests pin how the cap
 * is reported when one activity is linked twice (To and Cc).
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import { RunView, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import { LoadPartyActivityIDs } from '../party-activities';

const PERSON_ENTITY_ID = 'AAAAAAAA-0000-4000-8000-000000000001';

function result<T>(rows: T[]): RunViewResult<T> {
    return { Success: true, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: rows.length, ExecutionTime: 1, ErrorMessage: '' };
}

function provider(): IMetadataProvider {
    const stub: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1' } as UserInfo,
        EntityByName: (name: string) => ({ ID: PERSON_ENTITY_ID, Name: name }) as ReturnType<IMetadataProvider['EntityByName']>,
    };
    return stub as IMetadataProvider;
}

function mockLinks(rows: Array<{ ActivityID: string }>): RunViewParams[] {
    const calls: RunViewParams[] = [];
    vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
        RunView: vi.fn(async (p: RunViewParams) => { calls.push(p); return result(rows); }),
    } as Partial<RunView> as RunView);
    return calls;
}

afterEach(() => vi.restoreAllMocks());

describe('LoadPartyActivityIDs', () => {
    it('reads one link past the cap and lists each activity once, lowercased', async () => {
        const calls = mockLinks([{ ActivityID: 'A-1' }, { ActivityID: 'a-1' }]);
        expect(await LoadPartyActivityIDs('MJ_BizApps_Common: People', 'P-1', 2, provider())).toEqual({ IDs: ['a-1'], Capped: false });
        expect(calls[0]).toMatchObject({ MaxRows: 3, OrderBy: '__mj_CreatedAt DESC' });
    });

    it('stays capped when duplicate links shrink a cut list below the cap', async () => {
        mockLinks([{ ActivityID: 'A-1' }, { ActivityID: 'A-1' }, { ActivityID: 'A-2' }]);
        expect(await LoadPartyActivityIDs('MJ_BizApps_Common: People', 'P-1', 2, provider())).toEqual({ IDs: ['a-1', 'a-2'], Capped: true });
    });
});

/**
 * The drawer's and the Participants panel's data (#542 item 6, review of #544). The participant list
 * is the part a user came for; the mailbox line and the record names are extras, so a failure in
 * either must not turn the whole list into an error.
 */
import { afterEach, describe, expect, it, vi } from 'vitest';
import * as core from '@memberjunction/core';
import { RunView, type EntityRecordNameResult, type IMetadataProvider, type RunViewParams, type RunViewResult, type UserInfo } from '@memberjunction/core';
import { LoadActivityContext, type ActivityLinkRow } from '../activity-participants';
// LogError is mocked, not spied on: the published @memberjunction/core is native ESM, whose
// namespace cannot be patched (vi.spyOn passes only against MJ source in the dev workspace).
vi.mock('@memberjunction/core', async (importOriginal) => ({ ...(await importOriginal<typeof import('@memberjunction/core')>()), LogError: vi.fn() }));

const ACTIVITY_ID = 'A0000000-0000-4000-8000-000000000001';
const CONNECTION_ID = 'C0000000-0000-4000-8000-000000000001';
const PERSON_ID = 'B0000000-0000-4000-8000-000000000001';
const PEOPLE = 'MJ_BizApps_Common: People';
const CONNECTIONS = 'MJ_BizApps_Common: Activity Sync Connections';

type Row = ActivityLinkRow | { Name: string; Mailbox: string | null; OwnerUser: string | null };

function result(rows: Row[], success = true, error = ''): RunViewResult<Row> {
    return { Success: success, Results: rows, UserView: null, RowCount: rows.length, TotalRowCount: rows.length, ExecutionTime: 1, ErrorMessage: error };
}

const personLink: ActivityLinkRow = {
    ID: 'L1', Role: 'From', EntityID: 'E-PEOPLE', RecordID: PERSON_ID, Entity: PEOPLE, IdentityKind: 'Email', IdentityValue: 'alice@contoso.example',
};

function provider(options: { canReadConnections?: boolean; names?: () => Promise<EntityRecordNameResult[]> } = {}): IMetadataProvider {
    const entities: Record<string, { Name: string; CanRead: boolean }> = {
        [PEOPLE]: { Name: PEOPLE, CanRead: true },
        [CONNECTIONS]: { Name: CONNECTIONS, CanRead: options.canReadConnections ?? true },
    };
    const stub: Partial<IMetadataProvider> = {
        CurrentUser: { ID: 'user-1' } as UserInfo,
        EntityByName: (name: string) => {
            const e = entities[name];
            if (!e) return undefined;
            return {
                ID: 'E-' + name, Name: e.Name,
                PrimaryKeys: [{ Name: 'ID', NeedsQuotes: true }],
                GetUserPermisions: () => ({ CanRead: e.CanRead }),
            } as Partial<ReturnType<IMetadataProvider['EntityByName']>> as ReturnType<IMetadataProvider['EntityByName']>;
        },
        GetEntityRecordNames: vi.fn(options.names ?? (async () => [])),
    };
    return stub as IMetadataProvider;
}

function mockBatch(handler: (p: RunViewParams[]) => RunViewResult<Row>[]): RunViewParams[][] {
    const batches: RunViewParams[][] = [];
    vi.spyOn(RunView, 'FromMetadataProvider').mockReturnValue({
        RunViews: vi.fn(async (p: RunViewParams[]) => { batches.push(p); return handler(p); }),
    } as Partial<RunView> as RunView);
    return batches;
}

afterEach(() => vi.restoreAllMocks());

describe('LoadActivityContext', () => {
    it('keeps the participants when the mailbox read fails, and logs the failure', async () => {
        const logged = vi.mocked(core.LogError);
        vi.mocked(core.LogError).mockClear();
        mockBatch(() => [result([personLink]), result([], false, 'permission denied')]);

        const context = await LoadActivityContext(ACTIVITY_ID, CONNECTION_ID, provider());

        expect(context.Participants).toHaveLength(1);
        expect(context.Mailbox).toBeNull();
        expect(logged).toHaveBeenCalled();
    });

    it('does not ask for the mailbox when the user cannot read sync connections', async () => {
        const batches = mockBatch((p) => p.map(() => result([personLink])));

        const context = await LoadActivityContext(ACTIVITY_ID, CONNECTION_ID, provider({ canReadConnections: false }));

        expect(batches[0]).toHaveLength(1);
        expect(context.Mailbox).toBeNull();
    });

    it('still throws when the participant read itself fails', async () => {
        mockBatch(() => [result([], false, 'timeout')]);
        await expect(LoadActivityContext(ACTIVITY_ID, null, provider())).rejects.toThrow(/timeout/);
    });

    it('falls back to the address when the name lookup fails, and logs it', async () => {
        const logged = vi.mocked(core.LogError);
        vi.mocked(core.LogError).mockClear();
        mockBatch(() => [result([personLink])]);

        const context = await LoadActivityContext(ACTIVITY_ID, null, provider({ names: async () => { throw new Error('network'); } }));

        expect(context.Participants[0].DisplayName).toBe('alice@contoso.example');
        expect(logged).toHaveBeenCalled();
    });

    it('marks a link to an entity missing from metadata as not openable', async () => {
        const orphan: ActivityLinkRow = { ...personLink, Entity: 'Some App: Deals', IdentityValue: null };
        mockBatch(() => [result([orphan])]);

        const context = await LoadActivityContext(ACTIVITY_ID, null, provider());

        expect(context.Participants[0].IsResolved).toBe(false);
    });
});

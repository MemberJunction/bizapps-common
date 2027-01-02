/**
 * Who may see a synced activity (#518 item 4), and what a withdrawn one keeps (#518 item 3).
 *
 * Visibility: the sync used to write `Private` on every row, with no setting to change it. A deployment
 * whose leadership decided that everyone in the organisation sees logged email had no way to say so,
 * and #347 (Private is not enforced) was the only reason the rows were visible at all. The setting
 * defaults to today's `Private` and refuses anything it does not know, before a row is written.
 *
 * Withdrawal: a withdrawn activity keeps its row for the links and notes on it, but none of the content
 * the sync wrote. This includes meeting locations, derived scores and the withdrawal diff (#521).
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { EntitySaveOptions, IMetadataProvider, UserInfo } from '@memberjunction/core';

const H = vi.hoisted(() => ({
    links: [] as Array<{ ID: string; Delete: () => Promise<boolean> }>,
}));

vi.mock('@memberjunction/core', () => {
    const view = {
        RunView: async (params: { ExtraFilter?: string }) =>
            params.ExtraFilter?.startsWith('Code =') ? { Success: true, Results: [{ ID: 'type-1' }] } : { Success: true, Results: H.links },
        RunViews: async (requests: Array<{ ExtraFilter?: string }>) => Promise.all(requests.map((r) => view.RunView(r))),
    };
    return {
        RunView: Object.assign(
            class {
                public RunView = view.RunView;
                public RunViews = view.RunViews;
            },
            { FromMetadataProvider: () => view },
        ),
        LogError: () => undefined,
    };
});

import { DatabaseConsentStore } from '../consent-store.js';
import { WITHDRAWN_TITLE } from '../consent.js';
import type { NormalizedItem } from '../types.js';
import { ActivityWriter, SyncVisibilityFromSettings } from '../writer.js';

const USER = { ID: '77777777-7777-7777-7777-777777777777' } as UserInfo;
const ACTIVITY_ID = '66666666-6666-6666-6666-666666666666';

type StoredFields = Record<string, string | number | boolean | Date | null | undefined>;
type Row = { ID: string; Save: (options?: EntitySaveOptions) => Promise<boolean>; Load: (id: string) => Promise<boolean>; NewRecord: () => void };

function fakeProvider(stored: StoredFields = {}, saveSucceeds = true) {
    const saveOptions: (EntitySaveOptions | undefined)[] = [];
    const commit = vi.fn(async () => undefined);
    const rollback = vi.fn(async () => undefined);
    const saved: StoredFields[] = [];
    const provider = {
        Entities: [],
        EntityByName: () => undefined,
        BeginEntityTransaction: async () => ({ Commit: commit, Rollback: rollback }),
        GetEntityObject: async () => {
            const row: Row = {
                ID: ACTIVITY_ID,
                NewRecord: () => undefined,
                Load: async () => {
                    Object.assign(row, stored);
                    return true;
                },
                Save: async (options) => {
                    saveOptions.push(options);
                    const { Save, Load, NewRecord, ...fields } = row;
                    saved.push(fields);
                    return saveSucceeds;
                },
            };
            return row;
        },
    } as unknown as IMetadataProvider;
    return { provider, saved, saveOptions, commit, rollback };
}

const MEETING: NormalizedItem = {
    ExternalID: 'ical-1',
    ExternalThreadID: null,
    TypeCode: 'Meeting',
    Subject: 'Quarterly review',
    Body: 'agenda',
    StartedAt: new Date('2026-11-10T09:00:00Z'),
    EndedAt: new Date('2026-11-10T10:00:00Z'),
    Location: 'https://teams.example/meet/123',
    HasAttachments: false,
    Direction: 'Outbound',
    Participants: [],
    Cancelled: false,
    Raw: {},
};

describe('SyncVisibilityFromSettings', () => {
    it('refuses Settings that are JSON but not an object (PR #519 review #7)', () => {
        expect(SyncVisibilityFromSettings('[]').Error).toMatch(/object/);
        expect(SyncVisibilityFromSettings('42').Error).toMatch(/object/);
    });

    it('defaults to Private, which is what every synced row was before the setting existed', () => {
        expect(SyncVisibilityFromSettings(null)).toEqual({ Visibility: 'Private' });
        expect(SyncVisibilityFromSettings('')).toEqual({ Visibility: 'Private' });
        expect(SyncVisibilityFromSettings('{"StoreBody":"Full"}')).toEqual({ Visibility: 'Private' });
    });

    it('honours Internal and an explicit Private', () => {
        expect(SyncVisibilityFromSettings('{"Visibility":"Internal"}')).toEqual({ Visibility: 'Internal' });
        expect(SyncVisibilityFromSettings('{"Visibility":"Private"}')).toEqual({ Visibility: 'Private' });
    });

    it.each([
        ['a value the column does not allow', '{"Visibility":"Public"}'],
        ['the right word in the wrong case', '{"Visibility":"internal"}'],
        ['a value that is not text', '{"Visibility":true}'],
        ['null', '{"Visibility":null}'],
        ['Settings that are not JSON', '{"Visibility":'],
    ])('refuses %s, naming the setting', (_label, settings) => {
        const read = SyncVisibilityFromSettings(settings);
        expect(read.Visibility).toBeUndefined();
        expect(read.Error).toMatch(/Visibility/);
    });
});

describe('ActivityWriter.Write sets the Visibility it is given', () => {
    it.each(['Private', 'Internal'] as const)('%s', async (visibility) => {
        const { provider, saved } = fakeProvider();
        const result = await new ActivityWriter().Write(
            {
                Item: MEETING,
                ConnectionID: '3f2504e0-4f89-41d3-9a0c-0305e82c3301',
                SourceSystem: 'Microsoft365',
                Source: 'Integration',
                Resolved: [],
                Unresolved: [],
                Visibility: visibility,
            },
            provider,
            USER,
        );
        expect(result.Success).toBe(true);
        expect(saved[0]?.['Visibility']).toBe(visibility);
    });
});

describe('DatabaseConsentStore.Withdraw', () => {
    beforeEach(() => {
        H.links = [];
    });

    /**
     * THE CHECK THAT WOULD HAVE CAUGHT #518 ITEM 3. Every field the sync writer sets is either replaced by
     * withdrawal or named here with the reason it may stay. A content field added to the writer later
     * fails this test until someone decides what withdrawal does with it.
     */
    it('replaces every field the sync writer sets, except the ones that hold no content', async () => {
        const KEPT: Record<string, string> = {
            ActivityTypeID: 'what kind of activity, not what it said',
            StartedAt: 'that and when it happened; kept so deal timelines stay whole',
            EndedAt: 'as StartedAt',
            Direction: 'inbound or outbound, no content',
            Status: 'Logged or Cancelled, no content',
            Source: 'how the row was made',
            SourceSystem: 'which provider',
            ActivitySyncConnectionID: 'which connection, needed to find it again',
            LoggedByUserID: 'the run user, an audit field',
        };
        const written = fakeProvider();
        const item: NormalizedItem = { ...MEETING, ExternalThreadID: 'conv-1', Raw: { subject: 'Quarterly review' } };
        await new ActivityWriter().Write(
            { Item: item, ConnectionID: '3f2504e0-4f89-41d3-9a0c-0305e82c3301', SourceSystem: 'Microsoft365', Source: 'Integration', Resolved: [], Unresolved: [], Visibility: 'Internal', StoreBody: 'Full' },
            written.provider,
            USER,
        );
        const { ID, ...asWritten } = written.saved[0];

        expect(written.saveOptions[0]?.SkipRecordChanges).not.toBe(true);
        const withdrawn = fakeProvider({ ...asWritten, SentimentScore: 0.9, MeaningfulnessScore: 4,
            MeaningfulnessScoredAt: new Date('2026-11-11'), MeaningfulnessReason: 'Confidential' });
        expect(await new DatabaseConsentStore(withdrawn.provider, USER).Withdraw(ACTIVITY_ID)).toBeNull();
        const after = withdrawn.saved[0];
        expect(after).toMatchObject({ SentimentScore: null, MeaningfulnessScore: null, MeaningfulnessScoredAt: null, MeaningfulnessReason: null });
        expect(withdrawn.saveOptions).toEqual([{ SkipRecordChanges: true }]);
        expect(withdrawn.commit).toHaveBeenCalledOnce();

        const survived = Object.keys(asWritten).filter((field) => !(field in KEPT) && after[field] === asWritten[field] && asWritten[field] !== null);
        expect(survived, 'fields the writer set that withdrawal left as they were').toEqual([]);
    });

    it('rolls back the link deletion when the history scrub or activity save is refused', async () => {
        const { provider, commit, rollback } = fakeProvider({}, false);
        const remove = vi.fn(async () => true);
        H.links = [{ ID: 'link', Delete: remove }];
        expect(await new DatabaseConsentStore(provider, USER).Withdraw(ACTIVITY_ID)).toMatch(/rolled back/);
        expect(remove).toHaveBeenCalledOnce();
        expect(commit).not.toHaveBeenCalled();
        expect(rollback).toHaveBeenCalledOnce();
    });

    it('clears Location with the other content, and keeps the row Private', async () => {
        const { provider, saved } = fakeProvider({ Location: 'https://teams.example/meet/123', Visibility: 'Internal', Title: 'Quarterly review' });
        expect(await new DatabaseConsentStore(provider, USER).Withdraw(ACTIVITY_ID)).toBeNull();
        expect(saved).toHaveLength(1);
        expect(saved[0]).toMatchObject({ Location: null, Visibility: 'Private', Title: WITHDRAWN_TITLE, Description: null, Details: null });
    });
});

/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { RunView, type IMetadataProvider } from '@memberjunction/core';
import { NormalizeUUID } from '@memberjunction/global';
import { NotWithdrawnActivityFilter } from '@mj-biz-apps/common-entities';
import { COMMON_ENTITIES } from './entity-names';
import { EscapeFilterValue } from './directory-stats';

/** One row of a person's or organization's activity list. */
export interface PartyActivityRow {
    ID: string;
    Title: string;
    StartedAt: string;
    Direction: string;
    Status: string | null;
    ActivityType: string;
    Visibility: string | null;
}

/** The IDs of the activities linked to a record, newest link first. */
export interface PartyActivityIDs {
    IDs: string[];
    /** True when the record has more linked activities than the cap; the list shows the newest. */
    Capped: boolean;
}

const ROW_FIELDS: ReadonlyArray<keyof PartyActivityRow> = ['ID', 'Title', 'StartedAt', 'Direction', 'Status', 'ActivityType', 'Visibility'];

/**
 * Step 1: the activities a person or organization is linked to, through Activity Links (any role:
 * From, To, Attendee, Regarding…). Reads the links entity itself, so its RLS applies, and filters
 * on `(EntityID, RecordID)`, which is indexed. Capped: an account with tens of thousands of synced
 * mails gets its most recently linked activities, and `Capped` says so.
 */
export async function LoadPartyActivityIDs(entityName: string, recordID: string, cap: number, provider: IMetadataProvider): Promise<PartyActivityIDs> {
    const entity = provider.EntityByName(entityName);
    if (!entity) throw new Error(`LoadPartyActivityIDs: entity '${entityName}' is not in metadata`);
    if (!recordID) throw new Error('LoadPartyActivityIDs: a record ID is required');
    const result = await RunView.FromMetadataProvider(provider).RunView<{ ActivityID: string }>({
        EntityName: COMMON_ENTITIES.ActivityLink,
        Fields: ['ActivityID'],
        ExtraFilter: `EntityID = '${EscapeFilterValue(entity.ID)}' AND RecordID = '${EscapeFilterValue(recordID)}'`,
        OrderBy: '__mj_CreatedAt DESC',
        // One over the cap tells "exactly cap" from "more than cap".
        MaxRows: cap + 1,
        // A full read would otherwise make MJ count every link of the record, which nothing reads.
        SkipTotalRowCount: true,
        ResultType: 'simple',
        CacheLocal: false,
    }, provider.CurrentUser);
    if (!result.Success) {
        throw new Error(`Could not load the activities linked to this record: ${result.ErrorMessage ?? 'unknown error'}`);
    }
    // A participant can hold two roles on one activity (To and Cc); list the activity once. The cap
    // is judged on the link rows read, not on the distinct IDs: duplicates must not hide a cut list.
    const links = result.Results ?? [];
    const ids = [...new Set(links.map((r) => NormalizeUUID(r.ActivityID)))];
    return { IDs: ids.slice(0, cap), Capped: links.length > cap };
}

/**
 * Step 2: one page of those activities, newest first, with the total the user can see. Activity
 * RLS applies here, so a private activity of someone else's is neither listed nor counted.
 */
export async function LoadPartyActivityPage(ids: readonly string[], startRow: number, pageSize: number, provider: IMetadataProvider): Promise<{ Rows: PartyActivityRow[]; Total: number }> {
    if (ids.length === 0) return { Rows: [], Total: 0 };
    const result = await RunView.FromMetadataProvider(provider).RunView<PartyActivityRow>({
        EntityName: COMMON_ENTITIES.Activity,
        Fields: [...ROW_FIELDS],
        ExtraFilter: `ID IN (${ids.map((id) => `'${EscapeFilterValue(id)}'`).join(', ')}) AND ${NotWithdrawnActivityFilter()}`,
        OrderBy: 'StartedAt DESC, ID DESC',
        StartRow: startRow,
        MaxRows: pageSize,
        ResultType: 'simple',
        CacheLocal: false,
    }, provider.CurrentUser);
    if (!result.Success) {
        throw new Error(`Could not load activities: ${result.ErrorMessage ?? 'unknown error'}`);
    }
    return { Rows: result.Results ?? [], Total: result.TotalRowCount ?? result.Results?.length ?? 0 };
}

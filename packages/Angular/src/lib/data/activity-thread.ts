/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { RunView, type IMetadataProvider, type RunViewParams } from '@memberjunction/core';
import { COMMON_ENTITIES } from './entity-names';
import { EscapeFilterValue } from './directory-stats';

/** One node of an activity thread, as the hierarchy tree renders it. */
export interface ActivityThreadNode {
    ID: string;
    ParentActivityID: string | null;
    Title: string;
    ActivityType: string;
    /** A simple-result date: an ISO string, or a Date once the provider has converted it. */
    StartedAt: string | Date;
}

/** One row of the thread chart: only what a person should read in the node's details. */
export interface ActivityThreadChartRow {
    ID: string;
    ParentID: string | null;
    Name: string;
    ActivityType: string;
    Started: string;
}

/**
 * The thread chart's rows. MJ's hierarchy tree lists every field of a row in the node's details,
 * except a fixed set (`ID`, `ParentID`, `Name`, ...), and prints objects as JSON. So the rows carry
 * the parent as `ParentID`, the title as `Name`, and the start as text: no raw GUID, no JSON date
 * (#542 item D).
 */
export function ToThreadChartRows(nodes: readonly ActivityThreadNode[], formatDate: (when: Date) => string): ActivityThreadChartRow[] {
    return nodes.map((n) => ({
        ID: n.ID,
        ParentID: n.ParentActivityID,
        Name: n.Title,
        ActivityType: n.ActivityType,
        Started: startedText(n.StartedAt, formatDate),
    }));
}

// A simple-result date can arrive as an ISO string or a Date; both construct the same Date.
function startedText(value: string | Date | null | undefined, formatDate: (when: Date) => string): string {
    if (!value) return '';
    const when = new Date(value);
    return Number.isNaN(when.getTime()) ? '' : formatDate(when);
}

/** The fields of the open record that place it in a thread; all come with a normal record load. */
export interface ActivityThreadAnchor {
    ID: string;
    ParentActivityID: string | null;
    /** `/root/…/parent/self/`, computed by the view for the one loaded row. */
    ParentActivityIDPath: string | null;
    ParentActivityIDChildCount: number | null;
}

export interface ActivityThread {
    Nodes: ActivityThreadNode[];
    /** True when the thread was cut at {@link MAX_THREAD_DEPTH} levels or {@link MAX_THREAD_NODES} nodes. */
    Truncated: boolean;
}

/** Deepest reply chain loaded. Mail threads rarely pass 10; the cap keeps a cycle or a bad import finite. */
export const MAX_THREAD_DEPTH = 25;
/** Most nodes loaded for one thread; past this the tree is unreadable anyway. */
export const MAX_THREAD_NODES = 500;

const NODE_FIELDS: ReadonlyArray<keyof ActivityThreadNode> = ['ID', 'ParentActivityID', 'Title', 'ActivityType', 'StartedAt'];

/** True when the record has a parent or replies, i.e. there is a thread to show. */
export function IsActivityInThread(anchor: ActivityThreadAnchor | null | undefined): boolean {
    return !!anchor && (!!anchor.ParentActivityID || (anchor.ParentActivityIDChildCount ?? 0) > 0);
}

/** The thread's root: the first ID in the record's own hierarchy path, or the record itself. */
export function ThreadRootID(anchor: ActivityThreadAnchor): string {
    const first = (anchor.ParentActivityIDPath ?? '').split('/').find((part) => part.length > 0);
    return first ?? anchor.ID;
}

/**
 * Loads the whole thread the record belongs to, from its root down.
 *
 * The old panel filtered `vwActivities` on `RootParentActivityID`. The view computes that column
 * per row with a table-valued function, so SQL Server evaluated it for every activity before it
 * could filter: 17 s and 68M logical reads at 350k activities, for a record with no thread at all
 * (#542 items 6/7). Here every query filters on `ID` or `ParentActivityID`, both indexed: one
 * query per level, which for a mail thread is a handful.
 */
export async function LoadActivityThread(anchor: ActivityThreadAnchor, provider: IMetadataProvider): Promise<ActivityThread> {
    const rv = RunView.FromMetadataProvider(provider);
    const rootID = ThreadRootID(anchor);
    const first = await rv.RunViews<ActivityThreadNode>([nodeQuery(`ID = '${EscapeFilterValue(rootID)}'`), childrenQuery([rootID])], provider.CurrentUser);
    assertLevel(first, rootID, 0);
    const nodes = [...(first[0].Results ?? []), ...(first[1].Results ?? [])];
    let frontier = (first[1].Results ?? []).map((n) => n.ID);
    for (let depth = 2; frontier.length > 0; depth++) {
        if (depth > MAX_THREAD_DEPTH || nodes.length >= MAX_THREAD_NODES) {
            return { Nodes: nodes.slice(0, MAX_THREAD_NODES), Truncated: true };
        }
        const level = await rv.RunViews<ActivityThreadNode>([childrenQuery(frontier)], provider.CurrentUser);
        assertLevel(level, rootID, depth);
        const children = level[0].Results ?? [];
        nodes.push(...children);
        frontier = children.map((n) => n.ID);
    }
    return { Nodes: nodes.slice(0, MAX_THREAD_NODES), Truncated: nodes.length > MAX_THREAD_NODES };
}

function nodeQuery(filter: string): RunViewParams {
    return {
        EntityName: COMMON_ENTITIES.Activity,
        Fields: [...NODE_FIELDS],
        ExtraFilter: filter,
        OrderBy: 'StartedAt ASC, ID ASC',
        MaxRows: MAX_THREAD_NODES,
        ResultType: 'simple',
        CacheLocal: false,
    };
}

function childrenQuery(parentIDs: readonly string[]): RunViewParams {
    return nodeQuery(`ParentActivityID IN (${parentIDs.map((id) => `'${EscapeFilterValue(id)}'`).join(', ')})`);
}

function assertLevel(results: ReadonlyArray<{ Success: boolean; ErrorMessage?: string }>, rootID: string, depth: number): void {
    const failed = results.find((r) => !r.Success);
    if (failed) {
        throw new Error(`Could not load the thread rooted at ${rootID} (level ${depth}): ${failed.ErrorMessage ?? 'unknown error'}`);
    }
}

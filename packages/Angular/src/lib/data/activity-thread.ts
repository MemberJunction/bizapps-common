/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { RunView, type IMetadataProvider, type RunViewParams } from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';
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
    // A parent the user cannot see (RLS) is not in the list; the tree would drop the child, so it
    // becomes a root instead. LoadActivityThread already re-points the open record's own chain.
    const present = new Set(nodes.map((n) => NormalizeUUID(n.ID)));
    return nodes.map((n) => ({
        ID: n.ID,
        ParentID: n.ParentActivityID && present.has(NormalizeUUID(n.ParentActivityID)) ? n.ParentActivityID : null,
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

// ResourceGuard: deepest reply chain loaded. Mail threads rarely pass 10; the cap keeps a bad import finite.
export const MAX_THREAD_DEPTH = 25;
// ResourceGuard: most nodes loaded for one thread; past this the tree is unreadable anyway.
export const MAX_THREAD_NODES = 500;

const NODE_FIELDS: ReadonlyArray<keyof ActivityThreadNode> = ['ID', 'ParentActivityID', 'Title', 'ActivityType', 'StartedAt'];

/** True when the record has a parent or replies, i.e. there is a thread to show. */
export function IsActivityInThread(anchor: ActivityThreadAnchor | null | undefined): boolean {
    return !!anchor && (!!anchor.ParentActivityID || (anchor.ParentActivityIDChildCount ?? 0) > 0);
}

/** The thread's root: the first ID in the record's own hierarchy path, or the record itself. */
export function ThreadRootID(anchor: ActivityThreadAnchor): string {
    return threadPathIDs(anchor)[0];
}

/** The record's chain from the root down to the record itself (`/root/…/parent/self/`). */
function threadPathIDs(anchor: ActivityThreadAnchor): string[] {
    const ids = (anchor.ParentActivityIDPath ?? '').split('/').filter((part) => part.length > 0);
    return ids.some((id) => UUIDsEqual(id, anchor.ID)) ? ids : [...ids, anchor.ID];
}

/**
 * Loads the whole thread the record belongs to, from its root down.
 *
 * The old panel filtered `vwActivities` on `RootParentActivityID`. The view computes that column
 * per row with a table-valued function, so SQL Server evaluated it for every activity before it
 * could filter: 17 s and 68M logical reads at 350k activities, for a record with no thread at all
 * (#542 items 6/7). Here every query filters on `ID` or `ParentActivityID`, both indexed: one
 * query per level, which for a mail thread is a handful.
 *
 * The walk starts from every activity on the record's own path, not only the root: when RLS hides
 * an ancestor in the middle, a walk from the root alone would never reach the open record. Each
 * activity is listed once, so a parent cycle in bad data neither repeats nodes nor runs away.
 */
export async function LoadActivityThread(anchor: ActivityThreadAnchor, provider: IMetadataProvider): Promise<ActivityThread> {
    const rv = RunView.FromMetadataProvider(provider);
    const path = threadPathIDs(anchor);
    const rootID = path[0];
    const walk = new ThreadWalk();
    const first = await rv.RunViews<ActivityThreadNode>([nodeQuery(`ID IN (${idList(path)})`, path.length), childrenQuery(path, walk.Budget)], provider.CurrentUser);
    assertLevel(first, rootID, 0, 2);
    walk.Add(first[0].Results ?? []);
    let frontier = walk.Add(first[1].Results ?? []);
    for (let depth = 2; frontier.length > 0 && !walk.Full; depth++) {
        if (depth > MAX_THREAD_DEPTH) return { Nodes: walk.Nodes(path), Truncated: true };
        const level = await rv.RunViews<ActivityThreadNode>([childrenQuery(frontier, walk.Budget)], provider.CurrentUser);
        assertLevel(level, rootID, depth, 1);
        frontier = walk.Add(level[0].Results ?? []);
    }
    return { Nodes: walk.Nodes(path), Truncated: walk.Full };
}

/** The nodes read so far, each once, with room for one past the cap to tell "exactly full" from "more". */
class ThreadWalk {
    private readonly seen = new Set<string>();
    private readonly nodes: ActivityThreadNode[] = [];

    /** Rows to ask for next: what still fits, plus one to see whether there is more. */
    public get Budget(): number {
        return Math.max(MAX_THREAD_NODES - this.nodes.length, 0) + 1;
    }

    /** True once more than the cap has been read. */
    public get Full(): boolean {
        return this.nodes.length > MAX_THREAD_NODES;
    }

    /** Adds the rows not seen yet and returns their IDs (the next frontier). */
    public Add(rows: readonly ActivityThreadNode[]): string[] {
        const added: string[] = [];
        for (const row of rows) {
            const key = NormalizeUUID(row.ID);
            if (this.seen.has(key)) continue;
            this.seen.add(key);
            this.nodes.push(row);
            added.push(row.ID);
        }
        return added;
    }

    /**
     * The nodes, capped, with the record's own chain re-pointed past hidden ancestors: a path node
     * whose parent the user cannot see hangs off the nearest ancestor they can.
     */
    public Nodes(path: readonly string[]): ActivityThreadNode[] {
        const kept = this.nodes.slice(0, MAX_THREAD_NODES);
        const visible = new Set(kept.map((n) => NormalizeUUID(n.ID)));
        const onPath = path.map((id) => NormalizeUUID(id));
        return kept.map((node) => {
            const at = onPath.indexOf(NormalizeUUID(node.ID));
            if (at <= 0 || !node.ParentActivityID || visible.has(NormalizeUUID(node.ParentActivityID))) return node;
            const ancestor = path.slice(0, at).reverse().find((id) => visible.has(NormalizeUUID(id)));
            return { ...node, ParentActivityID: ancestor ?? null };
        });
    }
}

function nodeQuery(filter: string, maxRows: number): RunViewParams {
    return {
        EntityName: COMMON_ENTITIES.Activity,
        Fields: [...NODE_FIELDS],
        ExtraFilter: filter,
        OrderBy: 'StartedAt ASC, ID ASC',
        MaxRows: maxRows,
        // A full page would otherwise make MJ count every match, which nothing reads.
        SkipTotalRowCount: true,
        ResultType: 'simple',
        CacheLocal: false,
    };
}

function childrenQuery(parentIDs: readonly string[], maxRows: number): RunViewParams {
    return nodeQuery(`ParentActivityID IN (${idList(parentIDs)})`, maxRows);
}

function idList(ids: readonly string[]): string {
    return ids.map((id) => `'${EscapeFilterValue(id)}'`).join(', ');
}

function assertLevel(results: ReadonlyArray<{ Success: boolean; ErrorMessage?: string }>, rootID: string, depth: number, expected: number): void {
    if (results.length !== expected) {
        throw new Error(`Could not load the thread rooted at ${rootID} (level ${depth}): expected ${expected} results, got ${results.length}`);
    }
    const failed = results.find((r) => !r.Success);
    if (failed) {
        throw new Error(`Could not load the thread rooted at ${rootID} (level ${depth}): ${failed.ErrorMessage ?? 'unknown error'}`);
    }
}

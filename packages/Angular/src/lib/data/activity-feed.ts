/**
 * Copyright (c) MemberJunction.com
 * SPDX-License-Identifier: BUSL-1.1
 */
import { RunView, type IMetadataProvider, type RunViewParams } from '@memberjunction/core';
import { NormalizeUUID } from '@memberjunction/global';
import { AddDays, CommonEngine, NotWithdrawnActivityFilter } from '@mj-biz-apps/common-entities';
import type { PeriodWindow } from '../components/dashboard-filter-bar/dashboard-period';
import { COMMON_ENTITIES } from './entity-names';
import { EscapeFilterValue, EscapeLikeValue } from './directory-stats';

/**
 * The Activities page's server-side feed.
 *
 * The page used to load the newest N activities once and then count, filter and search that window
 * in the browser, so on a host with hundreds of thousands of activities every figure described the
 * window, not the data, and anything older than it could not be found (#542). Every number and
 * every match now comes from the database.
 *
 * The page and the counts are separate requests on purpose. Activities carry a record-grant RLS
 * predicate; a count has to evaluate it on every visible row (about 16 s at 350k activities), while
 * a page that follows IX_Activity_StartedAt stops after its rows (under 0.1 s). So the timeline
 * shows at once and the KPI figures follow.
 */

/** One feed row: the narrow, read-only projection the timeline and drawer render. */
export interface ActivityFeedRow {
    ID: string;
    Title: string;
    Description: string | null;
    StartedAt: string;
    EndedAt: string | null;
    Direction: 'Inbound' | 'Internal' | 'Outbound';
    Status: string;
    Outcome: string | null;
    Location: string | null;
    Visibility: string | null;
    ActivityTypeID: string;
    ActivityType: string;
    Source: string;
    SourceSystem: string | null;
    LoggedByUser: string | null;
    ActivitySyncConnectionID: string | null;
    ArtifactID: string | null;
    Artifact?: string | null;
    __mj_CreatedAt: string;
}

/** The type chips on the page. `all` applies no type filter. */
export type ActivityFeedTypeKey = 'all' | 'call' | 'meeting' | 'email' | 'note';

export interface ActivityFeedQuery {
    TypeKey: ActivityFeedTypeKey;
    /** The period the filter bar selected; both bounds are inclusive `YYYY-MM-DD` or null. */
    Window: PeriodWindow;
    Search: string;
    /** Most activities a participant search may match through Activity Links. */
    LinkedMatchCap: number;
}

/** A resolved filter: the `ExtraFilter` every page and count of one query shares. */
export interface ActivityFeedFilter {
    /** Null when the filter can match nothing (a type chip with no matching Activity Type). */
    ExtraFilter: string | null;
    /** True when a participant search matched more linked activities than `LinkedMatchCap`. */
    LinkedMatchesCapped: boolean;
    /** The type chip the filter applies, so the counts can skip legs the chip already decides. */
    TypeKey: ActivityFeedTypeKey;
}

export interface ActivityFeedCounts {
    Total: number;
    Calls: number;
    Meetings: number;
    Scheduled: number;
}

export interface ActivityFeedPage {
    Rows: ActivityFeedRow[];
    /** True when the page came back full, so another page may follow. */
    MayHaveMore: boolean;
}

export const ACTIVITY_FEED_FIELDS: ReadonlyArray<keyof ActivityFeedRow> = [
    'ID', 'Title', 'Description', 'StartedAt', 'EndedAt', 'Direction', 'Status', 'Outcome', 'Location',
    'Visibility', 'ActivityTypeID', 'ActivityType', 'Source', 'SourceSystem', 'LoggedByUser',
    'ActivitySyncConnectionID', 'ArtifactID', 'Artifact', '__mj_CreatedAt',
];

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const DOMAIN_PATTERN = /^(?!-)[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$/i;

/**
 * Resolves the query into the filter its pages and counts share. A participant search (an email
 * address or a domain) is looked up here, once per filter change, not once per page.
 */
export async function ResolveActivityFeedFilter(query: ActivityFeedQuery, provider: IMetadataProvider): Promise<ActivityFeedFilter> {
    const linked = await FindLinkedActivityIDs(query.Search, query.LinkedMatchCap, provider);
    return { ExtraFilter: BuildActivityFeedFilter(query, linked.IDs), LinkedMatchesCapped: linked.Capped, TypeKey: query.TypeKey };
}

/**
 * Loads one page of the feed. It asks for no total: MJ would otherwise count every row the filter
 * and RLS allow, which is the slow half of the work. Throws when the query fails, so the page
 * shows the error instead of an empty list.
 */
export async function LoadActivityFeedPage(filter: ActivityFeedFilter, startRow: number, pageSize: number, provider: IMetadataProvider): Promise<ActivityFeedPage> {
    if (filter.ExtraFilter === null) return { Rows: [], MayHaveMore: false };
    const result = await RunView.FromMetadataProvider(provider).RunView<ActivityFeedRow>({
        EntityName: COMMON_ENTITIES.Activity,
        Fields: [...ACTIVITY_FEED_FIELDS],
        ExtraFilter: filter.ExtraFilter,
        // ID ASC, not DESC: IX_Activity_StartedAt is (StartedAt DESC) on a table clustered by ID, so
        // its rows are already in this order and the query stops after one page. With ID DESC SQL
        // Server sorts every matching row first, and under RLS that took 15.7 s instead of 86 ms.
        OrderBy: 'StartedAt DESC, ID ASC',
        StartRow: startRow,
        MaxRows: pageSize,
        SkipTotalRowCount: true,
        ResultType: 'simple',
        CacheLocal: false,
    }, provider.CurrentUser);
    assertFeedResults([result], ['activity page']);
    const rows = result.Results ?? [];
    return { Rows: rows, MayHaveMore: rows.length === pageSize };
}

/**
 * The KPI counts for a filter, in one batched request. Throws, naming the count, when one fails.
 * A type chip already decides some legs: with "Calls" chosen the call count is the total and the
 * meeting count is 0, so those are not sent. Each count is a full RLS pass (#542 item 2).
 */
export async function LoadActivityFeedCounts(filter: ActivityFeedFilter, provider: IMetadataProvider): Promise<ActivityFeedCounts> {
    if (filter.ExtraFilter === null) return { Total: 0, Calls: 0, Meetings: 0, Scheduled: 0 };
    const base = filter.ExtraFilter;
    const calls = typeLeg(filter.TypeKey, 'call');
    const meetings = typeLeg(filter.TypeKey, 'meeting');
    const legs: Array<{ name: string; extra: string }> = [{ name: 'total count', extra: '' }];
    if (calls.Kind === 'query') legs.push({ name: 'call count', extra: calls.Clause });
    if (meetings.Kind === 'query') legs.push({ name: 'meeting count', extra: meetings.Clause });
    legs.push({ name: 'scheduled count', extra: `Status = 'Scheduled'` });
    const results = await RunView.FromMetadataProvider(provider).RunViews(
        legs.map((leg): RunViewParams => ({
            EntityName: COMMON_ENTITIES.Activity,
            ExtraFilter: leg.extra ? `${base} AND ${leg.extra}` : base,
            ResultType: 'count_only',
            CacheLocal: false,
        })),
        provider.CurrentUser,
    );
    assertFeedResults(results, legs.map((leg) => leg.name));
    const counted = new Map(legs.map((leg, i) => [leg.name, results[i].TotalRowCount ?? 0]));
    const total = counted.get('total count') ?? 0;
    const resolve = (leg: TypeLeg, name: string): number => (leg.Kind === 'none' ? 0 : leg.Kind === 'all' ? total : counted.get(name) ?? 0);
    return { Total: total, Calls: resolve(calls, 'call count'), Meetings: resolve(meetings, 'meeting count'), Scheduled: counted.get('scheduled count') ?? 0 };
}

/** How a call or meeting count relates to the chosen chip: none of it, all of it, or a query. */
type TypeLeg = { Kind: 'none' } | { Kind: 'all' } | { Kind: 'query'; Clause: string };

function typeLeg(chosen: ActivityFeedTypeKey, leg: 'call' | 'meeting'): TypeLeg {
    const legIDs = activityTypeIDs(leg);
    const chosenIDs = chosen === 'all' ? null : new Set(activityTypeIDs(chosen));
    const ids = chosenIDs ? legIDs.filter((id) => chosenIDs.has(id)) : legIDs;
    if (ids.length === 0) return { Kind: 'none' };
    if (chosenIDs && ids.length === chosenIDs.size) return { Kind: 'all' };
    return { Kind: 'query', Clause: typeIDClause(ids) };
}

function assertFeedResults(results: ReadonlyArray<{ Success: boolean; ErrorMessage?: string }>, names: readonly string[]): void {
    if (results.length !== names.length) {
        throw new Error(`Activities feed: expected ${names.length} results, got ${results.length}`);
    }
    const failed = results.findIndex((r) => !r.Success);
    if (failed >= 0) {
        throw new Error(`Activities feed: the ${names[failed]} query failed: ${results[failed].ErrorMessage ?? 'unknown error'}`);
    }
}

/**
 * The feed's `ExtraFilter`, or null when the filter can match nothing (a type chip with no
 * matching Activity Type). Withdrawn activities are always left out: they keep their row for the
 * records that point at them, but they have no content left to show.
 */
export function BuildActivityFeedFilter(query: Pick<ActivityFeedQuery, 'TypeKey' | 'Window' | 'Search'>, linkedIDs: readonly string[]): string | null {
    const parts = [NotWithdrawnActivityFilter()];
    if (query.TypeKey !== 'all') {
        const clause = ActivityTypeClause(query.TypeKey);
        if (clause === null) return null;
        parts.push(clause);
    }
    parts.push(...windowClauses(query.Window));
    const search = searchClause(query.Search, linkedIDs);
    if (search) parts.push(search);
    return parts.join(' AND ');
}

/**
 * `ActivityTypeID IN (...)` for the Activity Types whose name or code contains `key`, from the
 * CommonEngine taxonomy cache, or null when none do. Matching by name keeps the chips' meaning
 * from before (a type named "Phone call" counts as a call) without a query per chip.
 */
export function ActivityTypeClause(key: Exclude<ActivityFeedTypeKey, 'all'>): string | null {
    const ids = activityTypeIDs(key);
    return ids.length ? typeIDClause(ids) : null;
}

/** The normalized IDs of the Activity Types whose name or code contains `key`. */
function activityTypeIDs(key: Exclude<ActivityFeedTypeKey, 'all'>): string[] {
    return CommonEngine.Instance.ActivityTypes
        .filter((t) => `${t.Name ?? ''} ${t.Code ?? ''}`.toLowerCase().includes(key))
        .map((t) => NormalizeUUID(t.ID));
}

function typeIDClause(ids: readonly string[]): string {
    return `ActivityTypeID IN (${ids.map((id) => `'${EscapeFilterValue(id)}'`).join(', ')})`;
}

function windowClauses(window: PeriodWindow): string[] {
    const parts: string[] = [];
    if (window.Start) parts.push(`StartedAt >= '${EscapeFilterValue(window.Start)}'`);
    // End is an inclusive day, so the bound is the start of the next day: a plain date literal,
    // which every database reads the same way.
    if (window.End) parts.push(`StartedAt < '${EscapeFilterValue(AddDays(window.End, 1))}'`);
    return parts;
}

/**
 * A participant search (an email address or domain that names linked people, organizations or
 * addresses) matches those activities; any other term matches the text columns. The two are not
 * ORed: MJ binds the ID list as OPENJSON, and `text LIKE … OR ID IN (OPENJSON)` re-reads the list
 * for every row it scans (27 s under RLS at 350k activities, against 0.4 s for either half alone).
 * A domain-shaped term that names no one, such as "contract.pdf", still searches text.
 */
function searchClause(raw: string, linkedIDs: readonly string[]): string | null {
    const term = raw.trim();
    if (!term) return null;
    if (linkedIDs.length) {
        return `ID IN (${linkedIDs.map((id) => `'${EscapeFilterValue(id)}'`).join(', ')})`;
    }
    const like = `N'%${EscapeLikeValue(term)}%'`;
    return `(${['Title', 'Description', 'Outcome', 'Location'].map((f) => `${f} LIKE ${like}`).join(' OR ')})`;
}

/**
 * The activities a participant search reaches through Activity Links, when the term is an email
 * address or a domain. Participants are not columns on Activity, so a text match alone can never
 * find "everything with alice@contoso.com" (#542 item 3).
 *
 * Two steps, both RLS-safe: resolve the people/organizations (and unresolved email identities) the
 * term names, then read the links that point at them. No subquery over an RLS-filtered view is
 * embedded in a filter. Both steps are capped, newest link first; `Capped` says when the cap bound.
 */
export async function FindLinkedActivityIDs(raw: string, cap: number, provider: IMetadataProvider): Promise<{ IDs: string[]; Capped: boolean }> {
    const term = raw.trim().toLowerCase();
    const isEmail = EMAIL_PATTERN.test(term);
    if (!isEmail && !DOMAIN_PATTERN.test(term)) {
        return { IDs: [], Capped: false };
    }
    const rv = RunView.FromMetadataProvider(provider);
    const parties = await rv.RunViews<PartyRow>(partyLookupBatch(term, isEmail, cap), provider.CurrentUser);
    assertFeedResults(parties, ['people lookup', 'organization lookup', 'email identity lookup']);
    const [people, orgs, identities] = parties.map((r) => r.Results ?? []);
    let links: PartyRow[] = [];
    const recordFilter = linkedRecordFilter(provider, people.slice(0, cap).map((p) => p.ID), orgs.slice(0, cap).map((o) => o.ID));
    if (recordFilter) {
        const read = await rv.RunView<PartyRow>({
            EntityName: COMMON_ENTITIES.ActivityLink, Fields: [...LINK_ROW_FIELDS], ExtraFilter: recordFilter,
            OrderBy: '__mj_CreatedAt DESC', MaxRows: cap + 1, SkipTotalRowCount: true, ResultType: 'simple', CacheLocal: false,
        }, provider.CurrentUser);
        assertFeedResults([read], ['linked record lookup']);
        links = read.Results ?? [];
    }
    const ids = NewestActivityIDs([...identities, ...links]);
    // Every read asks for one row past the cap, so a full read means rows were left out. Judged on
    // rows read, not distinct IDs: one activity linked twice (To and Cc) must not hide a cut list.
    const cut = [people, orgs, identities, links].some((rows) => rows.length > cap);
    return { IDs: ids.slice(0, cap), Capped: cut || ids.length > cap };
}

/** A row of the party lookups: a person or organization (`ID`) or a link (`ActivityID`). */
interface PartyRow { ID?: string; ActivityID?: string; __mj_CreatedAt?: string | Date }

const LINK_ROW_FIELDS = ['ActivityID', '__mj_CreatedAt'] as const;

/**
 * The distinct activity IDs of link rows, newest link first. Unresolved-address links and record
 * links come from two reads; merged by creation time, the cap keeps the newest of both, so "the
 * most recently linked" stays true whichever kind of link is newer.
 */
export function NewestActivityIDs(rows: readonly PartyRow[]): string[] {
    // A simple-result date arrives as a Date or an ISO string; compare instants, missing ones last.
    const time = (row: PartyRow): number => (row.__mj_CreatedAt ? new Date(row.__mj_CreatedAt).getTime() || 0 : 0);
    const sorted = [...rows].sort((a, b) => time(b) - time(a));
    const ids = new Set<string>();
    for (const row of sorted) {
        if (row.ActivityID) ids.add(NormalizeUUID(row.ActivityID));
    }
    return [...ids];
}

function partyLookupBatch(term: string, isEmail: boolean, cap: number): RunViewParams[] {
    const value = EscapeFilterValue(term);
    const domain = isEmail ? term.slice(term.indexOf('@') + 1) : term;
    // One past the cap tells "exactly cap" from "more". SkipTotalRowCount: a full page would
    // otherwise make MJ count every match, which nothing reads.
    const simple = { ResultType: 'simple' as const, CacheLocal: false, MaxRows: cap + 1, SkipTotalRowCount: true };
    return [
        { ...simple, EntityName: COMMON_ENTITIES.Person, Fields: ['ID'], ExtraFilter: isEmail ? `Email = '${value}'` : `EmailDomain = '${value}'` },
        // An address names one person, not their whole organization.
        { ...simple, EntityName: COMMON_ENTITIES.Organization, Fields: ['ID'], ExtraFilter: isEmail ? '1 = 0' : `WebsiteDomain = '${EscapeFilterValue(domain)}'` },
        {
            ...simple, EntityName: COMMON_ENTITIES.ActivityLink, Fields: [...LINK_ROW_FIELDS], OrderBy: '__mj_CreatedAt DESC',
            ExtraFilter: isEmail
                ? `IdentityKind = 'Email' AND IdentityValue = '${value}'`
                : `IdentityKind = 'Email' AND IdentityValue LIKE N'%@${EscapeLikeValue(domain)}'`,
        },
    ];
}

function linkedRecordFilter(provider: IMetadataProvider, personIDs: Array<string | undefined>, orgIDs: Array<string | undefined>): string | null {
    const clause = (entityName: string, ids: Array<string | undefined>): string | null => {
        const list = ids.filter((id): id is string => !!id).map((id) => `'${EscapeFilterValue(id)}'`);
        const entity = provider.EntityByName(entityName);
        if (!list.length) return null;
        if (!entity) throw new Error(`Activities feed: entity '${entityName}' is not in metadata`);
        return `(EntityID = '${EscapeFilterValue(entity.ID)}' AND RecordID IN (${list.join(', ')}))`;
    };
    const parts = [clause(COMMON_ENTITIES.Person, personIDs), clause(COMMON_ENTITIES.Organization, orgIDs)].filter((p): p is string => !!p);
    return parts.length ? parts.join(' OR ') : null;
}

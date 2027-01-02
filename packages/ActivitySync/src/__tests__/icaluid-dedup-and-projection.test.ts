/**
 * Comprehensive unit & integration-harness tests for:
 * - `ICalUIDKey` lowercase SQL Server + PostgreSQL parity & deterministic hashing
 * - Multi-mailbox calendar deduplication & recurring-series occurrence disambiguation
 * - Concurrent write serialization & DB unique-constraint conflict resolution (H1)
 * - Withdrawal-safe enrichment revalidation & shared lock coordination (H2)
 * - Cross-source tagged-consent correlation (`DatabaseConsentStore.ConsentedActivities`) (H3)
 * - Historical `ICalUID = NULL` lazy backfill on exact ExternalID replay (H4)
 * - Tagged recurring occurrence disambiguation (`StableExternalId`) (H5)
 * - 51st+ recurring occurrence deduplication with real `MaxRows` enforcement (H6)
 * - Non-destructive `Details` / `Description` merge, multi-role links, failed-load failure,
 *   and `SourceLink` fallback identity retention (M4, M5, M6, M8).
 */
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type { DatabaseProviderBase, IMetadataProvider, UserInfo } from '@memberjunction/core';
import { NormalizeUUID, UUIDsEqual } from '@memberjunction/global';

import { createInMemoryLockProvider } from './lock-mock.js';

interface StoredActivity {
    ID: string;
    ActivityTypeID: string;
    Title: string;
    Description: string | null;
    Location: string | null;
    StartedAt: Date;
    EndedAt: Date | null;
    Status: string;
    Direction: string;
    Visibility: string;
    Source: string;
    SourceSystem: string | null;
    ExternalID: string | null;
    ExternalThreadID: string | null;
    ICalUID: string | null;
    Details: string | null;
    LoggedByUserID: string;
    ActivitySyncConnectionID: string | null;
    __mj_CreatedAt: Date;
}

interface StoredLink {
    ID: string;
    ActivityID: string;
    Role: string;
    Sequence: number;
    EntityID: string | null;
    RecordID: string | null;
    IdentityKind: string | null;
    IdentityValue: string | null;
}

interface StoredRun {
    ID: string;
    ActivitySyncConnectionID: string;
}

interface StoredRunDetail {
    ID: string;
    ActivitySyncRunID: string;
    ExternalID: string;
    ExternalThreadID?: string | null;
    ActivityID?: string | null;
    Decision: string;
    DecidedByStage: string;
    Reason: string | null;
    OccurredAt?: Date | null;
    __mj_CreatedAt: Date;
}

const CONN_A = '3f2504e0-4f89-41d3-9a0c-0305e82c3301';
const CONN_B = '3f2504e0-4f89-41d3-9a0c-0305e82c3302';
const TYPE_ID = '9a1f8c22-51de-4f0a-9e77-2b6d0a4c1f31';
const MEETING_TYPE_ID = '66666666-6666-4666-8666-666666666666';
const USER_ID = '11111111-1111-4111-8111-111111111111';
const PERSON_ID = '22222222-2222-4222-8222-222222222222';
const ORG_ID = '33333333-3333-4333-8333-333333333333';
const MEETING_ID = '44444444-4444-4444-8444-444444444444';
const ENTITY_PEOPLE_ID = '55555555-5555-4555-8555-555555555551';
const ENTITY_ORGS_ID = '55555555-5555-4555-8555-555555555552';
const ENTITY_SOURCE_MEETING_ID = '55555555-5555-4555-8555-555555555553';

const ENTITY_MAP: Record<string, { ID: string; Name: string }> = {
    'MJ_BizApps_Common: People': { ID: ENTITY_PEOPLE_ID, Name: 'MJ_BizApps_Common: People' },
    'MJ_BizApps_Common: Organizations': { ID: ENTITY_ORGS_ID, Name: 'MJ_BizApps_Common: Organizations' },
    'Custom: Meetings': { ID: ENTITY_SOURCE_MEETING_ID, Name: 'Custom: Meetings' },
};

let connectionsById = new Map<string, Record<string, unknown>>();
let typeRow: Record<string, unknown> = {};
let activities: StoredActivity[] = [];
let activityLinks: StoredLink[] = [];
let syncRuns: StoredRun[] = [];
let syncRunDetails: StoredRunDetail[] = [];
let nextIdCounter = 1;
let failLoadForActivityID: string | null = null;
let onBeforeActivityLoad: ((id: string) => void) | null = null;

function nextUuid(): string {
    const hex = (nextIdCounter++).toString(16).padStart(12, '0');
    return `aaaaaaaa-aaaa-4aaa-8aaa-${hex}`;
}

function parseSqlStringList(inner: string): string[] {
    const out: string[] = [];
    const re = /'((?:''|[^'])*)'/g;
    let m: RegExpExecArray | null;
    while ((m = re.exec(inner)) !== null) {
        out.push(m[1].replace(/''/g, "'"));
    }
    return out;
}

/**
 * Case-sensitive SQL evaluator (PostgreSQL semantics) that enforces `MaxRows` and
 * timestamp range filters (`StartedAt >= '...' AND StartedAt <= '...'`).
 */
function evalActivityFilter(filter: string, maxRows?: number): StoredActivity[] {
    const extMatch = /SourceSystem\s*=\s*'((?:''|[^'])*)'\s*AND\s*ExternalID\s*=\s*'((?:''|[^'])*)'/.exec(filter);
    const icalEqMatch = /ICalUID\s*=\s*'((?:''|[^'])*)'/.exec(filter);
    const extInMatch = /ExternalID\s+IN\s*\(([^)]+)\)/.exec(filter);
    const icalInMatch = /ICalUID\s+IN\s*\(([^)]+)\)/.exec(filter);
    const idInMatch = /\bID\s+IN\s*\(([^)]+)\)/.exec(filter);
    const typeEqMatch = /ActivityTypeID\s*=\s*'([^']+)'/.exec(filter);
    const startGteMatch = /StartedAt\s*>=\s*'([^']+)'/.exec(filter);
    const startLteMatch = /StartedAt\s*<=\s*'([^']+)'/.exec(filter);
    const nonRecOrWindow = /ExternalThreadID\s+IS\s+NULL\s+OR/.test(filter);
    const excludeWithdrawn = /ExternalID\s+NOT\s+LIKE\s*'withdrawn:%'/i.test(filter);

    const extInSet = extInMatch ? new Set(parseSqlStringList(extInMatch[1])) : null;
    const icalInSet = icalInMatch ? new Set(parseSqlStringList(icalInMatch[1])) : null;
    const idInSet = idInMatch ? new Set(parseSqlStringList(idInMatch[1]).map((id) => NormalizeUUID(id))) : null;
    const minStartMs = startGteMatch ? Date.parse(startGteMatch[1]) : null;
    const maxStartMs = startLteMatch ? Date.parse(startLteMatch[1]) : null;

    const matched = activities.filter((row) => {
        if (excludeWithdrawn && typeof row.ExternalID === 'string' && row.ExternalID.startsWith('withdrawn:')) {
            return false;
        }
        if (typeEqMatch && !UUIDsEqual(row.ActivityTypeID, typeEqMatch[1])) return false;
        if (idInSet && !idInSet.has(NormalizeUUID(row.ID))) return false;
        if (minStartMs !== null && maxStartMs !== null) {
            const inWindow = row.StartedAt.getTime() >= minStartMs && row.StartedAt.getTime() <= maxStartMs;
            if (nonRecOrWindow) {
                if (row.ExternalThreadID !== null && !inWindow) return false;
            } else if (!inWindow) {
                return false;
            }
        }

        if (extMatch) {
            const wantSrc = extMatch[1].replace(/''/g, "'");
            const wantExt = extMatch[2].replace(/''/g, "'");
            return row.SourceSystem === wantSrc && row.ExternalID === wantExt;
        }
        if (icalEqMatch) {
            const wantICal = icalEqMatch[1].replace(/''/g, "'");
            // Deliberately case-sensitive to enforce PostgreSQL parity!
            return row.ICalUID === wantICal;
        }
        const icalLikeMatches = [...filter.matchAll(/ICalUID\s+LIKE\s+'((?:''|[^'])*)'/gi)].map((m) =>
            m[1].replace(/''/g, "'"),
        );
        if (extInSet || icalInSet || icalLikeMatches.length > 0) {
            const hitExt = extInSet !== null && row.ExternalID !== null && extInSet.has(row.ExternalID);
            const hitICal = icalInSet !== null && row.ICalUID !== null && icalInSet.has(row.ICalUID);
            const hitHashed =
                typeof row.ICalUID === 'string' &&
                icalLikeMatches.some((pat) => {
                    if (pat.startsWith('%') && pat.endsWith('%')) return row.ICalUID!.includes(pat.slice(1, -1));
                    if (pat.endsWith('%')) return row.ICalUID!.startsWith(pat.slice(0, -1));
                    return row.ICalUID === pat;
                });
            return hitExt || hitICal || hitHashed;
        }
        return true;
    });

    const ordered = [...matched].sort(
        (a, b) => a.__mj_CreatedAt.getTime() - b.__mj_CreatedAt.getTime() || a.ID.localeCompare(b.ID),
    );
    return typeof maxRows === 'number' && maxRows > 0 ? ordered.slice(0, maxRows) : ordered;
}

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    return {
        ...actual,
        RunView: class {
            public static FromMetadataProvider(): unknown {
                return new this();
        }
        public async RunView(params: { EntityName?: string; ExtraFilter?: string; MaxRows?: number }) {
            const name = params.EntityName ?? '';
            const filter = params.ExtraFilter ?? '';
            if (name === 'MJ_BizApps_Common: Activity Sync Connections') {
                const match = /ID\s*=\s*'([^']+)'/i.exec(filter);
                const row = match ? connectionsById.get(NormalizeUUID(match[1])) : undefined;
                return { Success: true, Results: row ? [row] : [] };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Provider Types') {
                return { Success: true, Results: [typeRow] };
            }
            if (name === 'MJ_BizApps_Common: Activity Types') {
                return { Success: true, Results: [{ ID: MEETING_TYPE_ID }] };
            }
            if (name === 'MJ_BizApps_Common: Activities') {
                return { Success: true, Results: evalActivityFilter(filter, params.MaxRows) };
            }
            if (name === 'MJ_BizApps_Common: Activity Links') {
                const actMatch = /ActivityID\s*=\s*'([^']+)'/i.exec(filter);
                const entMatch = /EntityID\s*=\s*'([^']+)'/i.exec(filter);
                const recMatch = /RecordID\s*=\s*'([^']+)'/i.exec(filter);
                const roleMatch = /Role\s*=\s*'([^']+)'/i.exec(filter);
                let rows = [...activityLinks];
                if (actMatch) rows = rows.filter((l) => UUIDsEqual(l.ActivityID, actMatch[1]));
                if (entMatch) rows = rows.filter((l) => Boolean(l.EntityID) && UUIDsEqual(l.EntityID!, entMatch[1]));
                if (recMatch) rows = rows.filter((l) => Boolean(l.RecordID) && UUIDsEqual(l.RecordID!, recMatch[1]));
                if (roleMatch) rows = rows.filter((l) => l.Role === roleMatch[1]);
                if (typeof params.MaxRows === 'number' && params.MaxRows > 0) rows = rows.slice(0, params.MaxRows);
                return { Success: true, Results: rows };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Runs') {
                const connEqMatch = /ActivitySyncConnectionID\s*=\s*'([^']+)'/i.exec(filter);
                const connNeMatch = /ActivitySyncConnectionID\s*<>\s*'([^']+)'/i.exec(filter);
                let rows = [...syncRuns];
                if (connEqMatch) rows = rows.filter((r) => UUIDsEqual(r.ActivitySyncConnectionID, connEqMatch[1]));
                if (connNeMatch) rows = rows.filter((r) => !UUIDsEqual(r.ActivitySyncConnectionID, connNeMatch[1]));
                return { Success: true, Results: rows };
            }
            if (name === 'MJ_BizApps_Common: Activity Sync Run Details') {
                // L1: Enforce real SQL Decision IN (...), ConsentedSince (__mj_CreatedAt >= ...),
                // ExternalID IN / LOWER(ExternalID) IN/=/LIKE predicates, and explicit OrderBy DESC.
                const runIdsMatch = /ActivitySyncRunID\s+IN\s*\(([^)]+)\)/i.exec(filter);
                const runSet = runIdsMatch
                    ? new Set(parseSqlStringList(runIdsMatch[1]).map((id) => NormalizeUUID(id)))
                    : null;
                const decisionInMatch = /Decision\s+IN\s*\(([^)]+)\)/i.exec(filter);
                const decisionSet = decisionInMatch ? new Set(parseSqlStringList(decisionInMatch[1])) : null;
                const sinceMatch = /__mj_CreatedAt\s*>=\s*'([^']+)'/i.exec(filter);
                const sinceMs = sinceMatch ? Date.parse(sinceMatch[1]) : null;
                const exactInMatch = /(?:^|[\s(])ExternalID\s+IN\s*\(([^)]+)\)/.exec(filter);
                const lowerInMatch = /LOWER\(ExternalID\)\s+IN\s*\(([^)]+)\)/i.exec(filter);
                const lowerEqMatches = [...filter.matchAll(/LOWER\(ExternalID\)\s*=\s*'((?:''|[^'])*)'/gi)].map((m) =>
                    m[1].replace(/''/g, "'"),
                );
                const lowerLikeMatches = [...filter.matchAll(/LOWER\(ExternalID\)\s+LIKE\s+'((?:''|[^'])*)'/gi)].map((m) =>
                    m[1].replace(/''/g, "'"),
                );
                const hasIdPredicate =
                    exactInMatch !== null || lowerInMatch !== null || lowerEqMatches.length > 0 || lowerLikeMatches.length > 0;
                const exactSet = exactInMatch ? new Set(parseSqlStringList(exactInMatch[1])) : null;
                const lowerSet = lowerInMatch ? new Set(parseSqlStringList(lowerInMatch[1])) : null;

                const matchesId = (extId: string): boolean => {
                    if (!hasIdPredicate) return true;
                    if (exactSet?.has(extId)) return true;
                    const low = extId.toLowerCase();
                    if (lowerSet?.has(low)) return true;
                    if (lowerEqMatches.includes(low)) return true;
                    for (const pat of lowerLikeMatches) {
                        if (pat.endsWith('%') && low.startsWith(pat.slice(0, -1))) return true;
                    }
                    return false;
                };

                const rows = syncRunDetails.filter(
                    (d) =>
                        d.DecidedByStage === 'Consent' &&
                        (decisionSet === null || decisionSet.has(d.Decision)) &&
                        (sinceMs === null || d.__mj_CreatedAt.getTime() >= sinceMs) &&
                        (runSet === null || runSet.has(NormalizeUUID(d.ActivitySyncRunID))) &&
                        matchesId(d.ExternalID),
                );
                const orderBy = (params as { OrderBy?: string }).OrderBy ?? '';
                if (/__mj_CreatedAt\s+DESC/i.test(orderBy)) {
                    rows.sort((a, b) => b.__mj_CreatedAt.getTime() - a.__mj_CreatedAt.getTime());
                } else if (/__mj_CreatedAt\s+ASC/i.test(orderBy)) {
                    rows.sort((a, b) => a.__mj_CreatedAt.getTime() - b.__mj_CreatedAt.getTime());
                }
                return { Success: true, Results: rows };
            }
            return { Success: true, Results: [] };
        }
        public async RunViews(requests: Array<{ EntityName?: string; ExtraFilter?: string; MaxRows?: number }>) {
            return Promise.all(requests.map((r) => this.RunView(r)));
        }
    },
        LogError: () => undefined,
    };
});

import { ActivitySyncEngine } from '../ActivitySyncEngine.js';
import { StableExternalId } from '../consent.js';
import { DatabaseConsentStore } from '../consent-store.js';
import { ExternalKey, ICAL_UID_MAX_LENGTH, ICalUIDKey, KeyedItem } from '../external-key.js';
import { IdentityResolver, type IdentityResolution } from '../identity.js';
import {
    MergeProjectionDetailsNonDestructively,
    ProjectMeetingToActivityTimeline,
} from '../meeting-projection.js';
import { FixtureActivitySyncProvider } from '../providers/FixtureActivitySyncProvider.js';
import { MapGraphEvent } from '../providers/MSGraphCalendarSyncProvider.js';
import type { NormalizedItem } from '../types.js';
import { ActivityWriter, FindDuplicateActivityCandidate } from '../writer.js';

function createMockDbProvider(): IMetadataProvider {
    const { sql: lockSql } = createInMemoryLockProvider();

    const providerStub: Partial<DatabaseProviderBase> & Record<string, unknown> = {
        ...lockSql,
        Entities: Object.values(ENTITY_MAP) as unknown as DatabaseProviderBase['Entities'],
        EntityByName: (name: string) =>
            (ENTITY_MAP[name] ?? lockSql.EntityByName?.(name)) as ReturnType<IMetadataProvider['EntityByName']>,
        BeginEntityTransaction: async () => {
            const snapshotActivities = activities.map((a) => ({ ...a }));
            const snapshotLinks = activityLinks.map((l) => ({ ...l }));
            let settled = false;
            let mutatedInTx = false;
            const markMutated = (): void => {
                mutatedInTx = true;
            };
            (providerStub as Record<string, unknown>)['__markMutated'] = markMutated;
            return {
                Commit: async () => {
                    settled = true;
                },
                Rollback: async () => {
                    if (!settled && mutatedInTx) {
                        activities = snapshotActivities;
                        activityLinks = snapshotLinks;
                    }
                    settled = true;
                },
            } as unknown as Awaited<ReturnType<DatabaseProviderBase['BeginEntityTransaction']>>;
        },
        GetEntityObject: async (entityName: string) => {
            const state: Record<string, unknown> = {};
            let isSaved = false;
            let latestResult: { CompleteMessage?: string } = {};
            return new Proxy(state, {
                get(target, prop: string) {
                    if (prop === 'NewRecord') {
                        return () => {
                            isSaved = false;
                            target['ID'] = nextUuid();
                        };
                    }
                    if (prop === 'Load') {
                        return async (id: string) => {
                            if (entityName === 'MJ_BizApps_Common: Activities') {
                                onBeforeActivityLoad?.(id);
                                if (failLoadForActivityID && UUIDsEqual(failLoadForActivityID, id)) {
                                    return false;
                                }
                                const found = activities.find((a) => UUIDsEqual(a.ID, id));
                                if (!found) return false;
                                Object.assign(target, found);
                                isSaved = true;
                                return true;
                            }
                            return true;
                        };
                    }
                    if (prop === 'Delete') {
                        return async () => {
                            if (entityName === 'MJ_BizApps_Common: Activity Links') {
                                const id = String(target['ID'] ?? '');
                                activityLinks = activityLinks.filter((l) => !UUIDsEqual(l.ID, id));
                            }
                            return true;
                        };
                    }
                    if (prop === 'LatestResult') return latestResult;
                    if (prop === 'Save') {
                        return async () => {
                            const mark = providerStub['__markMutated'];
                            if (typeof mark === 'function') (mark as () => void)();
                            if (entityName === 'MJ_BizApps_Common: Activities') {
                                const iCal = target['ICalUID'];
                                if (typeof iCal === 'string' && iCal.length > ICAL_UID_MAX_LENGTH) {
                                    latestResult = { CompleteMessage: `ICalUID length ${iCal.length} exceeds ${ICAL_UID_MAX_LENGTH}` };
                                    return false;
                                }
                                const id = (target['ID'] as string | undefined) ?? nextUuid();
                                target['ID'] = id;
                                const record: StoredActivity = {
                                    ID: id,
                                    ActivityTypeID: String(target['ActivityTypeID'] ?? MEETING_TYPE_ID),
                                    Title: String(target['Title'] ?? ''),
                                    Description: (target['Description'] as string | null) ?? null,
                                    Location: (target['Location'] as string | null) ?? null,
                                    StartedAt: target['StartedAt'] as Date,
                                    EndedAt: (target['EndedAt'] as Date | null) ?? null,
                                    Status: String(target['Status'] ?? 'Logged'),
                                    Direction: String(target['Direction'] ?? 'Internal'),
                                    Visibility: String(target['Visibility'] ?? 'Internal'),
                                    Source: String(target['Source'] ?? 'Manual'),
                                    SourceSystem: (target['SourceSystem'] as string | null) ?? null,
                                    ExternalID: (target['ExternalID'] as string | null) ?? null,
                                    ExternalThreadID: (target['ExternalThreadID'] as string | null) ?? null,
                                    ICalUID: (target['ICalUID'] as string | null) ?? null,
                                    Details: (target['Details'] as string | null) ?? null,
                                    LoggedByUserID: String(target['LoggedByUserID'] ?? USER_ID),
                                    ActivitySyncConnectionID: (target['ActivitySyncConnectionID'] as string | null) ?? null,
                                    __mj_CreatedAt: (target['__mj_CreatedAt'] as Date | undefined) ?? new Date(),
                                };
                                // Enforce DB unique filtered index UQ_Activity_ICalUID_StartedAt
                                if (record.ICalUID !== null) {
                                    const collision = activities.find(
                                        (a) =>
                                            !UUIDsEqual(a.ID, record.ID) &&
                                            a.ICalUID === record.ICalUID &&
                                            a.StartedAt.getTime() === record.StartedAt.getTime(),
                                    );
                                    if (collision) {
                                        latestResult = {
                                            CompleteMessage:
                                                'duplicate key value violates unique constraint "UQ_Activity_ICalUID_StartedAt" (23505)',
                                        };
                                        return false;
                                    }
                                }
                                const idx = activities.findIndex((a) => UUIDsEqual(a.ID, id));
                                if (isSaved && idx >= 0) {
                                    activities[idx] = record;
                                } else {
                                    activities.push(record);
                                    isSaved = true;
                                }
                                return true;
                            }
                            if (entityName === 'MJ_BizApps_Common: Activity Links') {
                                const id = (target['ID'] as string | undefined) ?? nextUuid();
                                target['ID'] = id;
                                activityLinks.push({
                                    ID: id,
                                    ActivityID: String(target['ActivityID'] ?? ''),
                                    Role: String(target['Role'] ?? 'Regarding'),
                                    Sequence: Number(target['Sequence'] ?? 1),
                                    EntityID: (target['EntityID'] as string | null) ?? null,
                                    RecordID: (target['RecordID'] as string | null) ?? null,
                                    IdentityKind: (target['IdentityKind'] as string | null) ?? null,
                                    IdentityValue: (target['IdentityValue'] as string | null) ?? null,
                                });
                                return true;
                            }
                            return true;
                        };
                    }
                    return target[prop];
                },
                set(target, prop: string, value) {
                    target[prop] = value;
                    return true;
                },
            });
        },
    };
    return providerStub as IMetadataProvider;
}

describe('ICalUIDKey & KeyedItem (M1 lowercase SQL Server / PostgreSQL parity)', () => {
    it('normalizes mixed-case UIDs to lowercase for consistent SQL Server and PostgreSQL equality', () => {
        expect(ICalUIDKey(null)).toBeNull();
        expect(ICalUIDKey('   ')).toBeNull();
        expect(ICalUIDKey('  04000000-ABC-Discovery@Calendar.Example  ')).toBe(
            '04000000-abc-discovery@calendar.example',
        );
    });

    it('deterministically hash-keys UIDs longer than 255 characters case-insensitively within 255 chars', () => {
        const longUpper = `040000008200E000${'AB'.repeat(220)}@CALENDAR.EXAMPLE`;
        const longLower = longUpper.toLowerCase();
        expect(longUpper.length).toBeGreaterThan(ICAL_UID_MAX_LENGTH);
        const keyedUpper = ICalUIDKey(longUpper);
        const keyedLower = ICalUIDKey(longLower);
        expect(keyedUpper).toBe(keyedLower);
        expect(keyedUpper!.length).toBeLessThanOrEqual(ICAL_UID_MAX_LENGTH);
        expect(keyedUpper).toContain('~sha256:');
    });

    it('populates and normalizes ICalUID from MapGraphEvent and KeyedItem', () => {
        const issues: string[] = [];
        const longUid = `04000000${'CD'.repeat(180)}@Calendar.Example`;
        const mapped = MapGraphEvent(
            {
                id: 'AAMk-mailbox-a-1',
                iCalUId: longUid,
                subject: 'Discovery Call',
                start: { dateTime: '2026-12-30T15:00:00Z', timeZone: 'UTC' },
                end: { dateTime: '2026-12-30T15:30:00Z', timeZone: 'UTC' },
            },
            issues,
        );
        expect(issues).toEqual([]);
        const keyed = KeyedItem(mapped!);
        expect(keyed.ICalUID).toBe(ICalUIDKey(longUid));
        expect(keyed.ICalUID!.length).toBeLessThanOrEqual(ICAL_UID_MAX_LENGTH);
    });
});

describe('StableExternalId & FindDuplicateActivityCandidate (H5 recurring occurrence parity)', () => {
    it('disambiguates recurring calendar occurrences by StartedAt while keeping non-recurring stable IDs unchanged', () => {
        const base: NormalizedItem = {
            ExternalID: 'AAMk-wk1',
            ExternalThreadID: 'series-master-1',
            ICalUID: 'ical-weekly',
            TypeCode: 'Meeting',
            Subject: 'Weekly Sync',
            Body: null,
            StartedAt: new Date('2026-12-01T15:00:00Z'),
            EndedAt: new Date('2026-12-01T15:30:00Z'),
            Location: null,
            HasAttachments: false,
            Direction: 'Internal',
            Participants: [],
            Cancelled: false,
            Raw: { iCalUId: 'ical-weekly', seriesMasterId: 'series-master-1' },
        };
        const wk1MailboxA = StableExternalId(base, 'Calendar');
        const wk1MailboxB = StableExternalId(
            {
                ...base,
                ExternalID: 'AAMk-mailbox-b-wk1',
                ExternalThreadID: 'series-master-b',
                Raw: { iCalUId: 'ical-weekly', seriesMasterId: 'series-master-b' },
            },
            'Calendar',
        );
        const wk2MailboxA = StableExternalId(
            {
                ...base,
                ExternalID: 'AAMk-wk2',
                StartedAt: new Date('2026-12-08T15:00:00Z'),
            },
            'Calendar',
        );

        expect(wk1MailboxA).toBe(wk1MailboxB);
        expect(wk1MailboxA).not.toBe(wk2MailboxA);
        expect(StableExternalId({ ...base, ExternalThreadID: null, Raw: { iCalUId: 'ical-weekly' } }, 'Calendar')).toBe('ical-weekly');
    });

    it('keeps distinct recurring series occurrences separate while deduplicating the same occurrence across mailboxes', () => {
        const existing = [
            {
                ID: 'act-week-1',
                SourceSystem: 'Microsoft365',
                ExternalID: 'AAMk-mailbox-a-wk1',
                ExternalThreadID: 'series-master-a',
                ICalUID: 'ical-weekly-standup',
                StartedAt: '2026-12-01T15:00:00.000Z',
            },
        ];

        expect(
            FindDuplicateActivityCandidate(existing, {
                SourceSystem: 'Microsoft365',
                ExternalID: 'AAMk-mailbox-b-wk1',
                ExternalThreadID: 'series-master-b',
                ICalUID: 'ICAL-WEEKLY-STANDUP',
                StartedAt: new Date('2026-12-01T15:00:00.000Z'),
            }),
        ).toEqual({ ID: 'act-week-1', MatchedBy: 'ICalUID' });

        expect(
            FindDuplicateActivityCandidate(existing, {
                SourceSystem: 'Microsoft365',
                ExternalID: 'AAMk-mailbox-a-wk2',
                ExternalThreadID: 'series-master-a',
                ICalUID: 'ical-weekly-standup',
                StartedAt: new Date('2026-12-08T15:00:00.000Z'),
            }),
        ).toBeNull();
    });
});

describe('ActivitySyncEngine multi-mailbox, H1 concurrency, H3 consent, H4 backfill, H6 51st occurrence', () => {
    beforeEach(() => {
        activities = [];
        activityLinks = [];
        syncRuns = [];
        syncRunDetails = [];
        nextIdCounter = 1;
        failLoadForActivityID = null;
        onBeforeActivityLoad = null;
        connectionsById = new Map([
            [
                NormalizeUUID(CONN_A),
                {
                    ID: CONN_A,
                    Status: 'Active',
                    Provider: 'Microsoft365',
                    Mailbox: 'ae-one@acme.test',
                    OwnerUserID: USER_ID,
                    StartAt: null,
                    EndAt: null,
                    LastSyncAt: null,
                    ActivitySyncProviderTypeID: TYPE_ID,
                    SkippedContentPolicy: 'None',
                    EncryptionKeyID: null,
                    Settings: JSON.stringify({ Visibility: 'Internal' }),
                },
            ],
            [
                NormalizeUUID(CONN_B),
                {
                    ID: CONN_B,
                    Status: 'Active',
                    Provider: 'Microsoft365',
                    Mailbox: 'ae-two@acme.test',
                    OwnerUserID: USER_ID,
                    StartAt: null,
                    EndAt: null,
                    LastSyncAt: null,
                    ActivitySyncProviderTypeID: TYPE_ID,
                    SkippedContentPolicy: 'None',
                    EncryptionKeyID: null,
                    Settings: JSON.stringify({ Visibility: 'Internal' }),
                },
            ],
        ]);
        typeRow = {
            ID: TYPE_ID,
            Code: 'Microsoft365',
            DriverClass: 'Microsoft365',
            CalendarDriverClass: 'Microsoft365.Calendar',
            DefaultQualificationPolicy: 'Include',
            IsActive: true,
            DefaultSkippedContentPolicy: 'None',
            DefaultEncryptionKeyID: null,
        };
    });

    function buildEngine(): ActivitySyncEngine {
        class StubIdentityResolver extends IdentityResolver {
            public override async Resolve(): Promise<IdentityResolution> {
                return {
                    Resolved: [{ Kind: 'Person', RecordID: PERSON_ID, Role: 'Attendee' }],
                    Unresolved: [],
                    Known: new Map([
                        ['prospect@buyer.test', { Address: 'prospect@buyer.test', PersonID: PERSON_ID, OrganizationID: null }],
                    ]),
                    LookupFailed: false,
                };
            }
        }
        return new ActivitySyncEngine(new StubIdentityResolver(), new ActivityWriter(), []);
    }

    it('creates exactly one Activity when two mailboxes sync concurrently with mixed-case ICalUIDs (H1 + M1)', async () => {
        const provider = createMockDbProvider();
        const engine = buildEngine();
        const user = { ID: USER_ID } as UserInfo;

        const eventA = MapGraphEvent(
            {
                id: 'AAMk-mailbox-A-001',
                iCalUId: '04000000-DISCOVERY-UPPER@Calendar.Example',
                subject: 'Discovery Call',
                start: { dateTime: '2026-12-30T16:00:00Z', timeZone: 'UTC' },
                end: { dateTime: '2026-12-30T16:30:00Z', timeZone: 'UTC' },
            },
            [],
        )!;
        const eventB = MapGraphEvent(
            {
                id: 'AAMk-mailbox-B-999',
                iCalUId: '04000000-discovery-upper@calendar.example',
                subject: 'Discovery Call',
                start: { dateTime: '2026-12-30T16:00:00Z', timeZone: 'UTC' },
                end: { dateTime: '2026-12-30T16:30:00Z', timeZone: 'UTC' },
            },
            [],
        )!;

        // Run BOTH mailboxes concurrently via Promise.all
        const [runA, runB] = await Promise.all([
            engine.Run(
                CONN_A,
                { DryRun: false, Limit: 50, TriggerType: 'Manual' },
                provider,
                user,
                new FixtureActivitySyncProvider([eventA], 'Calendar'),
            ),
            engine.Run(
                CONN_B,
                { DryRun: false, Limit: 50, TriggerType: 'Manual' },
                provider,
                user,
                new FixtureActivitySyncProvider([eventB], 'Calendar'),
            ),
        ]);

        expect(runA.Success).toBe(true);
        expect(runB.Success).toBe(true);
        expect(runA.Included + runB.Included).toBe(1);
        expect(runA.Duplicates + runB.Duplicates).toBe(1);
        expect(activities).toHaveLength(1);
        expect(activities[0].ICalUID).toBe('04000000-discovery-upper@calendar.example');
    });

    it('lazily backfills historical Activity.ICalUID on replay so a second mailbox deduplicates cleanly (H4)', async () => {
        const provider = createMockDbProvider();
        const engine = buildEngine();
        const user = { ID: USER_ID } as UserInfo;
        const uid = '04000000-legacy-backfill@calendar.example';

        // Seed a legacy Activity written prior to the ICalUID column (ICalUID = null)
        activities.push({
            ID: 'bbbbbbbb-bbbb-4bbb-8bbb-000000000001',
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Legacy QBR',
            Description: 'Historical row',
            Location: null,
            StartedAt: new Date('2026-12-30T14:00:00Z'),
            EndedAt: new Date('2026-12-30T15:00:00Z'),
            Status: 'Logged',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: 'AAMk-legacy-mailbox-a',
            ExternalThreadID: null,
            ICalUID: null,
            Details: JSON.stringify({ iCalUId: uid }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: new Date('2026-12-01T00:00:00Z'),
        });

        // Mailbox A replays the legacy event -> lazily repairs ICalUID
        const replayA = await engine.Run(
            CONN_A,
            { DryRun: false, Limit: 50, TriggerType: 'Manual' },
            provider,
            user,
            new FixtureActivitySyncProvider(
                [
                    MapGraphEvent(
                        {
                            id: 'AAMk-legacy-mailbox-a',
                            iCalUId: uid,
                            subject: 'Legacy QBR',
                            start: { dateTime: '2026-12-30T14:00:00Z', timeZone: 'UTC' },
                            end: { dateTime: '2026-12-30T15:00:00Z', timeZone: 'UTC' },
                        },
                        [],
                    )!,
                ],
                'Calendar',
            ),
        );
        expect(replayA.Duplicates).toBe(1);
        expect(activities[0].ICalUID).toBe(uid);

        // Mailbox B now syncs its copy of the same meeting -> deduplicates cleanly!
        const runB = await engine.Run(
            CONN_B,
            { DryRun: false, Limit: 50, TriggerType: 'Manual' },
            provider,
            user,
            new FixtureActivitySyncProvider(
                [
                    MapGraphEvent(
                        {
                            id: 'AAMk-legacy-mailbox-b',
                            iCalUId: uid,
                            subject: 'Legacy QBR',
                            start: { dateTime: '2026-12-30T14:00:00Z', timeZone: 'UTC' },
                            end: { dateTime: '2026-12-30T15:00:00Z', timeZone: 'UTC' },
                        },
                        [],
                    )!,
                ],
                'Calendar',
            ),
        );
        expect(runB.Duplicates).toBe(1);
        expect(activities).toHaveLength(1);
    });

    it('deduplicates the 51st occurrence of a recurring series even when MaxRows=50 is enforced (H6)', async () => {
        const provider = createMockDbProvider();
        const writer = new ActivityWriter();
        const user = { ID: USER_ID } as UserInfo;
        const sharedSeriesUID = '04000000-yearly-weekly-standup@calendar.example';

        // Seed 51 weekly occurrences sharing one Exchange iCalUId
        const baseTime = Date.parse('2025-01-06T15:00:00Z');
        for (let week = 0; week < 51; week++) {
            const start = new Date(baseTime + week * 7 * 86_400_000);
            activities.push({
                ID: nextUuid(),
                ActivityTypeID: MEETING_TYPE_ID,
                Title: `Weekly Standup #${week + 1}`,
                Description: null,
                Location: null,
                StartedAt: start,
                EndedAt: new Date(start.getTime() + 1_800_000),
                Status: 'Logged',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: `AAMk-mailbox-a-wk-${week + 1}`,
                ExternalThreadID: 'series-master-a',
                ICalUID: sharedSeriesUID,
                Details: null,
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: start,
            });
        }

        // Mailbox B syncs the 51st occurrence (week index 50) -> time-windowed ICalUID lookup finds it cleanly!
        const week51Start = new Date(baseTime + 50 * 7 * 86_400_000);
        const res = await writer.Write(
            {
                Item: {
                    ExternalID: 'AAMk-mailbox-b-wk-51',
                    ExternalThreadID: 'series-master-b',
                    ICalUID: sharedSeriesUID,
                    TypeCode: 'Meeting',
                    Subject: 'Weekly Standup #51',
                    Body: null,
                    StartedAt: week51Start,
                    EndedAt: new Date(week51Start.getTime() + 1_800_000),
                    Location: null,
                    HasAttachments: false,
                    Direction: 'Internal',
                    Participants: [],
                    Cancelled: false,
                    Raw: { iCalUId: sharedSeriesUID },
                },
                ConnectionID: CONN_B,
                SourceSystem: 'Microsoft365',
                Source: 'Integration',
                Visibility: 'Internal',
                Resolved: [],
                Unresolved: [],
            },
            provider,
            user,
        );

        expect(res.Success).toBe(true);
        expect(res.AlreadyPresent).toBe(true);
        expect(res.DedupeMatch).toBe('ICalUID');
        expect(activities).toHaveLength(51);
    });

    it('correlates tagged-consent records to a projected-first Activity via ICalUID (H3)', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const sharedUID = '04000000-projected-then-tagged@calendar.example';

        // 1. Meeting projected first (ExternalID = normalized MEETING_ID, ICalUID = sharedUID)
        const projected = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Partner Alignment',
                StartedAt: new Date('2026-12-30T19:00:00Z'),
                EndedAt: new Date('2026-12-30T19:30:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
            },
            provider,
            user,
        );
        expect(projected.Success).toBe(true);
        expect(projected.Action).toBe('Created');

        // 2. Tagged connection records a Duplicate run detail under the stable iCalUId
        const runID = nextUuid();
        syncRuns.push({ ID: runID, ActivitySyncConnectionID: CONN_A });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runID,
            ExternalID: sharedUID,
            Decision: 'Duplicate',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "CRM" by the mailbox owner',
            __mj_CreatedAt: new Date('2026-12-30T19:05:00Z'),
        });

        // 3. DatabaseConsentStore resolves the projected Activity via ICalUID AND returns the
        // consenting detail's stable ExternalID so ChooseWithdrawals correlates cleanly (H2 + H3)!
        const store = new DatabaseConsentStore(provider, user);
        const consented = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting' });
        expect(consented.Failed).toBe(false);
        if (!consented.Failed) {
            expect(consented.Value).toHaveLength(1);
            expect(UUIDsEqual(consented.Value[0].ActivityID, projected.ActivityID!)).toBe(true);
            expect(consented.Value[0].ExternalID).toBe(sharedUID);
        }

        // 4. Recurring consent for week 2 resolves ONLY to week 2 (never week 1, H3)
        const recurUID = '04000000-recur-consent@calendar.example';
        const wk1Date = new Date('2026-12-01T15:00:00Z');
        const wk2Date = new Date('2026-12-08T15:00:00Z');
        const wk1Id = nextUuid();
        const wk2Id = nextUuid();
        activities.push(
            {
                ID: wk1Id,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Weekly #1',
                Description: null,
                Location: null,
                StartedAt: wk1Date,
                EndedAt: null,
                Status: 'Logged',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'System',
                SourceSystem: 'WorkspaceMeetings',
                ExternalID: 'proj-wk-1',
                ExternalThreadID: 'series-1',
                ICalUID: recurUID,
                Details: null,
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: null,
                __mj_CreatedAt: wk1Date,
            },
            {
                ID: wk2Id,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Weekly #2',
                Description: null,
                Location: null,
                StartedAt: wk2Date,
                EndedAt: null,
                Status: 'Logged',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'System',
                SourceSystem: 'WorkspaceMeetings',
                ExternalID: 'proj-wk-2',
                ExternalThreadID: 'series-1',
                ICalUID: recurUID,
                Details: null,
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: null,
                __mj_CreatedAt: wk2Date,
            },
        );
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runID,
            ExternalID: `${recurUID}@${wk2Date.toISOString()}`,
            Decision: 'Duplicate',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "CRM" by the mailbox owner',
            __mj_CreatedAt: new Date('2026-12-30T19:10:00Z'),
        });
        const consentedRecur = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting' });
        expect(consentedRecur.Failed).toBe(false);
        if (!consentedRecur.Failed) {
            const wk2Rec = consentedRecur.Value.find((v) => v.ExternalID === `${recurUID}@${wk2Date.toISOString()}`);
            expect(wk2Rec).toBeDefined();
            expect(UUIDsEqual(wk2Rec!.ActivityID, wk2Id)).toBe(true);
        }
    });
});

describe('ProjectMeetingToActivityTimeline hardening (H1, H2, M4, M5, M6, M8)', () => {
    beforeEach(() => {
        activities = [];
        activityLinks = [];
        nextIdCounter = 1;
        failLoadForActivityID = null;
        onBeforeActivityLoad = null;
    });

    it('serializes two simultaneous projections with the same ICalUID into one Activity (H1)', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const input = {
            Title: 'Concurrent Discovery Call',
            StartedAt: new Date('2026-12-30T21:00:00Z'),
            EndedAt: new Date('2026-12-30T21:30:00Z'),
            SourceSystem: 'WorkspaceMeetings',
            SourceRecordID: MEETING_ID,
            SourceEntityName: 'Custom: Meetings',
            ICalUID: '04000000-concurrent-proj@calendar.example',
        };

        const [r1, r2] = await Promise.all([
            ProjectMeetingToActivityTimeline(input, provider, user),
            ProjectMeetingToActivityTimeline(input, provider, user),
        ]);

        expect(r1.Success).toBe(true);
        expect(r2.Success).toBe(true);
        expect(UUIDsEqual(r1.ActivityID!, r2.ActivityID!)).toBe(true);
        expect(activities).toHaveLength(1);
    });

    it('refuses enrichment if an Activity is withdrawn between lookup and transactional reload (H2)', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const sharedUID = '04000000-withdraw-race@calendar.example';

        const created = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Confidential Sync',
                StartedAt: new Date('2026-12-30T22:00:00Z'),
                EndedAt: new Date('2026-12-30T22:30:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
            },
            provider,
            user,
        );
        expect(created.Success).toBe(true);

        // Simulate withdrawal committing right before enrichment's transactional Load()
        onBeforeActivityLoad = (id: string) => {
            const target = activities.find((a) => UUIDsEqual(a.ID, id));
            if (target) {
                target.ExternalID = `withdrawn:${target.ID}`;
                target.ICalUID = null;
                target.Description = null;
                target.Details = null;
            }
        };

        const raced = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Confidential Sync',
                StartedAt: new Date('2026-12-30T22:00:00Z'),
                EndedAt: new Date('2026-12-30T22:30:00Z'),
                Description: 'Should NOT be restored onto withdrawn activity',
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
            },
            provider,
            user,
        );

        expect(raced.Success).toBe(false);
        expect(raced.Action).toBe('Failed');
        expect(raced.Issues.join(' ')).toMatch(/withdrawn/i);
        expect(activities[0].ICalUID).toBeNull();
        expect(activities[0].Description).toBeNull();
    });

    it('non-destructively merges Details, preserves existing Description, allows multi-role links, fails on failed Load, and retains SourceLink fallback (M4, M5, M6, M8)', async () => {
        // M4: non-destructive deep merge preserves nested keys and non-object JSON
        const deep = MergeProjectionDetailsNonDestructively(
            JSON.stringify({ nested: { keep: true, existing: 'orig' }, top: 'keep' }),
            { nested: { existing: 'overwrite-attempt', added: 42 }, top: 'overwrite-attempt', fresh: 'ok' },
        );
        expect(deep.Changed).toBe(true);
        expect(JSON.parse(deep.Value!)).toEqual({
            nested: { keep: true, existing: 'orig', added: 42 },
            top: 'keep',
            fresh: 'ok',
        });
        expect(MergeProjectionDetailsNonDestructively('[1,2,3]', { a: 1 })).toEqual({
            Changed: false,
            Value: '[1,2,3]',
        });
        // L3: merging identical null values must report Changed: false
        expect(MergeProjectionDetailsNonDestructively(JSON.stringify({ source: null }), { source: null })).toEqual({
            Changed: false,
            Value: JSON.stringify({ source: null }),
        });

        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const sharedUID = '04000000-cross-source-retain@calendar.example';

        // 1. Calendar sync creates Activity with Attendee role for PERSON_ID
        const writer = new ActivityWriter();
        const synced = await writer.Write(
            {
                Item: {
                    ExternalID: 'AAMk-calendar-first',
                    ExternalThreadID: null,
                    ICalUID: sharedUID,
                    TypeCode: 'Meeting',
                    Subject: 'Architecture Review',
                    Body: 'Calendar invite notes',
                    StartedAt: new Date('2026-12-30T23:00:00Z'),
                    EndedAt: new Date('2026-12-30T23:30:00Z'),
                    Location: null,
                    HasAttachments: false,
                    Direction: 'Internal',
                    Participants: [],
                    Cancelled: false,
                    Raw: { iCalUId: sharedUID, nested: { calendarFlag: true } },
                },
                ConnectionID: CONN_A,
                SourceSystem: 'Microsoft365',
                Source: 'Integration',
                Visibility: 'Internal',
                Resolved: [{ Kind: 'Person', RecordID: PERSON_ID, Role: 'Attendee' }],
                Unresolved: [],
            },
            provider,
            user,
        );
        expect(synced.Success).toBe(true);

        // 2. Projection merges via ICalUID, adds Organizer role for same PERSON_ID (M5),
        // preserves existing Description (M4), and attaches SourceLink
        const merged = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Architecture Review',
                StartedAt: new Date('2026-12-30T23:00:00Z'),
                EndedAt: new Date('2026-12-30T23:30:00Z'),
                Description: 'Richer summary that should not clobber without OverwriteDescription',
                Location: 'MJ Meet',
                Status: 'Completed',
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
                Participants: [{ PersonID: PERSON_ID, OrganizationID: ORG_ID, Role: 'Organizer' }],
                Details: { nested: { projectionAdded: true } },
            },
            provider,
            user,
        );
        expect(merged.Success).toBe(true);
        expect(merged.Action).toBe('Merged');
        expect(merged.LinksAdded).toBe(3); // source meeting + Organizer link for PERSON_ID + ORG_ID
        expect(activities[0].Description).toBe('Calendar invite notes');
        expect(JSON.parse(activities[0].Details ?? '{}')).toMatchObject({
            iCalUId: sharedUID,
            nested: { calendarFlag: true, projectionAdded: true },
        });

        // 3. Subsequent projection OMITTING ICalUID still locates the merged Activity via SourceLink (M8)!
        const byLink = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Architecture Review',
                StartedAt: new Date('2026-12-30T23:00:00Z'),
                EndedAt: new Date('2026-12-30T23:30:00Z'),
                Description: 'Explicit updated summary',
                OverwriteDescription: true,
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
            },
            provider,
            user,
        );
        expect(byLink.Success).toBe(true);
        expect(byLink.MatchedBy).toBe('SourceLink');
        expect(UUIDsEqual(byLink.ActivityID!, synced.ActivityID!)).toBe(true);
        expect(activities).toHaveLength(1);
        expect(activities[0].Description).toBe('Explicit updated summary');

        // 4. Visibility guard (H5): refusing to write Private content onto an Internal Activity
        const privateRefused = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Architecture Review',
                StartedAt: new Date('2026-12-30T23:00:00Z'),
                Description: 'Private executive note',
                OverwriteDescription: true,
                Visibility: 'Private',
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
            },
            provider,
            user,
        );
        expect(privateRefused.Success).toBe(false);
        expect(privateRefused.Action).toBe('Failed');
        expect(privateRefused.Issues.join(' ')).toMatch(/Private/i);
        expect(activities[0].Description).toBe('Explicit updated summary');

        // 5. H6: an unrelated Email Activity linked as Regarding to a record is NEVER mis-enriched by SourceLink fallback
        const unrelatedEmailId = nextUuid();
        const unrelatedSourceId = '99999999-9999-4999-8999-999999999999';
        activities.push({
            ID: unrelatedEmailId,
            ActivityTypeID: '77777777-7777-4777-8777-777777777777', // Email type, NOT Meeting
            Title: 'Follow-up email',
            Description: 'Email body',
            Location: null,
            StartedAt: new Date('2026-12-30T10:00:00Z'),
            EndedAt: null,
            Status: 'Logged',
            Direction: 'Outbound',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: 'email-msg-1',
            ExternalThreadID: null,
            ICalUID: null,
            Details: null,
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: new Date('2026-12-30T10:00:00Z'),
        });
        activityLinks.push({
            ID: nextUuid(),
            ActivityID: unrelatedEmailId,
            Role: 'Regarding',
            Sequence: 1,
            EntityID: ENTITY_SOURCE_MEETING_ID,
            RecordID: unrelatedSourceId,
            IdentityKind: null,
            IdentityValue: null,
        });
        const freshMeeting = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Actual Meeting (no ICalUID)',
                StartedAt: new Date('2026-12-30T11:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: unrelatedSourceId,
                SourceEntityName: 'Custom: Meetings',
                Participants: [
                    { PersonID: PERSON_ID, Role: 'Organizer' },
                    { PersonID: PERSON_ID, Role: 'Attendee' },
                ],
            },
            provider,
            user,
        );
        expect(freshMeeting.Success).toBe(true);
        expect(freshMeeting.Action).toBe('Created');
        expect(UUIDsEqual(freshMeeting.ActivityID!, unrelatedEmailId)).toBe(false);
        // M5: initial creation preserved BOTH Organizer and Attendee links for PERSON_ID!
        const personRoles = activityLinks
            .filter((l) => UUIDsEqual(l.ActivityID, freshMeeting.ActivityID!) && Boolean(l.RecordID) && UUIDsEqual(l.RecordID!, PERSON_ID))
            .map((l) => l.Role)
            .sort();
        expect(personRoles).toEqual(['Attendee', 'Organizer']);

        // 6. Failed Load() during enrichment reports Success: false (M6)
        failLoadForActivityID = synced.ActivityID!;
        const failedLoad = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Architecture Review',
                StartedAt: new Date('2026-12-30T23:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: MEETING_ID,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: sharedUID,
            },
            provider,
            user,
        );
        expect(failedLoad.Success).toBe(false);
        expect(failedLoad.Action).toBe('Failed');
    });
});

describe('Cross-process locking, long-UID consent, visibility/type safety, and reschedule/multi-alias hardening (H1-H7, M1-M4)', () => {
    beforeEach(() => {
        activities = [];
        activityLinks = [];
        syncRuns = [];
        syncRunDetails = [];
        nextIdCounter = 1;
        failLoadForActivityID = null;
        onBeforeActivityLoad = null;
    });

    it('H1: long (>400-char) UIDs sharing a 180-char prefix never resolve to the wrong Activity', async () => {
        const prefix = 'long-uid-shared-prefix-'.repeat(12); // 276 chars identical prefix
        const uidA = `${prefix}meeting-ALPHA-${'a'.repeat(180)}`;
        const uidB = `${prefix}meeting-BETA-${'b'.repeat(180)}`;
        const startedAt = new Date('2026-12-30T15:00:00Z');
        const actA = nextUuid();
        const actB = nextUuid();
        const runId = nextUuid();

        activities.push(
            {
                ID: actA,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Alpha Meeting',
                Description: null,
                Location: null,
                StartedAt: startedAt,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'System',
                SourceSystem: 'WorkspaceMeetings',
                ExternalID: 'proj-alpha',
                ExternalThreadID: null,
                ICalUID: ICalUIDKey(uidA),
                Details: JSON.stringify({ iCalUId: uidA }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: null,
                __mj_CreatedAt: startedAt,
            },
            {
                ID: actB,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Beta Meeting',
                Description: null,
                Location: null,
                StartedAt: startedAt,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'System',
                SourceSystem: 'WorkspaceMeetings',
                ExternalID: 'proj-beta',
                ExternalThreadID: null,
                ICalUID: ICalUIDKey(uidB),
                Details: JSON.stringify({ iCalUId: uidB }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: null,
                __mj_CreatedAt: startedAt,
            },
        );
        syncRuns.push({ ID: runId, ActivitySyncConnectionID: CONN_A });
        // Mailbox A consented ONLY to uidB
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runId,
            ExternalID: ExternalKey(uidB),
            Decision: 'Duplicate',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync" by the mailbox owner',
            __mj_CreatedAt: new Date('2026-12-30T15:05:00Z'),
        });

        const store = new DatabaseConsentStore(createMockDbProvider(), { ID: USER_ID } as UserInfo);
        const res = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting' });
        expect(res.Failed).toBe(false);
        if (!res.Failed) {
            expect(res.Value).toHaveLength(1);
            expect(UUIDsEqual(res.Value[0].ActivityID, actB)).toBe(true);
        }
    });

    it('H2: legacy pre-upgrade bare-UID recurring consent detail remains reachable and withdrawable after upgrade', async () => {
        const legacyUid = 'ical-legacy-recurring-weekly';
        const wk1Start = new Date('2026-12-01T15:00:00Z');
        const actId = nextUuid();
        const runId = nextUuid();

        activities.push({
            ID: actId,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Legacy Weekly',
            Description: 'Notes',
            Location: null,
            StartedAt: wk1Start,
            EndedAt: new Date('2026-12-01T15:30:00Z'),
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: legacyUid,
            ExternalThreadID: 'series-legacy',
            ICalUID: legacyUid,
            Details: JSON.stringify({ iCalUId: legacyUid, seriesMasterId: 'series-legacy' }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: wk1Start,
        });
        syncRuns.push({ ID: runId, ActivitySyncConnectionID: CONN_A });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runId,
            ExternalID: legacyUid, // pre-upgrade bare UID key without @<ISO>
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync" by the mailbox owner',
            __mj_CreatedAt: new Date('2026-12-01T15:05:00Z'),
        });

        const { ConsentIntake } = await import('../consent-intake.js');
        const store = new DatabaseConsentStore(createMockDbProvider(), { ID: USER_ID } as UserInfo);
        const untaggedEvent = MapGraphEvent(
            {
                id: 'AAMk-legacy-wk1',
                iCalUId: legacyUid,
                seriesMasterId: 'series-legacy',
                subject: 'Legacy Weekly',
                start: { dateTime: '2026-12-01T15:00:00', timeZone: 'UTC' },
                end: { dateTime: '2026-12-01T15:30:00', timeZone: 'UTC' },
            },
            ['ae-one@acme.test'],
        )!;
        untaggedEvent.Raw['categories'] = []; // tag removed!
        const fakePlugin = { Kind: 'Calendar' as const } as never;
        const withdrawRes = await new ConsentIntake(() => new Date('2026-12-02T15:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedEvent],
            {
                Mode: 'Tagged',
                Tag: 'Sync',
                WithdrawWindowDays: 30,
                SweptThrough: null,
                SkipTag: null,
                Sources: [],
                StandingIgnoresSensitivity: false,
            },
            CONN_A,
            false,
            store,
        );
        expect(withdrawRes.Withdrawn).toBe(1);
        expect(activities[0].ExternalID).toBe(`withdrawn:${actId}`);
        expect(activities[0].ICalUID).toBeNull();
    });

    it('H3: ConsentedElsewhere recognizes another mailbox consenting with different casing and ±30s timestamp drift', async () => {
        const runB = nextUuid();
        syncRuns.push({ ID: runB, ActivitySyncConnectionID: CONN_B });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: 'ICAL-SHARED-MEETING@2026-12-30T16:00:30.000Z',
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            __mj_CreatedAt: new Date('2026-12-30T16:05:00Z'),
        });

        const store = new DatabaseConsentStore(createMockDbProvider(), { ID: USER_ID } as UserInfo);
        const callerKey = 'ical-shared-meeting@2026-12-30T16:00:00.000Z';
        const res = await store.ConsentedElsewhere([callerKey], CONN_A);
        expect(res.Failed).toBe(false);
        if (!res.Failed) {
            expect(res.Value.has(callerKey)).toBe(true);
        }
    });

    it('H6: Private projection matching an Internal Activity with ICalUID=null refuses WITHOUT mutating ICalUID, and EnrichExisting=false mutates nothing', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const legacyId = nextUuid();
        const srcId = nextUuid();

        activities.push({
            ID: legacyId,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Existing Internal Activity',
            Description: 'Shared note',
            Location: null,
            StartedAt: new Date('2026-12-30T18:00:00Z'),
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'System',
            SourceSystem: 'WorkspaceMeetings',
            ExternalID: ExternalKey(NormalizeUUID(srcId)),
            ExternalThreadID: null,
            ICalUID: null,
            Details: null,
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: null,
            __mj_CreatedAt: new Date('2026-12-30T17:00:00Z'),
        });

        // 1. EnrichExisting: false must NOT backfill ICalUID
        const noEnrich = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Existing Internal Activity',
                StartedAt: new Date('2026-12-30T18:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: srcId,
                ICalUID: 'ical-must-not-mutate',
                EnrichExisting: false,
            },
            provider,
            user,
        );
        expect(noEnrich.Success).toBe(true);
        expect(noEnrich.Action).toBe('AlreadyPresent');
        expect(activities[0].ICalUID).toBeNull();

        // 2. Private projection must fail WITHOUT mutating ICalUID on the Internal Activity
        const privateRefused = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Private Version',
                StartedAt: new Date('2026-12-30T18:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: srcId,
                ICalUID: 'ical-must-not-mutate',
                Visibility: 'Private',
                Description: 'Confidential',
            },
            provider,
            user,
        );
        expect(privateRefused.Success).toBe(false);
        expect(privateRefused.Action).toBe('Failed');
        expect(activities[0].ICalUID).toBeNull();
        expect(activities[0].Description).toBe('Shared note');
    });

    it('H7: exact-ID match against a non-Meeting Activity refuses enrichment and never writes meeting notes', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const emailActivityId = nextUuid();
        const sharedSourceId = nextUuid();

        activities.push({
            ID: emailActivityId,
            ActivityTypeID: '77777777-7777-4777-8777-777777777777', // Email, NOT Meeting
            Title: 'Existing Email Activity',
            Description: 'Original email',
            Location: null,
            StartedAt: new Date('2026-12-30T19:00:00Z'),
            EndedAt: null,
            Status: 'Logged',
            Direction: 'Outbound',
            Visibility: 'Internal',
            Source: 'System',
            SourceSystem: 'WorkspaceMeetings',
            ExternalID: ExternalKey(NormalizeUUID(sharedSourceId)),
            ExternalThreadID: null,
            ICalUID: null,
            Details: null,
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: null,
            __mj_CreatedAt: new Date('2026-12-30T19:00:00Z'),
        });

        const res = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Meeting Collision',
                StartedAt: new Date('2026-12-30T19:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: sharedSourceId,
                ICalUID: 'ical-collision-check',
                Description: 'Meeting notes that must NOT land on Email',
                OverwriteDescription: true,
            },
            provider,
            user,
        );
        expect(res.Success).toBe(false);
        expect(res.Action).toBe('Failed');
        expect(res.Issues.some((i) => i.includes('non-Meeting'))).toBe(true);
        expect(activities[0].Description).toBe('Original email');
        expect(activities[0].ICalUID).toBeNull();
    });

    it('M2: rescheduled recurring event with unique provider ExternalID still deduplicates cleanly', () => {
        const existing = [
            {
                ID: 'act-rescheduled',
                SourceSystem: 'Microsoft365',
                ExternalID: 'AAMk-unique-occurrence-id',
                ExternalThreadID: 'series-master-1',
                ICalUID: 'ical-standup',
                StartedAt: '2026-12-01T15:00:00.000Z',
            },
        ];
        // Event moved from 15:00 to 17:00 (2 hours later) with the SAME provider ExternalID
        const match = FindDuplicateActivityCandidate(existing, {
            SourceSystem: 'Microsoft365',
            ExternalID: 'AAMk-unique-occurrence-id',
            ExternalThreadID: 'series-master-1',
            ICalUID: 'ical-standup',
            StartedAt: new Date('2026-12-01T17:00:00.000Z'),
        });
        expect(match).toEqual({
            ID: 'act-rescheduled',
            MatchedBy: 'ExternalID',
            NeedsICalBackfill: false,
        });
    });

    it('M3: merging multiple source aliases retains all SourceProjections in Activity.Details', () => {
        const first = MergeProjectionDetailsNonDestructively(null, {
            SourceProjection: { SourceSystem: 'AppOne', SourceRecordID: '11111111-1111-4111-8111-111111111111', SourceEntityName: 'AppOne: Meetings' },
        });
        const second = MergeProjectionDetailsNonDestructively(first.Value, {
            SourceProjection: { SourceSystem: 'AppTwo', SourceRecordID: '22222222-2222-4222-8222-222222222222', SourceEntityName: 'AppTwo: Sessions' },
        });
        expect(second.Changed).toBe(true);
        const parsed = JSON.parse(second.Value!) as { SourceProjections: Array<{ SourceSystem: string; SourceRecordID: string }> };
        expect(parsed.SourceProjections).toHaveLength(2);
        expect(parsed.SourceProjections.map((p) => p.SourceSystem)).toEqual(['AppOne', 'AppTwo']);
    });

    it('H4 + H5 + M1: ExecuteSQL transactional locks pass contextUser and abort cleanly when row lock returns empty', async () => {
        const executedQueries: Array<{ sql: string; params: unknown[]; user: unknown }> = [];
        const baseProvider = createMockDbProvider() as unknown as Record<string, unknown>;
        let returnEmptyRowLock = false;
        const sqlProvider = {
            ...baseProvider,
            PlatformKey: 'postgresql',
            BuildParameterPlaceholder: (idx: number) => `$${idx + 1}`,
            QuoteSchemaAndView: (s: string, t: string) => `${s.toLowerCase()}."${t}"`,
            QuoteIdentifier: (id: string) => `"${id}"`,
            ExecuteSQL: async (sql: string, params: unknown[], _opts: unknown, contextUser: unknown) => {
                executedQueries.push({ sql, params, user: contextUser });
                if (sql.includes('FOR UPDATE')) {
                    return returnEmptyRowLock ? [] : [{ ID: params[0] }];
                }
                if (sql.includes('pg_advisory_xact_lock')) {
                    return [{ locked: '' }];
                }
                return [];
            },
        } as unknown as DatabaseProviderBase;

        const user = { ID: USER_ID } as UserInfo;
        const writer = new ActivityWriter();
        const created = await writer.WriteManual(
            {
                TypeCode: 'Meeting',
                Title: 'PG Locked Meeting',
                StartedAt: new Date('2026-12-30T20:00:00Z'),
                ICalUID: 'ical-pg-lock-test',
            },
            sqlProvider,
            user,
        );
        expect(created.Success).toBe(true);
        expect(executedQueries.some((q) => q.sql.includes('pg_advisory_xact_lock(hashtextextended($1, 0))') && q.user === user)).toBe(true);

        // If row lock returns empty, Withdraw must fail and roll back instead of mutating unlocked row (M1)
        returnEmptyRowLock = true;
        const withdrawErr = await new DatabaseConsentStore(sqlProvider, user).Withdraw(created.ActivityID!);
        expect(withdrawErr).toContain('could not be locked');
    });

    it('H1 + H2 + H3 + M2 + M3: projected-first long UID consent, legacy Dec 8 vs Dec 1 isolation, bare-UID ConsentedElsewhere, rescheduled non-recurring consent, and non-object Details SourceLink fallback', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;

        // 1. Projected-first long (>400-char) UID automatically stores raw iCalUId in Details for H1 consent correlation
        const longUid = `${'proj-long-uid-'.repeat(30)}${'x'.repeat(30)}`; // 450 chars
        const proj = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Long UID Projected Meeting',
                StartedAt: new Date('2026-12-30T14:00:00Z'),
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: nextUuid(),
                ICalUID: longUid,
            },
            provider,
            user,
        );
        expect(proj.Success).toBe(true);
        const runA = nextUuid();
        syncRuns.push({ ID: runA, ActivitySyncConnectionID: CONN_A });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runA,
            ExternalID: ExternalKey(longUid),
            Decision: 'Duplicate',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: new Date('2026-12-30T14:00:00Z'),
            __mj_CreatedAt: new Date('2026-12-30T14:05:00Z'),
        });
        const store = new DatabaseConsentStore(provider, user);
        const longConsented = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting' });
        expect(longConsented.Failed).toBe(false);
        if (!longConsented.Failed) {
            expect(longConsented.Value.some((c) => UUIDsEqual(c.ActivityID, proj.ActivityID!))).toBe(true);
        }

        // 2. H2: Legacy bare-UID recurring Dec 1 vs Dec 8 details stay strictly isolated by OccurredAt
        const recUid = 'ical-two-weeks-legacy';
        const dec1 = new Date('2026-12-01T15:00:00Z');
        const dec8 = new Date('2026-12-08T15:00:00Z');
        const actDec1 = nextUuid();
        const actDec8 = nextUuid();
        activities.push(
            {
                ID: actDec1,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Weekly Dec 1',
                Description: null,
                Location: null,
                StartedAt: dec1,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: recUid,
                ExternalThreadID: 'series-2wk',
                ICalUID: recUid,
                Details: null,
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: dec1,
            },
            {
                ID: actDec8,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Weekly Dec 8',
                Description: null,
                Location: null,
                StartedAt: dec8,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: `${recUid}@2026-12-08T15:00:00.000Z`,
                ExternalThreadID: 'series-2wk',
                ICalUID: recUid,
                Details: null,
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: dec8,
            },
        );
        syncRunDetails.push(
            {
                ID: nextUuid(),
                ActivitySyncRunID: runA,
                ExternalID: recUid,
                Decision: 'Included',
                DecidedByStage: 'Consent',
                Reason: 'Tagged "Sync"',
                OccurredAt: dec1,
                __mj_CreatedAt: new Date('2026-12-01T15:05:00Z'),
            },
            {
                ID: nextUuid(),
                ActivitySyncRunID: runA,
                ExternalID: recUid,
                Decision: 'Included',
                DecidedByStage: 'Consent',
                Reason: 'Tagged "Sync"',
                OccurredAt: dec8,
                __mj_CreatedAt: new Date('2026-12-08T15:05:00Z'),
            },
        );
        const recConsented = await store.ConsentedActivities({
            ConnectionID: CONN_A,
            TypeCode: 'Meeting',
            ExternalIDs: [recUid],
        });
        expect(recConsented.Failed).toBe(false);
        if (!recConsented.Failed) {
            const matchedIds = recConsented.Value.map((r) => r.ActivityID);
            expect(matchedIds).toContain(actDec1);
            expect(matchedIds).toContain(actDec8);
        }

        // 3. H3: Legacy bare-UID request recognizes another mailbox's new @<ISO> grant (and uppercase PG grant)
        const runB = nextUuid();
        syncRuns.push({ ID: runB, ActivitySyncConnectionID: CONN_B });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: 'ICAL-TWO-WEEKS-LEGACY@2026-12-08T15:00:30.000Z',
            Decision: 'Duplicate',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: new Date('2026-12-08T15:00:30Z'),
            __mj_CreatedAt: new Date('2026-12-08T15:10:00Z'),
        });
        const elsewhere = await store.ConsentedElsewhere(
            [recUid],
            CONN_A,
            new Map([[recUid, dec8]]),
        );
        expect(elsewhere.Failed).toBe(false);
        if (!elsewhere.Failed) {
            expect(elsewhere.Value.has(recUid)).toBe(true);
        }

        // 4. M3: Non-object Details preserved during merge still correlates via SourceLink fallback when UID omitted
        const nonObjSourceId = nextUuid();
        const nonObjActId = nextUuid();
        const nonObjStart = new Date('2026-12-30T21:00:00Z');
        activities.push({
            ID: nonObjActId,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Array Details Meeting',
            Description: null,
            Location: null,
            StartedAt: nonObjStart,
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: 'arr-det-ext',
            ExternalThreadID: null,
            ICalUID: 'ical-array-details',
            Details: JSON.stringify(['preserve-me']),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: nonObjStart,
        });
        const merge1 = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Array Details Meeting',
                StartedAt: nonObjStart,
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: nonObjSourceId,
                SourceEntityName: 'Custom: Meetings',
                ICalUID: 'ical-array-details',
            },
            provider,
            user,
        );
        expect(merge1.Success).toBe(true);
        expect(UUIDsEqual(merge1.ActivityID!, nonObjActId)).toBe(true);
        const merge2NoUid = await ProjectMeetingToActivityTimeline(
            {
                Title: 'Array Details Meeting',
                StartedAt: nonObjStart,
                SourceSystem: 'WorkspaceMeetings',
                SourceRecordID: nonObjSourceId,
                SourceEntityName: 'Custom: Meetings',
            },
            provider,
            user,
        );
        expect(merge2NoUid.Success).toBe(true);
        expect(UUIDsEqual(merge2NoUid.ActivityID!, nonObjActId)).toBe(true);
        expect(merge2NoUid.MatchedBy).toBe('SourceLink');
    });

    it('Sign-off H1/H2/H3/H4/H5/M1/M2: isolates legacy Dec 8 withdrawal from Dec 1, blocks cross-mailbox false positives, correlates 390-char & rescheduled/mixed-case >400-char UIDs, prioritizes exact SourceLink over non-object Details, supersedes older grants on Excluded, and keeps ICalUID off Emails', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const store = new DatabaseConsentStore(provider, user);
        const { ConsentIntake } = await import('../consent-intake.js');
        const fakePlugin = { Kind: 'Calendar' as const } as never;

        // H1: Two legacy bare-UID occurrences (Dec 1 & Dec 8). Reading & untagging ONLY Dec 8 must withdraw ONLY Dec 8!
        const wk1 = new Date('2026-12-01T15:00:00Z');
        const wk2 = new Date('2026-12-08T15:00:00Z');
        const legacyBareUid = 'ical-h1-weekly-bare';
        const actWk1 = nextUuid();
        const actWk2 = nextUuid();
        const runA = nextUuid();
        const runB = nextUuid();
        syncRuns.push({ ID: runA, ActivitySyncConnectionID: CONN_A }, { ID: runB, ActivitySyncConnectionID: CONN_B });
        activities.push(
            {
                ID: actWk1,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'H1 Weekly Dec 1',
                Description: 'Keep me',
                Location: null,
                StartedAt: wk1,
                EndedAt: new Date('2026-12-01T15:30:00Z'),
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: legacyBareUid,
                ExternalThreadID: 'series-h1',
                ICalUID: legacyBareUid,
                Details: JSON.stringify({ iCalUId: legacyBareUid, seriesMasterId: 'series-h1' }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: wk1,
            },
            {
                ID: actWk2,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'H1 Weekly Dec 8',
                Description: 'Withdraw me',
                Location: null,
                StartedAt: wk2,
                EndedAt: new Date('2026-12-08T15:30:00Z'),
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: legacyBareUid,
                ExternalThreadID: 'series-h1',
                ICalUID: legacyBareUid,
                Details: JSON.stringify({ iCalUId: legacyBareUid, seriesMasterId: 'series-h1' }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: wk2,
            },
        );
        syncRunDetails.push(
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: legacyBareUid, Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-01T15:05:00Z') },
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: legacyBareUid, Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk2, __mj_CreatedAt: new Date('2026-12-08T15:05:00Z') },
        );
        const untaggedWk2 = MapGraphEvent(
            { id: 'AAMk-h1-wk2', iCalUId: legacyBareUid, seriesMasterId: 'series-h1', subject: 'H1 Weekly Dec 8', start: { dateTime: '2026-12-08T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-08T15:30:00', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        untaggedWk2.Raw['categories'] = [];
        const h1Res = await new ConsentIntake(() => new Date('2026-12-09T15:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedWk2],
            { Mode: 'Tagged', Tag: 'Sync', WithdrawWindowDays: 30, SweptThrough: null, SkipTag: null, Sources: [], StandingIgnoresSensitivity: false },
            CONN_A,
            false,
            store,
        );
        expect(h1Res.Withdrawn).toBe(1);
        expect(activities.find((a) => UUIDsEqual(a.ID, actWk1))!.ExternalID).toBe(legacyBareUid);
        expect(activities.find((a) => UUIDsEqual(a.ID, actWk2))!.ExternalID).toBe(`withdrawn:${actWk2}`);

        // H2a: Exact bare-UID equality MUST NOT match across different occurrence dates!
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: 'ical-h2-bare',
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk1,
            __mj_CreatedAt: new Date('2026-12-01T15:10:00Z'),
        });
        const h2a = await store.ConsentedElsewhere(['ical-h2-bare'], CONN_A, new Map([['ical-h2-bare', wk2]]));
        expect(h2a.Failed).toBe(false);
        if (!h2a.Failed) expect(h2a.Value.has('ical-h2-bare')).toBe(false);

        // H2b: Two distinct >400-char UIDs sharing the 328-char prefix + same timestamp MUST NOT collide!
        const sharedPrefix = 'p'.repeat(340);
        const longUidA = `${sharedPrefix}-alpha-${'a'.repeat(80)}`;
        const longUidB = `${sharedPrefix}-beta-${'b'.repeat(80)}`;
        const keyA = ExternalKey(`${longUidA}@${wk1.toISOString()}`);
        const keyB = ExternalKey(`${longUidB}@${wk1.toISOString()}`);
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: keyB,
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk1,
            __mj_CreatedAt: new Date('2026-12-01T15:11:00Z'),
        });
        const h2b = await store.ConsentedElsewhere([keyA], CONN_A, new Map([[keyA, wk1]]), new Map([[keyA, longUidA]]));
        expect(h2b.Failed).toBe(false);
        if (!h2b.Failed) expect(h2b.Value.has(keyA)).toBe(false);

        // H3: 390-char recurring UID — unhashed legacy bare UID on Mailbox B matches hashed uid@ISO on Mailbox A!
        const uid390 = 'r'.repeat(390);
        const hashed390 = ExternalKey(`${uid390}@${wk1.toISOString()}`);
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: uid390,
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk1,
            __mj_CreatedAt: new Date('2026-12-01T15:12:00Z'),
        });
        const h3 = await store.ConsentedElsewhere([hashed390], CONN_A, new Map([[hashed390, wk1]]));
        expect(h3.Failed).toBe(false);
        if (!h3.Failed) expect(h3.Value.has(hashed390)).toBe(true);

        // H4: Rescheduled non-recurring >400-char UID AND uppercase vs lowercase projection both verify cleanly!
        const longResched = 'u'.repeat(420);
        const projLong = await ProjectMeetingToActivityTimeline(
            { Title: 'Long Non-Recurring', StartedAt: wk1, ICalUID: longResched, SourceRecordID: nextUuid(), SourceEntityName: 'Custom: Meetings' },
            provider,
            user,
        );
        expect(projLong.Success).toBe(true);
        // Simulate non-recurring reschedule to wk2 while Mailbox A consented with UPPERCASE ExternalKey at wk1
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runA,
            ExternalID: ExternalKey(longResched.toUpperCase()),
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk2,
            __mj_CreatedAt: new Date('2026-12-09T10:00:00Z'),
        });
        const h4 = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting', ExternalIDs: [ExternalKey(longResched.toUpperCase())] });
        expect(h4.Failed).toBe(false);
        if (!h4.Failed) {
            expect(h4.Value).toHaveLength(1);
            expect(UUIDsEqual(h4.Value[0].ActivityID, projLong.ActivityID!)).toBe(true);
        }

        // H5: Exact SourceLink match beats an older unrelated Meeting with non-object Details + same Regarding + same timestamp!
        const sharedSourceRec = nextUuid();
        const olderUnrelatedAct = nextUuid();
        activities.push({
            ID: olderUnrelatedAct,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Older Unrelated Array Details',
            Description: null,
            Location: null,
            StartedAt: wk1,
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: 'unrelated-arr-ext',
            ExternalThreadID: null,
            ICalUID: null,
            Details: JSON.stringify(['unrelated-array']),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: new Date('2026-11-01T00:00:00Z'),
        });
        activityLinks.push({
            ID: nextUuid(),
            ActivityID: olderUnrelatedAct,
            EntityID: ENTITY_SOURCE_MEETING_ID,
            RecordID: sharedSourceRec,
            Role: 'Regarding',
            Sequence: 1,
            IdentityKind: null,
            IdentityValue: null,
        });
        const actualProj = await ProjectMeetingToActivityTimeline(
            { Title: 'Exact Target Meeting', StartedAt: wk1, ICalUID: 'ical-h5-exact', SourceSystem: 'WorkspaceMeetings', SourceRecordID: sharedSourceRec, SourceEntityName: 'Custom: Meetings' },
            provider,
            user,
        );
        expect(actualProj.Success).toBe(true);
        const replayProj = await ProjectMeetingToActivityTimeline(
            { Title: 'Exact Target Meeting', StartedAt: wk1, Description: 'Updated notes', SourceSystem: 'WorkspaceMeetings', SourceRecordID: sharedSourceRec, SourceEntityName: 'Custom: Meetings' },
            provider,
            user,
        );
        expect(replayProj.Success).toBe(true);
        expect(UUIDsEqual(replayProj.ActivityID!, actualProj.ActivityID!)).toBe(true);

        // M1: Newer Excluded supersedes legacy grant after reschedule & after @ISO upgrade; duplicate replay across upgrade returns 1 record!
        const m1Uid = 'ical-m1-supersede';
        const m1Proj = await ProjectMeetingToActivityTimeline({ Title: 'M1 Non-Recurring', StartedAt: wk1, ICalUID: m1Uid }, provider, user);
        expect(m1Proj.Success).toBe(true);
        syncRunDetails.push(
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: m1Uid, Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-01T10:00:00Z') },
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: m1Uid, Decision: 'Excluded', DecidedByStage: 'Consent', Reason: 'Tag removed', OccurredAt: wk2, __mj_CreatedAt: new Date('2026-12-08T10:00:00Z') },
        );
        const m1AfterExclude = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting', ExternalIDs: [m1Uid] });
        expect(m1AfterExclude.Failed).toBe(false);
        if (!m1AfterExclude.Failed) expect(m1AfterExclude.Value).toHaveLength(0);

        const m1RecUid = 'ical-m1-recurring-upgrade';
        const m1RecAct = nextUuid();
        activities.push({
            ID: m1RecAct,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'M1 Recurring',
            Description: null,
            Location: null,
            StartedAt: wk1,
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: `${m1RecUid}@${wk1.toISOString()}`,
            ExternalThreadID: 'series-m1',
            ICalUID: m1RecUid,
            Details: JSON.stringify({ iCalUId: m1RecUid, seriesMasterId: 'series-m1' }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: wk1,
        });
        syncRunDetails.push(
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: m1RecUid, Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-01T10:00:00Z') },
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: `${m1RecUid}@${wk1.toISOString()}`, Decision: 'Duplicate', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-02T10:00:00Z') },
        );
        const m1Deduped = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting', ExternalIDs: [`${m1RecUid}@${wk1.toISOString()}`] });
        expect(m1Deduped.Failed).toBe(false);
        if (!m1Deduped.Failed) expect(m1Deduped.Value).toHaveLength(1);

        // M2: Manual Email NEVER persists ICalUID!
        const manualEmail = await new ActivityWriter().WriteManual(
            { TypeCode: 'Email', Title: 'Plain Email', StartedAt: wk1, ICalUID: 'email-key-must-be-ignored' },
            provider,
            user,
        );
        expect(manualEmail.Success).toBe(true);
        const savedEmail = activities.find((a) => UUIDsEqual(a.ID, manualEmail.ActivityID!));
        expect(savedEmail?.ICalUID).toBeNull();
    });

    it('Sign-off Round 5 H1: hashed recurring Dec 8 withdrawal NEVER falls back to Dec 1 Activity lacking ExternalThreadID', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const store = new DatabaseConsentStore(provider, user);
        const { ConsentIntake } = await import('../consent-intake.js');
        const fakePlugin = { Kind: 'Calendar' as const } as never;

        const wk1 = new Date('2026-12-01T15:00:00Z');
        const wk2 = new Date('2026-12-08T15:00:00Z');
        const longUid = 'h'.repeat(420);
        const actDec1 = nextUuid();
        const actDec8 = nextUuid();
        const runA = nextUuid();
        syncRuns.push({ ID: runA, ActivitySyncConnectionID: CONN_A });
        activities.push(
            {
                ID: actDec1,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Dec 1 Projected Without Thread',
                Description: 'Keep Dec 1',
                Location: null,
                StartedAt: wk1,
                EndedAt: new Date('2026-12-01T15:30:00Z'),
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'System',
                SourceSystem: 'WorkspaceMeetings',
                ExternalID: ExternalKey(actDec1),
                ExternalThreadID: null,
                ICalUID: ICalUIDKey(longUid),
                Details: JSON.stringify({ iCalUId: longUid }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: null,
                __mj_CreatedAt: wk1,
            },
            {
                ID: actDec8,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Dec 8 Recurring',
                Description: 'Withdraw Dec 8',
                Location: null,
                StartedAt: wk2,
                EndedAt: new Date('2026-12-08T15:30:00Z'),
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: ExternalKey(`${longUid}@${wk2.toISOString()}`),
                ExternalThreadID: 'series-long',
                ICalUID: ICalUIDKey(longUid),
                Details: JSON.stringify({ iCalUId: longUid, seriesMasterId: 'series-long' }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: wk2,
            },
        );
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runA,
            ExternalID: ExternalKey(`${longUid}@${wk2.toISOString()}`),
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk2,
            __mj_CreatedAt: new Date('2026-12-08T15:05:00Z'),
        });
        const untaggedDec8 = MapGraphEvent(
            { id: 'AAMk-dec8-long', iCalUId: longUid, seriesMasterId: 'series-long', subject: 'Dec 8 Recurring', start: { dateTime: '2026-12-08T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-08T15:30:00', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        untaggedDec8.Raw['categories'] = [];
        const res = await new ConsentIntake(() => new Date('2026-12-09T15:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedDec8],
            { Mode: 'Tagged', Tag: 'Sync', WithdrawWindowDays: 30, SweptThrough: null, SkipTag: null, Sources: [], StandingIgnoresSensitivity: false },
            CONN_A,
            false,
            store,
        );
        expect(res.Withdrawn).toBe(1);
        expect(activities.find((a) => UUIDsEqual(a.ID, actDec1))!.ExternalID).toBe(ExternalKey(actDec1));
        expect(activities.find((a) => UUIDsEqual(a.ID, actDec8))!.ExternalID).toBe(`withdrawn:${actDec8}`);
    });

    it('Sign-off Round 5 H2 + H3 + H4 + M1 + M2: non-recurring reschedule ConsentedElsewhere, 30s drift & casing withdrawal, global exact source-key precedence over linked fallback, manual long-UID raw Details preservation, and non-Meeting ICalUID isolation', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const store = new DatabaseConsentStore(provider, user);
        const { ConsentIntake } = await import('../consent-intake.js');
        const fakePlugin = { Kind: 'Calendar' as const } as never;

        const wk1 = new Date('2026-12-01T15:00:00Z');
        const wk2 = new Date('2026-12-08T15:00:00Z');
        const runA = nextUuid();
        const runB = nextUuid();
        syncRuns.push({ ID: runA, ActivitySyncConnectionID: CONN_A }, { ID: runB, ActivitySyncConnectionID: CONN_B });

        // H2: Rescheduled non-recurring meeting — Mailbox B consented at wk2, Mailbox A untags at wk2 -> kept!
        const reschedUid = 'ical-r5-nonrec-resched';
        const reschedAct = nextUuid();
        activities.push({
            ID: reschedAct,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Rescheduled Non-Recurring',
            Description: 'Shared',
            Location: null,
            StartedAt: wk2,
            EndedAt: new Date('2026-12-08T15:30:00Z'),
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: reschedUid,
            ExternalThreadID: null,
            ICalUID: reschedUid,
            Details: JSON.stringify({ iCalUId: reschedUid }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: wk1,
        });
        syncRunDetails.push(
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: reschedUid, Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-01T15:05:00Z') },
            { ID: nextUuid(), ActivitySyncRunID: runB, ExternalID: reschedUid, Decision: 'Duplicate', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk2, __mj_CreatedAt: new Date('2026-12-08T15:05:00Z') },
        );
        const untaggedResched = MapGraphEvent(
            { id: 'AAMk-r5-resched', iCalUId: reschedUid, subject: 'Rescheduled Non-Recurring', start: { dateTime: '2026-12-08T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-08T15:30:00', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        untaggedResched.Raw['categories'] = [];
        const h2Res = await new ConsentIntake(() => new Date('2026-12-09T15:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedResched],
            { Mode: 'Tagged', Tag: 'Sync', WithdrawWindowDays: 30, SweptThrough: null, SkipTag: null, Sources: [], StandingIgnoresSensitivity: false },
            CONN_A,
            false,
            store,
        );
        expect(h2Res.Withdrawn).toBe(0);
        expect(activities.find((a) => UUIDsEqual(a.ID, reschedAct))!.ExternalID).toBe(reschedUid);

        // H3: 30s drift + casing change still withdraws cleanly
        const driftUid = 'ICAL-R5-DRIFT-CASE';
        const driftAct = nextUuid();
        const t0 = new Date('2026-12-02T16:00:00.000Z');
        const t30 = new Date('2026-12-02T16:00:30.000Z');
        activities.push({
            ID: driftAct,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Drifted Case Meeting',
            Description: 'Withdraw me',
            Location: null,
            StartedAt: t0,
            EndedAt: new Date('2026-12-02T16:30:00.000Z'),
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: `${driftUid}@${t0.toISOString()}`,
            ExternalThreadID: 'series-drift',
            ICalUID: driftUid.toLowerCase(),
            Details: JSON.stringify({ iCalUId: driftUid, seriesMasterId: 'series-drift' }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: t0,
        });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runA,
            ExternalID: `${driftUid}@${t0.toISOString()}`,
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: t0,
            __mj_CreatedAt: new Date('2026-12-02T16:05:00Z'),
        });
        const untaggedDrift = MapGraphEvent(
            { id: 'AAMk-r5-drift', iCalUId: driftUid.toLowerCase(), seriesMasterId: 'series-drift', subject: 'Drifted Case Meeting', start: { dateTime: '2026-12-02T16:00:30', timeZone: 'UTC' }, end: { dateTime: '2026-12-02T16:30:30', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        untaggedDrift.Raw['categories'] = [];
        const h3Res = await new ConsentIntake(() => new Date('2026-12-03T16:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedDrift],
            { Mode: 'Tagged', Tag: 'Sync', WithdrawWindowDays: 30, SweptThrough: null, SkipTag: null, Sources: [], StandingIgnoresSensitivity: false },
            CONN_A,
            false,
            store,
        );
        expect(h3Res.Withdrawn).toBe(1);
        expect(activities.find((a) => UUIDsEqual(a.ID, driftAct))!.ExternalID).toBe(`withdrawn:${driftAct}`);

        // H4: Exact global SourceSystem+ExternalID (created WITHOUT SourceEntityName) beats unrelated linked array-Details row!
        const globalSourceRec = nextUuid();
        const unrelatedLinkedAct = nextUuid();
        activities.push({
            ID: unrelatedLinkedAct,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Unrelated Linked Array',
            Description: null,
            Location: null,
            StartedAt: wk1,
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: 'unrelated-h4-arr',
            ExternalThreadID: null,
            ICalUID: null,
            Details: JSON.stringify(['array-details']),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: CONN_A,
            __mj_CreatedAt: new Date('2026-10-01T00:00:00Z'),
        });
        activityLinks.push({
            ID: nextUuid(),
            ActivityID: unrelatedLinkedAct,
            EntityID: ENTITY_SOURCE_MEETING_ID,
            RecordID: globalSourceRec,
            Role: 'Regarding',
            Sequence: 1,
            IdentityKind: null,
            IdentityValue: null,
        });
        const firstNoEntity = await ProjectMeetingToActivityTimeline(
            { Title: 'Global Exact First', StartedAt: wk1, SourceSystem: 'WorkspaceMeetings', SourceRecordID: globalSourceRec },
            provider,
            user,
        );
        expect(firstNoEntity.Success).toBe(true);
        const replayWithEntity = await ProjectMeetingToActivityTimeline(
            { Title: 'Global Exact First', StartedAt: wk1, Description: 'Replay update', SourceSystem: 'WorkspaceMeetings', SourceRecordID: globalSourceRec, SourceEntityName: 'Custom: Meetings' },
            provider,
            user,
        );
        expect(replayWithEntity.Success).toBe(true);
        expect(UUIDsEqual(replayWithEntity.ActivityID!, firstNoEntity.ActivityID!)).toBe(true);

        // M1: Direct WriteManual with >400-char ICalUID preserves raw Details.iCalUId for consent verification
        const manualLongUid = 'm'.repeat(420);
        const manualLong = await new ActivityWriter().WriteManual(
            { TypeCode: 'Meeting', Title: 'Manual Long UID', StartedAt: wk1, ICalUID: manualLongUid },
            provider,
            user,
        );
        expect(manualLong.Success).toBe(true);
        const storedManual = activities.find((a) => UUIDsEqual(a.ID, manualLong.ActivityID!));
        expect(storedManual?.Details).toContain(manualLongUid);

        // M2: Stray non-Meeting Activity with ICalUID NEVER suppresses a legitimate Meeting write
        const strayNonMeetingTypeID = '77777777-7777-4777-8777-777777777777';
        const matchedNonMeeting = FindDuplicateActivityCandidate(
            [
                {
                    ID: nextUuid(),
                    ActivityTypeID: strayNonMeetingTypeID,
                    ICalUID: 'ical-shared-collision',
                    StartedAt: wk1,
                    ExternalThreadID: null,
                },
            ],
            {
                ActivityTypeID: MEETING_TYPE_ID,
                ICalUID: 'ical-shared-collision',
                StartedAt: wk1,
            },
        );
        expect(matchedNonMeeting).toBeNull();
    });

    it('Sign-off Round 6 H1 + H2 + M3: legacy recurring detail with ExternalThreadID NEVER withdraws Dec 1 when Dec 8 Activity is absent; mixed-case >400-char suffixes share canonical hash; MaxRows:1 for Dec 1 returns Dec 1 instead of Dec 8', async () => {
        const provider = createMockDbProvider();
        const user = { ID: USER_ID } as UserInfo;
        const store = new DatabaseConsentStore(provider, user);
        const { ConsentIntake } = await import('../consent-intake.js');
        const { StableExternalId } = await import('../consent.js');
        const fakePlugin = { Kind: 'Calendar' as const } as never;

        const wk1 = new Date('2026-12-01T15:00:00Z');
        const wk2 = new Date('2026-12-08T15:00:00Z');
        const runA = nextUuid();
        const runB = nextUuid();
        syncRuns.push({ ID: runA, ActivitySyncConnectionID: CONN_A }, { ID: runB, ActivitySyncConnectionID: CONN_B });

        // H1: Dec 1 projected Activity without ExternalThreadID; Dec 8 legacy recurring detail with ExternalThreadID,
        // Dec 8 Activity absent -> untagging Dec 8 MUST NOT withdraw Dec 1!
        const uidShort = 'uid-h1';
        const actDec1 = nextUuid();
        activities.push({
            ID: actDec1,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Dec 1 Projected',
            Description: 'Keep Dec 1',
            Location: null,
            StartedAt: wk1,
            EndedAt: new Date('2026-12-01T15:30:00Z'),
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'System',
            SourceSystem: 'WorkspaceMeetings',
            ExternalID: ExternalKey(actDec1),
            ExternalThreadID: null,
            ICalUID: uidShort,
            Details: JSON.stringify({ iCalUId: uidShort }),
            LoggedByUserID: USER_ID,
            ActivitySyncConnectionID: null,
            __mj_CreatedAt: wk1,
        });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runA,
            ExternalID: uidShort,
            ExternalThreadID: 'series-h1-legacy',
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk2,
            __mj_CreatedAt: new Date('2026-12-08T15:05:00Z'),
        });
        const untaggedDec8 = MapGraphEvent(
            { id: 'AAMk-r6-dec8', iCalUId: uidShort, seriesMasterId: 'series-h1-legacy', subject: 'Dec 8', start: { dateTime: '2026-12-08T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-08T15:30:00', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        untaggedDec8.Raw['categories'] = [];
        const h1Res = await new ConsentIntake(() => new Date('2026-12-09T15:00:00Z')).Withdraw(
            fakePlugin,
            { Mailbox: 'ae-one@acme.test', Since: null, Limit: 50 },
            [untaggedDec8],
            { Mode: 'Tagged', Tag: 'Sync', WithdrawWindowDays: 30, SweptThrough: null, SkipTag: null, Sources: [], StandingIgnoresSensitivity: false },
            CONN_A,
            false,
            store,
        );
        expect(h1Res.Withdrawn).toBe(0);
        expect(activities.find((a) => UUIDsEqual(a.ID, actDec1))!.ExternalID).toBe(ExternalKey(actDec1));

        // H2: Two >400-char UIDs with differing MixedCase suffix beyond char 328 produce identical
        // canonical ICalUIDKey AND correlate cleanly in ConsentedElsewhere even when ExternalKey hashes differ!
        const longMixedA = `${'a'.repeat(400)}MixedCaseSuffix`;
        const longMixedB = `${'a'.repeat(400)}mixedcasesuffix`;
        const evA = MapGraphEvent(
            { id: 'AAMk-mixA', iCalUId: longMixedA, subject: 'Mixed', start: { dateTime: '2026-12-01T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-01T15:30:00', timeZone: 'UTC' } },
            ['ae-one@acme.test'],
        )!;
        const evB = MapGraphEvent(
            { id: 'AAMk-mixB', iCalUId: longMixedB, subject: 'Mixed', start: { dateTime: '2026-12-01T15:00:00', timeZone: 'UTC' }, end: { dateTime: '2026-12-01T15:30:00', timeZone: 'UTC' } },
            ['ae-two@acme.test'],
        )!;
        const keyMixedA = StableExternalId(evA, 'Calendar');
        const keyMixedB = StableExternalId(evB, 'Calendar');
        expect(ICalUIDKey(longMixedA)).toBe(ICalUIDKey(longMixedB));
        const mixedActId = nextUuid();
        activities.push({
            ID: mixedActId,
            ActivityTypeID: MEETING_TYPE_ID,
            Title: 'Mixed Case Long UID',
            Description: null,
            Location: null,
            StartedAt: wk1,
            EndedAt: null,
            Status: 'Scheduled',
            Direction: 'Internal',
            Visibility: 'Internal',
            Source: 'Integration',
            SourceSystem: 'Microsoft365',
            ExternalID: keyMixedB,
            ExternalThreadID: null,
            ICalUID: ICalUIDKey(longMixedB),
            Details: JSON.stringify({ iCalUId: longMixedB }),
            LoggedByUserID: user.ID,
            ActivitySyncConnectionID: CONN_B,
            __mj_CreatedAt: new Date('2026-12-01T15:05:00Z'),
        });
        syncRunDetails.push({
            ID: nextUuid(),
            ActivitySyncRunID: runB,
            ExternalID: keyMixedB,
            Decision: 'Included',
            DecidedByStage: 'Consent',
            Reason: 'Tagged "Sync"',
            OccurredAt: wk1,
            __mj_CreatedAt: new Date('2026-12-01T15:05:00Z'),
        });
        const h2Res = await store.ConsentedElsewhere(
            [keyMixedA],
            CONN_A,
            new Map([[keyMixedA, wk1]]),
            new Map([[keyMixedA, longMixedA]]),
        );
        expect(h2Res.Failed).toBe(false);
        if (!h2Res.Failed) expect(h2Res.Value.has(keyMixedA)).toBe(true);

        // M3: Requesting Dec 1 with MaxRows: 1 in a series that also has newer Dec 8 returns Dec 1 (NOT Dec 8)!
        const busyUid = 'ical-m3-busy-series';
        const busyDec1Act = nextUuid();
        const busyDec8Act = nextUuid();
        activities.push(
            {
                ID: busyDec1Act,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Busy Dec 1',
                Description: null,
                Location: null,
                StartedAt: wk1,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: `${busyUid}@${wk1.toISOString()}`,
                ExternalThreadID: 'series-m3',
                ICalUID: busyUid,
                Details: JSON.stringify({ iCalUId: busyUid, seriesMasterId: 'series-m3' }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: wk1,
            },
            {
                ID: busyDec8Act,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Busy Dec 8',
                Description: null,
                Location: null,
                StartedAt: wk2,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: `${busyUid}@${wk2.toISOString()}`,
                ExternalThreadID: 'series-m3',
                ICalUID: busyUid,
                Details: JSON.stringify({ iCalUId: busyUid, seriesMasterId: 'series-m3' }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: wk2,
            },
        );
        syncRunDetails.push(
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: `${busyUid}@${wk1.toISOString()}`, ExternalThreadID: 'series-m3', Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk1, __mj_CreatedAt: new Date('2026-12-01T15:05:00Z') },
            { ID: nextUuid(), ActivitySyncRunID: runA, ExternalID: `${busyUid}@${wk2.toISOString()}`, ExternalThreadID: 'series-m3', Decision: 'Included', DecidedByStage: 'Consent', Reason: 'Tagged "Sync"', OccurredAt: wk2, __mj_CreatedAt: new Date('2026-12-08T15:05:00Z') },
        );
        const m3Res = await store.ConsentedActivities({
            ConnectionID: CONN_A,
            TypeCode: 'Meeting',
            ExternalIDs: [`${busyUid}@${wk1.toISOString()}`],
            MaxRows: 1,
        });
        expect(m3Res.Failed).toBe(false);
        if (!m3Res.Failed) {
            expect(m3Res.Value).toHaveLength(1);
            expect(UUIDsEqual(m3Res.Value[0].ActivityID, busyDec1Act)).toBe(true);
        }
    });

    it('Round 11 H4 + Round 12 H2: pre-upgrade hashed detail deterministically selects populated canonical Activity regardless of candidate ordering or mixed-case raw UID beyond prefix', async () => {
        const longUidLegacy = `LONG-UID-ORDER-CHECK-${'X'.repeat(350)}-UpPeR-TaIl-${'Z'.repeat(60)}`;
        const longUidCanonical = `LONG-UID-ORDER-CHECK-${'X'.repeat(350)}-uPpEr-tAiL-${'z'.repeat(60)}`;
        const startedAt = new Date('2026-12-30T17:00:00Z');
        const hashedKey = ExternalKey(longUidLegacy);
        const canonicalKey = ICalUIDKey(longUidCanonical)!;
        expect(canonicalKey).toBe(ICalUIDKey(longUidLegacy));

        for (const order of ['canonical-first', 'null-first'] as const) {
            activities = [];
            activityLinks = [];
            syncRuns = [];
            syncRunDetails = [];
            const canonicalActId = nextUuid();
            const nullKeyActId = nextUuid();
            const runId = nextUuid();

            const canonicalRow: StoredActivity = {
                ID: canonicalActId,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Canonical Meeting',
                Description: null,
                Location: null,
                StartedAt: startedAt,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: 'mailbox-b-event',
                ExternalThreadID: null,
                ICalUID: canonicalKey,
                Details: JSON.stringify({ iCalUId: longUidCanonical }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_B,
                __mj_CreatedAt: startedAt,
            };
            const nullKeyRow: StoredActivity = {
                ID: nullKeyActId,
                ActivityTypeID: MEETING_TYPE_ID,
                Title: 'Legacy Null-Key Row',
                Description: null,
                Location: null,
                StartedAt: startedAt,
                EndedAt: null,
                Status: 'Scheduled',
                Direction: 'Internal',
                Visibility: 'Internal',
                Source: 'Integration',
                SourceSystem: 'Microsoft365',
                ExternalID: hashedKey,
                ExternalThreadID: null,
                ICalUID: null,
                Details: JSON.stringify({ iCalUId: longUidLegacy }),
                LoggedByUserID: USER_ID,
                ActivitySyncConnectionID: CONN_A,
                __mj_CreatedAt: startedAt,
            };
            activities.push(...(order === 'canonical-first' ? [canonicalRow, nullKeyRow] : [nullKeyRow, canonicalRow]));
            syncRuns.push({ ID: runId, ActivitySyncConnectionID: CONN_A });
            syncRunDetails.push({
                ID: nextUuid(),
                ActivitySyncRunID: runId,
                ExternalID: hashedKey,
                Decision: 'Included',
                DecidedByStage: 'Consent',
                Reason: 'Tagged "Sync"',
                OccurredAt: startedAt,
                __mj_CreatedAt: startedAt,
            });

            const store = new DatabaseConsentStore(createMockDbProvider(), { ID: USER_ID } as UserInfo);
            const res = await store.ConsentedActivities({ ConnectionID: CONN_A, TypeCode: 'Meeting' });
            expect(res.Failed).toBe(false);
            if (!res.Failed) {
                expect(res.Value).toHaveLength(1);
                expect(UUIDsEqual(res.Value[0].ActivityID, canonicalActId)).toBe(true);
            }
        }
    });
});

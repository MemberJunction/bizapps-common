import { afterEach, describe, expect, it, vi } from 'vitest';
import { Metadata, type IMetadataProvider, type IRunViewProvider, type RunViewParams } from '@memberjunction/core';
import { ConsentRow, ContactPreferenceEngine } from '../contact-preference-engine.js';
import { IsDatabaseProvider } from '../provider-utils.js';
import { IsUniqueConstraintError } from '../sql-error-utils.js';

const METHOD = '11111111-1111-1111-1111-111111111111';
const PURPOSE = '22222222-2222-2222-2222-222222222222';
const ORG_A = '33333333-3333-3333-3333-333333333333';
const ORG_B = '44444444-4444-4444-4444-444444444444';

const consent = (status: ConsentRow['ConsentStatus'], purposeID: string | null, requestingOrganizationID: string | null): ConsentRow => ({
    ContactMethodID: METHOD,
    ConsentPurposeID: purposeID,
    RequestingOrganizationID: requestingOrganizationID,
    ConsentStatus: status,
});

describe('ContactPreferenceEngine.ResolveConsentForScope', () => {
    const rows = [
        consent('Opted In', null, null),       // general, anyone
        consent('Opted Out', PURPOSE, null),   // Marketing, anyone
        consent('Opted In', PURPOSE, ORG_A),   // Marketing, asked by org A
        consent('Opted Out', null, ORG_B),     // general, asked by org B
    ];
    const resolve = ContactPreferenceEngine.ResolveConsentForScope;

    it('rung 1: this purpose asked by this organization wins over everything', () => {
        expect(resolve(rows, { PurposeID: PURPOSE, RequestingOrganizationID: ORG_A })?.ConsentStatus).toBe('Opted In');
        expect(resolve(rows, { PurposeID: PURPOSE, RequestingOrganizationID: ORG_A.toLowerCase() })?.ConsentStatus).toBe('Opted In');
    });

    it('rung 2 vs rung 3 (Option R): Opted Out wins over Opted In when both (purpose, null) and (null, org) exist; decided status beats Not Specified; ties return rung 2', () => {
        // Order changed on purpose (Option R): when both (purpose, null) and (null, org) exist,
        // an org-wide opt-out beats a general-org purpose opt-in so a staff-recorded (Marketing, null)
        // opt-in can never shadow a sender-scoped (null, Org B) unsubscribe-all.
        const statuses: Array<ConsentRow['ConsentStatus']> = ['Opted Out', 'Opted In', 'Not Specified'];
        const expected = (r2: ConsentRow['ConsentStatus'], r3: ConsentRow['ConsentStatus']): ConsentRow['ConsentStatus'] => {
            if (r2 === 'Opted Out' || r3 === 'Opted Out') return 'Opted Out';
            if (r2 === 'Opted In' || r3 === 'Opted In') return 'Opted In';
            return 'Not Specified';
        };
        for (const r2 of statuses) {
            for (const r3 of statuses) {
                const picked = resolve(
                    [consent(r2, PURPOSE, null), consent(r3, null, ORG_B)],
                    { PurposeID: PURPOSE, RequestingOrganizationID: ORG_B },
                );
                expect(picked?.ConsentStatus).toBe(expected(r2, r3));
                if (r2 === r3) {
                    // Ties return rung 2 (purpose, null)
                    expect(picked?.ConsentPurposeID).toBe(PURPOSE);
                    expect(picked?.RequestingOrganizationID).toBeNull();
                }
            }
        }
        // Specific regression: (Marketing, null) Opted In vs (null, Org B) Opted Out -> Opted Out
        expect(
            resolve(
                [consent('Opted In', PURPOSE, null), consent('Opted Out', null, ORG_B)],
                { PurposeID: PURPOSE, RequestingOrganizationID: ORG_B },
            )?.ConsentStatus,
        ).toBe('Opted Out');
        expect(resolve(rows, { PurposeID: PURPOSE, RequestingOrganizationID: ORG_B })?.ConsentStatus).toBe('Opted Out');
    });

    it('general never means default: a general opt-in loses to a Marketing opt-out for a Marketing question', () => {
        expect(resolve(rows, { PurposeID: PURPOSE })?.ConsentStatus).toBe('Opted Out');
    });

    it("rung 3: a question with no purpose uses the organization's general row", () => {
        expect(resolve(rows, { RequestingOrganizationID: ORG_B })?.ConsentStatus).toBe('Opted Out');
    });

    it('rung 4: the general row from anyone answers everything else', () => {
        expect(resolve(rows, {})?.ConsentStatus).toBe('Opted In');
        expect(resolve(rows, { RequestingOrganizationID: ORG_A })?.ConsentStatus).toBe('Opted In');
        const other = '55555555-5555-5555-5555-555555555555';
        expect(resolve(rows, { PurposeID: other, RequestingOrganizationID: ORG_A })?.ConsentStatus).toBe('Opted In');
    });

    it('rung 5: nothing recorded', () => {
        expect(resolve([], { PurposeID: PURPOSE })).toBeNull();
        expect(resolve([consent('Opted Out', PURPOSE, ORG_A)], {})).toBeNull();
    });
});

describe('ContactPreferenceEngine.DecideContact', () => {
    const decide = ContactPreferenceEngine.DecideContact;

    it('refuses when there is no contact method on the channel', () => {
        const d = decide([], 'SMS');
        expect(d).toMatchObject({ Allowed: false, Status: 'No Contact Method' });
        expect(d.Reason).toContain('SMS');
    });

    it('allows when any method on the channel is opted in, even beside an opt-out', () => {
        expect(decide(['Opted Out', 'Opted In'], 'Email')).toMatchObject({ Allowed: true, Status: 'Opted In' });
    });

    it('refuses when every method on the channel is opted out', () => {
        expect(decide(['Opted Out', 'Opted Out'], 'Phone')).toMatchObject({ Allowed: false, Status: 'Opted Out' });
    });

    it('allows an unspecified status by default, because every pre-existing method has nothing recorded', () => {
        expect(decide(['Opted Out', 'Not Specified'], 'Email')).toMatchObject({ Allowed: true, Status: 'Not Specified' });
    });

    it('refuses an unspecified status when the policy requires an explicit opt-in', () => {
        const d = decide(['Not Specified'], 'Email', { RequireOptIn: true });
        expect(d).toMatchObject({ Allowed: false, Status: 'Not Specified' });
        expect(d.Reason).toContain('required');
    });
});

describe('ContactPreferenceEngine.CanContact with an unknown purpose', () => {
    it('refuses with Unknown Purpose instead of answering from the general consent', async () => {
        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'Purposes', { value: [{ ID: PURPOSE, Name: 'Marketing', IsActive: true, Sequence: 10 }] });
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        const d = await engine.CanContact({ PersonID: METHOD }, 'Email', { Purpose: 'Markting' });
        expect(d).toMatchObject({ Allowed: false, Status: 'Unknown Purpose' });
        expect(d.Reason).toContain('Markting');
    });
});

describe('ContactPreferenceEngine.Channels', () => {
    it('lists the three core message types Comms routes on', () => {
        expect([...ContactPreferenceEngine.Channels]).toEqual(['Email', 'Phone', 'SMS']);
    });
});

describe('ContactPreferenceEngine RLS-safe two-step consent reads', () => {
    it('reads Contact Methods first and queries Consents by explicit ContactMethodID IN (...) with no raw vw* subquery', async () => {
        const seenParams: RunViewParams[] = [];
        const mockProvider = {
            RunView: vi.fn(async (params: RunViewParams) => {
                seenParams.push(params);
                if (params.EntityName === 'MJ_BizApps_Common: Contact Methods') {
                    return { Success: true, Results: [{ ID: METHOD }] };
                }
                return {
                    Success: true,
                    Results: [consent('Opted In', PURPOSE, null)],
                };
            }),
        } as unknown as IRunViewProvider;

        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        Object.defineProperty(engine, 'Purposes', { value: [{ ID: PURPOSE, Name: 'Marketing', IsActive: true, Sequence: 10 }] });
        Object.defineProperty(engine, 'MessageTypes', { value: [{ ID: 'msg-email', Type: 'Email' }] });
        Object.defineProperty(engine, 'ContactTypes', {
            value: [{ ID: 'ct-email', Name: 'Email', IsActive: true, CommunicationBaseMessageTypeID: 'msg-email' }],
        });
        Object.defineProperty(engine, 'RunViewProviderToUse', { value: mockProvider });

        const decision = await engine.CanContact({ PersonID: 'person-1' }, 'Email', { Purpose: 'Marketing' });
        expect(decision.Allowed).toBe(true);
        expect(decision.Status).toBe('Opted In');
        expect(seenParams).toHaveLength(2);
        expect(seenParams[0].EntityName).toBe('MJ_BizApps_Common: Contact Methods');
        expect(seenParams[1].EntityName).toBe('MJ_BizApps_Common: Contact Method Consents');
        expect(seenParams[1].ExtraFilter).toContain(`ContactMethodID IN ('${METHOD}')`);
        expect(seenParams[1].ExtraFilter).not.toMatch(/\bSELECT\b/i);
        expect(seenParams[0].CacheLocal).toBe(false);
        expect(seenParams[1].CacheLocal).toBe(false);
    });

    it('short-circuits without querying Consents when no Contact Methods match on that channel', async () => {
        const runView = vi.fn(async () => ({ Success: true, Results: [] }));
        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        Object.defineProperty(engine, 'Purposes', { value: [] });
        Object.defineProperty(engine, 'MessageTypes', { value: [{ ID: 'msg-email', Type: 'Email' }] });
        Object.defineProperty(engine, 'ContactTypes', {
            value: [{ ID: 'ct-email', Name: 'Email', IsActive: true, CommunicationBaseMessageTypeID: 'msg-email' }],
        });
        Object.defineProperty(engine, 'RunViewProviderToUse', { value: { RunView: runView } as unknown as IRunViewProvider });

        const decision = await engine.CanContact({ PersonID: 'person-1' }, 'Email', {});
        expect(decision.Status).toBe('No Contact Method');
        expect(runView).toHaveBeenCalledTimes(1);
    });
});

describe('ContactPreferenceEngine.SetConsent and OptOutByValue RecordedByUserID attribution', () => {
    function makeWriteEngine(methodIDs: string[] = ['method-1']) {
        const queuedRows: Array<{ NewConsentStatus: string; RecordedByUserID: string | null }> = [];
        const fakeConsent = {
            ConsentStatus: 'Not Specified',
            IsLatestChange: vi.fn(() => true),
            RecordConsentChange: vi.fn(async () => {
                const row = { NewConsentStatus: 'Not Specified', RecordedByUserID: 'system-user-id' as string | null };
                queuedRows.push(row);
                return row;
            }),
            Save: vi.fn(async () => true),
            LatestResult: undefined,
        };
        const mockWriteProvider = {
            RunView: vi.fn(async () => ({ Success: true, Results: [] })),
        } as unknown as IMetadataProvider;
        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        Object.defineProperty(engine, 'Purposes', { value: [{ ID: 'purpose-mkt', Name: 'Marketing', IsActive: true, Sequence: 10 }] });
        Object.defineProperty(engine, 'ProviderToUse', { value: mockWriteProvider });
        Object.defineProperty(engine, 'RunViewProviderToUse', { value: mockWriteProvider });
        Object.defineProperty(engine, 'findOrCreateConsent', { value: vi.fn(async () => fakeConsent) });
        Object.defineProperty(engine, 'findContactMethodIDsByValue', { value: vi.fn(async () => methodIDs) });
        return { engine, queuedRows, fakeConsent };
    }

    it('overrides history RecordedByUserID when SetConsent receives RecordedByUserID', async () => {
        const { engine, queuedRows } = makeWriteEngine();
        const res = await engine.SetConsent({
            ContactMethodID: 'method-1',
            Purpose: 'Marketing',
            Status: 'Opted In',
            Source: 'Web Form',
            RecordedByUserID: 'acting-user-123',
        });
        expect(res.Success).toBe(true);
        expect(queuedRows).toHaveLength(1);
        expect(queuedRows[0].RecordedByUserID).toBe('acting-user-123');
    });

    it('preserves RecordConsentChange default RecordedByUserID when RecordedByUserID is omitted', async () => {
        const { engine, queuedRows } = makeWriteEngine();
        const res = await engine.SetConsent({
            ContactMethodID: 'method-1',
            Purpose: 'Marketing',
            Status: 'Opted Out',
            Source: 'Staff',
        });
        expect(res.Success).toBe(true);
        expect(queuedRows).toHaveLength(1);
        expect(queuedRows[0].RecordedByUserID).toBe('system-user-id');
    });

    it('forwards optional 7th recordedByUserID argument through OptOutByValue while keeping 6-arg callers unchanged', async () => {
        const { engine, queuedRows } = makeWriteEngine(['method-1', 'method-2']);
        const withActor = await engine.OptOutByValue(
            'alice@example.test',
            { Purpose: 'Marketing' },
            'Unsubscribe Link',
            new Date('2026-12-31T00:00:00Z'),
            null,
            undefined,
            'acting-user-456',
        );
        expect(withActor.Matched).toBe(2);
        expect(withActor.MatchedIDs).toEqual(['method-1', 'method-2']);
        expect(withActor.Changed).toBe(2);
        expect(queuedRows.map((r) => r.RecordedByUserID)).toEqual(['acting-user-456', 'acting-user-456']);

        queuedRows.length = 0;
        const sixArg = await engine.OptOutByValue(
            'alice@example.test',
            { Purpose: 'Marketing' },
            'Unsubscribe Link',
            new Date('2026-12-31T00:00:00Z'),
            null,
            undefined,
        );
        expect(sixArg.Matched).toBe(2);
        expect(sixArg.MatchedIDs).toEqual(['method-1', 'method-2']);
        expect(queuedRows.map((r) => r.RecordedByUserID)).toEqual(['system-user-id', 'system-user-id']);
    });
});

describe('IsUniqueConstraintError shared helper', () => {
    it('matches SQL Server 2627/2601, PostgreSQL 23505, structured error fields, generic phrases, and named constraints without false-matching GUIDs', () => {
        expect(IsUniqueConstraintError('Violation of UNIQUE KEY constraint UQ_ContactMethodConsent_Method_Purpose_Organization (2627)')).toBe(true);
        expect(IsUniqueConstraintError('Cannot insert duplicate key row (2601)')).toBe(true);
        expect(IsUniqueConstraintError('error: duplicate key value violates unique constraint (23505)')).toBe(true);
        expect(IsUniqueConstraintError('Msg 2627, Level 14, State 1')).toBe(true);
        expect(IsUniqueConstraintError({ number: 2627, message: 'unique failure' })).toBe(true);
        expect(IsUniqueConstraintError({ originalError: { number: 2601 }, message: 'outer' })).toBe(true);
        expect(IsUniqueConstraintError({ code: '23505', message: 'pg failure' })).toBe(true);
        expect(
            IsUniqueConstraintError('custom_constraint failed', ['custom_constraint']),
        ).toBe(true);
        expect(IsUniqueConstraintError('Connection timeout while reading table')).toBe(false);
        // Bare digits inside a UUID must NOT false-match SQL Server 2601/2627 or PG 23505
        expect(IsUniqueConstraintError('FK error on record 11112627-2601-4111-8111-111123505111')).toBe(false);
    });
});

describe('ContactPreferenceEngine unconditional wide opt-out cascade and concurrency retry', () => {
    interface InMemoryConsentRecord {
        ID: string;
        ContactMethodID: string;
        ConsentPurposeID: string | null;
        RequestingOrganizationID: string | null;
        ConsentStatus: 'Opted In' | 'Opted Out' | 'Not Specified';
        history: Array<{ NewConsentStatus: string; ConsentStatusAt: Date; RecordedByUserID: string | null }>;
    }

    function makeInMemoryConsentEngine(options?: {
        initial?: InMemoryConsentRecord[];
        transactional?: boolean;
        failFirstSaveWith?: string;
        injectRaceRowOnFirstSave?: InMemoryConsentRecord;
        failCascadeForID?: string;
    }) {
        const store: InMemoryConsentRecord[] = (options?.initial ?? []).map((r) => ({
            ...r,
            history: [...r.history],
        }));
        let nextId = 100;
        let saveCount = 0;
        let txBegins = 0;
        let txCommits = 0;
        let txRollbacks = 0;
        let snapshot: InMemoryConsentRecord[] | null = null;
        const runViewCalls: RunViewParams[] = [];

        const wrapRecord = (rec: InMemoryConsentRecord, isNew: boolean) => {
            const pendingHistory: Array<{ NewConsentStatus: string; ConsentStatusAt: Date; RecordedByUserID: string | null }> = [];
            const entity = {
                get ID() { return rec.ID; },
                get IsSaved() { return !isNew; },
                get ContactMethodID() { return rec.ContactMethodID; },
                set ContactMethodID(v: string) { rec.ContactMethodID = v; },
                get ConsentPurposeID() { return rec.ConsentPurposeID; },
                set ConsentPurposeID(v: string | null) { rec.ConsentPurposeID = v; },
                get RequestingOrganizationID() { return rec.RequestingOrganizationID; },
                set RequestingOrganizationID(v: string | null) { rec.RequestingOrganizationID = v; },
                get ConsentStatus() { return rec.ConsentStatus; },
                set ConsentStatus(v: 'Opted In' | 'Opted Out' | 'Not Specified') { rec.ConsentStatus = v; },
                History: { Load: vi.fn(async () => true) },
                NewRecord: vi.fn(() => undefined),
                IsLatestChange: vi.fn((at: Date) => {
                    if (rec.history.length === 0) return true;
                    const maxMs = Math.max(...rec.history.map((h) => h.ConsentStatusAt.getTime()));
                    return at.getTime() >= maxMs;
                }),
                RecordConsentChange: vi.fn(async (_source: string | null, at: Date) => {
                    const row = {
                        NewConsentStatus: rec.ConsentStatus,
                        ConsentStatusAt: at,
                        RecordedByUserID: 'system-user-id' as string | null,
                    };
                    pendingHistory.push(row);
                    return row;
                }),
                LatestResult: undefined as { CompleteMessage?: string } | undefined,
                Save: vi.fn(async () => {
                    saveCount++;
                    if (saveCount === 1 && options?.failFirstSaveWith) {
                        if (options.injectRaceRowOnFirstSave) {
                            store.push({
                                ...options.injectRaceRowOnFirstSave,
                                history: [...options.injectRaceRowOnFirstSave.history],
                            });
                        }
                        entity.LatestResult = { CompleteMessage: options.failFirstSaveWith };
                        return false;
                    }
                    if (options?.failCascadeForID && rec.ID === options.failCascadeForID) {
                        entity.LatestResult = { CompleteMessage: 'simulated cascade save failure' };
                        return false;
                    }
                    if (isNew) {
                        store.push(rec);
                        isNew = false;
                    }
                    rec.history.push(...pendingHistory);
                    pendingHistory.length = 0;
                    return true;
                }),
            };
            return entity;
        };

        const matchesScopeClause = (rec: InMemoryConsentRecord, clause: string): boolean => {
            if (/ConsentPurposeID IS NULL/i.test(clause) && rec.ConsentPurposeID !== null) return false;
            if (/RequestingOrganizationID IS NULL/i.test(clause) && rec.RequestingOrganizationID !== null) return false;
            const purpEq = clause.match(/ConsentPurposeID='([^']+)'/i);
            if (purpEq && (rec.ConsentPurposeID ?? '').toLowerCase() !== purpEq[1].toLowerCase()) return false;
            const orgEq = clause.match(/RequestingOrganizationID='([^']+)'/i);
            if (orgEq && (rec.RequestingOrganizationID ?? '').toLowerCase() !== orgEq[1].toLowerCase()) return false;
            return true;
        };

        const matchesFilter = (rec: InMemoryConsentRecord, filter: string): boolean => {
            const cmMatch = filter.match(/ContactMethodID='([^']+)'/i);
            if (cmMatch && rec.ContactMethodID.toLowerCase() !== cmMatch[1].toLowerCase()) return false;
            if (/ConsentStatus='Opted In'/i.test(filter) && rec.ConsentStatus !== 'Opted In') return false;
            if (/ConsentStatus='Opted Out'/i.test(filter) && rec.ConsentStatus !== 'Opted Out') return false;
            // Wider-scope OR clauses used by FindNewerWiderOptOut
            const widerOr = filter.match(/AND \((.+)\)$/i);
            if (widerOr && widerOr[1].includes('ConsentPurposeID IS NULL AND RequestingOrganizationID IS NULL')) {
                const branches = widerOr[1].split(/\s+OR\s+/i);
                return branches.some((b) => matchesScopeClause(rec, b));
            }
            if (/\(ConsentPurposeID IS NOT NULL OR RequestingOrganizationID IS NOT NULL\)/i.test(filter)) {
                return rec.ConsentPurposeID !== null || rec.RequestingOrganizationID !== null;
            }
            if (/ConsentPurposeID IS NOT NULL/i.test(filter) && rec.ConsentPurposeID === null) return false;
            if (/RequestingOrganizationID IS NOT NULL/i.test(filter) && rec.RequestingOrganizationID === null) return false;
            if (/ConsentPurposeID IS NULL/i.test(filter) && rec.ConsentPurposeID !== null) return false;
            if (/RequestingOrganizationID IS NULL/i.test(filter) && rec.RequestingOrganizationID !== null) return false;
            const purpEq = filter.match(/ConsentPurposeID='([^']+)'/i);
            if (purpEq && (rec.ConsentPurposeID ?? '').toLowerCase() !== purpEq[1].toLowerCase()) return false;
            const orgEq = filter.match(/RequestingOrganizationID='([^']+)'/i);
            if (orgEq && (rec.RequestingOrganizationID ?? '').toLowerCase() !== orgEq[1].toLowerCase()) return false;
            return true;
        };

        const provider: Record<string, unknown> = {
            RunView: vi.fn(async (params: RunViewParams) => {
                runViewCalls.push(params);
                const filter = typeof params.ExtraFilter === 'string' ? params.ExtraFilter : '';
                if (params.EntityName === 'MJ_BizApps_Common: Contact Method Consent Histories') {
                    const idMatches = Array.from(filter.matchAll(/'([^']+)'/g)).map((m) => m[1].toLowerCase());
                    const rows = store
                        .filter((r) => idMatches.includes(r.ID.toLowerCase()))
                        .flatMap((r) =>
                            r.history.map((h) => ({
                                ContactMethodConsentID: r.ID,
                                ConsentStatusAt: h.ConsentStatusAt,
                                ConsentSource: 'Unsubscribe Link',
                                ConsentDetails: null,
                                RecordedByUserID: h.RecordedByUserID,
                            })),
                        );
                    return { Success: true, Results: rows };
                }
                const hits = store.filter((r) => matchesFilter(r, filter));
                if (params.ResultType === 'simple') {
                    return {
                        Success: true,
                        Results: hits.map((r) => ({ ID: r.ID })),
                    };
                }
                return {
                    Success: true,
                    Results: hits.map((r) => wrapRecord(r, false)),
                };
            }),
            GetEntityObject: vi.fn(async () => {
                const fresh: InMemoryConsentRecord = {
                    ID: `consent-${++nextId}`,
                    ContactMethodID: '',
                    ConsentPurposeID: null,
                    RequestingOrganizationID: null,
                    ConsentStatus: 'Not Specified',
                    history: [],
                };
                return wrapRecord(fresh, true);
            }),
        };

        if (options?.transactional) {
            provider.SupportsEntityTransactions = true;
            provider.BeginEntityTransaction = vi.fn(async () => {
                txBegins++;
                snapshot = store.map((r) => ({ ...r, history: [...r.history] }));
                return {
                    Commit: vi.fn(async () => {
                        txCommits++;
                        snapshot = null;
                    }),
                    Rollback: vi.fn(async () => {
                        txRollbacks++;
                        if (snapshot) {
                            store.length = 0;
                            store.push(...snapshot);
                            snapshot = null;
                        }
                    }),
                };
            });
        }

        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        Object.defineProperty(engine, 'Purposes', {
            value: [{ ID: PURPOSE, Name: 'Marketing', IsActive: true, Sequence: 10 }],
        });
        Object.defineProperty(engine, 'RunViewProviderToUse', { value: provider as unknown as IRunViewProvider });
        Object.defineProperty(engine, 'ProviderToUse', { value: provider as unknown as IMetadataProvider });

        return {
            engine,
            store,
            runViewCalls,
            txStats: () => ({ txBegins, txCommits, txRollbacks }),
        };
    }

    it('unconditionally cascades wide (null, OrgA) opt-out to older narrower (Marketing, OrgA) Opted In inside a transaction while leaving OrgB untouched', async () => {
        const t1 = new Date('2026-12-10T00:00:00Z');
        const t2 = new Date('2026-12-20T00:00:00Z');
        const { engine, store, txStats } = makeInMemoryConsentEngine({
            transactional: true,
            initial: [
                {
                    ID: 'c-mkt-orga',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: PURPOSE,
                    RequestingOrganizationID: ORG_A,
                    ConsentStatus: 'Opted In',
                    history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t1, RecordedByUserID: null }],
                },
                {
                    ID: 'c-mkt-orgb',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: PURPOSE,
                    RequestingOrganizationID: ORG_B,
                    ConsentStatus: 'Opted In',
                    history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t1, RecordedByUserID: null }],
                },
            ],
        });

        const res = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: null,
            RequestingOrganizationID: ORG_A,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: t2,
            RecordedByUserID: null,
        });

        expect(res.Success).toBe(true);
        expect(res.StatusChanged).toBe(true);
        expect(txStats()).toEqual({ txBegins: 1, txCommits: 1, txRollbacks: 0 });

        expect(store.find((r) => r.ID === 'c-mkt-orga')?.ConsentStatus).toBe('Opted Out');
        expect(store.find((r) => r.ID === 'c-mkt-orgb')?.ConsentStatus).toBe('Opted In');
        expect(
            ContactPreferenceEngine.ResolveConsentForScope(store, {
                PurposeID: PURPOSE,
                RequestingOrganizationID: ORG_A,
            })?.ConsentStatus,
        ).toBe('Opted Out');

        // A later narrower Opted In (T3 > T2) still wins on the specificity ladder
        const t3 = new Date('2026-12-25T00:00:00Z');
        const reOptIn = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: 'Marketing',
            RequestingOrganizationID: ORG_A,
            Status: 'Opted In',
            Source: 'Web Form',
            At: t3,
        });
        expect(reOptIn.Success).toBe(true);
        expect(
            ContactPreferenceEngine.ResolveConsentForScope(store, {
                PurposeID: PURPOSE,
                RequestingOrganizationID: ORG_A,
            })?.ConsentStatus,
        ).toBe('Opted In');
    });

    it('cascades wide (Marketing, null) and (null, null) opt-outs while preserving a strictly newer narrower Opted In', async () => {
        const t1 = new Date('2026-12-10T00:00:00Z');
        const t2 = new Date('2026-12-20T00:00:00Z');
        const t3 = new Date('2026-12-25T00:00:00Z');
        const { engine, store } = makeInMemoryConsentEngine({
            initial: [
                {
                    ID: 'c-older-orga',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: PURPOSE,
                    RequestingOrganizationID: ORG_A,
                    ConsentStatus: 'Opted In',
                    history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t1, RecordedByUserID: null }],
                },
                {
                    ID: 'c-newer-orgb',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: PURPOSE,
                    RequestingOrganizationID: ORG_B,
                    ConsentStatus: 'Opted In',
                    history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t3, RecordedByUserID: null }],
                },
            ],
        });

        // Wide (Marketing, null) at t2 closes older (Marketing, OrgA) at t1, does NOT overwrite newer (Marketing, OrgB) at t3
        const res = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: 'Marketing',
            RequestingOrganizationID: null,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: t2,
        });
        expect(res.Success).toBe(true);
        expect(store.find((r) => r.ID === 'c-older-orga')?.ConsentStatus).toBe('Opted Out');
        expect(store.find((r) => r.ID === 'c-newer-orgb')?.ConsentStatus).toBe('Opted In');

        // Wide (null, null) at t3+1s closes remaining narrower (Marketing, OrgB) too
        const t4 = new Date('2026-12-26T00:00:00Z');
        const resAll = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: null,
            RequestingOrganizationID: null,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: t4,
        });
        expect(resAll.Success).toBe(true);
        expect(store.find((r) => r.ID === 'c-newer-orgb')?.ConsentStatus).toBe('Opted Out');
    });

    it('rolls back the wide opt-out transaction if cascading a narrower Opted In row fails', async () => {
        const t1 = new Date('2026-12-10T00:00:00Z');
        const t2 = new Date('2026-12-20T00:00:00Z');
        const { engine, store, txStats } = makeInMemoryConsentEngine({
            transactional: true,
            failCascadeForID: 'c-mkt-orga',
            initial: [
                {
                    ID: 'c-mkt-orga',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: PURPOSE,
                    RequestingOrganizationID: ORG_A,
                    ConsentStatus: 'Opted In',
                    history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t1, RecordedByUserID: null }],
                },
            ],
        });

        const res = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: null,
            RequestingOrganizationID: ORG_A,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: t2,
        });
        expect(res.Success).toBe(false);
        expect(res.ErrorMessage).toContain('failed cascading wide opt-out');
        expect(txStats()).toEqual({ txBegins: 1, txCommits: 0, txRollbacks: 1 });
        expect(store).toHaveLength(1);
        expect(store[0].ConsentStatus).toBe('Opted In');
    });

    it('retries on unique-constraint race (2627/23505) with CacheLocal: false so an Opted Out losing an insert race to Opted In still persists Opted Out', async () => {
        const t1 = new Date('2026-12-20T00:00:00Z');
        const t2 = new Date('2026-12-20T00:00:01Z');
        const { engine, store, runViewCalls } = makeInMemoryConsentEngine({
            failFirstSaveWith: 'Violation of UNIQUE KEY constraint UQ_ContactMethodConsent_Method_Purpose_Organization (2627)',
            injectRaceRowOnFirstSave: {
                ID: 'c-raced-optin',
                ContactMethodID: METHOD,
                ConsentPurposeID: PURPOSE,
                RequestingOrganizationID: ORG_A,
                ConsentStatus: 'Opted In',
                history: [{ NewConsentStatus: 'Opted In', ConsentStatusAt: t1, RecordedByUserID: null }],
            },
        });

        const res = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: 'Marketing',
            RequestingOrganizationID: ORG_A,
            Status: 'Opted Out',
            Source: 'Unsubscribe Link',
            At: t2,
        });

        expect(res.Success).toBe(true);
        expect(res.StatusChanged).toBe(true);
        expect(store).toHaveLength(1);
        expect(store[0].ID).toBe('c-raced-optin');
        expect(store[0].ConsentStatus).toBe('Opted Out');
        expect(store[0].history).toHaveLength(2);
        expect(runViewCalls.some((c) => c.CacheLocal === false)).toBe(true);
    });

    it('Should-fix 3: older narrow Opted In arriving after a strictly newer wider Opted Out creates narrow row as Opted Out with two history entries (t1 + t2) and keeps history-only if already Opted Out', async () => {
        const t1 = new Date('2026-12-10T00:00:00Z');
        const t2 = new Date('2026-12-20T00:00:00Z');
        const { engine, store } = makeInMemoryConsentEngine({
            transactional: true,
            initial: [
                {
                    ID: 'c-wide-orga',
                    ContactMethodID: METHOD,
                    ConsentPurposeID: null,
                    RequestingOrganizationID: ORG_A,
                    ConsentStatus: 'Opted Out',
                    history: [{ NewConsentStatus: 'Opted Out', ConsentStatusAt: t2, RecordedByUserID: null }],
                },
            ],
        });

        // 1. Narrow row absent -> created as 'Opted Out' with two history entries (t1 Opted In + t2 Opted Out)
        const lateOptIn = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: 'Marketing',
            RequestingOrganizationID: ORG_A,
            Status: 'Opted In',
            Source: 'Web Form',
            At: t1,
        });
        expect(lateOptIn.Success).toBe(true);
        expect(lateOptIn.StatusChanged).toBe(false);
        const narrow = store.find((r) => r.ConsentPurposeID === PURPOSE && r.RequestingOrganizationID === ORG_A);
        expect(narrow?.ConsentStatus).toBe('Opted Out');
        expect(narrow?.history).toHaveLength(2);
        expect(narrow?.history[0]).toMatchObject({ NewConsentStatus: 'Opted In', ConsentStatusAt: t1 });
        expect(narrow?.history[1]).toMatchObject({ NewConsentStatus: 'Opted Out', ConsentStatusAt: t2 });

        // 2. Narrow row already 'Opted Out' at t2 -> second older Opted In at t0 appends history only
        const t0 = new Date('2026-12-05T00:00:00Z');
        const evenOlder = await engine.SetConsent({
            ContactMethodID: METHOD,
            Purpose: 'Marketing',
            RequestingOrganizationID: ORG_A,
            Status: 'Opted In',
            Source: 'Import',
            At: t0,
        });
        expect(evenOlder.Success).toBe(true);
        expect(evenOlder.StatusChanged).toBe(false);
        expect(narrow?.ConsentStatus).toBe('Opted Out');
        expect(narrow?.history).toHaveLength(3);
        expect(narrow?.history[2]).toMatchObject({ NewConsentStatus: 'Opted In', ConsentStatusAt: t0 });
    });

    it('Blocker 2: SetConsent acquires CreateIndependentInstance when target provider is shared Metadata.Provider and refuses if unavailable', async () => {
        const original = Metadata.Provider;
        try {
            const { engine, txStats } = makeInMemoryConsentEngine({ transactional: true });
            const isolatedProvider = (engine as unknown as { ProviderToUse: IMetadataProvider }).ProviderToUse;
            const releaseSpy = vi.fn(async () => undefined);
            (isolatedProvider as unknown as Record<string, unknown>).ReleaseIndependentInstance = releaseSpy;

            const sharedBegin = vi.fn(async () => {
                throw new Error('MUST NOT OPEN TX ON SHARED Metadata.Provider');
            });
            const createIndependentSpy = vi.fn(async () => isolatedProvider);
            const sharedProvider = {
                SupportsEntityTransactions: true,
                BeginEntityTransaction: sharedBegin,
                CreateIndependentInstance: createIndependentSpy,
            } as unknown as IMetadataProvider;

            expect(IsDatabaseProvider(sharedProvider)).toBe(true);
            Metadata.Provider = sharedProvider;

            const ok = await engine.SetConsent({
                ContactMethodID: METHOD,
                Purpose: 'Marketing',
                RequestingOrganizationID: ORG_A,
                Status: 'Opted Out',
                Source: 'Unsubscribe Link',
                Provider: sharedProvider,
            });
            expect(ok.Success).toBe(true);
            expect(sharedBegin).not.toHaveBeenCalled();
            expect(createIndependentSpy).toHaveBeenCalledTimes(1);
            expect(txStats()).toEqual({ txBegins: 1, txCommits: 1, txRollbacks: 0 });
            expect(releaseSpy).toHaveBeenCalledTimes(1);

            // Without CreateIndependentInstance, refuses instead of opening a tx on Metadata.Provider
            const brokenShared = {
                SupportsEntityTransactions: true,
                BeginEntityTransaction: sharedBegin,
            } as unknown as IMetadataProvider;
            Metadata.Provider = brokenShared;
            const refused = await engine.SetConsent({
                ContactMethodID: METHOD,
                Purpose: 'Marketing',
                RequestingOrganizationID: ORG_A,
                Status: 'Opted Out',
                Source: 'Unsubscribe Link',
                Provider: brokenShared,
            });
            expect(refused.Success).toBe(false);
            expect(refused.ErrorMessage).toContain('CreateIndependentInstance');
            expect(sharedBegin).not.toHaveBeenCalled();
        } finally {
            Metadata.Provider = original;
        }
    });
});

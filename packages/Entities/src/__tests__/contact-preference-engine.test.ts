import { describe, expect, it, vi } from 'vitest';
import type { IRunViewProvider, RunViewParams } from '@memberjunction/core';
import { ConsentRow, ContactPreferenceEngine } from '../contact-preference-engine.js';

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

    it('rung 2: this purpose from anyone beats the organization-wide general row', () => {
        expect(
            resolve(
                [consent('Opted In', PURPOSE, null), consent('Opted Out', null, ORG_B)],
                { PurposeID: PURPOSE, RequestingOrganizationID: ORG_B },
            )?.ConsentStatus,
        ).toBe('Opted In');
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
        const engine = Object.create(ContactPreferenceEngine.prototype) as ContactPreferenceEngine;
        Object.defineProperty(engine, 'EnsureLoaded', { value: async () => undefined });
        Object.defineProperty(engine, 'Purposes', { value: [{ ID: 'purpose-mkt', Name: 'Marketing', IsActive: true, Sequence: 10 }] });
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
        expect(queuedRows.map((r) => r.RecordedByUserID)).toEqual(['system-user-id', 'system-user-id']);
    });
});

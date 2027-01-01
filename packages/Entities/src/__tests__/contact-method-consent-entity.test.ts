import { afterEach, describe, expect, it, vi } from 'vitest';
import { BaseEntity } from '@memberjunction/core';
import { ConsentHistoryEntry, ContactMethodConsentEntity } from '../contact-method-consent-entity.js';

const at = (iso: string): Date => new Date(iso);

const entry = (status: ConsentHistoryEntry['NewConsentStatus'], iso: string): ConsentHistoryEntry => ({
    NewConsentStatus: status,
    ConsentStatusAt: at(iso),
});

describe('ContactMethodConsentEntity.ResolveCurrentStatus', () => {
    it('is Not Specified when nothing was ever recorded', () => {
        expect(ContactMethodConsentEntity.ResolveCurrentStatus([])).toBe('Not Specified');
    });

    it('is the entry with the latest ConsentStatusAt, whatever order the rows arrive in', () => {
        const history = [
            entry('Opted Out', '2026-10-12T00:00:00Z'),
            entry('Not Specified', '2019-06-18T00:00:00Z'),
            entry('Opted In', '2025-03-03T00:00:00Z'),
        ];
        expect(ContactMethodConsentEntity.ResolveCurrentStatus(history)).toBe('Opted Out');
        expect(ContactMethodConsentEntity.ResolveCurrentStatus([...history].reverse())).toBe('Opted Out');
    });

    it('resolves two changes at the same instant to the one recorded later', () => {
        const history = [entry('Opted In', '2026-01-01T00:00:00Z'), entry('Opted Out', '2026-01-01T00:00:00Z')];
        expect(ContactMethodConsentEntity.ResolveCurrentStatus(history)).toBe('Opted Out');
    });
});

describe('ContactMethodConsentEntity.IsLatestChange', () => {
    const history = [entry('Opted In', '2025-03-03T00:00:00Z'), entry('Opted Out', '2026-10-12T00:00:00Z')];

    it('is true for a change newer than everything recorded, and for an empty history', () => {
        expect(ContactMethodConsentEntity.IsLatestChange(history, at('2026-10-13T00:00:00Z'))).toBe(true);
        expect(ContactMethodConsentEntity.IsLatestChange([], at('2000-01-01T00:00:00Z'))).toBe(true);
    });

    it('is false for a late-arriving import with an older date, so it is kept but does not move the status', () => {
        expect(ContactMethodConsentEntity.IsLatestChange(history, at('2019-06-18T00:00:00Z'))).toBe(false);
    });

    it('is true at exactly the latest instant, matching ResolveCurrentStatus on ties', () => {
        expect(ContactMethodConsentEntity.IsLatestChange(history, at('2026-10-12T00:00:00Z'))).toBe(true);
    });
});

describe('ContactMethodConsentEntity.Statuses', () => {
    it('lists the three readable statuses, with Not Specified as the unspecified one', () => {
        expect([...ContactMethodConsentEntity.Statuses]).toEqual(['Not Specified', 'Opted In', 'Opted Out']);
        expect(ContactMethodConsentEntity.UnspecifiedStatus).toBe('Not Specified');
        expect(ContactMethodConsentEntity.StatusListComplete).toBe(true);
    });
});

describe('ContactMethodConsentEntity.Save browser vs server auto-history guard', () => {
    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('does NOT auto-queue a browser-dated history row on a client/GraphQL provider, and DOES auto-queue on a database provider', async () => {
        vi.spyOn(BaseEntity.prototype, 'Save').mockResolvedValue(true);

        const makeStub = (provider: Record<string, unknown>) => {
            const entity = Object.create(ContactMethodConsentEntity.prototype) as ContactMethodConsentEntity;
            const recordSpy = vi.fn(async () => ({ NewConsentStatus: 'Opted Out', ConsentStatusAt: new Date() }));
            Object.defineProperties(entity, {
                ProviderToUse: { value: provider, configurable: true },
                IsSaved: { value: true, configurable: true },
                ConsentStatus: { value: 'Opted Out', writable: true, configurable: true },
                History: { value: { Items: [] }, configurable: true },
                GetFieldByName: { value: () => ({ Dirty: true }), configurable: true },
                RecordConsentChange: { value: recordSpy, configurable: true },
                PendingConsentSource: { value: null, writable: true, configurable: true },
                PendingConsentDetails: { value: null, writable: true, configurable: true },
            });
            return { entity, recordSpy };
        };

        // 1. Client provider (GraphQLDataProvider shape: PlatformKey='sqlserver', no BeginEntityTransaction)
        const clientStub = makeStub({ PlatformKey: 'sqlserver' });
        expect(await clientStub.entity.Save()).toBe(true);
        expect(clientStub.recordSpy).not.toHaveBeenCalled();

        // 2. Database provider (exposes BeginEntityTransaction)
        const dbStub = makeStub({ PlatformKey: 'sqlserver', BeginEntityTransaction: vi.fn() });
        expect(await dbStub.entity.Save()).toBe(true);
        expect(dbStub.recordSpy).toHaveBeenCalledTimes(1);
    });
});

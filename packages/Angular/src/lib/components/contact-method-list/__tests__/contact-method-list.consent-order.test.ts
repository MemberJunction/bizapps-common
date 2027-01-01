import '@angular/compiler';
import { ChangeDetectorRef, Injector, runInInjectionContext } from '@angular/core';
import { describe, expect, it, vi } from 'vitest';
import type {
    mjBizAppsCommonContactMethodConsentEntity,
    mjBizAppsCommonContactMethodEntity,
} from '@mj-biz-apps/common-entities';
import { ContactMethodListComponent, GENERAL_CONSENT_KEY } from '../contact-method-list.component.js';

const EMAIL_TYPE_ID = '11111111-1111-4111-8111-111111111111';
const PURPOSE_MKT = '22222222-2222-4222-8222-222222222222';
const PURPOSE_NEWS = '33333333-3333-4333-8333-333333333333';

interface FakeConsentRow {
    ConsentPurposeID: string | null;
    RequestingOrganizationID: string | null;
    ConsentStatus: string;
    history: Array<{ NewConsentStatus: string; ConsentStatusAt: Date }>;
    RecordConsentChange: (source: unknown, at: Date, details: unknown) => Promise<{ NewConsentStatus: string; ConsentStatusAt: Date }>;
}

function makeConsentRow(purposeID: string | null, status: string): FakeConsentRow {
    const history: Array<{ NewConsentStatus: string; ConsentStatusAt: Date }> = [];
    return {
        ConsentPurposeID: purposeID,
        RequestingOrganizationID: null,
        ConsentStatus: status,
        history,
        RecordConsentChange: async (_source, at) => {
            const entry = { NewConsentStatus: status, ConsentStatusAt: at };
            history.push(entry);
            return entry;
        },
    };
}

describe('ContactMethodListComponent — staff consent submission ordering', () => {
    it('timestamps General before specific purposes with strictly increasing dates even when Marketing appears before General in Consents.Items', async () => {
        const cdr = { detectChanges: vi.fn(), markForCheck: vi.fn() } as unknown as ChangeDetectorRef;
        const injector = Injector.create({ providers: [{ provide: ChangeDetectorRef, useValue: cdr }] });
        const comp = runInInjectionContext(injector, () => new ContactMethodListComponent());
        comp.ContactTypes = [
            { ID: EMAIL_TYPE_ID, Name: 'Email', CommunicationBaseMessageTypeID: 'bmt-email' } as never,
        ];
        comp.ConsentPurposes = [
            { ID: PURPOSE_MKT, Name: 'Marketing' } as never,
            { ID: PURPOSE_NEWS, Name: 'Newsletter' } as never,
        ];

        // Put Marketing BEFORE General in Consents.Items (the order that previously could invert outcomes).
        const mktRow = makeConsentRow(PURPOSE_MKT, 'Not Specified');
        const generalRow = makeConsentRow(null, 'Not Specified');
        const untouchedNewsRow = makeConsentRow(PURPOSE_NEWS, 'Opted In');

        const cm = {
            IsSaved: true,
            Consents: {
                IsLoaded: true,
                Items: [mktRow, untouchedNewsRow, generalRow] as unknown as mjBizAppsCommonContactMethodConsentEntity[],
                Load: vi.fn(async () => true),
                Create: vi.fn(async () => makeConsentRow(null, 'Not Specified')),
            },
        } as unknown as mjBizAppsCommonContactMethodEntity;

        await (
            comp as unknown as {
                applyConsentsFromForm(
                    cm: mjBizAppsCommonContactMethodEntity,
                    form: { TypeID: string; Value: string; Label: string; IsPrimary: boolean; Consents: Record<string, string> },
                ): Promise<void>;
            }
        ).applyConsentsFromForm(cm, {
            TypeID: EMAIL_TYPE_ID,
            Value: 'staff-order@example.test',
            Label: '',
            IsPrimary: false,
            Consents: {
                [GENERAL_CONSENT_KEY]: 'Opted Out',
                [PURPOSE_MKT]: 'Opted In',
                [PURPOSE_NEWS]: 'Opted In', // unchanged -> must NOT be queued with a newer timestamp
            },
        });

        expect(generalRow.ConsentStatus).toBe('Opted Out');
        expect(mktRow.ConsentStatus).toBe('Opted In');
        expect(generalRow.history).toHaveLength(1);
        expect(mktRow.history).toHaveLength(1);
        expect(untouchedNewsRow.history).toHaveLength(0);
        // General is strictly earlier than Marketing so General's cascade never closes the simultaneous Marketing opt-in
        expect(generalRow.history[0].ConsentStatusAt.getTime()).toBeLessThan(
            mktRow.history[0].ConsentStatusAt.getTime(),
        );
    });
});

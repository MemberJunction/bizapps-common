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
    IsSaved: boolean;
    ConsentPurposeID: string | null;
    RequestingOrganizationID: string | null;
    ConsentStatus: string;
    RecordConsentChange: ReturnType<typeof vi.fn>;
}

function makeConsentRow(purposeID: string | null, status: string, isSaved = true): FakeConsentRow {
    return {
        IsSaved: isSaved,
        ConsentPurposeID: purposeID,
        RequestingOrganizationID: null,
        ConsentStatus: status,
        RecordConsentChange: vi.fn(async () => {
            throw new Error('Browser form must NOT stamp history rows with the browser clock');
        }),
    };
}

function makeFakeConsentsCollection(initial: FakeConsentRow[]) {
    let items: FakeConsentRow[] = [...initial];
    const removed: FakeConsentRow[] = [];
    return {
        IsLoaded: true,
        get Items() {
            return items;
        },
        get Removed() {
            return removed;
        },
        Load: vi.fn(async () => true),
        Create: vi.fn(async () => {
            const row = makeConsentRow(null, 'Not Specified', false);
            items.push(row);
            return row;
        }),
        Remove: vi.fn((item: FakeConsentRow) => {
            const idx = items.indexOf(item);
            if (idx >= 0) items.splice(idx, 1);
        }),
        Add: vi.fn((item: FakeConsentRow) => {
            items.push(item);
            return item;
        }),
        SetLoadedItems: vi.fn((next: FakeConsentRow[]) => {
            items = [...next];
        }),
    };
}

function makeComponent(): ContactMethodListComponent {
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
    return comp;
}

async function applyForm(
    comp: ContactMethodListComponent,
    cm: mjBizAppsCommonContactMethodEntity,
    consents: Record<string, string>,
): Promise<void> {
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
        Consents: consents,
    });
}

describe('ContactMethodListComponent — staff consent submission ordering & server-assigned timestamps', () => {
    it('places General before specific purposes in Consents collection order without stamping browser history dates', async () => {
        const comp = makeComponent();
        const mktRow = makeConsentRow(PURPOSE_MKT, 'Not Specified', true);
        const untouchedNewsRow = makeConsentRow(PURPOSE_NEWS, 'Opted In', true);
        const generalRow = makeConsentRow(null, 'Not Specified', true);
        const collection = makeFakeConsentsCollection([mktRow, untouchedNewsRow, generalRow]);

        const cm = {
            IsSaved: true,
            Consents: collection,
        } as unknown as mjBizAppsCommonContactMethodEntity;

        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Opted Out',
            [PURPOSE_MKT]: 'Opted In',
            [PURPOSE_NEWS]: 'Opted In',
        });

        expect(generalRow.ConsentStatus).toBe('Opted Out');
        expect(mktRow.ConsentStatus).toBe('Opted In');
        // Zero browser-side RecordConsentChange calls — server assigns timestamps
        expect(generalRow.RecordConsentChange).not.toHaveBeenCalled();
        expect(mktRow.RecordConsentChange).not.toHaveBeenCalled();
        expect(untouchedNewsRow.RecordConsentChange).not.toHaveBeenCalled();
        // General is now strictly before Marketing and Newsletter in Consents.Items
        expect(collection.Items[0]).toBe(generalRow);
        expect(collection.Items.map((r) => r.ConsentPurposeID)).toEqual([null, PURPOSE_MKT, PURPOSE_NEWS]);
    });

    it('edit twice before saving (Opted In then Opted Out) leaves final status Opted Out with zero queued browser history rows', async () => {
        const comp = makeComponent();
        const mktRow = makeConsentRow(PURPOSE_MKT, 'Opted In', true);
        const generalRow = makeConsentRow(null, 'Not Specified', true);
        const collection = makeFakeConsentsCollection([mktRow, generalRow]);
        const cm = {
            IsSaved: true,
            Consents: collection,
        } as unknown as mjBizAppsCommonContactMethodEntity;

        // First edit: General -> Opted In
        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Opted In',
            [PURPOSE_MKT]: 'Opted In',
        });
        // Second edit before save: General -> Opted Out
        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Opted Out',
            [PURPOSE_MKT]: 'Opted In',
        });

        expect(generalRow.ConsentStatus).toBe('Opted Out');
        expect(generalRow.RecordConsentChange).not.toHaveBeenCalled();
        expect(collection.Items[0]).toBe(generalRow);
    });

    it('reorders General before specific purposes on an unsaved ContactMethod even when Marketing was created first', async () => {
        const comp = makeComponent();
        const collection = makeFakeConsentsCollection([]);
        const cm = {
            IsSaved: false,
            Consents: collection,
        } as unknown as mjBizAppsCommonContactMethodEntity;

        // First edit: only Marketing specified -> creates Marketing at index 0
        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Not Specified',
            [PURPOSE_MKT]: 'Opted In',
        });
        expect(collection.Items.map((r) => r.ConsentPurposeID)).toEqual([PURPOSE_MKT]);

        // Second edit before save: General set to Opted Out -> created then moved ahead of Marketing
        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Opted Out',
            [PURPOSE_MKT]: 'Opted In',
        });
        expect(collection.Items.map((r) => r.ConsentPurposeID)).toEqual([null, PURPOSE_MKT]);
        expect(collection.SetLoadedItems).not.toHaveBeenCalled();
        for (const row of collection.Items) {
            expect(row.RecordConsentChange).not.toHaveBeenCalled();
        }
    });
});

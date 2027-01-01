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

function makeFakeConsentsCollection(
    initial: FakeConsentRow[],
    opts: { isLoaded?: boolean; removed?: FakeConsentRow[]; onLoad?: () => FakeConsentRow[] } = {},
) {
    let items: FakeConsentRow[] = [...initial];
    const removed: FakeConsentRow[] = [...(opts.removed ?? [])];
    let loaded = opts.isLoaded ?? true;
    return {
        get IsLoaded() {
            return loaded;
        },
        get Items() {
            return items;
        },
        get Removed() {
            return removed;
        },
        Load: vi.fn(async () => {
            if (opts.onLoad) {
                items = [...opts.onLoad()];
            }
            loaded = true;
            return true;
        }),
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
    initialConsents?: Record<string, string>,
): Promise<void> {
    await (
        comp as unknown as {
            applyConsentsFromForm(
                cm: mjBizAppsCommonContactMethodEntity,
                form: { TypeID: string; Value: string; Label: string; IsPrimary: boolean; Consents: Record<string, string> },
                initial?: Record<string, string>,
            ): Promise<void>;
        }
    ).applyConsentsFromForm(
        cm,
        {
            TypeID: EMAIL_TYPE_ID,
            Value: 'staff-order@example.test',
            Label: '',
            IsPrimary: false,
            Consents: consents,
        },
        initialConsents,
    );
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

    it('Removed.length === 0 guard: never calls SetLoadedItems when pending removals exist on a saved ContactMethod', async () => {
        const comp = makeComponent();
        const mktRow = makeConsentRow(PURPOSE_MKT, 'Not Specified', true);
        const generalRow = makeConsentRow(null, 'Not Specified', true);
        const pendingRemoved = makeConsentRow(PURPOSE_NEWS, 'Opted In', true);
        const collection = makeFakeConsentsCollection([mktRow, generalRow], { removed: [pendingRemoved] });
        const cm = {
            IsSaved: true,
            Consents: collection,
        } as unknown as mjBizAppsCommonContactMethodEntity;

        await applyForm(comp, cm, {
            [GENERAL_CONSENT_KEY]: 'Opted Out',
            [PURPOSE_MKT]: 'Opted In',
            [PURPOSE_NEWS]: 'Not Specified',
        });

        expect(collection.SetLoadedItems).not.toHaveBeenCalled();
        expect(collection.Removed).toEqual([pendingRemoved]);
    });

    it('concurrent unsubscribe while edit form is open: saving an unrelated edit (or changing only General) never opts Marketing back in, for both loaded and not-yet-loaded collections', async () => {
        const CM_ID = 'aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa';

        // 1. Loaded collection: staff opens form while Marketing = Opted In, person unsubscribes -> Marketing becomes Opted Out,
        //    staff edits only the label (zero consent changes) -> Marketing MUST stay Opted Out.
        {
            const comp = makeComponent();
            const mktRow = makeConsentRow(PURPOSE_MKT, 'Opted In', true);
            const collection = makeFakeConsentsCollection([mktRow], { isLoaded: true });
            const cm = {
                ID: CM_ID,
                IsSaved: true,
                ContactTypeID: EMAIL_TYPE_ID,
                Value: 'concurrent@example.test',
                Label: 'Old label',
                IsPrimary: false,
                Consents: collection,
                Save: vi.fn(async () => true),
            } as unknown as mjBizAppsCommonContactMethodEntity;
            comp.ContactMethods = [cm];
            comp.onEdit(cm);

            // Concurrent unsubscribe happens while edit form is open
            mktRow.ConsentStatus = 'Opted Out';
            // Staff changes only Label and saves (using captured initialEditConsents)
            comp.EditForm.Label = 'Updated label';
            const initialSnapshot = (comp as unknown as { initialEditConsents: Record<string, string> }).initialEditConsents;
            await applyForm(comp, cm, comp.EditForm.Consents, initialSnapshot);

            expect(mktRow.ConsentStatus).toBe('Opted Out');
            expect(collection.Load).not.toHaveBeenCalled();
        }

        // 2. Not-yet-loaded collection: form opened from cached consentsByMethod while Marketing = Opted In;
        //    before Save, person unsubscribes in DB so Consents.Load() returns Marketing = Opted Out;
        //    staff changes Newsletter ONLY (forcing Consents.Load()) -> Marketing MUST remain Opted Out!
        {
            const comp = makeComponent();
            const staleCachedMkt = makeConsentRow(PURPOSE_MKT, 'Opted In', true);
            (comp as unknown as { consentsByMethod: Map<string, unknown[]> }).consentsByMethod.set(CM_ID, [staleCachedMkt]);

            const freshDbMkt = makeConsentRow(PURPOSE_MKT, 'Opted Out', true);
            const freshDbNews = makeConsentRow(PURPOSE_NEWS, 'Not Specified', true);
            const collection = makeFakeConsentsCollection([], {
                isLoaded: false,
                onLoad: () => [freshDbMkt, freshDbNews],
            });
            const cm = {
                ID: CM_ID,
                IsSaved: true,
                ContactTypeID: EMAIL_TYPE_ID,
                Value: 'concurrent-unloaded@example.test',
                Label: 'Work',
                IsPrimary: false,
                Consents: collection,
                Save: vi.fn(async () => true),
            } as unknown as mjBizAppsCommonContactMethodEntity;
            comp.ContactMethods = [cm];
            comp.onEdit(cm);

            // Staff edits ONLY Newsletter (leaving Marketing at its form-open 'Opted In' value)
            comp.EditForm.Consents[PURPOSE_NEWS] = 'Opted In';
            const initialSnapshot = (comp as unknown as { initialEditConsents: Record<string, string> }).initialEditConsents;
            await applyForm(comp, cm, comp.EditForm.Consents, initialSnapshot);

            expect(collection.Load).toHaveBeenCalledTimes(1);
            expect(freshDbNews.ConsentStatus).toBe('Opted In');
            expect(freshDbMkt.ConsentStatus).toBe('Opted Out');
        }

        // 3. First onSaveEdit() throws before saving -> initialEditConsents MUST stay intact so a
        //    concurrent unsubscribe before the second Save is NOT overwritten back to Opted In.
        {
            const comp = makeComponent();
            const mktRow = makeConsentRow(PURPOSE_MKT, 'Opted In', true);
            const collection = makeFakeConsentsCollection([mktRow], { isLoaded: true });
            let saveAttempts = 0;
            const cm = {
                ID: CM_ID,
                IsSaved: true,
                ContactTypeID: EMAIL_TYPE_ID,
                Value: 'retry-after-throw@example.test',
                Label: 'Old label',
                IsPrimary: false,
                Consents: collection,
                Save: vi.fn(async () => {
                    saveAttempts++;
                    if (saveAttempts === 1) {
                        throw new Error('transient network failure');
                    }
                    return true;
                }),
            } as unknown as mjBizAppsCommonContactMethodEntity;
            comp.ContactMethods = [cm];
            vi.spyOn(comp as unknown as { loadData: () => Promise<void> }, 'loadData').mockResolvedValue(undefined);

            comp.onEdit(cm);
            comp.EditForm.Label = 'Updated label';

            // Attempt 1: cm.Save() throws (caught by onSaveEdit)
            await comp.onSaveEdit();
            expect(saveAttempts).toBe(1);

            // Concurrent unsubscribe arrives before staff clicks Save again
            mktRow.ConsentStatus = 'Opted Out';

            // Attempt 2: Save succeeds and writes NO consent (Marketing stays Opted Out!)
            await comp.onSaveEdit();
            expect(saveAttempts).toBe(2);
            expect(mktRow.ConsentStatus).toBe('Opted Out');
        }
    });
});

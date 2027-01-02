import { ComponentFixture, TestBed } from '@angular/core/testing';
import { beforeEach, describe, expect, it, vi } from 'vitest';
import type {
    mjBizAppsCommonAddressEntity,
    mjBizAppsCommonAddressLinkEntity,
    mjBizAppsCommonAddressTypeEntity,
} from '@mj-biz-apps/common-entities';

vi.mock('@memberjunction/actions-base', () => ({
    ActionParam: class {},
    ActionEngineBase: {
        Instance: {
            Actions: [],
            Config: vi.fn().mockResolvedValue(undefined),
            GetActionByName: vi.fn().mockReturnValue(undefined),
        },
    },
}));

vi.mock('@memberjunction/graphql-dataprovider', () => ({
    GraphQLDataProvider: { Instance: {} },
    GraphQLActionClient: class {},
}));

vi.mock('@mj-biz-apps/common-entities', () => ({
    CommonEngine: {
        Instance: {
            Config: vi.fn().mockResolvedValue(undefined),
            ActiveAddressTypes: [],
            AddressTypes: [],
        },
    },
}));

import { AddressEditorComponent } from '../address-editor.component';

interface AddressFixtureInput {
    linkId: string;
    addressTypeId?: string;
    addressType?: string;
    isPrimary?: boolean;
    line1?: string | null;
    line2?: string | null;
    city?: string | null;
    stateProvince?: string | null;
    postalCode?: string | null;
    country?: string;
}

const HOME_TYPE_ID = '11111111-1111-1111-1111-111111111111';
const WORK_TYPE_ID = '22222222-2222-2222-2222-222222222222';

function makeAddressTypes(): mjBizAppsCommonAddressTypeEntity[] {
    const home: Partial<mjBizAppsCommonAddressTypeEntity> = {
        ID: HOME_TYPE_ID,
        Name: 'Home',
        IconClass: 'fa-solid fa-house',
    };
    const work: Partial<mjBizAppsCommonAddressTypeEntity> = {
        ID: WORK_TYPE_ID,
        Name: 'Work',
        IconClass: 'fa-solid fa-building',
    };
    return [
        home as mjBizAppsCommonAddressTypeEntity,
        work as mjBizAppsCommonAddressTypeEntity,
    ];
}

function makeAddressItem(input: AddressFixtureInput): AddressEditorComponent['AddressItems'][number] {
    const link: Partial<mjBizAppsCommonAddressLinkEntity> = {
        ID: input.linkId,
        AddressID: `addr-${input.linkId}`,
        AddressTypeID: input.addressTypeId ?? HOME_TYPE_ID,
        AddressType: input.addressType ?? 'Home',
        IsPrimary: input.isPrimary ?? false,
    };
    const address: Partial<mjBizAppsCommonAddressEntity> = {
        ID: `addr-${input.linkId}`,
        Line1: input.line1 ?? '',
        Line2: input.line2 ?? null,
        City: input.city ?? '',
        StateProvince: input.stateProvince ?? null,
        PostalCode: input.postalCode ?? null,
        Country: input.country ?? 'US',
    };
    return {
        Link: link as mjBizAppsCommonAddressLinkEntity,
        Address: address as mjBizAppsCommonAddressEntity,
    };
}

function createEditor(configure?: (component: AddressEditorComponent) => void): {
    fixture: ComponentFixture<AddressEditorComponent>;
    component: AddressEditorComponent;
    el: HTMLElement;
} {
    TestBed.configureTestingModule({
        imports: [AddressEditorComponent],
    });
    const fixture = TestBed.createComponent(AddressEditorComponent);
    const component = fixture.componentInstance;
    component.AddressTypes = makeAddressTypes();
    if (configure) {
        configure(component);
    }
    fixture.detectChanges();
    return {
        fixture,
        component,
        el: fixture.nativeElement as HTMLElement,
    };
}

describe('AddressEditorComponent template rendering (#302)', () => {
    beforeEach(() => {
        vi.clearAllMocks();
    });

    describe('address headline and locality line branching', () => {
        it('renders street lines in .addr-table-main and locality in .addr-table-sub when street lines are present', () => {
            const { el } = createEditor((component) => {
                component.AddressItems = [
                    makeAddressItem({
                        linkId: 'aaaa1111-1111-1111-1111-111111111111',
                        line1: '123 Main St',
                        line2: 'Suite 200',
                        city: 'Austin',
                        stateProvince: 'TX',
                        postalCode: '78701',
                        country: 'US',
                    }),
                ];
            });

            const rows = el.querySelectorAll('.addr-table-row');
            expect(rows).toHaveLength(1);
            expect(rows[0].querySelector('.addr-table-main')?.textContent?.trim()).toBe('123 Main St, Suite 200');
            expect(rows[0].querySelector('.addr-table-sub')?.textContent?.trim()).toBe('Austin, TX, 78701, US');
        });

        it('promotes the locality line to .addr-table-main and omits .addr-table-sub for a street-less address', () => {
            const { el } = createEditor((component) => {
                component.AddressItems = [
                    makeAddressItem({
                        linkId: 'bbbb2222-2222-2222-2222-222222222222',
                        line1: '',
                        line2: null,
                        city: 'Geneva',
                        stateProvince: 'GE',
                        postalCode: '1204',
                        country: 'CH',
                    }),
                ];
            });

            const row = el.querySelector('.addr-table-row');
            expect(row).not.toBeNull();
            expect(row?.querySelector('.addr-table-main')?.textContent?.trim()).toBe('Geneva, GE, 1204, CH');
            expect(row?.querySelector('.addr-table-sub')).toBeNull();
        });

        it('promotes a country-only locality to .addr-table-main with no .addr-table-sub when street, city, state, and postal are absent', () => {
            const { el } = createEditor((component) => {
                component.AddressItems = [
                    makeAddressItem({
                        linkId: 'cccc3333-3333-3333-3333-333333333333',
                        line1: null,
                        line2: null,
                        city: '',
                        stateProvince: null,
                        postalCode: null,
                        country: 'FR',
                    }),
                ];
            });

            const row = el.querySelector('.addr-table-row');
            expect(row?.querySelector('.addr-table-main')?.textContent?.trim()).toBe('FR');
            expect(row?.querySelector('.addr-table-sub')).toBeNull();
        });

        it('keeps Line2 as the street headline when Line1 is empty and Line2 is set', () => {
            const { el } = createEditor((component) => {
                component.AddressItems = [
                    makeAddressItem({
                        linkId: 'dddd4444-4444-4444-4444-444444444444',
                        line1: '',
                        line2: 'Suite 400',
                        city: 'Denver',
                        stateProvince: 'CO',
                        postalCode: '80202',
                        country: 'US',
                    }),
                ];
            });

            const row = el.querySelector('.addr-table-row');
            expect(row?.querySelector('.addr-table-main')?.textContent?.trim()).toBe('Suite 400');
            expect(row?.querySelector('.addr-table-sub')?.textContent?.trim()).toBe('Denver, CO, 80202, US');
        });

        it('renders mixed full and location-only addresses with badges, icons, and count header', () => {
            const { el } = createEditor((component) => {
                component.AddressItems = [
                    makeAddressItem({
                        linkId: 'eeee5555-5555-5555-5555-555555555555',
                        addressTypeId: WORK_TYPE_ID,
                        addressType: 'Work',
                        isPrimary: true,
                        line1: '500 Market St',
                        city: 'San Francisco',
                        stateProvince: 'CA',
                        postalCode: '94105',
                        country: 'US',
                    }),
                    makeAddressItem({
                        linkId: 'ffff6666-6666-6666-6666-666666666666',
                        addressTypeId: HOME_TYPE_ID,
                        addressType: 'Home',
                        isPrimary: false,
                        line1: '',
                        line2: null,
                        city: 'Lyon',
                        country: 'FR',
                    }),
                ];
            });

            expect(el.querySelector('.section-header .count')?.textContent?.trim()).toBe('(2)');

            const rows = el.querySelectorAll('.addr-table-row');
            expect(rows).toHaveLength(2);

            expect(rows[0].classList.contains('primary')).toBe(true);
            expect(rows[0].querySelector('.addr-table-main')?.textContent?.trim()).toBe('500 Market St');
            expect(rows[0].querySelector('.addr-table-sub')?.textContent?.trim()).toBe('San Francisco, CA, 94105, US');
            expect(rows[0].querySelector('.badge-type')?.textContent?.trim()).toBe('Work');
            expect(rows[0].querySelector('.badge-primary')?.textContent?.trim()).toContain('Primary');
            expect(rows[0].querySelector('.addr-table-icon i')?.classList.contains('fa-solid')).toBe(true);
            expect(rows[0].querySelector('.addr-table-icon i')?.classList.contains('fa-building')).toBe(true);

            expect(rows[1].classList.contains('primary')).toBe(false);
            expect(rows[1].querySelector('.addr-table-main')?.textContent?.trim()).toBe('Lyon, FR');
            expect(rows[1].querySelector('.addr-table-sub')).toBeNull();
            expect(rows[1].querySelector('.badge-type')?.textContent?.trim()).toBe('Home');
            expect(rows[1].querySelector('.badge-primary')).toBeNull();
            expect(rows[1].querySelector('.addr-table-icon i')?.classList.contains('fa-solid')).toBe(true);
            expect(rows[1].querySelector('.addr-table-icon i')?.classList.contains('fa-house')).toBe(true);
        });
    });

    describe('EditMode and status state branches', () => {
        it('hides row action buttons and Add Address footer in read-only mode, and shows them in EditMode', () => {
            const { fixture, component, el } = createEditor((c) => {
                c.EditMode = false;
                c.AddressItems = [
                    makeAddressItem({
                        linkId: '12340000-0000-0000-0000-000000000001',
                        line1: '10 Downing St',
                        city: 'London',
                        country: 'GB',
                    }),
                ];
            });

            expect(el.querySelector('.addr-table-actions')).toBeNull();
            expect(el.querySelector('.addr-table-footer')).toBeNull();

            fixture.componentRef.setInput('EditMode', true);
            fixture.detectChanges();

            expect(el.querySelector('.addr-table-actions')).not.toBeNull();
            const addButton = el.querySelector<HTMLButtonElement>('.addr-table-footer button');
            expect(addButton?.textContent?.trim()).toContain('Add Address');

            addButton?.click();
            fixture.detectChanges();

            expect(component.EditingIndex).toBe(-1);
            expect(el.querySelector('.addr-table-edit-panel')).not.toBeNull();
            expect(el.querySelector('.addr-table-footer')).toBeNull();
        });

        it('renders empty, loading, LoadError, and ActionError template branches', () => {
            const { fixture, component, el } = createEditor();

            expect(el.querySelector('.empty-state')?.textContent?.trim()).toContain('No addresses linked yet');

            component.Loading = true;
            fixture.changeDetectorRef.markForCheck();
            fixture.detectChanges();
            expect(el.querySelector('.loading-row')?.textContent?.trim()).toContain('Loading addresses...');
            expect(el.querySelector('.empty-state')).toBeNull();

            component.Loading = false;
            component.LoadError = 'Entity not found';
            fixture.changeDetectorRef.markForCheck();
            fixture.detectChanges();
            expect(el.querySelector('.load-error-row')?.textContent?.trim()).toContain('Entity not found');
            expect(el.querySelector('.empty-state')).toBeNull();

            component.LoadError = null;
            component.ActionError = 'Delete refused by foreign key';
            fixture.changeDetectorRef.markForCheck();
            fixture.detectChanges();
            expect(el.querySelector('.action-error-row')?.textContent?.trim()).toContain('Delete refused by foreign key');
            expect(el.querySelector('.empty-state')).not.toBeNull();
        });
    });
});

/**
 * DOM template-rendering tests for AddressEditorComponent (#302).
 *
 * Runs under jsdom (matched by `*.dom.test.ts` in vitest.config.ts) with Angular's TestBed
 * rendering the real `address-editor.component.html` template.
 */
import '@angular/compiler';
import { NO_ERRORS_SCHEMA, ɵresolveComponentResources as resolveComponentResources } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { FormsModule } from '@angular/forms';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeAll, describe, expect, it, vi } from 'vitest';

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    return {
        ...actual,
        Metadata: class {
            public Entities: unknown[] = [];
        },
        RunView: class {
            public async RunView() {
                return { Success: true, Results: [] };
            }
        },
    };
});

vi.mock('@mj-biz-apps/common-entities', () => ({
    CommonEngine: {
        Instance: {
            Config: async () => undefined,
            ActiveAddressTypes: [],
        },
    },
    mjBizAppsCommonAddressEntity: class {},
    mjBizAppsCommonAddressLinkEntity: class {},
    mjBizAppsCommonAddressTypeEntity: class {},
}));

import { AddressEditorComponent } from '../address-editor.component';
import type { mjBizAppsCommonAddressEntity, mjBizAppsCommonAddressLinkEntity } from '@mj-biz-apps/common-entities';

const HERE = dirname(fileURLToPath(import.meta.url));
const TEMPLATE_HTML = readFileSync(resolve(HERE, '..', 'address-editor.component.html'), 'utf8');

function initTestEnv(): void {
    try {
        TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    } catch {
        // Already initialized in this worker.
    }
}

describe('AddressEditorComponent template rendering (#302)', () => {
    beforeAll(async () => {
        initTestEnv();
        await resolveComponentResources((url) =>
            Promise.resolve(url.endsWith('.html') ? TEMPLATE_HTML : ''),
        );
    });

    afterEach(() => {
        TestBed.resetTestingModule();
    });

    async function createFixture() {
        TestBed.overrideComponent(AddressEditorComponent, {
            set: {
                template: TEMPLATE_HTML,
                templateUrl: undefined,
                styleUrls: [],
                styles: [],
                imports: [FormsModule],
                schemas: [NO_ERRORS_SCHEMA],
            },
        });
        TestBed.configureTestingModule({
            imports: [AddressEditorComponent, FormsModule],
            schemas: [NO_ERRORS_SCHEMA],
        });
        await TestBed.compileComponents();
        return TestBed.createComponent(AddressEditorComponent);
    }

    it('renders street line as headline and locality as subline when Line1 is present', async () => {
        const fixture = await createFixture();
        const comp = fixture.componentInstance;
        comp.Loading = false;
        comp.AddressItems = [
            {
                Link: { ID: 'link-1', AddressTypeID: 'type-1', AddressType: 'Work', IsPrimary: true } as mjBizAppsCommonAddressLinkEntity,
                Address: {
                    ID: 'addr-1',
                    Line1: '100 Congress Ave',
                    Line2: 'Suite 500',
                    Line3: null,
                    City: 'Austin',
                    StateProvince: 'TX',
                    PostalCode: '78701',
                    Country: 'US',
                } as mjBizAppsCommonAddressEntity,
            },
        ];

        fixture.detectChanges();

        const el: HTMLElement = fixture.nativeElement;
        const main = el.querySelector('.addr-table-main')?.textContent?.trim();
        const sub = el.querySelector('.addr-table-sub')?.textContent?.trim();
        expect(main).toBe('100 Congress Ave, Suite 500');
        expect(sub).toBe('Austin, TX, 78701, US');
    });

    it('promotes locality line to headline with no subline for location-only addresses', async () => {
        const fixture = await createFixture();
        const comp = fixture.componentInstance;
        comp.Loading = false;
        comp.AddressItems = [
            {
                Link: { ID: 'link-2', AddressTypeID: 'type-1', AddressType: 'Home', IsPrimary: false } as mjBizAppsCommonAddressLinkEntity,
                Address: {
                    ID: 'addr-2',
                    Line1: null,
                    Line2: null,
                    Line3: null,
                    City: 'Austin',
                    StateProvince: 'TX',
                    PostalCode: '78701',
                    Country: 'US',
                } as mjBizAppsCommonAddressEntity,
            },
        ];

        fixture.detectChanges();

        const el: HTMLElement = fixture.nativeElement;
        const main = el.querySelector('.addr-table-main')?.textContent?.trim();
        const sub = el.querySelector('.addr-table-sub');
        expect(main).toBe('Austin, TX, 78701, US');
        expect(sub).toBeNull();
    });
});

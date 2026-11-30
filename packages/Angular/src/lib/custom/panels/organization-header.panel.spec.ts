// @vitest-environment jsdom
import '@angular/compiler';
import { NO_ERRORS_SCHEMA, provideZonelessChangeDetection, ɵresolveComponentResources } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import * as mjCore from '@memberjunction/core';
import { UserInfoEngine } from '@memberjunction/core-entities';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel } from '@memberjunction/ng-base-forms';
import { MJSurfaceComponent } from '@memberjunction/ui-primitives-core/angular';
import type { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';
import { OrganizationIdentityComponent } from '../../components/identity-header/organization-identity.component';
import { OrganizationHeaderPanel } from './organization-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

function createOrganizationRecord(
    overrides: Partial<mjBizAppsCommonOrganizationEntity> = {},
): mjBizAppsCommonOrganizationEntity {
    return {
        ID: '22222222-2222-4222-8222-222222222222',
        Name: 'International Cheese Federation',
        LegalName: 'Fédération Internationale du Fromage SARL',
        Status: 'Active',
        ParentID: '33333333-3333-4333-8333-333333333333',
        Parent: 'Global Dairy Alliance',
        Website: 'https://cheesefed.example.org',
        PrimaryEmail: 'secretariat@cheesefed.example.org',
        Email: null,
        PrimaryAddressCity: 'Geneva',
        PrimaryAddressState: 'GE',
        PrimaryAddressCountry: 'CH',
        LogoURL: null,
        IsSaved: true,
        ...overrides,
    } as mjBizAppsCommonOrganizationEntity;
}

describe('OrganizationHeaderPanel (DOM + Registration parity)', () => {
    beforeAll(async () => {
        ensureAngularTestEnv();
        await ɵresolveComponentResources((url) => {
            const clean = url.replace(/^\.\//, '');
            return Promise.resolve(new Response(readFileSync(resolve(IDENTITY_DIR, clean), 'utf8')));
        });
    });

    beforeEach(() => {
        vi.spyOn(UserInfoEngine.Instance, 'GetSetting').mockReturnValue(undefined);
        vi.spyOn(UserInfoEngine.Instance, 'SetSettingDebounced').mockImplementation(() => undefined);

        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            declarations: [OrganizationHeaderPanel],
            imports: [MJSurfaceComponent, OrganizationIdentityComponent],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, and replacesSectionKey registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === OrganizationHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Organizations:header');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Organizations',
            slot: 'before-fields',
            sortKey: 100,
            contributionKey: 'header',
            replacesSectionKey: 'organizationIdentity',
        });
    });

    it('renders root mj-surface, mj-card, mj-badge, and mj-row summary items with exact bound name, status, and labels', () => {
        const fixture = TestBed.createComponent(OrganizationHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = createOrganizationRecord();
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        const rootSurface = rootEl.firstElementChild;
        expect(rootSurface?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootSurface?.classList.contains('mj-surface-bare')).toBe(true);
        expect(rootSurface?.classList.contains('mj-surface-frameless')).toBe(true);

        expect(rootEl.querySelector('mj-card.biz-hero')).not.toBeNull();
        expect(rootEl.querySelector('.biz-hero__name')?.textContent?.trim()).toBe('International Cheese Federation');
        expect(rootEl.querySelector('.biz-hero__aka')?.textContent?.trim()).toContain(
            'Fédération Internationale du Fromage SARL',
        );

        const badgeTexts = Array.from(rootEl.querySelectorAll('mj-badge')).map((b) =>
            b.textContent?.replace(/\s+/g, ' ').trim(),
        );
        expect(badgeTexts).toEqual(['Organizations', 'Active']);

        const summaryRows = Array.from(rootEl.querySelectorAll('.biz-hero__summary > mj-row'));
        const labels = summaryRows.map((r) => r.querySelector('.biz-hero__stat-label')?.textContent?.trim());
        const values = summaryRows.map((r) => r.querySelector('.biz-hero__stat-val')?.textContent?.trim());
        expect(labels).toEqual(['Parent Org', 'Website', 'Email', 'Location']);
        expect(values).toEqual([
            'Global Dairy Alliance',
            'https://cheesefed.example.org',
            'secretariat@cheesefed.example.org',
            'Geneva, GE, CH',
        ]);
    });

    it('renders logo <img> with explicit non-empty alt attribute when LogoURL is set', () => {
        const fixture = TestBed.createComponent(OrganizationHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = createOrganizationRecord({ LogoURL: 'https://cheesefed.example.org/logo.png' });
        fixture.detectChanges();

        const img = (fixture.nativeElement as HTMLElement).querySelector('.biz-hero__avatar img');
        expect(img).not.toBeNull();
        expect(img?.getAttribute('alt')).toBe('International Cheese Federation');
    });

    it('renders fail-closed empty state when Record is missing and calls LogError on corrupt preference JSON', () => {
        const fixture = TestBed.createComponent(OrganizationHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = undefined!;
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootEl.querySelector('mj-card.biz-hero')).toBeNull();

        vi.spyOn(UserInfoEngine.Instance, 'GetSetting').mockReturnValue('{bad-json');
        const logSpy = vi.spyOn(mjCore, 'LogError').mockImplementation(() => undefined);
        const identity = new OrganizationIdentityComponent();
        identity.ngOnInit();
        expect(identity.Collapsed).toBe(false);
        expect(logSpy).toHaveBeenCalledWith(
            'OrganizationIdentity.ngOnInit failed to parse collapsed preference',
            undefined,
            expect.any(Error),
        );
        logSpy.mockRestore();
    });
});

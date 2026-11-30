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
import type { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
import { PersonIdentityComponent } from '../../components/identity-header/person-identity.component';
import { PersonHeaderPanel } from './person-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

function createPersonRecord(overrides: Partial<mjBizAppsCommonPersonEntity> = {}): mjBizAppsCommonPersonEntity {
    return {
        ID: '44444444-4444-4444-8444-444444444444',
        FirstName: 'Claire',
        LastName: 'Moreau',
        DisplayName: 'Claire Moreau',
        PreferredName: 'Claire',
        Status: 'Active',
        SeniorityLevel: 'Executive',
        PrimaryJobFunction: 'Operations',
        CurrentJobTitle: 'VP of Member Standards',
        Title: 'Director',
        CurrentOrganizationID: '22222222-2222-4222-8222-222222222222',
        CurrentOrganizationName: 'International Cheese Federation',
        PrimaryEmail: 'claire.moreau@cheesefed.example.org',
        Email: null,
        PrimaryAddressCity: 'Lyon',
        PrimaryAddressState: 'ARA',
        PrimaryAddressCountry: 'FR',
        PhotoURL: null,
        IsSaved: true,
        ...overrides,
    } as mjBizAppsCommonPersonEntity;
}

describe('PersonHeaderPanel (DOM + Registration parity)', () => {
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
            declarations: [PersonHeaderPanel],
            imports: [MJSurfaceComponent, PersonIdentityComponent],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, and replacesSectionKey registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === PersonHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:People:header');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: People',
            slot: 'before-fields',
            sortKey: 100,
            contributionKey: 'header',
            replacesSectionKey: 'personalIdentity',
        });
    });

    it('renders primitives with exact label order and bound values for person identity and summary rows', () => {
        const fixture = TestBed.createComponent(PersonHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = createPersonRecord();
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        const rootSurface = rootEl.firstElementChild;
        expect(rootSurface?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootSurface?.classList.contains('mj-surface-bare')).toBe(true);
        expect(rootSurface?.classList.contains('mj-surface-frameless')).toBe(true);
        expect(rootEl.querySelector('mj-card.biz-hero')).not.toBeNull();

        expect(rootEl.querySelector('.biz-hero__name')?.textContent?.trim()).toBe('Claire Moreau');

        const badgeTexts = Array.from(rootEl.querySelectorAll('mj-badge')).map((b) =>
            b.textContent?.replace(/\s+/g, ' ').trim(),
        );
        expect(badgeTexts).toEqual(['People', 'Active', 'Executive', 'Operations']);

        const summaryRows = Array.from(rootEl.querySelectorAll('.biz-hero__summary > mj-row'));
        const labels = summaryRows.map((r) => r.querySelector('.biz-hero__stat-label')?.textContent?.trim());
        const values = summaryRows.map((r) => r.querySelector('.biz-hero__stat-val')?.textContent?.trim());
        expect(labels).toEqual(['Title', 'Organization', 'Email', 'Location']);
        expect(values).toEqual([
            'VP of Member Standards',
            'International Cheese Federation',
            'claire.moreau@cheesefed.example.org',
            'Lyon, ARA, FR',
        ]);
    });

    it('renders photo <img> with explicit non-empty alt attribute when PhotoURL is set', () => {
        const fixture = TestBed.createComponent(PersonHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = createPersonRecord({ PhotoURL: 'https://cheesefed.example.org/claire.png' });
        fixture.detectChanges();

        const img = (fixture.nativeElement as HTMLElement).querySelector('.biz-hero__avatar img');
        expect(img).not.toBeNull();
        expect(img?.getAttribute('alt')).toBe('Claire Moreau');
    });

    it('renders a fail-closed empty state when Record is missing and calls LogError on invalid preference JSON', () => {
        const fixture = TestBed.createComponent(PersonHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = undefined!;
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootEl.querySelector('mj-card.biz-hero')).toBeNull();

        vi.spyOn(UserInfoEngine.Instance, 'GetSetting').mockReturnValue('{bad-json');
        const logSpy = vi.spyOn(mjCore, 'LogError').mockImplementation(() => undefined);
        const identity = new PersonIdentityComponent();
        identity.ngOnInit();
        expect(identity.Collapsed).toBe(false);
        expect(logSpy).toHaveBeenCalledWith(
            'PersonIdentity.ngOnInit failed to parse collapsed preference',
            undefined,
            expect.any(Error),
        );
        logSpy.mockRestore();
    });
});

// @vitest-environment jsdom
import '@angular/compiler';
import { NO_ERRORS_SCHEMA, provideZonelessChangeDetection } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel } from '@memberjunction/ng-base-forms';
import type { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    loadOrganizationStaff: vi.fn(),
    logError: vi.fn(),
    currentUser: { ID: 'user-1', Name: 'Claire Moreau' } as { ID: string; Name: string } | null,
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<object>();
    class MockMetadata {
        public static get Provider() {
            return { CurrentUser: H.currentUser };
        }
    }
    return {
        ...actual,
        Metadata: MockMetadata,
        LogError: H.logError,
    };
});

vi.mock('../../data/organization-staff', async (importOriginal) => {
    const actual = await importOriginal<typeof import('../../data/organization-staff')>();
    return {
        ...actual,
        LoadOrganizationStaff: H.loadOrganizationStaff,
        DiscoverOrganizationStaffContributors: () => [],
        RunStaffContributors: vi.fn().mockResolvedValue([]),
    };
});

import { OrganizationStaffPanel } from './organization-staff.panel';

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

describe('OrganizationStaffPanel (DOM + Registration parity)', () => {
    beforeAll(() => {
        ensureAngularTestEnv();
    });

    beforeEach(() => {
        H.loadOrganizationStaff.mockReset();
        H.logError.mockReset();
        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };

        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            imports: [OrganizationStaffPanel],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, and contributionKey registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === OrganizationStaffPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Organizations:staff');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Organizations',
            slot: 'after-fields',
            sortKey: 80,
            contributionKey: 'staff',
        });
    });

    it('renders root mj-surface, mj-stat-tile KPIs, and staff table rows in exact column order', async () => {
        H.loadOrganizationStaff.mockResolvedValueOnce([
            {
                PersonID: 'p-1',
                Name: 'Claire Moreau',
                Title: 'VP of Member Standards',
                StartDate: new Date('2023-01-15T00:00:00Z'),
            },
        ]);

        const fixture = TestBed.createComponent(OrganizationStaffPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = {
            ID: '88888888-8888-4888-8888-888888888888',
            IsSaved: true,
        } as mjBizAppsCommonOrganizationEntity;

        fixture.detectChanges();
        await vi.waitFor(() => expect(panel.Staff).toHaveLength(1));
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootEl.querySelectorAll('mj-stat-tile').length).toBeGreaterThanOrEqual(1);

        const headers = Array.from(rootEl.querySelectorAll('.bizapps-staff-table thead th')).map((th) =>
            th.textContent?.trim(),
        );
        expect(headers).toEqual(['Name', 'Title', 'Since']);

        const firstRowCells = Array.from(rootEl.querySelectorAll('.bizapps-staff-table tbody tr td')).map((td) =>
            td.textContent?.trim(),
        );
        expect(firstRowCells).toEqual(['Claire Moreau', 'VP of Member Standards', 'Jan 2023']);
    });

    it('renders fail-closed mj-row states for missing Record/CurrentUser and logs load errors via LogError', async () => {
        H.currentUser = null;
        const noUserFixture = TestBed.createComponent(OrganizationStaffPanel);
        noUserFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        noUserFixture.componentInstance.Record = undefined!;
        noUserFixture.detectChanges();

        expect(H.loadOrganizationStaff).not.toHaveBeenCalled();
        expect((noUserFixture.nativeElement as HTMLElement).querySelector('mj-row')).not.toBeNull();
        expect(
            (noUserFixture.nativeElement as HTMLElement).querySelector('.bizapps-staff-empty')?.textContent?.trim(),
        ).toBe('Staff roster unavailable.');

        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };
        H.loadOrganizationStaff.mockRejectedValueOnce(new Error('View failed'));
        const errFixture = TestBed.createComponent(OrganizationStaffPanel);
        errFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        errFixture.componentInstance.Record = {
            ID: '88888888-8888-4888-8888-888888888888',
            IsSaved: true,
        } as mjBizAppsCommonOrganizationEntity;
        errFixture.detectChanges();

        await vi.waitFor(() => expect(H.logError).toHaveBeenCalled());
        expect(H.logError).toHaveBeenCalledWith(
            'OrganizationStaffPanel.load failed',
            undefined,
            expect.any(Error),
        );
    });
});

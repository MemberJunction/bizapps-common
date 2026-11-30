// @vitest-environment jsdom
import '@angular/compiler';
import { NO_ERRORS_SCHEMA, provideZonelessChangeDetection } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel } from '@memberjunction/ng-base-forms';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    runView: vi.fn(),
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
        RunView: {
            FromMetadataProvider: () => ({
                RunView: H.runView,
            }),
        },
    };
});

import { ActivityLinksPanel } from './activity-links.panel';

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

describe('ActivityLinksPanel (DOM + Registration parity)', () => {
    beforeAll(() => {
        ensureAngularTestEnv();
    });

    beforeEach(() => {
        H.runView.mockReset();
        H.logError.mockReset();
        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };

        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            imports: [ActivityLinksPanel],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, sectionKey, and relatedEntity registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === ActivityLinksPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:links');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Activities',
            slot: 'after-fields',
            sortKey: 80,
            contributionKey: 'links',
            sectionKey: 'activityParticipants',
            relatedEntity: 'MJ_BizApps_Common: Activity Links',
            relatedJoinField: 'ActivityID',
        });
    });

    it('renders root mj-surface, mj-card link cards, mj-row, and mj-badge role pills for loaded links', async () => {
        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: 'link-1',
                    Role: 'Organizer',
                    EntityID: 'e-1',
                    RecordID: 'p-1',
                    Entity: 'MJ_BizApps_Common: People',
                    IdentityKind: 'Person',
                    IdentityValue: 'Claire Moreau',
                },
                {
                    ID: 'link-2',
                    Role: 'Regarding',
                    EntityID: 'e-2',
                    RecordID: 'o-1',
                    Entity: 'MJ_BizApps_Common: Organizations',
                    IdentityKind: 'Organization',
                    IdentityValue: 'International Cheese Federation',
                },
            ],
        });

        const fixture = TestBed.createComponent(ActivityLinksPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = {
            ID: '66666666-6666-4666-8666-666666666666',
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;

        fixture.detectChanges();
        await vi.waitFor(() => expect(panel.Links).toHaveLength(2));
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        const cards = Array.from(rootEl.querySelectorAll('mj-card.mja-link-card'));
        expect(cards).toHaveLength(2);
        expect(cards[0]?.querySelector('mj-row')).not.toBeNull();
        expect(cards[0]?.querySelector('mj-badge')?.textContent?.trim()).toBe('Organizer');
        expect(cards[0]?.querySelector('.mja-link-card__name')?.textContent?.trim()).toBe('Claire Moreau');
        expect(cards[1]?.querySelector('mj-badge')?.textContent?.trim()).toBe('Regarding');
        expect(cards[1]?.querySelector('.mja-link-card__name')?.textContent?.trim()).toBe(
            'International Cheese Federation',
        );
    });

    it('renders fail-closed empty states when Record or CurrentUser is missing and logs RunView errors via LogError', async () => {
        H.currentUser = null;
        const noUserFixture = TestBed.createComponent(ActivityLinksPanel);
        noUserFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        noUserFixture.componentInstance.Record = {
            ID: '66666666-6666-4666-8666-666666666666',
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;
        noUserFixture.detectChanges();

        expect(H.runView).not.toHaveBeenCalled();
        expect((noUserFixture.nativeElement as HTMLElement).querySelector('mj-row')).not.toBeNull();
        expect((noUserFixture.nativeElement as HTMLElement).querySelector('.mja-empty-sub')?.textContent?.trim()).toBe(
            'Participants unavailable.',
        );

        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };
        H.runView.mockRejectedValueOnce(new Error('Network down'));
        const errFixture = TestBed.createComponent(ActivityLinksPanel);
        errFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        errFixture.componentInstance.Record = {
            ID: '66666666-6666-4666-8666-666666666666',
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;
        errFixture.detectChanges();

        await vi.waitFor(() => expect(H.logError).toHaveBeenCalled());
        expect(H.logError).toHaveBeenCalledWith(
            'ActivityLinksPanel.loadLinks failed',
            undefined,
            expect.any(Error),
        );

        // Fail-closed clearing when Record changes to undefined or unsaved
        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: 'link-3',
                    Role: 'Attendee',
                    EntityID: 'e-1',
                    RecordID: 'p-2',
                    Entity: 'MJ_BizApps_Common: People',
                    IdentityKind: 'Person',
                    IdentityValue: 'Jean Dupont',
                },
            ],
        });
        const swapFixture = TestBed.createComponent(ActivityLinksPanel);
        const swapPanel = swapFixture.componentInstance;
        swapPanel.FormComponent = { EditMode: false } as BaseFormComponent;
        const prevRec = { ID: '77777777-7777-4777-8777-777777777777', IsSaved: true } as mjBizAppsCommonActivityEntity;
        swapPanel.Record = prevRec;
        swapFixture.detectChanges();
        await vi.waitFor(() => expect(swapPanel.Links).toHaveLength(1));

        swapPanel.Record = undefined!;
        swapPanel.ngOnChanges({
            Record: { previousValue: prevRec, currentValue: undefined, firstChange: false, isFirstChange: () => false },
        });
        await vi.waitFor(() => expect(swapPanel.Links).toHaveLength(0));
    });
});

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

import { ActivityFilesPanel } from './activity-files.panel';

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

describe('ActivityFilesPanel (DOM + Registration parity)', () => {
    beforeAll(() => {
        ensureAngularTestEnv();
    });

    beforeEach(() => {
        H.runView.mockReset();
        H.logError.mockReset();
        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };

        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            imports: [ActivityFilesPanel],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, and relatedEntity registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === ActivityFilesPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:files');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Activities',
            slot: 'after-fields',
            sortKey: 70,
            contributionKey: 'files',
            sectionKey: 'activityFiles',
            whenEmpty: 'more',
            relatedEntity: 'MJ_BizApps_Common: Activity Files',
            relatedJoinField: 'ActivityID',
        });
    });

    it('renders root mj-surface, mj-card file cards, mj-row, and mj-badge Kind chips', async () => {
        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [
                {
                    ID: 'file-1',
                    ActivityID: '77777777-7777-4777-8777-777777777777',
                    FileID: 'f-101',
                    Kind: 'Attachment',
                    File: 'Accreditation_Schedule_2026.pdf',
                    __mj_CreatedAt: new Date('2026-11-30T10:00:00Z'),
                },
            ],
        });

        const fixture = TestBed.createComponent(ActivityFilesPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = {
            ID: '77777777-7777-4777-8777-777777777777',
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;

        fixture.detectChanges();
        await vi.waitFor(() => expect(panel.Files).toHaveLength(1));
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        const card = rootEl.querySelector('mj-card.mja-file-card');
        expect(card).not.toBeNull();
        expect(card?.querySelector('mj-row')).not.toBeNull();
        expect(card?.querySelector('.mja-file-card__name')?.textContent?.trim()).toBe(
            'Accreditation_Schedule_2026.pdf',
        );
        expect(card?.querySelector('mj-badge')?.textContent?.trim()).toBe('Attachment');
    });

    it('renders fail-closed empty state when Record or CurrentUser is missing and calls LogError on load failures', async () => {
        H.currentUser = null;
        const noUserFixture = TestBed.createComponent(ActivityFilesPanel);
        noUserFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        noUserFixture.componentInstance.Record = undefined!;
        noUserFixture.detectChanges();

        expect(H.runView).not.toHaveBeenCalled();
        expect((noUserFixture.nativeElement as HTMLElement).querySelector('mj-row')).not.toBeNull();
        expect((noUserFixture.nativeElement as HTMLElement).querySelector('.mja-files-empty')?.textContent?.trim()).toBe(
            'Attached files unavailable.',
        );

        H.currentUser = { ID: 'user-1', Name: 'Claire Moreau' };
        H.runView.mockRejectedValueOnce(new Error('Storage offline'));
        const errFixture = TestBed.createComponent(ActivityFilesPanel);
        errFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        errFixture.componentInstance.Record = {
            ID: '77777777-7777-4777-8777-777777777777',
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;
        errFixture.detectChanges();

        await vi.waitFor(() => expect(H.logError).toHaveBeenCalled());
        expect(H.logError).toHaveBeenCalledWith(
            'ActivityFilesPanel.loadFiles failed',
            undefined,
            expect.any(Error),
        );
    });
});

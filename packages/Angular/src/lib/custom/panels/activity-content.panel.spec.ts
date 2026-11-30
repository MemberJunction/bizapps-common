// @vitest-environment jsdom
import '@angular/compiler';
import { NO_ERRORS_SCHEMA, provideZonelessChangeDetection } from '@angular/core';
import { TestBed } from '@angular/core/testing';
import { BrowserTestingModule, platformBrowserTesting } from '@angular/platform-browser/testing';
import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import * as mjCore from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel } from '@memberjunction/ng-base-forms';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { ActivityArtifactSectionComponent } from '../../components/activity-artifact-section/activity-artifact-section.component';
import { ActivityContentPanel } from './activity-content.panel';

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

describe('ActivityContentPanel (DOM + Registration parity)', () => {
    beforeAll(() => {
        ensureAngularTestEnv();
    });

    beforeEach(() => {
        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            imports: [ActivityContentPanel],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        }).overrideComponent(ActivityContentPanel, {
            remove: { imports: [ActivityArtifactSectionComponent] },
            add: { schemas: [NO_ERRORS_SCHEMA] },
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, and inclusion registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === ActivityContentPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:content');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Activities',
            slot: 'after-fields',
            sortKey: 150,
            contributionKey: 'content',
            inclusion: 'Primary',
        });
    });

    it('renders root mj-surface, reader mj-card, word/char mj-badge pills, and Description text', () => {
        const fixture = TestBed.createComponent(ActivityContentPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = {
            ID: '55555555-5555-4555-8555-555555555555',
            Description: 'Confirmed accreditation schedule for all chapters.',
            ArtifactID: null,
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        const rootSurface = rootEl.firstElementChild;
        expect(rootSurface?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootSurface?.classList.contains('mj-surface-bare')).toBe(true);
        expect(rootSurface?.classList.contains('mj-surface-frameless')).toBe(true);

        expect(rootEl.querySelector('mj-card.mja-content__reader')).not.toBeNull();
        const badgeTexts = Array.from(rootEl.querySelectorAll('.mja-content__stats mj-badge')).map((b) =>
            b.textContent?.replace(/\s+/g, ' ').trim(),
        );
        expect(badgeTexts).toEqual(['6 words', '50 characters']);
        expect(rootEl.querySelector('.mja-content__body')?.textContent?.trim()).toBe(
            'Confirmed accreditation schedule for all chapters.',
        );
    });

    it('renders primitive empty state when Description is absent and fail-closed mj-row when Record is missing', async () => {
        const fixture = TestBed.createComponent(ActivityContentPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = {
            ID: '55555555-5555-4555-8555-555555555555',
            Description: null,
            ArtifactID: null,
            IsSaved: true,
        } as mjBizAppsCommonActivityEntity;
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.querySelector('mj-card.mja-content__empty')).not.toBeNull();
        expect(rootEl.querySelector('mj-card.mja-content__empty mj-row')).not.toBeNull();
        expect(rootEl.querySelector('.mja-content__empty-copy h4')?.textContent?.trim()).toBe(
            'No Notes Recorded',
        );

        const missingFixture = TestBed.createComponent(ActivityContentPanel);
        missingFixture.componentInstance.FormComponent = { EditMode: false } as BaseFormComponent;
        missingFixture.componentInstance.Record = undefined!;
        missingFixture.detectChanges();

        const missingEl = missingFixture.nativeElement as HTMLElement;
        expect(missingEl.querySelector('mj-row')).not.toBeNull();
        expect(missingEl.querySelector('.mja-content__empty-text')?.textContent?.trim()).toBe(
            'No activity record available.',
        );

        const logSpy = vi.spyOn(mjCore, 'LogError').mockImplementation(() => undefined);
        const origClipboard = navigator.clipboard;
        Object.defineProperty(navigator, 'clipboard', {
            configurable: true,
            value: { writeText: vi.fn().mockRejectedValue(new Error('Clipboard blocked')) },
        });
        await panel.CopyToClipboard().catch(() => undefined);
        panel.Record = { Description: 'Copy me' } as mjBizAppsCommonActivityEntity;
        await panel.CopyToClipboard();
        expect(logSpy).toHaveBeenCalledWith(
            'ActivityContentPanel.CopyToClipboard failed',
            undefined,
            expect.any(Error),
        );
        Object.defineProperty(navigator, 'clipboard', { configurable: true, value: origClipboard });
        logSpy.mockRestore();
    });
});

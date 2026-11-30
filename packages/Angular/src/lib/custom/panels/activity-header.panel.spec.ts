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
import { BaseFormComponent, BaseFormPanel, type FormNavigationEvent } from '@memberjunction/ng-base-forms';
import { MJSurfaceComponent } from '@memberjunction/ui-primitives-core/angular';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';
import { ActivityIdentityComponent } from '../../components/identity-header/activity-identity.component';
import { ActivityHeaderPanel } from './activity-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');

let testEnvInitialized = false;
function ensureAngularTestEnv(): void {
    if (testEnvInitialized) return;
    TestBed.initTestEnvironment(BrowserTestingModule, platformBrowserTesting());
    testEnvInitialized = true;
}

function createActivityRecord(overrides: Partial<mjBizAppsCommonActivityEntity> = {}): mjBizAppsCommonActivityEntity {
    return {
        ID: '11111111-1111-4111-8111-111111111111',
        Title: 'Q4 Governance Review',
        ActivityType: 'Email',
        Direction: 'Outbound',
        Status: 'Completed',
        Outcome: 'Meeting Booked',
        SentimentScore: 0.85,
        StartedAt: new Date('2026-11-30T15:30:00Z'),
        EndedAt: new Date('2026-11-30T16:15:00Z'),
        LoggedByUser: 'Claire Moreau',
        Location: 'Geneva HQ',
        Source: 'Integration',
        SourceSystem: 'Microsoft365',
        Description: 'Reviewed annual accreditation criteria.',
        ArtifactID: null,
        ParentActivityID: null,
        Details: null,
        IsSaved: true,
        ...overrides,
    } as mjBizAppsCommonActivityEntity;
}

describe('ActivityHeaderPanel (DOM + Registration parity)', () => {
    beforeAll(async () => {
        ensureAngularTestEnv();
        await ɵresolveComponentResources((url) => {
            const clean = url.replace(/^\.\//, '');
            const candidate = resolve(IDENTITY_DIR, clean);
            return Promise.resolve(new Response(readFileSync(candidate, 'utf8')));
        });
    });

    beforeEach(() => {
        vi.spyOn(UserInfoEngine.Instance, 'GetSetting').mockReturnValue(undefined);
        vi.spyOn(UserInfoEngine.Instance, 'SetSettingDebounced').mockImplementation(() => undefined);

        TestBed.resetTestingModule();
        TestBed.configureTestingModule({
            declarations: [ActivityHeaderPanel],
            imports: [MJSurfaceComponent, ActivityIdentityComponent],
            providers: [provideZonelessChangeDetection()],
            schemas: [NO_ERRORS_SCHEMA],
        });
    });

    it('keeps BaseFormPanel slot, sortKey, contributionKey, and replacesSectionKey registration unchanged', () => {
        const reg = MJGlobal.Instance.ClassFactory
            .GetAllRegistrations(BaseFormPanel)
            .find((r) => r.SubClass === ActivityHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:header');
        expect(reg?.Metadata).toEqual({
            entity: 'MJ_BizApps_Common: Activities',
            slot: 'before-fields',
            sortKey: 100,
            contributionKey: 'header',
            replacesSectionKey: 'activityDetails',
        });
    });

    it('renders root bare frameless padding-none mj-surface, mj-card, mj-badge chips, and mj-row summary rows in exact label order', () => {
        const fixture = TestBed.createComponent(ActivityHeaderPanel);
        const panel = fixture.componentInstance;
        const navEvents: FormNavigationEvent[] = [];
        panel.FormComponent = {
            EditMode: false,
            OnFormNavigate: (ev: FormNavigationEvent) => {
                navEvents.push(ev);
            },
        } as BaseFormComponent;
        panel.Record = createActivityRecord();
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        const rootSurface = rootEl.firstElementChild;
        expect(rootSurface?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootSurface?.classList.contains('mj-surface-bare')).toBe(true);
        expect(rootSurface?.classList.contains('mj-surface-frameless')).toBe(true);

        const heroCard = rootEl.querySelector('mj-card.biz-hero');
        expect(heroCard).not.toBeNull();

        const titleEl = rootEl.querySelector('.biz-hero__name');
        expect(titleEl?.textContent?.trim()).toBe('Q4 Governance Review');

        const badges = Array.from(rootEl.querySelectorAll('mj-badge'));
        const badgeTexts = badges.map((b) => b.textContent?.replace(/\s+/g, ' ').trim());
        expect(badgeTexts).toEqual([
            'Email',
            'Outbound',
            'Completed',
            'Meeting Booked',
            'Sentiment +0.85',
        ]);

        const summaryRows = Array.from(rootEl.querySelectorAll('.biz-hero__summary > mj-row'));
        expect(summaryRows.length).toBe(4);
        const labels = summaryRows.map(
            (r) => r.querySelector('.biz-hero__stat-label')?.textContent?.trim(),
        );
        expect(labels).toEqual(['When', 'Logged By', 'Location', 'Source']);

        const loggedByVal = summaryRows[1]?.querySelector('.biz-hero__stat-val')?.textContent?.trim();
        expect(loggedByVal).toBe('Claire Moreau');
        const sourceVal = summaryRows[3]?.querySelector('.biz-hero__stat-val')?.textContent?.trim();
        expect(sourceVal).toContain('Synced from Microsoft365');
        expect(navEvents).toEqual([]);
    });

    it('renders a fail-closed empty state when Record is missing and logs invalid JSON via LogError', () => {
        const fixture = TestBed.createComponent(ActivityHeaderPanel);
        const panel = fixture.componentInstance;
        panel.FormComponent = { EditMode: false } as BaseFormComponent;
        panel.Record = undefined!;
        fixture.detectChanges();

        const rootEl = fixture.nativeElement as HTMLElement;
        expect(rootEl.firstElementChild?.tagName.toLowerCase()).toBe('mj-surface');
        expect(rootEl.querySelector('mj-card.biz-hero')).toBeNull();
        expect(rootEl.querySelector('bizapps-activity-identity')).toBeNull();

        const logSpy = vi.spyOn(mjCore, 'LogError').mockImplementation(() => undefined);
        const identity = new ActivityIdentityComponent();
        identity.Record = createActivityRecord({ Details: '{invalid-json' });
        expect(identity.MeetingURL).toBeNull();
        expect(logSpy).toHaveBeenCalledWith(
            'ActivityIdentity.MeetingURL failed to parse Details JSON',
            undefined,
            expect.any(Error),
        );
        logSpy.mockRestore();
    });
});

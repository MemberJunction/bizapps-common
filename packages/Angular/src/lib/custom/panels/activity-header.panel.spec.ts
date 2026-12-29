import '@angular/compiler';
import { ChangeDetectorRef, ɵresolveComponentResources } from '@angular/core';
import { readFileSync, readdirSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, IRunViewProvider, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel, type FormPanelRegistrationMetadata } from '@memberjunction/ng-base-forms';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJCardComponent,
    MJIconComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import { ComputeBadgeProps, ComputeCardProps, ComputeRowProps, ComputeSurfaceProps } from '@memberjunction/ui-primitives-core/core';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    runView: vi.fn(),
    runViews: vi.fn(),
    logError: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    class MockRunView {
        public RunView = H.runView;
        public RunViews = H.runViews;
        public static FromMetadataProvider(): MockRunView {
            return new MockRunView();
        }
    }
    return {
        ...actual,
        RunView: MockRunView,
        LogError: H.logError,
    };
});

import { LoadBizAppsCommonClient } from '../../../public-api';
import { CustomFormsModule } from '../custom-forms.module';
import { ActivityIdentityComponent } from '../../components/identity-header/activity-identity.component';
import { ActivityHeaderPanel } from './activity-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');
const LIB_ROOT = resolve(HERE, '..', '..');
const ACTIVITY_ID = '99999999-8888-7777-6666-555555555551';
const PARENT_ID = 'A1B2C3D4-0000-0000-0000-000000000001';
const ARTIFACT_ID = 'AAAAAAAA-BBBB-CCCC-DDDD-EEEEEEEEEEE1';

function buildResourceIndex(dir: string, map = new Map<string, string>()): Map<string, string> {
    for (const entry of readdirSync(dir, { withFileTypes: true })) {
        const full = join(dir, entry.name);
        if (entry.isDirectory()) {
            buildResourceIndex(full, map);
        } else if (entry.name.endsWith('.html') || entry.name.endsWith('.css')) {
            map.set(entry.name, full);
        }
    }
    return map;
}

const RESOURCE_INDEX = buildResourceIndex(LIB_ROOT);

interface AngularDef {
    dependencies?: Array<object> | (() => Array<object>);
    imports?: Array<object>;
    declarations?: Array<object>;
}

interface ComponentClassWithMeta {
    ɵcmp?: AngularDef;
    ɵmod?: AngularDef;
}

function resolveDeps(def: AngularDef | undefined): Array<object> {
    if (!def?.dependencies) return [];
    return typeof def.dependencies === 'function' ? def.dependencies() : def.dependencies;
}

function createTypedProvider(withUser = true): IMetadataProvider {
    const userStub: Partial<UserInfo> = { ID: 'user-1', Name: 'Staff User' };
    const providerStub: Partial<IMetadataProvider> = {
        CurrentUser: withUser ? (userStub as UserInfo) : undefined,
        Entities: [],
    };
    return providerStub as IMetadataProvider;
}

function createActivityRecord(overrides: Partial<mjBizAppsCommonActivityEntity> = {}): mjBizAppsCommonActivityEntity {
    const runViewProvider: Partial<IRunViewProvider> = {};
    const partial: Partial<mjBizAppsCommonActivityEntity> = {
        ID: ACTIVITY_ID,
        IsSaved: true,
        Title: 'Quarterly Member Check-In',
        ActivityType: 'Call',
        Direction: 'Outbound',
        Status: 'Completed',
        Outcome: 'Connected',
        SentimentScore: 0.75,
        StartedAt: new Date('2026-11-29T14:00:00Z'),
        EndedAt: new Date('2026-11-29T14:45:00Z'),
        LoggedByUser: 'Alex Rivera',
        Location: 'Conference Room B',
        Details: JSON.stringify({ MeetingURL: 'https://meet.example.com/q4' }),
        Source: 'Manual',
        SourceSystem: null,
        ParentActivityID: null,
        ArtifactID: null,
        Artifact: null,
        Description: 'Discussed renewal milestones.',
        RunViewProviderToUse: runViewProvider as IRunViewProvider,
        ...overrides,
    };
    return partial as mjBizAppsCommonActivityEntity;
}

function createCdrStub(): ChangeDetectorRef {
    const stub: Partial<ChangeDetectorRef> = {
        markForCheck: vi.fn(),
        detectChanges: vi.fn(),
    };
    return stub as ChangeDetectorRef;
}

describe('ActivityHeaderPanel & ActivityIdentityComponent (ui-primitives-core migration)', () => {
    beforeEach(() => {
        H.runView.mockReset();
        H.runViews.mockReset();
        H.logError.mockReset();
        LoadBizAppsCommonClient();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('preserves ClassFactory BaseFormPanel slot/sortKey registration and BaseFormComponent retention', () => {
        const panelRegs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        const reg = panelRegs.find((r) => r.SubClass === ActivityHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:header');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: Activities');
        expect(meta?.slot).toBe('before-fields');
        expect(meta?.sortKey).toBe(100);
        expect(meta?.contributionKey).toBe('header');
        expect(meta?.replacesSectionKey).toBe('activityDetails');

        const formReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseFormComponent,
            'MJ_BizApps_Common: Activities',
        );
        expect(formReg).toBeDefined();
    });

    it('declares ui-primitives-core primitives in CustomFormsModule and ActivityIdentityComponent', async () => {
        await ɵresolveComponentResources((url) => {
            const filePath = RESOURCE_INDEX.get(basename(url));
            return Promise.resolve(new Response(filePath ? readFileSync(filePath, 'utf8') : ''));
        });

        const mod = (CustomFormsModule as ComponentClassWithMeta).ɵmod;
        expect(mod?.declarations ?? []).toContain(ActivityHeaderPanel);
        expect(mod?.imports ?? []).toContain(MJSurfaceComponent);
        expect(mod?.imports ?? []).toContain(MJCardComponent);
        expect(mod?.imports ?? []).toContain(MJRowComponent);
        expect(mod?.imports ?? []).toContain(MJRowLeadingDirective);
        expect(mod?.imports ?? []).toContain(MJRowContentDirective);
        expect(mod?.imports ?? []).toContain(MJIconComponent);

        const cmp = (ActivityIdentityComponent as ComponentClassWithMeta).ɵcmp;
        const deps = resolveDeps(cmp);
        expect(deps).toContain(MJCardComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJRowComponent);
        expect(deps).toContain(MJRowContentDirective);

        const surfaceProps = ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' });
        expect(surfaceProps.IsFrameless).toBe(true);
        expect(surfaceProps.SafeLevel).toBe('bare');
        expect(surfaceProps.SafePadding).toBe('none');

        const cardProps = ComputeCardProps({ Level: 'base', Elevation: 'md', Padding: 'md', Gap: 'sm' });
        expect(cardProps.SafeLevel).toBe('base');

        const badgeProps = ComputeBadgeProps({ Tone: 'success', Variant: 'subtle', Size: 'sm', Pill: true });
        expect(badgeProps.SafeTone).toBe('success');

        const rowProps = ComputeRowProps({ Density: 'sm', Tone: 'neutral' });
        expect(rowProps.SafeDensity).toBe('sm');
    });

    it('preserves summary field labels, order, icons, and primitive tone mappings', () => {
        const html = readFileSync(resolve(IDENTITY_DIR, 'activity-identity.component.html'), 'utf8');
        const expectedLabels = ['When', 'Logged By', 'Location', 'Video Meeting', 'Source', 'Thread / Parent'];
        let lastIndex = -1;
        for (const label of expectedLabels) {
            const idx = html.indexOf(`class="biz-hero__stat-label">${label}</span>`);
            expect(idx, `Expected summary label "${label}"`).toBeGreaterThan(lastIndex);
            lastIndex = idx;
        }

        const comp = new ActivityIdentityComponent(createCdrStub());
        comp.Record = createActivityRecord();
        expect(comp.PrimitiveStatusTone).toBe('success');
        expect(comp.PrimitiveSentimentTone).toBe('success');
        expect(comp.DurationText).toBe('45m');
        expect(comp.LocationDisplay).toBe('Conference Room B');
        expect(comp.MeetingURL).toBe('https://meet.example.com/q4');
        expect(comp.SourceDisplay).toBe('Manual');
    });

    it('performs zero RunView calls for new/unsaved records or blank/non-UUID scopes and logs errors on load failure', async () => {
        const unsaved = new ActivityIdentityComponent(createCdrStub());
        unsaved.Provider = createTypedProvider(true);
        unsaved.Record = createActivityRecord({
            ID: '',
            IsSaved: false,
            ParentActivityID: null,
            ArtifactID: null,
        });
        unsaved.ngOnInit();
        await Promise.resolve();
        expect(H.runView).not.toHaveBeenCalled();
        expect(H.runViews).not.toHaveBeenCalled();
        expect(unsaved.ArtifactHydrated).toBe(true);
        expect(unsaved.HydratedArtifacts.size).toBe(0);

        const nonUuidArtifact = new ActivityIdentityComponent(createCdrStub());
        nonUuidArtifact.Provider = createTypedProvider(true);
        nonUuidArtifact.Record = createActivityRecord({
            ID: 'not-a-uuid',
            ArtifactID: ARTIFACT_ID,
            ParentActivityID: 'invalid-parent-id',
        });
        nonUuidArtifact.ngOnInit();
        await Promise.resolve();
        expect(H.runView).not.toHaveBeenCalled();
        expect(H.runViews).not.toHaveBeenCalled();
        expect(H.logError).toHaveBeenCalled();

        H.logError.mockReset();
        const missingUser = new ActivityIdentityComponent(createCdrStub());
        missingUser.Provider = createTypedProvider(false);
        missingUser.Record = createActivityRecord({
            ArtifactID: ARTIFACT_ID,
            ParentActivityID: null,
        });
        missingUser.ngOnInit();
        await Promise.resolve();
        expect(H.runViews).not.toHaveBeenCalled();

        H.runView.mockRejectedValueOnce(new Error('Parent lookup offline'));
        const failing = new ActivityIdentityComponent(createCdrStub());
        failing.Provider = createTypedProvider(true);
        failing.Record = createActivityRecord({ ParentActivityID: PARENT_ID });
        failing.ngOnInit();
        await vi.waitFor(() => expect(H.logError).toHaveBeenCalled());
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityIdentity.loadParentTitle');
    });
});

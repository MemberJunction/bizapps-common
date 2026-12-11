import '@angular/compiler';
import { ChangeDetectorRef, ɵresolveComponentResources } from '@angular/core';
import { readFileSync, readdirSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { IMetadataProvider, UserInfo } from '@memberjunction/core';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormComponent, BaseFormPanel, type FormPanelRegistrationMetadata } from '@memberjunction/ng-base-forms';
import {
    MJBadgeComponent,
    MJBadgeIconDirective,
    MJCardBodyDirective,
    MJCardComponent,
    MJCardFooterDirective,
    MJCardHeaderDirective,
    MJIconComponent,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import { ComputeBadgeProps, ComputeCardProps, ComputeSurfaceProps } from '@memberjunction/ui-primitives-core/core';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    runViews: vi.fn(),
    logError: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    class MockRunView {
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
import { ActivityContentPanel } from './activity-content.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const LIB_ROOT = resolve(HERE, '..', '..');
const ACTIVITY_ID = '99999999-8888-7777-6666-555555555551';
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
    standalone?: boolean;
    dependencies?: Array<object> | (() => Array<object>);
}

interface ComponentClassWithMeta {
    ɵcmp?: AngularDef;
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
    const partial: Partial<mjBizAppsCommonActivityEntity> = {
        ID: ACTIVITY_ID,
        IsSaved: true,
        Title: 'Renewal call notes',
        Description: 'Reviewed membership renewal schedule and confirmed quarterly audit checkpoints.',
        ArtifactID: null,
        Artifact: null,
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

describe('ActivityContentPanel (ui-primitives-core migration)', () => {
    beforeEach(() => {
        H.runViews.mockReset();
        H.logError.mockReset();
        LoadBizAppsCommonClient();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('preserves ClassFactory BaseFormPanel slot/sortKey registration and BaseFormComponent retention', () => {
        const panelRegs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        const reg = panelRegs.find((r) => r.SubClass === ActivityContentPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:content');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: Activities');
        expect(meta?.slot).toBe('after-fields');
        expect(meta?.sortKey).toBe(150);
        expect(meta?.contributionKey).toBe('content');
        expect(meta?.inclusion).toBe('Primary');

        const formReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseFormComponent,
            'MJ_BizApps_Common: Activities',
        );
        expect(formReg).toBeDefined();
    });

    it('composes MJSurfaceComponent, MJCardComponent, MJBadgeComponent, and MJIconComponent', async () => {
        await ɵresolveComponentResources((url) => {
            const filePath = RESOURCE_INDEX.get(basename(url));
            return Promise.resolve(new Response(filePath ? readFileSync(filePath, 'utf8') : ''));
        });
        const cmp = (ActivityContentPanel as ComponentClassWithMeta).ɵcmp;
        expect(cmp?.standalone).toBe(true);
        const deps = resolveDeps(cmp);
        expect(deps).toContain(MJSurfaceComponent);
        expect(deps).toContain(MJCardComponent);
        expect(deps).toContain(MJCardHeaderDirective);
        expect(deps).toContain(MJCardBodyDirective);
        expect(deps).toContain(MJCardFooterDirective);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJIconComponent);

        const surfaceProps = ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' });
        expect(surfaceProps.IsFrameless).toBe(true);
        const cardProps = ComputeCardProps({ Level: 'base', Elevation: 'sm', Padding: 'none', Gap: 'none' });
        expect(cardProps.SafeLevel).toBe('base');
        const badgeProps = ComputeBadgeProps({ Tone: 'neutral', Variant: 'subtle', Size: 'xs', Pill: true });
        expect(badgeProps.IsPill).toBe(true);
    });

    it('computes content metrics and hydrates linked artifact when record ID, ArtifactID, and CurrentUser are valid', async () => {
        H.runViews.mockResolvedValueOnce([
            {
                Success: true,
                Results: [{ ID: ARTIFACT_ID, Name: 'Q4 Audit Brief', Type: 'Markdown Document' }],
            },
        ]);

        const panel = new ActivityContentPanel(createCdrStub());
        panel.Provider = createTypedProvider(true);
        panel.Record = createActivityRecord({ ArtifactID: ARTIFACT_ID });

        expect(panel.HasContent).toBe(true);
        expect(panel.WordCount).toBe(9);
        expect(panel.CharacterCount).toBe(79);
        expect(panel.IsLongContent).toBe(false);

        await panel.HydrateArtifactBadge();
        expect(H.runViews).toHaveBeenCalledTimes(1);
        expect(panel.ArtifactHydrated).toBe(true);
        expect(panel.ArtifactBadge).toEqual({
            Status: 'resolved',
            ArtifactID: ARTIFACT_ID,
            Name: 'Q4 Audit Brief',
            TypeLabel: 'Markdown Document',
        });
    });

    it('performs zero RunView calls on absent/blank/non-UUID ID or missing CurrentUser and calls LogError on failure', async () => {
        const blankId = new ActivityContentPanel(createCdrStub());
        blankId.Provider = createTypedProvider(true);
        blankId.Record = createActivityRecord({ ID: '  ', ArtifactID: ARTIFACT_ID });
        await blankId.HydrateArtifactBadge();
        expect(H.runViews).not.toHaveBeenCalled();
        expect(blankId.ArtifactHydrated).toBe(true);
        expect(blankId.HydratedArtifacts.size).toBe(0);

        const nonUuidRecord = new ActivityContentPanel(createCdrStub());
        nonUuidRecord.Provider = createTypedProvider(true);
        nonUuidRecord.Record = createActivityRecord({ ID: 'not-a-uuid', ArtifactID: ARTIFACT_ID });
        await nonUuidRecord.HydrateArtifactBadge();
        expect(H.runViews).not.toHaveBeenCalled();

        const nonUuidArtifact = new ActivityContentPanel(createCdrStub());
        nonUuidArtifact.Provider = createTypedProvider(true);
        nonUuidArtifact.Record = createActivityRecord({ ArtifactID: 'not-a-uuid' });
        await nonUuidArtifact.HydrateArtifactBadge();
        expect(H.runViews).not.toHaveBeenCalled();

        const noUser = new ActivityContentPanel(createCdrStub());
        noUser.Provider = createTypedProvider(false);
        noUser.Record = createActivityRecord({ ArtifactID: ARTIFACT_ID });
        await noUser.HydrateArtifactBadge();
        expect(H.runViews).not.toHaveBeenCalled();

        H.runViews.mockRejectedValueOnce(new Error('Artifact service timeout'));
        const failing = new ActivityContentPanel(createCdrStub());
        failing.Provider = createTypedProvider(true);
        failing.Record = createActivityRecord({ ArtifactID: ARTIFACT_ID });
        await failing.HydrateArtifactBadge();
        expect(failing.ArtifactHydrated).toBe(true);
        expect(failing.ArtifactBadge.Status).toBe('unavailable');
        // The failed lookup still shows the fallback badge, but it is logged, not hidden (#542).
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('LoadActivityArtifactsByIDs');
        H.logError.mockReset();

        vi.stubGlobal('navigator', {
            clipboard: {
                writeText: vi.fn().mockRejectedValueOnce(new Error('Clipboard unavailable')),
            },
        });
        await failing.CopyToClipboard();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityContentPanel.CopyToClipboard');
        vi.unstubAllGlobals();
    });
});

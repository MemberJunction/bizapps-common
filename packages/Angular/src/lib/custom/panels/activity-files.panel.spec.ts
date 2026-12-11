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
    MJCardComponent,
    MJIconComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJRowTrailingDirective,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import { ComputeBadgeProps, ComputeCardProps, ComputeRowProps, ComputeSurfaceProps } from '@memberjunction/ui-primitives-core/core';
import type { mjBizAppsCommonActivityEntity } from '@mj-biz-apps/common-entities';

const H = vi.hoisted(() => ({
    runView: vi.fn(),
    logError: vi.fn(),
}));

vi.mock('@memberjunction/core', async (importOriginal) => {
    const actual = await importOriginal<typeof import('@memberjunction/core')>();
    class MockRunView {
        public RunView = H.runView;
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
import { ActivityFilesPanel, type ActivityFileRow } from './activity-files.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const LIB_ROOT = resolve(HERE, '..', '..');
const ACTIVITY_ID = '99999999-8888-7777-6666-555555555551';
const FILE_ROW_ID = 'CCCCCCCC-1111-2222-3333-444444444441';
const FILE_ID = 'DDDDDDDD-1111-2222-3333-444444444441';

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

describe('ActivityFilesPanel (ui-primitives-core migration)', () => {
    beforeEach(() => {
        H.runView.mockReset();
        H.logError.mockReset();
        LoadBizAppsCommonClient();
    });

    afterEach(() => {
        vi.restoreAllMocks();
    });

    it('preserves ClassFactory BaseFormPanel slot/sortKey registration and BaseFormComponent retention', () => {
        const panelRegs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        const reg = panelRegs.find((r) => r.SubClass === ActivityFilesPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:files');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: Activities');
        expect(meta?.slot).toBe('after-fields');
        expect(meta?.sortKey).toBe(70);
        expect(meta?.contributionKey).toBe('files');
        expect(meta?.sectionKey).toBe('activityFiles');
        expect(meta?.relatedEntity).toBe('MJ_BizApps_Common: Activity Files');
        expect(meta?.relatedJoinField).toBe('ActivityID');

        const formReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseFormComponent,
            'MJ_BizApps_Common: Activities',
        );
        expect(formReg).toBeDefined();
    });

    it('composes MJSurfaceComponent, MJCardComponent, MJRowComponent, MJBadgeComponent, and MJIconComponent', async () => {
        await ɵresolveComponentResources((url) => {
            const filePath = RESOURCE_INDEX.get(basename(url));
            return Promise.resolve(new Response(filePath ? readFileSync(filePath, 'utf8') : ''));
        });
        const cmp = (ActivityFilesPanel as ComponentClassWithMeta).ɵcmp;
        expect(cmp?.standalone).toBe(true);
        const deps = resolveDeps(cmp);
        expect(deps).toContain(MJSurfaceComponent);
        expect(deps).toContain(MJCardComponent);
        expect(deps).toContain(MJRowComponent);
        expect(deps).toContain(MJRowLeadingDirective);
        expect(deps).toContain(MJRowContentDirective);
        expect(deps).toContain(MJRowTrailingDirective);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJIconComponent);

        expect(ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' }).IsFrameless).toBe(true);
        expect(ComputeCardProps({ Level: 'base', Elevation: 'none', Padding: 'sm', Gap: 'none', Interactive: true }).IsInteractive).toBe(true);
        expect(ComputeRowProps({ Density: 'sm', Tone: 'neutral' }).SafeDensity).toBe('sm');
        expect(ComputeBadgeProps({ Tone: 'warning', Variant: 'subtle', Size: 'xs' }).SafeTone).toBe('warning');
    });

    it('loads files with ResultType simple and CacheLocal false, and maps tones and fa-solid icons', async () => {
        const rows: ActivityFileRow[] = [
            {
                ID: FILE_ROW_ID,
                ActivityID: ACTIVITY_ID,
                FileID: FILE_ID,
                Kind: 'Attachment',
                File: 'Renewal_Brief.pdf',
            },
        ];
        H.runView.mockResolvedValueOnce({ Success: true, Results: rows });

        const panel = new ActivityFilesPanel(createCdrStub());
        panel.Provider = createTypedProvider(true);
        panel.Record = createActivityRecord();

        await panel.loadFiles();
        expect(H.runView).toHaveBeenCalledTimes(1);
        expect(H.runView.mock.calls[0]?.[0]).toMatchObject({
            EntityName: 'MJ_BizApps_Common: Activity Files',
            ResultType: 'simple',
            CacheLocal: false,
        });
        expect(panel.Files).toHaveLength(1);
        expect(panel.getKindTone('Attachment')).toBe('warning');
        expect(panel.getKindTone('Body')).toBe('info');
        expect(panel.getKindTone('Ics')).toBe('neutral');
        expect(panel.getFileIcon(rows[0])).toBe('fa-solid fa-file-pdf');
        expect(panel.IsLoading).toBe(false);
    });

    it('renders empty state with zero RunView calls on unsaved/blank/non-UUID/missing CurrentUser and logs errors on failure', async () => {
        const unsaved = new ActivityFilesPanel(createCdrStub());
        unsaved.Provider = createTypedProvider(true);
        unsaved.Record = createActivityRecord({ IsSaved: false });
        await unsaved.loadFiles();
        expect(H.runView).not.toHaveBeenCalled();
        expect(unsaved.Files).toEqual([]);

        const blankId = new ActivityFilesPanel(createCdrStub());
        blankId.Provider = createTypedProvider(true);
        blankId.Record = createActivityRecord({ ID: '  ' });
        await blankId.loadFiles();
        expect(H.runView).not.toHaveBeenCalled();

        const nonUuid = new ActivityFilesPanel(createCdrStub());
        nonUuid.Provider = createTypedProvider(true);
        nonUuid.Record = createActivityRecord({ ID: 'not-a-uuid' });
        await nonUuid.loadFiles();
        expect(H.runView).not.toHaveBeenCalled();

        const noUser = new ActivityFilesPanel(createCdrStub());
        noUser.Provider = createTypedProvider(false);
        noUser.Record = createActivityRecord();
        await noUser.loadFiles();
        expect(H.runView).not.toHaveBeenCalled();

        H.runView.mockResolvedValueOnce({ Success: false, ErrorMessage: 'Permission denied', Results: [] });
        const denied = new ActivityFilesPanel(createCdrStub());
        denied.Provider = createTypedProvider(true);
        denied.Record = createActivityRecord();
        await denied.loadFiles();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityFilesPanel.loadFiles');
        expect(denied.Files).toEqual([]);

        H.logError.mockReset();
        H.runView.mockRejectedValueOnce(new Error('Network failure'));
        await denied.loadFiles();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityFilesPanel.loadFiles');
        expect(denied.IsLoading).toBe(false);
    });
});

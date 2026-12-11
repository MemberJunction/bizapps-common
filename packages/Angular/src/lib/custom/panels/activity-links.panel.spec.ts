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
import { ActivityLinksPanel } from './activity-links.panel';
import type { ActivityLinkRow } from '../../data/activity-participants';

const HERE = dirname(fileURLToPath(import.meta.url));
const LIB_ROOT = resolve(HERE, '..', '..');
const ACTIVITY_ID = '99999999-8888-7777-6666-555555555551';
const LINK_ROW_ID = 'EEEEEEEE-1111-2222-3333-444444444441';
const ORG_ID = '11111111-2222-3333-4444-555555555551';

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
        // Linked entities are in metadata (a link is openable only then), but the name lookup finds
        // nothing: resolved links fall back to the identity value for their name.
        EntityByName: (name: string) =>
            ({ ID: 'E-' + name, Name: name, PrimaryKeys: [{ Name: 'ID', NeedsQuotes: true }] }) as Partial<ReturnType<IMetadataProvider['EntityByName']>> as ReturnType<IMetadataProvider['EntityByName']>,
        GetEntityRecordNames: async () => [],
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

describe('ActivityLinksPanel (ui-primitives-core migration)', () => {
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
        const reg = panelRegs.find((r) => r.SubClass === ActivityLinksPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Activities:links');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: Activities');
        expect(meta?.slot).toBe('after-fields');
        expect(meta?.sortKey).toBe(80);
        expect(meta?.contributionKey).toBe('links');
        expect(meta?.sectionKey).toBe('activityParticipants');
        expect(meta?.relatedEntity).toBe('MJ_BizApps_Common: Activity Links');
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
        const cmp = (ActivityLinksPanel as ComponentClassWithMeta).ɵcmp;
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
        expect(ComputeBadgeProps({ Tone: 'info', Variant: 'subtle', Size: 'xs' }).SafeTone).toBe('info');
    });

    it('loads links with ResultType simple and CacheLocal false, and maps role tones and fa-solid entity icons', async () => {
        const rows: ActivityLinkRow[] = [
            {
                ID: LINK_ROW_ID,
                Role: 'Regarding',
                EntityID: 'entity-1',
                RecordID: ORG_ID,
                Entity: 'MJ_BizApps_Common: Organizations',
                IdentityKind: 'Organization',
                IdentityValue: 'Northwind Dairy Holdings',
            },
        ];
        H.runViews.mockResolvedValueOnce([{ Success: true, Results: rows }]);

        const panel = new ActivityLinksPanel(createCdrStub());
        panel.Provider = createTypedProvider(true);
        panel.Record = createActivityRecord();

        await panel.loadLinks();
        expect(H.runViews).toHaveBeenCalledTimes(1);
        expect(H.runViews.mock.calls[0]?.[0]?.[0]).toMatchObject({
            EntityName: 'MJ_BizApps_Common: Activity Links',
            ResultType: 'simple',
            CacheLocal: false,
        });
        expect(panel.Links).toHaveLength(1);
        expect(panel.Links[0].DisplayName).toBe('Northwind Dairy Holdings');
        expect(panel.DescribeLink(panel.Links[0])).toBe('Organizations');
        expect(panel.LoadError).toBeNull();
        expect(panel.getRoleTone('Regarding')).toBe('info');
        expect(panel.getRoleTone('Organizer')).toBe('warning');
        expect(panel.getRoleTone('Attendee')).toBe('success');
        expect(panel.getIconForEntity(rows[0].Entity)).toBe('fa-solid fa-building');
        expect(panel.IsLoading).toBe(false);
    });

    it('renders empty state with zero RunView calls on unsaved/blank/non-UUID/missing CurrentUser and logs errors on failure', async () => {
        const unsaved = new ActivityLinksPanel(createCdrStub());
        unsaved.Provider = createTypedProvider(true);
        unsaved.Record = createActivityRecord({ IsSaved: false });
        await unsaved.loadLinks();
        expect(H.runViews).not.toHaveBeenCalled();
        expect(unsaved.Links).toEqual([]);

        const blankId = new ActivityLinksPanel(createCdrStub());
        blankId.Provider = createTypedProvider(true);
        blankId.Record = createActivityRecord({ ID: '' });
        await blankId.loadLinks();
        expect(H.runViews).not.toHaveBeenCalled();

        const nonUuid = new ActivityLinksPanel(createCdrStub());
        nonUuid.Provider = createTypedProvider(true);
        nonUuid.Record = createActivityRecord({ ID: 'not-a-uuid' });
        await nonUuid.loadLinks();
        expect(H.runViews).not.toHaveBeenCalled();

        const noUser = new ActivityLinksPanel(createCdrStub());
        noUser.Provider = createTypedProvider(false);
        noUser.Record = createActivityRecord();
        await noUser.loadLinks();
        expect(H.runViews).not.toHaveBeenCalled();

        H.runViews.mockResolvedValueOnce([{ Success: false, ErrorMessage: 'RLS denied', Results: [] }]);
        const denied = new ActivityLinksPanel(createCdrStub());
        denied.Provider = createTypedProvider(true);
        denied.Record = createActivityRecord();
        await denied.loadLinks();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityLinksPanel.loadLinks');
        expect(denied.Links).toEqual([]);
        // A failed load is an error state, never "no participants" (#542 item 6).
        expect(denied.LoadError).toContain('RLS denied');

        H.logError.mockReset();
        H.runViews.mockRejectedValueOnce(new Error('Query timeout'));
        await denied.loadLinks();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('ActivityLinksPanel.loadLinks');
        expect(denied.IsLoading).toBe(false);
        expect(denied.LoadError).toBe('Query timeout');
    });
});

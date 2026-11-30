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
    MJCardComponent,
    MJIconComponent,
    MJRowComponent,
    MJRowContentDirective,
    MJRowLeadingDirective,
    MJSurfaceComponent,
} from '@memberjunction/ui-primitives-core/angular';
import { ComputeBadgeProps, ComputeRowProps, ComputeSurfaceProps } from '@memberjunction/ui-primitives-core/core';
import type { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';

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
import { CustomFormsModule } from '../custom-forms.module';
import { PersonIdentityComponent } from '../../components/identity-header/person-identity.component';
import { PersonHeaderPanel } from './person-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');
const LIB_ROOT = resolve(HERE, '..', '..');
const PERSON_ID = '33333333-4444-5555-6666-777777777771';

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

function createPersonRecord(overrides: Partial<mjBizAppsCommonPersonEntity> = {}): mjBizAppsCommonPersonEntity {
    const partial: Partial<mjBizAppsCommonPersonEntity> = {
        ID: PERSON_ID,
        IsSaved: true,
        FirstName: 'Ada',
        LastName: 'Lovelace',
        DisplayName: 'Ada Lovelace',
        PreferredName: 'Ada',
        CurrentJobTitle: 'VP Operations',
        Title: 'Director',
        CurrentOrganizationID: '44444444-5555-6666-7777-888888888881',
        CurrentOrganizationName: 'Northwind Dairy Holdings',
        PrimaryEmail: 'ada@northwind.example',
        Email: null,
        PrimaryAddressCity: 'Chicago',
        PrimaryAddressState: 'IL',
        PrimaryAddressCountry: 'US',
        Status: 'Active',
        SeniorityLevel: 'Executive',
        PrimaryJobFunction: 'Governance',
        ...overrides,
    };
    return partial as mjBizAppsCommonPersonEntity;
}

function createCdrStub(): ChangeDetectorRef {
    const stub: Partial<ChangeDetectorRef> = {
        markForCheck: vi.fn(),
        detectChanges: vi.fn(),
    };
    return stub as ChangeDetectorRef;
}

describe('PersonHeaderPanel & PersonIdentityComponent (ui-primitives-core migration)', () => {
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
        const reg = panelRegs.find((r) => r.SubClass === PersonHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:People:header');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: People');
        expect(meta?.slot).toBe('before-fields');
        expect(meta?.sortKey).toBe(100);
        expect(meta?.contributionKey).toBe('header');
        expect(meta?.replacesSectionKey).toBe('personalIdentity');

        const formReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseFormComponent,
            'MJ_BizApps_Common: People',
        );
        expect(formReg).toBeDefined();
    });

    it('composes MJSurfaceComponent, MJCardComponent, MJBadgeComponent, and MJRowComponent', async () => {
        await ɵresolveComponentResources((url) => {
            const filePath = RESOURCE_INDEX.get(basename(url));
            return Promise.resolve(new Response(filePath ? readFileSync(filePath, 'utf8') : ''));
        });

        const mod = (CustomFormsModule as ComponentClassWithMeta).ɵmod;
        expect(mod?.declarations ?? []).toContain(PersonHeaderPanel);
        expect(mod?.imports ?? []).toContain(MJSurfaceComponent);
        expect(mod?.imports ?? []).toContain(MJCardComponent);
        expect(mod?.imports ?? []).toContain(MJRowComponent);
        expect(mod?.imports ?? []).toContain(MJRowLeadingDirective);
        expect(mod?.imports ?? []).toContain(MJRowContentDirective);
        expect(mod?.imports ?? []).toContain(MJIconComponent);

        const cmp = (PersonIdentityComponent as ComponentClassWithMeta).ɵcmp;
        const deps = resolveDeps(cmp);
        expect(deps).toContain(MJCardComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJRowComponent);
        expect(deps).toContain(MJRowContentDirective);

        const surfaceProps = ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' });
        expect(surfaceProps.IsFrameless).toBe(true);
        const badgeProps = ComputeBadgeProps({ Tone: 'neutral', Variant: 'outline', Size: 'sm', Pill: true, Interactive: true });
        expect(badgeProps.IsInteractive).toBe(true);
        const rowProps = ComputeRowProps({ Density: 'sm', Tone: 'neutral' });
        expect(rowProps.SafeDensity).toBe('sm');
    });

    it('preserves summary field labels, order, and job function loading with CacheLocal false', async () => {
        const html = readFileSync(resolve(IDENTITY_DIR, 'person-identity.component.html'), 'utf8');
        expect(html).toContain('alt="{{ Record.DisplayName || \'\' }}"');
        expect(html).not.toMatch(/<img\b(?![^>]*\balt\s*=)[^>]*>/i);
        const expectedLabels = ['Title', 'Organization', 'Email', 'Location'];
        let lastIndex = -1;
        for (const label of expectedLabels) {
            const idx = html.indexOf(`class="biz-hero__stat-label">${label}</span>`);
            expect(idx, `Expected summary label "${label}"`).toBeGreaterThan(lastIndex);
            lastIndex = idx;
        }

        H.runView.mockResolvedValueOnce({
            Success: true,
            Results: [{ JobFunction: 'Governance' }, { JobFunction: 'Operations' }],
        });

        const comp = new PersonIdentityComponent(createCdrStub());
        comp.Provider = createTypedProvider(true);
        comp.Record = createPersonRecord();
        expect(comp.Initials).toBe('AL');
        expect(comp.DisplayTitle).toBe('VP Operations');
        expect(comp.LocationLine).toBe('Chicago, IL, US');
        expect(comp.PrimitiveStatusTone).toBe('success');

        await comp.ToggleAllFunctions();
        expect(H.runView).toHaveBeenCalledTimes(1);
        expect(H.runView.mock.calls[0]?.[0]).toMatchObject({
            EntityName: 'MJ_BizApps_Common: Person Job Functions',
            ResultType: 'simple',
            CacheLocal: false,
        });
        expect(comp.AllJobFunctions).toEqual(['Governance', 'Operations']);
    });

    it('performs zero RunView calls on absent/blank/non-UUID ID or missing CurrentUser and logs errors on failure', async () => {
        const blank = new PersonIdentityComponent(createCdrStub());
        blank.Provider = createTypedProvider(true);
        blank.Record = createPersonRecord({ ID: '   ' });
        await blank.ToggleAllFunctions();
        expect(H.runView).not.toHaveBeenCalled();

        const nonUuid = new PersonIdentityComponent(createCdrStub());
        nonUuid.Provider = createTypedProvider(true);
        nonUuid.Record = createPersonRecord({ ID: 'bad-id-123' });
        await nonUuid.ToggleAllFunctions();
        expect(H.runView).not.toHaveBeenCalled();

        const noUser = new PersonIdentityComponent(createCdrStub());
        noUser.Provider = createTypedProvider(false);
        noUser.Record = createPersonRecord();
        await noUser.ToggleAllFunctions();
        expect(H.runView).not.toHaveBeenCalled();

        H.runView.mockRejectedValueOnce(new Error('DB connection dropped'));
        const failing = new PersonIdentityComponent(createCdrStub());
        failing.Provider = createTypedProvider(true);
        failing.Record = createPersonRecord();
        await failing.ToggleAllFunctions();
        expect(H.logError).toHaveBeenCalled();
        expect(String(H.logError.mock.calls[0]?.[0])).toContain('PersonIdentity.ToggleAllFunctions');
        expect(failing.LoadingFunctions).toBe(false);
    });
});

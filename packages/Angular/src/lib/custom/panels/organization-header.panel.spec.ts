import '@angular/compiler';
import { ɵresolveComponentResources } from '@angular/core';
import { readFileSync, readdirSync } from 'node:fs';
import { basename, dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { beforeEach, describe, expect, it } from 'vitest';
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
import type { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';
import { LoadBizAppsCommonClient } from '../../../public-api';
import { CustomFormsModule } from '../custom-forms.module';
import { OrganizationIdentityComponent } from '../../components/identity-header/organization-identity.component';
import { OrganizationHeaderPanel } from './organization-header.panel';

const HERE = dirname(fileURLToPath(import.meta.url));
const IDENTITY_DIR = resolve(HERE, '..', '..', 'components', 'identity-header');
const LIB_ROOT = resolve(HERE, '..', '..');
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

function createOrgRecord(overrides: Partial<mjBizAppsCommonOrganizationEntity> = {}): mjBizAppsCommonOrganizationEntity {
    const partial: Partial<mjBizAppsCommonOrganizationEntity> = {
        ID: ORG_ID,
        IsSaved: true,
        Name: 'Northwind Dairy Holdings',
        LegalName: 'Northwind Dairy Holdings LLC',
        Status: 'Active',
        ParentID: '22222222-3333-4444-5555-666666666662',
        Parent: 'International Cheese Federation',
        Website: 'https://northwind.example',
        PrimaryEmail: 'ops@northwind.example',
        Email: null,
        PrimaryAddressCity: 'Madison',
        PrimaryAddressState: 'WI',
        PrimaryAddressCountry: 'US',
        ...overrides,
    };
    return partial as mjBizAppsCommonOrganizationEntity;
}

describe('OrganizationHeaderPanel & OrganizationIdentityComponent (ui-primitives-core migration)', () => {
    beforeEach(() => {
        LoadBizAppsCommonClient();
    });

    it('preserves ClassFactory BaseFormPanel slot/sortKey registration and BaseFormComponent retention', () => {
        const panelRegs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        const reg = panelRegs.find((r) => r.SubClass === OrganizationHeaderPanel);
        expect(reg).toBeDefined();
        expect(reg?.Key).toBe('form-panel:Organizations:header');

        const meta = reg?.Metadata as FormPanelRegistrationMetadata | undefined;
        expect(meta?.entity).toBe('MJ_BizApps_Common: Organizations');
        expect(meta?.slot).toBe('before-fields');
        expect(meta?.sortKey).toBe(100);
        expect(meta?.contributionKey).toBe('header');
        expect(meta?.replacesSectionKey).toBe('organizationIdentity');

        const formReg = MJGlobal.Instance.ClassFactory.GetRegistration(
            BaseFormComponent,
            'MJ_BizApps_Common: Organizations',
        );
        expect(formReg).toBeDefined();
    });

    it('composes MJSurfaceComponent, MJCardComponent, MJBadgeComponent, and MJRowComponent', async () => {
        await ɵresolveComponentResources((url) => {
            const filePath = RESOURCE_INDEX.get(basename(url));
            return Promise.resolve(new Response(filePath ? readFileSync(filePath, 'utf8') : ''));
        });

        const mod = (CustomFormsModule as ComponentClassWithMeta).ɵmod;
        expect(mod?.declarations ?? []).toContain(OrganizationHeaderPanel);
        expect(mod?.imports ?? []).toContain(MJSurfaceComponent);
        expect(mod?.imports ?? []).toContain(MJCardComponent);
        expect(mod?.imports ?? []).toContain(MJRowComponent);
        expect(mod?.imports ?? []).toContain(MJRowLeadingDirective);
        expect(mod?.imports ?? []).toContain(MJRowContentDirective);
        expect(mod?.imports ?? []).toContain(MJIconComponent);

        const cmp = (OrganizationIdentityComponent as ComponentClassWithMeta).ɵcmp;
        const deps = resolveDeps(cmp);
        expect(deps).toContain(MJCardComponent);
        expect(deps).toContain(MJBadgeComponent);
        expect(deps).toContain(MJBadgeIconDirective);
        expect(deps).toContain(MJRowComponent);
        expect(deps).toContain(MJRowContentDirective);

        const surfaceProps = ComputeSurfaceProps({ Level: 'bare', Frameless: true, Padding: 'none' });
        expect(surfaceProps.IsFrameless).toBe(true);
        const cardProps = ComputeCardProps({ Level: 'base', Elevation: 'md', Padding: 'md', Gap: 'sm' });
        expect(cardProps.SafeLevel).toBe('base');
        const badgeProps = ComputeBadgeProps({ Tone: 'success', Variant: 'subtle', Size: 'sm', Pill: true, Dot: true });
        expect(badgeProps.HasDot).toBe(true);
        const rowProps = ComputeRowProps({ Density: 'sm', Tone: 'neutral' });
        expect(rowProps.SafeDensity).toBe('sm');
    });

    it('preserves summary field labels, order, tones, initials, and empty-state safety', () => {
        const html = readFileSync(resolve(IDENTITY_DIR, 'organization-identity.component.html'), 'utf8');
        expect(html).toContain('alt="{{ Record.Name || \'\' }}"');
        expect(html).not.toMatch(/<img\b(?![^>]*\balt\s*=)[^>]*>/i);
        const expectedLabels = ['Parent Org', 'Website', 'Email', 'Location'];
        let lastIndex = -1;
        for (const label of expectedLabels) {
            const idx = html.indexOf(`class="biz-hero__stat-label">${label}</span>`);
            expect(idx, `Expected summary label "${label}"`).toBeGreaterThan(lastIndex);
            lastIndex = idx;
        }

        const comp = new OrganizationIdentityComponent();
        comp.Record = createOrgRecord();
        expect(comp.Initials).toBe('ND');
        expect(comp.LegalDiffers).toBe(true);
        expect(comp.LocationLine).toBe('Madison, WI, US');
        expect(comp.PrimitiveStatusTone).toBe('success');

        comp.Record = createOrgRecord({ Status: 'Dissolved' });
        expect(comp.PrimitiveStatusTone).toBe('warning');

        comp.Record = createOrgRecord({ Status: 'Inactive' });
        expect(comp.PrimitiveStatusTone).toBe('neutral');

        const panel = new OrganizationHeaderPanel();
        expect(panel.Record).toBeUndefined();
    });
});

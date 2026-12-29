import '@angular/compiler';
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormPanel, FormPanelRegistrationMetadata, ResolveFormContributions } from '@memberjunction/ng-base-forms';
import { OrganizationContactMethodsPanel } from '../organization-contact-methods.panel';
import { PersonContactMethodsPanel } from '../person-contact-methods.panel';
import { PersonJobFunctionsPanel } from '../person-job-functions.panel';

const here = dirname(fileURLToPath(import.meta.url));

function read(name: string): string {
    return readFileSync(resolve(here, '..', name), 'utf8');
}

/** Live template markup. Comments may name the variant they are warning against. */
function markup(name: string): string {
    return read(name).replace(/<!--[\s\S]*?-->/g, '');
}

function registration(subclass: new (...args: never[]) => BaseFormPanel): FormPanelRegistrationMetadata {
    const reg = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel).find((r) => r.SubClass === subclass);
    if (!reg) throw new Error(`${subclass.name} is not registered on BaseFormPanel`);
    return reg.Metadata as FormPanelRegistrationMetadata;
}

/**
 * Add/Edit on these widgets is gated on EditMode. The form shell hides the
 * related-entity panel variant for the whole edit session unless the panel contains
 * mj-join-grid, which none of these widgets do. Addresses already omit the variant
 * and stay editable; these panels follow that pattern.
 */
describe('edit-mode contact widgets stay visible', () => {
    it('person contact methods omit the related-entity variant and pass EditMode', () => {
        const html = markup('person-contact-methods.panel.html');
        expect(html).not.toContain('Variant="related-entity"');
        expect(html).toContain('[EditMode]="EditMode"');
        expect(html).toContain('SectionKey="contactMethods"');
        const meta = registration(PersonContactMethodsPanel);
        expect(meta.slot).toBe('after-related');
        expect(meta.contributionKey).toBeUndefined();
        expect(meta.relatedEntity).toBe('MJ_BizApps_Common: Contact Methods');
        expect(meta.relatedJoinField).toBe('PersonID');
    });

    it('organization contact methods omit the related-entity variant and pass EditMode', () => {
        const html = markup('organization-contact-methods.panel.html');
        expect(html).not.toContain('Variant="related-entity"');
        expect(html).toContain('[EditMode]="EditMode"');
        expect(html).toContain('[OrganizationID]="Record.ID"');
        const meta = registration(OrganizationContactMethodsPanel);
        expect(meta.slot).toBe('after-related');
        expect(meta.relatedJoinField).toBe('OrganizationID');
    });

    it('person job functions omit the related-entity variant and file under the visible section key', () => {
        const html = markup('person-job-functions.panel.html');
        expect(html).not.toContain('Variant="related-entity"');
        expect(html).toContain('[EditMode]="EditMode"');
        expect(html).toContain('SectionKey="personJobFunctions"');
        const meta = registration(PersonJobFunctionsPanel);
        expect(meta.contributionKey).toBe('personJobFunctions');
        expect(meta.sectionKey).toBe('personJobFunctions');
        expect(meta.slot).toBe('after-related');
    });

    it('still claims the People contact-methods relationship, so the stock grid stays hidden', () => {
        const result = ResolveFormContributions({
            EntityName: 'MJ_BizApps_Common: People',
            RelatedEntities: [{
                RelatedEntity: 'MJ_BizApps_Common: Contact Methods',
                RelatedEntityID: 'rel-contact-methods',
                RelatedEntityJoinField: 'PersonID',
                DisplayInForm: true,
            }],
            IsaChildEntityIDs: [],
            Registrations: [{
                Priority: 0,
                Metadata: registration(PersonContactMethodsPanel),
            }],
            BakedSectionKeys: ['mJBizAppsCommonContactMethods'],
            ShowRelatedEntities: true,
        });
        expect(result.StockGrids.filter((grid) => grid.RelatedEntity === 'MJ_BizApps_Common: Contact Methods')).toEqual([]);
        expect(result.HiddenBakedSectionKeys).toContain('mJBizAppsCommonContactMethods');
    });

    it('still claims the People job-functions relationship after the contribution key change', () => {
        const result = ResolveFormContributions({
            EntityName: 'MJ_BizApps_Common: People',
            RelatedEntities: [{
                RelatedEntity: 'MJ_BizApps_Common: Person Job Functions',
                RelatedEntityID: 'rel-job-functions',
                RelatedEntityJoinField: 'PersonID',
                DisplayInForm: true,
            }],
            IsaChildEntityIDs: [],
            Registrations: [{
                Priority: 0,
                Metadata: registration(PersonJobFunctionsPanel),
            }],
            BakedSectionKeys: ['mJBizAppsCommonPersonJobFunctions'],
            ShowRelatedEntities: true,
        });
        expect(result.StockGrids.filter((grid) => grid.RelatedEntity === 'MJ_BizApps_Common: Person Job Functions')).toEqual([]);
        expect(result.HiddenBakedSectionKeys).toContain('mJBizAppsCommonPersonJobFunctions');
    });
});

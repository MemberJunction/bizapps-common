import '@angular/compiler';
import { describe, expect, it } from 'vitest';
import '../../../public-api';
import { MJGlobal } from '@memberjunction/global';
import { BaseFormPanel } from '@memberjunction/ng-base-forms';
import { ActivityContentPanel } from './activity-content.panel';
import { ActivityFilesPanel } from './activity-files.panel';
import { ActivityHeaderPanel } from './activity-header.panel';
import { ActivityHierarchyPanel } from './activity-hierarchy.panel';
import { ActivityLinksPanel } from './activity-links.panel';
import { ActivityTypeHierarchyPanel } from './activity-type-hierarchy.panel';
import { CompanySenderIdentitiesPanel } from './company-sender-identities.panel';
import { OrganizationAddressesPanel } from './organization-addresses.panel';
import { OrganizationContactMethodsPanel } from './organization-contact-methods.panel';
import { OrganizationHeaderPanel } from './organization-header.panel';
import { OrganizationHierarchyPanel } from './organization-hierarchy.panel';
import { OrganizationRelationshipsPanel } from './organization-relationships.panel';
import { OrganizationStaffPanel } from './organization-staff.panel';
import { PersonAddressesPanel } from './person-addresses.panel';
import { PersonContactMethodsPanel } from './person-contact-methods.panel';
import { PersonHeaderPanel } from './person-header.panel';
import { PersonJobFunctionsPanel } from './person-job-functions.panel';
import { PersonRelationshipsPanel } from './person-relationships.panel';

describe('BaseFormPanel ClassFactory registrations for Common panels', () => {
    const migratedReadOnlyPanels = [
        { cls: ActivityHeaderPanel, key: 'form-panel:Activities:header', slot: 'before-fields', sortKey: 100 },
        { cls: OrganizationHeaderPanel, key: 'form-panel:Organizations:header', slot: 'before-fields', sortKey: 100 },
        { cls: PersonHeaderPanel, key: 'form-panel:People:header', slot: 'before-fields', sortKey: 100 },
        { cls: ActivityContentPanel, key: 'form-panel:Activities:content', slot: 'after-fields', sortKey: 150 },
        { cls: ActivityLinksPanel, key: 'form-panel:Activities:links', slot: 'after-fields', sortKey: 80 },
        { cls: ActivityFilesPanel, key: 'form-panel:Activities:files', slot: 'after-fields', sortKey: 70 },
        { cls: OrganizationStaffPanel, key: 'form-panel:Organizations:staff', slot: 'after-fields', sortKey: 80 },
    ] as const;

    const interactiveUnmodifiedPanels = [
        { cls: ActivityHierarchyPanel, key: 'form-panel:Activities:hierarchy' },
        { cls: ActivityTypeHierarchyPanel, key: 'form-panel:ActivityTypes:hierarchy' },
        { cls: OrganizationHierarchyPanel, key: 'form-panel:Organizations:related:Organizations' },
        { cls: OrganizationAddressesPanel, key: 'form-panel:Organizations:addresses' },
        { cls: OrganizationContactMethodsPanel, key: 'form-panel:Organizations:related:ContactMethods' },
        { cls: OrganizationRelationshipsPanel, key: 'form-panel:Organizations:relationships' },
        { cls: CompanySenderIdentitiesPanel, key: 'form-panel:Companies:sender-identities' },
        { cls: PersonAddressesPanel, key: 'form-panel:People:addresses' },
        { cls: PersonContactMethodsPanel, key: 'form-panel:People:related:ContactMethods' },
        { cls: PersonJobFunctionsPanel, key: 'form-panel:People:job-functions' },
        { cls: PersonRelationshipsPanel, key: 'form-panel:People:relationships' },
    ] as const;

    it('resolves all 7 migrated read-only BaseFormPanel subclasses with exact slot and sortKey metadata', () => {
        const regs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        expect(migratedReadOnlyPanels.length).toBeLessThanOrEqual(8);

        for (const expected of migratedReadOnlyPanels) {
            const match = regs.find((r) => r.SubClass === expected.cls);
            expect(match, `Missing registration for ${expected.cls.name}`).toBeDefined();
            expect(match?.Key).toBe(expected.key);
            const meta = match?.Metadata as Record<string, string | number> | undefined;
            expect(meta?.['slot']).toBe(expected.slot);
            expect(meta?.['sortKey']).toBe(expected.sortKey);
        }
    });

    it('retains all 11 unmodified interactive BaseFormPanel registrations', () => {
        const regs = MJGlobal.Instance.ClassFactory.GetAllRegistrations(BaseFormPanel);
        for (const expected of interactiveUnmodifiedPanels) {
            const match = regs.find((r) => r.SubClass === expected.cls);
            expect(match, `Missing registration for ${expected.cls.name}`).toBeDefined();
            expect(match?.Key).toBe(expected.key);
        }
    });
});

import { Component } from '@angular/core';
import { RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel } from '@memberjunction/ng-base-forms';
import { mjBizAppsCommonOrganizationEntity } from '@mj-biz-apps/common-entities';
/**
 * Organization form hero. Last-wins identity is `header`.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:Organizations:header',
    metadata: {
        entity: 'MJ_BizApps_Common: Organizations',
        slot: 'before-fields',
        sortKey: 100,
        contributionKey: 'header',
        replacesSectionKey: 'organizationIdentity',
    },
})
@Component({
    standalone: false,
    selector: 'bizapps-organization-header-panel',
    template: `
        <mj-surface Level="bare" [Frameless]="true" Padding="none">
            @if (Record) {
                <bizapps-organization-identity
                    [Record]="Record"
                    [EditMode]="EditMode"
                    [FormContext]="FormContext"
                    (Navigate)="FormComponent.OnFormNavigate($event)">
                </bizapps-organization-identity>
            } @else {
                <mj-card Level="sunken" Elevation="none" Padding="sm" Gap="none">
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent>No organization record loaded.</span>
                    </mj-row>
                </mj-card>
            }
        </mj-surface>
    `,
})
export class OrganizationHeaderPanel extends BaseFormPanel<mjBizAppsCommonOrganizationEntity> {}

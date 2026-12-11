import { Component } from '@angular/core';
import { RegisterClassEx } from '@memberjunction/global';
import { BaseFormPanel } from '@memberjunction/ng-base-forms';
import { mjBizAppsCommonPersonEntity } from '@mj-biz-apps/common-entities';
/**
 * People form hero. Last-wins identity is `header` so a vertical (Orders)
 * can replace this panel and still compose {@link PersonIdentityComponent}.
 */
@RegisterClassEx(BaseFormPanel, {
    key: 'form-panel:People:header',
    metadata: {
        entity: 'MJ_BizApps_Common: People',
        slot: 'before-fields',
        sortKey: 100,
        contributionKey: 'header',
        replacesSectionKey: 'personalIdentity',
    },
})
@Component({
    standalone: false,
    selector: 'bizapps-person-header-panel',
    template: `
        <mj-surface Level="bare" [Frameless]="true" Padding="none">
            @if (Record) {
                <bizapps-person-identity
                    [Record]="Record"
                    [EditMode]="EditMode"
                    [FormContext]="FormContext"
                    [Provider]="FormComponent.ProviderToUse"
                    (Navigate)="FormComponent.OnFormNavigate($event)">
                </bizapps-person-identity>
            } @else {
                <mj-card Level="sunken" Elevation="none" Padding="sm" Gap="none">
                    <mj-row Density="sm" Tone="neutral">
                        <span mjRowLeading aria-hidden="true">
                            <mj-icon Name="info" Size="sm" Tone="neutral" [Decorative]="true" />
                        </span>
                        <span mjRowContent>No person record loaded.</span>
                    </mj-row>
                </mj-card>
            }
        </mj-surface>
    `,
})
export class PersonHeaderPanel extends BaseFormPanel<mjBizAppsCommonPersonEntity> {}

import { Component } from '@angular/core';
import { mjBizAppsCommonExternalIdentityTypeEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: External Identity Types') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonexternalidentitytype-form',
    templateUrl: './mjbizappscommonexternalidentitytype.form.component.html'
})
export class mjBizAppsCommonExternalIdentityTypeFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonExternalIdentityTypeEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonExternalIdentities', sectionName: 'External Identities', isExpanded: false }
        ]);
    }
}


import { Component } from '@angular/core';
import { mjBizAppsCommonExternalIdentityEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: External Identities') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonexternalidentity-form',
    templateUrl: './mjbizappscommonexternalidentity.form.component.html'
})
export class mjBizAppsCommonExternalIdentityFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonExternalIdentityEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonPersonPositionChangeEvents', sectionName: 'Person Position Change Events', isExpanded: false }
        ]);
    }
}


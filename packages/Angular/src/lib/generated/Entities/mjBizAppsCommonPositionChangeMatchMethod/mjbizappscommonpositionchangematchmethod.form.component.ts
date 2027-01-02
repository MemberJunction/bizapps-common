import { Component } from '@angular/core';
import { mjBizAppsCommonPositionChangeMatchMethodEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Position Change Match Methods') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonpositionchangematchmethod-form',
    templateUrl: './mjbizappscommonpositionchangematchmethod.form.component.html'
})
export class mjBizAppsCommonPositionChangeMatchMethodFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonPositionChangeMatchMethodEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonPersonPositionChangeEvents', sectionName: 'Person Position Change Events', isExpanded: false }
        ]);
    }
}


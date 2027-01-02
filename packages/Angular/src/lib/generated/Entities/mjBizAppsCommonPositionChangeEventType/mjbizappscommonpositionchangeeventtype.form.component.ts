import { Component } from '@angular/core';
import { mjBizAppsCommonPositionChangeEventTypeEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Position Change Event Types') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonpositionchangeeventtype-form',
    templateUrl: './mjbizappscommonpositionchangeeventtype.form.component.html'
})
export class mjBizAppsCommonPositionChangeEventTypeFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonPositionChangeEventTypeEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonPersonPositionChangeEvents', sectionName: 'Person Position Change Events', isExpanded: false }
        ]);
    }
}


import { Component } from '@angular/core';
import { mjBizAppsCommonPersonPositionChangeEventEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Person Position Change Events') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonpersonpositionchangeevent-form',
    templateUrl: './mjbizappscommonpersonpositionchangeevent.form.component.html'
})
export class mjBizAppsCommonPersonPositionChangeEventFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonPersonPositionChangeEventEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true }
        ]);
    }
}


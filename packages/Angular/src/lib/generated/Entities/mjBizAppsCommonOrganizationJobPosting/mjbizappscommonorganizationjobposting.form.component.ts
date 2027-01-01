import { Component } from '@angular/core';
import { mjBizAppsCommonOrganizationJobPostingEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Organization Job Postings') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonorganizationjobposting-form',
    templateUrl: './mjbizappscommonorganizationjobposting.form.component.html'
})
export class mjBizAppsCommonOrganizationJobPostingFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonOrganizationJobPostingEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonOrganizationJobPostings', sectionName: 'Organization Job Postings', isExpanded: false }
        ]);
    }
}


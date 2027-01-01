import { Component } from '@angular/core';
import { mjBizAppsCommonOrganizationJobCrawlRunEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Organization Job Crawl Runs') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonorganizationjobcrawlrun-form',
    templateUrl: './mjbizappscommonorganizationjobcrawlrun.form.component.html'
})
export class mjBizAppsCommonOrganizationJobCrawlRunFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonOrganizationJobCrawlRunEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true }
        ]);
    }
}


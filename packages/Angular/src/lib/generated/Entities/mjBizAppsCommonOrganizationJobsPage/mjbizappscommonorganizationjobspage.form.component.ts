import { Component } from '@angular/core';
import { mjBizAppsCommonOrganizationJobsPageEntity } from '@mj-biz-apps/common-entities';
import { RegisterClass } from '@memberjunction/global';
import { BaseFormComponent } from '@memberjunction/ng-base-forms';
import {  } from "@memberjunction/ng-entity-viewer"

@RegisterClass(BaseFormComponent, 'MJ_BizApps_Common: Organization Jobs Pages') // Tell MemberJunction about this class
@Component({
    standalone: false,
    selector: 'gen-mjbizappscommonorganizationjobspage-form',
    templateUrl: './mjbizappscommonorganizationjobspage.form.component.html'
})
export class mjBizAppsCommonOrganizationJobsPageFormComponent extends BaseFormComponent {
    public record!: mjBizAppsCommonOrganizationJobsPageEntity;

    override async ngOnInit() {
        await super.ngOnInit();
        this.initSections([
            { sectionKey: 'details', sectionName: 'Details', isExpanded: true },
            { sectionKey: 'mJBizAppsCommonOrganizationJobPostings', sectionName: 'Organization Job Postings', isExpanded: false },
            { sectionKey: 'mJBizAppsCommonOrganizationJobCrawlRuns', sectionName: 'Organization Job Crawl Runs', isExpanded: false }
        ]);
    }
}


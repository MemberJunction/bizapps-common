/**********************************************************************************
* GENERATED FILE - This file is automatically managed by the MJ CodeGen tool, 
* 
* DO NOT MODIFY THIS FILE - any changes you make will be wiped out the next time the file is
* generated
* 
**********************************************************************************/
import { NgModule } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';

// MemberJunction Imports
import { BaseFormsModule } from '@memberjunction/ng-base-forms';
import { EntityViewerModule } from '@memberjunction/ng-entity-viewer';
import { LinkDirectivesModule } from '@memberjunction/ng-link-directives';

// Import Generated Components
import { mjBizAppsCommonActivityFileFormComponent } from "./Entities/mjBizAppsCommonActivityFile/mjbizappscommonactivityfile.form.component";
import { mjBizAppsCommonActivityFormComponent } from "./Entities/mjBizAppsCommonActivity/mjbizappscommonactivity.form.component";
import { mjBizAppsCommonActivityLinkFormComponent } from "./Entities/mjBizAppsCommonActivityLink/mjbizappscommonactivitylink.form.component";
import { mjBizAppsCommonActivitySyncConnectionFormComponent } from "./Entities/mjBizAppsCommonActivitySyncConnection/mjbizappscommonactivitysyncconnection.form.component";
import { mjBizAppsCommonActivitySyncConnectionRuleSetFormComponent } from "./Entities/mjBizAppsCommonActivitySyncConnectionRuleSet/mjbizappscommonactivitysyncconnectionruleset.form.component";
import { mjBizAppsCommonActivitySyncExclusionFormComponent } from "./Entities/mjBizAppsCommonActivitySyncExclusion/mjbizappscommonactivitysyncexclusion.form.component";
import { mjBizAppsCommonActivitySyncExtensionFormComponent } from "./Entities/mjBizAppsCommonActivitySyncExtension/mjbizappscommonactivitysyncextension.form.component";
import { mjBizAppsCommonActivitySyncProviderTypeFormComponent } from "./Entities/mjBizAppsCommonActivitySyncProviderType/mjbizappscommonactivitysyncprovidertype.form.component";
import { mjBizAppsCommonActivitySyncRuleFormComponent } from "./Entities/mjBizAppsCommonActivitySyncRule/mjbizappscommonactivitysyncrule.form.component";
import { mjBizAppsCommonActivitySyncRuleSetFormComponent } from "./Entities/mjBizAppsCommonActivitySyncRuleSet/mjbizappscommonactivitysyncruleset.form.component";
import { mjBizAppsCommonActivitySyncRunDetailFormComponent } from "./Entities/mjBizAppsCommonActivitySyncRunDetail/mjbizappscommonactivitysyncrundetail.form.component";
import { mjBizAppsCommonActivitySyncRunFormComponent } from "./Entities/mjBizAppsCommonActivitySyncRun/mjbizappscommonactivitysyncrun.form.component";
import { mjBizAppsCommonActivityTypeFormComponent } from "./Entities/mjBizAppsCommonActivityType/mjbizappscommonactivitytype.form.component";
import { mjBizAppsCommonAddressFormComponent } from "./Entities/mjBizAppsCommonAddress/mjbizappscommonaddress.form.component";
import { mjBizAppsCommonAddressLinkFormComponent } from "./Entities/mjBizAppsCommonAddressLink/mjbizappscommonaddresslink.form.component";
import { mjBizAppsCommonAddressTypeFormComponent } from "./Entities/mjBizAppsCommonAddressType/mjbizappscommonaddresstype.form.component";
import { mjBizAppsCommonCompanySenderIdentityFormComponent } from "./Entities/mjBizAppsCommonCompanySenderIdentity/mjbizappscommoncompanysenderidentity.form.component";
import { mjBizAppsCommonConsentPurposeFormComponent } from "./Entities/mjBizAppsCommonConsentPurpose/mjbizappscommonconsentpurpose.form.component";
import { mjBizAppsCommonContactMethodConsentFormComponent } from "./Entities/mjBizAppsCommonContactMethodConsent/mjbizappscommoncontactmethodconsent.form.component";
import { mjBizAppsCommonContactMethodConsentHistoryFormComponent } from "./Entities/mjBizAppsCommonContactMethodConsentHistory/mjbizappscommoncontactmethodconsenthistory.form.component";
import { mjBizAppsCommonContactMethodFormComponent } from "./Entities/mjBizAppsCommonContactMethod/mjbizappscommoncontactmethod.form.component";
import { mjBizAppsCommonContactTypeFormComponent } from "./Entities/mjBizAppsCommonContactType/mjbizappscommoncontacttype.form.component";
import { mjBizAppsCommonExternalIdentityFormComponent } from "./Entities/mjBizAppsCommonExternalIdentity/mjbizappscommonexternalidentity.form.component";
import { mjBizAppsCommonExternalIdentityTypeFormComponent } from "./Entities/mjBizAppsCommonExternalIdentityType/mjbizappscommonexternalidentitytype.form.component";
import { mjBizAppsCommonJobFunctionFormComponent } from "./Entities/mjBizAppsCommonJobFunction/mjbizappscommonjobfunction.form.component";
import { mjBizAppsCommonOrganizationFormComponent } from "./Entities/mjBizAppsCommonOrganization/mjbizappscommonorganization.form.component";
import { mjBizAppsCommonOrganizationJobCrawlRunFormComponent } from "./Entities/mjBizAppsCommonOrganizationJobCrawlRun/mjbizappscommonorganizationjobcrawlrun.form.component";
import { mjBizAppsCommonOrganizationJobPostingFormComponent } from "./Entities/mjBizAppsCommonOrganizationJobPosting/mjbizappscommonorganizationjobposting.form.component";
import { mjBizAppsCommonOrganizationJobsPageFormComponent } from "./Entities/mjBizAppsCommonOrganizationJobsPage/mjbizappscommonorganizationjobspage.form.component";
import { mjBizAppsCommonOrganizationTypeFormComponent } from "./Entities/mjBizAppsCommonOrganizationType/mjbizappscommonorganizationtype.form.component";
import { mjBizAppsCommonPersonFormComponent } from "./Entities/mjBizAppsCommonPerson/mjbizappscommonperson.form.component";
import { mjBizAppsCommonPersonJobFunctionFormComponent } from "./Entities/mjBizAppsCommonPersonJobFunction/mjbizappscommonpersonjobfunction.form.component";
import { mjBizAppsCommonPersonPositionChangeEventFormComponent } from "./Entities/mjBizAppsCommonPersonPositionChangeEvent/mjbizappscommonpersonpositionchangeevent.form.component";
import { mjBizAppsCommonPositionChangeEventTypeFormComponent } from "./Entities/mjBizAppsCommonPositionChangeEventType/mjbizappscommonpositionchangeeventtype.form.component";
import { mjBizAppsCommonPositionChangeMatchMethodFormComponent } from "./Entities/mjBizAppsCommonPositionChangeMatchMethod/mjbizappscommonpositionchangematchmethod.form.component";
import { mjBizAppsCommonRelationshipFormComponent } from "./Entities/mjBizAppsCommonRelationship/mjbizappscommonrelationship.form.component";
import { mjBizAppsCommonRelationshipTypeFormComponent } from "./Entities/mjBizAppsCommonRelationshipType/mjbizappscommonrelationshiptype.form.component";
import { mjBizAppsCommonSeniorityLevelFormComponent } from "./Entities/mjBizAppsCommonSeniorityLevel/mjbizappscommonsenioritylevel.form.component";
   

@NgModule({
declarations: [
    mjBizAppsCommonActivityTypeFormComponent,
    mjBizAppsCommonExternalIdentityFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_0 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncExclusionFormComponent,
    mjBizAppsCommonActivitySyncRunDetailFormComponent,
    mjBizAppsCommonSeniorityLevelFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_1 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonAddressFormComponent,
    mjBizAppsCommonCompanySenderIdentityFormComponent,
    mjBizAppsCommonPersonJobFunctionFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_3 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivityLinkFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_4 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonJobFunctionFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_6 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivityFormComponent,
    mjBizAppsCommonExternalIdentityTypeFormComponent,
    mjBizAppsCommonPersonFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_8 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncExtensionFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_10 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncConnectionFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_13 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonContactMethodConsentHistoryFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_14 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonContactMethodFormComponent,
    mjBizAppsCommonPositionChangeEventTypeFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_16 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncProviderTypeFormComponent,
    mjBizAppsCommonActivitySyncRunFormComponent,
    mjBizAppsCommonOrganizationTypeFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_18 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonAddressTypeFormComponent,
    mjBizAppsCommonConsentPurposeFormComponent,
    mjBizAppsCommonContactTypeFormComponent,
    mjBizAppsCommonOrganizationJobPostingFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_19 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonOrganizationJobCrawlRunFormComponent,
    mjBizAppsCommonRelationshipFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_21 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncConnectionRuleSetFormComponent,
    mjBizAppsCommonActivitySyncRuleFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_23 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonContactMethodConsentFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_24 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonPersonPositionChangeEventFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_25 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonOrganizationFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_26 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonAddressLinkFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_27 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonPositionChangeMatchMethodFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_28 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonRelationshipTypeFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_29 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivityFileFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_30 { }
    


@NgModule({
declarations: [
    mjBizAppsCommonActivitySyncRuleSetFormComponent,
    mjBizAppsCommonOrganizationJobsPageFormComponent
],
imports: [
    CommonModule,
    FormsModule,
    BaseFormsModule,
    EntityViewerModule,
    LinkDirectivesModule
],
exports: [
]
})
export class GeneratedForms_SubModule_31 { }
    


@NgModule({
declarations: [
],
imports: [
    GeneratedForms_SubModule_0,
    GeneratedForms_SubModule_1,
    GeneratedForms_SubModule_3,
    GeneratedForms_SubModule_4,
    GeneratedForms_SubModule_6,
    GeneratedForms_SubModule_8,
    GeneratedForms_SubModule_10,
    GeneratedForms_SubModule_13,
    GeneratedForms_SubModule_14,
    GeneratedForms_SubModule_16,
    GeneratedForms_SubModule_18,
    GeneratedForms_SubModule_19,
    GeneratedForms_SubModule_21,
    GeneratedForms_SubModule_23,
    GeneratedForms_SubModule_24,
    GeneratedForms_SubModule_25,
    GeneratedForms_SubModule_26,
    GeneratedForms_SubModule_27,
    GeneratedForms_SubModule_28,
    GeneratedForms_SubModule_29,
    GeneratedForms_SubModule_30,
    GeneratedForms_SubModule_31
]
})
export class GeneratedFormsModule { }
    
// Note: LoadXXXGeneratedForms() functions have been removed. Tree-shaking prevention
// is now handled by the pre-built class registration manifest system.
// See packages/CodeGenLib/CLASS_MANIFEST_GUIDE.md for details.
    
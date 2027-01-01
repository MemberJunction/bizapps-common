/********************************************************************************
* ALL ENTITIES - TypeGraphQL Type Class Definition - AUTO GENERATED FILE
* Generated Entities and Resolvers for Server
*
*   >>> DO NOT MODIFY THIS FILE!!!!!!!!!!!!
*   >>> YOUR CHANGES WILL BE OVERWRITTEN
*   >>> THE NEXT TIME THIS FILE IS GENERATED
*
**********************************************************************************/
import { Arg, Ctx, Int, Resolver, Field, Float, ObjectType, InputType, Mutation,
            PubSub, PubSubEngine, ResolverBase,
            AppContext, KeyValuePairInput, DeleteOptionsInput, GraphQLTimestamp as Timestamp,
            GetReadWriteProvider, RestoreContextInput } from '@memberjunction/server';
import { CompositeKey } from '@memberjunction/core'

import { MaxLength } from 'class-validator';
import * as mj_core_schema_server_object_types from '@memberjunction/server'


import { mjBizAppsCommonActivityEntity, mjBizAppsCommonActivityFileEntity, mjBizAppsCommonActivityLinkEntity, mjBizAppsCommonActivitySyncConnectionRuleSetEntity, mjBizAppsCommonActivitySyncConnectionEntity, mjBizAppsCommonActivitySyncExclusionEntity, mjBizAppsCommonActivitySyncExtensionEntity, mjBizAppsCommonActivitySyncProviderTypeEntity, mjBizAppsCommonActivitySyncRuleSetEntity, mjBizAppsCommonActivitySyncRuleEntity, mjBizAppsCommonActivitySyncRunDetailEntity, mjBizAppsCommonActivitySyncRunEntity, mjBizAppsCommonActivityTypeEntity, mjBizAppsCommonAddressLinkEntity, mjBizAppsCommonAddressTypeEntity, mjBizAppsCommonAddressEntity, mjBizAppsCommonCompanySenderIdentityEntity, mjBizAppsCommonConsentPurposeEntity, mjBizAppsCommonContactMethodConsentHistoryEntity, mjBizAppsCommonContactMethodConsentEntity, mjBizAppsCommonContactMethodEntity, mjBizAppsCommonContactTypeEntity, mjBizAppsCommonExternalIdentityEntity, mjBizAppsCommonExternalIdentityTypeEntity, mjBizAppsCommonJobFunctionEntity, mjBizAppsCommonOrganizationJobCrawlRunEntity, mjBizAppsCommonOrganizationJobPostingEntity, mjBizAppsCommonOrganizationJobsPageEntity, mjBizAppsCommonOrganizationTypeEntity, mjBizAppsCommonOrganizationEntity, mjBizAppsCommonPersonEntity, mjBizAppsCommonPersonJobFunctionEntity, mjBizAppsCommonPersonPositionChangeEventEntity, mjBizAppsCommonPositionChangeEventTypeEntity, mjBizAppsCommonPositionChangeMatchMethodEntity, mjBizAppsCommonRelationshipTypeEntity, mjBizAppsCommonRelationshipEntity, mjBizAppsCommonSeniorityLevelEntity } from '@mj-biz-apps/common-entities';
    

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activities
//****************************************************************************
@ObjectType({ description: "One interaction that happened between people, about records. Timeline card — not a blob store, not a task, not field-level audit. Duration is derived from StartedAt/EndedAt." })
export class mjBizAppsCommonActivity_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivityTypeID?: string;
        
    @Field({nullable: true, description: "Sort key for every timeline. Instant events use the date/time of the event."}) 
    StartedAt?: Date;
        
    @Field({nullable: true, description: "End of a meeting/call. Leave null for a point-in-time log. Must be >= StartedAt when set. Duration is derived; do not store it."}) 
    EndedAt?: Date;
        
    @Field({nullable: true, description: "Subject / one-line card title (e.g. Called Jane about renewal)."}) 
    @MaxLength(500)
    Title?: string;
        
    @Field({nullable: true, description: "Notes or a short excerpt. Not the full email body — that lives on an ActivityFile of Kind Body."}) 
    Description?: string;
        
    @Field({nullable: true, description: "Inbound, Outbound, or Internal. Channel lives on ActivityType; direction lives here so inbound email is a filter, not a type explosion."}) 
    @MaxLength(20)
    Direction?: string;
        
    @Field({nullable: true, description: "Logged (default for a past event), Scheduled, Completed, Cancelled, or Failed."}) 
    @MaxLength(20)
    Status?: string;
        
    @Field({nullable: true, description: "Optional disposition: Connected, LeftVoicemail, NoAnswer, NoShow, Bounced, Interested, NotInterested. A filter, not a type."}) 
    @MaxLength(40)
    Outcome?: string;
        
    @Field({nullable: true, description: "Internal (anyone who can read a Regarding record) or Private (LoggedByUserID only, until a PermissionEngine domain exists). Manual default is Internal; synced mail should default Private in the engine."}) 
    @MaxLength(20)
    Visibility?: string;
        
    @Field({nullable: true, description: "How the row was written: Manual, System, or Integration."}) 
    @MaxLength(20)
    Source?: string;
        
    @Field({nullable: true, description: "Provider name for idempotent sync (Microsoft365, Gmail, Zoom). Required when ExternalID is set."}) 
    @MaxLength(80)
    SourceSystem?: string;
        
    @Field({nullable: true, description: "Provider message/event id. Unique with SourceSystem where set — never dedup by subject."}) 
    @MaxLength(400)
    ExternalID?: string;
        
    @Field({nullable: true, description: "Email or calendar thread id used to group replies."}) 
    @MaxLength(400)
    ExternalThreadID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ParentActivityID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    LoggedByUserID?: string;
        
    @Field({nullable: true, description: "Meeting place as text. Optional AddressID is the structured location."}) 
    @MaxLength(500)
    Location?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    AddressID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncConnectionID?: string;
        
    @Field({nullable: true, description: "JSON extras that are not query predicates: MessageID, InReplyTo, MeetingURL, Mailbox, Folder, CalendarEventID. See ActivityDetails."}) 
    Details?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => Float, {nullable: true, description: "Derived sentiment score for this activity, bounded between -1.000 (most negative) and +1.000 (most positive). Populated by the Activity Tagging and Sentiment feature pipeline."}) 
    SentimentScore?: number;
        
    @Field({nullable: true, description: "Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc."}) 
    @MaxLength(36)
    ArtifactID?: string;
        
    @Field(() => Boolean, {nullable: true, description: "True when an inbound synced message was classified as an automated reply (such as an out-of-office or vacation response). Defaults to false."}) 
    IsAutoReply?: boolean;
        
    @Field({nullable: true, description: "Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities."}) 
    @MaxLength(255)
    ICalUID?: string;
        
    @Field(() => Float, {nullable: true, description: "Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline."}) 
    MeaningfulnessScore?: number;
        
    @Field({nullable: true, description: "UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored."}) 
    MeaningfulnessScoredAt?: Date;
        
    @Field({nullable: true, description: "Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. \"Project meeting with 4 participants\" or \"Automated scheduling confirmation\"). Must never copy private message bodies, email addresses, or personal data."}) 
    @MaxLength(250)
    MeaningfulnessReason?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ActivityType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    ParentActivity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    LoggedByUser?: string;
        
    @Field({nullable: true}) 
    @MaxLength(400)
    Address?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncConnection?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Artifact?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RootParentActivityID?: string;
        
    @Field(() => Int, {nullable: true}) 
    ParentActivityIDDepth?: number;
        
    @Field({nullable: true}) 
    ParentActivityIDPath?: string;
        
    @Field(() => Boolean, {nullable: true}) 
    ParentActivityIDIsLeaf?: boolean;
        
    @Field(() => Int, {nullable: true}) 
    ParentActivityIDChildCount?: number;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activities
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivityInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivityTypeID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    EndedAt: Date | null;

    @Field({ nullable: true })
    Title?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    Direction?: string;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Outcome: string | null;

    @Field({ nullable: true })
    Visibility?: string;

    @Field({ nullable: true })
    Source?: string;

    @Field({ nullable: true })
    SourceSystem: string | null;

    @Field({ nullable: true })
    ExternalID: string | null;

    @Field({ nullable: true })
    ExternalThreadID: string | null;

    @Field({ nullable: true })
    ParentActivityID: string | null;

    @Field({ nullable: true })
    LoggedByUserID?: string;

    @Field({ nullable: true })
    Location: string | null;

    @Field({ nullable: true })
    AddressID: string | null;

    @Field({ nullable: true })
    ActivitySyncConnectionID: string | null;

    @Field({ nullable: true })
    Details: string | null;

    @Field(() => Float, { nullable: true })
    SentimentScore: number | null;

    @Field({ nullable: true })
    ArtifactID: string | null;

    @Field(() => Boolean, { nullable: true })
    IsAutoReply?: boolean;

    @Field({ nullable: true })
    ICalUID: string | null;

    @Field(() => Float, { nullable: true })
    MeaningfulnessScore: number | null;

    @Field({ nullable: true })
    MeaningfulnessScoredAt: Date | null;

    @Field({ nullable: true })
    MeaningfulnessReason: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activities
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivityInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivityTypeID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    EndedAt?: Date | null;

    @Field({ nullable: true })
    Title?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    Direction?: string;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Outcome?: string | null;

    @Field({ nullable: true })
    Visibility?: string;

    @Field({ nullable: true })
    Source?: string;

    @Field({ nullable: true })
    SourceSystem?: string | null;

    @Field({ nullable: true })
    ExternalID?: string | null;

    @Field({ nullable: true })
    ExternalThreadID?: string | null;

    @Field({ nullable: true })
    ParentActivityID?: string | null;

    @Field({ nullable: true })
    LoggedByUserID?: string;

    @Field({ nullable: true })
    Location?: string | null;

    @Field({ nullable: true })
    AddressID?: string | null;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string | null;

    @Field({ nullable: true })
    Details?: string | null;

    @Field(() => Float, { nullable: true })
    SentimentScore?: number | null;

    @Field({ nullable: true })
    ArtifactID?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsAutoReply?: boolean;

    @Field({ nullable: true })
    ICalUID?: string | null;

    @Field(() => Float, { nullable: true })
    MeaningfulnessScore?: number | null;

    @Field({ nullable: true })
    MeaningfulnessScoredAt?: Date | null;

    @Field({ nullable: true })
    MeaningfulnessReason?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activities
//****************************************************************************
@Resolver(mjBizAppsCommonActivity_)
export class mjBizAppsCommonActivityResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivity_)
    async CreatemjBizAppsCommonActivity(
        @Arg('input', () => CreatemjBizAppsCommonActivityInput) input: CreatemjBizAppsCommonActivityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activities', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivity_)
    async UpdatemjBizAppsCommonActivity(
        @Arg('input', () => UpdatemjBizAppsCommonActivityInput) input: UpdatemjBizAppsCommonActivityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activities', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivity_)
    async DeletemjBizAppsCommonActivity(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activities', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Files
//****************************************************************************
@ObjectType({ description: "Join from an Activity to an MJ File. Kind Body is the full MIME/HTML (at most one per activity); Attachment and Ics are extras. Deleting the activity drops the join, not the File." })
export class mjBizAppsCommonActivityFile_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivityID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    FileID?: string;
        
    @Field({nullable: true, description: "Body (full MIME/HTML, at most one per activity), Attachment, or Ics."}) 
    @MaxLength(20)
    Kind?: string;
        
    @Field(() => Int, {nullable: true, description: "Display order of attachments."}) 
    Sequence?: number;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    Activity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    File?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Files
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivityFileInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivityID?: string;

    @Field({ nullable: true })
    FileID?: string;

    @Field({ nullable: true })
    Kind?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Files
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivityFileInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivityID?: string;

    @Field({ nullable: true })
    FileID?: string;

    @Field({ nullable: true })
    Kind?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Files
//****************************************************************************
@Resolver(mjBizAppsCommonActivityFile_)
export class mjBizAppsCommonActivityFileResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivityFile_)
    async CreatemjBizAppsCommonActivityFile(
        @Arg('input', () => CreatemjBizAppsCommonActivityFileInput) input: CreatemjBizAppsCommonActivityFileInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Files', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivityFile_)
    async UpdatemjBizAppsCommonActivityFile(
        @Arg('input', () => UpdatemjBizAppsCommonActivityFileInput) input: UpdatemjBizAppsCommonActivityFileInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Files', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivityFile_)
    async DeletemjBizAppsCommonActivityFile(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Files', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Links
//****************************************************************************
@ObjectType({ description: "Attaches an Activity to a resolved MJ record (EntityID + RecordID) or an unresolved identity (email/phone/external user) the matcher has not stamped yet. Role says whether the link is Regarding, a participant, or an email/meeting mailbox role." })
export class mjBizAppsCommonActivityLink_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivityID?: string;
        
    @Field({nullable: true, description: "Why this record is on the activity: Regarding (what it is about), Participant, From/To/Cc/Bcc, Organizer/Attendee, or LoggedFor (the mailbox it was filed under)."}) 
    @MaxLength(30)
    Role?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    EntityID?: string;
        
    @Field({nullable: true, description: "Primary key of the resolved record. NVARCHAR so composite keys work. Required with EntityID; must be null when the link is an unresolved identity."}) 
    @MaxLength(450)
    RecordID?: string;
        
    @Field({nullable: true, description: "Email, Phone, or ExternalUser. Set with IdentityValue when the participant has not been matched to a Person/Org yet."}) 
    @MaxLength(20)
    IdentityKind?: string;
        
    @Field({nullable: true, description: "The unmatched address, phone, or provider user id. A later matcher stamps EntityID/RecordID from ContactMethod.Value and clears these."}) 
    @MaxLength(320)
    IdentityValue?: string;
        
    @Field(() => Int, {nullable: true, description: "Display order within a role (To, then Cc, …)."}) 
    Sequence?: number;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "Persisted computed UUID extracted deterministically from RecordID (raw UUID or 'ID|<uuid>' CompositeKey format) for indexed RecordAccessGrant RLS seeks."}) 
    @MaxLength(36)
    RecordUUID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    Activity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Entity?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Links
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivityLinkInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivityID?: string;

    @Field({ nullable: true })
    Role?: string;

    @Field({ nullable: true })
    EntityID: string | null;

    @Field({ nullable: true })
    RecordID: string | null;

    @Field({ nullable: true })
    IdentityKind: string | null;

    @Field({ nullable: true })
    IdentityValue: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Links
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivityLinkInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivityID?: string;

    @Field({ nullable: true })
    Role?: string;

    @Field({ nullable: true })
    EntityID?: string | null;

    @Field({ nullable: true })
    RecordID?: string | null;

    @Field({ nullable: true })
    IdentityKind?: string | null;

    @Field({ nullable: true })
    IdentityValue?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Links
//****************************************************************************
@Resolver(mjBizAppsCommonActivityLink_)
export class mjBizAppsCommonActivityLinkResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivityLink_)
    async CreatemjBizAppsCommonActivityLink(
        @Arg('input', () => CreatemjBizAppsCommonActivityLinkInput) input: CreatemjBizAppsCommonActivityLinkInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Links', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivityLink_)
    async UpdatemjBizAppsCommonActivityLink(
        @Arg('input', () => UpdatemjBizAppsCommonActivityLinkInput) input: UpdatemjBizAppsCommonActivityLinkInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Links', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivityLink_)
    async DeletemjBizAppsCommonActivityLink(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Links', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Connection Rule Sets
//****************************************************************************
@ObjectType({ description: "Binds a rule set to a connection, ordered. Many-to-many so a mailbox composes an org-wide baseline, a team overlay, and anything specific to itself — rather than owning one private copy of everything." })
export class mjBizAppsCommonActivitySyncConnectionRuleSet_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncConnectionID?: string;
        
    @Field({nullable: true, description: "The rule set bound to this connection. A mailbox composes several sets (org baseline, team overlay, mailbox-specific) through this join; Sequence on the binding is the evaluation order."}) 
    @MaxLength(36)
    ActivitySyncRuleSetID?: string;
        
    @Field(() => Int, {nullable: true}) 
    Sequence?: number;
        
    @Field(() => Boolean, {nullable: true}) 
    IsEnabled?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncConnection?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncRuleSet?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Connection Rule Sets
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncConnectionRuleSetInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string;

    @Field({ nullable: true })
    ActivitySyncRuleSetID?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Connection Rule Sets
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncConnectionRuleSetInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string;

    @Field({ nullable: true })
    ActivitySyncRuleSetID?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Connection Rule Sets
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncConnectionRuleSet_)
export class mjBizAppsCommonActivitySyncConnectionRuleSetResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncConnectionRuleSet_)
    async CreatemjBizAppsCommonActivitySyncConnectionRuleSet(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncConnectionRuleSetInput) input: CreatemjBizAppsCommonActivitySyncConnectionRuleSetInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Connection Rule Sets', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncConnectionRuleSet_)
    async UpdatemjBizAppsCommonActivitySyncConnectionRuleSet(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncConnectionRuleSetInput) input: UpdatemjBizAppsCommonActivitySyncConnectionRuleSetInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Connection Rule Sets', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncConnectionRuleSet_)
    async DeletemjBizAppsCommonActivitySyncConnectionRuleSet(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Connection Rule Sets', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Connections
//****************************************************************************
@ObjectType({ description: "A mailbox, calendar, or other provider connection that writes Activities. CredentialsRef is an MJ Credentials engine key — never a secret at rest." })
export class mjBizAppsCommonActivitySyncConnection_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name of the connection (e.g. Amith / Microsoft 365)."}) 
    @MaxLength(200)
    Name?: string;
        
    @Field({nullable: true, description: "DEPRECATED — use ActivitySyncProviderTypeID. Retained nullable so a published host keeps working; removed in the next major."}) 
    @MaxLength(40)
    Provider?: string;
        
    @Field({nullable: true, description: "Active, Paused, Error, or Disabled."}) 
    @MaxLength(20)
    Status?: string;
        
    @Field({nullable: true, description: "Inbound (pull into CRM), Outbound, or Bidirectional."}) 
    @MaxLength(20)
    Direction?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    OwnerUserID?: string;
        
    @Field({nullable: true, description: "MJ Credentials engine key. NEVER a secret value at rest."}) 
    @MaxLength(200)
    CredentialsRef?: string;
        
    @Field({nullable: true, description: "Mailbox address this connection reads (jane@acme.com)."}) 
    @MaxLength(320)
    Mailbox?: string;
        
    @Field({nullable: true, description: "When the engine last completed a sync for this connection."}) 
    LastSyncAt?: Date;
        
    @Field({nullable: true, description: "Most recent sync error, if Status is Error."}) 
    LastError?: string;
        
    @Field({nullable: true, description: "JSON provider extras (TenantID, MailboxFolder, CalendarID, IncludeCalendar, IncludeMail). See ActivitySyncConnectionSettings."}) 
    Settings?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "The provider type this connection reads. Supersedes the Provider string column, whose CHECK constraint made every new source a migration to Common."}) 
    @MaxLength(36)
    ActivitySyncProviderTypeID?: string;
        
    @Field({nullable: true, description: "Activation window. Combines with Status: a connection syncs only when Status = Active AND now is within [StartAt, EndAt], treating either bound as open when null. Lets a mailbox be provisioned ahead of time, or retired on a date, without anyone remembering to flip a switch."}) 
    StartAt?: Date;
        
    @Field({nullable: true, description: "End of the activation window; see StartAt. Null means open-ended."}) 
    EndAt?: Date;
        
    @Field({nullable: true, description: "Per-connection override of the provider type's DefaultSkippedContentPolicy. Null inherits. This is the knob for \"this one mailbox is sensitive\" without changing the estate."}) 
    @MaxLength(20)
    SkippedContentPolicy?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    EncryptionKeyID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    StorageProviderID?: string;
        
    @Field(() => Int, {nullable: true}) 
    MaxAttachmentBytes?: number;
        
    @Field({nullable: true, description: "UTC timestamp when the current activity-sync overlap lock was acquired (host clock). Cleared when released."}) 
    LockedAt?: Date;
        
    @Field({nullable: true, description: "Unique UUIDv4 token identifying the active sync run holding the overlap lock. Used for conditional lease renewal and release so a stale worker cannot clear another worker's lock."}) 
    @MaxLength(36)
    LockToken?: string;
        
    @Field({nullable: true, description: "Human-readable worker identifier (hostname:pid) holding the overlap lock, recorded for diagnostics."}) 
    @MaxLength(255)
    LockedByInstance?: string;
        
    @Field({nullable: true, description: "UTC timestamp after which an unreleased overlap lock is considered expired and may be reclaimed by another worker (default 10-minute lease)."}) 
    LockExpiresAt?: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    OwnerUser?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ActivitySyncProviderType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    EncryptionKey?: string;
        
    @Field({nullable: true}) 
    @MaxLength(50)
    StorageProvider?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Connections
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncConnectionInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Provider: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Direction?: string;

    @Field({ nullable: true })
    OwnerUserID?: string;

    @Field({ nullable: true })
    CredentialsRef: string | null;

    @Field({ nullable: true })
    Mailbox: string | null;

    @Field({ nullable: true })
    LastSyncAt: Date | null;

    @Field({ nullable: true })
    LastError: string | null;

    @Field({ nullable: true })
    Settings: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID: string | null;

    @Field({ nullable: true })
    StartAt: Date | null;

    @Field({ nullable: true })
    EndAt: Date | null;

    @Field({ nullable: true })
    SkippedContentPolicy: string | null;

    @Field({ nullable: true })
    EncryptionKeyID: string | null;

    @Field({ nullable: true })
    StorageProviderID: string | null;

    @Field(() => Int, { nullable: true })
    MaxAttachmentBytes: number | null;

    @Field({ nullable: true })
    LockedAt: Date | null;

    @Field({ nullable: true })
    LockToken: string | null;

    @Field({ nullable: true })
    LockedByInstance: string | null;

    @Field({ nullable: true })
    LockExpiresAt: Date | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Connections
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncConnectionInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Provider?: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Direction?: string;

    @Field({ nullable: true })
    OwnerUserID?: string;

    @Field({ nullable: true })
    CredentialsRef?: string | null;

    @Field({ nullable: true })
    Mailbox?: string | null;

    @Field({ nullable: true })
    LastSyncAt?: Date | null;

    @Field({ nullable: true })
    LastError?: string | null;

    @Field({ nullable: true })
    Settings?: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID?: string | null;

    @Field({ nullable: true })
    StartAt?: Date | null;

    @Field({ nullable: true })
    EndAt?: Date | null;

    @Field({ nullable: true })
    SkippedContentPolicy?: string | null;

    @Field({ nullable: true })
    EncryptionKeyID?: string | null;

    @Field({ nullable: true })
    StorageProviderID?: string | null;

    @Field(() => Int, { nullable: true })
    MaxAttachmentBytes?: number | null;

    @Field({ nullable: true })
    LockedAt?: Date | null;

    @Field({ nullable: true })
    LockToken?: string | null;

    @Field({ nullable: true })
    LockedByInstance?: string | null;

    @Field({ nullable: true })
    LockExpiresAt?: Date | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Connections
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncConnection_)
export class mjBizAppsCommonActivitySyncConnectionResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncConnection_)
    async CreatemjBizAppsCommonActivitySyncConnection(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncConnectionInput) input: CreatemjBizAppsCommonActivitySyncConnectionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Connections', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncConnection_)
    async UpdatemjBizAppsCommonActivitySyncConnection(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncConnectionInput) input: UpdatemjBizAppsCommonActivitySyncConnectionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Connections', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncConnection_)
    async DeletemjBizAppsCommonActivitySyncConnection(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Connections', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Exclusions
//****************************************************************************
@ObjectType({ description: "Never-ingest list, by identity: an email address, a phone number, a social handle, or a whole domain. Rows rather than a delimited string because an exclusion that cannot be queried cannot be audited, and this is precisely what a legal hold, an HR matter or an opt-out has to be able to prove. Scoped to a rule set, or global when ActivitySyncRuleSetID is null." })
export class mjBizAppsCommonActivitySyncExclusion_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Optional rule set this exclusion belongs to. Null means global — the identity is never ingested on any connection. A legal hold or opt-out is usually global; a mailbox-specific mute is not."}) 
    @MaxLength(36)
    ActivitySyncRuleSetID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    IdentityKind?: string;
        
    @Field({nullable: true}) 
    @MaxLength(320)
    IdentityValue?: string;
        
    @Field({nullable: true, description: "Optional link to the Person this identity belongs to. Optional because an address is often excluded before anyone knows whose it is, and because a Person has several ContactMethods — the identity is the durable key here, not the record."}) 
    @MaxLength(36)
    PersonID?: string;
        
    @Field({nullable: true}) 
    Reason?: string;
        
    @Field({nullable: true, description: "Start of the window of MESSAGES this exclusion covers, matched against the item's own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no lower bound. This is deliberately different from ActivitySyncConnection.StartAt, which is evaluated against the clock: setting this to today does not mean \"exclude from today onwards\", it means \"exclude messages dated today or later\", so a later backfill of older mail is not covered by it. Item time is also what keeps a re-run reproducible, so the run log can answer which rule excluded a message and give the same answer next time."}) 
    EffectiveFrom?: Date;
        
    @Field({nullable: true, description: "End of the window of MESSAGES this exclusion covers, matched against the item's own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no upper bound. Inclusive of the instant given, matching how ActivitySyncRule DateFrom/DateTo compare. See EffectiveFrom for why this is item time rather than clock time."}) 
    EffectiveTo?: Date;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this exclusion is in force. Unchecked, it is ignored entirely and the messages it names are qualified as if it did not exist."}) 
    IsEnabled?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncRuleSet?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    Person?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Exclusions
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncExclusionInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivitySyncRuleSetID: string | null;

    @Field({ nullable: true })
    IdentityKind?: string;

    @Field({ nullable: true })
    IdentityValue?: string;

    @Field({ nullable: true })
    PersonID: string | null;

    @Field({ nullable: true })
    Reason: string | null;

    @Field({ nullable: true })
    EffectiveFrom: Date | null;

    @Field({ nullable: true })
    EffectiveTo: Date | null;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Exclusions
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncExclusionInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivitySyncRuleSetID?: string | null;

    @Field({ nullable: true })
    IdentityKind?: string;

    @Field({ nullable: true })
    IdentityValue?: string;

    @Field({ nullable: true })
    PersonID?: string | null;

    @Field({ nullable: true })
    Reason?: string | null;

    @Field({ nullable: true })
    EffectiveFrom?: Date | null;

    @Field({ nullable: true })
    EffectiveTo?: Date | null;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Exclusions
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncExclusion_)
export class mjBizAppsCommonActivitySyncExclusionResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncExclusion_)
    async CreatemjBizAppsCommonActivitySyncExclusion(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncExclusionInput) input: CreatemjBizAppsCommonActivitySyncExclusionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Exclusions', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncExclusion_)
    async UpdatemjBizAppsCommonActivitySyncExclusion(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncExclusionInput) input: UpdatemjBizAppsCommonActivitySyncExclusionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Exclusions', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncExclusion_)
    async DeletemjBizAppsCommonActivitySyncExclusion(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Exclusions', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Extensions
//****************************************************************************
@ObjectType({ description: "Registration of an in-process enrichment plugin that runs inside the Activity write transaction. Common ships this table; each consumer app ships its own rows, so a downstream app adds links (a deal, a campaign) without Common knowing it exists. Extensions ENRICH — they never veto an activity, because qualification has already run and capture must not depend on which apps are installed." })
export class mjBizAppsCommonActivitySyncExtension_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    Name?: string;
        
    @Field({nullable: true}) 
    Description?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    DriverClass?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncConnectionID?: string;
        
    @Field({nullable: true, description: "Optional provider type this extension is registered for. Null means it runs on every connection. A deal-linker that only makes sense on email can bind here rather than being invoked for a phone transcript."}) 
    @MaxLength(36)
    ActivitySyncProviderTypeID?: string;
        
    @Field(() => Int, {nullable: true, description: "Ascending run order. REQUIRED rather than incidental: two extensions both adding links must not depend on registration order, which varies with package load order and is not reproducible."}) 
    Sequence?: number;
        
    @Field({nullable: true, description: "What happens when this extension throws. Skip (the default) records the error and commits the activity without the enrichment; Abort rolls the whole write back. Skip is the default because the activity is worth more than the enrichment, and one buggy consumer app must not be able to halt ingestion for every other app on the host."}) 
    @MaxLength(20)
    FailurePolicy?: string;
        
    @Field(() => Int, {nullable: true}) 
    TimeoutMS?: number;
        
    @Field(() => Boolean, {nullable: true}) 
    IsEnabled?: boolean;
        
    @Field({nullable: true}) 
    LastRunAt?: Date;
        
    @Field({nullable: true}) 
    LastError?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncConnection?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ActivitySyncProviderType?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Extensions
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncExtensionInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    DriverClass?: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    FailurePolicy?: string;

    @Field(() => Int, { nullable: true })
    TimeoutMS?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field({ nullable: true })
    LastRunAt: Date | null;

    @Field({ nullable: true })
    LastError: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Extensions
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncExtensionInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    DriverClass?: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    FailurePolicy?: string;

    @Field(() => Int, { nullable: true })
    TimeoutMS?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field({ nullable: true })
    LastRunAt?: Date | null;

    @Field({ nullable: true })
    LastError?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Extensions
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncExtension_)
export class mjBizAppsCommonActivitySyncExtensionResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncExtension_)
    async CreatemjBizAppsCommonActivitySyncExtension(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncExtensionInput) input: CreatemjBizAppsCommonActivitySyncExtensionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Extensions', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncExtension_)
    async UpdatemjBizAppsCommonActivitySyncExtension(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncExtensionInput) input: UpdatemjBizAppsCommonActivitySyncExtensionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Extensions', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncExtension_)
    async DeletemjBizAppsCommonActivitySyncExtension(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Extensions', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Provider Types
//****************************************************************************
@ObjectType({ description: "A kind of activity source (Microsoft365, Gmail, Twilio SMS, LinkedIn, …). Provider identity is DATA, not a CHECK constraint, so a new source is a new plugin package plus a metadata row — never a migration to Common. Also carries the DEFAULTS an operator should set once per provider rather than per mailbox: storage, encryption key, attachment cap, and what an undecided qualification verdict means." })
export class mjBizAppsCommonActivitySyncProviderType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(60)
    Code?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true}) 
    Description?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    DriverClass?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field({nullable: true}) 
    SupportedKinds?: string;
        
    @Field({nullable: true, description: "What an Undecided qualification verdict means for this provider once every rule stage has abstained. Exclude (the default) fails CLOSED — correct for anything mailbox-shaped, where capturing a private message is worse than missing a business one."}) 
    @MaxLength(20)
    DefaultQualificationPolicy?: string;
        
    @Field({nullable: true, description: "Whether a SKIPPED message may have content retained for audit, and how much. None keeps only the opaque external id and the decision. SubjectEncrypted and FullEncrypted additionally keep ciphertext, and are only valid with DefaultEncryptionKeyID set — enforced by CK_ActivitySyncProviderType_KeyRequired. Overridable per connection."}) 
    @MaxLength(20)
    DefaultSkippedContentPolicy?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    DefaultEncryptionKeyID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    DefaultStorageProviderID?: string;
        
    @Field(() => Int, {nullable: true}) 
    DefaultMaxAttachmentBytes?: number;
        
    @Field(() => Int, {nullable: true}) 
    Sequence?: number;
        
    @Field(() => Boolean, {nullable: true}) 
    IsSystem?: boolean;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this connector type may run. Unchecked, every connection using it refuses on its next fleet tick and reports Status = Error with the reason, rather than appearing to sync -- and each returns to Active by itself once the type is re-enabled and a run succeeds. Nothing is read from any mailbox while it is off."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    CalendarDriverClass?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    DefaultEncryptionKey?: string;
        
    @Field({nullable: true}) 
    @MaxLength(50)
    DefaultStorageProvider?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Provider Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncProviderTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    DriverClass: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field({ nullable: true })
    SupportedKinds: string | null;

    @Field({ nullable: true })
    DefaultQualificationPolicy?: string;

    @Field({ nullable: true })
    DefaultSkippedContentPolicy?: string;

    @Field({ nullable: true })
    DefaultEncryptionKeyID: string | null;

    @Field({ nullable: true })
    DefaultStorageProviderID: string | null;

    @Field(() => Int, { nullable: true })
    DefaultMaxAttachmentBytes: number | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    CalendarDriverClass: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Provider Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncProviderTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    DriverClass?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field({ nullable: true })
    SupportedKinds?: string | null;

    @Field({ nullable: true })
    DefaultQualificationPolicy?: string;

    @Field({ nullable: true })
    DefaultSkippedContentPolicy?: string;

    @Field({ nullable: true })
    DefaultEncryptionKeyID?: string | null;

    @Field({ nullable: true })
    DefaultStorageProviderID?: string | null;

    @Field(() => Int, { nullable: true })
    DefaultMaxAttachmentBytes?: number | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    CalendarDriverClass?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Provider Types
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncProviderType_)
export class mjBizAppsCommonActivitySyncProviderTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncProviderType_)
    async CreatemjBizAppsCommonActivitySyncProviderType(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncProviderTypeInput) input: CreatemjBizAppsCommonActivitySyncProviderTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Provider Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncProviderType_)
    async UpdatemjBizAppsCommonActivitySyncProviderType(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncProviderTypeInput) input: UpdatemjBizAppsCommonActivitySyncProviderTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Provider Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncProviderType_)
    async DeletemjBizAppsCommonActivitySyncProviderType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Provider Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Rule Sets
//****************************************************************************
@ObjectType({ description: "A NAMED, REUSABLE set of rules bound to many connections. Rules used to hang off a single connection, so an org-wide prohibition had to be retyped for every mailbox and a new mailbox started with none — governance by copy-paste. A rule set is authored once and bound wherever it applies." })
export class mjBizAppsCommonActivitySyncRuleSet_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    Name?: string;
        
    @Field({nullable: true}) 
    Description?: string;
        
    @Field({nullable: true, description: "Optional provider type this rule set is written for. Null means the set applies regardless of source — an org-wide prohibition does not care whether the mailbox is Microsoft365 or Gmail."}) 
    @MaxLength(36)
    ActivitySyncProviderTypeID?: string;
        
    @Field({nullable: true, description: "JSON array of the domains this deployment considers INTERNAL, e.g. [\"bluecypress.io\"]. Required for any rule using ParticipantScope: \"internal\" is a property of the deployment, not of a message. Held on the rule set so one definition serves every mailbox bound to it."}) 
    InternalDomains?: string;
        
    @Field(() => Int, {nullable: true}) 
    Sequence?: number;
        
    @Field(() => Boolean, {nullable: true}) 
    IsEnabled?: boolean;
        
    @Field(() => Boolean, {nullable: true}) 
    IsSystem?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ActivitySyncProviderType?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Rule Sets
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncRuleSetInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID: string | null;

    @Field({ nullable: true })
    InternalDomains: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Rule Sets
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncRuleSetInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    ActivitySyncProviderTypeID?: string | null;

    @Field({ nullable: true })
    InternalDomains?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Rule Sets
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncRuleSet_)
export class mjBizAppsCommonActivitySyncRuleSetResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncRuleSet_)
    async CreatemjBizAppsCommonActivitySyncRuleSet(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncRuleSetInput) input: CreatemjBizAppsCommonActivitySyncRuleSetInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Rule Sets', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncRuleSet_)
    async UpdatemjBizAppsCommonActivitySyncRuleSet(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncRuleSetInput) input: UpdatemjBizAppsCommonActivitySyncRuleSetInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Rule Sets', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncRuleSet_)
    async DeletemjBizAppsCommonActivitySyncRuleSet(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Rule Sets', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Rules
//****************************************************************************
@ObjectType({ description: "Include/exclude rule for an ActivitySyncConnection: type, direction, date window, attachments, plus a JSON Filter (folders, domains, participant-must-match-ContactMethod)." })
export class mjBizAppsCommonActivitySyncRule_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncConnectionID?: string;
        
    @Field({nullable: true, description: "Display name of the rule."}) 
    @MaxLength(200)
    Name?: string;
        
    @Field(() => Boolean, {nullable: true, description: "0 skips the rule without deleting it."}) 
    IsEnabled?: boolean;
        
    @Field(() => Int, {nullable: true, description: "Evaluation order within the connection. Lower first."}) 
    Sequence?: number;
        
    @Field({nullable: true, description: "Include or Exclude matching items. With no rules, the engine syncs everything the connection can see."}) 
    @MaxLength(20)
    Action?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivityTypeID?: string;
        
    @Field({nullable: true, description: "Optional direction filter (Inbound / Outbound / Internal). Null = any."}) 
    @MaxLength(20)
    Direction?: string;
        
    @Field({nullable: true, description: "Inclusive lower bound of the sync window. Null = no lower bound."}) 
    DateFrom?: Date;
        
    @Field({nullable: true, description: "Inclusive upper bound of the sync window. Null = no upper bound."}) 
    DateTo?: Date;
        
    @Field(() => Boolean, {nullable: true, description: "1 = also pull attachments into ActivityFile rows."}) 
    IncludeAttachments?: boolean;
        
    @Field({nullable: true, description: "JSON match extras: Folders, ExcludeFolders, Domains, ExcludeDomains, ParticipantMustMatchContactMethod, SubjectContains, SubjectExcludes. See ActivitySyncRuleFilter."}) 
    Filter?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "The rule set this rule belongs to. Exactly one of ActivitySyncRuleSetID and ActivitySyncConnectionID is set (CK_ActivitySyncRule_Owner) — the connection form is the deprecated original and remains only so existing rows stay valid."}) 
    @MaxLength(36)
    ActivitySyncRuleSetID?: string;
        
    @Field({nullable: true, description: "Which participants must be present for this rule to apply — the internal/external control. AllInternal excludes purely internal chatter; HasExternal catches a thread with any outside party on it; Mixed is the case an all-or-nothing rule gets wrong. Requires the rule set to define InternalDomains. Null means the rule does not test participants."}) 
    @MaxLength(30)
    ParticipantScope?: string;
        
    @Field(() => Int, {nullable: true}) 
    MaxAttachmentBytes?: number;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncConnection?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ActivityType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncRuleSet?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Rules
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncRuleInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID: string | null;

    @Field({ nullable: true })
    Name?: string;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Action?: string;

    @Field({ nullable: true })
    ActivityTypeID: string | null;

    @Field({ nullable: true })
    Direction: string | null;

    @Field({ nullable: true })
    DateFrom: Date | null;

    @Field({ nullable: true })
    DateTo: Date | null;

    @Field(() => Boolean, { nullable: true })
    IncludeAttachments?: boolean;

    @Field({ nullable: true })
    Filter: string | null;

    @Field({ nullable: true })
    ActivitySyncRuleSetID: string | null;

    @Field({ nullable: true })
    ParticipantScope: string | null;

    @Field(() => Int, { nullable: true })
    MaxAttachmentBytes: number | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Rules
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncRuleInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string | null;

    @Field({ nullable: true })
    Name?: string;

    @Field(() => Boolean, { nullable: true })
    IsEnabled?: boolean;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Action?: string;

    @Field({ nullable: true })
    ActivityTypeID?: string | null;

    @Field({ nullable: true })
    Direction?: string | null;

    @Field({ nullable: true })
    DateFrom?: Date | null;

    @Field({ nullable: true })
    DateTo?: Date | null;

    @Field(() => Boolean, { nullable: true })
    IncludeAttachments?: boolean;

    @Field({ nullable: true })
    Filter?: string | null;

    @Field({ nullable: true })
    ActivitySyncRuleSetID?: string | null;

    @Field({ nullable: true })
    ParticipantScope?: string | null;

    @Field(() => Int, { nullable: true })
    MaxAttachmentBytes?: number | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Rules
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncRule_)
export class mjBizAppsCommonActivitySyncRuleResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncRule_)
    async CreatemjBizAppsCommonActivitySyncRule(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncRuleInput) input: CreatemjBizAppsCommonActivitySyncRuleInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Rules', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncRule_)
    async UpdatemjBizAppsCommonActivitySyncRule(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncRuleInput) input: UpdatemjBizAppsCommonActivitySyncRuleInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Rules', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncRule_)
    async DeletemjBizAppsCommonActivitySyncRule(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Rules', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Run Details
//****************************************************************************
@ObjectType({ description: "The decision made about ONE message, written for every item considered INCLUDING every skip — which is what makes \"why did my email not appear\" answerable. ExternalID and the decision are always safe to keep: an opaque provider id and the name of a rule, not content. CapturedContent is different in kind and is governed by the effective SkippedContentPolicy. Give this entity permissions DISTINCT from Activity: it can hold fragments of messages that were deliberately not ingested." })
export class mjBizAppsCommonActivitySyncRunDetail_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncRunID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(400)
    ExternalID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(400)
    ExternalThreadID?: string;
        
    @Field({nullable: true}) 
    OccurredAt?: Date;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    Decision?: string;
        
    @Field({nullable: true, description: "Which stage of the qualification cascade decided — a rule set name, KnownParticipant, Inference, or DefaultPolicy. Paired with Reason it explains an outcome without retaining the message that produced it."}) 
    @MaxLength(100)
    DecidedByStage?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncRuleID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncExclusionID?: string;
        
    @Field({nullable: true}) 
    Reason?: string;
        
    @Field(() => Float, {nullable: true}) 
    Confidence?: number;
        
    @Field({nullable: true, description: "The MJ: AI Prompt Run behind an inference-stage verdict. Non-null only when a model actually decided this item, which is the audit trail for every automated judgement the engine makes."}) 
    @MaxLength(36)
    AIPromptRunID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivityID?: string;
        
    @Field({nullable: true, description: "Ciphertext, always — never plaintext, whatever the policy. Present only when the effective SkippedContentPolicy allows retention, and always paired with the EncryptionKeyID that opens it (CK_ActivitySyncRunDetail_ContentKey). Encrypted through MJ's EncryptionEngine against an MJ: Encryption Keys row; this app never implements its own crypto. ROTATING THAT KEY MAKES EXISTING ROWS UNREADABLE: rotation re-encrypts only fields declared with Encrypt = 1, this column is encrypted by calling the engine directly, and the stored value records which key opened it but not which version — so a rotation skips these rows silently and the next read of them fails. Retain content here only for as long as the key behind it will not be rotated, or rotate with a plan for this column. Tracked upstream as MemberJunction/MJ#4580."}) 
    CapturedContent?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    EncryptionKeyID?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items."}) 
    @MaxLength(255)
    ICalUID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncRule?: string;
        
    @Field({nullable: true}) 
    @MaxLength(320)
    ActivitySyncExclusion?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    Activity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    EncryptionKey?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Run Details
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncRunDetailInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivitySyncRunID?: string;

    @Field({ nullable: true })
    ExternalID?: string;

    @Field({ nullable: true })
    ExternalThreadID: string | null;

    @Field({ nullable: true })
    OccurredAt: Date | null;

    @Field({ nullable: true })
    Decision?: string;

    @Field({ nullable: true })
    DecidedByStage: string | null;

    @Field({ nullable: true })
    ActivitySyncRuleID: string | null;

    @Field({ nullable: true })
    ActivitySyncExclusionID: string | null;

    @Field({ nullable: true })
    Reason: string | null;

    @Field(() => Float, { nullable: true })
    Confidence: number | null;

    @Field({ nullable: true })
    AIPromptRunID: string | null;

    @Field({ nullable: true })
    ActivityID: string | null;

    @Field({ nullable: true })
    CapturedContent: string | null;

    @Field({ nullable: true })
    EncryptionKeyID: string | null;

    @Field({ nullable: true })
    ICalUID: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Run Details
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncRunDetailInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivitySyncRunID?: string;

    @Field({ nullable: true })
    ExternalID?: string;

    @Field({ nullable: true })
    ExternalThreadID?: string | null;

    @Field({ nullable: true })
    OccurredAt?: Date | null;

    @Field({ nullable: true })
    Decision?: string;

    @Field({ nullable: true })
    DecidedByStage?: string | null;

    @Field({ nullable: true })
    ActivitySyncRuleID?: string | null;

    @Field({ nullable: true })
    ActivitySyncExclusionID?: string | null;

    @Field({ nullable: true })
    Reason?: string | null;

    @Field(() => Float, { nullable: true })
    Confidence?: number | null;

    @Field({ nullable: true })
    AIPromptRunID?: string | null;

    @Field({ nullable: true })
    ActivityID?: string | null;

    @Field({ nullable: true })
    CapturedContent?: string | null;

    @Field({ nullable: true })
    EncryptionKeyID?: string | null;

    @Field({ nullable: true })
    ICalUID?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Run Details
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncRunDetail_)
export class mjBizAppsCommonActivitySyncRunDetailResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncRunDetail_)
    async CreatemjBizAppsCommonActivitySyncRunDetail(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncRunDetailInput) input: CreatemjBizAppsCommonActivitySyncRunDetailInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Run Details', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncRunDetail_)
    async UpdatemjBizAppsCommonActivitySyncRunDetail(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncRunDetailInput) input: UpdatemjBizAppsCommonActivitySyncRunDetailInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Run Details', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncRunDetail_)
    async DeletemjBizAppsCommonActivitySyncRunDetail(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Run Details', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Sync Runs
//****************************************************************************
@ObjectType({ description: "One sync pass over one connection: what it fetched, what it decided, and whether it earned the right to move the watermark. A dry run is a real row with IsDryRun set — it evaluates and reports without writing an Activity or advancing the connection." })
export class mjBizAppsCommonActivitySyncRun_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ActivitySyncConnectionID?: string;
        
    @Field({nullable: true}) 
    StartedAt?: Date;
        
    @Field({nullable: true}) 
    EndedAt?: Date;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    Status?: string;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    TriggerType?: string;
        
    @Field(() => Boolean, {nullable: true}) 
    IsDryRun?: boolean;
        
    @Field(() => Int, {nullable: true}) 
    Fetched?: number;
        
    @Field(() => Int, {nullable: true}) 
    Included?: number;
        
    @Field(() => Int, {nullable: true}) 
    Excluded?: number;
        
    @Field(() => Int, {nullable: true}) 
    Duplicates?: number;
        
    @Field(() => Int, {nullable: true}) 
    Failed?: number;
        
    @Field(() => Int, {nullable: true}) 
    ExtensionErrors?: number;
        
    @Field({nullable: true}) 
    WatermarkBefore?: Date;
        
    @Field({nullable: true}) 
    WatermarkAfter?: Date;
        
    @Field({nullable: true}) 
    ErrorMessage?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(200)
    ActivitySyncConnection?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Runs
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivitySyncRunInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    EndedAt: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    TriggerType?: string;

    @Field(() => Boolean, { nullable: true })
    IsDryRun?: boolean;

    @Field(() => Int, { nullable: true })
    Fetched?: number;

    @Field(() => Int, { nullable: true })
    Included?: number;

    @Field(() => Int, { nullable: true })
    Excluded?: number;

    @Field(() => Int, { nullable: true })
    Duplicates?: number;

    @Field(() => Int, { nullable: true })
    Failed?: number;

    @Field(() => Int, { nullable: true })
    ExtensionErrors?: number;

    @Field({ nullable: true })
    WatermarkBefore: Date | null;

    @Field({ nullable: true })
    WatermarkAfter: Date | null;

    @Field({ nullable: true })
    ErrorMessage: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Sync Runs
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivitySyncRunInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ActivitySyncConnectionID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    EndedAt?: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    TriggerType?: string;

    @Field(() => Boolean, { nullable: true })
    IsDryRun?: boolean;

    @Field(() => Int, { nullable: true })
    Fetched?: number;

    @Field(() => Int, { nullable: true })
    Included?: number;

    @Field(() => Int, { nullable: true })
    Excluded?: number;

    @Field(() => Int, { nullable: true })
    Duplicates?: number;

    @Field(() => Int, { nullable: true })
    Failed?: number;

    @Field(() => Int, { nullable: true })
    ExtensionErrors?: number;

    @Field({ nullable: true })
    WatermarkBefore?: Date | null;

    @Field({ nullable: true })
    WatermarkAfter?: Date | null;

    @Field({ nullable: true })
    ErrorMessage?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Sync Runs
//****************************************************************************
@Resolver(mjBizAppsCommonActivitySyncRun_)
export class mjBizAppsCommonActivitySyncRunResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivitySyncRun_)
    async CreatemjBizAppsCommonActivitySyncRun(
        @Arg('input', () => CreatemjBizAppsCommonActivitySyncRunInput) input: CreatemjBizAppsCommonActivitySyncRunInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Sync Runs', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivitySyncRun_)
    async UpdatemjBizAppsCommonActivitySyncRun(
        @Arg('input', () => UpdatemjBizAppsCommonActivitySyncRunInput) input: UpdatemjBizAppsCommonActivitySyncRunInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Sync Runs', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivitySyncRun_)
    async DeletemjBizAppsCommonActivitySyncRun(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Sync Runs', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Activity Types
//****************************************************************************
@ObjectType({ description: "Lookup of interaction channels (Email, Call, Meeting, Note, SMS, Chat). Hierarchy is picker-only; direction lives on Activity. Code is the stable key — sync and code target Code, never Name." })
export class mjBizAppsCommonActivityType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Stable key targeted by sync and code (Email, Call, Meeting, Note, SMS, Chat). Unique. Names can be renamed; codes cannot."}) 
    @MaxLength(50)
    Code?: string;
        
    @Field({nullable: true, description: "Display name for the picker and timeline."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Optional longer description of the type."}) 
    Description?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ParentID?: string;
        
    @Field({nullable: true, description: "Font Awesome class for timeline chrome (e.g. fa-solid fa-envelope)."}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field({nullable: true, description: "Optional categorical color for timeline chrome. Not a design-token — this is stored per type."}) 
    @MaxLength(30)
    Color?: string;
        
    @Field(() => Int, {nullable: true, description: "Picker sort order. Lower first."}) 
    Sequence?: number;
        
    @Field(() => Boolean, {nullable: true, description: "1 = seeded system type the sync engine may assume (Email, Call, Meeting, Note, SMS, Chat). Clients add children with IsSystem = 0."}) 
    IsSystem?: boolean;
        
    @Field(() => Boolean, {nullable: true, description: "0 hides the type from the picker without deleting historical activities."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    Parent?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RootParentID?: string;
        
    @Field(() => Int, {nullable: true}) 
    ParentIDDepth?: number;
        
    @Field({nullable: true}) 
    ParentIDPath?: string;
        
    @Field(() => Boolean, {nullable: true}) 
    ParentIDIsLeaf?: boolean;
        
    @Field(() => Int, {nullable: true}) 
    ParentIDChildCount?: number;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonActivityTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    ParentID: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field({ nullable: true })
    Color: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Activity Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonActivityTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    ParentID?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field({ nullable: true })
    Color?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsSystem?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Activity Types
//****************************************************************************
@Resolver(mjBizAppsCommonActivityType_)
export class mjBizAppsCommonActivityTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonActivityType_)
    async CreatemjBizAppsCommonActivityType(
        @Arg('input', () => CreatemjBizAppsCommonActivityTypeInput) input: CreatemjBizAppsCommonActivityTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Activity Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonActivityType_)
    async UpdatemjBizAppsCommonActivityType(
        @Arg('input', () => UpdatemjBizAppsCommonActivityTypeInput) input: UpdatemjBizAppsCommonActivityTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Activity Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonActivityType_)
    async DeletemjBizAppsCommonActivityType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Activity Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Address Links
//****************************************************************************
@ObjectType({ description: "Polymorphic link table connecting Address records to any entity record in the system via EntityID and RecordID" })
export class mjBizAppsCommonAddressLink_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    AddressID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    EntityID?: string;
        
    @Field({nullable: true, description: "Primary key value(s) of the linked record. NVARCHAR(700) to support concatenated composite keys for entities without single-valued primary keys"}) 
    @MaxLength(700)
    RecordID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    AddressTypeID?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this is the primary address for the linked record. Only one address per entity record should be marked primary"}) 
    IsPrimary?: boolean;
        
    @Field(() => Int, {nullable: true, description: "Sort order override for this specific link. When NULL, falls back to AddressType.DefaultRank. Lower values appear first"}) 
    Rank?: number;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(400)
    Address?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Entity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    AddressType?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Address Links
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonAddressLinkInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    AddressID?: string;

    @Field({ nullable: true })
    EntityID?: string;

    @Field({ nullable: true })
    RecordID?: string;

    @Field({ nullable: true })
    AddressTypeID?: string;

    @Field(() => Boolean, { nullable: true })
    IsPrimary?: boolean;

    @Field(() => Int, { nullable: true })
    Rank: number | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Address Links
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonAddressLinkInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    AddressID?: string;

    @Field({ nullable: true })
    EntityID?: string;

    @Field({ nullable: true })
    RecordID?: string;

    @Field({ nullable: true })
    AddressTypeID?: string;

    @Field(() => Boolean, { nullable: true })
    IsPrimary?: boolean;

    @Field(() => Int, { nullable: true })
    Rank?: number | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Address Links
//****************************************************************************
@Resolver(mjBizAppsCommonAddressLink_)
export class mjBizAppsCommonAddressLinkResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonAddressLink_)
    async CreatemjBizAppsCommonAddressLink(
        @Arg('input', () => CreatemjBizAppsCommonAddressLinkInput) input: CreatemjBizAppsCommonAddressLinkInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Address Links', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonAddressLink_)
    async UpdatemjBizAppsCommonAddressLink(
        @Arg('input', () => UpdatemjBizAppsCommonAddressLinkInput) input: UpdatemjBizAppsCommonAddressLinkInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Address Links', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonAddressLink_)
    async DeletemjBizAppsCommonAddressLink(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Address Links', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Address Types
//****************************************************************************
@ObjectType({ description: "Categories of addresses such as Home, Work, Mailing, Billing" })
export class mjBizAppsCommonAddressType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name for the address type"}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of this address type"}) 
    Description?: string;
        
    @Field({nullable: true, description: "Font Awesome icon class for UI display"}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field(() => Int, {nullable: true, description: "Default sort order for this address type in dropdown lists. Lower values appear first. Can be overridden per-record via AddressLink.Rank"}) 
    DefaultRank?: number;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records"}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Address Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonAddressTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field(() => Int, { nullable: true })
    DefaultRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Address Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonAddressTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field(() => Int, { nullable: true })
    DefaultRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Address Types
//****************************************************************************
@Resolver(mjBizAppsCommonAddressType_)
export class mjBizAppsCommonAddressTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonAddressType_)
    async CreatemjBizAppsCommonAddressType(
        @Arg('input', () => CreatemjBizAppsCommonAddressTypeInput) input: CreatemjBizAppsCommonAddressTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Address Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonAddressType_)
    async UpdatemjBizAppsCommonAddressType(
        @Arg('input', () => UpdatemjBizAppsCommonAddressTypeInput) input: UpdatemjBizAppsCommonAddressTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Address Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonAddressType_)
    async DeletemjBizAppsCommonAddressType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Address Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Addresses
//****************************************************************************
@ObjectType({ description: "Standalone physical address records linked to entities via AddressLink for sharing across people and organizations" })
export class mjBizAppsCommonAddress_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Street address line 1. Optional: an address may record only a location (country, region, postal code) before a street line is known."}) 
    @MaxLength(255)
    Line1?: string;
        
    @Field({nullable: true, description: "Street address line 2 (suite, apt, etc.)"}) 
    @MaxLength(255)
    Line2?: string;
        
    @Field({nullable: true, description: "Street address line 3 (additional detail)"}) 
    @MaxLength(255)
    Line3?: string;
        
    @Field({nullable: true, description: "City or locality name. Optional: an address may record only a location (country, region, postal code) before a city is known."}) 
    @MaxLength(100)
    City?: string;
        
    @Field({nullable: true, description: "State, province, or region"}) 
    @MaxLength(100)
    StateProvince?: string;
        
    @Field({nullable: true, description: "Postal or ZIP code"}) 
    @MaxLength(20)
    PostalCode?: string;
        
    @Field({nullable: true, description: "Country code or name, defaults to US"}) 
    @MaxLength(100)
    Country?: string;
        
    @Field(() => Float, {nullable: true, description: "Geographic latitude for mapping"}) 
    Latitude?: number;
        
    @Field(() => Float, {nullable: true, description: "Geographic longitude for mapping"}) 
    Longitude?: number;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "One-line label for the address in US order: Line1, City, State PostalCode, Country. Blank parts are skipped; NULL when every part is blank. Computed and stored; this is the entity name field."}) 
    @MaxLength(400)
    DisplayName?: string;
        
    @Field(() => Float, {nullable: true}) 
    _mj__Latitude?: number;
        
    @Field(() => Float, {nullable: true}) 
    _mj__Longitude?: number;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Addresses
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonAddressInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Line1: string | null;

    @Field({ nullable: true })
    Line2: string | null;

    @Field({ nullable: true })
    Line3: string | null;

    @Field({ nullable: true })
    City: string | null;

    @Field({ nullable: true })
    StateProvince: string | null;

    @Field({ nullable: true })
    PostalCode: string | null;

    @Field({ nullable: true })
    Country?: string;

    @Field(() => Float, { nullable: true })
    Latitude: number | null;

    @Field(() => Float, { nullable: true })
    Longitude: number | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Addresses
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonAddressInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Line1?: string | null;

    @Field({ nullable: true })
    Line2?: string | null;

    @Field({ nullable: true })
    Line3?: string | null;

    @Field({ nullable: true })
    City?: string | null;

    @Field({ nullable: true })
    StateProvince?: string | null;

    @Field({ nullable: true })
    PostalCode?: string | null;

    @Field({ nullable: true })
    Country?: string;

    @Field(() => Float, { nullable: true })
    Latitude?: number | null;

    @Field(() => Float, { nullable: true })
    Longitude?: number | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Addresses
//****************************************************************************
@Resolver(mjBizAppsCommonAddress_)
export class mjBizAppsCommonAddressResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonAddress_)
    async CreatemjBizAppsCommonAddress(
        @Arg('input', () => CreatemjBizAppsCommonAddressInput) input: CreatemjBizAppsCommonAddressInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Addresses', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonAddress_)
    async UpdatemjBizAppsCommonAddress(
        @Arg('input', () => UpdatemjBizAppsCommonAddressInput) input: UpdatemjBizAppsCommonAddressInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Addresses', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonAddress_)
    async DeletemjBizAppsCommonAddress(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Addresses', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Company Sender Identities
//****************************************************************************
@ObjectType({ description: "An address or domain a company may send email as. One row per sender identity; a company can have several." })
export class mjBizAppsCommonCompanySenderIdentity_ {
    @Field({description: "Unique identifier for the sender identity."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "The company that owns this sender identity."}) 
    @MaxLength(36)
    CompanyID?: string;
        
    @Field({nullable: true, description: "What Address holds: Mailbox is one full email address, Domain is a bare domain any address on which may be used."}) 
    @MaxLength(20)
    Kind?: string;
        
    @Field({nullable: true, description: "The sender address, stored trimmed and lower-cased by the entity; a full mailbox when Kind = Mailbox, a bare domain when Kind = Domain. Unique per company."}) 
    @MaxLength(320)
    Address?: string;
        
    @Field({nullable: true, description: "Optional friendly name shown with the address in the From line."}) 
    @MaxLength(200)
    DisplayName?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Marks the company's default sender: at most one per company (UQ_CompanySenderIdentity_Default); only a Mailbox row is a usable default."}) 
    IsDefault?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(50)
    Company?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Company Sender Identities
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonCompanySenderIdentityInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    CompanyID?: string;

    @Field({ nullable: true })
    Kind?: string;

    @Field({ nullable: true })
    Address?: string;

    @Field({ nullable: true })
    DisplayName: string | null;

    @Field(() => Boolean, { nullable: true })
    IsDefault?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Company Sender Identities
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonCompanySenderIdentityInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    CompanyID?: string;

    @Field({ nullable: true })
    Kind?: string;

    @Field({ nullable: true })
    Address?: string;

    @Field({ nullable: true })
    DisplayName?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsDefault?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Company Sender Identities
//****************************************************************************
@Resolver(mjBizAppsCommonCompanySenderIdentity_)
export class mjBizAppsCommonCompanySenderIdentityResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonCompanySenderIdentity_)
    async CreatemjBizAppsCommonCompanySenderIdentity(
        @Arg('input', () => CreatemjBizAppsCommonCompanySenderIdentityInput) input: CreatemjBizAppsCommonCompanySenderIdentityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Company Sender Identities', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonCompanySenderIdentity_)
    async UpdatemjBizAppsCommonCompanySenderIdentity(
        @Arg('input', () => UpdatemjBizAppsCommonCompanySenderIdentityInput) input: UpdatemjBizAppsCommonCompanySenderIdentityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Company Sender Identities', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonCompanySenderIdentity_)
    async DeletemjBizAppsCommonCompanySenderIdentity(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Company Sender Identities', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Consent Purposes
//****************************************************************************
@ObjectType({ description: "What a consent is for. Common seeds the generic purposes, Marketing and Transactional; apps built on Common add their own. Consent is recorded per contact method and purpose, so one email can be opted in for transactional messages and opted out of marketing. Seeded by metadata; add rows rather than columns." })
export class mjBizAppsCommonConsentPurpose_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name of the purpose, unique within the installation."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "What kinds of messages this purpose covers."}) 
    Description?: string;
        
    @Field(() => Int, {nullable: true, description: "Sort order in dropdown lists. Lower values appear first."}) 
    Sequence?: number;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this purpose is offered for new consents. Inactive purposes are hidden from dropdowns but preserved for existing records."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Consent Purposes
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonConsentPurposeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Consent Purposes
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonConsentPurposeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Consent Purposes
//****************************************************************************
@Resolver(mjBizAppsCommonConsentPurpose_)
export class mjBizAppsCommonConsentPurposeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonConsentPurpose_)
    async CreatemjBizAppsCommonConsentPurpose(
        @Arg('input', () => CreatemjBizAppsCommonConsentPurposeInput) input: CreatemjBizAppsCommonConsentPurposeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Consent Purposes', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonConsentPurpose_)
    async UpdatemjBizAppsCommonConsentPurpose(
        @Arg('input', () => UpdatemjBizAppsCommonConsentPurposeInput) input: UpdatemjBizAppsCommonConsentPurposeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Consent Purposes', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonConsentPurpose_)
    async DeletemjBizAppsCommonConsentPurpose(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Consent Purposes', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Contact Method Consent Histories
//****************************************************************************
@ObjectType({ description: "One row per change on a ContactMethodConsent: the status it set, when it took effect in the real world, and where it came from. ContactMethodConsent.ConsentStatus mirrors the row with the latest ConsentStatusAt. A late-arriving change with an older date is kept here but does not change the current status. Deleting the consent deletes its history." })
export class mjBizAppsCommonContactMethodConsentHistory_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ContactMethodConsentID?: string;
        
    @Field({nullable: true, description: "The consent status this change set: Not Specified, Opted In or Opted Out."}) 
    @MaxLength(20)
    NewConsentStatus?: string;
        
    @Field({nullable: true, description: "When the change took effect in the real world (the unsubscribe click, the form submission, the import's own date), not when this row was saved. The row with the latest value is the current status."}) 
    ConsentStatusAt?: Date;
        
    @Field({nullable: true, description: "Where the change came from: Web Form, Unsubscribe Link, Import, Staff or Other. Defaults to Staff, for a change made by a person in the app. The specifics, such as which system an import came from or what Other was, go in ConsentDetails."}) 
    @MaxLength(50)
    ConsentSource?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RecordedByUserID?: string;
        
    @Field({nullable: true, description: "The specifics of the change: which system an import came from, what an Other source was, or evidence such as a form ID or the unsubscribe email's message ID."}) 
    ConsentDetails?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    RecordedByUser?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Method Consent Histories
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonContactMethodConsentHistoryInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ContactMethodConsentID?: string;

    @Field({ nullable: true })
    NewConsentStatus?: string;

    @Field({ nullable: true })
    ConsentStatusAt?: Date;

    @Field({ nullable: true })
    ConsentSource?: string;

    @Field({ nullable: true })
    RecordedByUserID: string | null;

    @Field({ nullable: true })
    ConsentDetails: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Method Consent Histories
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonContactMethodConsentHistoryInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ContactMethodConsentID?: string;

    @Field({ nullable: true })
    NewConsentStatus?: string;

    @Field({ nullable: true })
    ConsentStatusAt?: Date;

    @Field({ nullable: true })
    ConsentSource?: string;

    @Field({ nullable: true })
    RecordedByUserID?: string | null;

    @Field({ nullable: true })
    ConsentDetails?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Contact Method Consent Histories
//****************************************************************************
@Resolver(mjBizAppsCommonContactMethodConsentHistory_)
export class mjBizAppsCommonContactMethodConsentHistoryResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonContactMethodConsentHistory_)
    async CreatemjBizAppsCommonContactMethodConsentHistory(
        @Arg('input', () => CreatemjBizAppsCommonContactMethodConsentHistoryInput) input: CreatemjBizAppsCommonContactMethodConsentHistoryInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Contact Method Consent Histories', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonContactMethodConsentHistory_)
    async UpdatemjBizAppsCommonContactMethodConsentHistory(
        @Arg('input', () => UpdatemjBizAppsCommonContactMethodConsentHistoryInput) input: UpdatemjBizAppsCommonContactMethodConsentHistoryInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Contact Method Consent Histories', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonContactMethodConsentHistory_)
    async DeletemjBizAppsCommonContactMethodConsentHistory(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Contact Method Consent Histories', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Contact Method Consents
//****************************************************************************
@ObjectType({ description: "The current consent for one contact method (an email or phone): for one purpose or, when ConsentPurposeID is null, for anything; as asked by one organization or, when RequestingOrganizationID is null, by anyone on the installation. A contact method has many of these, the way a person has many contact methods, and the most specific row answers: purpose and organization, then purpose, then organization, then the general row. ConsentStatus always equals NewConsentStatus on the ContactMethodConsentHistory row with the latest ConsentStatusAt. Set it through ContactPreferenceEngine, which writes the history row with it. Deleting the contact method deletes its consents." })
export class mjBizAppsCommonContactMethodConsent_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ContactMethodID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ConsentPurposeID?: string;
        
    @Field({nullable: true, description: "The organization that asked for this consent, when the person answered differently for different organizations. Null means the answer applies to anyone on the installation. This is not the owner of the contact method; that is ContactMethod.PersonID or ContactMethod.OrganizationID."}) 
    @MaxLength(36)
    RequestingOrganizationID?: string;
        
    @Field({nullable: true, description: "The current consent: Not Specified, Opted In or Opted Out."}) 
    @MaxLength(20)
    ConsentStatus?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    ContactMethod?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ConsentPurpose?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    RequestingOrganization?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Method Consents
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonContactMethodConsentInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ContactMethodID?: string;

    @Field({ nullable: true })
    ConsentPurposeID: string | null;

    @Field({ nullable: true })
    RequestingOrganizationID: string | null;

    @Field({ nullable: true })
    ConsentStatus?: string;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Method Consents
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonContactMethodConsentInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ContactMethodID?: string;

    @Field({ nullable: true })
    ConsentPurposeID?: string | null;

    @Field({ nullable: true })
    RequestingOrganizationID?: string | null;

    @Field({ nullable: true })
    ConsentStatus?: string;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Contact Method Consents
//****************************************************************************
@Resolver(mjBizAppsCommonContactMethodConsent_)
export class mjBizAppsCommonContactMethodConsentResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonContactMethodConsent_)
    async CreatemjBizAppsCommonContactMethodConsent(
        @Arg('input', () => CreatemjBizAppsCommonContactMethodConsentInput) input: CreatemjBizAppsCommonContactMethodConsentInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Contact Method Consents', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonContactMethodConsent_)
    async UpdatemjBizAppsCommonContactMethodConsent(
        @Arg('input', () => UpdatemjBizAppsCommonContactMethodConsentInput) input: UpdatemjBizAppsCommonContactMethodConsentInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Contact Method Consents', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonContactMethodConsent_)
    async DeletemjBizAppsCommonContactMethodConsent(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Contact Method Consents', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Contact Methods
//****************************************************************************
@ObjectType({ description: "Additional contact methods for people and organizations beyond the primary email and phone fields" })
export class mjBizAppsCommonContactMethod_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    PersonID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    OrganizationID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ContactTypeID?: string;
        
    @Field({nullable: true, description: "The contact value: phone number, email address, URL, social media handle, etc."}) 
    @MaxLength(500)
    Value?: string;
        
    @Field({nullable: true, description: "Descriptive label such as Work cell, Personal Gmail, Corporate LinkedIn"}) 
    @MaxLength(100)
    Label?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this is the primary contact method of its type for the linked person or organization"}) 
    IsPrimary?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    Person?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Organization?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ContactType?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Methods
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonContactMethodInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    PersonID: string | null;

    @Field({ nullable: true })
    OrganizationID: string | null;

    @Field({ nullable: true })
    ContactTypeID?: string;

    @Field({ nullable: true })
    Value?: string;

    @Field({ nullable: true })
    Label: string | null;

    @Field(() => Boolean, { nullable: true })
    IsPrimary?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Methods
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonContactMethodInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    PersonID?: string | null;

    @Field({ nullable: true })
    OrganizationID?: string | null;

    @Field({ nullable: true })
    ContactTypeID?: string;

    @Field({ nullable: true })
    Value?: string;

    @Field({ nullable: true })
    Label?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsPrimary?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Contact Methods
//****************************************************************************
@Resolver(mjBizAppsCommonContactMethod_)
export class mjBizAppsCommonContactMethodResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonContactMethod_)
    async CreatemjBizAppsCommonContactMethod(
        @Arg('input', () => CreatemjBizAppsCommonContactMethodInput) input: CreatemjBizAppsCommonContactMethodInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Contact Methods', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonContactMethod_)
    async UpdatemjBizAppsCommonContactMethod(
        @Arg('input', () => UpdatemjBizAppsCommonContactMethodInput) input: UpdatemjBizAppsCommonContactMethodInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Contact Methods', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonContactMethod_)
    async DeletemjBizAppsCommonContactMethod(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Contact Methods', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Contact Types
//****************************************************************************
@ObjectType({ description: "Categories of contact methods such as Phone, Mobile, Email, LinkedIn, Website" })
export class mjBizAppsCommonContactType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name for the contact type"}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of this contact type"}) 
    Description?: string;
        
    @Field({nullable: true, description: "Font Awesome icon class for UI display"}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field(() => Int, {nullable: true, description: "Sort order in dropdown lists. Lower values appear first"}) 
    DisplayRank?: number;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records"}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    CommunicationBaseMessageTypeID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    CommunicationBaseMessageType?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonContactTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field(() => Int, { nullable: true })
    DisplayRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    CommunicationBaseMessageTypeID: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Contact Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonContactTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field(() => Int, { nullable: true })
    DisplayRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    CommunicationBaseMessageTypeID?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Contact Types
//****************************************************************************
@Resolver(mjBizAppsCommonContactType_)
export class mjBizAppsCommonContactTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonContactType_)
    async CreatemjBizAppsCommonContactType(
        @Arg('input', () => CreatemjBizAppsCommonContactTypeInput) input: CreatemjBizAppsCommonContactTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Contact Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonContactType_)
    async UpdatemjBizAppsCommonContactType(
        @Arg('input', () => UpdatemjBizAppsCommonContactTypeInput) input: UpdatemjBizAppsCommonContactTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Contact Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonContactType_)
    async DeletemjBizAppsCommonContactType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Contact Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: External Identities
//****************************************************************************
@ObjectType({ description: "Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata." })
export class mjBizAppsCommonExternalIdentity_ {
    @Field({description: "Unique identifier for the external identity link."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Foreign key to ExternalIdentityType identifying the external provider system."}) 
    @MaxLength(36)
    ExternalIdentityTypeID?: string;
        
    @Field({nullable: true, description: "Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID)."}) 
    @MaxLength(36)
    PersonID?: string;
        
    @Field({nullable: true, description: "Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID)."}) 
    @MaxLength(36)
    OrganizationID?: string;
        
    @Field({nullable: true, description: "Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug)."}) 
    @MaxLength(255)
    ExternalID?: string;
        
    @Field({nullable: true, description: "Optional direct web URL to the profile or record in the external provider system."}) 
    @MaxLength(1000)
    ExternalURL?: string;
        
    @Field({nullable: true, description: "Resolution status of this external identity link: Matched, NeedsReview, or Rejected."}) 
    @MaxLength(30)
    MatchStatus?: string;
        
    @Field(() => Float, {nullable: true, description: "Optional match confidence score on a 0.0000 to 1.0000 scale."}) 
    MatchConfidence?: number;
        
    @Field({nullable: true, description: "UTC timestamp when this external identity was last refreshed or enriched from the provider."}) 
    LastEnrichedAt?: Date;
        
    @Field({nullable: true, description: "Optional JSON payload storing provider-specific metadata or enrichment attributes."}) 
    RawMetadataJSON?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    ExternalIdentityType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    Person?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Organization?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: External Identities
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonExternalIdentityInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    ExternalIdentityTypeID?: string;

    @Field({ nullable: true })
    PersonID: string | null;

    @Field({ nullable: true })
    OrganizationID: string | null;

    @Field({ nullable: true })
    ExternalID?: string;

    @Field({ nullable: true })
    ExternalURL: string | null;

    @Field({ nullable: true })
    MatchStatus?: string;

    @Field(() => Float, { nullable: true })
    MatchConfidence: number | null;

    @Field({ nullable: true })
    LastEnrichedAt: Date | null;

    @Field({ nullable: true })
    RawMetadataJSON: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: External Identities
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonExternalIdentityInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    ExternalIdentityTypeID?: string;

    @Field({ nullable: true })
    PersonID?: string | null;

    @Field({ nullable: true })
    OrganizationID?: string | null;

    @Field({ nullable: true })
    ExternalID?: string;

    @Field({ nullable: true })
    ExternalURL?: string | null;

    @Field({ nullable: true })
    MatchStatus?: string;

    @Field(() => Float, { nullable: true })
    MatchConfidence?: number | null;

    @Field({ nullable: true })
    LastEnrichedAt?: Date | null;

    @Field({ nullable: true })
    RawMetadataJSON?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: External Identities
//****************************************************************************
@Resolver(mjBizAppsCommonExternalIdentity_)
export class mjBizAppsCommonExternalIdentityResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonExternalIdentity_)
    async CreatemjBizAppsCommonExternalIdentity(
        @Arg('input', () => CreatemjBizAppsCommonExternalIdentityInput) input: CreatemjBizAppsCommonExternalIdentityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: External Identities', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonExternalIdentity_)
    async UpdatemjBizAppsCommonExternalIdentity(
        @Arg('input', () => UpdatemjBizAppsCommonExternalIdentityInput) input: UpdatemjBizAppsCommonExternalIdentityInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: External Identities', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonExternalIdentity_)
    async DeletemjBizAppsCommonExternalIdentity(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: External Identities', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: External Identity Types
//****************************************************************************
@ObjectType({ description: "Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems." })
export class mjBizAppsCommonExternalIdentityType_ {
    @Field({description: "Unique identifier for the external identity provider type."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn)."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn)."}) 
    @MaxLength(50)
    Code?: string;
        
    @Field({nullable: true, description: "Optional description of the external identity system and how identifiers are resolved."}) 
    @MaxLength(500)
    Description?: string;
        
    @Field({nullable: true, description: "Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver)."}) 
    @MaxLength(200)
    DriverClass?: string;
        
    @Field({nullable: true, description: "Base web URL for constructing external profile links when ExternalURL is not explicitly populated."}) 
    @MaxLength(500)
    BaseURL?: string;
        
    @Field({nullable: true, description: "Font Awesome icon class displayed alongside identities of this provider type."}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Indicates whether this external identity provider type is currently active for matching and enrichment."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: External Identity Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonExternalIdentityTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    DriverClass: string | null;

    @Field({ nullable: true })
    BaseURL: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: External Identity Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonExternalIdentityTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    DriverClass?: string | null;

    @Field({ nullable: true })
    BaseURL?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: External Identity Types
//****************************************************************************
@Resolver(mjBizAppsCommonExternalIdentityType_)
export class mjBizAppsCommonExternalIdentityTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonExternalIdentityType_)
    async CreatemjBizAppsCommonExternalIdentityType(
        @Arg('input', () => CreatemjBizAppsCommonExternalIdentityTypeInput) input: CreatemjBizAppsCommonExternalIdentityTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: External Identity Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonExternalIdentityType_)
    async UpdatemjBizAppsCommonExternalIdentityType(
        @Arg('input', () => UpdatemjBizAppsCommonExternalIdentityTypeInput) input: UpdatemjBizAppsCommonExternalIdentityTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: External Identity Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonExternalIdentityType_)
    async DeletemjBizAppsCommonExternalIdentityType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: External Identity Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Job Functions
//****************************************************************************
@ObjectType({ description: "Business job functions (Engineering, Marketing, Sales, etc.) for categorizing roles and career paths." })
export class mjBizAppsCommonJobFunction_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Unique display name of the job function."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of the job function and the roles it encompasses."}) 
    Description?: string;
        
    @Field(() => Int, {nullable: true, description: "Display sort sequence order."}) 
    Sequence?: number;
        
    @Field({nullable: true, description: "Lifecycle status (Active, Inactive) of the job function."}) 
    @MaxLength(20)
    Status?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Job Functions
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonJobFunctionInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Job Functions
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonJobFunctionInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Job Functions
//****************************************************************************
@Resolver(mjBizAppsCommonJobFunction_)
export class mjBizAppsCommonJobFunctionResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonJobFunction_)
    async CreatemjBizAppsCommonJobFunction(
        @Arg('input', () => CreatemjBizAppsCommonJobFunctionInput) input: CreatemjBizAppsCommonJobFunctionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Job Functions', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonJobFunction_)
    async UpdatemjBizAppsCommonJobFunction(
        @Arg('input', () => UpdatemjBizAppsCommonJobFunctionInput) input: UpdatemjBizAppsCommonJobFunctionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Job Functions', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonJobFunction_)
    async DeletemjBizAppsCommonJobFunction(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Job Functions', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Organization Job Crawl Runs
//****************************************************************************
@ObjectType({ description: "Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility." })
export class mjBizAppsCommonOrganizationJobCrawlRun_ {
    @Field({description: "Unique identifier for the job crawl run."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep."}) 
    @MaxLength(36)
    BatchID?: string;
        
    @Field({nullable: true, description: "Foreign key to the Organization crawled."}) 
    @MaxLength(36)
    OrganizationID?: string;
        
    @Field({nullable: true, description: "Foreign key to the OrganizationJobsPage crawled."}) 
    @MaxLength(36)
    OrganizationJobsPageID?: string;
        
    @Field({nullable: true, description: "UTC timestamp when the crawl run started."}) 
    StartedAt?: Date;
        
    @Field({nullable: true, description: "UTC timestamp when the crawl run finished."}) 
    CompletedAt?: Date;
        
    @Field({nullable: true, description: "Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed."}) 
    @MaxLength(30)
    Status?: string;
        
    @Field(() => Int, {nullable: true, description: "Total HTTP pages fetched during this crawl run."}) 
    PagesFetched?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of URLs skipped due to RFC 9309 robots.txt disallow rules."}) 
    RobotsBlockedCount?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of off-site single-organization ATS hops followed during this crawl run."}) 
    ExternalHopsUsed?: number;
        
    @Field(() => Int, {nullable: true, description: "Total valid postings observed on the page during this run."}) 
    PostingsObserved?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of newly opened postings created during this run."}) 
    PostingsOpened?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of newly observed postings linked as 180-day reposts during this run."}) 
    PostingsReposted?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of previously open postings closed during this run."}) 
    PostingsClosed?: number;
        
    @Field(() => Int, {nullable: true, description: "Number of candidate postings rejected or filtered by the 3-layer member job board filter."}) 
    MemberBoardFilteredCount?: number;
        
    @Field(() => Boolean, {nullable: true, description: "True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings."}) 
    EligibleForMissIncrement?: boolean;
        
    @Field({nullable: true, description: "Optional error summary if the crawl run encountered warnings or failed."}) 
    @MaxLength(2000)
    ErrorSummary?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Organization?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Job Crawl Runs
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonOrganizationJobCrawlRunInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    BatchID?: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field({ nullable: true })
    OrganizationJobsPageID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    CompletedAt: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => Int, { nullable: true })
    PagesFetched?: number;

    @Field(() => Int, { nullable: true })
    RobotsBlockedCount?: number;

    @Field(() => Int, { nullable: true })
    ExternalHopsUsed?: number;

    @Field(() => Int, { nullable: true })
    PostingsObserved?: number;

    @Field(() => Int, { nullable: true })
    PostingsOpened?: number;

    @Field(() => Int, { nullable: true })
    PostingsReposted?: number;

    @Field(() => Int, { nullable: true })
    PostingsClosed?: number;

    @Field(() => Int, { nullable: true })
    MemberBoardFilteredCount?: number;

    @Field(() => Boolean, { nullable: true })
    EligibleForMissIncrement?: boolean;

    @Field({ nullable: true })
    ErrorSummary: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Job Crawl Runs
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonOrganizationJobCrawlRunInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    BatchID?: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field({ nullable: true })
    OrganizationJobsPageID?: string;

    @Field({ nullable: true })
    StartedAt?: Date;

    @Field({ nullable: true })
    CompletedAt?: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => Int, { nullable: true })
    PagesFetched?: number;

    @Field(() => Int, { nullable: true })
    RobotsBlockedCount?: number;

    @Field(() => Int, { nullable: true })
    ExternalHopsUsed?: number;

    @Field(() => Int, { nullable: true })
    PostingsObserved?: number;

    @Field(() => Int, { nullable: true })
    PostingsOpened?: number;

    @Field(() => Int, { nullable: true })
    PostingsReposted?: number;

    @Field(() => Int, { nullable: true })
    PostingsClosed?: number;

    @Field(() => Int, { nullable: true })
    MemberBoardFilteredCount?: number;

    @Field(() => Boolean, { nullable: true })
    EligibleForMissIncrement?: boolean;

    @Field({ nullable: true })
    ErrorSummary?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Organization Job Crawl Runs
//****************************************************************************
@Resolver(mjBizAppsCommonOrganizationJobCrawlRun_)
export class mjBizAppsCommonOrganizationJobCrawlRunResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonOrganizationJobCrawlRun_)
    async CreatemjBizAppsCommonOrganizationJobCrawlRun(
        @Arg('input', () => CreatemjBizAppsCommonOrganizationJobCrawlRunInput) input: CreatemjBizAppsCommonOrganizationJobCrawlRunInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Organization Job Crawl Runs', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonOrganizationJobCrawlRun_)
    async UpdatemjBizAppsCommonOrganizationJobCrawlRun(
        @Arg('input', () => UpdatemjBizAppsCommonOrganizationJobCrawlRunInput) input: UpdatemjBizAppsCommonOrganizationJobCrawlRunInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Organization Job Crawl Runs', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonOrganizationJobCrawlRun_)
    async DeletemjBizAppsCommonOrganizationJobCrawlRun(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Organization Job Crawl Runs', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Organization Job Postings
//****************************************************************************
@ObjectType({ description: "Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata." })
export class mjBizAppsCommonOrganizationJobPosting_ {
    @Field({description: "Unique identifier for the organization job posting."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Foreign key to the hiring Organization."}) 
    @MaxLength(36)
    OrganizationID?: string;
        
    @Field({nullable: true, description: "Foreign key to the OrganizationJobsPage from which this posting was observed."}) 
    @MaxLength(36)
    OrganizationJobsPageID?: string;
        
    @Field({nullable: true, description: "Optional ATS or site-specific posting identifier used for stable deduplication."}) 
    @MaxLength(255)
    ExternalPostingKey?: string;
        
    @Field({nullable: true, description: "Canonical URL of the job posting."}) 
    @MaxLength(1000)
    CanonicalURL?: string;
        
    @Field({nullable: true, description: "Raw job title as extracted from the careers page or ATS."}) 
    @MaxLength(300)
    Title?: string;
        
    @Field({nullable: true, description: "Normalized lowercase/trimmed job title used for matching and repost fingerprinting."}) 
    @MaxLength(300)
    NormalizedTitle?: string;
        
    @Field({nullable: true, description: "Optional department or team label extracted from the posting."}) 
    @MaxLength(150)
    Department?: string;
        
    @Field({nullable: true, description: "Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline."}) 
    @MaxLength(36)
    JobFunctionID?: string;
        
    @Field({nullable: true, description: "Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline."}) 
    @MaxLength(36)
    SeniorityLevelID?: string;
        
    @Field(() => Boolean, {nullable: true, description: "True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level)."}) 
    IsExecutiveRole?: boolean;
        
    @Field(() => Boolean, {nullable: true, description: "True strictly when the posting is for the organization's top staff executive role (e.g., CEO, Executive Director, President & CEO)."}) 
    IsTopExecutiveRole?: boolean;
        
    @Field({nullable: true, description: "Location text extracted from the posting."}) 
    @MaxLength(250)
    LocationText?: string;
        
    @Field({nullable: true, description: "Work location mode: OnSite, Hybrid, Remote, or Unknown."}) 
    @MaxLength(20)
    WorkMode?: string;
        
    @Field({nullable: true, description: "Optional employment type label (e.g., Full-Time, Part-Time, Contract)."}) 
    @MaxLength(30)
    EmploymentType?: string;
        
    @Field(() => Float, {nullable: true, description: "Optional minimum stated compensation amount."}) 
    SalaryMin?: number;
        
    @Field(() => Float, {nullable: true, description: "Optional maximum stated compensation amount."}) 
    SalaryMax?: number;
        
    @Field({nullable: true, description: "Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD)."}) 
    @MaxLength(10)
    SalaryCurrency?: string;
        
    @Field({nullable: true, description: "Short sanitized excerpt of the job posting description (up to 2000 characters)."}) 
    @MaxLength(2000)
    DescriptionExcerpt?: string;
        
    @Field({nullable: true, description: "64-character SHA-256 hex hash of the normalized posting content for change detection."}) 
    @MaxLength(64)
    ContentHash?: string;
        
    @Field({nullable: true, description: "64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking."}) 
    @MaxLength(64)
    SignalFingerprint?: string;
        
    @Field({nullable: true, description: "Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived."}) 
    @MaxLength(30)
    Status?: string;
        
    @Field({nullable: true, description: "UTC timestamp when this posting was first observed."}) 
    FirstSeenAt?: Date;
        
    @Field({nullable: true, description: "UTC timestamp when this posting was most recently observed."}) 
    LastSeenAt?: Date;
        
    @Field({nullable: true, description: "UTC timestamp when this posting was closed (required when Status = Closed)."}) 
    ClosedAt?: Date;
        
    @Field({nullable: true, description: "Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected."}) 
    @MaxLength(40)
    CloseReason?: string;
        
    @Field(() => Int, {nullable: true, description: "Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2)."}) 
    ConsecutiveMissCount?: number;
        
    @Field({nullable: true, description: "Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days."}) 
    @MaxLength(36)
    RepostOfJobPostingID?: string;
        
    @Field(() => Int, {nullable: true, description: "Cumulative count of repost generations linked to this role."}) 
    RepostCount?: number;
        
    @Field(() => Boolean, {nullable: true, description: "True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer."}) 
    IsMemberJobBoardSuspect?: boolean;
        
    @Field(() => Float, {nullable: true, description: "Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization's own careers page."}) 
    MemberJobBoardConfidence?: number;
        
    @Field({nullable: true, description: "Employer name extracted from the posting content for cross-checking against the target Organization."}) 
    @MaxLength(250)
    EmployerNameExtracted?: string;
        
    @Field({nullable: true, description: "Brief notes describing job-title classification or member job board filtering rationale."}) 
    @MaxLength(500)
    ClassificationNotes?: string;
        
    @Field({nullable: true, description: "Optional JSON payload containing raw structured fields extracted from the posting."}) 
    RawMetadataJSON?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Organization?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    JobFunction?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    SeniorityLevel?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Job Postings
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonOrganizationJobPostingInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field({ nullable: true })
    OrganizationJobsPageID?: string;

    @Field({ nullable: true })
    ExternalPostingKey: string | null;

    @Field({ nullable: true })
    CanonicalURL?: string;

    @Field({ nullable: true })
    Title?: string;

    @Field({ nullable: true })
    NormalizedTitle?: string;

    @Field({ nullable: true })
    Department: string | null;

    @Field({ nullable: true })
    JobFunctionID: string | null;

    @Field({ nullable: true })
    SeniorityLevelID: string | null;

    @Field(() => Boolean, { nullable: true })
    IsExecutiveRole?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsTopExecutiveRole?: boolean;

    @Field({ nullable: true })
    LocationText: string | null;

    @Field({ nullable: true })
    WorkMode?: string;

    @Field({ nullable: true })
    EmploymentType: string | null;

    @Field(() => Float, { nullable: true })
    SalaryMin: number | null;

    @Field(() => Float, { nullable: true })
    SalaryMax: number | null;

    @Field({ nullable: true })
    SalaryCurrency: string | null;

    @Field({ nullable: true })
    DescriptionExcerpt: string | null;

    @Field({ nullable: true })
    ContentHash?: string;

    @Field({ nullable: true })
    SignalFingerprint?: string;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    FirstSeenAt?: Date;

    @Field({ nullable: true })
    LastSeenAt?: Date;

    @Field({ nullable: true })
    ClosedAt: Date | null;

    @Field({ nullable: true })
    CloseReason: string | null;

    @Field(() => Int, { nullable: true })
    ConsecutiveMissCount?: number;

    @Field({ nullable: true })
    RepostOfJobPostingID: string | null;

    @Field(() => Int, { nullable: true })
    RepostCount?: number;

    @Field(() => Boolean, { nullable: true })
    IsMemberJobBoardSuspect?: boolean;

    @Field(() => Float, { nullable: true })
    MemberJobBoardConfidence: number | null;

    @Field({ nullable: true })
    EmployerNameExtracted: string | null;

    @Field({ nullable: true })
    ClassificationNotes: string | null;

    @Field({ nullable: true })
    RawMetadataJSON: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Job Postings
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonOrganizationJobPostingInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field({ nullable: true })
    OrganizationJobsPageID?: string;

    @Field({ nullable: true })
    ExternalPostingKey?: string | null;

    @Field({ nullable: true })
    CanonicalURL?: string;

    @Field({ nullable: true })
    Title?: string;

    @Field({ nullable: true })
    NormalizedTitle?: string;

    @Field({ nullable: true })
    Department?: string | null;

    @Field({ nullable: true })
    JobFunctionID?: string | null;

    @Field({ nullable: true })
    SeniorityLevelID?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsExecutiveRole?: boolean;

    @Field(() => Boolean, { nullable: true })
    IsTopExecutiveRole?: boolean;

    @Field({ nullable: true })
    LocationText?: string | null;

    @Field({ nullable: true })
    WorkMode?: string;

    @Field({ nullable: true })
    EmploymentType?: string | null;

    @Field(() => Float, { nullable: true })
    SalaryMin?: number | null;

    @Field(() => Float, { nullable: true })
    SalaryMax?: number | null;

    @Field({ nullable: true })
    SalaryCurrency?: string | null;

    @Field({ nullable: true })
    DescriptionExcerpt?: string | null;

    @Field({ nullable: true })
    ContentHash?: string;

    @Field({ nullable: true })
    SignalFingerprint?: string;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    FirstSeenAt?: Date;

    @Field({ nullable: true })
    LastSeenAt?: Date;

    @Field({ nullable: true })
    ClosedAt?: Date | null;

    @Field({ nullable: true })
    CloseReason?: string | null;

    @Field(() => Int, { nullable: true })
    ConsecutiveMissCount?: number;

    @Field({ nullable: true })
    RepostOfJobPostingID?: string | null;

    @Field(() => Int, { nullable: true })
    RepostCount?: number;

    @Field(() => Boolean, { nullable: true })
    IsMemberJobBoardSuspect?: boolean;

    @Field(() => Float, { nullable: true })
    MemberJobBoardConfidence?: number | null;

    @Field({ nullable: true })
    EmployerNameExtracted?: string | null;

    @Field({ nullable: true })
    ClassificationNotes?: string | null;

    @Field({ nullable: true })
    RawMetadataJSON?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Organization Job Postings
//****************************************************************************
@Resolver(mjBizAppsCommonOrganizationJobPosting_)
export class mjBizAppsCommonOrganizationJobPostingResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonOrganizationJobPosting_)
    async CreatemjBizAppsCommonOrganizationJobPosting(
        @Arg('input', () => CreatemjBizAppsCommonOrganizationJobPostingInput) input: CreatemjBizAppsCommonOrganizationJobPostingInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Organization Job Postings', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonOrganizationJobPosting_)
    async UpdatemjBizAppsCommonOrganizationJobPosting(
        @Arg('input', () => UpdatemjBizAppsCommonOrganizationJobPostingInput) input: UpdatemjBizAppsCommonOrganizationJobPostingInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Organization Job Postings', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonOrganizationJobPosting_)
    async DeletemjBizAppsCommonOrganizationJobPosting(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Organization Job Postings', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Organization Jobs Pages
//****************************************************************************
@ObjectType({ description: "Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling." })
export class mjBizAppsCommonOrganizationJobsPage_ {
    @Field({description: "Unique identifier for the monitored organization jobs page."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Foreign key to the Organization whose careers page is being monitored."}) 
    @MaxLength(36)
    OrganizationID?: string;
        
    @Field(() => Int, {nullable: true, description: "Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100)."}) 
    Priority?: number;
        
    @Field({nullable: true, description: "Initial seed URL configured or discovered for this organization careers page."}) 
    @MaxLength(1000)
    SeedURL?: string;
        
    @Field({nullable: true, description: "Final resolved careers landing URL after redirects or discovery."}) 
    @MaxLength(1000)
    ResolvedCareersURL?: string;
        
    @Field({nullable: true, description: "Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor."}) 
    @MaxLength(1000)
    ExternalATSURL?: string;
        
    @Field({nullable: true, description: "Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS)."}) 
    @MaxLength(60)
    ATSVendor?: string;
        
    @Field({nullable: true, description: "Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage."}) 
    @MaxLength(30)
    PageClassification?: string;
        
    @Field({nullable: true, description: "How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory."}) 
    @MaxLength(30)
    DiscoveryMethod?: string;
        
    @Field({nullable: true, description: "Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable."}) 
    @MaxLength(30)
    RobotsPolicyStatus?: string;
        
    @Field({nullable: true, description: "UTC timestamp when robots.txt was last evaluated for this page."}) 
    RobotsLastCheckedAt?: Date;
        
    @Field(() => Int, {nullable: true, description: "Optional per-page crawl delay in milliseconds derived from robots.txt or site policy."}) 
    CrawlDelayMs?: number;
        
    @Field({nullable: true, description: "Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused."}) 
    @MaxLength(30)
    CrawlStatus?: string;
        
    @Field(() => Int, {nullable: true, description: "Count of consecutive failed crawl attempts for backoff and alerting."}) 
    ConsecutiveFailureCount?: number;
        
    @Field({nullable: true, description: "UTC timestamp of the most recent crawl attempt regardless of outcome."}) 
    LastCrawledAt?: Date;
        
    @Field({nullable: true, description: "UTC timestamp of the most recent successful crawl run."}) 
    LastSuccessfulCrawlAt?: Date;
        
    @Field({nullable: true, description: "Earliest UTC timestamp when this page is eligible for its next scheduled crawl."}) 
    NextCrawlAfter?: Date;
        
    @Field({nullable: true, description: "Summary of the most recent error encountered while crawling this page."}) 
    @MaxLength(1000)
    LastError?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Indicates whether this organization jobs page is active for monitoring."}) 
    IsActive?: boolean;
        
    @Field({nullable: true, description: "Optional administrative or classification notes about this careers page."}) 
    Notes?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Organization?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Jobs Pages
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonOrganizationJobsPageInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field(() => Int, { nullable: true })
    Priority?: number;

    @Field({ nullable: true })
    SeedURL?: string;

    @Field({ nullable: true })
    ResolvedCareersURL: string | null;

    @Field({ nullable: true })
    ExternalATSURL: string | null;

    @Field({ nullable: true })
    ATSVendor: string | null;

    @Field({ nullable: true })
    PageClassification?: string;

    @Field({ nullable: true })
    DiscoveryMethod?: string;

    @Field({ nullable: true })
    RobotsPolicyStatus?: string;

    @Field({ nullable: true })
    RobotsLastCheckedAt: Date | null;

    @Field(() => Int, { nullable: true })
    CrawlDelayMs: number | null;

    @Field({ nullable: true })
    CrawlStatus?: string;

    @Field(() => Int, { nullable: true })
    ConsecutiveFailureCount?: number;

    @Field({ nullable: true })
    LastCrawledAt: Date | null;

    @Field({ nullable: true })
    LastSuccessfulCrawlAt: Date | null;

    @Field({ nullable: true })
    NextCrawlAfter: Date | null;

    @Field({ nullable: true })
    LastError: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    Notes: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Jobs Pages
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonOrganizationJobsPageInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    OrganizationID?: string;

    @Field(() => Int, { nullable: true })
    Priority?: number;

    @Field({ nullable: true })
    SeedURL?: string;

    @Field({ nullable: true })
    ResolvedCareersURL?: string | null;

    @Field({ nullable: true })
    ExternalATSURL?: string | null;

    @Field({ nullable: true })
    ATSVendor?: string | null;

    @Field({ nullable: true })
    PageClassification?: string;

    @Field({ nullable: true })
    DiscoveryMethod?: string;

    @Field({ nullable: true })
    RobotsPolicyStatus?: string;

    @Field({ nullable: true })
    RobotsLastCheckedAt?: Date | null;

    @Field(() => Int, { nullable: true })
    CrawlDelayMs?: number | null;

    @Field({ nullable: true })
    CrawlStatus?: string;

    @Field(() => Int, { nullable: true })
    ConsecutiveFailureCount?: number;

    @Field({ nullable: true })
    LastCrawledAt?: Date | null;

    @Field({ nullable: true })
    LastSuccessfulCrawlAt?: Date | null;

    @Field({ nullable: true })
    NextCrawlAfter?: Date | null;

    @Field({ nullable: true })
    LastError?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field({ nullable: true })
    Notes?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Organization Jobs Pages
//****************************************************************************
@Resolver(mjBizAppsCommonOrganizationJobsPage_)
export class mjBizAppsCommonOrganizationJobsPageResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonOrganizationJobsPage_)
    async CreatemjBizAppsCommonOrganizationJobsPage(
        @Arg('input', () => CreatemjBizAppsCommonOrganizationJobsPageInput) input: CreatemjBizAppsCommonOrganizationJobsPageInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Organization Jobs Pages', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonOrganizationJobsPage_)
    async UpdatemjBizAppsCommonOrganizationJobsPage(
        @Arg('input', () => UpdatemjBizAppsCommonOrganizationJobsPageInput) input: UpdatemjBizAppsCommonOrganizationJobsPageInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Organization Jobs Pages', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonOrganizationJobsPage_)
    async DeletemjBizAppsCommonOrganizationJobsPage(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Organization Jobs Pages', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Organization Types
//****************************************************************************
@ObjectType({ description: "Categories of organizations such as Company, Non-Profit, Association, Government" })
export class mjBizAppsCommonOrganizationType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name for the organization type"}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of this organization type"}) 
    Description?: string;
        
    @Field({nullable: true, description: "Font Awesome icon class for UI display"}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field(() => Int, {nullable: true, description: "Sort order in dropdown lists. Lower values appear first"}) 
    DisplayRank?: number;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records"}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonOrganizationTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field(() => Int, { nullable: true })
    DisplayRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organization Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonOrganizationTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field(() => Int, { nullable: true })
    DisplayRank?: number;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Organization Types
//****************************************************************************
@Resolver(mjBizAppsCommonOrganizationType_)
export class mjBizAppsCommonOrganizationTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonOrganizationType_)
    async CreatemjBizAppsCommonOrganizationType(
        @Arg('input', () => CreatemjBizAppsCommonOrganizationTypeInput) input: CreatemjBizAppsCommonOrganizationTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Organization Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonOrganizationType_)
    async UpdatemjBizAppsCommonOrganizationType(
        @Arg('input', () => UpdatemjBizAppsCommonOrganizationTypeInput) input: UpdatemjBizAppsCommonOrganizationTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Organization Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonOrganizationType_)
    async DeletemjBizAppsCommonOrganizationType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Organization Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Organizations
//****************************************************************************
@ObjectType({ description: "Companies, associations, government bodies, and other organizations with hierarchy support" })
export class mjBizAppsCommonOrganization_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Common or display name of the organization"}) 
    @MaxLength(255)
    Name?: string;
        
    @Field({nullable: true, description: "Full legal name if different from display name"}) 
    @MaxLength(255)
    LegalName?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    OrganizationTypeID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ParentID?: string;
        
    @Field({nullable: true, description: "Primary website URL"}) 
    @MaxLength(1000)
    Website?: string;
        
    @Field({nullable: true, description: "Organization logo. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX))."}) 
    LogoURL?: string;
        
    @Field({nullable: true, description: "Description of the organization purpose and scope"}) 
    Description?: string;
        
    @Field({nullable: true, description: "Primary contact email address"}) 
    @MaxLength(255)
    Email?: string;
        
    @Field({nullable: true, description: "Primary phone number"}) 
    @MaxLength(50)
    Phone?: string;
        
    @Field({nullable: true, description: "Date the organization was founded or incorporated"}) 
    FoundedDate?: Date;
        
    @Field({nullable: true, description: "Tax identification number such as EIN"}) 
    @MaxLength(50)
    TaxID?: string;
        
    @Field({nullable: true, description: "Current status: Active, Inactive, or Dissolved"}) 
    @MaxLength(50)
    Status?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "Lower-cased host of Website, without the http(s):// scheme, a leading www. or any path. NULL when Website is empty. Computed and stored, indexed for prefix search by domain."}) 
    @MaxLength(255)
    WebsiteDomain?: string;
        
    @Field({nullable: true, description: "Short name or initials the organization is commonly known by. Searched by the organization pickers as a starts-with match and shown under the name."}) 
    @MaxLength(20)
    Acronym?: string;
        
    @Field({nullable: true, description: "Optional 1:1 foreign key to the MJ: Companies record mirrored by this Organization (enforced unique when non-null via UQ_Organization_LinkedCompanyID). Enables internal legal entities and external client/partner organizations to share Organization as the single canonical entity across BizApps."}) 
    @MaxLength(36)
    LinkedCompanyID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    OrganizationType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    Parent?: string;
        
    @Field({nullable: true}) 
    @MaxLength(50)
    LinkedCompany?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RootParentID?: string;
        
    @Field(() => Int, {nullable: true}) 
    ParentIDDepth?: number;
        
    @Field({nullable: true}) 
    ParentIDPath?: string;
        
    @Field(() => Boolean, {nullable: true}) 
    ParentIDIsLeaf?: boolean;
        
    @Field(() => Int, {nullable: true}) 
    ParentIDChildCount?: number;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    PrimaryAddressLine1?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    PrimaryAddressLine2?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressCity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressState?: string;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    PrimaryAddressPostalCode?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressCountry?: string;
        
    @Field(() => Float, {nullable: true}) 
    PrimaryAddressLatitude?: number;
        
    @Field(() => Float, {nullable: true}) 
    PrimaryAddressLongitude?: number;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    PrimaryEmail?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    PrimaryPhone?: string;
        
    @Field(() => Int, {nullable: true}) 
    ActivePersonCount?: number;
        
    @Field(() => Int, {nullable: true}) 
    ChildOrgCount?: number;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organizations
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonOrganizationInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    LegalName: string | null;

    @Field({ nullable: true })
    OrganizationTypeID: string | null;

    @Field({ nullable: true })
    ParentID: string | null;

    @Field({ nullable: true })
    Website: string | null;

    @Field({ nullable: true })
    LogoURL: string | null;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    Email: string | null;

    @Field({ nullable: true })
    Phone: string | null;

    @Field({ nullable: true })
    FoundedDate: Date | null;

    @Field({ nullable: true })
    TaxID: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Acronym: string | null;

    @Field({ nullable: true })
    LinkedCompanyID: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Organizations
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonOrganizationInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    LegalName?: string | null;

    @Field({ nullable: true })
    OrganizationTypeID?: string | null;

    @Field({ nullable: true })
    ParentID?: string | null;

    @Field({ nullable: true })
    Website?: string | null;

    @Field({ nullable: true })
    LogoURL?: string | null;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    Email?: string | null;

    @Field({ nullable: true })
    Phone?: string | null;

    @Field({ nullable: true })
    FoundedDate?: Date | null;

    @Field({ nullable: true })
    TaxID?: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Acronym?: string | null;

    @Field({ nullable: true })
    LinkedCompanyID?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Organizations
//****************************************************************************
@Resolver(mjBizAppsCommonOrganization_)
export class mjBizAppsCommonOrganizationResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonOrganization_)
    async CreatemjBizAppsCommonOrganization(
        @Arg('input', () => CreatemjBizAppsCommonOrganizationInput) input: CreatemjBizAppsCommonOrganizationInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Organizations', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonOrganization_)
    async UpdatemjBizAppsCommonOrganization(
        @Arg('input', () => UpdatemjBizAppsCommonOrganizationInput) input: UpdatemjBizAppsCommonOrganizationInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Organizations', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonOrganization_)
    async DeletemjBizAppsCommonOrganization(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Organizations', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: People
//****************************************************************************
@ObjectType({ description: "Individual people, optionally linked to MJ system user accounts" })
export class mjBizAppsCommonPerson_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "First (given) name"}) 
    @MaxLength(100)
    FirstName?: string;
        
    @Field({nullable: true, description: "Last (family) name"}) 
    @MaxLength(100)
    LastName?: string;
        
    @Field({nullable: true, description: "Middle name or initial"}) 
    @MaxLength(100)
    MiddleName?: string;
        
    @Field({nullable: true, description: "Name prefix such as Dr., Mr., Ms., Rev."}) 
    @MaxLength(20)
    Prefix?: string;
        
    @Field({nullable: true, description: "Name suffix such as Jr., III, PhD, Esq."}) 
    @MaxLength(20)
    Suffix?: string;
        
    @Field({nullable: true, description: "Nickname or preferred name the person goes by"}) 
    @MaxLength(100)
    PreferredName?: string;
        
    @Field({nullable: true, description: "Professional or job title, e.g. VP of Engineering, Board Director"}) 
    @MaxLength(200)
    Title?: string;
        
    @Field({nullable: true, description: "Primary email address for this person"}) 
    @MaxLength(255)
    Email?: string;
        
    @Field({nullable: true, description: "Primary phone number for this person"}) 
    @MaxLength(50)
    Phone?: string;
        
    @Field({nullable: true, description: "Date of birth"}) 
    DateOfBirth?: Date;
        
    @Field({nullable: true, description: "Gender identity"}) 
    @MaxLength(50)
    Gender?: string;
        
    @Field({nullable: true, description: "Profile photo or avatar. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX))."}) 
    PhotoURL?: string;
        
    @Field({nullable: true, description: "Biographical text or notes about this person"}) 
    Bio?: string;
        
    @Field({nullable: true, description: "Optional foreign key to the MemberJunction core User record (__mj.User) when this person is also an authenticated platform user. Enforced 1:1 via UQ_Person_LinkedUserID where not null. Saving a Person never auto-provisions or modifies MJ Users."}) 
    @MaxLength(36)
    LinkedUserID?: string;
        
    @Field({nullable: true, description: "Current status: Active, Inactive, or Deceased"}) 
    @MaxLength(50)
    Status?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "Current primary seniority level for this person."}) 
    @MaxLength(36)
    SeniorityLevelID?: string;
        
    @Field({nullable: true, description: "Full name for display: FirstName LastName Suffix (\"John Smith Jr.\"). Blank parts are skipped; empty when every part is blank. Computed and stored; this is the entity name field."}) 
    @MaxLength(250)
    DisplayName?: string;
        
    @Field({nullable: true, description: "Lower-cased domain of Email: the text after the first @. NULL when Email is empty, has no @, or has nothing after it. Computed and stored, indexed for prefix search by domain."}) 
    @MaxLength(255)
    EmailDomain?: string;
        
    @Field({nullable: true, description: "Optional self-referential foreign key to the Person record who directly supervises this person."}) 
    @MaxLength(36)
    SupervisorPersonID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    LinkedUser?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    SeniorityLevel?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    SupervisorPerson?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RootSupervisorPersonID?: string;
        
    @Field(() => Int, {nullable: true}) 
    SupervisorPersonIDDepth?: number;
        
    @Field({nullable: true}) 
    SupervisorPersonIDPath?: string;
        
    @Field(() => Boolean, {nullable: true}) 
    SupervisorPersonIDIsLeaf?: boolean;
        
    @Field(() => Int, {nullable: true}) 
    SupervisorPersonIDChildCount?: number;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    PrimaryAddressLine1?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    PrimaryAddressLine2?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressCity?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressState?: string;
        
    @Field({nullable: true}) 
    @MaxLength(20)
    PrimaryAddressPostalCode?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressCountry?: string;
        
    @Field(() => Float, {nullable: true}) 
    PrimaryAddressLatitude?: number;
        
    @Field(() => Float, {nullable: true}) 
    PrimaryAddressLongitude?: number;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryAddressType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    PrimaryEmail?: string;
        
    @Field({nullable: true}) 
    @MaxLength(500)
    PrimaryPhone?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    CurrentOrganizationID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    CurrentOrganizationName?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    CurrentJobTitle?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    PrimaryJobFunctionID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PrimaryJobFunction?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: People
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonPersonInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    FirstName?: string;

    @Field({ nullable: true })
    LastName?: string;

    @Field({ nullable: true })
    MiddleName: string | null;

    @Field({ nullable: true })
    Prefix: string | null;

    @Field({ nullable: true })
    Suffix: string | null;

    @Field({ nullable: true })
    PreferredName: string | null;

    @Field({ nullable: true })
    Title: string | null;

    @Field({ nullable: true })
    Email: string | null;

    @Field({ nullable: true })
    Phone: string | null;

    @Field({ nullable: true })
    DateOfBirth: Date | null;

    @Field({ nullable: true })
    Gender: string | null;

    @Field({ nullable: true })
    PhotoURL: string | null;

    @Field({ nullable: true })
    Bio: string | null;

    @Field({ nullable: true })
    LinkedUserID: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    SeniorityLevelID: string | null;

    @Field({ nullable: true })
    SupervisorPersonID: string | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: People
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonPersonInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    FirstName?: string;

    @Field({ nullable: true })
    LastName?: string;

    @Field({ nullable: true })
    MiddleName?: string | null;

    @Field({ nullable: true })
    Prefix?: string | null;

    @Field({ nullable: true })
    Suffix?: string | null;

    @Field({ nullable: true })
    PreferredName?: string | null;

    @Field({ nullable: true })
    Title?: string | null;

    @Field({ nullable: true })
    Email?: string | null;

    @Field({ nullable: true })
    Phone?: string | null;

    @Field({ nullable: true })
    DateOfBirth?: Date | null;

    @Field({ nullable: true })
    Gender?: string | null;

    @Field({ nullable: true })
    PhotoURL?: string | null;

    @Field({ nullable: true })
    Bio?: string | null;

    @Field({ nullable: true })
    LinkedUserID?: string | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    SeniorityLevelID?: string | null;

    @Field({ nullable: true })
    SupervisorPersonID?: string | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: People
//****************************************************************************
@Resolver(mjBizAppsCommonPerson_)
export class mjBizAppsCommonPersonResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonPerson_)
    async CreatemjBizAppsCommonPerson(
        @Arg('input', () => CreatemjBizAppsCommonPersonInput) input: CreatemjBizAppsCommonPersonInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: People', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonPerson_)
    async UpdatemjBizAppsCommonPerson(
        @Arg('input', () => UpdatemjBizAppsCommonPersonInput) input: UpdatemjBizAppsCommonPersonInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: People', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonPerson_)
    async DeletemjBizAppsCommonPerson(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: People', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Person Job Functions
//****************************************************************************
@ObjectType({ description: "1:M assignment of job functions to a person, supporting plural functions and ranking order." })
export class mjBizAppsCommonPersonJobFunction_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    PersonID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    JobFunctionID?: string;
        
    @Field(() => Int, {nullable: true, description: "Rank order sequence for a person with multiple job functions (Sequence 1 = primary)."}) 
    Sequence?: number;
        
    @Field({nullable: true, description: "Provenance of this function assignment (Manual by user, or Derived by automated pipeline)."}) 
    @MaxLength(20)
    Source?: string;
        
    @Field(() => Float, {nullable: true, description: "Confidence score between 0.0 and 1.0 when derived by an AI feature pipeline."}) 
    Confidence?: number;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    Person?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    JobFunction?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Person Job Functions
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonPersonJobFunctionInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    PersonID?: string;

    @Field({ nullable: true })
    JobFunctionID?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Source?: string;

    @Field(() => Float, { nullable: true })
    Confidence: number | null;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Person Job Functions
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonPersonJobFunctionInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    PersonID?: string;

    @Field({ nullable: true })
    JobFunctionID?: string;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Source?: string;

    @Field(() => Float, { nullable: true })
    Confidence?: number | null;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Person Job Functions
//****************************************************************************
@Resolver(mjBizAppsCommonPersonJobFunction_)
export class mjBizAppsCommonPersonJobFunctionResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonPersonJobFunction_)
    async CreatemjBizAppsCommonPersonJobFunction(
        @Arg('input', () => CreatemjBizAppsCommonPersonJobFunctionInput) input: CreatemjBizAppsCommonPersonJobFunctionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Person Job Functions', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonPersonJobFunction_)
    async UpdatemjBizAppsCommonPersonJobFunction(
        @Arg('input', () => UpdatemjBizAppsCommonPersonJobFunctionInput) input: UpdatemjBizAppsCommonPersonJobFunctionInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Person Job Functions', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonPersonJobFunction_)
    async DeletemjBizAppsCommonPersonJobFunction(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Person Job Functions', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Person Position Change Events
//****************************************************************************
@ObjectType({ description: "Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal." })
export class mjBizAppsCommonPersonPositionChangeEvent_ {
    @Field({description: "Unique identifier for the person position change event."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events."}) 
    @MaxLength(150)
    IdempotencyKey?: string;
        
    @Field({nullable: true, description: "Foreign key to PositionChangeEventType identifying the kind of transition."}) 
    @MaxLength(36)
    PositionChangeEventTypeID?: string;
        
    @Field({nullable: true, description: "Foreign key to PositionChangeMatchMethod indicating how the Person record was matched."}) 
    @MaxLength(36)
    PositionChangeMatchMethodID?: string;
        
    @Field({nullable: true, description: "Optional foreign key to ExternalIdentity when the person was matched through an external identity link."}) 
    @MaxLength(36)
    ExternalIdentityID?: string;
        
    @Field({nullable: true, description: "Foreign key to the Person whose position changed."}) 
    @MaxLength(36)
    PersonID?: string;
        
    @Field({nullable: true, description: "Optional foreign key to the Person's previous Organization."}) 
    @MaxLength(36)
    PreviousOrganizationID?: string;
        
    @Field({nullable: true, description: "Optional foreign key to the Person's new Organization."}) 
    @MaxLength(36)
    NewOrganizationID?: string;
        
    @Field({nullable: true, description: "Person's previous role title prior to this change."}) 
    @MaxLength(255)
    PreviousTitle?: string;
        
    @Field({nullable: true, description: "Person's new role title after this change."}) 
    @MaxLength(255)
    NewTitle?: string;
        
    @Field(() => Boolean, {nullable: true, description: "True when the new position represents the destination organization's top staff executive role."}) 
    IsNewTopExecutive?: boolean;
        
    @Field({nullable: true, description: "Effective date of the position or employer change."}) 
    EffectiveDate?: Date;
        
    @Field(() => Float, {nullable: true, description: "Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window."}) 
    MaxMeaningfulnessScore?: number;
        
    @Field(() => Int, {nullable: true, description: "Count of activities meeting the meaningfulness threshold within the warmth lookback window."}) 
    MeaningfulActivityCount?: number;
        
    @Field({nullable: true, description: "Evaluated alert priority: Critical, High, Medium, or Low."}) 
    @MaxLength(20)
    Priority?: string;
        
    @Field({nullable: true, description: "Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned."}) 
    @MaxLength(30)
    AlertStatus?: string;
        
    @Field({nullable: true, description: "Optional soft reference UUID to a downstream Task created for this position change alert."}) 
    @MaxLength(36)
    TaskID?: string;
        
    @Field({nullable: true, description: "Optional correlation identifier for downstream standing-order or workflow signal dispatch."}) 
    @MaxLength(150)
    StandingOrderSignalID?: string;
        
    @Field({nullable: true, description: "UTC timestamp when this position change event was detected and recorded."}) 
    DetectedAt?: Date;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PositionChangeEventType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    PositionChangeMatchMethod?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    Person?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    PreviousOrganization?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    NewOrganization?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Person Position Change Events
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonPersonPositionChangeEventInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    IdempotencyKey?: string;

    @Field({ nullable: true })
    PositionChangeEventTypeID?: string;

    @Field({ nullable: true })
    PositionChangeMatchMethodID?: string;

    @Field({ nullable: true })
    ExternalIdentityID: string | null;

    @Field({ nullable: true })
    PersonID?: string;

    @Field({ nullable: true })
    PreviousOrganizationID: string | null;

    @Field({ nullable: true })
    NewOrganizationID: string | null;

    @Field({ nullable: true })
    PreviousTitle: string | null;

    @Field({ nullable: true })
    NewTitle: string | null;

    @Field(() => Boolean, { nullable: true })
    IsNewTopExecutive?: boolean;

    @Field({ nullable: true })
    EffectiveDate?: Date;

    @Field(() => Float, { nullable: true })
    MaxMeaningfulnessScore: number | null;

    @Field(() => Int, { nullable: true })
    MeaningfulActivityCount?: number;

    @Field({ nullable: true })
    Priority?: string;

    @Field({ nullable: true })
    AlertStatus?: string;

    @Field({ nullable: true })
    TaskID: string | null;

    @Field({ nullable: true })
    StandingOrderSignalID: string | null;

    @Field({ nullable: true })
    DetectedAt?: Date;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Person Position Change Events
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonPersonPositionChangeEventInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    IdempotencyKey?: string;

    @Field({ nullable: true })
    PositionChangeEventTypeID?: string;

    @Field({ nullable: true })
    PositionChangeMatchMethodID?: string;

    @Field({ nullable: true })
    ExternalIdentityID?: string | null;

    @Field({ nullable: true })
    PersonID?: string;

    @Field({ nullable: true })
    PreviousOrganizationID?: string | null;

    @Field({ nullable: true })
    NewOrganizationID?: string | null;

    @Field({ nullable: true })
    PreviousTitle?: string | null;

    @Field({ nullable: true })
    NewTitle?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsNewTopExecutive?: boolean;

    @Field({ nullable: true })
    EffectiveDate?: Date;

    @Field(() => Float, { nullable: true })
    MaxMeaningfulnessScore?: number | null;

    @Field(() => Int, { nullable: true })
    MeaningfulActivityCount?: number;

    @Field({ nullable: true })
    Priority?: string;

    @Field({ nullable: true })
    AlertStatus?: string;

    @Field({ nullable: true })
    TaskID?: string | null;

    @Field({ nullable: true })
    StandingOrderSignalID?: string | null;

    @Field({ nullable: true })
    DetectedAt?: Date;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Person Position Change Events
//****************************************************************************
@Resolver(mjBizAppsCommonPersonPositionChangeEvent_)
export class mjBizAppsCommonPersonPositionChangeEventResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonPersonPositionChangeEvent_)
    async CreatemjBizAppsCommonPersonPositionChangeEvent(
        @Arg('input', () => CreatemjBizAppsCommonPersonPositionChangeEventInput) input: CreatemjBizAppsCommonPersonPositionChangeEventInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Person Position Change Events', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonPersonPositionChangeEvent_)
    async UpdatemjBizAppsCommonPersonPositionChangeEvent(
        @Arg('input', () => UpdatemjBizAppsCommonPersonPositionChangeEventInput) input: UpdatemjBizAppsCommonPersonPositionChangeEventInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Person Position Change Events', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonPersonPositionChangeEvent_)
    async DeletemjBizAppsCommonPersonPositionChangeEvent(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Person Position Change Events', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Position Change Event Types
//****************************************************************************
@ObjectType({ description: "Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities." })
export class mjBizAppsCommonPositionChangeEventType_ {
    @Field({description: "Unique identifier for the position change event type."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Human-readable display name for the position change event type."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive)."}) 
    @MaxLength(50)
    Code?: string;
        
    @Field({nullable: true, description: "Optional description of when this position change event type is emitted."}) 
    @MaxLength(500)
    Description?: string;
        
    @Field({nullable: true, description: "Font Awesome icon class displayed alongside events of this type."}) 
    @MaxLength(100)
    IconClass?: string;
        
    @Field({nullable: true, description: "Default alert priority for events of this type: Critical, High, Medium, or Low."}) 
    @MaxLength(20)
    DefaultPriority?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Indicates whether this event type is active."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Position Change Event Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonPositionChangeEventTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    IconClass: string | null;

    @Field({ nullable: true })
    DefaultPriority?: string;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Position Change Event Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonPositionChangeEventTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    IconClass?: string | null;

    @Field({ nullable: true })
    DefaultPriority?: string;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Position Change Event Types
//****************************************************************************
@Resolver(mjBizAppsCommonPositionChangeEventType_)
export class mjBizAppsCommonPositionChangeEventTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonPositionChangeEventType_)
    async CreatemjBizAppsCommonPositionChangeEventType(
        @Arg('input', () => CreatemjBizAppsCommonPositionChangeEventTypeInput) input: CreatemjBizAppsCommonPositionChangeEventTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Position Change Event Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonPositionChangeEventType_)
    async UpdatemjBizAppsCommonPositionChangeEventType(
        @Arg('input', () => UpdatemjBizAppsCommonPositionChangeEventTypeInput) input: UpdatemjBizAppsCommonPositionChangeEventTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Position Change Event Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonPositionChangeEventType_)
    async DeletemjBizAppsCommonPositionChangeEventType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Position Change Event Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Position Change Match Methods
//****************************************************************************
@ObjectType({ description: "Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual)." })
export class mjBizAppsCommonPositionChangeMatchMethod_ {
    @Field({description: "Unique identifier for the position change match method."}) 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Human-readable name for the match method."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual)."}) 
    @MaxLength(50)
    Code?: string;
        
    @Field({nullable: true, description: "Optional description of how this match method resolves a person record."}) 
    @MaxLength(500)
    Description?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Indicates whether this match method is active."}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Position Change Match Methods
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonPositionChangeMatchMethodInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Position Change Match Methods
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonPositionChangeMatchMethodInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Code?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Position Change Match Methods
//****************************************************************************
@Resolver(mjBizAppsCommonPositionChangeMatchMethod_)
export class mjBizAppsCommonPositionChangeMatchMethodResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonPositionChangeMatchMethod_)
    async CreatemjBizAppsCommonPositionChangeMatchMethod(
        @Arg('input', () => CreatemjBizAppsCommonPositionChangeMatchMethodInput) input: CreatemjBizAppsCommonPositionChangeMatchMethodInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Position Change Match Methods', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonPositionChangeMatchMethod_)
    async UpdatemjBizAppsCommonPositionChangeMatchMethod(
        @Arg('input', () => UpdatemjBizAppsCommonPositionChangeMatchMethodInput) input: UpdatemjBizAppsCommonPositionChangeMatchMethodInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Position Change Match Methods', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonPositionChangeMatchMethod_)
    async DeletemjBizAppsCommonPositionChangeMatchMethod(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Position Change Match Methods', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Relationship Types
//****************************************************************************
@ObjectType({ description: "Defines types of relationships between people and organizations with directionality and labeling" })
export class mjBizAppsCommonRelationshipType_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Display name for the relationship type, e.g. Employee, Spouse, Partner"}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of this relationship type"}) 
    Description?: string;
        
    @Field({nullable: true, description: "Which entity types this relationship connects: PersonToPerson, PersonToOrganization, or OrganizationToOrganization"}) 
    @MaxLength(50)
    Category?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Whether the relationship has a direction. False for symmetric relationships like Spouse or Partner"}) 
    IsDirectional?: boolean;
        
    @Field({nullable: true, description: "Label describing the From-to-To direction, e.g. is employee of, is parent of"}) 
    @MaxLength(100)
    ForwardLabel?: string;
        
    @Field({nullable: true, description: "Label describing the To-to-From direction, e.g. employs, is child of"}) 
    @MaxLength(100)
    ReverseLabel?: string;
        
    @Field(() => Boolean, {nullable: true, description: "Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records"}) 
    IsActive?: boolean;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Relationship Types
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonRelationshipTypeInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field({ nullable: true })
    Category?: string;

    @Field(() => Boolean, { nullable: true })
    IsDirectional?: boolean;

    @Field({ nullable: true })
    ForwardLabel: string | null;

    @Field({ nullable: true })
    ReverseLabel: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Relationship Types
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonRelationshipTypeInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field({ nullable: true })
    Category?: string;

    @Field(() => Boolean, { nullable: true })
    IsDirectional?: boolean;

    @Field({ nullable: true })
    ForwardLabel?: string | null;

    @Field({ nullable: true })
    ReverseLabel?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsActive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Relationship Types
//****************************************************************************
@Resolver(mjBizAppsCommonRelationshipType_)
export class mjBizAppsCommonRelationshipTypeResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonRelationshipType_)
    async CreatemjBizAppsCommonRelationshipType(
        @Arg('input', () => CreatemjBizAppsCommonRelationshipTypeInput) input: CreatemjBizAppsCommonRelationshipTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Relationship Types', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonRelationshipType_)
    async UpdatemjBizAppsCommonRelationshipType(
        @Arg('input', () => UpdatemjBizAppsCommonRelationshipTypeInput) input: UpdatemjBizAppsCommonRelationshipTypeInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Relationship Types', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonRelationshipType_)
    async DeletemjBizAppsCommonRelationshipType(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Relationship Types', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Relationships
//****************************************************************************
@ObjectType({ description: "Typed, directional links between people and organizations supporting Person-to-Person, Person-to-Organization, and Organization-to-Organization relationships" })
export class mjBizAppsCommonRelationship_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    RelationshipTypeID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    FromPersonID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    FromOrganizationID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ToPersonID?: string;
        
    @Field({nullable: true}) 
    @MaxLength(36)
    ToOrganizationID?: string;
        
    @Field({nullable: true, description: "Contextual title for this specific relationship, e.g. CEO, Primary Contact, Founding Member"}) 
    @MaxLength(255)
    Title?: string;
        
    @Field({nullable: true, description: "Date the relationship began"}) 
    StartDate?: Date;
        
    @Field({nullable: true, description: "Date the relationship ended, if applicable"}) 
    EndDate?: Date;
        
    @Field({nullable: true, description: "Current status: Active, Inactive, or Ended"}) 
    @MaxLength(50)
    Status?: string;
        
    @Field({nullable: true, description: "Additional notes about this relationship"}) 
    Notes?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field({nullable: true, description: "Company-specific job function for this relationship/employment link."}) 
    @MaxLength(36)
    JobFunctionID?: string;
        
    @Field({nullable: true, description: "Company-specific seniority level for this relationship/employment link."}) 
    @MaxLength(36)
    SeniorityLevelID?: string;
        
    @Field(() => Boolean, {nullable: true, description: "True strictly when this relationship represents the organization's top staff executive (such as CEO, Executive Director, President & CEO, Chief Staff Executive, or standalone Managing Director); false for other C-suite direct reports, division heads, vice presidents, non-executive board roles, and individual contributors. Defaults to false."}) 
    IsTopExecutive?: boolean;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    RelationshipType?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    FromPerson?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    FromOrganization?: string;
        
    @Field({nullable: true}) 
    @MaxLength(250)
    ToPerson?: string;
        
    @Field({nullable: true}) 
    @MaxLength(255)
    ToOrganization?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    JobFunction?: string;
        
    @Field({nullable: true}) 
    @MaxLength(100)
    SeniorityLevel?: string;
        
    @Field({nullable: true}) 
    @MaxLength(1000)
    DisplayName?: string;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Relationships
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonRelationshipInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    RelationshipTypeID?: string;

    @Field({ nullable: true })
    FromPersonID: string | null;

    @Field({ nullable: true })
    FromOrganizationID: string | null;

    @Field({ nullable: true })
    ToPersonID: string | null;

    @Field({ nullable: true })
    ToOrganizationID: string | null;

    @Field({ nullable: true })
    Title: string | null;

    @Field({ nullable: true })
    StartDate: Date | null;

    @Field({ nullable: true })
    EndDate: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Notes: string | null;

    @Field({ nullable: true })
    JobFunctionID: string | null;

    @Field({ nullable: true })
    SeniorityLevelID: string | null;

    @Field(() => Boolean, { nullable: true })
    IsTopExecutive?: boolean;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Relationships
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonRelationshipInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    RelationshipTypeID?: string;

    @Field({ nullable: true })
    FromPersonID?: string | null;

    @Field({ nullable: true })
    FromOrganizationID?: string | null;

    @Field({ nullable: true })
    ToPersonID?: string | null;

    @Field({ nullable: true })
    ToOrganizationID?: string | null;

    @Field({ nullable: true })
    Title?: string | null;

    @Field({ nullable: true })
    StartDate?: Date | null;

    @Field({ nullable: true })
    EndDate?: Date | null;

    @Field({ nullable: true })
    Status?: string;

    @Field({ nullable: true })
    Notes?: string | null;

    @Field({ nullable: true })
    JobFunctionID?: string | null;

    @Field({ nullable: true })
    SeniorityLevelID?: string | null;

    @Field(() => Boolean, { nullable: true })
    IsTopExecutive?: boolean;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Relationships
//****************************************************************************
@Resolver(mjBizAppsCommonRelationship_)
export class mjBizAppsCommonRelationshipResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonRelationship_)
    async CreatemjBizAppsCommonRelationship(
        @Arg('input', () => CreatemjBizAppsCommonRelationshipInput) input: CreatemjBizAppsCommonRelationshipInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Relationships', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonRelationship_)
    async UpdatemjBizAppsCommonRelationship(
        @Arg('input', () => UpdatemjBizAppsCommonRelationshipInput) input: UpdatemjBizAppsCommonRelationshipInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Relationships', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonRelationship_)
    async DeletemjBizAppsCommonRelationship(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Relationships', key, options, provider, userPayload, pubSub);
    }
    
}

//****************************************************************************
// ENTITY CLASS for MJ_BizApps_Common: Seniority Levels
//****************************************************************************
@ObjectType({ description: "Career seniority levels carrying rank order (IC, Manager, Director, VP, C-Level) for skill and scope classification." })
export class mjBizAppsCommonSeniorityLevel_ {
    @Field() 
    @MaxLength(36)
    ID: string;
        
    @Field({nullable: true, description: "Unique display name of the seniority level."}) 
    @MaxLength(100)
    Name?: string;
        
    @Field({nullable: true, description: "Detailed description of the seniority level and role expectations."}) 
    Description?: string;
        
    @Field(() => Int, {nullable: true, description: "Rank order sequence from entry-level/IC to executive/C-level."}) 
    Sequence?: number;
        
    @Field({nullable: true, description: "Lifecycle status (Active, Inactive) of the seniority level."}) 
    @MaxLength(20)
    Status?: string;
        
    @Field() 
    _mj__CreatedAt: Date;
        
    @Field() 
    _mj__UpdatedAt: Date;
        
    @Field(() => [String], { nullable: true, description: `Field-level security: when non-null, the fields on this entity the calling user may read. Any other field arriving as null was withheld by the server rather than genuinely empty. Null for callers with no field restrictions.` })
    ReadableFields___?: string[];
        
}

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Seniority Levels
//****************************************************************************
@InputType()
export class CreatemjBizAppsCommonSeniorityLevelInput {
    @Field({ nullable: true })
    ID?: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    

//****************************************************************************
// INPUT TYPE for MJ_BizApps_Common: Seniority Levels
//****************************************************************************
@InputType()
export class UpdatemjBizAppsCommonSeniorityLevelInput {
    @Field()
    ID: string;

    @Field({ nullable: true })
    Name?: string;

    @Field({ nullable: true })
    Description?: string | null;

    @Field(() => Int, { nullable: true })
    Sequence?: number;

    @Field({ nullable: true })
    Status?: string;

    @Field(() => [KeyValuePairInput], { nullable: true })
    OldValues___?: KeyValuePairInput[];

    @Field(() => RestoreContextInput, { nullable: true })
    RestoreContext___?: RestoreContextInput;
}
    
//****************************************************************************
// RESOLVER for MJ_BizApps_Common: Seniority Levels
//****************************************************************************
@Resolver(mjBizAppsCommonSeniorityLevel_)
export class mjBizAppsCommonSeniorityLevelResolver extends ResolverBase {
    @Mutation(() => mjBizAppsCommonSeniorityLevel_)
    async CreatemjBizAppsCommonSeniorityLevel(
        @Arg('input', () => CreatemjBizAppsCommonSeniorityLevelInput) input: CreatemjBizAppsCommonSeniorityLevelInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.CreateRecord('MJ_BizApps_Common: Seniority Levels', input, provider, userPayload, pubSub)
    }
        
    @Mutation(() => mjBizAppsCommonSeniorityLevel_)
    async UpdatemjBizAppsCommonSeniorityLevel(
        @Arg('input', () => UpdatemjBizAppsCommonSeniorityLevelInput) input: UpdatemjBizAppsCommonSeniorityLevelInput,
        @Ctx() { providers, userPayload }: AppContext,
        @PubSub() pubSub: PubSubEngine
    ) {
        const provider = GetReadWriteProvider(providers);
        return this.UpdateRecord('MJ_BizApps_Common: Seniority Levels', input, provider, userPayload, pubSub);
    }
    
    @Mutation(() => mjBizAppsCommonSeniorityLevel_)
    async DeletemjBizAppsCommonSeniorityLevel(@Arg('ID', () => String) ID: string, @Arg('options___', () => DeleteOptionsInput) options: DeleteOptionsInput, @Ctx() { providers, userPayload }: AppContext, @PubSub() pubSub: PubSubEngine) {
        const provider = GetReadWriteProvider(providers);
        const key = new CompositeKey([{FieldName: 'ID', Value: ID}]);
        return this.DeleteRecord('MJ_BizApps_Common: Seniority Levels', key, options, provider, userPayload, pubSub);
    }
    
}
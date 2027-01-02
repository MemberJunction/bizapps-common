import { BaseEntity, EntitySaveOptions, EntityDeleteOptions, CompositeKey, ValidationResult, ValidationErrorInfo, ValidationErrorType, Metadata, ProviderType, DatabaseProviderBase, RunView } from "@memberjunction/core";
import { RegisterClass } from "@memberjunction/global";
export * from '../schemas/__mj_BizAppsCommon.js';
import type {
  mjBizAppsCommonActivityEntityType,
  mjBizAppsCommonActivityFileEntityType,
  mjBizAppsCommonActivityLinkEntityType,
  mjBizAppsCommonActivitySyncConnectionRuleSetEntityType,
  mjBizAppsCommonActivitySyncConnectionEntityType,
  mjBizAppsCommonActivitySyncExclusionEntityType,
  mjBizAppsCommonActivitySyncExtensionEntityType,
  mjBizAppsCommonActivitySyncProviderTypeEntityType,
  mjBizAppsCommonActivitySyncRuleSetEntityType,
  mjBizAppsCommonActivitySyncRuleEntityType,
  mjBizAppsCommonActivitySyncRunDetailEntityType,
  mjBizAppsCommonActivitySyncRunEntityType,
  mjBizAppsCommonActivityTypeEntityType,
  mjBizAppsCommonAddressLinkEntityType,
  mjBizAppsCommonAddressTypeEntityType,
  mjBizAppsCommonAddressEntityType,
  mjBizAppsCommonCompanySenderIdentityEntityType,
  mjBizAppsCommonConsentPurposeEntityType,
  mjBizAppsCommonContactMethodConsentHistoryEntityType,
  mjBizAppsCommonContactMethodConsentEntityType,
  mjBizAppsCommonContactMethodEntityType,
  mjBizAppsCommonContactTypeEntityType,
  mjBizAppsCommonExternalIdentityEntityType,
  mjBizAppsCommonExternalIdentityTypeEntityType,
  mjBizAppsCommonJobFunctionEntityType,
  mjBizAppsCommonOrganizationJobCrawlRunEntityType,
  mjBizAppsCommonOrganizationJobPostingEntityType,
  mjBizAppsCommonOrganizationJobsPageEntityType,
  mjBizAppsCommonOrganizationTypeEntityType,
  mjBizAppsCommonOrganizationEntityType,
  mjBizAppsCommonPersonEntityType,
  mjBizAppsCommonPersonJobFunctionEntityType,
  mjBizAppsCommonPersonPositionChangeEventEntityType,
  mjBizAppsCommonPositionChangeEventTypeEntityType,
  mjBizAppsCommonPositionChangeMatchMethodEntityType,
  mjBizAppsCommonRelationshipTypeEntityType,
  mjBizAppsCommonRelationshipEntityType,
  mjBizAppsCommonSeniorityLevelEntityType
} from '../schemas/__mj_BizAppsCommon.js';

/**
 * MJ_BizApps_Common: Activities - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: Activity
 * * Base View: vwActivities
 * * @description One interaction that happened between people, about records. Timeline card — not a blob store, not a task, not field-level audit. Duration is derived from StartedAt/EndedAt.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activities')
export class mjBizAppsCommonActivityEntity extends BaseEntity<mjBizAppsCommonActivityEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Activity Files
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Activities record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Activities → MJ_BizApps_Common: Activity Files' relationship; edit that row, not this file.
  *
  */
  public readonly Files = this.DeclareRelatedRecords<mjBizAppsCommonActivityFileEntity>({
      Name: 'Files',
        RelatedEntity: 'MJ_BizApps_Common: Activity Files',
        RelatedEntityJoinField: 'ActivityID',
        Load: 'explicit',
        OnRemove: 'delete',
  });


  /**
  * Related records: MJ_BizApps_Common: Activity Links
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Activities record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Activities → MJ_BizApps_Common: Activity Links' relationship; edit that row, not this file.
  *
  */
  public readonly Links = this.DeclareRelatedRecords<mjBizAppsCommonActivityLinkEntity>({
      Name: 'Links',
        RelatedEntity: 'MJ_BizApps_Common: Activity Links',
        RelatedEntityJoinField: 'ActivityID',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: Activities record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activities record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivityEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activities entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MeaningfulnessScore: The meaningfulness score must be a value between 0.00 and 5.00, or left empty.
    * * SentimentScore: The sentiment score must be a value between -1.000 and 1.000, or left empty.
    * * Table-Level: The end date and time of an activity must be on or after its start date and time. This ensures that the duration of the activity is chronologically valid.
    * * Table-Level: Both External ID and Source System must be provided together, or both must be left empty. This ensures that external records are fully identified with both their identifier and their system of origin.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateMeaningfulnessScoreRange(result);
        this.ValidateSentimentScoreRange(result);
        this.ValidateEndedAtAfterStartedAt(result);
        this.ValidateExternalIdAndSourceSystemCoexistence(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The meaningfulness score must be a value between 0.00 and 5.00, or left empty.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    	public ValidateMeaningfulnessScoreRange(result: ValidationResult) {
    		if (this.MeaningfulnessScore != null && (!Number.isFinite(this.MeaningfulnessScore) || this.MeaningfulnessScore < 0.0 || this.MeaningfulnessScore > 5.0)) {
    			result.Errors.push(new ValidationErrorInfo(
    				"MeaningfulnessScore",
    				"Meaningfulness score must be between 0.00 and 5.00.",
    				this.MeaningfulnessScore,
    				ValidationErrorType.Failure
    			));
    		}
    	}

    /**
    * The sentiment score must be a value between -1.000 and 1.000, or left empty.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    	public ValidateSentimentScoreRange(result: ValidationResult) {
    		if (this.SentimentScore != null && (this.SentimentScore < -1.0 || this.SentimentScore > 1.0)) {
    			result.Errors.push(new ValidationErrorInfo(
    				"SentimentScore",
    				"Sentiment score must be between -1.000 and 1.000.",
    				this.SentimentScore,
    				ValidationErrorType.Failure
    			));
    		}
    	}

    /**
    * The end date and time of an activity must be on or after its start date and time. This ensures that the duration of the activity is chronologically valid.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateEndedAtAfterStartedAt(result: ValidationResult) {
    	if (this.EndedAt != null && this.StartedAt != null) {
    		const endedDate = new Date(this.EndedAt);
    		const startedDate = new Date(this.StartedAt);
    		if (endedDate < startedDate) {
    			result.Errors.push(new ValidationErrorInfo(
    				"EndedAt",
    				"The end date and time must be on or after the start date and time.",
    				this.EndedAt,
    				ValidationErrorType.Failure
    			));
    		}
    	}
    }

    /**
    * Both External ID and Source System must be provided together, or both must be left empty. This ensures that external records are fully identified with both their identifier and their system of origin.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateExternalIdAndSourceSystemCoexistence(result: ValidationResult) {
    	const hasExternalID = this.ExternalID != null;
    	const hasSourceSystem = this.SourceSystem != null;
    
    	if (hasExternalID !== hasSourceSystem) {
    		result.Errors.push(new ValidationErrorInfo(
    			"ExternalID",
    			"Both External ID and Source System must be provided together, or both must be left blank.",
    			this.ExternalID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivityTypeID
    * * Display Name: Activity Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Types (vwActivityTypes.ID)
    */
    get ActivityTypeID(): string {
        return this.Get('ActivityTypeID');
    }
    set ActivityTypeID(value: string) {
        this.Set('ActivityTypeID', value);
    }

    /**
    * * Field Name: StartedAt
    * * Display Name: Started At
    * * SQL Data Type: datetimeoffset
    * * Description: Sort key for every timeline. Instant events use the date/time of the event.
    */
    get StartedAt(): Date {
        return this.Get('StartedAt');
    }
    set StartedAt(value: Date) {
        this.Set('StartedAt', value);
    }

    /**
    * * Field Name: EndedAt
    * * Display Name: Ended At
    * * SQL Data Type: datetimeoffset
    * * Description: End of a meeting/call. Leave null for a point-in-time log. Must be >= StartedAt when set. Duration is derived; do not store it.
    */
    get EndedAt(): Date | null {
        return this.Get('EndedAt');
    }
    set EndedAt(value: Date | null) {
        this.Set('EndedAt', value);
    }

    /**
    * * Field Name: Title
    * * Display Name: Title
    * * SQL Data Type: nvarchar(500)
    * * Description: Subject / one-line card title (e.g. Called Jane about renewal).
    */
    get Title(): string {
        return this.Get('Title');
    }
    set Title(value: string) {
        this.Set('Title', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Notes or a short excerpt. Not the full email body — that lives on an ActivityFile of Kind Body.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Direction
    * * Display Name: Direction
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Inbound
    *   * Internal
    *   * Outbound
    * * Description: Inbound, Outbound, or Internal. Channel lives on ActivityType; direction lives here so inbound email is a filter, not a type explosion.
    */
    get Direction(): 'Inbound' | 'Internal' | 'Outbound' {
        return this.Get('Direction');
    }
    set Direction(value: 'Inbound' | 'Internal' | 'Outbound') {
        this.Set('Direction', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Logged
    * * Value List Type: List
    * * Possible Values 
    *   * Cancelled
    *   * Completed
    *   * Failed
    *   * Logged
    *   * Scheduled
    * * Description: Logged (default for a past event), Scheduled, Completed, Cancelled, or Failed.
    */
    get Status(): 'Cancelled' | 'Completed' | 'Failed' | 'Logged' | 'Scheduled' {
        return this.Get('Status');
    }
    set Status(value: 'Cancelled' | 'Completed' | 'Failed' | 'Logged' | 'Scheduled') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: Outcome
    * * Display Name: Outcome
    * * SQL Data Type: nvarchar(40)
    * * Value List Type: List
    * * Possible Values 
    *   * Bounced
    *   * Connected
    *   * Interested
    *   * LeftVoicemail
    *   * NoAnswer
    *   * NoShow
    *   * NotInterested
    * * Description: Optional disposition: Connected, LeftVoicemail, NoAnswer, NoShow, Bounced, Interested, NotInterested. A filter, not a type.
    */
    get Outcome(): 'Bounced' | 'Connected' | 'Interested' | 'LeftVoicemail' | 'NoAnswer' | 'NoShow' | 'NotInterested' | null {
        return this.Get('Outcome');
    }
    set Outcome(value: 'Bounced' | 'Connected' | 'Interested' | 'LeftVoicemail' | 'NoAnswer' | 'NoShow' | 'NotInterested' | null) {
        this.Set('Outcome', value);
    }

    /**
    * * Field Name: Visibility
    * * Display Name: Visibility
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Internal
    * * Value List Type: List
    * * Possible Values 
    *   * Internal
    *   * Private
    * * Description: Internal (anyone who can read a Regarding record) or Private (LoggedByUserID only, until a PermissionEngine domain exists). Manual default is Internal; synced mail should default Private in the engine.
    */
    get Visibility(): 'Internal' | 'Private' {
        return this.Get('Visibility');
    }
    set Visibility(value: 'Internal' | 'Private') {
        this.Set('Visibility', value);
    }

    /**
    * * Field Name: Source
    * * Display Name: Source
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Manual
    * * Value List Type: List
    * * Possible Values 
    *   * Integration
    *   * Manual
    *   * System
    * * Description: How the row was written: Manual, System, or Integration.
    */
    get Source(): 'Integration' | 'Manual' | 'System' {
        return this.Get('Source');
    }
    set Source(value: 'Integration' | 'Manual' | 'System') {
        this.Set('Source', value);
    }

    /**
    * * Field Name: SourceSystem
    * * Display Name: Source System
    * * SQL Data Type: nvarchar(80)
    * * Description: Provider name for idempotent sync (Microsoft365, Gmail, Zoom). Required when ExternalID is set.
    */
    get SourceSystem(): string | null {
        return this.Get('SourceSystem');
    }
    set SourceSystem(value: string | null) {
        this.Set('SourceSystem', value);
    }

    /**
    * * Field Name: ExternalID
    * * Display Name: External ID
    * * SQL Data Type: nvarchar(400)
    * * Description: Provider message/event id. Unique with SourceSystem where set — never dedup by subject.
    */
    get ExternalID(): string | null {
        return this.Get('ExternalID');
    }
    set ExternalID(value: string | null) {
        this.Set('ExternalID', value);
    }

    /**
    * * Field Name: ExternalThreadID
    * * Display Name: External Thread ID
    * * SQL Data Type: nvarchar(400)
    * * Description: Email or calendar thread id used to group replies.
    */
    get ExternalThreadID(): string | null {
        return this.Get('ExternalThreadID');
    }
    set ExternalThreadID(value: string | null) {
        this.Set('ExternalThreadID', value);
    }

    /**
    * * Field Name: ParentActivityID
    * * Display Name: Parent Activity
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activities (vwActivities.ID)
    */
    get ParentActivityID(): string | null {
        return this.Get('ParentActivityID');
    }
    set ParentActivityID(value: string | null) {
        this.Set('ParentActivityID', value);
    }

    /**
    * * Field Name: LoggedByUserID
    * * Display Name: Logged By User
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Users (vwUsers.ID)
    */
    get LoggedByUserID(): string {
        return this.Get('LoggedByUserID');
    }
    set LoggedByUserID(value: string) {
        this.Set('LoggedByUserID', value);
    }

    /**
    * * Field Name: Location
    * * Display Name: Location
    * * SQL Data Type: nvarchar(500)
    * * Description: Meeting place as text. Optional AddressID is the structured location.
    */
    get Location(): string | null {
        return this.Get('Location');
    }
    set Location(value: string | null) {
        this.Set('Location', value);
    }

    /**
    * * Field Name: AddressID
    * * Display Name: Address
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Addresses (vwAddresses.ID)
    */
    get AddressID(): string | null {
        return this.Get('AddressID');
    }
    set AddressID(value: string | null) {
        this.Set('AddressID', value);
    }

    /**
    * * Field Name: ActivitySyncConnectionID
    * * Display Name: Sync Connection
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Connections (vwActivitySyncConnections.ID)
    */
    get ActivitySyncConnectionID(): string | null {
        return this.Get('ActivitySyncConnectionID');
    }
    set ActivitySyncConnectionID(value: string | null) {
        this.Set('ActivitySyncConnectionID', value);
    }

    /**
    * * Field Name: Details
    * * Display Name: Details
    * * SQL Data Type: nvarchar(MAX)
    * * Description: JSON extras that are not query predicates: MessageID, InReplyTo, MeetingURL, Mailbox, Folder, CalendarEventID. See ActivityDetails.
    */
    get Details(): string | null {
        return this.Get('Details');
    }
    set Details(value: string | null) {
        this.Set('Details', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: SentimentScore
    * * Display Name: Sentiment Score
    * * SQL Data Type: decimal(4, 3)
    * * Description: Derived sentiment score for this activity, bounded between -1.000 (most negative) and +1.000 (most positive). Populated by the Activity Tagging and Sentiment feature pipeline.
    */
    get SentimentScore(): number | null {
        return this.Get('SentimentScore');
    }
    set SentimentScore(value: number | null) {
        this.Set('SentimentScore', value);
    }

    /**
    * * Field Name: ArtifactID
    * * Display Name: Artifact ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Artifacts (vwArtifacts.ID)
    * * Description: Optional foreign key to an MJ: Artifacts (MJ Doc) record linked to this activity. Remains NULL for frictionless quick notes, calls, meetings, and emails; populated only when a user explicitly links or expands an activity into a rich MJ Doc.
    */
    get ArtifactID(): string | null {
        return this.Get('ArtifactID');
    }
    set ArtifactID(value: string | null) {
        this.Set('ArtifactID', value);
    }

    /**
    * * Field Name: IsAutoReply
    * * Display Name: Is Auto Reply
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True when an inbound synced message was classified as an automated reply (such as an out-of-office or vacation response). Defaults to false.
    */
    get IsAutoReply(): boolean {
        return this.Get('IsAutoReply');
    }
    set IsAutoReply(value: boolean) {
        this.Set('IsAutoReply', value);
    }

    /**
    * * Field Name: ICalUID
    * * Display Name: iCal UID
    * * SQL Data Type: nvarchar(255)
    * * Description: Lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 characters) for cross-mailbox calendar deduplication and meeting-to-activity timeline correlation. Null for non-calendar or withdrawn activities.
    */
    get ICalUID(): string | null {
        return this.Get('ICalUID');
    }
    set ICalUID(value: string | null) {
        this.Set('ICalUID', value);
    }

    /**
    * * Field Name: MeaningfulnessScore
    * * Display Name: Meaningfulness Score
    * * SQL Data Type: decimal(3, 2)
    * * Description: Derived meaningfulness score for this activity on a 0.00 to 5.00 scale (0 = automated noise or scheduling ping, 5 = deep project or strategic discussion). Null until scored by the Activity Meaningfulness Scoring feature pipeline.
    */
    get MeaningfulnessScore(): number | null {
        return this.Get('MeaningfulnessScore');
    }
    set MeaningfulnessScore(value: number | null) {
        this.Set('MeaningfulnessScore', value);
    }

    /**
    * * Field Name: MeaningfulnessScoredAt
    * * Display Name: Meaningfulness Scored At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when MeaningfulnessScore was last computed by the Activity Meaningfulness Scoring feature pipeline (or explicitly assigned). Null when unscored.
    */
    get MeaningfulnessScoredAt(): Date | null {
        return this.Get('MeaningfulnessScoredAt');
    }
    set MeaningfulnessScoredAt(value: Date | null) {
        this.Set('MeaningfulnessScoredAt', value);
    }

    /**
    * * Field Name: MeaningfulnessReason
    * * Display Name: Meaningfulness Reason
    * * SQL Data Type: nvarchar(250)
    * * Description: Short, strictly non-PII, non-content structural summary explaining MeaningfulnessScore (e.g. "Project meeting with 4 participants" or "Automated scheduling confirmation"). Must never copy private message bodies, email addresses, or personal data.
    */
    get MeaningfulnessReason(): string | null {
        return this.Get('MeaningfulnessReason');
    }
    set MeaningfulnessReason(value: string | null) {
        this.Set('MeaningfulnessReason', value);
    }

    /**
    * * Field Name: ActivityType
    * * Display Name: Activity Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get ActivityType(): string | null {
        return this.Get('ActivityType');
    }

    /**
    * * Field Name: ParentActivity
    * * Display Name: Parent Activity
    * * SQL Data Type: nvarchar(500)
    */
    get ParentActivity(): string | null {
        return this.Get('ParentActivity');
    }

    /**
    * * Field Name: LoggedByUser
    * * Display Name: Logged By
    * * SQL Data Type: nvarchar(100)
    */
    get LoggedByUser(): string | null {
        return this.Get('LoggedByUser');
    }

    /**
    * * Field Name: Address
    * * Display Name: Address Details
    * * SQL Data Type: nvarchar(400)
    */
    get Address(): string | null {
        return this.Get('Address');
    }

    /**
    * * Field Name: ActivitySyncConnection
    * * Display Name: Sync Connection Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncConnection(): string | null {
        return this.Get('ActivitySyncConnection');
    }

    /**
    * * Field Name: Artifact
    * * Display Name: Artifact
    * * SQL Data Type: nvarchar(255)
    */
    get Artifact(): string | null {
        return this.Get('Artifact');
    }

    /**
    * * Field Name: RootParentActivityID
    * * Display Name: Root Parent Activity
    * * SQL Data Type: uniqueidentifier
    */
    get RootParentActivityID(): string | null {
        return this.Get('RootParentActivityID');
    }

    /**
    * * Field Name: ParentActivityIDDepth
    * * Display Name: Hierarchy Depth
    * * SQL Data Type: int
    */
    get ParentActivityIDDepth(): number | null {
        return this.Get('ParentActivityIDDepth');
    }

    /**
    * * Field Name: ParentActivityIDPath
    * * Display Name: Hierarchy Path
    * * SQL Data Type: nvarchar(MAX)
    */
    get ParentActivityIDPath(): string | null {
        return this.Get('ParentActivityIDPath');
    }

    /**
    * * Field Name: ParentActivityIDIsLeaf
    * * Display Name: Is Leaf
    * * SQL Data Type: bit
    */
    get ParentActivityIDIsLeaf(): boolean | null {
        return this.Get('ParentActivityIDIsLeaf');
    }

    /**
    * * Field Name: ParentActivityIDChildCount
    * * Display Name: Child Count
    * * SQL Data Type: int
    */
    get ParentActivityIDChildCount(): number | null {
        return this.Get('ParentActivityIDChildCount');
    }
}


/**
 * MJ_BizApps_Common: Activity Files - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivityFile
 * * Base View: vwActivityFiles
 * * @description Join from an Activity to an MJ File. Kind Body is the full MIME/HTML (at most one per activity); Attachment and Ics are extras. Deleting the activity drops the join, not the File.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Files')
export class mjBizAppsCommonActivityFileEntity extends BaseEntity<mjBizAppsCommonActivityFileEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Files record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Files record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivityFileEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivityID
    * * Display Name: Activity ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activities (vwActivities.ID)
    */
    get ActivityID(): string {
        return this.Get('ActivityID');
    }
    set ActivityID(value: string) {
        this.Set('ActivityID', value);
    }

    /**
    * * Field Name: FileID
    * * Display Name: File ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Files (vwFiles.ID)
    */
    get FileID(): string {
        return this.Get('FileID');
    }
    set FileID(value: string) {
        this.Set('FileID', value);
    }

    /**
    * * Field Name: Kind
    * * Display Name: Kind
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Attachment
    *   * Body
    *   * Ics
    * * Description: Body (full MIME/HTML, at most one per activity), Attachment, or Ics.
    */
    get Kind(): 'Attachment' | 'Body' | 'Ics' {
        return this.Get('Kind');
    }
    set Kind(value: 'Attachment' | 'Body' | 'Ics') {
        this.Set('Kind', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Display order of attachments.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Activity
    * * Display Name: Activity
    * * SQL Data Type: nvarchar(500)
    */
    get Activity(): string | null {
        return this.Get('Activity');
    }

    /**
    * * Field Name: File
    * * Display Name: File
    * * SQL Data Type: nvarchar(500)
    */
    get File(): string | null {
        return this.Get('File');
    }
}


/**
 * MJ_BizApps_Common: Activity Links - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivityLink
 * * Base View: vwActivityLinks
 * * @description Attaches an Activity to a resolved MJ record (EntityID + RecordID) or an unresolved identity (email/phone/external user) the matcher has not stamped yet. Role says whether the link is Regarding, a participant, or an email/meeting mailbox role.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Links')
export class mjBizAppsCommonActivityLinkEntity extends BaseEntity<mjBizAppsCommonActivityLinkEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Links record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Links record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivityLinkEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Links entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: The record must be associated with either an Entity and Record ID pair, or an Identity Kind and Identity Value pair. It cannot have both sets of fields populated, nor can it have a partial mix of these fields.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateEntityOrIdentityExclusivity(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The record must be associated with either an Entity and Record ID pair, or an Identity Kind and Identity Value pair. It cannot have both sets of fields populated, nor can it have a partial mix of these fields.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateEntityOrIdentityExclusivity(result: ValidationResult) {
        const hasEntity = this.EntityID != null;
        const hasRecord = this.RecordID != null;
        const hasIdentityKind = this.IdentityKind != null;
        const hasIdentityValue = this.IdentityValue != null;
    
        const isValidEntityPair = hasEntity && hasRecord && !hasIdentityKind && !hasIdentityValue;
        const isValidIdentityPair = !hasEntity && !hasRecord && hasIdentityKind && hasIdentityValue;
    
        if (!isValidEntityPair && !isValidIdentityPair) {
            result.Errors.push(new ValidationErrorInfo(
                "EntityID",
                "You must provide either both EntityID and RecordID (leaving IdentityKind and IdentityValue empty), or both IdentityKind and IdentityValue (leaving EntityID and RecordID empty). Mixed or incomplete pairs are not allowed.",
                this.EntityID,
                ValidationErrorType.Failure
            ));
        }
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivityID
    * * Display Name: Activity ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activities (vwActivities.ID)
    */
    get ActivityID(): string {
        return this.Get('ActivityID');
    }
    set ActivityID(value: string) {
        this.Set('ActivityID', value);
    }

    /**
    * * Field Name: Role
    * * Display Name: Role
    * * SQL Data Type: nvarchar(30)
    * * Value List Type: List
    * * Possible Values 
    *   * Attendee
    *   * Bcc
    *   * Cc
    *   * From
    *   * LoggedFor
    *   * Organizer
    *   * Participant
    *   * Regarding
    *   * To
    * * Description: Why this record is on the activity: Regarding (what it is about), Participant, From/To/Cc/Bcc, Organizer/Attendee, or LoggedFor (the mailbox it was filed under).
    */
    get Role(): 'Attendee' | 'Bcc' | 'Cc' | 'From' | 'LoggedFor' | 'Organizer' | 'Participant' | 'Regarding' | 'To' {
        return this.Get('Role');
    }
    set Role(value: 'Attendee' | 'Bcc' | 'Cc' | 'From' | 'LoggedFor' | 'Organizer' | 'Participant' | 'Regarding' | 'To') {
        this.Set('Role', value);
    }

    /**
    * * Field Name: EntityID
    * * Display Name: Entity ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Entities (vwEntities.ID)
    */
    get EntityID(): string | null {
        return this.Get('EntityID');
    }
    set EntityID(value: string | null) {
        this.Set('EntityID', value);
    }

    /**
    * * Field Name: RecordID
    * * Display Name: Record ID
    * * SQL Data Type: nvarchar(450)
    * * Description: Primary key of the resolved record. NVARCHAR so composite keys work. Required with EntityID; must be null when the link is an unresolved identity.
    */
    get RecordID(): string | null {
        return this.Get('RecordID');
    }
    set RecordID(value: string | null) {
        this.Set('RecordID', value);
    }

    /**
    * * Field Name: IdentityKind
    * * Display Name: Identity Kind
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Email
    *   * ExternalUser
    *   * Phone
    * * Description: Email, Phone, or ExternalUser. Set with IdentityValue when the participant has not been matched to a Person/Org yet.
    */
    get IdentityKind(): 'Email' | 'ExternalUser' | 'Phone' | null {
        return this.Get('IdentityKind');
    }
    set IdentityKind(value: 'Email' | 'ExternalUser' | 'Phone' | null) {
        this.Set('IdentityKind', value);
    }

    /**
    * * Field Name: IdentityValue
    * * Display Name: Identity Value
    * * SQL Data Type: nvarchar(320)
    * * Description: The unmatched address, phone, or provider user id. A later matcher stamps EntityID/RecordID from ContactMethod.Value and clears these.
    */
    get IdentityValue(): string | null {
        return this.Get('IdentityValue');
    }
    set IdentityValue(value: string | null) {
        this.Set('IdentityValue', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Display order within a role (To, then Cc, …).
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: RecordUUID
    * * Display Name: Record UUID
    * * SQL Data Type: uniqueidentifier
    * * Description: Persisted computed UUID extracted deterministically from RecordID (raw UUID or 'ID|<uuid>' CompositeKey format) for indexed RecordAccessGrant RLS seeks.
    */
    get RecordUUID(): string | null {
        return this.Get('RecordUUID');
    }

    /**
    * * Field Name: Activity
    * * Display Name: Activity
    * * SQL Data Type: nvarchar(500)
    */
    get Activity(): string | null {
        return this.Get('Activity');
    }

    /**
    * * Field Name: Entity
    * * Display Name: Entity
    * * SQL Data Type: nvarchar(255)
    */
    get Entity(): string | null {
        return this.Get('Entity');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Connection Rule Sets - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncConnectionRuleSet
 * * Base View: vwActivitySyncConnectionRuleSets
 * * @description Binds a rule set to a connection, ordered. Many-to-many so a mailbox composes an org-wide baseline, a team overlay, and anything specific to itself — rather than owning one private copy of everything.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Connection Rule Sets')
export class mjBizAppsCommonActivitySyncConnectionRuleSetEntity extends BaseEntity<mjBizAppsCommonActivitySyncConnectionRuleSetEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Connection Rule Sets record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Connection Rule Sets record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncConnectionRuleSetEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivitySyncConnectionID
    * * Display Name: Activity Sync Connection
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Connections (vwActivitySyncConnections.ID)
    */
    get ActivitySyncConnectionID(): string {
        return this.Get('ActivitySyncConnectionID');
    }
    set ActivitySyncConnectionID(value: string) {
        this.Set('ActivitySyncConnectionID', value);
    }

    /**
    * * Field Name: ActivitySyncRuleSetID
    * * Display Name: Activity Sync Rule Set
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Rule Sets (vwActivitySyncRuleSets.ID)
    * * Description: The rule set bound to this connection. A mailbox composes several sets (org baseline, team overlay, mailbox-specific) through this join; Sequence on the binding is the evaluation order.
    */
    get ActivitySyncRuleSetID(): string {
        return this.Get('ActivitySyncRuleSetID');
    }
    set ActivitySyncRuleSetID(value: string) {
        this.Set('ActivitySyncRuleSetID', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Evaluation Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: IsEnabled
    * * Display Name: Is Enabled
    * * SQL Data Type: bit
    * * Default Value: 1
    */
    get IsEnabled(): boolean {
        return this.Get('IsEnabled');
    }
    set IsEnabled(value: boolean) {
        this.Set('IsEnabled', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncConnection
    * * Display Name: Connection Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncConnection(): string | null {
        return this.Get('ActivitySyncConnection');
    }

    /**
    * * Field Name: ActivitySyncRuleSet
    * * Display Name: Rule Set Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncRuleSet(): string | null {
        return this.Get('ActivitySyncRuleSet');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Connections - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncConnection
 * * Base View: vwActivitySyncConnections
 * * @description A mailbox, calendar, or other provider connection that writes Activities. CredentialsRef is an MJ Credentials engine key — never a secret at rest.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Connections')
export class mjBizAppsCommonActivitySyncConnectionEntity extends BaseEntity<mjBizAppsCommonActivitySyncConnectionEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Activity Sync Rules
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Activity Sync Connections record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Activity Sync Connections → MJ_BizApps_Common: Activity Sync Rules' relationship; edit that row, not this file.
  *
  */
  public readonly Rules = this.DeclareRelatedRecords<mjBizAppsCommonActivitySyncRuleEntity>({
      Name: 'Rules',
        RelatedEntity: 'MJ_BizApps_Common: Activity Sync Rules',
        RelatedEntityJoinField: 'ActivitySyncConnectionID',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: Activity Sync Connections record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Connections record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncConnectionEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Connections entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MaxAttachmentBytes: The maximum attachment size limit must be a positive value greater than zero, if it is specified.
    * * Table-Level: If both start and end dates are specified, the end date must be greater than or equal to the start date to ensure logical chronological order.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateMaxAttachmentBytesGreaterThanZero(result);
        this.ValidateEndAtAfterStartAt(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The maximum attachment size limit must be a positive value greater than zero, if it is specified.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateMaxAttachmentBytesGreaterThanZero(result: ValidationResult) {
        if (this.MaxAttachmentBytes != null && this.MaxAttachmentBytes <= 0) {
            result.Errors.push(new ValidationErrorInfo(
                "MaxAttachmentBytes",
                "The maximum attachment size limit must be greater than zero.",
                this.MaxAttachmentBytes,
                ValidationErrorType.Failure
            ));
        }
    }

    /**
    * If both start and end dates are specified, the end date must be greater than or equal to the start date to ensure logical chronological order.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateEndAtAfterStartAt(result: ValidationResult) {
    	if (this.StartAt != null && this.EndAt != null) {
    		if (this.EndAt < this.StartAt) {
    			result.Errors.push(new ValidationErrorInfo(
    				"EndAt",
    				"The end date must be greater than or equal to the start date.",
    				this.EndAt,
    				ValidationErrorType.Failure
    			));
    		}
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(200)
    * * Description: Display name of the connection (e.g. Amith / Microsoft 365).
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Provider
    * * Display Name: Provider
    * * SQL Data Type: nvarchar(40)
    * * Value List Type: List
    * * Possible Values 
    *   * Generic
    *   * Gmail
    *   * Microsoft365
    *   * Zoom
    * * Description: DEPRECATED — use ActivitySyncProviderTypeID. Retained nullable so a published host keeps working; removed in the next major.
    */
    get Provider(): 'Generic' | 'Gmail' | 'Microsoft365' | 'Zoom' | null {
        return this.Get('Provider');
    }
    set Provider(value: 'Generic' | 'Gmail' | 'Microsoft365' | 'Zoom' | null) {
        this.Set('Provider', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Disabled
    *   * Error
    *   * Paused
    * * Description: Active, Paused, Error, or Disabled.
    */
    get Status(): 'Active' | 'Disabled' | 'Error' | 'Paused' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Disabled' | 'Error' | 'Paused') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: Direction
    * * Display Name: Direction
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Inbound
    * * Value List Type: List
    * * Possible Values 
    *   * Bidirectional
    *   * Inbound
    *   * Outbound
    * * Description: Inbound (pull into CRM), Outbound, or Bidirectional.
    */
    get Direction(): 'Bidirectional' | 'Inbound' | 'Outbound' {
        return this.Get('Direction');
    }
    set Direction(value: 'Bidirectional' | 'Inbound' | 'Outbound') {
        this.Set('Direction', value);
    }

    /**
    * * Field Name: OwnerUserID
    * * Display Name: Owner User ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Users (vwUsers.ID)
    */
    get OwnerUserID(): string {
        return this.Get('OwnerUserID');
    }
    set OwnerUserID(value: string) {
        this.Set('OwnerUserID', value);
    }

    /**
    * * Field Name: CredentialsRef
    * * Display Name: Credentials Reference
    * * SQL Data Type: nvarchar(200)
    * * Description: MJ Credentials engine key. NEVER a secret value at rest.
    */
    get CredentialsRef(): string | null {
        return this.Get('CredentialsRef');
    }
    set CredentialsRef(value: string | null) {
        this.Set('CredentialsRef', value);
    }

    /**
    * * Field Name: Mailbox
    * * Display Name: Mailbox
    * * SQL Data Type: nvarchar(320)
    * * Description: Mailbox address this connection reads (jane@acme.com).
    */
    get Mailbox(): string | null {
        return this.Get('Mailbox');
    }
    set Mailbox(value: string | null) {
        this.Set('Mailbox', value);
    }

    /**
    * * Field Name: LastSyncAt
    * * Display Name: Last Sync At
    * * SQL Data Type: datetimeoffset
    * * Description: When the engine last completed a sync for this connection.
    */
    get LastSyncAt(): Date | null {
        return this.Get('LastSyncAt');
    }
    set LastSyncAt(value: Date | null) {
        this.Set('LastSyncAt', value);
    }

    /**
    * * Field Name: LastError
    * * Display Name: Last Error
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Most recent sync error, if Status is Error.
    */
    get LastError(): string | null {
        return this.Get('LastError');
    }
    set LastError(value: string | null) {
        this.Set('LastError', value);
    }

    /**
    * * Field Name: Settings
    * * Display Name: Settings
    * * SQL Data Type: nvarchar(MAX)
    * * Description: JSON provider extras (TenantID, MailboxFolder, CalendarID, IncludeCalendar, IncludeMail). See ActivitySyncConnectionSettings.
    */
    get Settings(): string | null {
        return this.Get('Settings');
    }
    set Settings(value: string | null) {
        this.Set('Settings', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncProviderTypeID
    * * Display Name: Provider Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Provider Types (vwActivitySyncProviderTypes.ID)
    * * Description: The provider type this connection reads. Supersedes the Provider string column, whose CHECK constraint made every new source a migration to Common.
    */
    get ActivitySyncProviderTypeID(): string | null {
        return this.Get('ActivitySyncProviderTypeID');
    }
    set ActivitySyncProviderTypeID(value: string | null) {
        this.Set('ActivitySyncProviderTypeID', value);
    }

    /**
    * * Field Name: StartAt
    * * Display Name: Start At
    * * SQL Data Type: datetimeoffset
    * * Description: Activation window. Combines with Status: a connection syncs only when Status = Active AND now is within [StartAt, EndAt], treating either bound as open when null. Lets a mailbox be provisioned ahead of time, or retired on a date, without anyone remembering to flip a switch.
    */
    get StartAt(): Date | null {
        return this.Get('StartAt');
    }
    set StartAt(value: Date | null) {
        this.Set('StartAt', value);
    }

    /**
    * * Field Name: EndAt
    * * Display Name: End At
    * * SQL Data Type: datetimeoffset
    * * Description: End of the activation window; see StartAt. Null means open-ended.
    */
    get EndAt(): Date | null {
        return this.Get('EndAt');
    }
    set EndAt(value: Date | null) {
        this.Set('EndAt', value);
    }

    /**
    * * Field Name: SkippedContentPolicy
    * * Display Name: Skipped Content Policy
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * FullEncrypted
    *   * None
    *   * SubjectEncrypted
    * * Description: Per-connection override of the provider type's DefaultSkippedContentPolicy. Null inherits. This is the knob for "this one mailbox is sensitive" without changing the estate.
    */
    get SkippedContentPolicy(): 'FullEncrypted' | 'None' | 'SubjectEncrypted' | null {
        return this.Get('SkippedContentPolicy');
    }
    set SkippedContentPolicy(value: 'FullEncrypted' | 'None' | 'SubjectEncrypted' | null) {
        this.Set('SkippedContentPolicy', value);
    }

    /**
    * * Field Name: EncryptionKeyID
    * * Display Name: Encryption Key ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Encryption Keys (vwEncryptionKeys.ID)
    */
    get EncryptionKeyID(): string | null {
        return this.Get('EncryptionKeyID');
    }
    set EncryptionKeyID(value: string | null) {
        this.Set('EncryptionKeyID', value);
    }

    /**
    * * Field Name: StorageProviderID
    * * Display Name: Storage Provider ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: File Storage Providers (vwFileStorageProviders.ID)
    */
    get StorageProviderID(): string | null {
        return this.Get('StorageProviderID');
    }
    set StorageProviderID(value: string | null) {
        this.Set('StorageProviderID', value);
    }

    /**
    * * Field Name: MaxAttachmentBytes
    * * Display Name: Max Attachment Bytes
    * * SQL Data Type: bigint
    */
    get MaxAttachmentBytes(): number | null {
        return this.Get('MaxAttachmentBytes');
    }
    set MaxAttachmentBytes(value: number | null) {
        this.Set('MaxAttachmentBytes', value);
    }

    /**
    * * Field Name: LockedAt
    * * Display Name: Locked At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when the current activity-sync overlap lock was acquired (host clock). Cleared when released.
    */
    get LockedAt(): Date | null {
        return this.Get('LockedAt');
    }
    set LockedAt(value: Date | null) {
        this.Set('LockedAt', value);
    }

    /**
    * * Field Name: LockToken
    * * Display Name: Lock Token
    * * SQL Data Type: uniqueidentifier
    * * Description: Unique UUIDv4 token identifying the active sync run holding the overlap lock. Used for conditional lease renewal and release so a stale worker cannot clear another worker's lock.
    */
    get LockToken(): string | null {
        return this.Get('LockToken');
    }
    set LockToken(value: string | null) {
        this.Set('LockToken', value);
    }

    /**
    * * Field Name: LockedByInstance
    * * Display Name: Locked By Instance
    * * SQL Data Type: nvarchar(255)
    * * Description: Human-readable worker identifier (hostname:pid) holding the overlap lock, recorded for diagnostics.
    */
    get LockedByInstance(): string | null {
        return this.Get('LockedByInstance');
    }
    set LockedByInstance(value: string | null) {
        this.Set('LockedByInstance', value);
    }

    /**
    * * Field Name: LockExpiresAt
    * * Display Name: Lock Expires At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp after which an unreleased overlap lock is considered expired and may be reclaimed by another worker (default 10-minute lease).
    */
    get LockExpiresAt(): Date | null {
        return this.Get('LockExpiresAt');
    }
    set LockExpiresAt(value: Date | null) {
        this.Set('LockExpiresAt', value);
    }

    /**
    * * Field Name: OwnerUser
    * * Display Name: Owner User
    * * SQL Data Type: nvarchar(100)
    */
    get OwnerUser(): string | null {
        return this.Get('OwnerUser');
    }

    /**
    * * Field Name: ActivitySyncProviderType
    * * Display Name: Provider Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get ActivitySyncProviderType(): string | null {
        return this.Get('ActivitySyncProviderType');
    }

    /**
    * * Field Name: EncryptionKey
    * * Display Name: Encryption Key
    * * SQL Data Type: nvarchar(100)
    */
    get EncryptionKey(): string | null {
        return this.Get('EncryptionKey');
    }

    /**
    * * Field Name: StorageProvider
    * * Display Name: Storage Provider
    * * SQL Data Type: nvarchar(50)
    */
    get StorageProvider(): string | null {
        return this.Get('StorageProvider');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Exclusions - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncExclusion
 * * Base View: vwActivitySyncExclusions
 * * @description Never-ingest list, by identity: an email address, a phone number, a social handle, or a whole domain. Rows rather than a delimited string because an exclusion that cannot be queried cannot be audited, and this is precisely what a legal hold, an HR matter or an opt-out has to be able to prove. Scoped to a rule set, or global when ActivitySyncRuleSetID is null.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Exclusions')
export class mjBizAppsCommonActivitySyncExclusionEntity extends BaseEntity<mjBizAppsCommonActivitySyncExclusionEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Exclusions record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Exclusions record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncExclusionEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Exclusions entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: The effective end date must be on or after the effective start date when both dates are provided.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateEffectiveToAfterEffectiveFrom(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The effective end date must be on or after the effective start date when both dates are provided.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateEffectiveToAfterEffectiveFrom(result: ValidationResult) {
    	if (this.EffectiveFrom != null && this.EffectiveTo != null && this.EffectiveTo.getTime() < this.EffectiveFrom.getTime()) {
    		result.Errors.push(new ValidationErrorInfo(
    			"EffectiveTo",
    			"The Effective To date must be greater than or equal to the Effective From date.",
    			this.EffectiveTo,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivitySyncRuleSetID
    * * Display Name: Activity Sync Rule Set
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Rule Sets (vwActivitySyncRuleSets.ID)
    * * Description: Optional rule set this exclusion belongs to. Null means global — the identity is never ingested on any connection. A legal hold or opt-out is usually global; a mailbox-specific mute is not.
    */
    get ActivitySyncRuleSetID(): string | null {
        return this.Get('ActivitySyncRuleSetID');
    }
    set ActivitySyncRuleSetID(value: string | null) {
        this.Set('ActivitySyncRuleSetID', value);
    }

    /**
    * * Field Name: IdentityKind
    * * Display Name: Identity Kind
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Domain
    *   * Email
    *   * Handle
    *   * Phone
    */
    get IdentityKind(): 'Domain' | 'Email' | 'Handle' | 'Phone' {
        return this.Get('IdentityKind');
    }
    set IdentityKind(value: 'Domain' | 'Email' | 'Handle' | 'Phone') {
        this.Set('IdentityKind', value);
    }

    /**
    * * Field Name: IdentityValue
    * * Display Name: Identity Value
    * * SQL Data Type: nvarchar(320)
    */
    get IdentityValue(): string {
        return this.Get('IdentityValue');
    }
    set IdentityValue(value: string) {
        this.Set('IdentityValue', value);
    }

    /**
    * * Field Name: PersonID
    * * Display Name: Person
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    * * Description: Optional link to the Person this identity belongs to. Optional because an address is often excluded before anyone knows whose it is, and because a Person has several ContactMethods — the identity is the durable key here, not the record.
    */
    get PersonID(): string | null {
        return this.Get('PersonID');
    }
    set PersonID(value: string | null) {
        this.Set('PersonID', value);
    }

    /**
    * * Field Name: Reason
    * * Display Name: Reason
    * * SQL Data Type: nvarchar(MAX)
    */
    get Reason(): string | null {
        return this.Get('Reason');
    }
    set Reason(value: string | null) {
        this.Set('Reason', value);
    }

    /**
    * * Field Name: EffectiveFrom
    * * Display Name: Effective From
    * * SQL Data Type: datetimeoffset
    * * Description: Start of the window of MESSAGES this exclusion covers, matched against the item's own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no lower bound. This is deliberately different from ActivitySyncConnection.StartAt, which is evaluated against the clock: setting this to today does not mean "exclude from today onwards", it means "exclude messages dated today or later", so a later backfill of older mail is not covered by it. Item time is also what keeps a re-run reproducible, so the run log can answer which rule excluded a message and give the same answer next time.
    */
    get EffectiveFrom(): Date | null {
        return this.Get('EffectiveFrom');
    }
    set EffectiveFrom(value: Date | null) {
        this.Set('EffectiveFrom', value);
    }

    /**
    * * Field Name: EffectiveTo
    * * Display Name: Effective To
    * * SQL Data Type: datetimeoffset
    * * Description: End of the window of MESSAGES this exclusion covers, matched against the item's own time -- when a message was sent or received, or when a meeting starts -- NOT against the current time. Leave empty for no upper bound. Inclusive of the instant given, matching how ActivitySyncRule DateFrom/DateTo compare. See EffectiveFrom for why this is item time rather than clock time.
    */
    get EffectiveTo(): Date | null {
        return this.Get('EffectiveTo');
    }
    set EffectiveTo(value: Date | null) {
        this.Set('EffectiveTo', value);
    }

    /**
    * * Field Name: IsEnabled
    * * Display Name: Is Enabled
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this exclusion is in force. Unchecked, it is ignored entirely and the messages it names are qualified as if it did not exist.
    */
    get IsEnabled(): boolean {
        return this.Get('IsEnabled');
    }
    set IsEnabled(value: boolean) {
        this.Set('IsEnabled', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncRuleSet
    * * Display Name: Rule Set Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncRuleSet(): string | null {
        return this.Get('ActivitySyncRuleSet');
    }

    /**
    * * Field Name: Person
    * * Display Name: Person Name
    * * SQL Data Type: nvarchar(250)
    */
    get Person(): string | null {
        return this.Get('Person');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Extensions - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncExtension
 * * Base View: vwActivitySyncExtensions
 * * @description Registration of an in-process enrichment plugin that runs inside the Activity write transaction. Common ships this table; each consumer app ships its own rows, so a downstream app adds links (a deal, a campaign) without Common knowing it exists. Extensions ENRICH — they never veto an activity, because qualification has already run and capture must not depend on which apps are installed.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Extensions')
export class mjBizAppsCommonActivitySyncExtensionEntity extends BaseEntity<mjBizAppsCommonActivitySyncExtensionEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Extensions record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Extensions record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncExtensionEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Extensions entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * TimeoutMS: The timeout value must be greater than 0 and less than or equal to 300,000 milliseconds (5 minutes) to ensure a valid and reasonable execution limit.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateTimeoutMSRange(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The timeout value must be greater than 0 and less than or equal to 300,000 milliseconds (5 minutes) to ensure a valid and reasonable execution limit.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateTimeoutMSRange(result: ValidationResult) {
    	if (this.TimeoutMS !== undefined && this.TimeoutMS !== null) {
    		if (this.TimeoutMS <= 0 || this.TimeoutMS > 300000) {
    			result.Errors.push(new ValidationErrorInfo(
    				"TimeoutMS",
    				"Timeout must be greater than 0 and less than or equal to 300,000 milliseconds (5 minutes).",
    				this.TimeoutMS,
    				ValidationErrorType.Failure
    			));
    		}
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(200)
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: DriverClass
    * * Display Name: Driver Class
    * * SQL Data Type: nvarchar(200)
    */
    get DriverClass(): string {
        return this.Get('DriverClass');
    }
    set DriverClass(value: string) {
        this.Set('DriverClass', value);
    }

    /**
    * * Field Name: ActivitySyncConnectionID
    * * Display Name: Activity Sync Connection
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Connections (vwActivitySyncConnections.ID)
    */
    get ActivitySyncConnectionID(): string | null {
        return this.Get('ActivitySyncConnectionID');
    }
    set ActivitySyncConnectionID(value: string | null) {
        this.Set('ActivitySyncConnectionID', value);
    }

    /**
    * * Field Name: ActivitySyncProviderTypeID
    * * Display Name: Activity Sync Provider Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Provider Types (vwActivitySyncProviderTypes.ID)
    * * Description: Optional provider type this extension is registered for. Null means it runs on every connection. A deal-linker that only makes sense on email can bind here rather than being invoked for a phone transcript.
    */
    get ActivitySyncProviderTypeID(): string | null {
        return this.Get('ActivitySyncProviderTypeID');
    }
    set ActivitySyncProviderTypeID(value: string | null) {
        this.Set('ActivitySyncProviderTypeID', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Ascending run order. REQUIRED rather than incidental: two extensions both adding links must not depend on registration order, which varies with package load order and is not reproducible.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: FailurePolicy
    * * Display Name: Failure Policy
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Skip
    * * Value List Type: List
    * * Possible Values 
    *   * Abort
    *   * Skip
    * * Description: What happens when this extension throws. Skip (the default) records the error and commits the activity without the enrichment; Abort rolls the whole write back. Skip is the default because the activity is worth more than the enrichment, and one buggy consumer app must not be able to halt ingestion for every other app on the host.
    */
    get FailurePolicy(): 'Abort' | 'Skip' {
        return this.Get('FailurePolicy');
    }
    set FailurePolicy(value: 'Abort' | 'Skip') {
        this.Set('FailurePolicy', value);
    }

    /**
    * * Field Name: TimeoutMS
    * * Display Name: Timeout (ms)
    * * SQL Data Type: int
    * * Default Value: 5000
    */
    get TimeoutMS(): number {
        return this.Get('TimeoutMS');
    }
    set TimeoutMS(value: number) {
        this.Set('TimeoutMS', value);
    }

    /**
    * * Field Name: IsEnabled
    * * Display Name: Is Enabled
    * * SQL Data Type: bit
    * * Default Value: 1
    */
    get IsEnabled(): boolean {
        return this.Get('IsEnabled');
    }
    set IsEnabled(value: boolean) {
        this.Set('IsEnabled', value);
    }

    /**
    * * Field Name: LastRunAt
    * * Display Name: Last Run At
    * * SQL Data Type: datetimeoffset
    */
    get LastRunAt(): Date | null {
        return this.Get('LastRunAt');
    }
    set LastRunAt(value: Date | null) {
        this.Set('LastRunAt', value);
    }

    /**
    * * Field Name: LastError
    * * Display Name: Last Error
    * * SQL Data Type: nvarchar(MAX)
    */
    get LastError(): string | null {
        return this.Get('LastError');
    }
    set LastError(value: string | null) {
        this.Set('LastError', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncConnection
    * * Display Name: Activity Sync Connection (Name)
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncConnection(): string | null {
        return this.Get('ActivitySyncConnection');
    }

    /**
    * * Field Name: ActivitySyncProviderType
    * * Display Name: Activity Sync Provider Type (Name)
    * * SQL Data Type: nvarchar(100)
    */
    get ActivitySyncProviderType(): string | null {
        return this.Get('ActivitySyncProviderType');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Provider Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncProviderType
 * * Base View: vwActivitySyncProviderTypes
 * * @description A kind of activity source (Microsoft365, Gmail, Twilio SMS, LinkedIn, …). Provider identity is DATA, not a CHECK constraint, so a new source is a new plugin package plus a metadata row — never a migration to Common. Also carries the DEFAULTS an operator should set once per provider rather than per mailbox: storage, encryption key, attachment cap, and what an undecided qualification verdict means.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Provider Types')
export class mjBizAppsCommonActivitySyncProviderTypeEntity extends BaseEntity<mjBizAppsCommonActivitySyncProviderTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Provider Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Provider Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncProviderTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Provider Types entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * DefaultMaxAttachmentBytes: The default maximum attachment size must be greater than zero if it is specified.
    * * Table-Level: A default encryption key must be specified unless the default skipped content policy is set to 'None'.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateDefaultMaxAttachmentBytesGreaterThanZero(result);
        this.ValidateDefaultEncryptionKeyForSkippedContentPolicy(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * The default maximum attachment size must be greater than zero if it is specified.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateDefaultMaxAttachmentBytesGreaterThanZero(result: ValidationResult) {
        if (this.DefaultMaxAttachmentBytes != null && this.DefaultMaxAttachmentBytes <= 0) {
            result.Errors.push(new ValidationErrorInfo(
                "DefaultMaxAttachmentBytes",
                "The default maximum attachment size must be greater than 0 bytes.",
                this.DefaultMaxAttachmentBytes,
                ValidationErrorType.Failure
            ));
        }
    }

    /**
    * A default encryption key must be specified unless the default skipped content policy is set to 'None'.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateDefaultEncryptionKeyForSkippedContentPolicy(result: ValidationResult) {
    	if (this.DefaultSkippedContentPolicy !== "None" && this.DefaultEncryptionKeyID == null) {
    		result.Errors.push(new ValidationErrorInfo(
    			"DefaultEncryptionKeyID",
    			"A default encryption key must be specified when the default skipped content policy is not set to 'None'.",
    			this.DefaultEncryptionKeyID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Code
    * * Display Name: Code
    * * SQL Data Type: nvarchar(60)
    */
    get Code(): string {
        return this.Get('Code');
    }
    set Code(value: string) {
        this.Set('Code', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: DriverClass
    * * Display Name: Driver Class
    * * SQL Data Type: nvarchar(200)
    */
    get DriverClass(): string | null {
        return this.Get('DriverClass');
    }
    set DriverClass(value: string | null) {
        this.Set('DriverClass', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: SupportedKinds
    * * Display Name: Supported Kinds
    * * SQL Data Type: nvarchar(MAX)
    */
    get SupportedKinds(): string | null {
        return this.Get('SupportedKinds');
    }
    set SupportedKinds(value: string | null) {
        this.Set('SupportedKinds', value);
    }

    /**
    * * Field Name: DefaultQualificationPolicy
    * * Display Name: Default Qualification Policy
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Exclude
    * * Value List Type: List
    * * Possible Values 
    *   * Exclude
    *   * Include
    * * Description: What an Undecided qualification verdict means for this provider once every rule stage has abstained. Exclude (the default) fails CLOSED — correct for anything mailbox-shaped, where capturing a private message is worse than missing a business one.
    */
    get DefaultQualificationPolicy(): 'Exclude' | 'Include' {
        return this.Get('DefaultQualificationPolicy');
    }
    set DefaultQualificationPolicy(value: 'Exclude' | 'Include') {
        this.Set('DefaultQualificationPolicy', value);
    }

    /**
    * * Field Name: DefaultSkippedContentPolicy
    * * Display Name: Default Skipped Content Policy
    * * SQL Data Type: nvarchar(20)
    * * Default Value: None
    * * Value List Type: List
    * * Possible Values 
    *   * FullEncrypted
    *   * None
    *   * SubjectEncrypted
    * * Description: Whether a SKIPPED message may have content retained for audit, and how much. None keeps only the opaque external id and the decision. SubjectEncrypted and FullEncrypted additionally keep ciphertext, and are only valid with DefaultEncryptionKeyID set — enforced by CK_ActivitySyncProviderType_KeyRequired. Overridable per connection.
    */
    get DefaultSkippedContentPolicy(): 'FullEncrypted' | 'None' | 'SubjectEncrypted' {
        return this.Get('DefaultSkippedContentPolicy');
    }
    set DefaultSkippedContentPolicy(value: 'FullEncrypted' | 'None' | 'SubjectEncrypted') {
        this.Set('DefaultSkippedContentPolicy', value);
    }

    /**
    * * Field Name: DefaultEncryptionKeyID
    * * Display Name: Default Encryption Key ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Encryption Keys (vwEncryptionKeys.ID)
    */
    get DefaultEncryptionKeyID(): string | null {
        return this.Get('DefaultEncryptionKeyID');
    }
    set DefaultEncryptionKeyID(value: string | null) {
        this.Set('DefaultEncryptionKeyID', value);
    }

    /**
    * * Field Name: DefaultStorageProviderID
    * * Display Name: Default Storage Provider ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: File Storage Providers (vwFileStorageProviders.ID)
    */
    get DefaultStorageProviderID(): string | null {
        return this.Get('DefaultStorageProviderID');
    }
    set DefaultStorageProviderID(value: string | null) {
        this.Set('DefaultStorageProviderID', value);
    }

    /**
    * * Field Name: DefaultMaxAttachmentBytes
    * * Display Name: Default Max Attachment Bytes
    * * SQL Data Type: bigint
    */
    get DefaultMaxAttachmentBytes(): number | null {
        return this.Get('DefaultMaxAttachmentBytes');
    }
    set DefaultMaxAttachmentBytes(value: number | null) {
        this.Set('DefaultMaxAttachmentBytes', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: IsSystem
    * * Display Name: Is System
    * * SQL Data Type: bit
    * * Default Value: 0
    */
    get IsSystem(): boolean {
        return this.Get('IsSystem');
    }
    set IsSystem(value: boolean) {
        this.Set('IsSystem', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this connector type may run. Unchecked, every connection using it refuses on its next fleet tick and reports Status = Error with the reason, rather than appearing to sync -- and each returns to Active by itself once the type is re-enabled and a run succeeds. Nothing is read from any mailbox while it is off.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: CalendarDriverClass
    * * Display Name: Calendar Driver Class
    * * SQL Data Type: nvarchar(200)
    */
    get CalendarDriverClass(): string | null {
        return this.Get('CalendarDriverClass');
    }
    set CalendarDriverClass(value: string | null) {
        this.Set('CalendarDriverClass', value);
    }

    /**
    * * Field Name: DefaultEncryptionKey
    * * Display Name: Default Encryption Key
    * * SQL Data Type: nvarchar(100)
    */
    get DefaultEncryptionKey(): string | null {
        return this.Get('DefaultEncryptionKey');
    }

    /**
    * * Field Name: DefaultStorageProvider
    * * Display Name: Default Storage Provider
    * * SQL Data Type: nvarchar(50)
    */
    get DefaultStorageProvider(): string | null {
        return this.Get('DefaultStorageProvider');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Rule Sets - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncRuleSet
 * * Base View: vwActivitySyncRuleSets
 * * @description A NAMED, REUSABLE set of rules bound to many connections. Rules used to hang off a single connection, so an org-wide prohibition had to be retyped for every mailbox and a new mailbox started with none — governance by copy-paste. A rule set is authored once and bound wherever it applies.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Rule Sets')
export class mjBizAppsCommonActivitySyncRuleSetEntity extends BaseEntity<mjBizAppsCommonActivitySyncRuleSetEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Rule Sets record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Rule Sets record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncRuleSetEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(200)
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: ActivitySyncProviderTypeID
    * * Display Name: Activity Sync Provider Type ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Provider Types (vwActivitySyncProviderTypes.ID)
    * * Description: Optional provider type this rule set is written for. Null means the set applies regardless of source — an org-wide prohibition does not care whether the mailbox is Microsoft365 or Gmail.
    */
    get ActivitySyncProviderTypeID(): string | null {
        return this.Get('ActivitySyncProviderTypeID');
    }
    set ActivitySyncProviderTypeID(value: string | null) {
        this.Set('ActivitySyncProviderTypeID', value);
    }

    /**
    * * Field Name: InternalDomains
    * * Display Name: Internal Domains
    * * SQL Data Type: nvarchar(MAX)
    * * Description: JSON array of the domains this deployment considers INTERNAL, e.g. ["bluecypress.io"]. Required for any rule using ParticipantScope: "internal" is a property of the deployment, not of a message. Held on the rule set so one definition serves every mailbox bound to it.
    */
    get InternalDomains(): string | null {
        return this.Get('InternalDomains');
    }
    set InternalDomains(value: string | null) {
        this.Set('InternalDomains', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: IsEnabled
    * * Display Name: Is Enabled
    * * SQL Data Type: bit
    * * Default Value: 1
    */
    get IsEnabled(): boolean {
        return this.Get('IsEnabled');
    }
    set IsEnabled(value: boolean) {
        this.Set('IsEnabled', value);
    }

    /**
    * * Field Name: IsSystem
    * * Display Name: Is System
    * * SQL Data Type: bit
    * * Default Value: 0
    */
    get IsSystem(): boolean {
        return this.Get('IsSystem');
    }
    set IsSystem(value: boolean) {
        this.Set('IsSystem', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncProviderType
    * * Display Name: Activity Sync Provider Type
    * * SQL Data Type: nvarchar(100)
    */
    get ActivitySyncProviderType(): string | null {
        return this.Get('ActivitySyncProviderType');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Rules - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncRule
 * * Base View: vwActivitySyncRules
 * * @description Include/exclude rule for an ActivitySyncConnection: type, direction, date window, attachments, plus a JSON Filter (folders, domains, participant-must-match-ContactMethod).
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Rules')
export class mjBizAppsCommonActivitySyncRuleEntity extends BaseEntity<mjBizAppsCommonActivitySyncRuleEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Rules record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Rules record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncRuleEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Rules entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MaxAttachmentBytes: If a maximum attachment size limit is specified, it must be a positive number greater than zero.
    * * Table-Level: Exactly one of Activity Sync Connection or Activity Sync Rule Set must be specified. You cannot provide both, and you cannot leave both empty.
    * * Table-Level: The end date must be on or after the start date when both dates are provided.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateMaxAttachmentBytesGreaterThanZero(result);
        this.ValidateActivitySyncConnectionOrRuleSetRequired(result);
        this.ValidateDateToAfterOrEqualDateFrom(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * If a maximum attachment size limit is specified, it must be a positive number greater than zero.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateMaxAttachmentBytesGreaterThanZero(result: ValidationResult) {
    	if (this.MaxAttachmentBytes != null && this.MaxAttachmentBytes <= 0) {
    		result.Errors.push(new ValidationErrorInfo(
    			"MaxAttachmentBytes",
    			"The maximum attachment size must be greater than 0 bytes.",
    			this.MaxAttachmentBytes,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * Exactly one of Activity Sync Connection or Activity Sync Rule Set must be specified. You cannot provide both, and you cannot leave both empty.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateActivitySyncConnectionOrRuleSetRequired(result: ValidationResult) {
    	const hasRuleSet = this.ActivitySyncRuleSetID != null;
    	const hasConnection = this.ActivitySyncConnectionID != null;
    
    	if ((hasRuleSet && hasConnection) || (!hasRuleSet && !hasConnection)) {
    		result.Errors.push(new ValidationErrorInfo(
    			"ActivitySyncConnectionID",
    			"Exactly one of Activity Sync Connection or Activity Sync Rule Set must be specified.",
    			this.ActivitySyncConnectionID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * The end date must be on or after the start date when both dates are provided.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateDateToAfterOrEqualDateFrom(result: ValidationResult) {
    	if (this.DateFrom != null && this.DateTo != null) {
    		if (this.DateTo < this.DateFrom) {
    			result.Errors.push(new ValidationErrorInfo(
    				"DateTo",
    				"The end date (DateTo) must be on or after the start date (DateFrom).",
    				this.DateTo,
    				ValidationErrorType.Failure
    			));
    		}
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivitySyncConnectionID
    * * Display Name: Sync Connection
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Connections (vwActivitySyncConnections.ID)
    */
    get ActivitySyncConnectionID(): string | null {
        return this.Get('ActivitySyncConnectionID');
    }
    set ActivitySyncConnectionID(value: string | null) {
        this.Set('ActivitySyncConnectionID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Rule Name
    * * SQL Data Type: nvarchar(200)
    * * Description: Display name of the rule.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: IsEnabled
    * * Display Name: Is Enabled
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: 0 skips the rule without deleting it.
    */
    get IsEnabled(): boolean {
        return this.Get('IsEnabled');
    }
    set IsEnabled(value: boolean) {
        this.Set('IsEnabled', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Evaluation order within the connection. Lower first.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: Action
    * * Display Name: Action
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Include
    * * Value List Type: List
    * * Possible Values 
    *   * Exclude
    *   * Include
    * * Description: Include or Exclude matching items. With no rules, the engine syncs everything the connection can see.
    */
    get Action(): 'Exclude' | 'Include' {
        return this.Get('Action');
    }
    set Action(value: 'Exclude' | 'Include') {
        this.Set('Action', value);
    }

    /**
    * * Field Name: ActivityTypeID
    * * Display Name: Activity Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Types (vwActivityTypes.ID)
    */
    get ActivityTypeID(): string | null {
        return this.Get('ActivityTypeID');
    }
    set ActivityTypeID(value: string | null) {
        this.Set('ActivityTypeID', value);
    }

    /**
    * * Field Name: Direction
    * * Display Name: Direction
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Inbound
    *   * Internal
    *   * Outbound
    * * Description: Optional direction filter (Inbound / Outbound / Internal). Null = any.
    */
    get Direction(): 'Inbound' | 'Internal' | 'Outbound' | null {
        return this.Get('Direction');
    }
    set Direction(value: 'Inbound' | 'Internal' | 'Outbound' | null) {
        this.Set('Direction', value);
    }

    /**
    * * Field Name: DateFrom
    * * Display Name: Sync From
    * * SQL Data Type: datetimeoffset
    * * Description: Inclusive lower bound of the sync window. Null = no lower bound.
    */
    get DateFrom(): Date | null {
        return this.Get('DateFrom');
    }
    set DateFrom(value: Date | null) {
        this.Set('DateFrom', value);
    }

    /**
    * * Field Name: DateTo
    * * Display Name: Sync To
    * * SQL Data Type: datetimeoffset
    * * Description: Inclusive upper bound of the sync window. Null = no upper bound.
    */
    get DateTo(): Date | null {
        return this.Get('DateTo');
    }
    set DateTo(value: Date | null) {
        this.Set('DateTo', value);
    }

    /**
    * * Field Name: IncludeAttachments
    * * Display Name: Include Attachments
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: 1 = also pull attachments into ActivityFile rows.
    */
    get IncludeAttachments(): boolean {
        return this.Get('IncludeAttachments');
    }
    set IncludeAttachments(value: boolean) {
        this.Set('IncludeAttachments', value);
    }

    /**
    * * Field Name: Filter
    * * Display Name: Filter Rules
    * * SQL Data Type: nvarchar(MAX)
    * * Description: JSON match extras: Folders, ExcludeFolders, Domains, ExcludeDomains, ParticipantMustMatchContactMethod, SubjectContains, SubjectExcludes. See ActivitySyncRuleFilter.
    */
    get Filter(): string | null {
        return this.Get('Filter');
    }
    set Filter(value: string | null) {
        this.Set('Filter', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncRuleSetID
    * * Display Name: Sync Rule Set
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Rule Sets (vwActivitySyncRuleSets.ID)
    * * Description: The rule set this rule belongs to. Exactly one of ActivitySyncRuleSetID and ActivitySyncConnectionID is set (CK_ActivitySyncRule_Owner) — the connection form is the deprecated original and remains only so existing rows stay valid.
    */
    get ActivitySyncRuleSetID(): string | null {
        return this.Get('ActivitySyncRuleSetID');
    }
    set ActivitySyncRuleSetID(value: string | null) {
        this.Set('ActivitySyncRuleSetID', value);
    }

    /**
    * * Field Name: ParticipantScope
    * * Display Name: Participant Scope
    * * SQL Data Type: nvarchar(30)
    * * Value List Type: List
    * * Possible Values 
    *   * AllExternal
    *   * AllInternal
    *   * Any
    *   * HasExternal
    *   * HasInternal
    *   * Mixed
    * * Description: Which participants must be present for this rule to apply — the internal/external control. AllInternal excludes purely internal chatter; HasExternal catches a thread with any outside party on it; Mixed is the case an all-or-nothing rule gets wrong. Requires the rule set to define InternalDomains. Null means the rule does not test participants.
    */
    get ParticipantScope(): 'AllExternal' | 'AllInternal' | 'Any' | 'HasExternal' | 'HasInternal' | 'Mixed' | null {
        return this.Get('ParticipantScope');
    }
    set ParticipantScope(value: 'AllExternal' | 'AllInternal' | 'Any' | 'HasExternal' | 'HasInternal' | 'Mixed' | null) {
        this.Set('ParticipantScope', value);
    }

    /**
    * * Field Name: MaxAttachmentBytes
    * * Display Name: Max Attachment Size (Bytes)
    * * SQL Data Type: bigint
    */
    get MaxAttachmentBytes(): number | null {
        return this.Get('MaxAttachmentBytes');
    }
    set MaxAttachmentBytes(value: number | null) {
        this.Set('MaxAttachmentBytes', value);
    }

    /**
    * * Field Name: ActivitySyncConnection
    * * Display Name: Sync Connection Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncConnection(): string | null {
        return this.Get('ActivitySyncConnection');
    }

    /**
    * * Field Name: ActivityType
    * * Display Name: Activity Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get ActivityType(): string | null {
        return this.Get('ActivityType');
    }

    /**
    * * Field Name: ActivitySyncRuleSet
    * * Display Name: Sync Rule Set Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncRuleSet(): string | null {
        return this.Get('ActivitySyncRuleSet');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Run Details - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncRunDetail
 * * Base View: vwActivitySyncRunDetails
 * * @description The decision made about ONE message, written for every item considered INCLUDING every skip — which is what makes "why did my email not appear" answerable. ExternalID and the decision are always safe to keep: an opaque provider id and the name of a rule, not content. CapturedContent is different in kind and is governed by the effective SkippedContentPolicy. Give this entity permissions DISTINCT from Activity: it can hold fragments of messages that were deliberately not ingested.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Run Details')
export class mjBizAppsCommonActivitySyncRunDetailEntity extends BaseEntity<mjBizAppsCommonActivitySyncRunDetailEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Run Details record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Run Details record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncRunDetailEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Run Details entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Confidence: Confidence score must be a value between 0 and 1 (inclusive) when specified.
    * * Table-Level: An activity can only be associated with this record if the decision is set to 'Included'.
    * * Table-Level: Captured content and its encryption key must either both be provided or both be empty. This ensures that captured content is always paired with an encryption key, and keys are not stored without content.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateConfidenceRange(result);
        this.ValidateActivityIDRequiresIncludedDecision(result);
        this.ValidateCapturedContentAndEncryptionKeyCoexistence(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * Confidence score must be a value between 0 and 1 (inclusive) when specified.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateConfidenceRange(result: ValidationResult) {
    	if (this.Confidence != null && (this.Confidence < 0 || this.Confidence > 1)) {
    		result.Errors.push(new ValidationErrorInfo(
    			'Confidence',
    			'Confidence score must be between 0 and 1.',
    			this.Confidence,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * An activity can only be associated with this record if the decision is set to 'Included'.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateActivityIDRequiresIncludedDecision(result: ValidationResult) {
    	if (this.ActivityID != null && this.Decision !== 'Included') {
    		result.Errors.push(new ValidationErrorInfo(
    			"ActivityID",
    			"An activity can only be associated when the decision is 'Included'.",
    			this.ActivityID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * Captured content and its encryption key must either both be provided or both be empty. This ensures that captured content is always paired with an encryption key, and keys are not stored without content.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateCapturedContentAndEncryptionKeyCoexistence(result: ValidationResult) {
    	const hasContent = this.CapturedContent != null;
    	const hasKey = this.EncryptionKeyID != null;
    	if (hasContent !== hasKey) {
    		result.Errors.push(new ValidationErrorInfo(
    			"CapturedContent",
    			"Captured Content and Encryption Key must either both be provided or both be empty.",
    			this.CapturedContent,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivitySyncRunID
    * * Display Name: Activity Sync Run
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Runs (vwActivitySyncRuns.ID)
    */
    get ActivitySyncRunID(): string {
        return this.Get('ActivitySyncRunID');
    }
    set ActivitySyncRunID(value: string) {
        this.Set('ActivitySyncRunID', value);
    }

    /**
    * * Field Name: ExternalID
    * * Display Name: External ID
    * * SQL Data Type: nvarchar(400)
    */
    get ExternalID(): string {
        return this.Get('ExternalID');
    }
    set ExternalID(value: string) {
        this.Set('ExternalID', value);
    }

    /**
    * * Field Name: ExternalThreadID
    * * Display Name: External Thread ID
    * * SQL Data Type: nvarchar(400)
    */
    get ExternalThreadID(): string | null {
        return this.Get('ExternalThreadID');
    }
    set ExternalThreadID(value: string | null) {
        this.Set('ExternalThreadID', value);
    }

    /**
    * * Field Name: OccurredAt
    * * Display Name: Occurred At
    * * SQL Data Type: datetimeoffset
    */
    get OccurredAt(): Date | null {
        return this.Get('OccurredAt');
    }
    set OccurredAt(value: Date | null) {
        this.Set('OccurredAt', value);
    }

    /**
    * * Field Name: Decision
    * * Display Name: Decision
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Duplicate
    *   * Excluded
    *   * Failed
    *   * Included
    *   * WouldExclude
    *   * WouldInclude
    */
    get Decision(): 'Duplicate' | 'Excluded' | 'Failed' | 'Included' | 'WouldExclude' | 'WouldInclude' {
        return this.Get('Decision');
    }
    set Decision(value: 'Duplicate' | 'Excluded' | 'Failed' | 'Included' | 'WouldExclude' | 'WouldInclude') {
        this.Set('Decision', value);
    }

    /**
    * * Field Name: DecidedByStage
    * * Display Name: Decided By Stage
    * * SQL Data Type: nvarchar(100)
    * * Description: Which stage of the qualification cascade decided — a rule set name, KnownParticipant, Inference, or DefaultPolicy. Paired with Reason it explains an outcome without retaining the message that produced it.
    */
    get DecidedByStage(): string | null {
        return this.Get('DecidedByStage');
    }
    set DecidedByStage(value: string | null) {
        this.Set('DecidedByStage', value);
    }

    /**
    * * Field Name: ActivitySyncRuleID
    * * Display Name: Activity Sync Rule ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Rules (vwActivitySyncRules.ID)
    */
    get ActivitySyncRuleID(): string | null {
        return this.Get('ActivitySyncRuleID');
    }
    set ActivitySyncRuleID(value: string | null) {
        this.Set('ActivitySyncRuleID', value);
    }

    /**
    * * Field Name: ActivitySyncExclusionID
    * * Display Name: Activity Sync Exclusion ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Exclusions (vwActivitySyncExclusions.ID)
    */
    get ActivitySyncExclusionID(): string | null {
        return this.Get('ActivitySyncExclusionID');
    }
    set ActivitySyncExclusionID(value: string | null) {
        this.Set('ActivitySyncExclusionID', value);
    }

    /**
    * * Field Name: Reason
    * * Display Name: Reason
    * * SQL Data Type: nvarchar(MAX)
    */
    get Reason(): string | null {
        return this.Get('Reason');
    }
    set Reason(value: string | null) {
        this.Set('Reason', value);
    }

    /**
    * * Field Name: Confidence
    * * Display Name: Confidence
    * * SQL Data Type: decimal(5, 4)
    */
    get Confidence(): number | null {
        return this.Get('Confidence');
    }
    set Confidence(value: number | null) {
        this.Set('Confidence', value);
    }

    /**
    * * Field Name: AIPromptRunID
    * * Display Name: AI Prompt Run ID
    * * SQL Data Type: uniqueidentifier
    * * Description: The MJ: AI Prompt Run behind an inference-stage verdict. Non-null only when a model actually decided this item, which is the audit trail for every automated judgement the engine makes.
    */
    get AIPromptRunID(): string | null {
        return this.Get('AIPromptRunID');
    }
    set AIPromptRunID(value: string | null) {
        this.Set('AIPromptRunID', value);
    }

    /**
    * * Field Name: ActivityID
    * * Display Name: Activity ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activities (vwActivities.ID)
    */
    get ActivityID(): string | null {
        return this.Get('ActivityID');
    }
    set ActivityID(value: string | null) {
        this.Set('ActivityID', value);
    }

    /**
    * * Field Name: CapturedContent
    * * Display Name: Captured Content
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Ciphertext, always — never plaintext, whatever the policy. Present only when the effective SkippedContentPolicy allows retention, and always paired with the EncryptionKeyID that opens it (CK_ActivitySyncRunDetail_ContentKey). Encrypted through MJ's EncryptionEngine against an MJ: Encryption Keys row; this app never implements its own crypto. ROTATING THAT KEY MAKES EXISTING ROWS UNREADABLE: rotation re-encrypts only fields declared with Encrypt = 1, this column is encrypted by calling the engine directly, and the stored value records which key opened it but not which version — so a rotation skips these rows silently and the next read of them fails. Retain content here only for as long as the key behind it will not be rotated, or rotate with a plan for this column. Tracked upstream as MemberJunction/MJ#4580.
    */
    get CapturedContent(): string | null {
        return this.Get('CapturedContent');
    }
    set CapturedContent(value: string | null) {
        this.Set('CapturedContent', value);
    }

    /**
    * * Field Name: EncryptionKeyID
    * * Display Name: Encryption Key ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Encryption Keys (vwEncryptionKeys.ID)
    */
    get EncryptionKeyID(): string | null {
        return this.Get('EncryptionKeyID');
    }
    set EncryptionKeyID(value: string | null) {
        this.Set('EncryptionKeyID', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ICalUID
    * * Display Name: iCal UID
    * * SQL Data Type: nvarchar(255)
    * * Description: Canonical lowercase RFC 5545 iCalendar UID (or deterministic hash-keyed form when longer than 255 UTF-16 code units) for cross-mailbox calendar consent correlation. Null for non-calendar items.
    */
    get ICalUID(): string | null {
        return this.Get('ICalUID');
    }
    set ICalUID(value: string | null) {
        this.Set('ICalUID', value);
    }

    /**
    * * Field Name: ActivitySyncRule
    * * Display Name: Activity Sync Rule
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncRule(): string | null {
        return this.Get('ActivitySyncRule');
    }

    /**
    * * Field Name: ActivitySyncExclusion
    * * Display Name: Activity Sync Exclusion
    * * SQL Data Type: nvarchar(320)
    */
    get ActivitySyncExclusion(): string | null {
        return this.Get('ActivitySyncExclusion');
    }

    /**
    * * Field Name: Activity
    * * Display Name: Activity
    * * SQL Data Type: nvarchar(500)
    */
    get Activity(): string | null {
        return this.Get('Activity');
    }

    /**
    * * Field Name: EncryptionKey
    * * Display Name: Encryption Key
    * * SQL Data Type: nvarchar(100)
    */
    get EncryptionKey(): string | null {
        return this.Get('EncryptionKey');
    }
}


/**
 * MJ_BizApps_Common: Activity Sync Runs - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivitySyncRun
 * * Base View: vwActivitySyncRuns
 * * @description One sync pass over one connection: what it fetched, what it decided, and whether it earned the right to move the watermark. A dry run is a real row with IsDryRun set — it evaluates and reports without writing an Activity or advancing the connection.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Sync Runs')
export class mjBizAppsCommonActivitySyncRunEntity extends BaseEntity<mjBizAppsCommonActivitySyncRunEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Sync Runs record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Sync Runs record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivitySyncRunEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Activity Sync Runs entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: If the sync is marked as a dry run, a 'Watermark After' date cannot be specified because no progress is actually saved.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateWatermarkAfterForDryRun(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * If the sync is marked as a dry run, a 'Watermark After' date cannot be specified because no progress is actually saved.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateWatermarkAfterForDryRun(result: ValidationResult) {
    	if (this.IsDryRun && this.WatermarkAfter != null) {
    		result.Errors.push(new ValidationErrorInfo(
    			"WatermarkAfter",
    			"Watermark After date cannot be set when IsDryRun is enabled.",
    			this.WatermarkAfter,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ActivitySyncConnectionID
    * * Display Name: Connection ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Sync Connections (vwActivitySyncConnections.ID)
    */
    get ActivitySyncConnectionID(): string {
        return this.Get('ActivitySyncConnectionID');
    }
    set ActivitySyncConnectionID(value: string) {
        this.Set('ActivitySyncConnectionID', value);
    }

    /**
    * * Field Name: StartedAt
    * * Display Name: Started At
    * * SQL Data Type: datetimeoffset
    * * Default Value: sysdatetimeoffset()
    */
    get StartedAt(): Date {
        return this.Get('StartedAt');
    }
    set StartedAt(value: Date) {
        this.Set('StartedAt', value);
    }

    /**
    * * Field Name: EndedAt
    * * Display Name: Ended At
    * * SQL Data Type: datetimeoffset
    */
    get EndedAt(): Date | null {
        return this.Get('EndedAt');
    }
    set EndedAt(value: Date | null) {
        this.Set('EndedAt', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Running
    * * Value List Type: List
    * * Possible Values 
    *   * Cancelled
    *   * Completed
    *   * Failed
    *   * Running
    */
    get Status(): 'Cancelled' | 'Completed' | 'Failed' | 'Running' {
        return this.Get('Status');
    }
    set Status(value: 'Cancelled' | 'Completed' | 'Failed' | 'Running') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: TriggerType
    * * Display Name: Trigger Type
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Scheduled
    * * Value List Type: List
    * * Possible Values 
    *   * Backfill
    *   * Manual
    *   * Scheduled
    *   * Webhook
    */
    get TriggerType(): 'Backfill' | 'Manual' | 'Scheduled' | 'Webhook' {
        return this.Get('TriggerType');
    }
    set TriggerType(value: 'Backfill' | 'Manual' | 'Scheduled' | 'Webhook') {
        this.Set('TriggerType', value);
    }

    /**
    * * Field Name: IsDryRun
    * * Display Name: Is Dry Run
    * * SQL Data Type: bit
    * * Default Value: 0
    */
    get IsDryRun(): boolean {
        return this.Get('IsDryRun');
    }
    set IsDryRun(value: boolean) {
        this.Set('IsDryRun', value);
    }

    /**
    * * Field Name: Fetched
    * * Display Name: Fetched Count
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Fetched(): number {
        return this.Get('Fetched');
    }
    set Fetched(value: number) {
        this.Set('Fetched', value);
    }

    /**
    * * Field Name: Included
    * * Display Name: Included Count
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Included(): number {
        return this.Get('Included');
    }
    set Included(value: number) {
        this.Set('Included', value);
    }

    /**
    * * Field Name: Excluded
    * * Display Name: Excluded Count
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Excluded(): number {
        return this.Get('Excluded');
    }
    set Excluded(value: number) {
        this.Set('Excluded', value);
    }

    /**
    * * Field Name: Duplicates
    * * Display Name: Duplicate Count
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Duplicates(): number {
        return this.Get('Duplicates');
    }
    set Duplicates(value: number) {
        this.Set('Duplicates', value);
    }

    /**
    * * Field Name: Failed
    * * Display Name: Failed Count
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get Failed(): number {
        return this.Get('Failed');
    }
    set Failed(value: number) {
        this.Set('Failed', value);
    }

    /**
    * * Field Name: ExtensionErrors
    * * Display Name: Extension Errors
    * * SQL Data Type: int
    * * Default Value: 0
    */
    get ExtensionErrors(): number {
        return this.Get('ExtensionErrors');
    }
    set ExtensionErrors(value: number) {
        this.Set('ExtensionErrors', value);
    }

    /**
    * * Field Name: WatermarkBefore
    * * Display Name: Watermark Before
    * * SQL Data Type: datetimeoffset
    */
    get WatermarkBefore(): Date | null {
        return this.Get('WatermarkBefore');
    }
    set WatermarkBefore(value: Date | null) {
        this.Set('WatermarkBefore', value);
    }

    /**
    * * Field Name: WatermarkAfter
    * * Display Name: Watermark After
    * * SQL Data Type: datetimeoffset
    */
    get WatermarkAfter(): Date | null {
        return this.Get('WatermarkAfter');
    }
    set WatermarkAfter(value: Date | null) {
        this.Set('WatermarkAfter', value);
    }

    /**
    * * Field Name: ErrorMessage
    * * Display Name: Error Message
    * * SQL Data Type: nvarchar(MAX)
    */
    get ErrorMessage(): string | null {
        return this.Get('ErrorMessage');
    }
    set ErrorMessage(value: string | null) {
        this.Set('ErrorMessage', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ActivitySyncConnection
    * * Display Name: Connection Name
    * * SQL Data Type: nvarchar(200)
    */
    get ActivitySyncConnection(): string | null {
        return this.Get('ActivitySyncConnection');
    }
}


/**
 * MJ_BizApps_Common: Activity Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ActivityType
 * * Base View: vwActivityTypes
 * * @description Lookup of interaction channels (Email, Call, Meeting, Note, SMS, Chat). Hierarchy is picker-only; direction lives on Activity. Code is the stable key — sync and code target Code, never Name.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Activity Types')
export class mjBizAppsCommonActivityTypeEntity extends BaseEntity<mjBizAppsCommonActivityTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Activity Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Activity Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonActivityTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Code
    * * Display Name: Code
    * * SQL Data Type: nvarchar(50)
    * * Description: Stable key targeted by sync and code (Email, Call, Meeting, Note, SMS, Chat). Unique. Names can be renamed; codes cannot.
    */
    get Code(): string {
        return this.Get('Code');
    }
    set Code(value: string) {
        this.Set('Code', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name for the picker and timeline.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Optional longer description of the type.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: ParentID
    * * Display Name: Parent ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Activity Types (vwActivityTypes.ID)
    */
    get ParentID(): string | null {
        return this.Get('ParentID');
    }
    set ParentID(value: string | null) {
        this.Set('ParentID', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome class for timeline chrome (e.g. fa-solid fa-envelope).
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: Color
    * * Display Name: Color
    * * SQL Data Type: nvarchar(30)
    * * Description: Optional categorical color for timeline chrome. Not a design-token — this is stored per type.
    */
    get Color(): string | null {
        return this.Get('Color');
    }
    set Color(value: string | null) {
        this.Set('Color', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Picker sort order. Lower first.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: IsSystem
    * * Display Name: Is System
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: 1 = seeded system type the sync engine may assume (Email, Call, Meeting, Note, SMS, Chat). Clients add children with IsSystem = 0.
    */
    get IsSystem(): boolean {
        return this.Get('IsSystem');
    }
    set IsSystem(value: boolean) {
        this.Set('IsSystem', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: 0 hides the type from the picker without deleting historical activities.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Parent
    * * Display Name: Parent
    * * SQL Data Type: nvarchar(100)
    */
    get Parent(): string | null {
        return this.Get('Parent');
    }

    /**
    * * Field Name: RootParentID
    * * Display Name: Root Parent ID
    * * SQL Data Type: uniqueidentifier
    */
    get RootParentID(): string | null {
        return this.Get('RootParentID');
    }

    /**
    * * Field Name: ParentIDDepth
    * * Display Name: Parent ID Depth
    * * SQL Data Type: int
    */
    get ParentIDDepth(): number | null {
        return this.Get('ParentIDDepth');
    }

    /**
    * * Field Name: ParentIDPath
    * * Display Name: Parent ID Path
    * * SQL Data Type: nvarchar(MAX)
    */
    get ParentIDPath(): string | null {
        return this.Get('ParentIDPath');
    }

    /**
    * * Field Name: ParentIDIsLeaf
    * * Display Name: Parent ID Is Leaf
    * * SQL Data Type: bit
    */
    get ParentIDIsLeaf(): boolean | null {
        return this.Get('ParentIDIsLeaf');
    }

    /**
    * * Field Name: ParentIDChildCount
    * * Display Name: Parent ID Child Count
    * * SQL Data Type: int
    */
    get ParentIDChildCount(): number | null {
        return this.Get('ParentIDChildCount');
    }
}


/**
 * MJ_BizApps_Common: Address Links - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: AddressLink
 * * Base View: vwAddressLinks
 * * @description Polymorphic link table connecting Address records to any entity record in the system via EntityID and RecordID
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Address Links')
export class mjBizAppsCommonAddressLinkEntity extends BaseEntity<mjBizAppsCommonAddressLinkEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Address Links record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Address Links record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonAddressLinkEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: AddressID
    * * Display Name: Address
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Addresses (vwAddresses.ID)
    */
    get AddressID(): string {
        return this.Get('AddressID');
    }
    set AddressID(value: string) {
        this.Set('AddressID', value);
    }

    /**
    * * Field Name: EntityID
    * * Display Name: Entity
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Entities (vwEntities.ID)
    */
    get EntityID(): string {
        return this.Get('EntityID');
    }
    set EntityID(value: string) {
        this.Set('EntityID', value);
    }

    /**
    * * Field Name: RecordID
    * * Display Name: Record ID
    * * SQL Data Type: nvarchar(700)
    * * Description: Primary key value(s) of the linked record. NVARCHAR(700) to support concatenated composite keys for entities without single-valued primary keys
    */
    get RecordID(): string {
        return this.Get('RecordID');
    }
    set RecordID(value: string) {
        this.Set('RecordID', value);
    }

    /**
    * * Field Name: AddressTypeID
    * * Display Name: Address Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Address Types (vwAddressTypes.ID)
    */
    get AddressTypeID(): string {
        return this.Get('AddressTypeID');
    }
    set AddressTypeID(value: string) {
        this.Set('AddressTypeID', value);
    }

    /**
    * * Field Name: IsPrimary
    * * Display Name: Is Primary
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: Whether this is the primary address for the linked record. Only one address per entity record should be marked primary
    */
    get IsPrimary(): boolean {
        return this.Get('IsPrimary');
    }
    set IsPrimary(value: boolean) {
        this.Set('IsPrimary', value);
    }

    /**
    * * Field Name: Rank
    * * Display Name: Rank
    * * SQL Data Type: int
    * * Description: Sort order override for this specific link. When NULL, falls back to AddressType.DefaultRank. Lower values appear first
    */
    get Rank(): number | null {
        return this.Get('Rank');
    }
    set Rank(value: number | null) {
        this.Set('Rank', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Address
    * * Display Name: Address
    * * SQL Data Type: nvarchar(400)
    */
    get Address(): string | null {
        return this.Get('Address');
    }

    /**
    * * Field Name: Entity
    * * Display Name: Entity Name
    * * SQL Data Type: nvarchar(255)
    */
    get Entity(): string | null {
        return this.Get('Entity');
    }

    /**
    * * Field Name: AddressType
    * * Display Name: Address Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get AddressType(): string | null {
        return this.Get('AddressType');
    }
}


/**
 * MJ_BizApps_Common: Address Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: AddressType
 * * Base View: vwAddressTypes
 * * @description Categories of addresses such as Home, Work, Mailing, Billing
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Address Types')
export class mjBizAppsCommonAddressTypeEntity extends BaseEntity<mjBizAppsCommonAddressTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Address Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Address Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonAddressTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name for the address type
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of this address type
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome icon class for UI display
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: DefaultRank
    * * Display Name: Default Rank
    * * SQL Data Type: int
    * * Default Value: 100
    * * Description: Default sort order for this address type in dropdown lists. Lower values appear first. Can be overridden per-record via AddressLink.Rank
    */
    get DefaultRank(): number {
        return this.Get('DefaultRank');
    }
    set DefaultRank(value: number) {
        this.Set('DefaultRank', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Addresses - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: Address
 * * Base View: vwAddresses
 * * @description Standalone physical address records linked to entities via AddressLink for sharing across people and organizations
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Addresses')
export class mjBizAppsCommonAddressEntity extends BaseEntity<mjBizAppsCommonAddressEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Addresses record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Addresses record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonAddressEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Line1
    * * Display Name: Address Line 1
    * * SQL Data Type: nvarchar(255)
    * * Description: Street address line 1. Optional: an address may record only a location (country, region, postal code) before a street line is known.
    */
    get Line1(): string | null {
        return this.Get('Line1');
    }
    set Line1(value: string | null) {
        this.Set('Line1', value);
    }

    /**
    * * Field Name: Line2
    * * Display Name: Address Line 2
    * * SQL Data Type: nvarchar(255)
    * * Description: Street address line 2 (suite, apt, etc.)
    */
    get Line2(): string | null {
        return this.Get('Line2');
    }
    set Line2(value: string | null) {
        this.Set('Line2', value);
    }

    /**
    * * Field Name: Line3
    * * Display Name: Address Line 3
    * * SQL Data Type: nvarchar(255)
    * * Description: Street address line 3 (additional detail)
    */
    get Line3(): string | null {
        return this.Get('Line3');
    }
    set Line3(value: string | null) {
        this.Set('Line3', value);
    }

    /**
    * * Field Name: City
    * * Display Name: City
    * * SQL Data Type: nvarchar(100)
    * * Description: City or locality name. Optional: an address may record only a location (country, region, postal code) before a city is known.
    */
    get City(): string | null {
        return this.Get('City');
    }
    set City(value: string | null) {
        this.Set('City', value);
    }

    /**
    * * Field Name: StateProvince
    * * Display Name: State / Province
    * * SQL Data Type: nvarchar(100)
    * * Description: State, province, or region
    */
    get StateProvince(): string | null {
        return this.Get('StateProvince');
    }
    set StateProvince(value: string | null) {
        this.Set('StateProvince', value);
    }

    /**
    * * Field Name: PostalCode
    * * Display Name: Postal Code
    * * SQL Data Type: nvarchar(20)
    * * Description: Postal or ZIP code
    */
    get PostalCode(): string | null {
        return this.Get('PostalCode');
    }
    set PostalCode(value: string | null) {
        this.Set('PostalCode', value);
    }

    /**
    * * Field Name: Country
    * * Display Name: Country
    * * SQL Data Type: nvarchar(100)
    * * Default Value: US
    * * Description: Country code or name, defaults to US
    */
    get Country(): string {
        return this.Get('Country');
    }
    set Country(value: string) {
        this.Set('Country', value);
    }

    /**
    * * Field Name: Latitude
    * * Display Name: Latitude
    * * SQL Data Type: decimal(9, 6)
    * * Description: Geographic latitude for mapping
    */
    get Latitude(): number | null {
        return this.Get('Latitude');
    }
    set Latitude(value: number | null) {
        this.Set('Latitude', value);
    }

    /**
    * * Field Name: Longitude
    * * Display Name: Longitude
    * * SQL Data Type: decimal(9, 6)
    * * Description: Geographic longitude for mapping
    */
    get Longitude(): number | null {
        return this.Get('Longitude');
    }
    set Longitude(value: number | null) {
        this.Set('Longitude', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: DisplayName
    * * Display Name: Display Name
    * * SQL Data Type: nvarchar(400)
    * * Description: One-line label for the address in US order: Line1, City, State PostalCode, Country. Blank parts are skipped; NULL when every part is blank. Computed and stored; this is the entity name field.
    */
    get DisplayName(): string | null {
        return this.Get('DisplayName');
    }

    /**
    * * Field Name: __mj_Latitude
    * * Display Name: __mj_Latitude
    * * SQL Data Type: decimal(9, 6)
    */
    get __mj_Latitude(): number | null {
        return this.Get('__mj_Latitude');
    }

    /**
    * * Field Name: __mj_Longitude
    * * Display Name: __mj_Longitude
    * * SQL Data Type: decimal(9, 6)
    */
    get __mj_Longitude(): number | null {
        return this.Get('__mj_Longitude');
    }
}


/**
 * MJ_BizApps_Common: Company Sender Identities - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: CompanySenderIdentity
 * * Base View: vwCompanySenderIdentities
 * * @description An address or domain a company may send email as. One row per sender identity; a company can have several.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Company Sender Identities')
export class mjBizAppsCommonCompanySenderIdentityEntity extends BaseEntity<mjBizAppsCommonCompanySenderIdentityEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Company Sender Identities record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Company Sender Identities record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonCompanySenderIdentityEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the sender identity.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: CompanyID
    * * Display Name: Company ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Companies (vwCompanies.ID)
    * * Description: The company that owns this sender identity.
    */
    get CompanyID(): string {
        return this.Get('CompanyID');
    }
    set CompanyID(value: string) {
        this.Set('CompanyID', value);
    }

    /**
    * * Field Name: Kind
    * * Display Name: Identity Kind
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Domain
    *   * Mailbox
    * * Description: What Address holds: Mailbox is one full email address, Domain is a bare domain any address on which may be used.
    */
    get Kind(): 'Domain' | 'Mailbox' {
        return this.Get('Kind');
    }
    set Kind(value: 'Domain' | 'Mailbox') {
        this.Set('Kind', value);
    }

    /**
    * * Field Name: Address
    * * Display Name: Address
    * * SQL Data Type: nvarchar(320)
    * * Description: The sender address, stored trimmed and lower-cased by the entity; a full mailbox when Kind = Mailbox, a bare domain when Kind = Domain. Unique per company.
    */
    get Address(): string {
        return this.Get('Address');
    }
    set Address(value: string) {
        this.Set('Address', value);
    }

    /**
    * * Field Name: DisplayName
    * * Display Name: Display Name
    * * SQL Data Type: nvarchar(200)
    * * Description: Optional friendly name shown with the address in the From line.
    */
    get DisplayName(): string | null {
        return this.Get('DisplayName');
    }
    set DisplayName(value: string | null) {
        this.Set('DisplayName', value);
    }

    /**
    * * Field Name: IsDefault
    * * Display Name: Is Default
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: Marks the company's default sender: at most one per company (UQ_CompanySenderIdentity_Default); only a Mailbox row is a usable default.
    */
    get IsDefault(): boolean {
        return this.Get('IsDefault');
    }
    set IsDefault(value: boolean) {
        this.Set('IsDefault', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Company
    * * Display Name: Company Name
    * * SQL Data Type: nvarchar(50)
    */
    get Company(): string | null {
        return this.Get('Company');
    }
}


/**
 * MJ_BizApps_Common: Consent Purposes - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ConsentPurpose
 * * Base View: vwConsentPurposes
 * * @description What a consent is for. Common seeds the generic purposes, Marketing and Transactional; apps built on Common add their own. Consent is recorded per contact method and purpose, so one email can be opted in for transactional messages and opted out of marketing. Seeded by metadata; add rows rather than columns.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Consent Purposes')
export class mjBizAppsCommonConsentPurposeEntity extends BaseEntity<mjBizAppsCommonConsentPurposeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Consent Purposes record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Consent Purposes record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonConsentPurposeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name of the purpose, unique within the installation.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: What kinds of messages this purpose covers.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Sort order in dropdown lists. Lower values appear first.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this purpose is offered for new consents. Inactive purposes are hidden from dropdowns but preserved for existing records.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Contact Method Consent Histories - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ContactMethodConsentHistory
 * * Base View: vwContactMethodConsentHistories
 * * @description One row per change on a ContactMethodConsent: the status it set, when it took effect in the real world, and where it came from. ContactMethodConsent.ConsentStatus mirrors the row with the latest ConsentStatusAt. A late-arriving change with an older date is kept here but does not change the current status. Deleting the consent deletes its history.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Method Consent Histories')
export class mjBizAppsCommonContactMethodConsentHistoryEntity extends BaseEntity<mjBizAppsCommonContactMethodConsentHistoryEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Contact Method Consent Histories record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Contact Method Consent Histories record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonContactMethodConsentHistoryEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ContactMethodConsentID
    * * Display Name: Contact Method Consent
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Contact Method Consents (vwContactMethodConsents.ID)
    */
    get ContactMethodConsentID(): string {
        return this.Get('ContactMethodConsentID');
    }
    set ContactMethodConsentID(value: string) {
        this.Set('ContactMethodConsentID', value);
    }

    /**
    * * Field Name: NewConsentStatus
    * * Display Name: New Consent Status
    * * SQL Data Type: nvarchar(20)
    * * Value List Type: List
    * * Possible Values 
    *   * Not Specified
    *   * Opted In
    *   * Opted Out
    * * Description: The consent status this change set: Not Specified, Opted In or Opted Out.
    */
    get NewConsentStatus(): 'Not Specified' | 'Opted In' | 'Opted Out' {
        return this.Get('NewConsentStatus');
    }
    set NewConsentStatus(value: 'Not Specified' | 'Opted In' | 'Opted Out') {
        this.Set('NewConsentStatus', value);
    }

    /**
    * * Field Name: ConsentStatusAt
    * * Display Name: Consent Status At
    * * SQL Data Type: datetimeoffset
    * * Description: When the change took effect in the real world (the unsubscribe click, the form submission, the import's own date), not when this row was saved. The row with the latest value is the current status.
    */
    get ConsentStatusAt(): Date {
        return this.Get('ConsentStatusAt');
    }
    set ConsentStatusAt(value: Date) {
        this.Set('ConsentStatusAt', value);
    }

    /**
    * * Field Name: ConsentSource
    * * Display Name: Consent Source
    * * SQL Data Type: nvarchar(50)
    * * Default Value: Staff
    * * Value List Type: List
    * * Possible Values 
    *   * Import
    *   * Other
    *   * Staff
    *   * Unsubscribe Link
    *   * Web Form
    * * Description: Where the change came from: Web Form, Unsubscribe Link, Import, Staff or Other. Defaults to Staff, for a change made by a person in the app. The specifics, such as which system an import came from or what Other was, go in ConsentDetails.
    */
    get ConsentSource(): 'Import' | 'Other' | 'Staff' | 'Unsubscribe Link' | 'Web Form' {
        return this.Get('ConsentSource');
    }
    set ConsentSource(value: 'Import' | 'Other' | 'Staff' | 'Unsubscribe Link' | 'Web Form') {
        this.Set('ConsentSource', value);
    }

    /**
    * * Field Name: RecordedByUserID
    * * Display Name: Recorded By User ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Users (vwUsers.ID)
    */
    get RecordedByUserID(): string | null {
        return this.Get('RecordedByUserID');
    }
    set RecordedByUserID(value: string | null) {
        this.Set('RecordedByUserID', value);
    }

    /**
    * * Field Name: ConsentDetails
    * * Display Name: Consent Details
    * * SQL Data Type: nvarchar(MAX)
    * * Description: The specifics of the change: which system an import came from, what an Other source was, or evidence such as a form ID or the unsubscribe email's message ID.
    */
    get ConsentDetails(): string | null {
        return this.Get('ConsentDetails');
    }
    set ConsentDetails(value: string | null) {
        this.Set('ConsentDetails', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: RecordedByUser
    * * Display Name: Recorded By User
    * * SQL Data Type: nvarchar(100)
    */
    get RecordedByUser(): string | null {
        return this.Get('RecordedByUser');
    }
}


/**
 * MJ_BizApps_Common: Contact Method Consents - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ContactMethodConsent
 * * Base View: vwContactMethodConsents
 * * @description The current consent for one contact method (an email or phone): for one purpose or, when ConsentPurposeID is null, for anything; as asked by one organization or, when RequestingOrganizationID is null, by anyone on the installation. A contact method has many of these, the way a person has many contact methods, and the most specific row answers: purpose and organization, then purpose, then organization, then the general row. ConsentStatus always equals NewConsentStatus on the ContactMethodConsentHistory row with the latest ConsentStatusAt. Set it through ContactPreferenceEngine, which writes the history row with it. Deleting the contact method deletes its consents.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Method Consents')
export class mjBizAppsCommonContactMethodConsentEntity extends BaseEntity<mjBizAppsCommonContactMethodConsentEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Contact Method Consent Histories
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Contact Method Consents record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Contact Method Consents → MJ_BizApps_Common: Contact Method Consent Histories' relationship; edit that row, not this file.
  *
  */
  public readonly History = this.DeclareRelatedRecords<mjBizAppsCommonContactMethodConsentHistoryEntity>({
      Name: 'History',
        RelatedEntity: 'MJ_BizApps_Common: Contact Method Consent Histories',
        RelatedEntityJoinField: 'ContactMethodConsentID',
        OrderBy: 'ConsentStatusAt DESC',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: Contact Method Consents record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Contact Method Consents record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonContactMethodConsentEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ContactMethodID
    * * Display Name: Contact Method
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Contact Methods (vwContactMethods.ID)
    */
    get ContactMethodID(): string {
        return this.Get('ContactMethodID');
    }
    set ContactMethodID(value: string) {
        this.Set('ContactMethodID', value);
    }

    /**
    * * Field Name: ConsentPurposeID
    * * Display Name: Consent Purpose ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Consent Purposes (vwConsentPurposes.ID)
    */
    get ConsentPurposeID(): string | null {
        return this.Get('ConsentPurposeID');
    }
    set ConsentPurposeID(value: string | null) {
        this.Set('ConsentPurposeID', value);
    }

    /**
    * * Field Name: RequestingOrganizationID
    * * Display Name: Requesting Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: The organization that asked for this consent, when the person answered differently for different organizations. Null means the answer applies to anyone on the installation. This is not the owner of the contact method; that is ContactMethod.PersonID or ContactMethod.OrganizationID.
    */
    get RequestingOrganizationID(): string | null {
        return this.Get('RequestingOrganizationID');
    }
    set RequestingOrganizationID(value: string | null) {
        this.Set('RequestingOrganizationID', value);
    }

    /**
    * * Field Name: ConsentStatus
    * * Display Name: Consent Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Not Specified
    * * Value List Type: List
    * * Possible Values 
    *   * Not Specified
    *   * Opted In
    *   * Opted Out
    * * Description: The current consent: Not Specified, Opted In or Opted Out.
    */
    get ConsentStatus(): 'Not Specified' | 'Opted In' | 'Opted Out' {
        return this.Get('ConsentStatus');
    }
    set ConsentStatus(value: 'Not Specified' | 'Opted In' | 'Opted Out') {
        this.Set('ConsentStatus', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ContactMethod
    * * Display Name: Contact Method Details
    * * SQL Data Type: nvarchar(500)
    */
    get ContactMethod(): string | null {
        return this.Get('ContactMethod');
    }

    /**
    * * Field Name: ConsentPurpose
    * * Display Name: Consent Purpose
    * * SQL Data Type: nvarchar(100)
    */
    get ConsentPurpose(): string | null {
        return this.Get('ConsentPurpose');
    }

    /**
    * * Field Name: RequestingOrganization
    * * Display Name: Requesting Organization
    * * SQL Data Type: nvarchar(255)
    */
    get RequestingOrganization(): string | null {
        return this.Get('RequestingOrganization');
    }
}


/**
 * MJ_BizApps_Common: Contact Methods - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ContactMethod
 * * Base View: vwContactMethods
 * * @description Additional contact methods for people and organizations beyond the primary email and phone fields
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Methods')
export class mjBizAppsCommonContactMethodEntity extends BaseEntity<mjBizAppsCommonContactMethodEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Contact Method Consents
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Contact Methods record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Contact Methods → MJ_BizApps_Common: Contact Method Consents' relationship; edit that row, not this file.
  *
  */
  public readonly Consents = this.DeclareRelatedRecords<mjBizAppsCommonContactMethodConsentEntity>({
      Name: 'Consents',
        RelatedEntity: 'MJ_BizApps_Common: Contact Method Consents',
        RelatedEntityJoinField: 'ContactMethodID',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: Contact Methods record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Contact Methods record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonContactMethodEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Contact Methods entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: Each record must be linked to either a person or an organization. This ensures that contact information is correctly attributed to exactly one entity and prevents data ambiguity caused by having both or neither assigned.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidatePersonIDOrOrganizationIDExclusivity(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * Each record must be linked to either a person or an organization. This ensures that contact information is correctly attributed to exactly one entity and prevents data ambiguity caused by having both or neither assigned.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidatePersonIDOrOrganizationIDExclusivity(result: ValidationResult) {
    	// Check if both fields are null or if both fields are populated
    	const hasPerson = this.PersonID != null;
    	const hasOrganization = this.OrganizationID != null;
    
    	if (hasPerson === hasOrganization) {
    		const errorMessage = "Each record must be associated with either a person or an organization, but not both.";
    		result.Errors.push(new ValidationErrorInfo(
    			"PersonID",
    			errorMessage,
    			this.PersonID,
    			ValidationErrorType.Failure
    		));
    		result.Errors.push(new ValidationErrorInfo(
    			"OrganizationID",
    			errorMessage,
    			this.OrganizationID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: PersonID
    * * Display Name: Person
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    */
    get PersonID(): string | null {
        return this.Get('PersonID');
    }
    set PersonID(value: string | null) {
        this.Set('PersonID', value);
    }

    /**
    * * Field Name: OrganizationID
    * * Display Name: Organization
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    */
    get OrganizationID(): string | null {
        return this.Get('OrganizationID');
    }
    set OrganizationID(value: string | null) {
        this.Set('OrganizationID', value);
    }

    /**
    * * Field Name: ContactTypeID
    * * Display Name: Contact Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Contact Types (vwContactTypes.ID)
    */
    get ContactTypeID(): string {
        return this.Get('ContactTypeID');
    }
    set ContactTypeID(value: string) {
        this.Set('ContactTypeID', value);
    }

    /**
    * * Field Name: Value
    * * Display Name: Contact Value
    * * SQL Data Type: nvarchar(500)
    * * Description: The contact value: phone number, email address, URL, social media handle, etc.
    */
    get Value(): string {
        return this.Get('Value');
    }
    set Value(value: string) {
        this.Set('Value', value);
    }

    /**
    * * Field Name: Label
    * * Display Name: Label
    * * SQL Data Type: nvarchar(100)
    * * Description: Descriptive label such as Work cell, Personal Gmail, Corporate LinkedIn
    */
    get Label(): string | null {
        return this.Get('Label');
    }
    set Label(value: string | null) {
        this.Set('Label', value);
    }

    /**
    * * Field Name: IsPrimary
    * * Display Name: Is Primary
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: Whether this is the primary contact method of its type for the linked person or organization
    */
    get IsPrimary(): boolean {
        return this.Get('IsPrimary');
    }
    set IsPrimary(value: boolean) {
        this.Set('IsPrimary', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Person
    * * Display Name: Person
    * * SQL Data Type: nvarchar(250)
    */
    get Person(): string | null {
        return this.Get('Person');
    }

    /**
    * * Field Name: Organization
    * * Display Name: Organization Name
    * * SQL Data Type: nvarchar(255)
    */
    get Organization(): string | null {
        return this.Get('Organization');
    }

    /**
    * * Field Name: ContactType
    * * Display Name: Contact Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get ContactType(): string | null {
        return this.Get('ContactType');
    }
}


/**
 * MJ_BizApps_Common: Contact Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ContactType
 * * Base View: vwContactTypes
 * * @description Categories of contact methods such as Phone, Mobile, Email, LinkedIn, Website
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Contact Types')
export class mjBizAppsCommonContactTypeEntity extends BaseEntity<mjBizAppsCommonContactTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Contact Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Contact Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonContactTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name for the contact type
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of this contact type
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome icon class for UI display
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: DisplayRank
    * * Display Name: Display Rank
    * * SQL Data Type: int
    * * Default Value: 100
    * * Description: Sort order in dropdown lists. Lower values appear first
    */
    get DisplayRank(): number {
        return this.Get('DisplayRank');
    }
    set DisplayRank(value: number) {
        this.Set('DisplayRank', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: CommunicationBaseMessageTypeID
    * * Display Name: Communication Base Message Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Communication Base Message Types (vwCommunicationBaseMessageTypes.ID)
    */
    get CommunicationBaseMessageTypeID(): string | null {
        return this.Get('CommunicationBaseMessageTypeID');
    }
    set CommunicationBaseMessageTypeID(value: string | null) {
        this.Set('CommunicationBaseMessageTypeID', value);
    }

    /**
    * * Field Name: CommunicationBaseMessageType
    * * Display Name: Communication Base Message Type
    * * SQL Data Type: nvarchar(100)
    */
    get CommunicationBaseMessageType(): string | null {
        return this.Get('CommunicationBaseMessageType');
    }
}


/**
 * MJ_BizApps_Common: External Identities - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ExternalIdentity
 * * Base View: vwExternalIdentities
 * * @description Links a single Person or Organization party to an identifier in an external provider system (such as Apollo or LinkedIn) with match status, confidence, and enrichment metadata.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: External Identities')
export class mjBizAppsCommonExternalIdentityEntity extends BaseEntity<mjBizAppsCommonExternalIdentityEntityType> {
    /**
    * Loads the MJ_BizApps_Common: External Identities record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: External Identities record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonExternalIdentityEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: External Identities entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MatchConfidence: Match confidence must be null or between 0.0000 and 1.0000 inclusive.
    * * RawMetadataJSON: RawMetadataJSON must be null or valid JSON text.
    * * Table-Level: An external identity must link to either a Person or an Organization, never both and never neither.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateExternalIdentityMatchConfidenceRange(result);
        this.ValidateExternalIdentityRawMetadataJSON(result);
        this.ValidateExternalIdentitySingleParty(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * Match confidence must be null or between 0.0000 and 1.0000 inclusive.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateExternalIdentityMatchConfidenceRange(result: ValidationResult) {
    	if (this.MatchConfidence != null && (!Number.isFinite(this.MatchConfidence) || this.MatchConfidence < 0.0 || this.MatchConfidence > 1.0)) {
    		result.Errors.push(new ValidationErrorInfo(
    			"MatchConfidence",
    			"Match Confidence must be between 0.0000 and 1.0000.",
    			this.MatchConfidence,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * RawMetadataJSON must be null or valid JSON text.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateExternalIdentityRawMetadataJSON(result: ValidationResult) {
    	if (this.RawMetadataJSON != null) {
    		try {
    			const parsed = JSON.parse(this.RawMetadataJSON);
    			if (parsed === null || typeof parsed !== 'object') {
    				throw new Error('JSON must be an object or array.');
    			}
    		} catch {
    			result.Errors.push(new ValidationErrorInfo(
    				"RawMetadataJSON",
    				"Raw Metadata JSON must be valid JSON.",
    				this.RawMetadataJSON,
    				ValidationErrorType.Failure
    			));
    		}
    	}
    }

    /**
    * An external identity must link to either a Person or an Organization, never both and never neither.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateExternalIdentitySingleParty(result: ValidationResult) {
    	const hasPerson = this.PersonID != null;
    	const hasOrg = this.OrganizationID != null;
    	if (hasPerson === hasOrg) {
    		result.Errors.push(new ValidationErrorInfo(
    			"PersonID",
    			"An external identity must specify either PersonID or OrganizationID, but not both.",
    			this.PersonID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the external identity link.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: ExternalIdentityTypeID
    * * Display Name: External Identity Type ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: External Identity Types (vwExternalIdentityTypes.ID)
    * * Description: Foreign key to ExternalIdentityType identifying the external provider system.
    */
    get ExternalIdentityTypeID(): string {
        return this.Get('ExternalIdentityTypeID');
    }
    set ExternalIdentityTypeID(value: string) {
        this.Set('ExternalIdentityTypeID', value);
    }

    /**
    * * Field Name: PersonID
    * * Display Name: Person ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    * * Description: Foreign key to Person when this external identity belongs to an individual (mutually exclusive with OrganizationID).
    */
    get PersonID(): string | null {
        return this.Get('PersonID');
    }
    set PersonID(value: string | null) {
        this.Set('PersonID', value);
    }

    /**
    * * Field Name: OrganizationID
    * * Display Name: Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Foreign key to Organization when this external identity belongs to an organization (mutually exclusive with PersonID).
    */
    get OrganizationID(): string | null {
        return this.Get('OrganizationID');
    }
    set OrganizationID(value: string | null) {
        this.Set('OrganizationID', value);
    }

    /**
    * * Field Name: ExternalID
    * * Display Name: External ID
    * * SQL Data Type: nvarchar(255)
    * * Description: Canonical identifier of the person or organization within the external system (e.g., Apollo ID or normalized LinkedIn profile slug).
    */
    get ExternalID(): string {
        return this.Get('ExternalID');
    }
    set ExternalID(value: string) {
        this.Set('ExternalID', value);
    }

    /**
    * * Field Name: ExternalURL
    * * Display Name: External URL
    * * SQL Data Type: nvarchar(1000)
    * * Description: Optional direct web URL to the profile or record in the external provider system.
    */
    get ExternalURL(): string | null {
        return this.Get('ExternalURL');
    }
    set ExternalURL(value: string | null) {
        this.Set('ExternalURL', value);
    }

    /**
    * * Field Name: MatchStatus
    * * Display Name: Match Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Matched
    * * Value List Type: List
    * * Possible Values 
    *   * Matched
    *   * NeedsReview
    *   * Rejected
    * * Description: Resolution status of this external identity link: Matched, NeedsReview, or Rejected.
    */
    get MatchStatus(): 'Matched' | 'NeedsReview' | 'Rejected' {
        return this.Get('MatchStatus');
    }
    set MatchStatus(value: 'Matched' | 'NeedsReview' | 'Rejected') {
        this.Set('MatchStatus', value);
    }

    /**
    * * Field Name: MatchConfidence
    * * Display Name: Match Confidence
    * * SQL Data Type: decimal(5, 4)
    * * Description: Optional match confidence score on a 0.0000 to 1.0000 scale.
    */
    get MatchConfidence(): number | null {
        return this.Get('MatchConfidence');
    }
    set MatchConfidence(value: number | null) {
        this.Set('MatchConfidence', value);
    }

    /**
    * * Field Name: LastEnrichedAt
    * * Display Name: Last Enriched At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when this external identity was last refreshed or enriched from the provider.
    */
    get LastEnrichedAt(): Date | null {
        return this.Get('LastEnrichedAt');
    }
    set LastEnrichedAt(value: Date | null) {
        this.Set('LastEnrichedAt', value);
    }

    /**
    * * Field Name: RawMetadataJSON
    * * Display Name: Raw Metadata JSON
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Optional JSON payload storing provider-specific metadata or enrichment attributes.
    */
    get RawMetadataJSON(): string | null {
        return this.Get('RawMetadataJSON');
    }
    set RawMetadataJSON(value: string | null) {
        this.Set('RawMetadataJSON', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: ExternalIdentityType
    * * Display Name: External Identity Type
    * * SQL Data Type: nvarchar(100)
    */
    get ExternalIdentityType(): string | null {
        return this.Get('ExternalIdentityType');
    }

    /**
    * * Field Name: Person
    * * Display Name: Person
    * * SQL Data Type: nvarchar(250)
    */
    get Person(): string | null {
        return this.Get('Person');
    }

    /**
    * * Field Name: Organization
    * * Display Name: Organization
    * * SQL Data Type: nvarchar(255)
    */
    get Organization(): string | null {
        return this.Get('Organization');
    }
}


/**
 * MJ_BizApps_Common: External Identity Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: ExternalIdentityType
 * * Base View: vwExternalIdentityTypes
 * * @description Metadata-driven registry of external identity providers (such as Apollo and LinkedIn) used to link People and Organizations to external enrichment or directory systems.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: External Identity Types')
export class mjBizAppsCommonExternalIdentityTypeEntity extends BaseEntity<mjBizAppsCommonExternalIdentityTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: External Identity Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: External Identity Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonExternalIdentityTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the external identity provider type.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Human-readable display name of the external identity provider (e.g., Apollo, LinkedIn).
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Code
    * * Display Name: Code
    * * SQL Data Type: nvarchar(50)
    * * Description: Stable programmatic code for the external identity provider (e.g., Apollo, LinkedIn).
    */
    get Code(): string {
        return this.Get('Code');
    }
    set Code(value: string) {
        this.Set('Code', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(500)
    * * Description: Optional description of the external identity system and how identifiers are resolved.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: DriverClass
    * * Display Name: Driver Class
    * * SQL Data Type: nvarchar(200)
    * * Description: Registered ClassFactory driver class key extending BaseExternalIdentity (e.g., ApolloExternalIdentityDriver, LinkedInExternalIdentityDriver).
    */
    get DriverClass(): string | null {
        return this.Get('DriverClass');
    }
    set DriverClass(value: string | null) {
        this.Set('DriverClass', value);
    }

    /**
    * * Field Name: BaseURL
    * * Display Name: Base URL
    * * SQL Data Type: nvarchar(500)
    * * Description: Base web URL for constructing external profile links when ExternalURL is not explicitly populated.
    */
    get BaseURL(): string | null {
        return this.Get('BaseURL');
    }
    set BaseURL(value: string | null) {
        this.Set('BaseURL', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome icon class displayed alongside identities of this provider type.
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Indicates whether this external identity provider type is currently active for matching and enrichment.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Job Functions - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: JobFunction
 * * Base View: vwJobFunctions
 * * @description Business job functions (Engineering, Marketing, Sales, etc.) for categorizing roles and career paths.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Job Functions')
export class mjBizAppsCommonJobFunctionEntity extends BaseEntity<mjBizAppsCommonJobFunctionEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Job Functions record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Job Functions record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonJobFunctionEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Unique display name of the job function.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of the job function and the roles it encompasses.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Display sort sequence order.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Disabled
    * * Description: Lifecycle status (Active, Inactive) of the job function.
    */
    get Status(): 'Active' | 'Disabled' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Disabled') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Organization Job Crawl Runs - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: OrganizationJobCrawlRun
 * * Base View: vwOrganizationJobCrawlRuns
 * * @description Audit log of each crawl execution against an OrganizationJobsPage, tracking fetch counters, robots.txt blocks, ATS hops, member job board filtering, and 2-miss close eligibility.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organization Job Crawl Runs')
export class mjBizAppsCommonOrganizationJobCrawlRunEntity extends BaseEntity<mjBizAppsCommonOrganizationJobCrawlRunEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Organization Job Crawl Runs record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Organization Job Crawl Runs record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonOrganizationJobCrawlRunEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Organization Job Crawl Runs entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: All crawl run counter columns must be 0 or greater.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateOrganizationJobCrawlRunNonNegativeCounts(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * All crawl run counter columns must be 0 or greater.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobCrawlRunNonNegativeCounts(result: ValidationResult) {
    	const fields: Array<[string, number | null | undefined]> = [
    		['PagesFetched', this.PagesFetched],
    		['RobotsBlockedCount', this.RobotsBlockedCount],
    		['ExternalHopsUsed', this.ExternalHopsUsed],
    		['PostingsObserved', this.PostingsObserved],
    		['PostingsOpened', this.PostingsOpened],
    		['PostingsReposted', this.PostingsReposted],
    		['PostingsClosed', this.PostingsClosed],
    		['MemberBoardFilteredCount', this.MemberBoardFilteredCount],
    	];
    	for (const [name, val] of fields) {
    		if (val != null && val < 0) {
    			result.Errors.push(new ValidationErrorInfo(name, `${name} must be 0 or greater.`, val, ValidationErrorType.Failure));
    		}
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the job crawl run.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: BatchID
    * * Display Name: Batch ID
    * * SQL Data Type: uniqueidentifier
    * * Description: Batch correlation UUID grouping page crawl runs executed within the same scheduled sweep.
    */
    get BatchID(): string {
        return this.Get('BatchID');
    }
    set BatchID(value: string) {
        this.Set('BatchID', value);
    }

    /**
    * * Field Name: OrganizationID
    * * Display Name: Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Foreign key to the Organization crawled.
    */
    get OrganizationID(): string {
        return this.Get('OrganizationID');
    }
    set OrganizationID(value: string) {
        this.Set('OrganizationID', value);
    }

    /**
    * * Field Name: OrganizationJobsPageID
    * * Display Name: Organization Jobs Page ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organization Jobs Pages (vwOrganizationJobsPages.ID)
    * * Description: Foreign key to the OrganizationJobsPage crawled.
    */
    get OrganizationJobsPageID(): string {
        return this.Get('OrganizationJobsPageID');
    }
    set OrganizationJobsPageID(value: string) {
        this.Set('OrganizationJobsPageID', value);
    }

    /**
    * * Field Name: StartedAt
    * * Display Name: Started At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    * * Description: UTC timestamp when the crawl run started.
    */
    get StartedAt(): Date {
        return this.Get('StartedAt');
    }
    set StartedAt(value: Date) {
        this.Set('StartedAt', value);
    }

    /**
    * * Field Name: CompletedAt
    * * Display Name: Completed At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when the crawl run finished.
    */
    get CompletedAt(): Date | null {
        return this.Get('CompletedAt');
    }
    set CompletedAt(value: Date | null) {
        this.Set('CompletedAt', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Running
    * * Value List Type: List
    * * Possible Values 
    *   * Completed
    *   * Failed
    *   * Partial
    *   * QuarantinedMemberBoard
    *   * RobotsBlocked
    *   * Running
    * * Description: Terminal or active status of the crawl run: Running, Completed, Partial, RobotsBlocked, QuarantinedMemberBoard, or Failed.
    */
    get Status(): 'Completed' | 'Failed' | 'Partial' | 'QuarantinedMemberBoard' | 'RobotsBlocked' | 'Running' {
        return this.Get('Status');
    }
    set Status(value: 'Completed' | 'Failed' | 'Partial' | 'QuarantinedMemberBoard' | 'RobotsBlocked' | 'Running') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: PagesFetched
    * * Display Name: Pages Fetched
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Total HTTP pages fetched during this crawl run.
    */
    get PagesFetched(): number {
        return this.Get('PagesFetched');
    }
    set PagesFetched(value: number) {
        this.Set('PagesFetched', value);
    }

    /**
    * * Field Name: RobotsBlockedCount
    * * Display Name: Robots Blocked Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of URLs skipped due to RFC 9309 robots.txt disallow rules.
    */
    get RobotsBlockedCount(): number {
        return this.Get('RobotsBlockedCount');
    }
    set RobotsBlockedCount(value: number) {
        this.Set('RobotsBlockedCount', value);
    }

    /**
    * * Field Name: ExternalHopsUsed
    * * Display Name: External Hops Used
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of off-site single-organization ATS hops followed during this crawl run.
    */
    get ExternalHopsUsed(): number {
        return this.Get('ExternalHopsUsed');
    }
    set ExternalHopsUsed(value: number) {
        this.Set('ExternalHopsUsed', value);
    }

    /**
    * * Field Name: PostingsObserved
    * * Display Name: Postings Observed
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Total valid postings observed on the page during this run.
    */
    get PostingsObserved(): number {
        return this.Get('PostingsObserved');
    }
    set PostingsObserved(value: number) {
        this.Set('PostingsObserved', value);
    }

    /**
    * * Field Name: PostingsOpened
    * * Display Name: Postings Opened
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of newly opened postings created during this run.
    */
    get PostingsOpened(): number {
        return this.Get('PostingsOpened');
    }
    set PostingsOpened(value: number) {
        this.Set('PostingsOpened', value);
    }

    /**
    * * Field Name: PostingsReposted
    * * Display Name: Postings Reposted
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of newly observed postings linked as 180-day reposts during this run.
    */
    get PostingsReposted(): number {
        return this.Get('PostingsReposted');
    }
    set PostingsReposted(value: number) {
        this.Set('PostingsReposted', value);
    }

    /**
    * * Field Name: PostingsClosed
    * * Display Name: Postings Closed
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of previously open postings closed during this run.
    */
    get PostingsClosed(): number {
        return this.Get('PostingsClosed');
    }
    set PostingsClosed(value: number) {
        this.Set('PostingsClosed', value);
    }

    /**
    * * Field Name: MemberBoardFilteredCount
    * * Display Name: Member Board Filtered Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of candidate postings rejected or filtered by the 3-layer member job board filter.
    */
    get MemberBoardFilteredCount(): number {
        return this.Get('MemberBoardFilteredCount');
    }
    set MemberBoardFilteredCount(value: number) {
        this.Set('MemberBoardFilteredCount', value);
    }

    /**
    * * Field Name: EligibleForMissIncrement
    * * Display Name: Eligible For Miss Increment
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True only when the crawl completed cleanly enough to increment ConsecutiveMissCount on unobserved open postings.
    */
    get EligibleForMissIncrement(): boolean {
        return this.Get('EligibleForMissIncrement');
    }
    set EligibleForMissIncrement(value: boolean) {
        this.Set('EligibleForMissIncrement', value);
    }

    /**
    * * Field Name: ErrorSummary
    * * Display Name: Error Summary
    * * SQL Data Type: nvarchar(2000)
    * * Description: Optional error summary if the crawl run encountered warnings or failed.
    */
    get ErrorSummary(): string | null {
        return this.Get('ErrorSummary');
    }
    set ErrorSummary(value: string | null) {
        this.Set('ErrorSummary', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Organization
    * * Display Name: Organization
    * * SQL Data Type: nvarchar(255)
    */
    get Organization(): string | null {
        return this.Get('Organization');
    }
}


/**
 * MJ_BizApps_Common: Organization Job Postings - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: OrganizationJobPosting
 * * Base View: vwOrganizationJobPostings
 * * @description Observed job posting from an Organization careers page or off-site ATS, including normalized JobFunction/SeniorityLevel classification, 2-miss close tracking, 180-day repost linking, and member job board filtering metadata.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organization Job Postings')
export class mjBizAppsCommonOrganizationJobPostingEntity extends BaseEntity<mjBizAppsCommonOrganizationJobPostingEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Organization Job Postings record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Organization Job Postings record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonOrganizationJobPostingEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Organization Job Postings entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MemberJobBoardConfidence: MemberJobBoardConfidence must be null or between 0.0000 and 1.0000 inclusive.
    * * RawMetadataJSON: RawMetadataJSON must be null or valid JSON text.
    * * Table-Level: Closed postings require ClosedAt, CloseReason, and ConsecutiveMissCount >= 2 when CloseReason is TwoConsecutiveMisses.
    * * Table-Level: A job posting cannot reference itself as RepostOfJobPostingID.
    * * Table-Level: ConsecutiveMissCount and RepostCount must be 0 or greater.
    * * Table-Level: SalaryMin and SalaryMax must be non-negative and SalaryMax must be greater than or equal to SalaryMin when both are set.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateOrganizationJobPostingMemberConfidenceRange(result);
        this.ValidateOrganizationJobPostingRawMetadataJSON(result);
        this.ValidateOrganizationJobPostingClosedInvariants(result);
        this.ValidateOrganizationJobPostingNoSelfRepost(result);
        this.ValidateOrganizationJobPostingNonNegativeCounts(result);
        this.ValidateOrganizationJobPostingSalaryBounds(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * MemberJobBoardConfidence must be null or between 0.0000 and 1.0000 inclusive.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingMemberConfidenceRange(result: ValidationResult) {
    	if (this.MemberJobBoardConfidence != null && (!Number.isFinite(this.MemberJobBoardConfidence) || this.MemberJobBoardConfidence < 0.0 || this.MemberJobBoardConfidence > 1.0)) {
    		result.Errors.push(new ValidationErrorInfo("MemberJobBoardConfidence", "Member Job Board Confidence must be between 0.0000 and 1.0000.", this.MemberJobBoardConfidence, ValidationErrorType.Failure));
    	}
    }

    /**
    * RawMetadataJSON must be null or valid JSON text.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingRawMetadataJSON(result: ValidationResult) {
    	if (this.RawMetadataJSON != null) {
    		try {
    			const parsed = JSON.parse(this.RawMetadataJSON);
    			if (parsed === null || typeof parsed !== 'object') {
    				throw new Error('JSON must be an object or array.');
    			}
    		} catch {
    			result.Errors.push(new ValidationErrorInfo("RawMetadataJSON", "Raw Metadata JSON must be valid JSON.", this.RawMetadataJSON, ValidationErrorType.Failure));
    		}
    	}
    }

    /**
    * Closed postings require ClosedAt, CloseReason, and ConsecutiveMissCount >= 2 when CloseReason is TwoConsecutiveMisses.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingClosedInvariants(result: ValidationResult) {
    	if (this.Status === 'Closed') {
    		if (this.ClosedAt == null) {
    			result.Errors.push(new ValidationErrorInfo("ClosedAt", "ClosedAt is required when Status is Closed.", this.ClosedAt, ValidationErrorType.Failure));
    		}
    		if (this.CloseReason == null) {
    			result.Errors.push(new ValidationErrorInfo("CloseReason", "CloseReason is required when Status is Closed.", this.CloseReason, ValidationErrorType.Failure));
    		}
    		if (this.CloseReason === 'TwoConsecutiveMisses' && (this.ConsecutiveMissCount == null || this.ConsecutiveMissCount < 2)) {
    			result.Errors.push(new ValidationErrorInfo("ConsecutiveMissCount", "ConsecutiveMissCount must be at least 2 when CloseReason is TwoConsecutiveMisses.", this.ConsecutiveMissCount, ValidationErrorType.Failure));
    		}
    	}
    }

    /**
    * A job posting cannot reference itself as RepostOfJobPostingID.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingNoSelfRepost(result: ValidationResult) {
    	if (this.RepostOfJobPostingID != null && this.ID != null && this.RepostOfJobPostingID.toLowerCase() === this.ID.toLowerCase()) {
    		result.Errors.push(new ValidationErrorInfo("RepostOfJobPostingID", "A job posting cannot reference itself as RepostOfJobPostingID.", this.RepostOfJobPostingID, ValidationErrorType.Failure));
    	}
    }

    /**
    * ConsecutiveMissCount and RepostCount must be 0 or greater.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingNonNegativeCounts(result: ValidationResult) {
    	if (this.ConsecutiveMissCount != null && this.ConsecutiveMissCount < 0) {
    		result.Errors.push(new ValidationErrorInfo("ConsecutiveMissCount", "Consecutive Miss Count must be 0 or greater.", this.ConsecutiveMissCount, ValidationErrorType.Failure));
    	}
    	if (this.RepostCount != null && this.RepostCount < 0) {
    		result.Errors.push(new ValidationErrorInfo("RepostCount", "Repost Count must be 0 or greater.", this.RepostCount, ValidationErrorType.Failure));
    	}
    }

    /**
    * SalaryMin and SalaryMax must be non-negative and SalaryMax must be greater than or equal to SalaryMin when both are set.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobPostingSalaryBounds(result: ValidationResult) {
    	if (this.SalaryMin != null && this.SalaryMin < 0) {
    		result.Errors.push(new ValidationErrorInfo("SalaryMin", "Salary Min must be 0 or greater.", this.SalaryMin, ValidationErrorType.Failure));
    	}
    	if (this.SalaryMax != null && this.SalaryMax < 0) {
    		result.Errors.push(new ValidationErrorInfo("SalaryMax", "Salary Max must be 0 or greater.", this.SalaryMax, ValidationErrorType.Failure));
    	}
    	if (this.SalaryMin != null && this.SalaryMax != null && this.SalaryMax < this.SalaryMin) {
    		result.Errors.push(new ValidationErrorInfo("SalaryMax", "Salary Max must be greater than or equal to Salary Min.", this.SalaryMax, ValidationErrorType.Failure));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the organization job posting.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: OrganizationID
    * * Display Name: Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Foreign key to the hiring Organization.
    */
    get OrganizationID(): string {
        return this.Get('OrganizationID');
    }
    set OrganizationID(value: string) {
        this.Set('OrganizationID', value);
    }

    /**
    * * Field Name: OrganizationJobsPageID
    * * Display Name: Organization Jobs Page ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organization Jobs Pages (vwOrganizationJobsPages.ID)
    * * Description: Foreign key to the OrganizationJobsPage from which this posting was observed.
    */
    get OrganizationJobsPageID(): string {
        return this.Get('OrganizationJobsPageID');
    }
    set OrganizationJobsPageID(value: string) {
        this.Set('OrganizationJobsPageID', value);
    }

    /**
    * * Field Name: ExternalPostingKey
    * * Display Name: External Posting Key
    * * SQL Data Type: nvarchar(255)
    * * Description: Optional ATS or site-specific posting identifier used for stable deduplication.
    */
    get ExternalPostingKey(): string | null {
        return this.Get('ExternalPostingKey');
    }
    set ExternalPostingKey(value: string | null) {
        this.Set('ExternalPostingKey', value);
    }

    /**
    * * Field Name: CanonicalURL
    * * Display Name: Canonical URL
    * * SQL Data Type: nvarchar(1000)
    * * Description: Canonical URL of the job posting.
    */
    get CanonicalURL(): string {
        return this.Get('CanonicalURL');
    }
    set CanonicalURL(value: string) {
        this.Set('CanonicalURL', value);
    }

    /**
    * * Field Name: Title
    * * Display Name: Title
    * * SQL Data Type: nvarchar(300)
    * * Description: Raw job title as extracted from the careers page or ATS.
    */
    get Title(): string {
        return this.Get('Title');
    }
    set Title(value: string) {
        this.Set('Title', value);
    }

    /**
    * * Field Name: NormalizedTitle
    * * Display Name: Normalized Title
    * * SQL Data Type: nvarchar(300)
    * * Description: Normalized lowercase/trimmed job title used for matching and repost fingerprinting.
    */
    get NormalizedTitle(): string {
        return this.Get('NormalizedTitle');
    }
    set NormalizedTitle(value: string) {
        this.Set('NormalizedTitle', value);
    }

    /**
    * * Field Name: Department
    * * Display Name: Department
    * * SQL Data Type: nvarchar(150)
    * * Description: Optional department or team label extracted from the posting.
    */
    get Department(): string | null {
        return this.Get('Department');
    }
    set Department(value: string | null) {
        this.Set('Department', value);
    }

    /**
    * * Field Name: JobFunctionID
    * * Display Name: Job Function ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Job Functions (vwJobFunctions.ID)
    * * Description: Foreign key to JobFunction derived using the BizApps Common job-title classification pipeline.
    */
    get JobFunctionID(): string | null {
        return this.Get('JobFunctionID');
    }
    set JobFunctionID(value: string | null) {
        this.Set('JobFunctionID', value);
    }

    /**
    * * Field Name: SeniorityLevelID
    * * Display Name: Seniority Level ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Seniority Levels (vwSeniorityLevels.ID)
    * * Description: Foreign key to SeniorityLevel derived using the BizApps Common job-title classification pipeline.
    */
    get SeniorityLevelID(): string | null {
        return this.Get('SeniorityLevelID');
    }
    set SeniorityLevelID(value: string | null) {
        this.Set('SeniorityLevelID', value);
    }

    /**
    * * Field Name: IsExecutiveRole
    * * Display Name: Is Executive Role
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True when the posting represents a senior leadership or executive-level role (VP, SVP, C-Level).
    */
    get IsExecutiveRole(): boolean {
        return this.Get('IsExecutiveRole');
    }
    set IsExecutiveRole(value: boolean) {
        this.Set('IsExecutiveRole', value);
    }

    /**
    * * Field Name: IsTopExecutiveRole
    * * Display Name: Is Top Executive Role
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True strictly when the posting is for the organization's top staff executive role (e.g., CEO, Executive Director, President & CEO).
    */
    get IsTopExecutiveRole(): boolean {
        return this.Get('IsTopExecutiveRole');
    }
    set IsTopExecutiveRole(value: boolean) {
        this.Set('IsTopExecutiveRole', value);
    }

    /**
    * * Field Name: LocationText
    * * Display Name: Location Text
    * * SQL Data Type: nvarchar(250)
    * * Description: Location text extracted from the posting.
    */
    get LocationText(): string | null {
        return this.Get('LocationText');
    }
    set LocationText(value: string | null) {
        this.Set('LocationText', value);
    }

    /**
    * * Field Name: WorkMode
    * * Display Name: Work Mode
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Unknown
    * * Value List Type: List
    * * Possible Values 
    *   * Hybrid
    *   * OnSite
    *   * Remote
    *   * Unknown
    * * Description: Work location mode: OnSite, Hybrid, Remote, or Unknown.
    */
    get WorkMode(): 'Hybrid' | 'OnSite' | 'Remote' | 'Unknown' {
        return this.Get('WorkMode');
    }
    set WorkMode(value: 'Hybrid' | 'OnSite' | 'Remote' | 'Unknown') {
        this.Set('WorkMode', value);
    }

    /**
    * * Field Name: EmploymentType
    * * Display Name: Employment Type
    * * SQL Data Type: nvarchar(30)
    * * Description: Optional employment type label (e.g., Full-Time, Part-Time, Contract).
    */
    get EmploymentType(): string | null {
        return this.Get('EmploymentType');
    }
    set EmploymentType(value: string | null) {
        this.Set('EmploymentType', value);
    }

    /**
    * * Field Name: SalaryMin
    * * Display Name: Salary Min
    * * SQL Data Type: decimal(14, 2)
    * * Description: Optional minimum stated compensation amount.
    */
    get SalaryMin(): number | null {
        return this.Get('SalaryMin');
    }
    set SalaryMin(value: number | null) {
        this.Set('SalaryMin', value);
    }

    /**
    * * Field Name: SalaryMax
    * * Display Name: Salary Max
    * * SQL Data Type: decimal(14, 2)
    * * Description: Optional maximum stated compensation amount.
    */
    get SalaryMax(): number | null {
        return this.Get('SalaryMax');
    }
    set SalaryMax(value: number | null) {
        this.Set('SalaryMax', value);
    }

    /**
    * * Field Name: SalaryCurrency
    * * Display Name: Salary Currency
    * * SQL Data Type: nvarchar(10)
    * * Description: Optional ISO currency code for SalaryMin and SalaryMax (e.g., USD).
    */
    get SalaryCurrency(): string | null {
        return this.Get('SalaryCurrency');
    }
    set SalaryCurrency(value: string | null) {
        this.Set('SalaryCurrency', value);
    }

    /**
    * * Field Name: DescriptionExcerpt
    * * Display Name: Description Excerpt
    * * SQL Data Type: nvarchar(2000)
    * * Description: Short sanitized excerpt of the job posting description (up to 2000 characters).
    */
    get DescriptionExcerpt(): string | null {
        return this.Get('DescriptionExcerpt');
    }
    set DescriptionExcerpt(value: string | null) {
        this.Set('DescriptionExcerpt', value);
    }

    /**
    * * Field Name: ContentHash
    * * Display Name: Content Hash
    * * SQL Data Type: char(64)
    * * Description: 64-character SHA-256 hex hash of the normalized posting content for change detection.
    */
    get ContentHash(): string {
        return this.Get('ContentHash');
    }
    set ContentHash(value: string) {
        this.Set('ContentHash', value);
    }

    /**
    * * Field Name: SignalFingerprint
    * * Display Name: Signal Fingerprint
    * * SQL Data Type: char(64)
    * * Description: 64-character SHA-256 hex fingerprint identifying the logical role for 180-day repost linking.
    */
    get SignalFingerprint(): string {
        return this.Get('SignalFingerprint');
    }
    set SignalFingerprint(value: string) {
        this.Set('SignalFingerprint', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Open
    * * Value List Type: List
    * * Possible Values 
    *   * Archived
    *   * Closed
    *   * Open
    *   * RejectedMemberBoard
    * * Description: Lifecycle status of the posting: Open, Closed, RejectedMemberBoard, or Archived.
    */
    get Status(): 'Archived' | 'Closed' | 'Open' | 'RejectedMemberBoard' {
        return this.Get('Status');
    }
    set Status(value: 'Archived' | 'Closed' | 'Open' | 'RejectedMemberBoard') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: FirstSeenAt
    * * Display Name: First Seen At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    * * Description: UTC timestamp when this posting was first observed.
    */
    get FirstSeenAt(): Date {
        return this.Get('FirstSeenAt');
    }
    set FirstSeenAt(value: Date) {
        this.Set('FirstSeenAt', value);
    }

    /**
    * * Field Name: LastSeenAt
    * * Display Name: Last Seen At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    * * Description: UTC timestamp when this posting was most recently observed.
    */
    get LastSeenAt(): Date {
        return this.Get('LastSeenAt');
    }
    set LastSeenAt(value: Date) {
        this.Set('LastSeenAt', value);
    }

    /**
    * * Field Name: ClosedAt
    * * Display Name: Closed At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when this posting was closed (required when Status = Closed).
    */
    get ClosedAt(): Date | null {
        return this.Get('ClosedAt');
    }
    set ClosedAt(value: Date | null) {
        this.Set('ClosedAt', value);
    }

    /**
    * * Field Name: CloseReason
    * * Display Name: Close Reason
    * * SQL Data Type: nvarchar(40)
    * * Value List Type: List
    * * Possible Values 
    *   * ExplicitFilledNotice
    *   * ManualClose
    *   * MemberBoardRejected
    *   * PageRemoved
    *   * TwoConsecutiveMisses
    * * Description: Reason the posting was closed or rejected: TwoConsecutiveMisses, ExplicitFilledNotice, PageRemoved, ManualClose, or MemberBoardRejected.
    */
    get CloseReason(): 'ExplicitFilledNotice' | 'ManualClose' | 'MemberBoardRejected' | 'PageRemoved' | 'TwoConsecutiveMisses' | null {
        return this.Get('CloseReason');
    }
    set CloseReason(value: 'ExplicitFilledNotice' | 'ManualClose' | 'MemberBoardRejected' | 'PageRemoved' | 'TwoConsecutiveMisses' | null) {
        this.Set('CloseReason', value);
    }

    /**
    * * Field Name: ConsecutiveMissCount
    * * Display Name: Consecutive Miss Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Number of consecutive eligible crawl runs in which this open posting was absent (closes at 2).
    */
    get ConsecutiveMissCount(): number {
        return this.Get('ConsecutiveMissCount');
    }
    set ConsecutiveMissCount(value: number) {
        this.Set('ConsecutiveMissCount', value);
    }

    /**
    * * Field Name: RepostOfJobPostingID
    * * Display Name: Repost Of Job Posting ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organization Job Postings (vwOrganizationJobPostings.ID)
    * * Description: Optional self-referencing FK to an earlier closed posting when linked as a repost within 180 days.
    */
    get RepostOfJobPostingID(): string | null {
        return this.Get('RepostOfJobPostingID');
    }
    set RepostOfJobPostingID(value: string | null) {
        this.Set('RepostOfJobPostingID', value);
    }

    /**
    * * Field Name: RepostCount
    * * Display Name: Repost Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Cumulative count of repost generations linked to this role.
    */
    get RepostCount(): number {
        return this.Get('RepostCount');
    }
    set RepostCount(value: number) {
        this.Set('RepostCount', value);
    }

    /**
    * * Field Name: IsMemberJobBoardSuspect
    * * Display Name: Is Member Job Board Suspect
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True when the 3-layer member job board filter flagged this posting as potentially belonging to a third-party member employer.
    */
    get IsMemberJobBoardSuspect(): boolean {
        return this.Get('IsMemberJobBoardSuspect');
    }
    set IsMemberJobBoardSuspect(value: boolean) {
        this.Set('IsMemberJobBoardSuspect', value);
    }

    /**
    * * Field Name: MemberJobBoardConfidence
    * * Display Name: Member Job Board Confidence
    * * SQL Data Type: decimal(5, 4)
    * * Description: Confidence score (0.0000 to 1.0000) that this posting came from a member job board rather than the organization's own careers page.
    */
    get MemberJobBoardConfidence(): number | null {
        return this.Get('MemberJobBoardConfidence');
    }
    set MemberJobBoardConfidence(value: number | null) {
        this.Set('MemberJobBoardConfidence', value);
    }

    /**
    * * Field Name: EmployerNameExtracted
    * * Display Name: Employer Name Extracted
    * * SQL Data Type: nvarchar(250)
    * * Description: Employer name extracted from the posting content for cross-checking against the target Organization.
    */
    get EmployerNameExtracted(): string | null {
        return this.Get('EmployerNameExtracted');
    }
    set EmployerNameExtracted(value: string | null) {
        this.Set('EmployerNameExtracted', value);
    }

    /**
    * * Field Name: ClassificationNotes
    * * Display Name: Classification Notes
    * * SQL Data Type: nvarchar(500)
    * * Description: Brief notes describing job-title classification or member job board filtering rationale.
    */
    get ClassificationNotes(): string | null {
        return this.Get('ClassificationNotes');
    }
    set ClassificationNotes(value: string | null) {
        this.Set('ClassificationNotes', value);
    }

    /**
    * * Field Name: RawMetadataJSON
    * * Display Name: Raw Metadata JSON
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Optional JSON payload containing raw structured fields extracted from the posting.
    */
    get RawMetadataJSON(): string | null {
        return this.Get('RawMetadataJSON');
    }
    set RawMetadataJSON(value: string | null) {
        this.Set('RawMetadataJSON', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Organization
    * * Display Name: Organization
    * * SQL Data Type: nvarchar(255)
    */
    get Organization(): string | null {
        return this.Get('Organization');
    }

    /**
    * * Field Name: JobFunction
    * * Display Name: Job Function
    * * SQL Data Type: nvarchar(100)
    */
    get JobFunction(): string | null {
        return this.Get('JobFunction');
    }

    /**
    * * Field Name: SeniorityLevel
    * * Display Name: Seniority Level
    * * SQL Data Type: nvarchar(100)
    */
    get SeniorityLevel(): string | null {
        return this.Get('SeniorityLevel');
    }
}


/**
 * MJ_BizApps_Common: Organization Jobs Pages - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: OrganizationJobsPage
 * * Base View: vwOrganizationJobsPages
 * * @description Monitored careers or jobs page for an Organization, tracking discovery provenance, RFC 9309 robots.txt policy, single-org ATS redirects, member job board quarantine state, and crawl scheduling.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organization Jobs Pages')
export class mjBizAppsCommonOrganizationJobsPageEntity extends BaseEntity<mjBizAppsCommonOrganizationJobsPageEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Organization Jobs Pages record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Organization Jobs Pages record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonOrganizationJobsPageEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Organization Jobs Pages entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: Priority, ConsecutiveFailureCount, and optional CrawlDelayMs must be non-negative integers.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateOrganizationJobsPageNonNegativeCounts(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * Priority, ConsecutiveFailureCount, and optional CrawlDelayMs must be non-negative integers.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateOrganizationJobsPageNonNegativeCounts(result: ValidationResult) {
    	if (this.Priority != null && this.Priority < 0) {
    		result.Errors.push(new ValidationErrorInfo("Priority", "Priority must be 0 or greater.", this.Priority, ValidationErrorType.Failure));
    	}
    	if (this.ConsecutiveFailureCount != null && this.ConsecutiveFailureCount < 0) {
    		result.Errors.push(new ValidationErrorInfo("ConsecutiveFailureCount", "Consecutive Failure Count must be 0 or greater.", this.ConsecutiveFailureCount, ValidationErrorType.Failure));
    	}
    	if (this.CrawlDelayMs != null && this.CrawlDelayMs < 0) {
    		result.Errors.push(new ValidationErrorInfo("CrawlDelayMs", "Crawl Delay (ms) must be 0 or greater when provided.", this.CrawlDelayMs, ValidationErrorType.Failure));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the monitored organization jobs page.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: OrganizationID
    * * Display Name: Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Foreign key to the Organization whose careers page is being monitored.
    */
    get OrganizationID(): string {
        return this.Get('OrganizationID');
    }
    set OrganizationID(value: string) {
        this.Set('OrganizationID', value);
    }

    /**
    * * Field Name: Priority
    * * Display Name: Priority
    * * SQL Data Type: int
    * * Default Value: 100
    * * Description: Ordering priority for UI presentation and crawl scheduling (lower values represent higher priority; defaults to 100).
    */
    get Priority(): number {
        return this.Get('Priority');
    }
    set Priority(value: number) {
        this.Set('Priority', value);
    }

    /**
    * * Field Name: SeedURL
    * * Display Name: Seed URL
    * * SQL Data Type: nvarchar(1000)
    * * Description: Initial seed URL configured or discovered for this organization careers page.
    */
    get SeedURL(): string {
        return this.Get('SeedURL');
    }
    set SeedURL(value: string) {
        this.Set('SeedURL', value);
    }

    /**
    * * Field Name: ResolvedCareersURL
    * * Display Name: Resolved Careers URL
    * * SQL Data Type: nvarchar(1000)
    * * Description: Final resolved careers landing URL after redirects or discovery.
    */
    get ResolvedCareersURL(): string | null {
        return this.Get('ResolvedCareersURL');
    }
    set ResolvedCareersURL(value: string | null) {
        this.Set('ResolvedCareersURL', value);
    }

    /**
    * * Field Name: ExternalATSURL
    * * Display Name: External ATSURL
    * * SQL Data Type: nvarchar(1000)
    * * Description: Single-organization off-site ATS portal URL when the careers page delegates to an external ATS vendor.
    */
    get ExternalATSURL(): string | null {
        return this.Get('ExternalATSURL');
    }
    set ExternalATSURL(value: string | null) {
        this.Set('ExternalATSURL', value);
    }

    /**
    * * Field Name: ATSVendor
    * * Display Name: ATS Vendor
    * * SQL Data Type: nvarchar(60)
    * * Description: Detected applicant tracking system vendor name (e.g., Greenhouse, Lever, Workday, iCIMS).
    */
    get ATSVendor(): string | null {
        return this.Get('ATSVendor');
    }
    set ATSVendor(value: string | null) {
        this.Set('ATSVendor', value);
    }

    /**
    * * Field Name: PageClassification
    * * Display Name: Page Classification
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Unclassified
    * * Value List Type: List
    * * Possible Values 
    *   * MemberJobBoard
    *   * NoCareersPage
    *   * NotCareers
    *   * OffSiteATS
    *   * OrgCareers
    *   * Unclassified
    * * Description: Classification of the page: Unclassified, OrgCareers, OffSiteATS, MemberJobBoard, NotCareers, or NoCareersPage.
    */
    get PageClassification(): 'MemberJobBoard' | 'NoCareersPage' | 'NotCareers' | 'OffSiteATS' | 'OrgCareers' | 'Unclassified' {
        return this.Get('PageClassification');
    }
    set PageClassification(value: 'MemberJobBoard' | 'NoCareersPage' | 'NotCareers' | 'OffSiteATS' | 'OrgCareers' | 'Unclassified') {
        this.Set('PageClassification', value);
    }

    /**
    * * Field Name: DiscoveryMethod
    * * Display Name: Discovery Method
    * * SQL Data Type: nvarchar(30)
    * * Default Value: AutoDiscovered
    * * Value List Type: List
    * * Possible Values 
    *   * AutoDiscovered
    *   * ExternalDirectory
    *   * Manual
    *   * Sitemap
    * * Description: How this page was discovered: AutoDiscovered, Manual, Sitemap, or ExternalDirectory.
    */
    get DiscoveryMethod(): 'AutoDiscovered' | 'ExternalDirectory' | 'Manual' | 'Sitemap' {
        return this.Get('DiscoveryMethod');
    }
    set DiscoveryMethod(value: 'AutoDiscovered' | 'ExternalDirectory' | 'Manual' | 'Sitemap') {
        this.Set('DiscoveryMethod', value);
    }

    /**
    * * Field Name: RobotsPolicyStatus
    * * Display Name: Robots Policy Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Unknown
    * * Value List Type: List
    * * Possible Values 
    *   * Allowed
    *   * Disallowed
    *   * ServerError
    *   * Unknown
    *   * Unreachable
    * * Description: Latest RFC 9309 robots.txt policy evaluation status: Unknown, Allowed, Disallowed, ServerError, or Unreachable.
    */
    get RobotsPolicyStatus(): 'Allowed' | 'Disallowed' | 'ServerError' | 'Unknown' | 'Unreachable' {
        return this.Get('RobotsPolicyStatus');
    }
    set RobotsPolicyStatus(value: 'Allowed' | 'Disallowed' | 'ServerError' | 'Unknown' | 'Unreachable') {
        this.Set('RobotsPolicyStatus', value);
    }

    /**
    * * Field Name: RobotsLastCheckedAt
    * * Display Name: Robots Last Checked At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp when robots.txt was last evaluated for this page.
    */
    get RobotsLastCheckedAt(): Date | null {
        return this.Get('RobotsLastCheckedAt');
    }
    set RobotsLastCheckedAt(value: Date | null) {
        this.Set('RobotsLastCheckedAt', value);
    }

    /**
    * * Field Name: CrawlDelayMs
    * * Display Name: Crawl Delay Ms
    * * SQL Data Type: int
    * * Description: Optional per-page crawl delay in milliseconds derived from robots.txt or site policy.
    */
    get CrawlDelayMs(): number | null {
        return this.Get('CrawlDelayMs');
    }
    set CrawlDelayMs(value: number | null) {
        this.Set('CrawlDelayMs', value);
    }

    /**
    * * Field Name: CrawlStatus
    * * Display Name: Crawl Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Pending
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Failing
    *   * Paused
    *   * Pending
    *   * QuarantinedMemberBoard
    *   * RobotsBlocked
    * * Description: Operational crawl state: Pending, Active, RobotsBlocked, QuarantinedMemberBoard, Failing, or Paused.
    */
    get CrawlStatus(): 'Active' | 'Failing' | 'Paused' | 'Pending' | 'QuarantinedMemberBoard' | 'RobotsBlocked' {
        return this.Get('CrawlStatus');
    }
    set CrawlStatus(value: 'Active' | 'Failing' | 'Paused' | 'Pending' | 'QuarantinedMemberBoard' | 'RobotsBlocked') {
        this.Set('CrawlStatus', value);
    }

    /**
    * * Field Name: ConsecutiveFailureCount
    * * Display Name: Consecutive Failure Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Count of consecutive failed crawl attempts for backoff and alerting.
    */
    get ConsecutiveFailureCount(): number {
        return this.Get('ConsecutiveFailureCount');
    }
    set ConsecutiveFailureCount(value: number) {
        this.Set('ConsecutiveFailureCount', value);
    }

    /**
    * * Field Name: LastCrawledAt
    * * Display Name: Last Crawled At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp of the most recent crawl attempt regardless of outcome.
    */
    get LastCrawledAt(): Date | null {
        return this.Get('LastCrawledAt');
    }
    set LastCrawledAt(value: Date | null) {
        this.Set('LastCrawledAt', value);
    }

    /**
    * * Field Name: LastSuccessfulCrawlAt
    * * Display Name: Last Successful Crawl At
    * * SQL Data Type: datetimeoffset
    * * Description: UTC timestamp of the most recent successful crawl run.
    */
    get LastSuccessfulCrawlAt(): Date | null {
        return this.Get('LastSuccessfulCrawlAt');
    }
    set LastSuccessfulCrawlAt(value: Date | null) {
        this.Set('LastSuccessfulCrawlAt', value);
    }

    /**
    * * Field Name: NextCrawlAfter
    * * Display Name: Next Crawl After
    * * SQL Data Type: datetimeoffset
    * * Description: Earliest UTC timestamp when this page is eligible for its next scheduled crawl.
    */
    get NextCrawlAfter(): Date | null {
        return this.Get('NextCrawlAfter');
    }
    set NextCrawlAfter(value: Date | null) {
        this.Set('NextCrawlAfter', value);
    }

    /**
    * * Field Name: LastError
    * * Display Name: Last Error
    * * SQL Data Type: nvarchar(1000)
    * * Description: Summary of the most recent error encountered while crawling this page.
    */
    get LastError(): string | null {
        return this.Get('LastError');
    }
    set LastError(value: string | null) {
        this.Set('LastError', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Indicates whether this organization jobs page is active for monitoring.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: Notes
    * * Display Name: Notes
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Optional administrative or classification notes about this careers page.
    */
    get Notes(): string | null {
        return this.Get('Notes');
    }
    set Notes(value: string | null) {
        this.Set('Notes', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Organization
    * * Display Name: Organization
    * * SQL Data Type: nvarchar(255)
    */
    get Organization(): string | null {
        return this.Get('Organization');
    }
}


/**
 * MJ_BizApps_Common: Organization Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: OrganizationType
 * * Base View: vwOrganizationTypes
 * * @description Categories of organizations such as Company, Non-Profit, Association, Government
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organization Types')
export class mjBizAppsCommonOrganizationTypeEntity extends BaseEntity<mjBizAppsCommonOrganizationTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Organization Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Organization Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonOrganizationTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name for the organization type
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of this organization type
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome icon class for UI display
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: DisplayRank
    * * Display Name: Display Rank
    * * SQL Data Type: int
    * * Default Value: 100
    * * Description: Sort order in dropdown lists. Lower values appear first
    */
    get DisplayRank(): number {
        return this.Get('DisplayRank');
    }
    set DisplayRank(value: number) {
        this.Set('DisplayRank', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Organizations - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: Organization
 * * Base View: vwOrganizations
 * * @description Companies, associations, government bodies, and other organizations with hierarchy support
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Organizations')
export class mjBizAppsCommonOrganizationEntity extends BaseEntity<mjBizAppsCommonOrganizationEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Organizations
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Organizations record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Organizations → MJ_BizApps_Common: Organizations' relationship; edit that row, not this file.
  *
  */
  public readonly ChildOrganizations = this.DeclareRelatedRecords<mjBizAppsCommonOrganizationEntity>({
      Name: 'ChildOrganizations',
        RelatedEntity: 'MJ_BizApps_Common: Organizations',
        RelatedEntityJoinField: 'ParentID',
        Load: 'explicit',
        OnRemove: 'orphan',
  });


  /**
  * Related records: MJ_BizApps_Common: Contact Methods
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Organizations record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Organizations → MJ_BizApps_Common: Contact Methods' relationship; edit that row, not this file.
  *
  */
  public readonly ContactMethods = this.DeclareRelatedRecords<mjBizAppsCommonContactMethodEntity>({
      Name: 'ContactMethods',
        RelatedEntity: 'MJ_BizApps_Common: Contact Methods',
        RelatedEntityJoinField: 'OrganizationID',
        Load: 'explicit',
        OnRemove: 'delete',
  });


  /**
  * Related records: MJ_BizApps_Common: Relationships
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: Organizations record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: Organizations → MJ_BizApps_Common: Relationships' relationship; edit that row, not this file.
  *
  */
  public readonly OutgoingRelationships = this.DeclareRelatedRecords<mjBizAppsCommonRelationshipEntity>({
      Name: 'OutgoingRelationships',
        RelatedEntity: 'MJ_BizApps_Common: Relationships',
        RelatedEntityJoinField: 'FromOrganizationID',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: Organizations record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Organizations record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonOrganizationEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(255)
    * * Description: Common or display name of the organization
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: LegalName
    * * Display Name: Legal Name
    * * SQL Data Type: nvarchar(255)
    * * Description: Full legal name if different from display name
    */
    get LegalName(): string | null {
        return this.Get('LegalName');
    }
    set LegalName(value: string | null) {
        this.Set('LegalName', value);
    }

    /**
    * * Field Name: OrganizationTypeID
    * * Display Name: Organization Type
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organization Types (vwOrganizationTypes.ID)
    */
    get OrganizationTypeID(): string | null {
        return this.Get('OrganizationTypeID');
    }
    set OrganizationTypeID(value: string | null) {
        this.Set('OrganizationTypeID', value);
    }

    /**
    * * Field Name: ParentID
    * * Display Name: Parent Organization
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    */
    get ParentID(): string | null {
        return this.Get('ParentID');
    }
    set ParentID(value: string | null) {
        this.Set('ParentID', value);
    }

    /**
    * * Field Name: Website
    * * Display Name: Website
    * * SQL Data Type: nvarchar(1000)
    * * Description: Primary website URL
    */
    get Website(): string | null {
        return this.Get('Website');
    }
    set Website(value: string | null) {
        this.Set('Website', value);
    }

    /**
    * * Field Name: LogoURL
    * * Display Name: Logo URL
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Organization logo. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).
    */
    get LogoURL(): string | null {
        return this.Get('LogoURL');
    }
    set LogoURL(value: string | null) {
        this.Set('LogoURL', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Description of the organization purpose and scope
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Email
    * * Display Name: Email
    * * SQL Data Type: nvarchar(255)
    * * Description: Primary contact email address
    */
    get Email(): string | null {
        return this.Get('Email');
    }
    set Email(value: string | null) {
        this.Set('Email', value);
    }

    /**
    * * Field Name: Phone
    * * Display Name: Phone
    * * SQL Data Type: nvarchar(50)
    * * Description: Primary phone number
    */
    get Phone(): string | null {
        return this.Get('Phone');
    }
    set Phone(value: string | null) {
        this.Set('Phone', value);
    }

    /**
    * * Field Name: FoundedDate
    * * Display Name: Founded Date
    * * SQL Data Type: date
    * * Description: Date the organization was founded or incorporated
    */
    get FoundedDate(): Date | null {
        return this.Get('FoundedDate');
    }
    set FoundedDate(value: Date | null) {
        this.Set('FoundedDate', value);
    }

    /**
    * * Field Name: TaxID
    * * Display Name: Tax ID
    * * SQL Data Type: nvarchar(50)
    * * Description: Tax identification number such as EIN
    */
    get TaxID(): string | null {
        return this.Get('TaxID');
    }
    set TaxID(value: string | null) {
        this.Set('TaxID', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(50)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Dissolved
    *   * Inactive
    * * Description: Current status: Active, Inactive, or Dissolved
    */
    get Status(): 'Active' | 'Dissolved' | 'Inactive' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Dissolved' | 'Inactive') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: WebsiteDomain
    * * Display Name: Website Domain
    * * SQL Data Type: nvarchar(255)
    * * Description: Lower-cased host of Website, without the http(s):// scheme, a leading www. or any path. NULL when Website is empty. Computed and stored, indexed for prefix search by domain.
    */
    get WebsiteDomain(): string | null {
        return this.Get('WebsiteDomain');
    }

    /**
    * * Field Name: Acronym
    * * Display Name: Acronym
    * * SQL Data Type: nvarchar(20)
    * * Description: Short name or initials the organization is commonly known by. Searched by the organization pickers as a starts-with match and shown under the name.
    */
    get Acronym(): string | null {
        return this.Get('Acronym');
    }
    set Acronym(value: string | null) {
        this.Set('Acronym', value);
    }

    /**
    * * Field Name: LinkedCompanyID
    * * Display Name: Linked Company
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Companies (vwCompanies.ID)
    * * Description: Optional 1:1 foreign key to the MJ: Companies record mirrored by this Organization (enforced unique when non-null via UQ_Organization_LinkedCompanyID). Enables internal legal entities and external client/partner organizations to share Organization as the single canonical entity across BizApps.
    */
    get LinkedCompanyID(): string | null {
        return this.Get('LinkedCompanyID');
    }
    set LinkedCompanyID(value: string | null) {
        this.Set('LinkedCompanyID', value);
    }

    /**
    * * Field Name: OrganizationType
    * * Display Name: Organization Type Name
    * * SQL Data Type: nvarchar(100)
    */
    get OrganizationType(): string | null {
        return this.Get('OrganizationType');
    }

    /**
    * * Field Name: Parent
    * * Display Name: Parent Name
    * * SQL Data Type: nvarchar(255)
    */
    get Parent(): string | null {
        return this.Get('Parent');
    }

    /**
    * * Field Name: LinkedCompany
    * * Display Name: Linked Company Name
    * * SQL Data Type: nvarchar(50)
    */
    get LinkedCompany(): string | null {
        return this.Get('LinkedCompany');
    }

    /**
    * * Field Name: RootParentID
    * * Display Name: Root Parent
    * * SQL Data Type: uniqueidentifier
    */
    get RootParentID(): string | null {
        return this.Get('RootParentID');
    }

    /**
    * * Field Name: ParentIDDepth
    * * Display Name: Hierarchy Depth
    * * SQL Data Type: int
    */
    get ParentIDDepth(): number | null {
        return this.Get('ParentIDDepth');
    }

    /**
    * * Field Name: ParentIDPath
    * * Display Name: Hierarchy Path
    * * SQL Data Type: nvarchar(MAX)
    */
    get ParentIDPath(): string | null {
        return this.Get('ParentIDPath');
    }

    /**
    * * Field Name: ParentIDIsLeaf
    * * Display Name: Is Leaf Node
    * * SQL Data Type: bit
    */
    get ParentIDIsLeaf(): boolean | null {
        return this.Get('ParentIDIsLeaf');
    }

    /**
    * * Field Name: ParentIDChildCount
    * * Display Name: Child Count
    * * SQL Data Type: int
    */
    get ParentIDChildCount(): number | null {
        return this.Get('ParentIDChildCount');
    }

    /**
    * * Field Name: PrimaryAddressLine1
    * * Display Name: Address Line 1
    * * SQL Data Type: nvarchar(255)
    */
    get PrimaryAddressLine1(): string | null {
        return this.Get('PrimaryAddressLine1');
    }

    /**
    * * Field Name: PrimaryAddressLine2
    * * Display Name: Address Line 2
    * * SQL Data Type: nvarchar(255)
    */
    get PrimaryAddressLine2(): string | null {
        return this.Get('PrimaryAddressLine2');
    }

    /**
    * * Field Name: PrimaryAddressCity
    * * Display Name: City
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressCity(): string | null {
        return this.Get('PrimaryAddressCity');
    }

    /**
    * * Field Name: PrimaryAddressState
    * * Display Name: State/Province
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressState(): string | null {
        return this.Get('PrimaryAddressState');
    }

    /**
    * * Field Name: PrimaryAddressPostalCode
    * * Display Name: Postal Code
    * * SQL Data Type: nvarchar(20)
    */
    get PrimaryAddressPostalCode(): string | null {
        return this.Get('PrimaryAddressPostalCode');
    }

    /**
    * * Field Name: PrimaryAddressCountry
    * * Display Name: Country
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressCountry(): string | null {
        return this.Get('PrimaryAddressCountry');
    }

    /**
    * * Field Name: PrimaryAddressLatitude
    * * Display Name: Primary Address Latitude
    * * SQL Data Type: decimal(9, 6)
    */
    get PrimaryAddressLatitude(): number | null {
        return this.Get('PrimaryAddressLatitude');
    }

    /**
    * * Field Name: PrimaryAddressLongitude
    * * Display Name: Primary Address Longitude
    * * SQL Data Type: decimal(9, 6)
    */
    get PrimaryAddressLongitude(): number | null {
        return this.Get('PrimaryAddressLongitude');
    }

    /**
    * * Field Name: PrimaryAddressType
    * * Display Name: Address Type
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressType(): string | null {
        return this.Get('PrimaryAddressType');
    }

    /**
    * * Field Name: PrimaryEmail
    * * Display Name: Primary Email
    * * SQL Data Type: nvarchar(500)
    */
    get PrimaryEmail(): string | null {
        return this.Get('PrimaryEmail');
    }

    /**
    * * Field Name: PrimaryPhone
    * * Display Name: Primary Phone
    * * SQL Data Type: nvarchar(500)
    */
    get PrimaryPhone(): string | null {
        return this.Get('PrimaryPhone');
    }

    /**
    * * Field Name: ActivePersonCount
    * * Display Name: Active Staff Count
    * * SQL Data Type: int
    */
    get ActivePersonCount(): number | null {
        return this.Get('ActivePersonCount');
    }

    /**
    * * Field Name: ChildOrgCount
    * * Display Name: Total Child Organizations
    * * SQL Data Type: int
    */
    get ChildOrgCount(): number | null {
        return this.Get('ChildOrgCount');
    }
}


/**
 * MJ_BizApps_Common: People - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: Person
 * * Base View: vwPeople
 * * @description Individual people, optionally linked to MJ system user accounts
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: People')
export class mjBizAppsCommonPersonEntity extends BaseEntity<mjBizAppsCommonPersonEntityType> {

  /**
  * Related records: MJ_BizApps_Common: Contact Methods
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: People record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: People → MJ_BizApps_Common: Contact Methods' relationship; edit that row, not this file.
  *
  */
  public readonly ContactMethods = this.DeclareRelatedRecords<mjBizAppsCommonContactMethodEntity>({
      Name: 'ContactMethods',
        RelatedEntity: 'MJ_BizApps_Common: Contact Methods',
        RelatedEntityJoinField: 'PersonID',
        Load: 'explicit',
        OnRemove: 'delete',
  });


  /**
  * Related records: MJ_BizApps_Common: Relationships
  *
  * Loads, validates and persists as one unit with this MJ_BizApps_Common: People record — see
  * guides/TRANSACTIONS_AND_BATCHING_GUIDE.md. Declared by the RelatedRecordCollection metadata on
  * the 'MJ_BizApps_Common: People → MJ_BizApps_Common: Relationships' relationship; edit that row, not this file.
  *
  */
  public readonly OutgoingRelationships = this.DeclareRelatedRecords<mjBizAppsCommonRelationshipEntity>({
      Name: 'OutgoingRelationships',
        RelatedEntity: 'MJ_BizApps_Common: Relationships',
        RelatedEntityJoinField: 'FromPersonID',
        Load: 'explicit',
        OnRemove: 'delete',
  });

    /**
    * Loads the MJ_BizApps_Common: People record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: People record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonPersonEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: FirstName
    * * Display Name: First Name
    * * SQL Data Type: nvarchar(100)
    * * Description: First (given) name
    */
    get FirstName(): string {
        return this.Get('FirstName');
    }
    set FirstName(value: string) {
        this.Set('FirstName', value);
    }

    /**
    * * Field Name: LastName
    * * Display Name: Last Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Last (family) name
    */
    get LastName(): string {
        return this.Get('LastName');
    }
    set LastName(value: string) {
        this.Set('LastName', value);
    }

    /**
    * * Field Name: MiddleName
    * * Display Name: Middle Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Middle name or initial
    */
    get MiddleName(): string | null {
        return this.Get('MiddleName');
    }
    set MiddleName(value: string | null) {
        this.Set('MiddleName', value);
    }

    /**
    * * Field Name: Prefix
    * * Display Name: Prefix
    * * SQL Data Type: nvarchar(20)
    * * Description: Name prefix such as Dr., Mr., Ms., Rev.
    */
    get Prefix(): string | null {
        return this.Get('Prefix');
    }
    set Prefix(value: string | null) {
        this.Set('Prefix', value);
    }

    /**
    * * Field Name: Suffix
    * * Display Name: Suffix
    * * SQL Data Type: nvarchar(20)
    * * Description: Name suffix such as Jr., III, PhD, Esq.
    */
    get Suffix(): string | null {
        return this.Get('Suffix');
    }
    set Suffix(value: string | null) {
        this.Set('Suffix', value);
    }

    /**
    * * Field Name: PreferredName
    * * Display Name: Preferred Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Nickname or preferred name the person goes by
    */
    get PreferredName(): string | null {
        return this.Get('PreferredName');
    }
    set PreferredName(value: string | null) {
        this.Set('PreferredName', value);
    }

    /**
    * * Field Name: Title
    * * Display Name: Title
    * * SQL Data Type: nvarchar(200)
    * * Description: Professional or job title, e.g. VP of Engineering, Board Director
    */
    get Title(): string | null {
        return this.Get('Title');
    }
    set Title(value: string | null) {
        this.Set('Title', value);
    }

    /**
    * * Field Name: Email
    * * Display Name: Email
    * * SQL Data Type: nvarchar(255)
    * * Description: Primary email address for this person
    */
    get Email(): string | null {
        return this.Get('Email');
    }
    set Email(value: string | null) {
        this.Set('Email', value);
    }

    /**
    * * Field Name: Phone
    * * Display Name: Phone
    * * SQL Data Type: nvarchar(50)
    * * Description: Primary phone number for this person
    */
    get Phone(): string | null {
        return this.Get('Phone');
    }
    set Phone(value: string | null) {
        this.Set('Phone', value);
    }

    /**
    * * Field Name: DateOfBirth
    * * Display Name: Date of Birth
    * * SQL Data Type: date
    * * Description: Date of birth
    */
    get DateOfBirth(): Date | null {
        return this.Get('DateOfBirth');
    }
    set DateOfBirth(value: Date | null) {
        this.Set('DateOfBirth', value);
    }

    /**
    * * Field Name: Gender
    * * Display Name: Gender
    * * SQL Data Type: nvarchar(50)
    * * Description: Gender identity
    */
    get Gender(): string | null {
        return this.Get('Gender');
    }
    set Gender(value: string | null) {
        this.Set('Gender', value);
    }

    /**
    * * Field Name: PhotoURL
    * * Display Name: Photo URL
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Profile photo or avatar. May be an HTTP(S) URL or an inline data URI (NVARCHAR(MAX)).
    */
    get PhotoURL(): string | null {
        return this.Get('PhotoURL');
    }
    set PhotoURL(value: string | null) {
        this.Set('PhotoURL', value);
    }

    /**
    * * Field Name: Bio
    * * Display Name: Bio
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Biographical text or notes about this person
    */
    get Bio(): string | null {
        return this.Get('Bio');
    }
    set Bio(value: string | null) {
        this.Set('Bio', value);
    }

    /**
    * * Field Name: LinkedUserID
    * * Display Name: Linked User ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ: Users (vwUsers.ID)
    * * Description: Optional foreign key to the MemberJunction core User record (__mj.User) when this person is also an authenticated platform user. Enforced 1:1 via UQ_Person_LinkedUserID where not null. Saving a Person never auto-provisions or modifies MJ Users.
    */
    get LinkedUserID(): string | null {
        return this.Get('LinkedUserID');
    }
    set LinkedUserID(value: string | null) {
        this.Set('LinkedUserID', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(50)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Deceased
    *   * Inactive
    * * Description: Current status: Active, Inactive, or Deceased
    */
    get Status(): 'Active' | 'Deceased' | 'Inactive' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Deceased' | 'Inactive') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: SeniorityLevelID
    * * Display Name: Seniority Level
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Seniority Levels (vwSeniorityLevels.ID)
    * * Description: Current primary seniority level for this person.
    */
    get SeniorityLevelID(): string | null {
        return this.Get('SeniorityLevelID');
    }
    set SeniorityLevelID(value: string | null) {
        this.Set('SeniorityLevelID', value);
    }

    /**
    * * Field Name: DisplayName
    * * Display Name: Display Name
    * * SQL Data Type: nvarchar(250)
    * * Description: Full name for display: FirstName LastName Suffix ("John Smith Jr."). Blank parts are skipped; empty when every part is blank. Computed and stored; this is the entity name field.
    */
    get DisplayName(): string {
        return this.Get('DisplayName');
    }

    /**
    * * Field Name: EmailDomain
    * * Display Name: Email Domain
    * * SQL Data Type: nvarchar(255)
    * * Description: Lower-cased domain of Email: the text after the first @. NULL when Email is empty, has no @, or has nothing after it. Computed and stored, indexed for prefix search by domain.
    */
    get EmailDomain(): string | null {
        return this.Get('EmailDomain');
    }

    /**
    * * Field Name: SupervisorPersonID
    * * Display Name: Supervisor
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    * * Description: Optional self-referential foreign key to the Person record who directly supervises this person.
    */
    get SupervisorPersonID(): string | null {
        return this.Get('SupervisorPersonID');
    }
    set SupervisorPersonID(value: string | null) {
        this.Set('SupervisorPersonID', value);
    }

    /**
    * * Field Name: LinkedUser
    * * Display Name: Linked User
    * * SQL Data Type: nvarchar(100)
    */
    get LinkedUser(): string | null {
        return this.Get('LinkedUser');
    }

    /**
    * * Field Name: SeniorityLevel
    * * Display Name: Seniority Level
    * * SQL Data Type: nvarchar(100)
    */
    get SeniorityLevel(): string | null {
        return this.Get('SeniorityLevel');
    }

    /**
    * * Field Name: SupervisorPerson
    * * Display Name: Supervisor Name
    * * SQL Data Type: nvarchar(250)
    */
    get SupervisorPerson(): string | null {
        return this.Get('SupervisorPerson');
    }

    /**
    * * Field Name: RootSupervisorPersonID
    * * Display Name: Root Supervisor Person ID
    * * SQL Data Type: uniqueidentifier
    */
    get RootSupervisorPersonID(): string | null {
        return this.Get('RootSupervisorPersonID');
    }

    /**
    * * Field Name: SupervisorPersonIDDepth
    * * Display Name: Supervisor Person ID Depth
    * * SQL Data Type: int
    */
    get SupervisorPersonIDDepth(): number | null {
        return this.Get('SupervisorPersonIDDepth');
    }

    /**
    * * Field Name: SupervisorPersonIDPath
    * * Display Name: Supervisor Person ID Path
    * * SQL Data Type: nvarchar(MAX)
    */
    get SupervisorPersonIDPath(): string | null {
        return this.Get('SupervisorPersonIDPath');
    }

    /**
    * * Field Name: SupervisorPersonIDIsLeaf
    * * Display Name: Supervisor Person ID Is Leaf
    * * SQL Data Type: bit
    */
    get SupervisorPersonIDIsLeaf(): boolean | null {
        return this.Get('SupervisorPersonIDIsLeaf');
    }

    /**
    * * Field Name: SupervisorPersonIDChildCount
    * * Display Name: Supervisor Person ID Child Count
    * * SQL Data Type: int
    */
    get SupervisorPersonIDChildCount(): number | null {
        return this.Get('SupervisorPersonIDChildCount');
    }

    /**
    * * Field Name: PrimaryAddressLine1
    * * Display Name: Primary Address Line 1
    * * SQL Data Type: nvarchar(255)
    */
    get PrimaryAddressLine1(): string | null {
        return this.Get('PrimaryAddressLine1');
    }

    /**
    * * Field Name: PrimaryAddressLine2
    * * Display Name: Primary Address Line 2
    * * SQL Data Type: nvarchar(255)
    */
    get PrimaryAddressLine2(): string | null {
        return this.Get('PrimaryAddressLine2');
    }

    /**
    * * Field Name: PrimaryAddressCity
    * * Display Name: Primary Address City
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressCity(): string | null {
        return this.Get('PrimaryAddressCity');
    }

    /**
    * * Field Name: PrimaryAddressState
    * * Display Name: Primary Address State
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressState(): string | null {
        return this.Get('PrimaryAddressState');
    }

    /**
    * * Field Name: PrimaryAddressPostalCode
    * * Display Name: Primary Address Postal Code
    * * SQL Data Type: nvarchar(20)
    */
    get PrimaryAddressPostalCode(): string | null {
        return this.Get('PrimaryAddressPostalCode');
    }

    /**
    * * Field Name: PrimaryAddressCountry
    * * Display Name: Primary Address Country
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressCountry(): string | null {
        return this.Get('PrimaryAddressCountry');
    }

    /**
    * * Field Name: PrimaryAddressLatitude
    * * Display Name: Primary Address Latitude
    * * SQL Data Type: decimal(9, 6)
    */
    get PrimaryAddressLatitude(): number | null {
        return this.Get('PrimaryAddressLatitude');
    }

    /**
    * * Field Name: PrimaryAddressLongitude
    * * Display Name: Primary Address Longitude
    * * SQL Data Type: decimal(9, 6)
    */
    get PrimaryAddressLongitude(): number | null {
        return this.Get('PrimaryAddressLongitude');
    }

    /**
    * * Field Name: PrimaryAddressType
    * * Display Name: Primary Address Type
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryAddressType(): string | null {
        return this.Get('PrimaryAddressType');
    }

    /**
    * * Field Name: PrimaryEmail
    * * Display Name: Primary Email
    * * SQL Data Type: nvarchar(500)
    */
    get PrimaryEmail(): string | null {
        return this.Get('PrimaryEmail');
    }

    /**
    * * Field Name: PrimaryPhone
    * * Display Name: Primary Phone
    * * SQL Data Type: nvarchar(500)
    */
    get PrimaryPhone(): string | null {
        return this.Get('PrimaryPhone');
    }

    /**
    * * Field Name: CurrentOrganizationID
    * * Display Name: Current Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    */
    get CurrentOrganizationID(): string | null {
        return this.Get('CurrentOrganizationID');
    }

    /**
    * * Field Name: CurrentOrganizationName
    * * Display Name: Current Organization Name
    * * SQL Data Type: nvarchar(255)
    */
    get CurrentOrganizationName(): string | null {
        return this.Get('CurrentOrganizationName');
    }

    /**
    * * Field Name: CurrentJobTitle
    * * Display Name: Current Job Title
    * * SQL Data Type: nvarchar(255)
    */
    get CurrentJobTitle(): string | null {
        return this.Get('CurrentJobTitle');
    }

    /**
    * * Field Name: PrimaryJobFunctionID
    * * Display Name: Primary Job Function
    * * SQL Data Type: uniqueidentifier
    */
    get PrimaryJobFunctionID(): string | null {
        return this.Get('PrimaryJobFunctionID');
    }

    /**
    * * Field Name: PrimaryJobFunction
    * * Display Name: Primary Job Function Name
    * * SQL Data Type: nvarchar(100)
    */
    get PrimaryJobFunction(): string | null {
        return this.Get('PrimaryJobFunction');
    }
}


/**
 * MJ_BizApps_Common: Person Job Functions - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: PersonJobFunction
 * * Base View: vwPersonJobFunctions
 * * @description 1:M assignment of job functions to a person, supporting plural functions and ranking order.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Person Job Functions')
export class mjBizAppsCommonPersonJobFunctionEntity extends BaseEntity<mjBizAppsCommonPersonJobFunctionEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Person Job Functions record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Person Job Functions record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonPersonJobFunctionEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Person Job Functions entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Confidence: Confidence score must be a value between 0.0 and 1.0 (inclusive) if it is provided, representing a valid probability range.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateConfidenceRange(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * Confidence score must be a value between 0.0 and 1.0 (inclusive) if it is provided, representing a valid probability range.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateConfidenceRange(result: ValidationResult) {
    	if (this.Confidence != null && (this.Confidence < 0.0 || this.Confidence > 1.0)) {
    		result.Errors.push(new ValidationErrorInfo(
    			"Confidence",
    			"Confidence score must be between 0.0 and 1.0.",
    			this.Confidence,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: PersonID
    * * Display Name: Person
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    */
    get PersonID(): string {
        return this.Get('PersonID');
    }
    set PersonID(value: string) {
        this.Set('PersonID', value);
    }

    /**
    * * Field Name: JobFunctionID
    * * Display Name: Job Function
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Job Functions (vwJobFunctions.ID)
    */
    get JobFunctionID(): string {
        return this.Get('JobFunctionID');
    }
    set JobFunctionID(value: string) {
        this.Set('JobFunctionID', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Rank order sequence for a person with multiple job functions (Sequence 1 = primary).
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: Source
    * * Display Name: Source
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Manual
    * * Value List Type: List
    * * Possible Values 
    *   * Derived
    *   * Manual
    * * Description: Provenance of this function assignment (Manual by user, or Derived by automated pipeline).
    */
    get Source(): 'Derived' | 'Manual' {
        return this.Get('Source');
    }
    set Source(value: 'Derived' | 'Manual') {
        this.Set('Source', value);
    }

    /**
    * * Field Name: Confidence
    * * Display Name: Confidence
    * * SQL Data Type: decimal(5, 4)
    * * Description: Confidence score between 0.0 and 1.0 when derived by an AI feature pipeline.
    */
    get Confidence(): number | null {
        return this.Get('Confidence');
    }
    set Confidence(value: number | null) {
        this.Set('Confidence', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: Person
    * * Display Name: Person Name
    * * SQL Data Type: nvarchar(250)
    */
    get Person(): string | null {
        return this.Get('Person');
    }

    /**
    * * Field Name: JobFunction
    * * Display Name: Job Function Name
    * * SQL Data Type: nvarchar(100)
    */
    get JobFunction(): string | null {
        return this.Get('JobFunction');
    }
}


/**
 * MJ_BizApps_Common: Person Position Change Events - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: PersonPositionChangeEvent
 * * Base View: vwPersonPositionChangeEvents
 * * @description Idempotent record of a detected person job/title/employer transition, evaluated against Activity.MeaningfulnessScore warmth gates and optionally linked to a downstream Task or standing-order signal.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Person Position Change Events')
export class mjBizAppsCommonPersonPositionChangeEventEntity extends BaseEntity<mjBizAppsCommonPersonPositionChangeEventEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Person Position Change Events record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Person Position Change Events record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonPersonPositionChangeEventEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Person Position Change Events entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * MaxMeaningfulnessScore: MaxMeaningfulnessScore must be null or between 0.00 and 5.00 inclusive.
    * * MeaningfulActivityCount: MeaningfulActivityCount must be 0 or greater.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidatePersonPositionChangeEventMaxMeaningfulnessScore(result);
        this.ValidatePersonPositionChangeEventMeaningfulActivityCount(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * MaxMeaningfulnessScore must be null or between 0.00 and 5.00 inclusive.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidatePersonPositionChangeEventMaxMeaningfulnessScore(result: ValidationResult) {
    	if (this.MaxMeaningfulnessScore != null && (!Number.isFinite(this.MaxMeaningfulnessScore) || this.MaxMeaningfulnessScore < 0.0 || this.MaxMeaningfulnessScore > 5.0)) {
    		result.Errors.push(new ValidationErrorInfo("MaxMeaningfulnessScore", "Max Meaningfulness Score must be between 0.00 and 5.00.", this.MaxMeaningfulnessScore, ValidationErrorType.Failure));
    	}
    }

    /**
    * MeaningfulActivityCount must be 0 or greater.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidatePersonPositionChangeEventMeaningfulActivityCount(result: ValidationResult) {
    	if (this.MeaningfulActivityCount != null && this.MeaningfulActivityCount < 0) {
    		result.Errors.push(new ValidationErrorInfo("MeaningfulActivityCount", "Meaningful Activity Count must be 0 or greater.", this.MeaningfulActivityCount, ValidationErrorType.Failure));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the person position change event.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: IdempotencyKey
    * * Display Name: Idempotency Key
    * * SQL Data Type: nvarchar(150)
    * * Description: Deterministic unique key ensuring repeated detection runs do not emit duplicate position change events.
    */
    get IdempotencyKey(): string {
        return this.Get('IdempotencyKey');
    }
    set IdempotencyKey(value: string) {
        this.Set('IdempotencyKey', value);
    }

    /**
    * * Field Name: PositionChangeEventTypeID
    * * Display Name: Position Change Event Type ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Position Change Event Types (vwPositionChangeEventTypes.ID)
    * * Description: Foreign key to PositionChangeEventType identifying the kind of transition.
    */
    get PositionChangeEventTypeID(): string {
        return this.Get('PositionChangeEventTypeID');
    }
    set PositionChangeEventTypeID(value: string) {
        this.Set('PositionChangeEventTypeID', value);
    }

    /**
    * * Field Name: PositionChangeMatchMethodID
    * * Display Name: Position Change Match Method ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Position Change Match Methods (vwPositionChangeMatchMethods.ID)
    * * Description: Foreign key to PositionChangeMatchMethod indicating how the Person record was matched.
    */
    get PositionChangeMatchMethodID(): string {
        return this.Get('PositionChangeMatchMethodID');
    }
    set PositionChangeMatchMethodID(value: string) {
        this.Set('PositionChangeMatchMethodID', value);
    }

    /**
    * * Field Name: ExternalIdentityID
    * * Display Name: External Identity ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: External Identities (vwExternalIdentities.ID)
    * * Description: Optional foreign key to ExternalIdentity when the person was matched through an external identity link.
    */
    get ExternalIdentityID(): string | null {
        return this.Get('ExternalIdentityID');
    }
    set ExternalIdentityID(value: string | null) {
        this.Set('ExternalIdentityID', value);
    }

    /**
    * * Field Name: PersonID
    * * Display Name: Person ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    * * Description: Foreign key to the Person whose position changed.
    */
    get PersonID(): string {
        return this.Get('PersonID');
    }
    set PersonID(value: string) {
        this.Set('PersonID', value);
    }

    /**
    * * Field Name: PreviousOrganizationID
    * * Display Name: Previous Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Optional foreign key to the Person's previous Organization.
    */
    get PreviousOrganizationID(): string | null {
        return this.Get('PreviousOrganizationID');
    }
    set PreviousOrganizationID(value: string | null) {
        this.Set('PreviousOrganizationID', value);
    }

    /**
    * * Field Name: NewOrganizationID
    * * Display Name: New Organization ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    * * Description: Optional foreign key to the Person's new Organization.
    */
    get NewOrganizationID(): string | null {
        return this.Get('NewOrganizationID');
    }
    set NewOrganizationID(value: string | null) {
        this.Set('NewOrganizationID', value);
    }

    /**
    * * Field Name: PreviousTitle
    * * Display Name: Previous Title
    * * SQL Data Type: nvarchar(255)
    * * Description: Person's previous role title prior to this change.
    */
    get PreviousTitle(): string | null {
        return this.Get('PreviousTitle');
    }
    set PreviousTitle(value: string | null) {
        this.Set('PreviousTitle', value);
    }

    /**
    * * Field Name: NewTitle
    * * Display Name: New Title
    * * SQL Data Type: nvarchar(255)
    * * Description: Person's new role title after this change.
    */
    get NewTitle(): string | null {
        return this.Get('NewTitle');
    }
    set NewTitle(value: string | null) {
        this.Set('NewTitle', value);
    }

    /**
    * * Field Name: IsNewTopExecutive
    * * Display Name: Is New Top Executive
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True when the new position represents the destination organization's top staff executive role.
    */
    get IsNewTopExecutive(): boolean {
        return this.Get('IsNewTopExecutive');
    }
    set IsNewTopExecutive(value: boolean) {
        this.Set('IsNewTopExecutive', value);
    }

    /**
    * * Field Name: EffectiveDate
    * * Display Name: Effective Date
    * * SQL Data Type: date
    * * Description: Effective date of the position or employer change.
    */
    get EffectiveDate(): Date {
        return this.Get('EffectiveDate');
    }
    set EffectiveDate(value: Date) {
        this.Set('EffectiveDate', value);
    }

    /**
    * * Field Name: MaxMeaningfulnessScore
    * * Display Name: Max Meaningfulness Score
    * * SQL Data Type: decimal(3, 2)
    * * Description: Highest Activity.MeaningfulnessScore (0.00 to 5.00) observed for this person within the warmth lookback window.
    */
    get MaxMeaningfulnessScore(): number | null {
        return this.Get('MaxMeaningfulnessScore');
    }
    set MaxMeaningfulnessScore(value: number | null) {
        this.Set('MaxMeaningfulnessScore', value);
    }

    /**
    * * Field Name: MeaningfulActivityCount
    * * Display Name: Meaningful Activity Count
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Count of activities meeting the meaningfulness threshold within the warmth lookback window.
    */
    get MeaningfulActivityCount(): number {
        return this.Get('MeaningfulActivityCount');
    }
    set MeaningfulActivityCount(value: number) {
        this.Set('MeaningfulActivityCount', value);
    }

    /**
    * * Field Name: Priority
    * * Display Name: Priority
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Medium
    * * Value List Type: List
    * * Possible Values 
    *   * Critical
    *   * High
    *   * Low
    *   * Medium
    * * Description: Evaluated alert priority: Critical, High, Medium, or Low.
    */
    get Priority(): 'Critical' | 'High' | 'Low' | 'Medium' {
        return this.Get('Priority');
    }
    set Priority(value: 'Critical' | 'High' | 'Low' | 'Medium') {
        this.Set('Priority', value);
    }

    /**
    * * Field Name: AlertStatus
    * * Display Name: Alert Status
    * * SQL Data Type: nvarchar(30)
    * * Default Value: Pending
    * * Value List Type: List
    * * Possible Values 
    *   * Actioned
    *   * Dismissed
    *   * Pending
    *   * Suppressed
    *   * TaskCreated
    * * Description: Alert workflow status: Pending, TaskCreated, Suppressed, Dismissed, or Actioned.
    */
    get AlertStatus(): 'Actioned' | 'Dismissed' | 'Pending' | 'Suppressed' | 'TaskCreated' {
        return this.Get('AlertStatus');
    }
    set AlertStatus(value: 'Actioned' | 'Dismissed' | 'Pending' | 'Suppressed' | 'TaskCreated') {
        this.Set('AlertStatus', value);
    }

    /**
    * * Field Name: TaskID
    * * Display Name: Task ID
    * * SQL Data Type: uniqueidentifier
    * * Description: Optional soft reference UUID to a downstream Task created for this position change alert.
    */
    get TaskID(): string | null {
        return this.Get('TaskID');
    }
    set TaskID(value: string | null) {
        this.Set('TaskID', value);
    }

    /**
    * * Field Name: StandingOrderSignalID
    * * Display Name: Standing Order Signal ID
    * * SQL Data Type: nvarchar(150)
    * * Description: Optional correlation identifier for downstream standing-order or workflow signal dispatch.
    */
    get StandingOrderSignalID(): string | null {
        return this.Get('StandingOrderSignalID');
    }
    set StandingOrderSignalID(value: string | null) {
        this.Set('StandingOrderSignalID', value);
    }

    /**
    * * Field Name: DetectedAt
    * * Display Name: Detected At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    * * Description: UTC timestamp when this position change event was detected and recorded.
    */
    get DetectedAt(): Date {
        return this.Get('DetectedAt');
    }
    set DetectedAt(value: Date) {
        this.Set('DetectedAt', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: PositionChangeEventType
    * * Display Name: Position Change Event Type
    * * SQL Data Type: nvarchar(100)
    */
    get PositionChangeEventType(): string | null {
        return this.Get('PositionChangeEventType');
    }

    /**
    * * Field Name: PositionChangeMatchMethod
    * * Display Name: Position Change Match Method
    * * SQL Data Type: nvarchar(100)
    */
    get PositionChangeMatchMethod(): string | null {
        return this.Get('PositionChangeMatchMethod');
    }

    /**
    * * Field Name: Person
    * * Display Name: Person
    * * SQL Data Type: nvarchar(250)
    */
    get Person(): string | null {
        return this.Get('Person');
    }

    /**
    * * Field Name: PreviousOrganization
    * * Display Name: Previous Organization
    * * SQL Data Type: nvarchar(255)
    */
    get PreviousOrganization(): string | null {
        return this.Get('PreviousOrganization');
    }

    /**
    * * Field Name: NewOrganization
    * * Display Name: New Organization
    * * SQL Data Type: nvarchar(255)
    */
    get NewOrganization(): string | null {
        return this.Get('NewOrganization');
    }
}


/**
 * MJ_BizApps_Common: Position Change Event Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: PositionChangeEventType
 * * Base View: vwPositionChangeEventTypes
 * * @description Lookup table categorizing person position change events (such as MovedOrganization, ChangedTitle, and NewTopExecutive) with default alert priorities.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Position Change Event Types')
export class mjBizAppsCommonPositionChangeEventTypeEntity extends BaseEntity<mjBizAppsCommonPositionChangeEventTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Position Change Event Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Position Change Event Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonPositionChangeEventTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the position change event type.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Human-readable display name for the position change event type.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Code
    * * Display Name: Code
    * * SQL Data Type: nvarchar(50)
    * * Description: Stable programmatic code for the event type (MovedOrganization, ChangedTitle, NewTopExecutive).
    */
    get Code(): string {
        return this.Get('Code');
    }
    set Code(value: string) {
        this.Set('Code', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(500)
    * * Description: Optional description of when this position change event type is emitted.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: IconClass
    * * Display Name: Icon Class
    * * SQL Data Type: nvarchar(100)
    * * Description: Font Awesome icon class displayed alongside events of this type.
    */
    get IconClass(): string | null {
        return this.Get('IconClass');
    }
    set IconClass(value: string | null) {
        this.Set('IconClass', value);
    }

    /**
    * * Field Name: DefaultPriority
    * * Display Name: Default Priority
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Medium
    * * Value List Type: List
    * * Possible Values 
    *   * Critical
    *   * High
    *   * Low
    *   * Medium
    * * Description: Default alert priority for events of this type: Critical, High, Medium, or Low.
    */
    get DefaultPriority(): 'Critical' | 'High' | 'Low' | 'Medium' {
        return this.Get('DefaultPriority');
    }
    set DefaultPriority(value: 'Critical' | 'High' | 'Low' | 'Medium') {
        this.Set('DefaultPriority', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Indicates whether this event type is active.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Position Change Match Methods - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: PositionChangeMatchMethod
 * * Base View: vwPositionChangeMatchMethods
 * * @description Vendor-neutral lookup table describing how a person was matched during position change detection (ExternalIdentity, Email, HistoricalEmail, Manual).
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Position Change Match Methods')
export class mjBizAppsCommonPositionChangeMatchMethodEntity extends BaseEntity<mjBizAppsCommonPositionChangeMatchMethodEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Position Change Match Methods record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Position Change Match Methods record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonPositionChangeMatchMethodEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    * * Description: Unique identifier for the position change match method.
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Human-readable name for the match method.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Code
    * * Display Name: Code
    * * SQL Data Type: nvarchar(50)
    * * Description: Stable programmatic code for the match method (ExternalIdentity, Email, HistoricalEmail, Manual).
    */
    get Code(): string {
        return this.Get('Code');
    }
    set Code(value: string) {
        this.Set('Code', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(500)
    * * Description: Optional description of how this match method resolves a person record.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Is Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Indicates whether this match method is active.
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Relationship Types - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: RelationshipType
 * * Base View: vwRelationshipTypes
 * * @description Defines types of relationships between people and organizations with directionality and labeling
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Relationship Types')
export class mjBizAppsCommonRelationshipTypeEntity extends BaseEntity<mjBizAppsCommonRelationshipTypeEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Relationship Types record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Relationship Types record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonRelationshipTypeEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Display name for the relationship type, e.g. Employee, Spouse, Partner
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of this relationship type
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Category
    * * Display Name: Category
    * * SQL Data Type: nvarchar(50)
    * * Value List Type: List
    * * Possible Values 
    *   * OrganizationToOrganization
    *   * PersonToOrganization
    *   * PersonToPerson
    * * Description: Which entity types this relationship connects: PersonToPerson, PersonToOrganization, or OrganizationToOrganization
    */
    get Category(): 'OrganizationToOrganization' | 'PersonToOrganization' | 'PersonToPerson' {
        return this.Get('Category');
    }
    set Category(value: 'OrganizationToOrganization' | 'PersonToOrganization' | 'PersonToPerson') {
        this.Set('Category', value);
    }

    /**
    * * Field Name: IsDirectional
    * * Display Name: Is Directional
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether the relationship has a direction. False for symmetric relationships like Spouse or Partner
    */
    get IsDirectional(): boolean {
        return this.Get('IsDirectional');
    }
    set IsDirectional(value: boolean) {
        this.Set('IsDirectional', value);
    }

    /**
    * * Field Name: ForwardLabel
    * * Display Name: Forward Label
    * * SQL Data Type: nvarchar(100)
    * * Description: Label describing the From-to-To direction, e.g. is employee of, is parent of
    */
    get ForwardLabel(): string | null {
        return this.Get('ForwardLabel');
    }
    set ForwardLabel(value: string | null) {
        this.Set('ForwardLabel', value);
    }

    /**
    * * Field Name: ReverseLabel
    * * Display Name: Reverse Label
    * * SQL Data Type: nvarchar(100)
    * * Description: Label describing the To-to-From direction, e.g. employs, is child of
    */
    get ReverseLabel(): string | null {
        return this.Get('ReverseLabel');
    }
    set ReverseLabel(value: string | null) {
        this.Set('ReverseLabel', value);
    }

    /**
    * * Field Name: IsActive
    * * Display Name: Active
    * * SQL Data Type: bit
    * * Default Value: 1
    * * Description: Whether this type is available for selection in the UI. Inactive types are hidden from dropdowns but preserved for existing records
    */
    get IsActive(): boolean {
        return this.Get('IsActive');
    }
    set IsActive(value: boolean) {
        this.Set('IsActive', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}


/**
 * MJ_BizApps_Common: Relationships - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: Relationship
 * * Base View: vwRelationships
 * * @description Typed, directional links between people and organizations supporting Person-to-Person, Person-to-Organization, and Organization-to-Organization relationships
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Relationships')
export class mjBizAppsCommonRelationshipEntity extends BaseEntity<mjBizAppsCommonRelationshipEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Relationships record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Relationships record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonRelationshipEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * Validate() method override for MJ_BizApps_Common: Relationships entity. This is an auto-generated method that invokes the generated validators for this entity for the following fields:
    * * Table-Level: A relationship must be linked to exactly one source: either a person or an organization. This ensures that the origin of the relationship is clearly defined and prevents data where both or neither are specified.
    * * Table-Level: A relationship must be linked to exactly one target: either a person or an organization. This ensures that the destination of the relationship is clearly defined and prevents ambiguous or missing links.
    * @public
    * @method
    * @override
    */
    public override Validate(): ValidationResult {
        const result = super.Validate();
        this.ValidateFromPersonOrFromOrganizationExclusivity(result);
        this.ValidateToPersonOrToOrganizationExclusivity(result);
        result.Success = result.Success && (result.Errors.length === 0);

        return result;
    }

    /**
    * A relationship must be linked to exactly one source: either a person or an organization. This ensures that the origin of the relationship is clearly defined and prevents data where both or neither are specified.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateFromPersonOrFromOrganizationExclusivity(result: ValidationResult) {
    	const hasPerson = this.FromPersonID != null;
    	const hasOrg = this.FromOrganizationID != null;
    
    	if ((hasPerson && hasOrg) || (!hasPerson && !hasOrg)) {
    		result.Errors.push(new ValidationErrorInfo(
    			"FromPersonID",
    			"You must specify either a Person or an Organization as the source, but not both and not neither.",
    			this.FromPersonID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * A relationship must be linked to exactly one target: either a person or an organization. This ensures that the destination of the relationship is clearly defined and prevents ambiguous or missing links.
    * @param result - the ValidationResult object to add any errors or warnings to
    * @public
    * @method
    */
    public ValidateToPersonOrToOrganizationExclusivity(result: ValidationResult) {
    	// Ensure that exactly one of ToPersonID or ToOrganizationID is populated
    	const hasPerson = this.ToPersonID != null;
    	const hasOrganization = this.ToOrganizationID != null;
    
    	if ((hasPerson && hasOrganization) || (!hasPerson && !hasOrganization)) {
    		result.Errors.push(new ValidationErrorInfo(
    			"ToPersonID",
    			"A relationship must be associated with either a person or an organization, but not both and not neither.",
    			this.ToPersonID,
    			ValidationErrorType.Failure
    		));
    	}
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: RelationshipTypeID
    * * Display Name: Relationship Type ID
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Relationship Types (vwRelationshipTypes.ID)
    */
    get RelationshipTypeID(): string {
        return this.Get('RelationshipTypeID');
    }
    set RelationshipTypeID(value: string) {
        this.Set('RelationshipTypeID', value);
    }

    /**
    * * Field Name: FromPersonID
    * * Display Name: From Person
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    */
    get FromPersonID(): string | null {
        return this.Get('FromPersonID');
    }
    set FromPersonID(value: string | null) {
        this.Set('FromPersonID', value);
    }

    /**
    * * Field Name: FromOrganizationID
    * * Display Name: From Organization
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    */
    get FromOrganizationID(): string | null {
        return this.Get('FromOrganizationID');
    }
    set FromOrganizationID(value: string | null) {
        this.Set('FromOrganizationID', value);
    }

    /**
    * * Field Name: ToPersonID
    * * Display Name: To Person
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: People (vwPeople.ID)
    */
    get ToPersonID(): string | null {
        return this.Get('ToPersonID');
    }
    set ToPersonID(value: string | null) {
        this.Set('ToPersonID', value);
    }

    /**
    * * Field Name: ToOrganizationID
    * * Display Name: To Organization
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Organizations (vwOrganizations.ID)
    */
    get ToOrganizationID(): string | null {
        return this.Get('ToOrganizationID');
    }
    set ToOrganizationID(value: string | null) {
        this.Set('ToOrganizationID', value);
    }

    /**
    * * Field Name: Title
    * * Display Name: Title
    * * SQL Data Type: nvarchar(255)
    * * Description: Contextual title for this specific relationship, e.g. CEO, Primary Contact, Founding Member
    */
    get Title(): string | null {
        return this.Get('Title');
    }
    set Title(value: string | null) {
        this.Set('Title', value);
    }

    /**
    * * Field Name: StartDate
    * * Display Name: Start Date
    * * SQL Data Type: date
    * * Description: Date the relationship began
    */
    get StartDate(): Date | null {
        return this.Get('StartDate');
    }
    set StartDate(value: Date | null) {
        this.Set('StartDate', value);
    }

    /**
    * * Field Name: EndDate
    * * Display Name: End Date
    * * SQL Data Type: date
    * * Description: Date the relationship ended, if applicable
    */
    get EndDate(): Date | null {
        return this.Get('EndDate');
    }
    set EndDate(value: Date | null) {
        this.Set('EndDate', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(50)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Ended
    *   * Inactive
    * * Description: Current status: Active, Inactive, or Ended
    */
    get Status(): 'Active' | 'Ended' | 'Inactive' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Ended' | 'Inactive') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: Notes
    * * Display Name: Notes
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Additional notes about this relationship
    */
    get Notes(): string | null {
        return this.Get('Notes');
    }
    set Notes(value: string | null) {
        this.Set('Notes', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }

    /**
    * * Field Name: JobFunctionID
    * * Display Name: Job Function
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Job Functions (vwJobFunctions.ID)
    * * Description: Company-specific job function for this relationship/employment link.
    */
    get JobFunctionID(): string | null {
        return this.Get('JobFunctionID');
    }
    set JobFunctionID(value: string | null) {
        this.Set('JobFunctionID', value);
    }

    /**
    * * Field Name: SeniorityLevelID
    * * Display Name: Seniority Level
    * * SQL Data Type: uniqueidentifier
    * * Related Entity/Foreign Key: MJ_BizApps_Common: Seniority Levels (vwSeniorityLevels.ID)
    * * Description: Company-specific seniority level for this relationship/employment link.
    */
    get SeniorityLevelID(): string | null {
        return this.Get('SeniorityLevelID');
    }
    set SeniorityLevelID(value: string | null) {
        this.Set('SeniorityLevelID', value);
    }

    /**
    * * Field Name: IsTopExecutive
    * * Display Name: Is Top Executive
    * * SQL Data Type: bit
    * * Default Value: 0
    * * Description: True strictly when this relationship represents the organization's top staff executive (such as CEO, Executive Director, President & CEO, Chief Staff Executive, or standalone Managing Director); false for other C-suite direct reports, division heads, vice presidents, non-executive board roles, and individual contributors. Defaults to false.
    */
    get IsTopExecutive(): boolean {
        return this.Get('IsTopExecutive');
    }
    set IsTopExecutive(value: boolean) {
        this.Set('IsTopExecutive', value);
    }

    /**
    * * Field Name: RelationshipType
    * * Display Name: Relationship Type
    * * SQL Data Type: nvarchar(100)
    */
    get RelationshipType(): string | null {
        return this.Get('RelationshipType');
    }

    /**
    * * Field Name: FromPerson
    * * Display Name: From Person
    * * SQL Data Type: nvarchar(250)
    */
    get FromPerson(): string | null {
        return this.Get('FromPerson');
    }

    /**
    * * Field Name: FromOrganization
    * * Display Name: From Organization Name
    * * SQL Data Type: nvarchar(255)
    */
    get FromOrganization(): string | null {
        return this.Get('FromOrganization');
    }

    /**
    * * Field Name: ToPerson
    * * Display Name: To Person
    * * SQL Data Type: nvarchar(250)
    */
    get ToPerson(): string | null {
        return this.Get('ToPerson');
    }

    /**
    * * Field Name: ToOrganization
    * * Display Name: To Organization Name
    * * SQL Data Type: nvarchar(255)
    */
    get ToOrganization(): string | null {
        return this.Get('ToOrganization');
    }

    /**
    * * Field Name: JobFunction
    * * Display Name: Job Function Name
    * * SQL Data Type: nvarchar(100)
    */
    get JobFunction(): string | null {
        return this.Get('JobFunction');
    }

    /**
    * * Field Name: SeniorityLevel
    * * Display Name: Seniority Level Name
    * * SQL Data Type: nvarchar(100)
    */
    get SeniorityLevel(): string | null {
        return this.Get('SeniorityLevel');
    }

    /**
    * * Field Name: DisplayName
    * * Display Name: Display Name
    * * SQL Data Type: nvarchar(1000)
    */
    get DisplayName(): string | null {
        return this.Get('DisplayName');
    }
}


/**
 * MJ_BizApps_Common: Seniority Levels - strongly typed entity sub-class
 * * Schema: __mj_BizAppsCommon
 * * Base Table: SeniorityLevel
 * * Base View: vwSeniorityLevels
 * * @description Career seniority levels carrying rank order (IC, Manager, Director, VP, C-Level) for skill and scope classification.
 * * Primary Key: ID
 * @extends {BaseEntity}
 * @class
 * @public
 */
@RegisterClass(BaseEntity, 'MJ_BizApps_Common: Seniority Levels')
export class mjBizAppsCommonSeniorityLevelEntity extends BaseEntity<mjBizAppsCommonSeniorityLevelEntityType> {
    /**
    * Loads the MJ_BizApps_Common: Seniority Levels record from the database
    * @param ID: string - primary key value to load the MJ_BizApps_Common: Seniority Levels record.
    * @param EntityRelationshipsToLoad - (optional) the relationships to load
    * @returns {Promise<boolean>} - true if successful, false otherwise
    * @public
    * @async
    * @memberof mjBizAppsCommonSeniorityLevelEntity
    * @method
    * @override
    */
    public async Load(ID: string, EntityRelationshipsToLoad?: string[]) : Promise<boolean> {
        const compositeKey: CompositeKey = new CompositeKey();
        compositeKey.KeyValuePairs.push({ FieldName: 'ID', Value: ID });
        return await super.InnerLoad(compositeKey, EntityRelationshipsToLoad);
    }

    /**
    * * Field Name: ID
    * * Display Name: ID
    * * SQL Data Type: uniqueidentifier
    * * Default Value: newsequentialid()
    */
    get ID(): string {
        return this.Get('ID');
    }
    set ID(value: string) {
        this.Set('ID', value);
    }

    /**
    * * Field Name: Name
    * * Display Name: Name
    * * SQL Data Type: nvarchar(100)
    * * Description: Unique display name of the seniority level.
    */
    get Name(): string {
        return this.Get('Name');
    }
    set Name(value: string) {
        this.Set('Name', value);
    }

    /**
    * * Field Name: Description
    * * Display Name: Description
    * * SQL Data Type: nvarchar(MAX)
    * * Description: Detailed description of the seniority level and role expectations.
    */
    get Description(): string | null {
        return this.Get('Description');
    }
    set Description(value: string | null) {
        this.Set('Description', value);
    }

    /**
    * * Field Name: Sequence
    * * Display Name: Sequence
    * * SQL Data Type: int
    * * Default Value: 0
    * * Description: Rank order sequence from entry-level/IC to executive/C-level.
    */
    get Sequence(): number {
        return this.Get('Sequence');
    }
    set Sequence(value: number) {
        this.Set('Sequence', value);
    }

    /**
    * * Field Name: Status
    * * Display Name: Status
    * * SQL Data Type: nvarchar(20)
    * * Default Value: Active
    * * Value List Type: List
    * * Possible Values 
    *   * Active
    *   * Disabled
    * * Description: Lifecycle status (Active, Inactive) of the seniority level.
    */
    get Status(): 'Active' | 'Disabled' {
        return this.Get('Status');
    }
    set Status(value: 'Active' | 'Disabled') {
        this.Set('Status', value);
    }

    /**
    * * Field Name: __mj_CreatedAt
    * * Display Name: Created At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_CreatedAt(): Date {
        return this.Get('__mj_CreatedAt');
    }

    /**
    * * Field Name: __mj_UpdatedAt
    * * Display Name: Updated At
    * * SQL Data Type: datetimeoffset
    * * Default Value: getutcdate()
    */
    get __mj_UpdatedAt(): Date {
        return this.Get('__mj_UpdatedAt');
    }
}

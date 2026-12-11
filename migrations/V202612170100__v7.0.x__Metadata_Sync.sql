-- =============================================================================================
-- BizApps Common v7.0.x -- Metadata_Sync (MJ 6.3 / v7.0.0 release)
-- =============================================================================================
-- Ships all metadata/ changes since v5.72.0 for v7.0.0 (MJ 6.3):
--   1. Common Application: DefaultForNewUser = 0, DefaultSequence = 400, plus 2 compiled widgets
--      (CommonRecentActivityWidget, CommonPeopleDirectoryWidget).
--   2. __mj_BizAppsCommon schema Application: Status = 'Disabled', DefaultForNewUser = 0.
--   3. Chief of Staff AI Skill ('Common Directory & Activity'), agent link, and 4 skill actions.
--   4. EntityAccessPolicy rows for MJ_BizApps_Common: Activities (Owner + ParentInherit).
--   5. RowLevelSecurityFilter rows ('Common: Accessible Activities', 'Common: Accessible Activity Links').
--   6. EntityPermission UI-role ReadRLSFilterID bindings for Activities and Activity Links.
--   7. EntityField.Configuration hierarchy closure metadata for Organization.ParentID and
--      Person.SupervisorPersonID.
--   8. EntityField form layout for Person.SupervisorPersonID and Person.SupervisorPerson.
--   9. RelationshipType 'Reports To' (idempotent seed).
--
-- Fully idempotent: safe to run on fresh installs and upgrades from v5.72.x.
-- =============================================================================================

-- 1. Common Application defaults
UPDATE [${mjSchema}].[Application]
SET [DefaultForNewUser] = 0,
    [DefaultSequence] = 400
WHERE [ID] = '5CD45116-9CDB-4050-A6C2-755803478056';
GO

-- 2. Common compiled widgets (MJ: Components)
IF EXISTS (SELECT 1 FROM [${mjSchema}].[Application] WHERE [ID] = '5CD45116-9CDB-4050-A6C2-755803478056')
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[Component] WHERE [ID] = '2CCFD7AC-9111-4C92-8171-C219229D37E7')
    BEGIN
        INSERT INTO [${mjSchema}].[Component] (
            [ID], [ApplicationID], [Name], [Namespace], [Version], [Title], [Description],
            [Type], [Status], [ApprovalStatus], [ExecutionMode], [DriverClass],
            [Icon], [Category], [SupportedSurfaces], [Specification]
        ) VALUES (
            '2CCFD7AC-9111-4C92-8171-C219229D37E7', '5CD45116-9CDB-4050-A6C2-755803478056', N'CommonRecentActivityWidget', N'Common/Widgets', N'1.0.0', N'Common Recent Activity', N'Latest updates across Common activities, people, organizations, and relationships.',
            N'Widget', N'Published', N'Approved', N'Compiled', N'CommonRecentActivityWidget',
            N'fa-solid fa-clock-rotate-left', N'Directory & Activity', N'home,dashboard,mobile,tray', N'{"name":"CommonRecentActivityWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Recent Activity","description":"Latest updates across Common activities, people, organizations, and relationships.","type":"widget","driverClass":"CommonRecentActivityWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","mobile","tray"]}'
        );
    END
    ELSE
    BEGIN
        UPDATE [${mjSchema}].[Component]
        SET [ApplicationID] = '5CD45116-9CDB-4050-A6C2-755803478056',
            [Name] = N'CommonRecentActivityWidget',
            [Namespace] = N'Common/Widgets',
            [Version] = N'1.0.0',
            [Title] = N'Common Recent Activity',
            [Description] = N'Latest updates across Common activities, people, organizations, and relationships.',
            [Type] = N'Widget',
            [Status] = N'Published',
            [ApprovalStatus] = N'Approved',
            [ExecutionMode] = N'Compiled',
            [DriverClass] = N'CommonRecentActivityWidget',
            [Icon] = N'fa-solid fa-clock-rotate-left',
            [Category] = N'Directory & Activity',
            [SupportedSurfaces] = N'home,dashboard,mobile,tray',
            [Specification] = N'{"name":"CommonRecentActivityWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common Recent Activity","description":"Latest updates across Common activities, people, organizations, and relationships.","type":"widget","driverClass":"CommonRecentActivityWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","mobile","tray"]}'
        WHERE [ID] = '2CCFD7AC-9111-4C92-8171-C219229D37E7';
    END
END
GO

IF EXISTS (SELECT 1 FROM [${mjSchema}].[Application] WHERE [ID] = '5CD45116-9CDB-4050-A6C2-755803478056')
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[Component] WHERE [ID] = '0791DB43-E687-40A6-8045-D8CC050D3C44')
    BEGIN
        INSERT INTO [${mjSchema}].[Component] (
            [ID], [ApplicationID], [Name], [Namespace], [Version], [Title], [Description],
            [Type], [Status], [ApprovalStatus], [ExecutionMode], [DriverClass],
            [Icon], [Category], [SupportedSurfaces], [Specification]
        ) VALUES (
            '0791DB43-E687-40A6-8045-D8CC050D3C44', '5CD45116-9CDB-4050-A6C2-755803478056', N'CommonPeopleDirectoryWidget', N'Common/Widgets', N'1.0.0', N'Common People Directory', N'Directory of people with role, organization affiliation, and primary contact status.',
            N'Widget', N'Published', N'Approved', N'Compiled', N'CommonPeopleDirectoryWidget',
            N'fa-solid fa-address-book', N'Directory & Activity', N'home,dashboard,desktop-widget', N'{"name":"CommonPeopleDirectoryWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common People Directory","description":"Directory of people with role, organization affiliation, and primary contact status.","type":"widget","driverClass":"CommonPeopleDirectoryWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","desktop-widget"]}'
        );
    END
    ELSE
    BEGIN
        UPDATE [${mjSchema}].[Component]
        SET [ApplicationID] = '5CD45116-9CDB-4050-A6C2-755803478056',
            [Name] = N'CommonPeopleDirectoryWidget',
            [Namespace] = N'Common/Widgets',
            [Version] = N'1.0.0',
            [Title] = N'Common People Directory',
            [Description] = N'Directory of people with role, organization affiliation, and primary contact status.',
            [Type] = N'Widget',
            [Status] = N'Published',
            [ApprovalStatus] = N'Approved',
            [ExecutionMode] = N'Compiled',
            [DriverClass] = N'CommonPeopleDirectoryWidget',
            [Icon] = N'fa-solid fa-address-book',
            [Category] = N'Directory & Activity',
            [SupportedSurfaces] = N'home,dashboard,desktop-widget',
            [Specification] = N'{"name":"CommonPeopleDirectoryWidget","namespace":"Common/Widgets","version":"1.0.0","title":"Common People Directory","description":"Directory of people with role, organization affiliation, and primary contact status.","type":"widget","driverClass":"CommonPeopleDirectoryWidget","defaultColSpan":6,"supportedSurfaces":["home","dashboard","desktop-widget"]}'
        WHERE [ID] = '0791DB43-E687-40A6-8045-D8CC050D3C44';
    END
END
GO

-- 3. Disable auto-created __mj_BizAppsCommon schema application
UPDATE [${mjSchema}].[Application]
SET [Status] = N'Disabled',
    [DefaultForNewUser] = 0
WHERE [Name] = N'__mj_BizAppsCommon';
GO

-- 4. Chief of Staff AI Skill ('Common Directory & Activity')
DECLARE @SystemUserID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[User] WHERE [Name] = N'System');
IF @SystemUserID IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
    BEGIN
        INSERT INTO [${mjSchema}].[AISkill] (
            [ID], [Name], [Description], [Instructions], [Status], [ActivationMode],
            [Category], [IconClass], [CreatedByUserID]
        ) VALUES (
            '189FE93A-7576-43DB-B18D-72FE486EDECF', N'Common Directory & Activity', N'Look up people, organizations, relationships, contact methods, consent status, and unified timeline activities, discover cross-app customer/party signals, and log manual activities. Installed by the BizApps Common app.',
            N'# Common Directory & Activity Skill

**BizApps Common** is installed in this environment. It is the shared foundation for people, organizations, relationships, contact methods, addresses, communication consent, and the unified cross-app activity timeline.

Use this skill whenever the user asks about a person, organization, contact details, reporting/organizational relationships, communication consent, recent touchpoints/activities, or which organizations/people are active customers across installed apps — or asks you to log a call, note, meeting, or touchpoint on the timeline.

## Core Data Access & RLS Rules

- **Always read through `RunView` or the bound typed actions — never raw SQL.** Row-Level Security (RLS) and entity/query permissions evaluate under the calling user''s `ContextUser` identity.
- **Respect activity privacy and connection ownership:**
  - `MJ_BizApps_Common: Activities` has `Visibility` (`''Internal''` | `''Private''`) and `LoggedByUserID`. Never expose `''Private''` activities belonging to another user.
  - `MJ_BizApps_Common: Activity Sync Connections` is scoped to `OwnerUserID`.
  - `Common.GetPartySignals` runs every `Party Signals` query as the calling user; queries the user lacks permission to read return in `Warnings` and contribute zero rows.
- **Never infer missing records as non-existent globally** — if a query returns empty or a warning, explain that no accessible records matched for the caller.

## Main Entities & Key Fields

| Entity | Purpose | Key Fields & Statuses |
| --- | --- | --- |
| `MJ_BizApps_Common: People` | Individual people (internal employees, contacts, partners, members) | `FirstName`, `LastName`, `DisplayName`, `PreferredName`, `Title`, `Email`, `EmailDomain`, `Phone`, `LinkedUserID`, `SupervisorPersonID`, `Status` (`''Active''` \| `''Inactive''` \| `''Deceased''`) |
| `MJ_BizApps_Common: Organizations` | Companies, accounts, institutions, and legal entities | `Name`, `LegalName`, `Acronym`, `OrganizationTypeID`, `ParentID`, `Website`, `WebsiteDomain`, `Email`, `Phone`, `LinkedCompanyID`, `Status` (`''Active''` \| `''Inactive''` \| `''Dissolved''`) |
| `MJ_BizApps_Common: Relationships` | Typed links between people and/or organizations (employment, board, vendor, household) | `RelationshipTypeID`, `FromPersonID`, `FromOrganizationID`, `ToPersonID`, `ToOrganizationID`, `Title`, `StartDate`, `EndDate`, `Status` (`''Active''` \| `''Inactive''` \| `''Ended''`), `JobFunctionID`, `SeniorityLevelID` |
| `MJ_BizApps_Common: Contact Methods` | Emails, phones, social/messaging handles attached to a person or organization | `PersonID`, `OrganizationID`, `ContactTypeID`, `Value`, `Label`, `IsPrimary` |
| `MJ_BizApps_Common: Contact Method Consents` | Opt-in / opt-out communication consent per purpose and requesting org | `ContactMethodID`, `ConsentPurposeID`, `RequestingOrganizationID`, `ConsentStatus` (`''Opted In''` \| `''Opted Out''` \| `''Not Specified''`) |
| `MJ_BizApps_Common: Addresses` & `MJ_BizApps_Common: Address Links` | Physical and billing/shipping addresses linked to parties | `Line1`, `City`, `StateProvince`, `PostalCode`, `Country`, `DisplayName` |
| `MJ_BizApps_Common: Activities` | Unified interaction timeline (emails, calls, meetings, notes, system events) | `ActivityTypeID`, `StartedAt`, `EndedAt`, `Title`, `Description`, `Direction` (`''Inbound''` \| `''Outbound''` \| `''Internal''`), `Status` (`''Logged''` \| `''Completed''` \| `''Scheduled''` \| `''Cancelled''` \| `''Failed''`), `Outcome`, `Visibility` (`''Internal''` \| `''Private''`), `Source` (`''Manual''` \| `''Integration''` \| `''System''`), `LoggedByUserID`, `ArtifactID` |
| `MJ_BizApps_Common: Activity Links` | Polymorphic links connecting an activity to people, organizations, or downstream records (deals, orders, tickets) | `ActivityID`, `Role` (`''Regarding''` \| `''Participant''` \| `''From''` \| `''To''` \| `''Cc''` \| `''Bcc''` \| `''Organizer''` \| `''Attendee''` \| `''LoggedFor''`), `EntityID`, `RecordID`, `IdentityKind`, `IdentityValue` |
| `MJ_BizApps_Common: Activity Sync Connections` | Per-user mailbox/calendar sync configurations | `Name`, `Provider` (`''Microsoft365''` \| `''Gmail''` \| `''Zoom''` \| `''Generic''`), `Status` (`''Active''` \| `''Paused''` \| `''Disabled''` \| `''Error''`), `OwnerUserID`, `Mailbox`, `LastSyncAt`, `LastError` |

## Bound Typed Actions

1. **`Common.GetPartySignals`** (read-only): Returns the merged roster of organizations and people that installed apps recognize as customers or active parties (e.g., orders, won deals), strictly filtered by the caller''s query permissions. Inspect `Warnings` if any signal source was unavailable to the caller.
2. **`Common.LogActivity`** (write — confirm before logging unless the user explicitly asked to log it): Writes one `MJ_BizApps_Common: Activities` row and its `MJ_BizApps_Common: Activity Links` atomically via `ActivityWriter`. Always pass accurate `TypeCode`, `Title`, `EntityName`, `RecordID`, and `Visibility`.

## Common Chief of Staff Workflows

1. **"Who is [person/org] and what is our latest touchpoint?"**
   - Query `MJ_BizApps_Common: People` or `MJ_BizApps_Common: Organizations` (`Status = ''Active''` first), follow `MJ_BizApps_Common: Relationships` for role/affiliation and `MJ_BizApps_Common: Contact Methods` for primary channels.
   - Join recent `MJ_BizApps_Common: Activity Links` (matching `RecordID`) to `MJ_BizApps_Common: Activities` ordered by `StartedAt DESC` to summarize the latest touchpoints.
2. **"Can we contact [person] for [purpose]?"**
   - Check `MJ_BizApps_Common: Contact Methods` and `MJ_BizApps_Common: Contact Method Consents` before drafting or suggesting outreach; honor `''Opted Out''` strictly.
3. **"Which organizations are active customers?"**
   - Call `Common.GetPartySignals` rather than hard-coding one downstream app''s definition, then enrich top matches from `MJ_BizApps_Common: Organizations` / `MJ_BizApps_Common: People`.
4. **"Log a call/note with [person/org]"**
   - Resolve the exact `Person` or `Organization` `ID` first, confirm ambiguity if multiple matches exist, then call `Common.LogActivity`.
5. **Mailbox sync diagnostics:** Inspect `MJ_BizApps_Common: Activity Sync Connections` and `MJ_BizApps_Common: Activity Sync Runs` via `RunView` to surface `Status = ''Error''` or stale `LastSyncAt` on the caller''s own connections; do not trigger global `Sync Activities` without explicit admin intent.
',
            N'Active', N'Auto', N'Operations', N'fa-solid fa-address-book', @SystemUserID
        );
    END
    ELSE
    BEGIN
        UPDATE [${mjSchema}].[AISkill]
        SET [Name] = N'Common Directory & Activity',
            [Description] = N'Look up people, organizations, relationships, contact methods, consent status, and unified timeline activities, discover cross-app customer/party signals, and log manual activities. Installed by the BizApps Common app.',
            [Instructions] = N'# Common Directory & Activity Skill

**BizApps Common** is installed in this environment. It is the shared foundation for people, organizations, relationships, contact methods, addresses, communication consent, and the unified cross-app activity timeline.

Use this skill whenever the user asks about a person, organization, contact details, reporting/organizational relationships, communication consent, recent touchpoints/activities, or which organizations/people are active customers across installed apps — or asks you to log a call, note, meeting, or touchpoint on the timeline.

## Core Data Access & RLS Rules

- **Always read through `RunView` or the bound typed actions — never raw SQL.** Row-Level Security (RLS) and entity/query permissions evaluate under the calling user''s `ContextUser` identity.
- **Respect activity privacy and connection ownership:**
  - `MJ_BizApps_Common: Activities` has `Visibility` (`''Internal''` | `''Private''`) and `LoggedByUserID`. Never expose `''Private''` activities belonging to another user.
  - `MJ_BizApps_Common: Activity Sync Connections` is scoped to `OwnerUserID`.
  - `Common.GetPartySignals` runs every `Party Signals` query as the calling user; queries the user lacks permission to read return in `Warnings` and contribute zero rows.
- **Never infer missing records as non-existent globally** — if a query returns empty or a warning, explain that no accessible records matched for the caller.

## Main Entities & Key Fields

| Entity | Purpose | Key Fields & Statuses |
| --- | --- | --- |
| `MJ_BizApps_Common: People` | Individual people (internal employees, contacts, partners, members) | `FirstName`, `LastName`, `DisplayName`, `PreferredName`, `Title`, `Email`, `EmailDomain`, `Phone`, `LinkedUserID`, `SupervisorPersonID`, `Status` (`''Active''` \| `''Inactive''` \| `''Deceased''`) |
| `MJ_BizApps_Common: Organizations` | Companies, accounts, institutions, and legal entities | `Name`, `LegalName`, `Acronym`, `OrganizationTypeID`, `ParentID`, `Website`, `WebsiteDomain`, `Email`, `Phone`, `LinkedCompanyID`, `Status` (`''Active''` \| `''Inactive''` \| `''Dissolved''`) |
| `MJ_BizApps_Common: Relationships` | Typed links between people and/or organizations (employment, board, vendor, household) | `RelationshipTypeID`, `FromPersonID`, `FromOrganizationID`, `ToPersonID`, `ToOrganizationID`, `Title`, `StartDate`, `EndDate`, `Status` (`''Active''` \| `''Inactive''` \| `''Ended''`), `JobFunctionID`, `SeniorityLevelID` |
| `MJ_BizApps_Common: Contact Methods` | Emails, phones, social/messaging handles attached to a person or organization | `PersonID`, `OrganizationID`, `ContactTypeID`, `Value`, `Label`, `IsPrimary` |
| `MJ_BizApps_Common: Contact Method Consents` | Opt-in / opt-out communication consent per purpose and requesting org | `ContactMethodID`, `ConsentPurposeID`, `RequestingOrganizationID`, `ConsentStatus` (`''Opted In''` \| `''Opted Out''` \| `''Not Specified''`) |
| `MJ_BizApps_Common: Addresses` & `MJ_BizApps_Common: Address Links` | Physical and billing/shipping addresses linked to parties | `Line1`, `City`, `StateProvince`, `PostalCode`, `Country`, `DisplayName` |
| `MJ_BizApps_Common: Activities` | Unified interaction timeline (emails, calls, meetings, notes, system events) | `ActivityTypeID`, `StartedAt`, `EndedAt`, `Title`, `Description`, `Direction` (`''Inbound''` \| `''Outbound''` \| `''Internal''`), `Status` (`''Logged''` \| `''Completed''` \| `''Scheduled''` \| `''Cancelled''` \| `''Failed''`), `Outcome`, `Visibility` (`''Internal''` \| `''Private''`), `Source` (`''Manual''` \| `''Integration''` \| `''System''`), `LoggedByUserID`, `ArtifactID` |
| `MJ_BizApps_Common: Activity Links` | Polymorphic links connecting an activity to people, organizations, or downstream records (deals, orders, tickets) | `ActivityID`, `Role` (`''Regarding''` \| `''Participant''` \| `''From''` \| `''To''` \| `''Cc''` \| `''Bcc''` \| `''Organizer''` \| `''Attendee''` \| `''LoggedFor''`), `EntityID`, `RecordID`, `IdentityKind`, `IdentityValue` |
| `MJ_BizApps_Common: Activity Sync Connections` | Per-user mailbox/calendar sync configurations | `Name`, `Provider` (`''Microsoft365''` \| `''Gmail''` \| `''Zoom''` \| `''Generic''`), `Status` (`''Active''` \| `''Paused''` \| `''Disabled''` \| `''Error''`), `OwnerUserID`, `Mailbox`, `LastSyncAt`, `LastError` |

## Bound Typed Actions

1. **`Common.GetPartySignals`** (read-only): Returns the merged roster of organizations and people that installed apps recognize as customers or active parties (e.g., orders, won deals), strictly filtered by the caller''s query permissions. Inspect `Warnings` if any signal source was unavailable to the caller.
2. **`Common.LogActivity`** (write — confirm before logging unless the user explicitly asked to log it): Writes one `MJ_BizApps_Common: Activities` row and its `MJ_BizApps_Common: Activity Links` atomically via `ActivityWriter`. Always pass accurate `TypeCode`, `Title`, `EntityName`, `RecordID`, and `Visibility`.

## Common Chief of Staff Workflows

1. **"Who is [person/org] and what is our latest touchpoint?"**
   - Query `MJ_BizApps_Common: People` or `MJ_BizApps_Common: Organizations` (`Status = ''Active''` first), follow `MJ_BizApps_Common: Relationships` for role/affiliation and `MJ_BizApps_Common: Contact Methods` for primary channels.
   - Join recent `MJ_BizApps_Common: Activity Links` (matching `RecordID`) to `MJ_BizApps_Common: Activities` ordered by `StartedAt DESC` to summarize the latest touchpoints.
2. **"Can we contact [person] for [purpose]?"**
   - Check `MJ_BizApps_Common: Contact Methods` and `MJ_BizApps_Common: Contact Method Consents` before drafting or suggesting outreach; honor `''Opted Out''` strictly.
3. **"Which organizations are active customers?"**
   - Call `Common.GetPartySignals` rather than hard-coding one downstream app''s definition, then enrich top matches from `MJ_BizApps_Common: Organizations` / `MJ_BizApps_Common: People`.
4. **"Log a call/note with [person/org]"**
   - Resolve the exact `Person` or `Organization` `ID` first, confirm ambiguity if multiple matches exist, then call `Common.LogActivity`.
5. **Mailbox sync diagnostics:** Inspect `MJ_BizApps_Common: Activity Sync Connections` and `MJ_BizApps_Common: Activity Sync Runs` via `RunView` to surface `Status = ''Error''` or stale `LastSyncAt` on the caller''s own connections; do not trigger global `Sync Activities` without explicit admin intent.
',
            [Status] = N'Active',
            [ActivationMode] = N'Auto',
            [Category] = N'Operations',
            [IconClass] = N'fa-solid fa-address-book'
        WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF';
    END
END
GO

-- Bind skill to Chief of Staff agent (when agent exists)
DECLARE @CosAgentID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[AIAgent] WHERE [Name] = N'Chief of Staff');
IF @CosAgentID IS NOT NULL AND EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AIAgentSkill] WHERE [ID] = 'F3321EF5-59B8-4030-8377-97127D093855' OR ([AgentID] = @CosAgentID AND [SkillID] = '189FE93A-7576-43DB-B18D-72FE486EDECF'))
    BEGIN
        INSERT INTO [${mjSchema}].[AIAgentSkill] ([ID], [AgentID], [SkillID], [Status])
        VALUES ('F3321EF5-59B8-4030-8377-97127D093855', @CosAgentID, '189FE93A-7576-43DB-B18D-72FE486EDECF', N'Active');
    END
END
GO

-- Bind skill actions
IF EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
BEGIN
    DECLARE @ActionID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[Action] WHERE [Name] = N'Common.GetPartySignals');
    IF @ActionID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AISkillAction] WHERE [ID] = '591ED6A1-BF78-4AD7-BA65-CABDA81F008B' OR ([SkillID] = '189FE93A-7576-43DB-B18D-72FE486EDECF' AND [ActionID] = @ActionID))
    BEGIN
        INSERT INTO [${mjSchema}].[AISkillAction] ([ID], [SkillID], [ActionID], [Role], [ExposeToModel])
        VALUES ('591ED6A1-BF78-4AD7-BA65-CABDA81F008B', '189FE93A-7576-43DB-B18D-72FE486EDECF', @ActionID, N'Tool', 1);
    END
END
GO

IF EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
BEGIN
    DECLARE @ActionID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[Action] WHERE [Name] = N'Common.LogActivity');
    IF @ActionID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AISkillAction] WHERE [ID] = '5D3C9AA3-B842-4FD4-A344-CEB93C6051C2' OR ([SkillID] = '189FE93A-7576-43DB-B18D-72FE486EDECF' AND [ActionID] = @ActionID))
    BEGIN
        INSERT INTO [${mjSchema}].[AISkillAction] ([ID], [SkillID], [ActionID], [Role], [ExposeToModel])
        VALUES ('5D3C9AA3-B842-4FD4-A344-CEB93C6051C2', '189FE93A-7576-43DB-B18D-72FE486EDECF', @ActionID, N'Tool', 1);
    END
END
GO

IF EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
BEGIN
    DECLARE @ActionID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[Action] WHERE [Name] = N'Get Records');
    IF @ActionID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AISkillAction] WHERE [ID] = 'B4A1E8C2-73D9-4F10-8C65-1A2E9D4F7B01' OR ([SkillID] = '189FE93A-7576-43DB-B18D-72FE486EDECF' AND [ActionID] = @ActionID))
    BEGIN
        INSERT INTO [${mjSchema}].[AISkillAction] ([ID], [SkillID], [ActionID], [Role], [ExposeToModel])
        VALUES ('B4A1E8C2-73D9-4F10-8C65-1A2E9D4F7B01', '189FE93A-7576-43DB-B18D-72FE486EDECF', @ActionID, N'Tool', 1);
    END
END
GO

IF EXISTS (SELECT 1 FROM [${mjSchema}].[AISkill] WHERE [ID] = '189FE93A-7576-43DB-B18D-72FE486EDECF')
BEGIN
    DECLARE @ActionID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[Action] WHERE [Name] = N'Get Record');
    IF @ActionID IS NOT NULL AND NOT EXISTS (SELECT 1 FROM [${mjSchema}].[AISkillAction] WHERE [ID] = 'C5B2F9D3-84EA-4021-9D76-2B3F0E5A8C02' OR ([SkillID] = '189FE93A-7576-43DB-B18D-72FE486EDECF' AND [ActionID] = @ActionID))
    BEGIN
        INSERT INTO [${mjSchema}].[AISkillAction] ([ID], [SkillID], [ActionID], [Role], [ExposeToModel])
        VALUES ('C5B2F9D3-84EA-4021-9D76-2B3F0E5A8C02', '189FE93A-7576-43DB-B18D-72FE486EDECF', @ActionID, N'Tool', 1);
    END
END
GO

-- 5. EntityAccessPolicy rows for MJ_BizApps_Common: Activities
DECLARE @ActivitiesEntityID UNIQUEIDENTIFIER = (SELECT TOP (1) [ID] FROM [${mjSchema}].[Entity] WHERE [Name] = N'MJ_BizApps_Common: Activities');
IF @ActivitiesEntityID IS NOT NULL
BEGIN
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityAccessPolicy] WHERE [ID] = 'E5A10001-72E5-4E70-A075-116219CA5A5D')
    BEGIN
        INSERT INTO [${mjSchema}].[EntityAccessPolicy] (
            [ID], [EntityID], [Name], [Description], [PolicyKind], [SourceEntityID], [TargetRecordField],
            [PrincipalSourceType], [PrincipalIDField], [VisibilityField], [VisibilityTierMapJSON],
            [DefaultMaxVisibilityTier], [InheritUpHierarchy], [PropagatesToLinked],
            [CanRead], [CanUpdate], [CanDelete], [CanShare], [ParentEntityField], [ConditionRulesJSON], [IsActive], [Sequence]
        ) VALUES (
            'E5A10001-72E5-4E70-A075-116219CA5A5D', @ActivitiesEntityID, N'Common: Activity Owner Access', N'Grants the logging user (and their reporting-chain supervisors via InheritUpHierarchy) access to Activities, mapping Private to tier 0 and Internal to tier 1.', N'Owner', @ActivitiesEntityID, N'ID',
            N'User', N'LoggedByUserID', N'Visibility', N'{"Private":0,"Internal":1}',
            0, 1, 0,
            1, 1, 1, 0, NULL, NULL, 1, 10
        );
    END
    ELSE
    BEGIN
        UPDATE [${mjSchema}].[EntityAccessPolicy]
        SET [EntityID] = @ActivitiesEntityID,
            [Name] = N'Common: Activity Owner Access',
            [Description] = N'Grants the logging user (and their reporting-chain supervisors via InheritUpHierarchy) access to Activities, mapping Private to tier 0 and Internal to tier 1.',
            [PolicyKind] = N'Owner',
            [SourceEntityID] = @ActivitiesEntityID,
            [TargetRecordField] = N'ID',
            [PrincipalSourceType] = N'User',
            [PrincipalIDField] = N'LoggedByUserID',
            [VisibilityField] = N'Visibility',
            [VisibilityTierMapJSON] = N'{"Private":0,"Internal":1}',
            [DefaultMaxVisibilityTier] = 0,
            [InheritUpHierarchy] = 1,
            [PropagatesToLinked] = 0,
            [CanRead] = 1,
            [CanUpdate] = 1,
            [CanDelete] = 1,
            [CanShare] = 0,
            [ParentEntityField] = NULL,
            [ConditionRulesJSON] = NULL,
            [IsActive] = 1,
            [Sequence] = 10
        WHERE [ID] = 'E5A10001-72E5-4E70-A075-116219CA5A5D';
    END
    IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[EntityAccessPolicy] WHERE [ID] = 'E5A10002-72E5-4E70-A075-116219CA5A5D')
    BEGIN
        INSERT INTO [${mjSchema}].[EntityAccessPolicy] (
            [ID], [EntityID], [Name], [Description], [PolicyKind], [SourceEntityID], [TargetRecordField],
            [PrincipalSourceType], [PrincipalIDField], [VisibilityField], [VisibilityTierMapJSON],
            [DefaultMaxVisibilityTier], [InheritUpHierarchy], [PropagatesToLinked],
            [CanRead], [CanUpdate], [CanDelete], [CanShare], [ParentEntityField], [ConditionRulesJSON], [IsActive], [Sequence]
        ) VALUES (
            'E5A10002-72E5-4E70-A075-116219CA5A5D', @ActivitiesEntityID, N'Common: Activity Parent Containment', N'Allows Internal child Activities in a thread to inherit read access from ancestor Activities via RecordHierarchyClosure (Containment).', N'ParentInherit', @ActivitiesEntityID, N'ID',
            NULL, NULL, NULL, NULL,
            1, 0, 1,
            1, 0, 0, 0, N'ParentActivityID', NULL, 1, 20
        );
    END
    ELSE
    BEGIN
        UPDATE [${mjSchema}].[EntityAccessPolicy]
        SET [EntityID] = @ActivitiesEntityID,
            [Name] = N'Common: Activity Parent Containment',
            [Description] = N'Allows Internal child Activities in a thread to inherit read access from ancestor Activities via RecordHierarchyClosure (Containment).',
            [PolicyKind] = N'ParentInherit',
            [SourceEntityID] = @ActivitiesEntityID,
            [TargetRecordField] = N'ID',
            [PrincipalSourceType] = NULL,
            [PrincipalIDField] = NULL,
            [VisibilityField] = NULL,
            [VisibilityTierMapJSON] = NULL,
            [DefaultMaxVisibilityTier] = 1,
            [InheritUpHierarchy] = 0,
            [PropagatesToLinked] = 1,
            [CanRead] = 1,
            [CanUpdate] = 0,
            [CanDelete] = 0,
            [CanShare] = 0,
            [ParentEntityField] = N'ParentActivityID',
            [ConditionRulesJSON] = NULL,
            [IsActive] = 1,
            [Sequence] = 20
        WHERE [ID] = 'E5A10002-72E5-4E70-A075-116219CA5A5D';
    END
END
GO

-- 6. RowLevelSecurityFilter rows ('Common: Accessible Activities', 'Common: Accessible Activity Links')
IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[RowLevelSecurityFilter] WHERE [ID] = 'E5F10001-72E5-4E70-A075-116219CA5A5D')
BEGIN
    INSERT INTO [${mjSchema}].[RowLevelSecurityFilter] ([ID], [Name], [Description], [FilterText], [PlatformVariants])
    VALUES (
        'E5F10001-72E5-4E70-A075-116219CA5A5D',
        N'Common: Accessible Activities',
        N'Template-generated Native/Native RLS filter for MJ_BizApps_Common: Activities using RecordAccessGrant, UserEffectivePrincipal, RecordHierarchyClosure (Containment), and ActivityLink.RecordUUID.',
        N'(([LoggedByUserID] = ''{{UserID}}'' AND [LoggedByUserID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'') OR [ID] IN (SELECT [rag].[RecordUUID] FROM [__mj].[RecordAccessGrant] AS [rag] INNER JOIN [__mj].[UserEffectivePrincipal] AS [uep] ON [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] WHERE [rag].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rag].[RecordUUID] IS NOT NULL AND [uep].[UserID] = ''{{UserID}}'' AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()) AND [rag].[CanRead] = 1 AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())) OR [ID] IN (SELECT [rhc_p].[DescendantUUID] FROM [__mj].[RecordHierarchyClosure] AS [rhc_p] INNER JOIN [__mj].[RecordAccessGrant] AS [rag] ON [rag].[EntityID] = [rhc_p].[EntityID] AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID] INNER JOIN [__mj].[UserEffectivePrincipal] AS [uep] ON [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] WHERE [rhc_p].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rhc_p].[InheritanceScope] = N''Containment'' AND [rhc_p].[Depth] > 0 AND [rag].[CanRead] = 1 AND [uep].[UserID] = ''{{UserID}}'' AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()) AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())) OR [ID] IN (SELECT [rag_b].[RecordUUID] FROM [__mj].[RecordAccessGrant] AS [rag_b] WHERE [rag_b].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rag_b].[RecordUUID] IS NOT NULL AND [rag_b].[CanRead] = 1 AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE()) AND ([rag_b].[PrincipalType] = N''Public'' OR ([rag_b].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')))) OR ([Visibility] = N''Internal'' AND [ID] IN (SELECT [al].[ActivityID] FROM [__mj_bizappscommon].[ActivityLink] AS [al] INNER JOIN [__mj].[Entity] AS [te] ON [te].[ID] = [al].[EntityID] WHERE [al].[ActivityID] IS NOT NULL AND [al].[EntityID] IS NOT NULL AND (([te].[RecordAccessModel] = N''RecordGrant'' AND (EXISTS (SELECT 1 FROM [__mj].[RecordAccessGrant] AS [rag] WHERE [rag].[EntityID] = [al].[EntityID] AND (([al].[RecordUUID] IS NOT NULL AND [rag].[RecordUUID] = [al].[RecordUUID]) OR ([al].[RecordUUID] IS NULL AND [rag].[RecordKey] = (CASE WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) END))) AND [rag].[PropagatesToLinked] = 1 AND [rag].[CanRead] = 1 AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE()) AND (([rag].[PrincipalType] = N''Public'' OR ([rag].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM [__mj].[UserEffectivePrincipal] AS [uep] WHERE [uep].[UserID] = ''{{UserID}}'' AND [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE())))) OR ([te].[HasContainmentClosure] = 1 AND [al].[RecordUUID] IS NOT NULL AND EXISTS (SELECT 1 FROM [__mj].[RecordHierarchyClosure] AS [rhc_p] INNER JOIN [__mj].[RecordAccessGrant] AS [rag] ON [rag].[EntityID] = [rhc_p].[EntityID] AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID] WHERE [rhc_p].[EntityID] = [al].[EntityID] AND [rhc_p].[InheritanceScope] = N''Containment'' AND [rhc_p].[DescendantUUID] = [al].[RecordUUID] AND [rhc_p].[Depth] > 0 AND [rag].[PropagatesToLinked] = 1 AND [rag].[CanRead] = 1 AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE()) AND (([rag].[PrincipalType] = N''Public'' OR ([rag].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM [__mj].[UserEffectivePrincipal] AS [uep] WHERE [uep].[UserID] = ''{{UserID}}'' AND [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()))))))) OR ([te].[RecordAccessModel] = N''Catalog'' AND NOT EXISTS (SELECT 1 FROM [__mj_bizappscommon].[ActivityLink] AS [al_scoped] INNER JOIN [__mj].[Entity] AS [te_scoped] ON [te_scoped].[ID] = [al_scoped].[EntityID] WHERE [al_scoped].[ActivityID] = [al].[ActivityID] AND [te_scoped].[RecordAccessModel] <> N''Catalog'') AND EXISTS (SELECT 1 FROM [__mj].[EntityPermission] AS [ep] INNER JOIN [__mj].[UserRole] AS [ur] ON [ur].[RoleID] = [ep].[RoleID] WHERE [ep].[EntityID] = [al].[EntityID] AND [ur].[UserID] = ''{{UserID}}'' AND [ep].[CanRead] = 1 AND ([ep].[Type] IS NULL OR [ep].[Type] <> N''Deny'')) AND NOT EXISTS (SELECT 1 FROM [__mj].[EntityPermission] AS [epd] INNER JOIN [__mj].[UserRole] AS [urd] ON [urd].[RoleID] = [epd].[RoleID] WHERE [epd].[EntityID] = [al].[EntityID] AND [urd].[UserID] = ''{{UserID}}'' AND [epd].[CanRead] = 1 AND [epd].[Type] = N''Deny''))))))',
        N'{"FilterText":{"postgresql":"((\"LoggedByUserID\" = ''{{UserID}}'' AND \"LoggedByUserID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'') OR \"ID\" IN (SELECT rag.\"RecordUUID\" FROM \"__mj\".\"RecordAccessGrant\" AS rag INNER JOIN \"__mj\".\"UserEffectivePrincipal\" AS uep ON uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" WHERE rag.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rag.\"RecordUUID\" IS NOT NULL AND uep.\"UserID\" = ''{{UserID}}'' AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()) AND rag.\"CanRead\" = TRUE AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())) OR \"ID\" IN (SELECT rhc_p.\"DescendantUUID\" FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag ON rag.\"EntityID\" = rhc_p.\"EntityID\" AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\" INNER JOIN \"__mj\".\"UserEffectivePrincipal\" AS uep ON uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" WHERE rhc_p.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rhc_p.\"InheritanceScope\" = ''Containment'' AND rhc_p.\"Depth\" > 0 AND rag.\"CanRead\" = TRUE AND uep.\"UserID\" = ''{{UserID}}'' AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()) AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())) OR \"ID\" IN (SELECT rag_b.\"RecordUUID\" FROM \"__mj\".\"RecordAccessGrant\" AS rag_b WHERE rag_b.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rag_b.\"RecordUUID\" IS NOT NULL AND rag_b.\"CanRead\" = TRUE AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW()) AND (rag_b.\"PrincipalType\" = ''Public'' OR (rag_b.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')))) OR (\"Visibility\" = ''Internal'' AND \"ID\" IN (SELECT al.\"ActivityID\" FROM \"__mj_bizappscommon\".\"ActivityLink\" AS al INNER JOIN \"__mj\".\"Entity\" AS te ON te.\"ID\" = al.\"EntityID\" WHERE al.\"ActivityID\" IS NOT NULL AND al.\"EntityID\" IS NOT NULL AND ((te.\"RecordAccessModel\" = ''RecordGrant'' AND (EXISTS (SELECT 1 FROM \"__mj\".\"RecordAccessGrant\" AS rag WHERE rag.\"EntityID\" = al.\"EntityID\" AND ((al.\"RecordUUID\" IS NOT NULL AND rag.\"RecordUUID\" = al.\"RecordUUID\") OR (al.\"RecordUUID\" IS NULL AND rag.\"RecordKey\" = (CASE WHEN octet_length(convert_to(lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))) AND rag.\"PropagatesToLinked\" = TRUE AND rag.\"CanRead\" = TRUE AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW()) AND ((rag.\"PrincipalType\" = ''Public'' OR (rag.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM \"__mj\".\"UserEffectivePrincipal\" AS uep WHERE uep.\"UserID\" = ''{{UserID}}'' AND uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW())))) OR (te.\"HasContainmentClosure\" = TRUE AND al.\"RecordUUID\" IS NOT NULL AND EXISTS (SELECT 1 FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag ON rag.\"EntityID\" = rhc_p.\"EntityID\" AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\" WHERE rhc_p.\"EntityID\" = al.\"EntityID\" AND rhc_p.\"InheritanceScope\" = ''Containment'' AND rhc_p.\"DescendantUUID\" = al.\"RecordUUID\" AND rhc_p.\"Depth\" > 0 AND rag.\"PropagatesToLinked\" = TRUE AND rag.\"CanRead\" = TRUE AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW()) AND ((rag.\"PrincipalType\" = ''Public'' OR (rag.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM \"__mj\".\"UserEffectivePrincipal\" AS uep WHERE uep.\"UserID\" = ''{{UserID}}'' AND uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()))))))) OR (te.\"RecordAccessModel\" = ''Catalog'' AND NOT EXISTS (SELECT 1 FROM \"__mj_bizappscommon\".\"ActivityLink\" AS al_scoped INNER JOIN \"__mj\".\"Entity\" AS te_scoped ON te_scoped.\"ID\" = al_scoped.\"EntityID\" WHERE al_scoped.\"ActivityID\" = al.\"ActivityID\" AND te_scoped.\"RecordAccessModel\" <> ''Catalog'') AND EXISTS (SELECT 1 FROM \"__mj\".\"EntityPermission\" AS ep INNER JOIN \"__mj\".\"UserRole\" AS ur ON ur.\"RoleID\" = ep.\"RoleID\" WHERE ep.\"EntityID\" = al.\"EntityID\" AND ur.\"UserID\" = ''{{UserID}}'' AND ep.\"CanRead\" = TRUE AND (ep.\"Type\" IS NULL OR ep.\"Type\" <> ''Deny'')) AND NOT EXISTS (SELECT 1 FROM \"__mj\".\"EntityPermission\" AS epd INNER JOIN \"__mj\".\"UserRole\" AS urd ON urd.\"RoleID\" = epd.\"RoleID\" WHERE epd.\"EntityID\" = al.\"EntityID\" AND urd.\"UserID\" = ''{{UserID}}'' AND epd.\"CanRead\" = TRUE AND epd.\"Type\" = ''Deny''))))))"},"_meta":{"translatedBy":"generator","sourceDialect":"sqlserver","verified":true,"templateHash":"92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a","templateMarker":"-- @mj-rls-template-hash: 92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a","templateSpec":{"AnchorEntityID":"72E55425-8822-4E70-A075-116219CA5A5D","AnchorPrimaryKeyColumn":"ID","DirectOwnerField":"LoggedByUserID","DirectNonAnchoredGuardColumn":null,"VisibilityField":"Visibility","InternalVisibilityValues":["Internal"],"LinkTableSchema":"__mj_bizappscommon","LinkTableName":"ActivityLink","LinkFKColumn":"ActivityID","IsSelfAnchoredLink":false,"SelfAnchorConditionColumn":null,"TargetEntityIDColumn":"EntityID","TargetRecordIDColumn":"RecordID","TargetRecordUUIDColumn":"RecordUUID","UseContainmentOnAnchor":true,"CoreSchema":"__mj","LegacyRowFilterTargets":[]}}}'
    );
END
ELSE
BEGIN
    UPDATE [${mjSchema}].[RowLevelSecurityFilter]
    SET [Name] = N'Common: Accessible Activities',
        [Description] = N'Template-generated Native/Native RLS filter for MJ_BizApps_Common: Activities using RecordAccessGrant, UserEffectivePrincipal, RecordHierarchyClosure (Containment), and ActivityLink.RecordUUID.',
        [FilterText] = N'(([LoggedByUserID] = ''{{UserID}}'' AND [LoggedByUserID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'') OR [ID] IN (SELECT [rag].[RecordUUID] FROM [__mj].[RecordAccessGrant] AS [rag] INNER JOIN [__mj].[UserEffectivePrincipal] AS [uep] ON [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] WHERE [rag].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rag].[RecordUUID] IS NOT NULL AND [uep].[UserID] = ''{{UserID}}'' AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()) AND [rag].[CanRead] = 1 AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())) OR [ID] IN (SELECT [rhc_p].[DescendantUUID] FROM [__mj].[RecordHierarchyClosure] AS [rhc_p] INNER JOIN [__mj].[RecordAccessGrant] AS [rag] ON [rag].[EntityID] = [rhc_p].[EntityID] AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID] INNER JOIN [__mj].[UserEffectivePrincipal] AS [uep] ON [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] WHERE [rhc_p].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rhc_p].[InheritanceScope] = N''Containment'' AND [rhc_p].[Depth] > 0 AND [rag].[CanRead] = 1 AND [uep].[UserID] = ''{{UserID}}'' AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()) AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())) OR [ID] IN (SELECT [rag_b].[RecordUUID] FROM [__mj].[RecordAccessGrant] AS [rag_b] WHERE [rag_b].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND [rag_b].[RecordUUID] IS NOT NULL AND [rag_b].[CanRead] = 1 AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE()) AND ([rag_b].[PrincipalType] = N''Public'' OR ([rag_b].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')))) OR ([Visibility] = N''Internal'' AND [ID] IN (SELECT [al].[ActivityID] FROM [__mj_bizappscommon].[ActivityLink] AS [al] INNER JOIN [__mj].[Entity] AS [te] ON [te].[ID] = [al].[EntityID] WHERE [al].[ActivityID] IS NOT NULL AND [al].[EntityID] IS NOT NULL AND (([te].[RecordAccessModel] = N''RecordGrant'' AND (EXISTS (SELECT 1 FROM [__mj].[RecordAccessGrant] AS [rag] WHERE [rag].[EntityID] = [al].[EntityID] AND (([al].[RecordUUID] IS NOT NULL AND [rag].[RecordUUID] = [al].[RecordUUID]) OR ([al].[RecordUUID] IS NULL AND [rag].[RecordKey] = (CASE WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [al].[RecordID])))) END))) AND [rag].[PropagatesToLinked] = 1 AND [rag].[CanRead] = 1 AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE()) AND (([rag].[PrincipalType] = N''Public'' OR ([rag].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM [__mj].[UserEffectivePrincipal] AS [uep] WHERE [uep].[UserID] = ''{{UserID}}'' AND [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE())))) OR ([te].[HasContainmentClosure] = 1 AND [al].[RecordUUID] IS NOT NULL AND EXISTS (SELECT 1 FROM [__mj].[RecordHierarchyClosure] AS [rhc_p] INNER JOIN [__mj].[RecordAccessGrant] AS [rag] ON [rag].[EntityID] = [rhc_p].[EntityID] AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID] WHERE [rhc_p].[EntityID] = [al].[EntityID] AND [rhc_p].[InheritanceScope] = N''Containment'' AND [rhc_p].[DescendantUUID] = [al].[RecordUUID] AND [rhc_p].[Depth] > 0 AND [rag].[PropagatesToLinked] = 1 AND [rag].[CanRead] = 1 AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE()) AND (([rag].[PrincipalType] = N''Public'' OR ([rag].[PrincipalType] = N''Everyone'' AND EXISTS (SELECT 1 FROM [__mj].[User] AS [eu] WHERE [eu].[ID] = ''{{UserID}}'' AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM [__mj].[UserEffectivePrincipal] AS [uep] WHERE [uep].[UserID] = ''{{UserID}}'' AND [uep].[PrincipalType] = [rag].[PrincipalType] AND [uep].[PrincipalID] = [rag].[PrincipalID] AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier] AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0) AND ([uep].[ExpiresAt] IS NULL OR [uep].[ExpiresAt] > GETUTCDATE()))))))) OR ([te].[RecordAccessModel] = N''Catalog'' AND NOT EXISTS (SELECT 1 FROM [__mj_bizappscommon].[ActivityLink] AS [al_scoped] INNER JOIN [__mj].[Entity] AS [te_scoped] ON [te_scoped].[ID] = [al_scoped].[EntityID] WHERE [al_scoped].[ActivityID] = [al].[ActivityID] AND [te_scoped].[RecordAccessModel] <> N''Catalog'') AND EXISTS (SELECT 1 FROM [__mj].[EntityPermission] AS [ep] INNER JOIN [__mj].[UserRole] AS [ur] ON [ur].[RoleID] = [ep].[RoleID] WHERE [ep].[EntityID] = [al].[EntityID] AND [ur].[UserID] = ''{{UserID}}'' AND [ep].[CanRead] = 1 AND ([ep].[Type] IS NULL OR [ep].[Type] <> N''Deny'')) AND NOT EXISTS (SELECT 1 FROM [__mj].[EntityPermission] AS [epd] INNER JOIN [__mj].[UserRole] AS [urd] ON [urd].[RoleID] = [epd].[RoleID] WHERE [epd].[EntityID] = [al].[EntityID] AND [urd].[UserID] = ''{{UserID}}'' AND [epd].[CanRead] = 1 AND [epd].[Type] = N''Deny''))))))',
        [PlatformVariants] = N'{"FilterText":{"postgresql":"((\"LoggedByUserID\" = ''{{UserID}}'' AND \"LoggedByUserID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'') OR \"ID\" IN (SELECT rag.\"RecordUUID\" FROM \"__mj\".\"RecordAccessGrant\" AS rag INNER JOIN \"__mj\".\"UserEffectivePrincipal\" AS uep ON uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" WHERE rag.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rag.\"RecordUUID\" IS NOT NULL AND uep.\"UserID\" = ''{{UserID}}'' AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()) AND rag.\"CanRead\" = TRUE AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())) OR \"ID\" IN (SELECT rhc_p.\"DescendantUUID\" FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag ON rag.\"EntityID\" = rhc_p.\"EntityID\" AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\" INNER JOIN \"__mj\".\"UserEffectivePrincipal\" AS uep ON uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" WHERE rhc_p.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rhc_p.\"InheritanceScope\" = ''Containment'' AND rhc_p.\"Depth\" > 0 AND rag.\"CanRead\" = TRUE AND uep.\"UserID\" = ''{{UserID}}'' AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()) AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())) OR \"ID\" IN (SELECT rag_b.\"RecordUUID\" FROM \"__mj\".\"RecordAccessGrant\" AS rag_b WHERE rag_b.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D'' AND rag_b.\"RecordUUID\" IS NOT NULL AND rag_b.\"CanRead\" = TRUE AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW()) AND (rag_b.\"PrincipalType\" = ''Public'' OR (rag_b.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')))) OR (\"Visibility\" = ''Internal'' AND \"ID\" IN (SELECT al.\"ActivityID\" FROM \"__mj_bizappscommon\".\"ActivityLink\" AS al INNER JOIN \"__mj\".\"Entity\" AS te ON te.\"ID\" = al.\"EntityID\" WHERE al.\"ActivityID\" IS NOT NULL AND al.\"EntityID\" IS NOT NULL AND ((te.\"RecordAccessModel\" = ''RecordGrant'' AND (EXISTS (SELECT 1 FROM \"__mj\".\"RecordAccessGrant\" AS rag WHERE rag.\"EntityID\" = al.\"EntityID\" AND ((al.\"RecordUUID\" IS NOT NULL AND rag.\"RecordUUID\" = al.\"RecordUUID\") OR (al.\"RecordUUID\" IS NULL AND rag.\"RecordKey\" = (CASE WHEN octet_length(convert_to(lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((al.\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))) AND rag.\"PropagatesToLinked\" = TRUE AND rag.\"CanRead\" = TRUE AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW()) AND ((rag.\"PrincipalType\" = ''Public'' OR (rag.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM \"__mj\".\"UserEffectivePrincipal\" AS uep WHERE uep.\"UserID\" = ''{{UserID}}'' AND uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW())))) OR (te.\"HasContainmentClosure\" = TRUE AND al.\"RecordUUID\" IS NOT NULL AND EXISTS (SELECT 1 FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag ON rag.\"EntityID\" = rhc_p.\"EntityID\" AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\" WHERE rhc_p.\"EntityID\" = al.\"EntityID\" AND rhc_p.\"InheritanceScope\" = ''Containment'' AND rhc_p.\"DescendantUUID\" = al.\"RecordUUID\" AND rhc_p.\"Depth\" > 0 AND rag.\"PropagatesToLinked\" = TRUE AND rag.\"CanRead\" = TRUE AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW()) AND ((rag.\"PrincipalType\" = ''Public'' OR (rag.\"PrincipalType\" = ''Everyone'' AND EXISTS (SELECT 1 FROM \"__mj\".\"User\" AS eu WHERE eu.\"ID\" = ''{{UserID}}'' AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1''))) OR EXISTS (SELECT 1 FROM \"__mj\".\"UserEffectivePrincipal\" AS uep WHERE uep.\"UserID\" = ''{{UserID}}'' AND uep.\"PrincipalType\" = rag.\"PrincipalType\" AND uep.\"PrincipalID\" = rag.\"PrincipalID\" AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\" AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE) AND (uep.\"ExpiresAt\" IS NULL OR uep.\"ExpiresAt\" > NOW()))))))) OR (te.\"RecordAccessModel\" = ''Catalog'' AND NOT EXISTS (SELECT 1 FROM \"__mj_bizappscommon\".\"ActivityLink\" AS al_scoped INNER JOIN \"__mj\".\"Entity\" AS te_scoped ON te_scoped.\"ID\" = al_scoped.\"EntityID\" WHERE al_scoped.\"ActivityID\" = al.\"ActivityID\" AND te_scoped.\"RecordAccessModel\" <> ''Catalog'') AND EXISTS (SELECT 1 FROM \"__mj\".\"EntityPermission\" AS ep INNER JOIN \"__mj\".\"UserRole\" AS ur ON ur.\"RoleID\" = ep.\"RoleID\" WHERE ep.\"EntityID\" = al.\"EntityID\" AND ur.\"UserID\" = ''{{UserID}}'' AND ep.\"CanRead\" = TRUE AND (ep.\"Type\" IS NULL OR ep.\"Type\" <> ''Deny'')) AND NOT EXISTS (SELECT 1 FROM \"__mj\".\"EntityPermission\" AS epd INNER JOIN \"__mj\".\"UserRole\" AS urd ON urd.\"RoleID\" = epd.\"RoleID\" WHERE epd.\"EntityID\" = al.\"EntityID\" AND urd.\"UserID\" = ''{{UserID}}'' AND epd.\"CanRead\" = TRUE AND epd.\"Type\" = ''Deny''))))))"},"_meta":{"translatedBy":"generator","sourceDialect":"sqlserver","verified":true,"templateHash":"92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a","templateMarker":"-- @mj-rls-template-hash: 92611a7badadd90c26af6dcb205bc5ae0b8914ba5841a761fb96d35c45e73a5a","templateSpec":{"AnchorEntityID":"72E55425-8822-4E70-A075-116219CA5A5D","AnchorPrimaryKeyColumn":"ID","DirectOwnerField":"LoggedByUserID","DirectNonAnchoredGuardColumn":null,"VisibilityField":"Visibility","InternalVisibilityValues":["Internal"],"LinkTableSchema":"__mj_bizappscommon","LinkTableName":"ActivityLink","LinkFKColumn":"ActivityID","IsSelfAnchoredLink":false,"SelfAnchorConditionColumn":null,"TargetEntityIDColumn":"EntityID","TargetRecordIDColumn":"RecordID","TargetRecordUUIDColumn":"RecordUUID","UseContainmentOnAnchor":true,"CoreSchema":"__mj","LegacyRowFilterTargets":[]}}}'
    WHERE [ID] = 'E5F10001-72E5-4E70-A075-116219CA5A5D';
END
GO

IF NOT EXISTS (SELECT 1 FROM [${mjSchema}].[RowLevelSecurityFilter] WHERE [ID] = 'E5F10002-9C48-4ADB-AABF-916F5798B894')
BEGIN
    INSERT INTO [${mjSchema}].[RowLevelSecurityFilter] ([ID], [Name], [Description], [FilterText], [PlatformVariants])
    VALUES (
        'E5F10002-9C48-4ADB-AABF-916F5798B894',
        N'Common: Accessible Activity Links',
        N'Native/Native RLS filter for MJ_BizApps_Common: Activity Links mirroring parent Activity access via RecordAccessGrant, vwUserEffectivePrincipals, RecordHierarchyClosure, and ActivityLink.RecordUUID.',
        N'(
    [ActivityID] IN (
        SELECT [act].[ID]
        FROM [__mj_BizAppsCommon].[Activity] AS [act]
        WHERE ([act].[LoggedByUserID] = ''{{UserID}}'' AND [act].[LoggedByUserID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')
    )
    OR [ActivityID] IN (
        SELECT [rag].[RecordUUID]
        FROM [__mj].[RecordAccessGrant] AS [rag]
        INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
            ON [uep].[PrincipalType] = [rag].[PrincipalType]
           AND [uep].[PrincipalID] = [rag].[PrincipalID]
        WHERE [rag].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rag].[RecordUUID] IS NOT NULL
          AND [uep].[UserID] = ''{{UserID}}''
          AND [rag].[CanRead] = 1
          AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
          AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
          AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
    )
    OR [ActivityID] IN (
        SELECT [rhc_p].[DescendantUUID]
        FROM [__mj].[RecordHierarchyClosure] AS [rhc_p]
        INNER JOIN [__mj].[RecordAccessGrant] AS [rag]
            ON [rag].[EntityID] = [rhc_p].[EntityID]
           AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID]
        INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
            ON [uep].[PrincipalType] = [rag].[PrincipalType]
           AND [uep].[PrincipalID] = [rag].[PrincipalID]
        WHERE [rhc_p].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rhc_p].[InheritanceScope] = N''Containment''
          AND [rhc_p].[Depth] > 0
          AND [rag].[CanRead] = 1
          AND [uep].[UserID] = ''{{UserID}}''
          AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
          AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
          AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
    )
    OR [ActivityID] IN (
        SELECT [rag_b].[RecordUUID]
        FROM [__mj].[RecordAccessGrant] AS [rag_b]
        WHERE [rag_b].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rag_b].[RecordUUID] IS NOT NULL
          AND [rag_b].[CanRead] = 1
          AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE())
          AND (
              [rag_b].[PrincipalType] = N''Public''
              OR (
                  [rag_b].[PrincipalType] = N''Everyone''
                  AND EXISTS (
                      SELECT 1
                      FROM [__mj].[User] AS [eu]
                      WHERE [eu].[ID] = ''{{UserID}}''
                        AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''
                        AND ''{{IsAnonymous}}'' <> ''1''
                  )
              )
          )
    )
    OR (
        [EntityID] IS NOT NULL
        AND [ActivityID] IN (
            SELECT [act_i].[ID]
            FROM [__mj_BizAppsCommon].[Activity] AS [act_i]
            WHERE [act_i].[Visibility] = N''Internal''
        )
        AND EXISTS (
            SELECT 1
            FROM [__mj].[Entity] AS [te]
            WHERE [te].[ID] = [ActivityLink].[EntityID]
              AND (
                  (
                      [te].[RecordAccessModel] = N''RecordGrant''
                      AND (
                          EXISTS (
                              SELECT 1
                              FROM [__mj].[RecordAccessGrant] AS [rag]
                              INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
                                  ON [uep].[PrincipalType] = [rag].[PrincipalType]
                                 AND [uep].[PrincipalID] = [rag].[PrincipalID]
                              WHERE [rag].[EntityID] = [te].[ID]
                                AND (
                                    ([ActivityLink].[RecordUUID] IS NOT NULL AND [rag].[RecordUUID] = [ActivityLink].[RecordUUID])
                                    OR ([ActivityLink].[RecordUUID] IS NULL AND [rag].[RecordKey] = (CASE WHEN LEN(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) = 39 AND UPPER(LEFT(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 3)) = N''ID|'' AND TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)) IS NOT NULL THEN LOWER(CONVERT(NVARCHAR(36), TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)))) WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) END))
                                )
                                AND [rag].[PropagatesToLinked] = 1
                                AND [rag].[CanRead] = 1
                                AND [uep].[UserID] = ''{{UserID}}''
                                AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
                                AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
                                AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
                          )
                          OR (
                              [te].[HasContainmentClosure] = 1
                              AND [ActivityLink].[RecordUUID] IS NOT NULL
                              AND EXISTS (
                                  SELECT 1
                                  FROM [__mj].[RecordHierarchyClosure] AS [rhc_p]
                                  INNER JOIN [__mj].[RecordAccessGrant] AS [rag]
                                      ON [rag].[EntityID] = [rhc_p].[EntityID]
                                     AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID]
                                  INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
                                      ON [uep].[PrincipalType] = [rag].[PrincipalType]
                                     AND [uep].[PrincipalID] = [rag].[PrincipalID]
                                  WHERE [rhc_p].[EntityID] = [te].[ID]
                                    AND [rhc_p].[InheritanceScope] = N''Containment''
                                    AND [rhc_p].[DescendantUUID] = [ActivityLink].[RecordUUID]
                                    AND [rhc_p].[Depth] > 0
                                    AND [rag].[PropagatesToLinked] = 1
                                    AND [rag].[CanRead] = 1
                                    AND [uep].[UserID] = ''{{UserID}}''
                                    AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
                                    AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
                                    AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
                              )
                          )
                          OR EXISTS (
                              SELECT 1
                              FROM [__mj].[RecordAccessGrant] AS [rag_b]
                              WHERE [rag_b].[EntityID] = [te].[ID]
                                AND (
                                    ([ActivityLink].[RecordUUID] IS NOT NULL AND [rag_b].[RecordUUID] = [ActivityLink].[RecordUUID])
                                    OR ([ActivityLink].[RecordUUID] IS NULL AND [rag_b].[RecordKey] = (CASE WHEN LEN(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) = 39 AND UPPER(LEFT(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 3)) = N''ID|'' AND TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)) IS NOT NULL THEN LOWER(CONVERT(NVARCHAR(36), TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)))) WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) END))
                                )
                                AND [rag_b].[PropagatesToLinked] = 1
                                AND [rag_b].[CanRead] = 1
                                AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE())
                                AND (
                                    [rag_b].[PrincipalType] = N''Public''
                                    OR (
                                        [rag_b].[PrincipalType] = N''Everyone''
                                        AND EXISTS (
                                            SELECT 1
                                            FROM [__mj].[User] AS [eu]
                                            WHERE [eu].[ID] = ''{{UserID}}''
                                              AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''
                                              AND ''{{IsAnonymous}}'' <> ''1''
                                        )
                                    )
                                )
                          )
                      )
                  )
                  OR (
                      [te].[RecordAccessModel] = N''Catalog''
                      AND EXISTS (
                          SELECT 1
                          FROM [__mj].[EntityPermission] AS [ep]
                          INNER JOIN [__mj].[UserRole] AS [ur]
                              ON [ur].[RoleID] = [ep].[RoleID]
                          WHERE [ep].[EntityID] = [te].[ID]
                            AND [ur].[UserID] = ''{{UserID}}''
                            AND [ep].[CanRead] = 1
                            AND ([ep].[Type] IS NULL OR [ep].[Type] <> N''Deny'')
                      )
                      AND NOT EXISTS (
                          SELECT 1
                          FROM [__mj].[EntityPermission] AS [epd]
                          INNER JOIN [__mj].[UserRole] AS [urd]
                              ON [urd].[RoleID] = [epd].[RoleID]
                          WHERE [epd].[EntityID] = [te].[ID]
                            AND [urd].[UserID] = ''{{UserID}}''
                            AND [epd].[CanRead] = 1
                            AND [epd].[Type] = N''Deny''
                      )
                  )
              )
        )
    )
)',
        N'{"FilterText":{"postgresql":"(\n    \"ActivityID\" IN (\n        SELECT act.\"ID\"\n        FROM \"__mj_bizappscommon\".\"Activity\" AS act\n        WHERE (act.\"LoggedByUserID\" = ''{{UserID}}'' AND act.\"LoggedByUserID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')\n    )\n    OR \"ActivityID\" IN (\n        SELECT rag.\"RecordUUID\"\n        FROM \"__mj\".\"RecordAccessGrant\" AS rag\n        INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n            ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n           AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n        WHERE rag.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rag.\"RecordUUID\" IS NOT NULL\n          AND uep.\"UserID\" = ''{{UserID}}''\n          AND rag.\"CanRead\" = TRUE\n          AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n          AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n          AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n    )\n    OR \"ActivityID\" IN (\n        SELECT rhc_p.\"DescendantUUID\"\n        FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p\n        INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag\n            ON rag.\"EntityID\" = rhc_p.\"EntityID\"\n           AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\"\n        INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n            ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n           AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n        WHERE rhc_p.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rhc_p.\"InheritanceScope\" = ''Containment''\n          AND rhc_p.\"Depth\" > 0\n          AND rag.\"CanRead\" = TRUE\n          AND uep.\"UserID\" = ''{{UserID}}''\n          AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n          AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n          AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n    )\n    OR \"ActivityID\" IN (\n        SELECT rag_b.\"RecordUUID\"\n        FROM \"__mj\".\"RecordAccessGrant\" AS rag_b\n        WHERE rag_b.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rag_b.\"RecordUUID\" IS NOT NULL\n          AND rag_b.\"CanRead\" = TRUE\n          AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW())\n          AND (\n              rag_b.\"PrincipalType\" = ''Public''\n              OR (\n                  rag_b.\"PrincipalType\" = ''Everyone''\n                  AND EXISTS (\n                      SELECT 1\n                      FROM \"__mj\".\"User\" AS eu\n                      WHERE eu.\"ID\" = ''{{UserID}}''\n                        AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''\n                        AND ''{{IsAnonymous}}'' <> ''1''\n                  )\n              )\n          )\n    )\n    OR (\n        \"EntityID\" IS NOT NULL\n        AND \"ActivityID\" IN (\n            SELECT act_i.\"ID\"\n            FROM \"__mj_bizappscommon\".\"Activity\" AS act_i\n            WHERE act_i.\"Visibility\" = ''Internal''\n        )\n        AND EXISTS (\n            SELECT 1\n            FROM \"__mj\".\"Entity\" AS te\n            WHERE te.\"ID\" = \"ActivityLink\".\"EntityID\"\n              AND (\n                  (\n                      te.\"RecordAccessModel\" = ''RecordGrant''\n                      AND (\n                          EXISTS (\n                              SELECT 1\n                              FROM \"__mj\".\"RecordAccessGrant\" AS rag\n                              INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n                                  ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n                                 AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n                              WHERE rag.\"EntityID\" = te.\"ID\"\n                                AND (\n                                    (\"ActivityLink\".\"RecordUUID\" IS NOT NULL AND rag.\"RecordUUID\" = \"ActivityLink\".\"RecordUUID\")\n                                    OR (\"ActivityLink\".\"RecordUUID\" IS NULL AND rag.\"RecordKey\" = (CASE WHEN btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') ~* ''^ID\\|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'' THEN lower(substring(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') FROM 4 FOR 36)) WHEN octet_length(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))\n                                )\n                                AND rag.\"PropagatesToLinked\" = TRUE\n                                AND rag.\"CanRead\" = TRUE\n                                AND uep.\"UserID\" = ''{{UserID}}''\n                                AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n                                AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n                                AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n                          )\n                          OR (\n                              te.\"HasContainmentClosure\" = TRUE\n                              AND \"ActivityLink\".\"RecordUUID\" IS NOT NULL\n                              AND EXISTS (\n                                  SELECT 1\n                                  FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p\n                                  INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag\n                                      ON rag.\"EntityID\" = rhc_p.\"EntityID\"\n                                     AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\"\n                                  INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n                                      ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n                                     AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n                                  WHERE rhc_p.\"EntityID\" = te.\"ID\"\n                                    AND rhc_p.\"InheritanceScope\" = ''Containment''\n                                    AND rhc_p.\"DescendantUUID\" = \"ActivityLink\".\"RecordUUID\"\n                                    AND rhc_p.\"Depth\" > 0\n                                    AND rag.\"PropagatesToLinked\" = TRUE\n                                    AND rag.\"CanRead\" = TRUE\n                                    AND uep.\"UserID\" = ''{{UserID}}''\n                                    AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n                                    AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n                                    AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n                              )\n                          )\n                          OR EXISTS (\n                              SELECT 1\n                              FROM \"__mj\".\"RecordAccessGrant\" AS rag_b\n                              WHERE rag_b.\"EntityID\" = te.\"ID\"\n                                AND (\n                                    (\"ActivityLink\".\"RecordUUID\" IS NOT NULL AND rag_b.\"RecordUUID\" = \"ActivityLink\".\"RecordUUID\")\n                                    OR (\"ActivityLink\".\"RecordUUID\" IS NULL AND rag_b.\"RecordKey\" = (CASE WHEN btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') ~* ''^ID\\|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'' THEN lower(substring(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') FROM 4 FOR 36)) WHEN octet_length(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))\n                                )\n                                AND rag_b.\"PropagatesToLinked\" = TRUE\n                                AND rag_b.\"CanRead\" = TRUE\n                                AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW())\n                                AND (\n                                    rag_b.\"PrincipalType\" = ''Public''\n                                    OR (\n                                        rag_b.\"PrincipalType\" = ''Everyone''\n                                        AND EXISTS (\n                                            SELECT 1\n                                            FROM \"__mj\".\"User\" AS eu\n                                            WHERE eu.\"ID\" = ''{{UserID}}''\n                                              AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''\n                                              AND ''{{IsAnonymous}}'' <> ''1''\n                                        )\n                                    )\n                                )\n                          )\n                      )\n                  )\n                  OR (\n                      te.\"RecordAccessModel\" = ''Catalog''\n                      AND EXISTS (\n                          SELECT 1\n                          FROM \"__mj\".\"EntityPermission\" AS ep\n                          INNER JOIN \"__mj\".\"UserRole\" AS ur\n                              ON ur.\"RoleID\" = ep.\"RoleID\"\n                          WHERE ep.\"EntityID\" = te.\"ID\"\n                            AND ur.\"UserID\" = ''{{UserID}}''\n                            AND ep.\"CanRead\" = TRUE\n                            AND (ep.\"Type\" IS NULL OR ep.\"Type\" <> ''Deny'')\n                      )\n                      AND NOT EXISTS (\n                          SELECT 1\n                          FROM \"__mj\".\"EntityPermission\" AS epd\n                          INNER JOIN \"__mj\".\"UserRole\" AS urd\n                              ON urd.\"RoleID\" = epd.\"RoleID\"\n                          WHERE epd.\"EntityID\" = te.\"ID\"\n                            AND urd.\"UserID\" = ''{{UserID}}''\n                            AND epd.\"CanRead\" = TRUE\n                            AND epd.\"Type\" = ''Deny''\n                      )\n                  )\n              )\n        )\n    )\n)"},"_meta":{"translatedBy":"manual","sourceDialect":"sqlserver","verified":true}}'
    );
END
ELSE
BEGIN
    UPDATE [${mjSchema}].[RowLevelSecurityFilter]
    SET [Name] = N'Common: Accessible Activity Links',
        [Description] = N'Native/Native RLS filter for MJ_BizApps_Common: Activity Links mirroring parent Activity access via RecordAccessGrant, vwUserEffectivePrincipals, RecordHierarchyClosure, and ActivityLink.RecordUUID.',
        [FilterText] = N'(
    [ActivityID] IN (
        SELECT [act].[ID]
        FROM [__mj_BizAppsCommon].[Activity] AS [act]
        WHERE ([act].[LoggedByUserID] = ''{{UserID}}'' AND [act].[LoggedByUserID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')
    )
    OR [ActivityID] IN (
        SELECT [rag].[RecordUUID]
        FROM [__mj].[RecordAccessGrant] AS [rag]
        INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
            ON [uep].[PrincipalType] = [rag].[PrincipalType]
           AND [uep].[PrincipalID] = [rag].[PrincipalID]
        WHERE [rag].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rag].[RecordUUID] IS NOT NULL
          AND [uep].[UserID] = ''{{UserID}}''
          AND [rag].[CanRead] = 1
          AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
          AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
          AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
    )
    OR [ActivityID] IN (
        SELECT [rhc_p].[DescendantUUID]
        FROM [__mj].[RecordHierarchyClosure] AS [rhc_p]
        INNER JOIN [__mj].[RecordAccessGrant] AS [rag]
            ON [rag].[EntityID] = [rhc_p].[EntityID]
           AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID]
        INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
            ON [uep].[PrincipalType] = [rag].[PrincipalType]
           AND [uep].[PrincipalID] = [rag].[PrincipalID]
        WHERE [rhc_p].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rhc_p].[InheritanceScope] = N''Containment''
          AND [rhc_p].[Depth] > 0
          AND [rag].[CanRead] = 1
          AND [uep].[UserID] = ''{{UserID}}''
          AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
          AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
          AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
    )
    OR [ActivityID] IN (
        SELECT [rag_b].[RecordUUID]
        FROM [__mj].[RecordAccessGrant] AS [rag_b]
        WHERE [rag_b].[EntityID] = ''72E55425-8822-4E70-A075-116219CA5A5D''
          AND [rag_b].[RecordUUID] IS NOT NULL
          AND [rag_b].[CanRead] = 1
          AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE())
          AND (
              [rag_b].[PrincipalType] = N''Public''
              OR (
                  [rag_b].[PrincipalType] = N''Everyone''
                  AND EXISTS (
                      SELECT 1
                      FROM [__mj].[User] AS [eu]
                      WHERE [eu].[ID] = ''{{UserID}}''
                        AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''
                        AND ''{{IsAnonymous}}'' <> ''1''
                  )
              )
          )
    )
    OR (
        [EntityID] IS NOT NULL
        AND [ActivityID] IN (
            SELECT [act_i].[ID]
            FROM [__mj_BizAppsCommon].[Activity] AS [act_i]
            WHERE [act_i].[Visibility] = N''Internal''
        )
        AND EXISTS (
            SELECT 1
            FROM [__mj].[Entity] AS [te]
            WHERE [te].[ID] = [ActivityLink].[EntityID]
              AND (
                  (
                      [te].[RecordAccessModel] = N''RecordGrant''
                      AND (
                          EXISTS (
                              SELECT 1
                              FROM [__mj].[RecordAccessGrant] AS [rag]
                              INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
                                  ON [uep].[PrincipalType] = [rag].[PrincipalType]
                                 AND [uep].[PrincipalID] = [rag].[PrincipalID]
                              WHERE [rag].[EntityID] = [te].[ID]
                                AND (
                                    ([ActivityLink].[RecordUUID] IS NOT NULL AND [rag].[RecordUUID] = [ActivityLink].[RecordUUID])
                                    OR ([ActivityLink].[RecordUUID] IS NULL AND [rag].[RecordKey] = (CASE WHEN LEN(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) = 39 AND UPPER(LEFT(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 3)) = N''ID|'' AND TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)) IS NOT NULL THEN LOWER(CONVERT(NVARCHAR(36), TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)))) WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) END))
                                )
                                AND [rag].[PropagatesToLinked] = 1
                                AND [rag].[CanRead] = 1
                                AND [uep].[UserID] = ''{{UserID}}''
                                AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
                                AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
                                AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
                          )
                          OR (
                              [te].[HasContainmentClosure] = 1
                              AND [ActivityLink].[RecordUUID] IS NOT NULL
                              AND EXISTS (
                                  SELECT 1
                                  FROM [__mj].[RecordHierarchyClosure] AS [rhc_p]
                                  INNER JOIN [__mj].[RecordAccessGrant] AS [rag]
                                      ON [rag].[EntityID] = [rhc_p].[EntityID]
                                     AND [rag].[RecordUUID] = [rhc_p].[AncestorUUID]
                                  INNER JOIN [__mj].[vwUserEffectivePrincipals] AS [uep]
                                      ON [uep].[PrincipalType] = [rag].[PrincipalType]
                                     AND [uep].[PrincipalID] = [rag].[PrincipalID]
                                  WHERE [rhc_p].[EntityID] = [te].[ID]
                                    AND [rhc_p].[InheritanceScope] = N''Containment''
                                    AND [rhc_p].[DescendantUUID] = [ActivityLink].[RecordUUID]
                                    AND [rhc_p].[Depth] > 0
                                    AND [rag].[PropagatesToLinked] = 1
                                    AND [rag].[CanRead] = 1
                                    AND [uep].[UserID] = ''{{UserID}}''
                                    AND [uep].[MaxVisibilityTier] <= [rag].[MaxVisibilityTier]
                                    AND ([rag].[InheritUpHierarchy] = 1 OR [uep].[ViaHierarchy] = 0)
                                    AND ([rag].[ExpiresAt] IS NULL OR [rag].[ExpiresAt] > GETUTCDATE())
                              )
                          )
                          OR EXISTS (
                              SELECT 1
                              FROM [__mj].[RecordAccessGrant] AS [rag_b]
                              WHERE [rag_b].[EntityID] = [te].[ID]
                                AND (
                                    ([ActivityLink].[RecordUUID] IS NOT NULL AND [rag_b].[RecordUUID] = [ActivityLink].[RecordUUID])
                                    OR ([ActivityLink].[RecordUUID] IS NULL AND [rag_b].[RecordKey] = (CASE WHEN LEN(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) = 39 AND UPPER(LEFT(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 3)) = N''ID|'' AND TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)) IS NOT NULL THEN LOWER(CONVERT(NVARCHAR(36), TRY_CONVERT(UNIQUEIDENTIFIER, SUBSTRING(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])), 4, 36)))) WHEN DATALENGTH(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) <= 350 THEN CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) WHEN LEN(LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) > 350 AND PATINDEX(N''%['' + NCHAR(128) + N''-'' + NCHAR(65535) + N'']%'', LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))) COLLATE Latin1_General_100_BIN2) = 0 THEN CONVERT(NVARCHAR(350), N''sha256:'' + LOWER(CONVERT(NVARCHAR(64), HASHBYTES(''SHA2_256'', CONVERT(VARCHAR(MAX), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID]))))), 2))) ELSE CONVERT(NVARCHAR(350), LOWER(TRIM(N'' '' + NCHAR(9) + NCHAR(10) + NCHAR(11) + NCHAR(12) + NCHAR(13) + NCHAR(160) FROM CONVERT(NVARCHAR(MAX), [ActivityLink].[RecordID])))) END))
                                )
                                AND [rag_b].[PropagatesToLinked] = 1
                                AND [rag_b].[CanRead] = 1
                                AND ([rag_b].[ExpiresAt] IS NULL OR [rag_b].[ExpiresAt] > GETUTCDATE())
                                AND (
                                    [rag_b].[PrincipalType] = N''Public''
                                    OR (
                                        [rag_b].[PrincipalType] = N''Everyone''
                                        AND EXISTS (
                                            SELECT 1
                                            FROM [__mj].[User] AS [eu]
                                            WHERE [eu].[ID] = ''{{UserID}}''
                                              AND [eu].[ID] <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''
                                              AND ''{{IsAnonymous}}'' <> ''1''
                                        )
                                    )
                                )
                          )
                      )
                  )
                  OR (
                      [te].[RecordAccessModel] = N''Catalog''
                      AND EXISTS (
                          SELECT 1
                          FROM [__mj].[EntityPermission] AS [ep]
                          INNER JOIN [__mj].[UserRole] AS [ur]
                              ON [ur].[RoleID] = [ep].[RoleID]
                          WHERE [ep].[EntityID] = [te].[ID]
                            AND [ur].[UserID] = ''{{UserID}}''
                            AND [ep].[CanRead] = 1
                            AND ([ep].[Type] IS NULL OR [ep].[Type] <> N''Deny'')
                      )
                      AND NOT EXISTS (
                          SELECT 1
                          FROM [__mj].[EntityPermission] AS [epd]
                          INNER JOIN [__mj].[UserRole] AS [urd]
                              ON [urd].[RoleID] = [epd].[RoleID]
                          WHERE [epd].[EntityID] = [te].[ID]
                            AND [urd].[UserID] = ''{{UserID}}''
                            AND [epd].[CanRead] = 1
                            AND [epd].[Type] = N''Deny''
                      )
                  )
              )
        )
    )
)',
        [PlatformVariants] = N'{"FilterText":{"postgresql":"(\n    \"ActivityID\" IN (\n        SELECT act.\"ID\"\n        FROM \"__mj_bizappscommon\".\"Activity\" AS act\n        WHERE (act.\"LoggedByUserID\" = ''{{UserID}}'' AND act.\"LoggedByUserID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008'' AND ''{{IsAnonymous}}'' <> ''1'')\n    )\n    OR \"ActivityID\" IN (\n        SELECT rag.\"RecordUUID\"\n        FROM \"__mj\".\"RecordAccessGrant\" AS rag\n        INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n            ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n           AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n        WHERE rag.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rag.\"RecordUUID\" IS NOT NULL\n          AND uep.\"UserID\" = ''{{UserID}}''\n          AND rag.\"CanRead\" = TRUE\n          AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n          AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n          AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n    )\n    OR \"ActivityID\" IN (\n        SELECT rhc_p.\"DescendantUUID\"\n        FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p\n        INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag\n            ON rag.\"EntityID\" = rhc_p.\"EntityID\"\n           AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\"\n        INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n            ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n           AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n        WHERE rhc_p.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rhc_p.\"InheritanceScope\" = ''Containment''\n          AND rhc_p.\"Depth\" > 0\n          AND rag.\"CanRead\" = TRUE\n          AND uep.\"UserID\" = ''{{UserID}}''\n          AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n          AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n          AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n    )\n    OR \"ActivityID\" IN (\n        SELECT rag_b.\"RecordUUID\"\n        FROM \"__mj\".\"RecordAccessGrant\" AS rag_b\n        WHERE rag_b.\"EntityID\" = ''72E55425-8822-4E70-A075-116219CA5A5D''\n          AND rag_b.\"RecordUUID\" IS NOT NULL\n          AND rag_b.\"CanRead\" = TRUE\n          AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW())\n          AND (\n              rag_b.\"PrincipalType\" = ''Public''\n              OR (\n                  rag_b.\"PrincipalType\" = ''Everyone''\n                  AND EXISTS (\n                      SELECT 1\n                      FROM \"__mj\".\"User\" AS eu\n                      WHERE eu.\"ID\" = ''{{UserID}}''\n                        AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''\n                        AND ''{{IsAnonymous}}'' <> ''1''\n                  )\n              )\n          )\n    )\n    OR (\n        \"EntityID\" IS NOT NULL\n        AND \"ActivityID\" IN (\n            SELECT act_i.\"ID\"\n            FROM \"__mj_bizappscommon\".\"Activity\" AS act_i\n            WHERE act_i.\"Visibility\" = ''Internal''\n        )\n        AND EXISTS (\n            SELECT 1\n            FROM \"__mj\".\"Entity\" AS te\n            WHERE te.\"ID\" = \"ActivityLink\".\"EntityID\"\n              AND (\n                  (\n                      te.\"RecordAccessModel\" = ''RecordGrant''\n                      AND (\n                          EXISTS (\n                              SELECT 1\n                              FROM \"__mj\".\"RecordAccessGrant\" AS rag\n                              INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n                                  ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n                                 AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n                              WHERE rag.\"EntityID\" = te.\"ID\"\n                                AND (\n                                    (\"ActivityLink\".\"RecordUUID\" IS NOT NULL AND rag.\"RecordUUID\" = \"ActivityLink\".\"RecordUUID\")\n                                    OR (\"ActivityLink\".\"RecordUUID\" IS NULL AND rag.\"RecordKey\" = (CASE WHEN btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') ~* ''^ID\\|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'' THEN lower(substring(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') FROM 4 FOR 36)) WHEN octet_length(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))\n                                )\n                                AND rag.\"PropagatesToLinked\" = TRUE\n                                AND rag.\"CanRead\" = TRUE\n                                AND uep.\"UserID\" = ''{{UserID}}''\n                                AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n                                AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n                                AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n                          )\n                          OR (\n                              te.\"HasContainmentClosure\" = TRUE\n                              AND \"ActivityLink\".\"RecordUUID\" IS NOT NULL\n                              AND EXISTS (\n                                  SELECT 1\n                                  FROM \"__mj\".\"RecordHierarchyClosure\" AS rhc_p\n                                  INNER JOIN \"__mj\".\"RecordAccessGrant\" AS rag\n                                      ON rag.\"EntityID\" = rhc_p.\"EntityID\"\n                                     AND rag.\"RecordUUID\" = rhc_p.\"AncestorUUID\"\n                                  INNER JOIN \"__mj\".\"vwUserEffectivePrincipals\" AS uep\n                                      ON uep.\"PrincipalType\" = rag.\"PrincipalType\"\n                                     AND uep.\"PrincipalID\" = rag.\"PrincipalID\"\n                                  WHERE rhc_p.\"EntityID\" = te.\"ID\"\n                                    AND rhc_p.\"InheritanceScope\" = ''Containment''\n                                    AND rhc_p.\"DescendantUUID\" = \"ActivityLink\".\"RecordUUID\"\n                                    AND rhc_p.\"Depth\" > 0\n                                    AND rag.\"PropagatesToLinked\" = TRUE\n                                    AND rag.\"CanRead\" = TRUE\n                                    AND uep.\"UserID\" = ''{{UserID}}''\n                                    AND uep.\"MaxVisibilityTier\" <= rag.\"MaxVisibilityTier\"\n                                    AND (rag.\"InheritUpHierarchy\" = TRUE OR uep.\"ViaHierarchy\" = FALSE)\n                                    AND (rag.\"ExpiresAt\" IS NULL OR rag.\"ExpiresAt\" > NOW())\n                              )\n                          )\n                          OR EXISTS (\n                              SELECT 1\n                              FROM \"__mj\".\"RecordAccessGrant\" AS rag_b\n                              WHERE rag_b.\"EntityID\" = te.\"ID\"\n                                AND (\n                                    (\"ActivityLink\".\"RecordUUID\" IS NOT NULL AND rag_b.\"RecordUUID\" = \"ActivityLink\".\"RecordUUID\")\n                                    OR (\"ActivityLink\".\"RecordUUID\" IS NULL AND rag_b.\"RecordKey\" = (CASE WHEN btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') ~* ''^ID\\|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'' THEN lower(substring(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'') FROM 4 FOR 36)) WHEN octet_length(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')) <= 350 THEN lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')) ELSE ''sha256:'' || encode(sha256(convert_to(lower(btrim((\"ActivityLink\".\"RecordID\")::text, E'' \\t\\r\\n\\f\\v\\u00a0'')), ''UTF8'')), ''hex'') END))\n                                )\n                                AND rag_b.\"PropagatesToLinked\" = TRUE\n                                AND rag_b.\"CanRead\" = TRUE\n                                AND (rag_b.\"ExpiresAt\" IS NULL OR rag_b.\"ExpiresAt\" > NOW())\n                                AND (\n                                    rag_b.\"PrincipalType\" = ''Public''\n                                    OR (\n                                        rag_b.\"PrincipalType\" = ''Everyone''\n                                        AND EXISTS (\n                                            SELECT 1\n                                            FROM \"__mj\".\"User\" AS eu\n                                            WHERE eu.\"ID\" = ''{{UserID}}''\n                                              AND eu.\"ID\" <> ''273910DF-28F1-45C1-A8F8-6E9AD8E5F008''\n                                              AND ''{{IsAnonymous}}'' <> ''1''\n                                        )\n                                    )\n                                )\n                          )\n                      )\n                  )\n                  OR (\n                      te.\"RecordAccessModel\" = ''Catalog''\n                      AND EXISTS (\n                          SELECT 1\n                          FROM \"__mj\".\"EntityPermission\" AS ep\n                          INNER JOIN \"__mj\".\"UserRole\" AS ur\n                              ON ur.\"RoleID\" = ep.\"RoleID\"\n                          WHERE ep.\"EntityID\" = te.\"ID\"\n                            AND ur.\"UserID\" = ''{{UserID}}''\n                            AND ep.\"CanRead\" = TRUE\n                            AND (ep.\"Type\" IS NULL OR ep.\"Type\" <> ''Deny'')\n                      )\n                      AND NOT EXISTS (\n                          SELECT 1\n                          FROM \"__mj\".\"EntityPermission\" AS epd\n                          INNER JOIN \"__mj\".\"UserRole\" AS urd\n                              ON urd.\"RoleID\" = epd.\"RoleID\"\n                          WHERE epd.\"EntityID\" = te.\"ID\"\n                            AND urd.\"UserID\" = ''{{UserID}}''\n                            AND epd.\"CanRead\" = TRUE\n                            AND epd.\"Type\" = ''Deny''\n                      )\n                  )\n              )\n        )\n    )\n)"},"_meta":{"translatedBy":"manual","sourceDialect":"sqlserver","verified":true}}'
    WHERE [ID] = 'E5F10002-9C48-4ADB-AABF-916F5798B894';
END
GO

-- 7. Bind ReadRLSFilterID on UI role EntityPermission for Activities and Activity Links
UPDATE ep
SET ep.[CanRead] = 1,
    ep.[CanCreate] = 1,
    ep.[CanUpdate] = 0,
    ep.[CanDelete] = 0,
    ep.[ReadRLSFilterID] = rls.[ID]
FROM [${mjSchema}].[EntityPermission] ep
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ep.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: Activities'
INNER JOIN [${mjSchema}].[Role] r ON r.[ID] = ep.[RoleID] AND r.[Name] = N'UI'
INNER JOIN [${mjSchema}].[RowLevelSecurityFilter] rls ON rls.[Name] = N'Common: Accessible Activities';
GO

UPDATE ep
SET ep.[CanRead] = 1,
    ep.[CanCreate] = 1,
    ep.[CanUpdate] = 0,
    ep.[CanDelete] = 0,
    ep.[ReadRLSFilterID] = rls.[ID]
FROM [${mjSchema}].[EntityPermission] ep
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ep.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: Activity Links'
INNER JOIN [${mjSchema}].[Role] r ON r.[ID] = ep.[RoleID] AND r.[Name] = N'UI'
INNER JOIN [${mjSchema}].[RowLevelSecurityFilter] rls ON rls.[Name] = N'Common: Accessible Activity Links';
GO

-- 8. EntityField.Configuration hierarchy closure metadata
UPDATE ef
SET ef.[Configuration] = N'{"Hierarchy":{"IsHierarchy":true,"MaintainClosure":true,"ClosureInheritanceScope":"Membership","MaxClosureDepth":32}}'
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: Organizations'
WHERE ef.[Name] = N'ParentID';
GO

UPDATE ef
SET ef.[Configuration] = N'{"Hierarchy":{"IsHierarchy":true,"MaintainClosure":true,"ClosureInheritanceScope":"Reporting","MaxClosureDepth":32}}'
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: People'
WHERE ef.[Name] = N'SupervisorPersonID';
GO

UPDATE ef
SET ef.[Configuration] = N'{"Hierarchy":{"IsHierarchy":true,"MaintainClosure":true,"ClosureInheritanceScope":"Containment","ClosureInheritanceCondition":{"Field":"Visibility","Op":"<>","Values":["Private"]},"MaxClosureDepth":32}}'
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: Activities'
WHERE ef.[Name] = N'ParentActivityID';
GO

-- 9. EntityField form layout for Person.SupervisorPersonID and Person.SupervisorPerson
UPDATE ef
SET ef.[DisplayName] = N'Supervisor',
    ef.[AutoUpdateDisplayName] = 0,
    ef.[Category] = N'Professional and Profile',
    ef.[GeneratedFormSection] = N'Category',
    ef.[AutoUpdateCategory] = 0
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: People'
WHERE ef.[Name] = N'SupervisorPersonID';
GO

UPDATE ef
SET ef.[DisplayName] = N'Supervisor Name',
    ef.[AutoUpdateDisplayName] = 0,
    ef.[Category] = N'Professional and Profile',
    ef.[GeneratedFormSection] = N'Category',
    ef.[AutoUpdateCategory] = 0
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID] AND e.[Name] = N'MJ_BizApps_Common: People'
WHERE ef.[Name] = N'SupervisorPerson';
GO

-- 10. RelationshipType 'Reports To' (idempotent seed)
IF NOT EXISTS (SELECT 1 FROM [${flyway:defaultSchema}].[RelationshipType] WHERE [ID] = 'F1449971-6488-49E3-8F5B-823EB3E8CB11' OR [Name] = N'Reports To')
BEGIN
    INSERT INTO [${flyway:defaultSchema}].[RelationshipType] (
        [ID], [Name], [Description], [Category], [IsDirectional], [ForwardLabel], [ReverseLabel], [IsActive]
    ) VALUES (
        'F1449971-6488-49E3-8F5B-823EB3E8CB11',
        N'Reports To',
        N'Direct reporting line between a person and their supervisor',
        N'PersonToPerson',
        1,
        N'reports to',
        N'supervises',
        1
    );
END
GO

-- 11. #542 metadata updates: Activity Files/Links icons, hierarchy bookkeeping form fields, Directory People Per Day query
UPDATE [${mjSchema}].[Entity]
SET [Icon] = N'fa-solid fa-paperclip'
WHERE [Name] = N'MJ_BizApps_Common: Activity Files';
GO

UPDATE [${mjSchema}].[Entity]
SET [Icon] = N'fa-solid fa-link'
WHERE [Name] = N'MJ_BizApps_Common: Activity Links';
GO

UPDATE ef
SET ef.[IncludeInGeneratedForm] = 0
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] e ON e.[ID] = ef.[EntityID]
WHERE (e.[Name] = N'MJ_BizApps_Common: Organizations' AND ef.[Name] IN (N'RootParentID', N'ParentIDDepth', N'ParentIDPath', N'ParentIDIsLeaf', N'ParentIDChildCount'))
   OR (e.[Name] = N'MJ_BizApps_Common: Activities' AND ef.[Name] IN (N'RootParentActivityID', N'ParentActivityIDDepth', N'ParentActivityIDPath', N'ParentActivityIDIsLeaf', N'ParentActivityIDChildCount'))
   OR (e.[Name] = N'MJ_BizApps_Common: Activity Types' AND ef.[Name] IN (N'RootParentID', N'ParentIDDepth', N'ParentIDPath', N'ParentIDIsLeaf', N'ParentIDChildCount'));
GO

UPDATE [${mjSchema}].[Query]
SET [TechnicalDescription] = N'Grain: one row. PeopleAddedD0 (today) to PeopleAddedD6: vwPeople rows whose __mj_CreatedAt falls on that business day, by fnBusinessDayOf, against today taken as fnBusinessDayOf(SYSDATETIMEOFFSET()) (the BizApps business time zone). Not FROM fnBusinessToday(): a saved query may read only registered entities, so a table function in FROM returned no rows to non-admin users. fnBusinessDayOf runs only on rows created in the last eight days. Separate from Common: Directory Dashboard Summary because fnBusinessDayOf cannot be inlined, which makes any statement that calls it single-threaded. No template parameters.',
    [SQL] = N'-- People added on each of the last seven BUSINESS days, as one row: PeopleAddedD0 is today,
-- PeopleAddedD6 six days ago. Read by the directory dashboard''s "people added" bars.
--
-- __mj_CreatedAt is a UTC instant; fnBusinessDayOf turns it into the day it was in the business
-- time zone, the same zone fnBusinessToday() reads for "today" (bc-aidp-next-golive#168). A UTC
-- day put Thursday evening''s signups in Friday''s bar for anyone in the Americas.
--
-- Kept apart from Common: Directory Dashboard Summary on purpose. fnBusinessDayOf is a scalar
-- function SQL Server cannot inline (it converts time zones), so it runs once per row and makes
-- any statement that calls it single-threaded. Here it runs only for the rows the WHERE keeps
-- (the last eight days); in the summary it slowed every count with it.
-- No inline AT TIME ZONE: MJ''s SQL parser cannot read it.
--
-- Single SELECT (no DECLARE / temp tables) so RunQuery can wrap it.
--
-- Today comes from the scalar fnBusinessDayOf(now), not FROM fnBusinessToday(): a saved query may
-- read only registered entities, and MJ 6.3''s relation gate refuses a table function in FROM, so
-- the bars came back empty for every non-admin user (#542 item A). fnBusinessDayOf reads the zone
-- from fnBusinessToday itself, so the two name the same day.
SELECT
    ISNULL(SUM(CASE WHEN d.CreatedDay = bt.Today THEN 1 ELSE 0 END), 0) AS PeopleAddedD0,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -1, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD1,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -2, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD2,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -3, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD3,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -4, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD4,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -5, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD5,
    ISNULL(SUM(CASE WHEN d.CreatedDay = DATEADD(DAY, -6, bt.Today) THEN 1 ELSE 0 END), 0) AS PeopleAddedD6
FROM (SELECT [__mj_BizAppsCommon].[fnBusinessDayOf](SYSDATETIMEOFFSET()) AS Today) AS bt
LEFT JOIN
(
    SELECT [__mj_BizAppsCommon].[fnBusinessDayOf](x.__mj_CreatedAt) AS CreatedDay
    FROM [__mj_BizAppsCommon].[vwPeople] x
    WHERE x.__mj_CreatedAt >= DATEADD(DAY, -8, SYSDATETIMEOFFSET())
) d ON 1 = 1
;'
WHERE [ID] = '6C0A1000-0001-4000-A000-000000000010';
GO

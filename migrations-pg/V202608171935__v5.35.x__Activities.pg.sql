-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608171935__v5.35.x__Activities.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`. Applies standalone via `mj migrate` — no deploy codegen.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_BizAppsCommon;
SET search_path TO __mj_BizAppsCommon, public;
SET standard_conforming_strings = on;

/* ============================================================================= */
/* v5.35.x — Activities */
/* ============================================================================= */
/* Interaction fact for Common: a phone call, email, meeting, note, SMS, or */
/* chat that happened between people, about records. Manual log and mailbox */
/* sync write the same graph. */
/* This is NOT Record Changes (field diffs), NOT MJ CommunicationLog (send */
/* plumbing), and NOT Tasks (work to do). Completing a task can later emit */
/* an Activity; a Task is not an Activity. */
/* Tables */
/*   ActivityType            lookup, hierarchy for the picker only */
/*   Activity                one row = one interaction (timeline card) */
/*   ActivityLink            polymorphic attachment + unresolved identity */
/*   ActivityFile            join to MJ Files (body / attachment / ICS) */
/*   ActivitySyncConnection  mailbox / Graph / Gmail / Zoom connection */
/*   ActivitySyncRule        include/exclude filter for a connection */
/* Seeded Activity Types ship as metadata/activity-types/ (not INSERTs here). */
/* PostgreSQL counterpart is deferred to the release build engineer. */
/* ============================================================================= */
/* ------------------------------------------------------------------------- */
/* ActivityType */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."ActivityType" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "Code" VARCHAR(50) NOT NULL,
  "Name" VARCHAR(100) NOT NULL,
  "Description" TEXT NULL,
  "ParentID" UUID NULL,
  "IconClass" VARCHAR(100) NULL,
  "Color" VARCHAR(30) NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  "IsSystem" BOOLEAN NOT NULL DEFAULT FALSE,
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  CONSTRAINT "PK_ActivityType" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivityType_Code" UNIQUE (
    "Code"
  ),
  CONSTRAINT "UQ_ActivityType_Name" UNIQUE (
    "Name"
  ),
  CONSTRAINT "FK_ActivityType_Parent" FOREIGN KEY ("ParentID") REFERENCES __mj_BizAppsCommon."ActivityType" (
    "ID"
  )
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncConnection */
/* Defined before Activity so Activity can optionally point at the connection */
/* that produced it. Secrets never live here — CredentialsRef is an MJ */
/* Credentials engine key, same pattern as Orders PaymentProvider. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."ActivitySyncConnection" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "Name" VARCHAR(200) NOT NULL,
  "Provider" VARCHAR(40) NOT NULL,
  "Status" VARCHAR(20) NOT NULL DEFAULT 'Active',
  "Direction" VARCHAR(20) NOT NULL DEFAULT 'Inbound',
  "OwnerUserID" UUID NOT NULL,
  "CredentialsRef" VARCHAR(200) NULL,
  "Mailbox" VARCHAR(320) NULL,
  "LastSyncAt" TIMESTAMPTZ NULL,
  "LastError" TEXT NULL,
  "Settings" TEXT NULL,
  CONSTRAINT "PK_ActivitySyncConnection" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncConnection_Name" UNIQUE (
    "Name"
  ),
  CONSTRAINT "FK_ActivitySyncConnection_OwnerUser" FOREIGN KEY ("OwnerUserID") REFERENCES "__mj"."User" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncConnection_Provider" CHECK ("Provider" IN ('Microsoft365', 'Gmail', 'Zoom', 'Generic')),
  CONSTRAINT "CK_ActivitySyncConnection_Status" CHECK ("Status" IN ('Active', 'Paused', 'Error', 'Disabled')),
  CONSTRAINT "CK_ActivitySyncConnection_Direction" CHECK ("Direction" IN ('Inbound', 'Outbound', 'Bidirectional'))
);

/* ------------------------------------------------------------------------- */
/* Activity */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."Activity" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivityTypeID" UUID NOT NULL,
  "StartedAt" TIMESTAMPTZ NOT NULL,
  "EndedAt" TIMESTAMPTZ NULL,
  "Title" VARCHAR(500) NOT NULL,
  "Description" TEXT NULL,
  "Direction" VARCHAR(20) NOT NULL,
  "Status" VARCHAR(20) NOT NULL DEFAULT 'Logged',
  "Outcome" VARCHAR(40) NULL,
  "Visibility" VARCHAR(20) NOT NULL DEFAULT 'Internal',
  "Source" VARCHAR(20) NOT NULL DEFAULT 'Manual',
  "SourceSystem" VARCHAR(80) NULL,
  "ExternalID" VARCHAR(400) NULL,
  "ExternalThreadID" VARCHAR(400) NULL,
  "ParentActivityID" UUID NULL,
  "LoggedByUserID" UUID NOT NULL,
  "Location" VARCHAR(500) NULL,
  "AddressID" UUID NULL,
  "ActivitySyncConnectionID" UUID NULL,
  "Details" TEXT NULL,
  CONSTRAINT "PK_Activity" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_Activity_Type" FOREIGN KEY ("ActivityTypeID") REFERENCES __mj_BizAppsCommon."ActivityType" (
    "ID"
  ),
  CONSTRAINT "FK_Activity_Parent" FOREIGN KEY ("ParentActivityID") REFERENCES __mj_BizAppsCommon."Activity" (
    "ID"
  ),
  CONSTRAINT "FK_Activity_LoggedByUser" FOREIGN KEY ("LoggedByUserID") REFERENCES "__mj"."User" (
    "ID"
  ),
  CONSTRAINT "FK_Activity_Address" FOREIGN KEY ("AddressID") REFERENCES __mj_BizAppsCommon."Address" (
    "ID"
  ),
  CONSTRAINT "FK_Activity_SyncConnection" FOREIGN KEY ("ActivitySyncConnectionID") REFERENCES __mj_BizAppsCommon."ActivitySyncConnection" (
    "ID"
  ) ON DELETE SET NULL,
  CONSTRAINT "CK_Activity_Direction" CHECK ("Direction" IN ('Inbound', 'Outbound', 'Internal')),
  CONSTRAINT "CK_Activity_Status" CHECK ("Status" IN ('Logged', 'Scheduled', 'Completed', 'Cancelled', 'Failed')),
  CONSTRAINT "CK_Activity_Visibility" CHECK ("Visibility" IN ('Internal', 'Private')),
  CONSTRAINT "CK_Activity_Source" CHECK ("Source" IN ('Manual', 'System', 'Integration')),
  CONSTRAINT "CK_Activity_Outcome" CHECK ("Outcome" IS NULL
  OR "Outcome" IN (
    'Connected',
    'LeftVoicemail',
    'NoAnswer',
    'NoShow',
    'Bounced',
    'Interested',
    'NotInterested'
  )),
  CONSTRAINT "CK_Activity_EndedAt" CHECK ("EndedAt" IS NULL OR "EndedAt" >= "StartedAt"),
  CONSTRAINT "CK_Activity_External" CHECK ((
    "ExternalID" IS NULL AND "SourceSystem" IS NULL
  )
  OR (
    NOT "ExternalID" IS NULL AND NOT "SourceSystem" IS NULL
  ))
);

/* ------------------------------------------------------------------------- */
/* ActivityLink */
/* Exactly one of: resolved (EntityID + RecordID) XOR unresolved identity. */
/* Do not auto-create stub People from unmatched addresses. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."ActivityLink" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivityID" UUID NOT NULL,
  "Role" VARCHAR(30) NOT NULL,
  "EntityID" UUID NULL,
  "RecordID" VARCHAR(450) NULL,
  "IdentityKind" VARCHAR(20) NULL,
  "IdentityValue" VARCHAR(320) NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  CONSTRAINT "PK_ActivityLink" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ActivityLink_Activity" FOREIGN KEY ("ActivityID") REFERENCES __mj_BizAppsCommon."Activity" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivityLink_Entity" FOREIGN KEY ("EntityID") REFERENCES "__mj"."Entity" (
    "ID"
  ),
  CONSTRAINT "CK_ActivityLink_Role" CHECK ("Role" IN (
    'Regarding',
    'Participant',
    'From',
    'To',
    'Cc',
    'Bcc',
    'Organizer',
    'Attendee',
    'LoggedFor'
  )),
  CONSTRAINT "CK_ActivityLink_IdentityKind" CHECK ("IdentityKind" IS NULL OR "IdentityKind" IN ('Email', 'Phone', 'ExternalUser')),
  CONSTRAINT "CK_ActivityLink_Target" CHECK ((
    NOT "EntityID" IS NULL
    AND NOT "RecordID" IS NULL
    AND "IdentityKind" IS NULL
    AND "IdentityValue" IS NULL
  )
  OR (
    "EntityID" IS NULL
    AND "RecordID" IS NULL
    AND NOT "IdentityKind" IS NULL
    AND NOT "IdentityValue" IS NULL
  ))
);

/* ------------------------------------------------------------------------- */
/* ActivityFile */
/* Join only. The MJ File row owns the bytes; deleting an Activity drops */
/* the join, not the File. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."ActivityFile" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivityID" UUID NOT NULL,
  "FileID" UUID NOT NULL,
  "Kind" VARCHAR(20) NOT NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  CONSTRAINT "PK_ActivityFile" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ActivityFile_Activity" FOREIGN KEY ("ActivityID") REFERENCES __mj_BizAppsCommon."Activity" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivityFile_File" FOREIGN KEY ("FileID") REFERENCES "__mj"."File" (
    "ID"
  ),
  CONSTRAINT "UQ_ActivityFile_ActivityFile" UNIQUE (
    "ActivityID",
    "FileID"
  ),
  CONSTRAINT "CK_ActivityFile_Kind" CHECK ("Kind" IN ('Body', 'Attachment', 'Ics'))
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncRule */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_BizAppsCommon."ActivitySyncRule" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivitySyncConnectionID" UUID NOT NULL,
  "Name" VARCHAR(200) NOT NULL,
  "IsEnabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "Sequence" INT NOT NULL DEFAULT 0,
  "Action" VARCHAR(20) NOT NULL DEFAULT 'Include',
  "ActivityTypeID" UUID NULL,
  "Direction" VARCHAR(20) NULL,
  "DateFrom" TIMESTAMPTZ NULL,
  "DateTo" TIMESTAMPTZ NULL,
  "IncludeAttachments" BOOLEAN NOT NULL DEFAULT FALSE,
  "Filter" TEXT NULL,
  CONSTRAINT "PK_ActivitySyncRule" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ActivitySyncRule_Connection" FOREIGN KEY ("ActivitySyncConnectionID") REFERENCES __mj_BizAppsCommon."ActivitySyncConnection" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivitySyncRule_ActivityType" FOREIGN KEY ("ActivityTypeID") REFERENCES __mj_BizAppsCommon."ActivityType" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncRule_Action" CHECK ("Action" IN ('Include', 'Exclude')),
  CONSTRAINT "CK_ActivitySyncRule_Direction" CHECK ("Direction" IS NULL OR "Direction" IN ('Inbound', 'Outbound', 'Internal')),
  CONSTRAINT "CK_ActivitySyncRule_DateWindow" CHECK ("DateFrom" IS NULL OR "DateTo" IS NULL OR "DateTo" >= "DateFrom")
);

/* ------------------------------------------------------------------------- */
/* Indexes that are NOT "just the FK" (CodeGen owns IDX_AUTO_MJ_FKEY_*) */
/* ------------------------------------------------------------------------- */
CREATE UNIQUE INDEX "UQ_Activity_External" ON __mj_BizAppsCommon."Activity"("SourceSystem", "ExternalID") NULLS NOT DISTINCT
WHERE
  NOT "ExternalID" IS NULL;

CREATE INDEX "IX_Activity_StartedAt" ON __mj_BizAppsCommon."Activity"("StartedAt" DESC NULLS LAST);

CREATE INDEX "IX_Activity_TypeStarted" ON __mj_BizAppsCommon."Activity"("ActivityTypeID", "StartedAt" DESC NULLS LAST);

CREATE INDEX "IX_Activity_LoggedByStarted" ON __mj_BizAppsCommon."Activity"("LoggedByUserID", "StartedAt" DESC NULLS LAST);

CREATE INDEX "IX_Activity_ExternalThread" ON __mj_BizAppsCommon."Activity"("ExternalThreadID")
WHERE
  NOT "ExternalThreadID" IS NULL;

CREATE INDEX "IX_Activity_Parent" ON __mj_BizAppsCommon."Activity"("ParentActivityID")
WHERE
  NOT "ParentActivityID" IS NULL;

CREATE UNIQUE INDEX "UQ_ActivityLink_Resolved" ON __mj_BizAppsCommon."ActivityLink"("ActivityID", "Role", "EntityID", "RecordID")
WHERE
  NOT "EntityID" IS NULL;

CREATE UNIQUE INDEX "UQ_ActivityLink_Unresolved" ON __mj_BizAppsCommon."ActivityLink"("ActivityID", "Role", "IdentityKind", "IdentityValue")
WHERE
  NOT "IdentityKind" IS NULL;

CREATE INDEX "IX_ActivityLink_EntityRecord" ON __mj_BizAppsCommon."ActivityLink"("EntityID", "RecordID")
WHERE
  NOT "EntityID" IS NULL;

CREATE INDEX "IX_ActivityLink_Identity" ON __mj_BizAppsCommon."ActivityLink"("IdentityKind", "IdentityValue")
WHERE
  NOT "IdentityKind" IS NULL;

CREATE UNIQUE INDEX "UQ_ActivityFile_Body" ON __mj_BizAppsCommon."ActivityFile"("ActivityID")
WHERE
  "Kind" = 'Body';

CREATE INDEX "IX_ActivitySyncRule_ConnectionSequence" ON __mj_BizAppsCommon."ActivitySyncRule"("ActivitySyncConnectionID", "Sequence");

COMMENT ON TABLE __mj_BizAppsCommon."ActivityType" IS 'Lookup of interaction channels (Email, Call, Meeting, Note, SMS, Chat). Hierarchy is picker-only; direction lives on Activity. Code is the stable key — sync and code target Code, never Name.';

COMMENT ON TABLE __mj_BizAppsCommon."Activity" IS 'One interaction that happened between people, about records. Timeline card — not a blob store, not a task, not field-level audit. Duration is derived from StartedAt/EndedAt.';

COMMENT ON TABLE __mj_BizAppsCommon."ActivityLink" IS 'Attaches an Activity to a resolved MJ record (EntityID + RecordID) or an unresolved identity (email/phone/external user) the matcher has not stamped yet. Role says whether the link is Regarding, a participant, or an email/meeting mailbox role.';

COMMENT ON TABLE __mj_BizAppsCommon."ActivityFile" IS 'Join from an Activity to an MJ File. Kind Body is the full MIME/HTML (at most one per activity); Attachment and Ics are extras. Deleting the activity drops the join, not the File.';

COMMENT ON TABLE __mj_BizAppsCommon."ActivitySyncConnection" IS 'A mailbox, calendar, or other provider connection that writes Activities. CredentialsRef is an MJ Credentials engine key — never a secret at rest.';

COMMENT ON TABLE __mj_BizAppsCommon."ActivitySyncRule" IS 'Include/exclude rule for an ActivitySyncConnection: type, direction, date window, attachments, plus a JSON Filter (folders, domains, participant-must-match-ContactMethod).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."Code" IS 'Stable key targeted by sync and code (Email, Call, Meeting, Note, SMS, Chat). Unique. Names can be renamed; codes cannot.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."Name" IS 'Display name for the picker and timeline.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."Description" IS 'Optional longer description of the type.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."IconClass" IS 'Font Awesome class for timeline chrome (e.g. fa-solid fa-envelope).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."Color" IS 'Optional categorical color for timeline chrome. Not a design-token — this is stored per type.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."Sequence" IS 'Picker sort order. Lower first.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."IsSystem" IS '1 = seeded system type the sync engine may assume (Email, Call, Meeting, Note, SMS, Chat). Clients add children with IsSystem = 0.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityType"."IsActive" IS '0 hides the type from the picker without deleting historical activities.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."StartedAt" IS 'Sort key for every timeline. Instant events use the date/time of the event.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."EndedAt" IS 'End of a meeting/call. Leave null for a point-in-time log. Must be >= StartedAt when set. Duration is derived; do not store it.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Title" IS 'Subject / one-line card title (e.g. Called Jane about renewal).';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Description" IS 'Notes or a short excerpt. Not the full email body — that lives on an ActivityFile of Kind Body.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Direction" IS 'Inbound, Outbound, or Internal. Channel lives on ActivityType; direction lives here so inbound email is a filter, not a type explosion.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Status" IS 'Logged (default for a past event), Scheduled, Completed, Cancelled, or Failed.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Outcome" IS 'Optional disposition: Connected, LeftVoicemail, NoAnswer, NoShow, Bounced, Interested, NotInterested. A filter, not a type.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Visibility" IS 'Internal (anyone who can read a Regarding record) or Private (LoggedByUserID only, until a PermissionEngine domain exists). Manual default is Internal; synced mail should default Private in the engine.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Source" IS 'How the row was written: Manual, System, or Integration.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."SourceSystem" IS 'Provider name for idempotent sync (Microsoft365, Gmail, Zoom). Required when ExternalID is set.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."ExternalID" IS 'Provider message/event id. Unique with SourceSystem where set — never dedup by subject.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."ExternalThreadID" IS 'Email or calendar thread id used to group replies.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Location" IS 'Meeting place as text. Optional AddressID is the structured location.';

COMMENT ON COLUMN __mj_BizAppsCommon."Activity"."Details" IS 'JSON extras that are not query predicates: MessageID, InReplyTo, MeetingURL, Mailbox, Folder, CalendarEventID. See ActivityDetails.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityLink"."Role" IS 'Why this record is on the activity: Regarding (what it is about), Participant, From/To/Cc/Bcc, Organizer/Attendee, or LoggedFor (the mailbox it was filed under).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityLink"."RecordID" IS 'Primary key of the resolved record. NVARCHAR so composite keys work. Required with EntityID; must be null when the link is an unresolved identity.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityLink"."IdentityKind" IS 'Email, Phone, or ExternalUser. Set with IdentityValue when the participant has not been matched to a Person/Org yet.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityLink"."IdentityValue" IS 'The unmatched address, phone, or provider user id. A later matcher stamps EntityID/RecordID from ContactMethod.Value and clears these.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityLink"."Sequence" IS 'Display order within a role (To, then Cc, …).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityFile"."Kind" IS 'Body (full MIME/HTML, at most one per activity), Attachment, or Ics.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivityFile"."Sequence" IS 'Display order of attachments.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Name" IS 'Display name of the connection (e.g. Amith / Microsoft 365).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Provider" IS 'Microsoft365, Gmail, Zoom, or Generic. Widen the CHECK when a new first-class provider lands.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Status" IS 'Active, Paused, Error, or Disabled.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Direction" IS 'Inbound (pull into CRM), Outbound, or Bidirectional.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."CredentialsRef" IS 'MJ Credentials engine key. NEVER a secret value at rest.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Mailbox" IS 'Mailbox address this connection reads (jane@acme.com).';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LastSyncAt" IS 'When the engine last completed a sync for this connection.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."LastError" IS 'Most recent sync error, if Status is Error.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncConnection"."Settings" IS 'JSON provider extras (TenantID, MailboxFolder, CalendarID, IncludeCalendar, IncludeMail). See ActivitySyncConnectionSettings.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."Name" IS 'Display name of the rule.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."IsEnabled" IS '0 skips the rule without deleting it.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."Sequence" IS 'Evaluation order within the connection. Lower first.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."Action" IS 'Include or Exclude matching items. With no rules, the engine syncs everything the connection can see.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."Direction" IS 'Optional direction filter (Inbound / Outbound / Internal). Null = any.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."DateFrom" IS 'Inclusive lower bound of the sync window. Null = no lower bound.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."DateTo" IS 'Inclusive upper bound of the sync window. Null = no upper bound.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."IncludeAttachments" IS '1 = also pull attachments into ActivityFile rows.';

COMMENT ON COLUMN __mj_BizAppsCommon."ActivitySyncRule"."Filter" IS 'JSON match extras: Folders, ExcludeFolders, Domains, ExcludeDomains, ParticipantMustMatchContactMethod, SubjectContains, SubjectExcludes. See ActivitySyncRuleFilter.';

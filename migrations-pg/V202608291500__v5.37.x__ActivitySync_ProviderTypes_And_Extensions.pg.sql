-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202608291500__v5.37.x__ActivitySync_ProviderTypes_And_Extensions.sql
-- Split-and-regenerate with INLINE NATIVE CodeGen baking: hand-written DDL transpiled
-- (AST dialect), metadata DML inline, and CodeGen objects (views/sprocs/triggers/grants)
-- baked natively from `mj codegen`, with hand-finished __mj_CreatedAt/__mj_UpdatedAt
-- audit columns on the 7 Activity Sync tables. Applies standalone via `mj migrate`.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS "pgcrypto";
CREATE SCHEMA IF NOT EXISTS __mj_bizappscommon;
SET search_path TO __mj_bizappscommon, public;
SET standard_conforming_strings = on;

/* ============================================================================= */
/* v5.37.x — Activity Sync: provider types, rule sets, run log, and extensions */
/* ============================================================================= */
/* Everything the Activity Sync Engine needs that is CONFIGURATION rather than */
/* CODE. Design of record: plans/activity-sync-engine.md */
/* Six things become data that were previously either impossible or hardcoded: */
/*   1. ActivitySyncProviderType  — provider identity. Replaces */
/*      CK_ActivitySyncConnection_Provider, whose value list made every new */
/*      source (Twilio, WhatsApp, LinkedIn, X, Izzy) a MIGRATION TO COMMON. */
/*   2. ActivitySyncRuleSet       — a NAMED, REUSABLE set of rules bound to many */
/*      connections. Rules were per-connection and NOT NULL, so an org-wide */
/*      prohibition had to be retyped on every mailbox and a new mailbox began */
/*      with none. Governance rules must be inherited, not copy-pasted. */
/*   3. ActivitySyncExclusion     — never-ingest list, per identity (email, */
/*      phone, social handle, whole domain), optionally bound to a Person. */
/*      A legal hold has to be provable, so this is queryable rows and not a */
/*      comma-delimited string. */
/*   4. ActivitySyncRun / ...RunDetail — what a sync did, and the decision made */
/*      about EVERY message including the ones it skipped. This is what makes */
/*      "why did my email not appear" answerable, and it is where an LLM */
/*      qualification decision and its AIPromptRun are recorded. */
/*   5. ActivitySyncExtension     — in-process enrichment plugins. Common ships */
/*      the table; each consumer app ships its own rows. */
/*   6. Storage + retention policy — attachments go to MJ Storage, and captured */
/*      content on a SKIPPED message is encrypted with an MJ Encryption Key. */
/*      Both are defaulted per PROVIDER TYPE and overridable per CONNECTION, so */
/*      an operator configures them once rather than per mailbox. */
/* Nothing here seeds rows. Provider types and system rule sets ship as */
/* metadata/, never as INSERTs. CodeGen output is appended below the banner */
/* in THIS file so a host that only runs mj migrate still gets entities, */
/* views, and SPs. Two files can be applied out of order; one file cannot. */
/* PostgreSQL counterpart is deferred to the release build engineer. */
/* ============================================================================= */
/* ------------------------------------------------------------------------- */
/* ActivitySyncProviderType */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncProviderType" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "Code" VARCHAR(60) NOT NULL,
  "Name" VARCHAR(100) NOT NULL,
  "Description" TEXT NULL,
  "DriverClass" VARCHAR(200) NULL,
  "IconClass" VARCHAR(100) NULL,
  "SupportedKinds" TEXT NULL,
  "DefaultQualificationPolicy" VARCHAR(20) NOT NULL DEFAULT 'Exclude',
  "DefaultSkippedContentPolicy" VARCHAR(20) NOT NULL DEFAULT 'None',
  "DefaultEncryptionKeyID" UUID NULL,
  "DefaultStorageProviderID" UUID NULL,
  "DefaultMaxAttachmentBytes" BIGINT NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  "IsSystem" BOOLEAN NOT NULL DEFAULT FALSE,
  "IsActive" BOOLEAN NOT NULL DEFAULT TRUE,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncProviderType" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncProviderType_Code" UNIQUE (
    "Code"
  ),
  CONSTRAINT "UQ_ActivitySyncProviderType_Name" UNIQUE (
    "Name"
  ),
  CONSTRAINT "FK_ActivitySyncProviderType_EncryptionKey" FOREIGN KEY ("DefaultEncryptionKeyID") REFERENCES "__mj"."EncryptionKey" (
    "ID"
  ),
  CONSTRAINT "FK_ActivitySyncProviderType_StorageProvider" FOREIGN KEY ("DefaultStorageProviderID") REFERENCES "__mj"."FileStorageProvider" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncProviderType_QualPolicy" CHECK ("DefaultQualificationPolicy" IN ('Include', 'Exclude')),
  CONSTRAINT "CK_ActivitySyncProviderType_SkippedPolicy" CHECK ("DefaultSkippedContentPolicy" IN ('None', 'SubjectEncrypted', 'FullEncrypted')),
  CONSTRAINT "CK_ActivitySyncProviderType_MaxBytes" CHECK ("DefaultMaxAttachmentBytes" IS NULL OR "DefaultMaxAttachmentBytes" > 0),
  CONSTRAINT "CK_ActivitySyncProviderType_KeyRequired" CHECK ("DefaultSkippedContentPolicy" = 'None' OR NOT "DefaultEncryptionKeyID" IS NULL)
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncRuleSet */
/* InternalDomains is what makes an internal/external rule expressible at all: */
/* "internal" is not a property of a message, it is a property of THIS */
/* deployment. It lives on the rule set rather than the connection so one */
/* definition serves every mailbox bound to it. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncRuleSet" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "Name" VARCHAR(200) NOT NULL,
  "Description" TEXT NULL,
  "ActivitySyncProviderTypeID" UUID NULL,
  "InternalDomains" TEXT NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  "IsEnabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "IsSystem" BOOLEAN NOT NULL DEFAULT FALSE,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncRuleSet" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncRuleSet_Name" UNIQUE (
    "Name"
  ),
  CONSTRAINT "FK_ActivitySyncRuleSet_ProviderType" FOREIGN KEY ("ActivitySyncProviderTypeID") REFERENCES __mj_bizappscommon."ActivitySyncProviderType" (
    "ID"
  )
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncConnectionRuleSet — many-to-many, ordered */
/* Many-to-many rather than a single FK so a connection composes: an org-wide */
/* baseline set, plus a team overlay, plus anything specific to that mailbox. */
/* That is the whole point — a rule is authored once and bound many times. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncConnectionRuleSet" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivitySyncConnectionID" UUID NOT NULL,
  "ActivitySyncRuleSetID" UUID NOT NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  "IsEnabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncConnectionRuleSet" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncConnectionRuleSet" UNIQUE (
    "ActivitySyncConnectionID",
    "ActivitySyncRuleSetID"
  ),
  CONSTRAINT "FK_ActivitySyncConnectionRuleSet_Connection" FOREIGN KEY ("ActivitySyncConnectionID") REFERENCES __mj_bizappscommon."ActivitySyncConnection" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivitySyncConnectionRuleSet_RuleSet" FOREIGN KEY ("ActivitySyncRuleSetID") REFERENCES __mj_bizappscommon."ActivitySyncRuleSet" (
    "ID"
  )
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncExclusion */
/* Rows, not a comma-delimited column: an exclusion list you cannot query is */
/* not auditable, and this is exactly what a legal hold or an opt-out has to be */
/* able to prove. PersonID is optional because an address may be excluded */
/* before anyone knows whose it is — and because a Person has several */
/* ContactMethods, so the identity is the durable key, not the record. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncExclusion" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivitySyncRuleSetID" UUID NULL,
  "IdentityKind" VARCHAR(20) NOT NULL,
  "IdentityValue" VARCHAR(320) NOT NULL,
  "PersonID" UUID NULL,
  "Reason" TEXT NULL,
  "EffectiveFrom" TIMESTAMPTZ NULL,
  "EffectiveTo" TIMESTAMPTZ NULL,
  "IsEnabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncExclusion" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncExclusion" UNIQUE NULLS NOT DISTINCT (
    "ActivitySyncRuleSetID",
    "IdentityKind",
    "IdentityValue"
  ),
  CONSTRAINT "FK_ActivitySyncExclusion_RuleSet" FOREIGN KEY ("ActivitySyncRuleSetID") REFERENCES __mj_bizappscommon."ActivitySyncRuleSet" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivitySyncExclusion_Person" FOREIGN KEY ("PersonID") REFERENCES __mj_bizappscommon."Person" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncExclusion_IdentityKind" CHECK ("IdentityKind" IN ('Email', 'Phone', 'Handle', 'Domain')),
  CONSTRAINT "CK_ActivitySyncExclusion_Window" CHECK ("EffectiveFrom" IS NULL
  OR "EffectiveTo" IS NULL
  OR "EffectiveTo" >= "EffectiveFrom")
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncRun — one sync pass over one connection */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncRun" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivitySyncConnectionID" UUID NOT NULL,
  "StartedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "EndedAt" TIMESTAMPTZ NULL,
  "Status" VARCHAR(20) NOT NULL DEFAULT 'Running',
  "TriggerType" VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
  "IsDryRun" BOOLEAN NOT NULL DEFAULT FALSE,
  "Fetched" INT NOT NULL DEFAULT 0,
  "Included" INT NOT NULL DEFAULT 0,
  "Excluded" INT NOT NULL DEFAULT 0,
  "Duplicates" INT NOT NULL DEFAULT 0,
  "Failed" INT NOT NULL DEFAULT 0,
  "ExtensionErrors" INT NOT NULL DEFAULT 0,
  "WatermarkBefore" TIMESTAMPTZ NULL,
  "WatermarkAfter" TIMESTAMPTZ NULL,
  "ErrorMessage" TEXT NULL,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncRun" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ActivitySyncRun_Connection" FOREIGN KEY ("ActivitySyncConnectionID") REFERENCES __mj_bizappscommon."ActivitySyncConnection" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "CK_ActivitySyncRun_Status" CHECK ("Status" IN ('Running', 'Completed', 'Failed', 'Cancelled')),
  CONSTRAINT "CK_ActivitySyncRun_TriggerType" CHECK ("TriggerType" IN ('Scheduled', 'Manual', 'Webhook', 'Backfill')),
  CONSTRAINT "CK_ActivitySyncRun_DryRunNoWatermark" CHECK ("IsDryRun" = FALSE OR "WatermarkAfter" IS NULL)
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncRunDetail — the decision made about ONE message */
/* Written for EVERY item the run considered, including every skip. ExternalID */
/* and the decision are always safe to keep: they are opaque provider ids and */
/* the name of a rule, not content. */
/* CapturedContent is different in kind and is treated that way: it exists only */
/* when the effective SkippedContentPolicy allows it, it is ALWAYS ciphertext, */
/* and the key that opens it is named on the row. Give this entity permissions */
/* distinct from Activity — the whole point is that it may hold fragments of */
/* messages that were deliberately NOT ingested. */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncRunDetail" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "ActivitySyncRunID" UUID NOT NULL,
  "ExternalID" VARCHAR(400) NOT NULL,
  "ExternalThreadID" VARCHAR(400) NULL,
  "OccurredAt" TIMESTAMPTZ NULL,
  "Decision" VARCHAR(20) NOT NULL,
  "DecidedByStage" VARCHAR(100) NULL,
  "ActivitySyncRuleID" UUID NULL,
  "ActivitySyncExclusionID" UUID NULL,
  "Reason" TEXT NULL,
  "Confidence" DECIMAL(5, 4) NULL,
  "AIPromptRunID" UUID NULL,
  "ActivityID" UUID NULL,
  "CapturedContent" TEXT NULL,
  "EncryptionKeyID" UUID NULL,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncRunDetail" PRIMARY KEY ("ID"),
  CONSTRAINT "FK_ActivitySyncRunDetail_Run" FOREIGN KEY ("ActivitySyncRunID") REFERENCES __mj_bizappscommon."ActivitySyncRun" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivitySyncRunDetail_Rule" FOREIGN KEY ("ActivitySyncRuleID") REFERENCES __mj_bizappscommon."ActivitySyncRule" (
    "ID"
  ),
  CONSTRAINT "FK_ActivitySyncRunDetail_Exclusion" FOREIGN KEY ("ActivitySyncExclusionID") REFERENCES __mj_bizappscommon."ActivitySyncExclusion" (
    "ID"
  ),
  CONSTRAINT "FK_ActivitySyncRunDetail_Activity" FOREIGN KEY ("ActivityID") REFERENCES __mj_bizappscommon."Activity" (
    "ID"
  ),
  CONSTRAINT "FK_ActivitySyncRunDetail_EncryptionKey" FOREIGN KEY ("EncryptionKeyID") REFERENCES "__mj"."EncryptionKey" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncRunDetail_Decision" CHECK ("Decision" IN ('Included', 'Excluded', 'Duplicate', 'Failed', 'WouldInclude', 'WouldExclude')),
  CONSTRAINT "CK_ActivitySyncRunDetail_Confidence" CHECK ("Confidence" IS NULL OR (
    "Confidence" >= 0 AND "Confidence" <= 1
  )),
  CONSTRAINT "CK_ActivitySyncRunDetail_ContentKey" CHECK ((
    "CapturedContent" IS NULL AND "EncryptionKeyID" IS NULL
  )
  OR (
    NOT "CapturedContent" IS NULL AND NOT "EncryptionKeyID" IS NULL
  )),
  CONSTRAINT "CK_ActivitySyncRunDetail_ActivityOnlyWhenIncluded" CHECK ("ActivityID" IS NULL OR "Decision" = 'Included')
);

/* ------------------------------------------------------------------------- */
/* ActivitySyncExtension — in-process enrichment registry */
/* ------------------------------------------------------------------------- */
CREATE TABLE __mj_bizappscommon."ActivitySyncExtension" (
  "ID" UUID NOT NULL DEFAULT GEN_RANDOM_UUID(),
  "Name" VARCHAR(200) NOT NULL,
  "Description" TEXT NULL,
  "DriverClass" VARCHAR(200) NOT NULL,
  "ActivitySyncConnectionID" UUID NULL,
  "ActivitySyncProviderTypeID" UUID NULL,
  "Sequence" INT NOT NULL DEFAULT 0,
  "FailurePolicy" VARCHAR(20) NOT NULL DEFAULT 'Skip',
  "TimeoutMS" INT NOT NULL DEFAULT 5000,
  "IsEnabled" BOOLEAN NOT NULL DEFAULT TRUE,
  "LastRunAt" TIMESTAMPTZ NULL,
  "LastError" TEXT NULL,
  "__mj_CreatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  "__mj_UpdatedAt" TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CONSTRAINT "PK_ActivitySyncExtension" PRIMARY KEY ("ID"),
  CONSTRAINT "UQ_ActivitySyncExtension_Name" UNIQUE (
    "Name"
  ),
  CONSTRAINT "FK_ActivitySyncExtension_Connection" FOREIGN KEY ("ActivitySyncConnectionID") REFERENCES __mj_bizappscommon."ActivitySyncConnection" (
    "ID"
  ) ON DELETE CASCADE,
  CONSTRAINT "FK_ActivitySyncExtension_ProviderType" FOREIGN KEY ("ActivitySyncProviderTypeID") REFERENCES __mj_bizappscommon."ActivitySyncProviderType" (
    "ID"
  ),
  CONSTRAINT "CK_ActivitySyncExtension_FailurePolicy" CHECK ("FailurePolicy" IN ('Skip', 'Abort')),
  CONSTRAINT "CK_ActivitySyncExtension_TimeoutMS" CHECK ("TimeoutMS" > 0 AND "TimeoutMS" <= 300000)
);

ALTER TABLE __mj_bizappscommon."ActivitySyncConnection"
  ADD COLUMN "ActivitySyncProviderTypeID" UUID NULL,
  ADD COLUMN "StartAt" TIMESTAMPTZ NULL,
  ADD COLUMN "EndAt" TIMESTAMPTZ NULL,
  ADD COLUMN "SkippedContentPolicy" VARCHAR(20) NULL,
  ADD COLUMN "EncryptionKeyID" UUID NULL,
  ADD COLUMN "StorageProviderID" UUID NULL,
  ADD COLUMN "MaxAttachmentBytes" BIGINT NULL
 /* ------------------------------------------------------------------------- */ /* ActivitySyncConnection — provider type, activation window, policy overrides */ /* ADDITIVE, per the Publish-Then-No-Breaking-Changes policy. Every new column */ /* is nullable and the legacy Provider column stays in place, deprecated, so a */ /* host on the published version keeps working. A later major removes it. */ /* No backfill statement: no ingestion engine has ever shipped, so no host has a */ /* connection row to backfill. */ /* ------------------------------------------------------------------------- */;

ALTER TABLE __mj_bizappscommon."ActivitySyncConnection"
  ADD CONSTRAINT "FK_ActivitySyncConnection_ProviderType" FOREIGN KEY ("ActivitySyncProviderTypeID") REFERENCES __mj_bizappscommon."ActivitySyncProviderType" (
    "ID"
  ),
  ADD CONSTRAINT "FK_ActivitySyncConnection_EncryptionKey" FOREIGN KEY ("EncryptionKeyID") REFERENCES "__mj"."EncryptionKey" (
    "ID"
  ),
  ADD CONSTRAINT "FK_ActivitySyncConnection_StorageProvider" FOREIGN KEY ("StorageProviderID") REFERENCES "__mj"."FileStorageProvider" (
    "ID"
  ),
  ADD CONSTRAINT "CK_ActivitySyncConnection_ActivationWindow" CHECK ("StartAt" IS NULL OR "EndAt" IS NULL OR "EndAt" >= "StartAt"),
  ADD CONSTRAINT "CK_ActivitySyncConnection_SkippedPolicy" CHECK ("SkippedContentPolicy" IS NULL
  OR "SkippedContentPolicy" IN ('None', 'SubjectEncrypted', 'FullEncrypted')),
  ADD CONSTRAINT "CK_ActivitySyncConnection_MaxBytes" CHECK ("MaxAttachmentBytes" IS NULL OR "MaxAttachmentBytes" > 0);

ALTER TABLE __mj_bizappscommon."ActivitySyncConnection"
DROP CONSTRAINT "CK_ActivitySyncConnection_Provider" /* The constraint that made every new provider a migration to Common. */;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ActivitySyncConnection' AND a.attname = 'Provider'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ActivitySyncConnection" ALTER COLUMN "Provider" TYPE VARCHAR(40), ALTER COLUMN "Provider" SET NOT NULL;

DO $$
DECLARE r RECORD;
BEGIN
  FOR r IN
    SELECT DISTINCT ns.nspname AS sch, dv.relname AS vw
    FROM pg_depend d
    JOIN pg_rewrite rw ON rw.oid = d.objid
    JOIN pg_class dv ON dv.oid = rw.ev_class AND dv.relkind = 'v'
    JOIN pg_namespace ns ON ns.oid = dv.relnamespace
    JOIN pg_class tc ON tc.oid = d.refobjid
    JOIN pg_attribute a ON a.attrelid = tc.oid AND a.attnum = d.refobjsubid
    WHERE tc.relname = 'ActivitySyncRule' AND a.attname = 'ActivitySyncConnectionID'
  LOOP
    EXECUTE format('DROP VIEW IF EXISTS %I.%I CASCADE', r.sch, r.vw);
  END LOOP;
END $$;
ALTER TABLE __mj_bizappscommon."ActivitySyncRule" ALTER COLUMN "ActivitySyncConnectionID" TYPE UUID, ALTER COLUMN "ActivitySyncConnectionID" DROP NOT NULL;

ALTER TABLE __mj_bizappscommon."ActivitySyncRule"
  ADD COLUMN "ActivitySyncRuleSetID" UUID NULL,
  ADD COLUMN "ParticipantScope" VARCHAR(30) NULL,
  ADD COLUMN "MaxAttachmentBytes" BIGINT NULL;

ALTER TABLE __mj_bizappscommon."ActivitySyncRule"
  ADD CONSTRAINT "FK_ActivitySyncRule_RuleSet" FOREIGN KEY ("ActivitySyncRuleSetID") REFERENCES __mj_bizappscommon."ActivitySyncRuleSet" (
    "ID"
  ) ON DELETE CASCADE,
  ADD CONSTRAINT "CK_ActivitySyncRule_Owner" CHECK ((
    "ActivitySyncRuleSetID" IS NULL AND NOT "ActivitySyncConnectionID" IS NULL
  )
  OR (
    NOT "ActivitySyncRuleSetID" IS NULL AND "ActivitySyncConnectionID" IS NULL
  )),
  ADD CONSTRAINT "CK_ActivitySyncRule_ParticipantScope" CHECK ("ParticipantScope" IS NULL
  OR "ParticipantScope" IN ('Any', 'AllInternal', 'AllExternal', 'HasExternal', 'HasInternal', 'Mixed')),
  ADD CONSTRAINT "CK_ActivitySyncRule_MaxBytes" CHECK ("MaxAttachmentBytes" IS NULL OR "MaxAttachmentBytes" > 0);

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncProviderType" IS 'A kind of activity source (Microsoft365, Gmail, Twilio SMS, LinkedIn, …). Provider identity is DATA, not a CHECK constraint, so a new source is a new plugin package plus a metadata row — never a migration to Common. Also carries the DEFAULTS an operator should set once per provider rather than per mailbox: storage, encryption key, attachment cap, and what an undecided qualification verdict means.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncProviderType"."DefaultQualificationPolicy" IS 'What an Undecided qualification verdict means for this provider once every rule stage has abstained. Exclude (the default) fails CLOSED — correct for anything mailbox-shaped, where capturing a private message is worse than missing a business one.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncProviderType"."DefaultSkippedContentPolicy" IS 'Whether a SKIPPED message may have content retained for audit, and how much. None keeps only the opaque external id and the decision. SubjectEncrypted and FullEncrypted additionally keep ciphertext, and are only valid with DefaultEncryptionKeyID set — enforced by CK_ActivitySyncProviderType_KeyRequired. Overridable per connection.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncRuleSet" IS 'A NAMED, REUSABLE set of rules bound to many connections. Rules used to hang off a single connection, so an org-wide prohibition had to be retyped for every mailbox and a new mailbox started with none — governance by copy-paste. A rule set is authored once and bound wherever it applies.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRuleSet"."InternalDomains" IS 'JSON array of the domains this deployment considers INTERNAL, e.g. ["bluecypress.io"]. Required for any rule using ParticipantScope: "internal" is a property of the deployment, not of a message. Held on the rule set so one definition serves every mailbox bound to it.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRuleSet"."ActivitySyncProviderTypeID" IS 'Optional provider type this rule set is written for. Null means the set applies regardless of source — an org-wide prohibition does not care whether the mailbox is Microsoft365 or Gmail.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncConnectionRuleSet" IS 'Binds a rule set to a connection, ordered. Many-to-many so a mailbox composes an org-wide baseline, a team overlay, and anything specific to itself — rather than owning one private copy of everything.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnectionRuleSet"."ActivitySyncRuleSetID" IS 'The rule set bound to this connection. A mailbox composes several sets (org baseline, team overlay, mailbox-specific) through this join; Sequence on the binding is the evaluation order.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncExclusion" IS 'Never-ingest list, by identity: an email address, a phone number, a social handle, or a whole domain. Rows rather than a delimited string because an exclusion that cannot be queried cannot be audited, and this is precisely what a legal hold, an HR matter or an opt-out has to be able to prove. Scoped to a rule set, or global when ActivitySyncRuleSetID is null.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncExclusion"."PersonID" IS 'Optional link to the Person this identity belongs to. Optional because an address is often excluded before anyone knows whose it is, and because a Person has several ContactMethods — the identity is the durable key here, not the record.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncExclusion"."ActivitySyncRuleSetID" IS 'Optional rule set this exclusion belongs to. Null means global — the identity is never ingested on any connection. A legal hold or opt-out is usually global; a mailbox-specific mute is not.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncRun" IS 'One sync pass over one connection: what it fetched, what it decided, and whether it earned the right to move the watermark. A dry run is a real row with IsDryRun set — it evaluates and reports without writing an Activity or advancing the connection.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncRunDetail" IS 'The decision made about ONE message, written for every item considered INCLUDING every skip — which is what makes "why did my email not appear" answerable. ExternalID and the decision are always safe to keep: an opaque provider id and the name of a rule, not content. CapturedContent is different in kind and is governed by the effective SkippedContentPolicy. Give this entity permissions DISTINCT from Activity: it can hold fragments of messages that were deliberately not ingested.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRunDetail"."CapturedContent" IS 'Ciphertext, always — never plaintext, whatever the policy. Present only when the effective SkippedContentPolicy allows retention, and always paired with the EncryptionKeyID that opens it (CK_ActivitySyncRunDetail_ContentKey). Encrypted through MJ''s EncryptionEngine against an MJ: Encryption Keys row; this app never implements its own crypto.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRunDetail"."DecidedByStage" IS 'Which stage of the qualification cascade decided — a rule set name, KnownParticipant, Inference, or DefaultPolicy. Paired with Reason it explains an outcome without retaining the message that produced it.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRunDetail"."AIPromptRunID" IS 'The MJ: AI Prompt Run behind an inference-stage verdict. Non-null only when a model actually decided this item, which is the audit trail for every automated judgement the engine makes.';

COMMENT ON TABLE __mj_bizappscommon."ActivitySyncExtension" IS 'Registration of an in-process enrichment plugin that runs inside the Activity write transaction. Common ships this table; each consumer app ships its own rows, so a downstream app adds links (a deal, a campaign) without Common knowing it exists. Extensions ENRICH — they never veto an activity, because qualification has already run and capture must not depend on which apps are installed.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncExtension"."Sequence" IS 'Ascending run order. REQUIRED rather than incidental: two extensions both adding links must not depend on registration order, which varies with package load order and is not reproducible.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncExtension"."FailurePolicy" IS 'What happens when this extension throws. Skip (the default) records the error and commits the activity without the enrichment; Abort rolls the whole write back. Skip is the default because the activity is worth more than the enrichment, and one buggy consumer app must not be able to halt ingestion for every other app on the host.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncExtension"."ActivitySyncProviderTypeID" IS 'Optional provider type this extension is registered for. Null means it runs on every connection. A deal-linker that only makes sense on email can bind here rather than being invoked for a phone transcript.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnection"."StartAt" IS 'Activation window. Combines with Status: a connection syncs only when Status = Active AND now is within [StartAt, EndAt], treating either bound as open when null. Lets a mailbox be provisioned ahead of time, or retired on a date, without anyone remembering to flip a switch.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnection"."EndAt" IS 'End of the activation window; see StartAt. Null means open-ended.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnection"."SkippedContentPolicy" IS 'Per-connection override of the provider type''s DefaultSkippedContentPolicy. Null inherits. This is the knob for "this one mailbox is sensitive" without changing the estate.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnection"."ActivitySyncProviderTypeID" IS 'The provider type this connection reads. Supersedes the Provider string column, whose CHECK constraint made every new source a migration to Common.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncConnection"."Provider" IS 'DEPRECATED — use ActivitySyncProviderTypeID. Retained nullable so a published host keeps working; removed in the next major.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRule"."ParticipantScope" IS 'Which participants must be present for this rule to apply — the internal/external control. AllInternal excludes purely internal chatter; HasExternal catches a thread with any outside party on it; Mixed is the case an all-or-nothing rule gets wrong. Requires the rule set to define InternalDomains. Null means the rule does not test participants.';

COMMENT ON COLUMN __mj_bizappscommon."ActivitySyncRule"."ActivitySyncRuleSetID" IS 'The rule set this rule belongs to. Exactly one of ActivitySyncRuleSetID and ActivitySyncConnectionID is set (CK_ActivitySyncRule_Owner) — the connection form is the deprecated original and remains only so existing rows stay valid.';

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad8b1485-8be1-4e5c-8efb-3b4fea363f75', 'MJ_BizApps_Common: Activity Sync Provider Types', 'Activity Sync Provider Types', 'A kind of activity source (Microsoft365, Gmail, Twilio SMS, LinkedIn, …). Provider identity is DATA, not a CHECK constraint, so a new source is a new plugin package plus a metadata row — never a migration to Common. Also carries the DEFAULTS an operator should set once per provider rather than per mailbox: storage, encryption key, attachment cap, and what an undecided qualification verdict means.', NULL, 'ActivitySyncProviderType', 'vwActivitySyncProviderTypes', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad8b1485-8be1-4e5c-8efb-3b4fea363f75', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad8b1485-8be1-4e5c-8efb-3b4fea363f75', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ad8b1485-8be1-4e5c-8efb-3b4fea363f75' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad8b1485-8be1-4e5c-8efb-3b4fea363f75', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '7ed9f26e-b01d-472a-87c9-b163287f80b4') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7ed9f26e-b01d-472a-87c9-b163287f80b4', 'MJ_BizApps_Common: Activity Sync Rule Sets', 'Activity Sync Rule Sets', 'A NAMED, REUSABLE set of rules bound to many connections. Rules used to hang off a single connection, so an org-wide prohibition had to be retyped for every mailbox and a new mailbox started with none — governance by copy-paste. A rule set is authored once and bound wherever it applies.', NULL, 'ActivitySyncRuleSet', 'vwActivitySyncRuleSets', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '7ed9f26e-b01d-472a-87c9-b163287f80b4') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '7ed9f26e-b01d-472a-87c9-b163287f80b4', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '7ed9f26e-b01d-472a-87c9-b163287f80b4' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7ed9f26e-b01d-472a-87c9-b163287f80b4', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '7ed9f26e-b01d-472a-87c9-b163287f80b4' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7ed9f26e-b01d-472a-87c9-b163287f80b4', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '7ed9f26e-b01d-472a-87c9-b163287f80b4' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7ed9f26e-b01d-472a-87c9-b163287f80b4', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d2a4da75-fccd-4196-b6eb-0c15b28c95b0', 'MJ_BizApps_Common: Activity Sync Connection Rule Sets', 'Activity Sync Connection Rule Sets', 'Binds a rule set to a connection, ordered. Many-to-many so a mailbox composes an org-wide baseline, a team overlay, and anything specific to itself — rather than owning one private copy of everything.', NULL, 'ActivitySyncConnectionRuleSet', 'vwActivitySyncConnectionRuleSets', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d2a4da75-fccd-4196-b6eb-0c15b28c95b0', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d2a4da75-fccd-4196-b6eb-0c15b28c95b0', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'd2a4da75-fccd-4196-b6eb-0c15b28c95b0' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d2a4da75-fccd-4196-b6eb-0c15b28c95b0', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = '556381bf-9ace-4a69-85bb-22eae1856c88') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('556381bf-9ace-4a69-85bb-22eae1856c88', 'MJ_BizApps_Common: Activity Sync Exclusions', 'Activity Sync Exclusions', 'Never-ingest list, by identity: an email address, a phone number, a social handle, or a whole domain. Rows rather than a delimited string because an exclusion that cannot be queried cannot be audited, and this is precisely what a legal hold, an HR matter or an opt-out has to be able to prove. Scoped to a rule set, or global when ActivitySyncRuleSetID is null.', NULL, 'ActivitySyncExclusion', 'vwActivitySyncExclusions', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = '556381bf-9ace-4a69-85bb-22eae1856c88') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', '556381bf-9ace-4a69-85bb-22eae1856c88', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '556381bf-9ace-4a69-85bb-22eae1856c88' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('556381bf-9ace-4a69-85bb-22eae1856c88', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '556381bf-9ace-4a69-85bb-22eae1856c88' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('556381bf-9ace-4a69-85bb-22eae1856c88', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = '556381bf-9ace-4a69-85bb-22eae1856c88' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('556381bf-9ace-4a69-85bb-22eae1856c88', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'ecf19741-cba6-4db7-95a3-85fa37bec2f1') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ecf19741-cba6-4db7-95a3-85fa37bec2f1', 'MJ_BizApps_Common: Activity Sync Runs', 'Activity Sync Runs', 'One sync pass over one connection: what it fetched, what it decided, and whether it earned the right to move the watermark. A dry run is a real row with IsDryRun set — it evaluates and reports without writing an Activity or advancing the connection.', NULL, 'ActivitySyncRun', 'vwActivitySyncRuns', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'ecf19741-cba6-4db7-95a3-85fa37bec2f1') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'ecf19741-cba6-4db7-95a3-85fa37bec2f1', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ecf19741-cba6-4db7-95a3-85fa37bec2f1' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ecf19741-cba6-4db7-95a3-85fa37bec2f1', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ecf19741-cba6-4db7-95a3-85fa37bec2f1' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ecf19741-cba6-4db7-95a3-85fa37bec2f1', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ecf19741-cba6-4db7-95a3-85fa37bec2f1' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ecf19741-cba6-4db7-95a3-85fa37bec2f1', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'ac16b066-9460-44f5-b027-3fd397e61f34') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ac16b066-9460-44f5-b027-3fd397e61f34', 'MJ_BizApps_Common: Activity Sync Run Details', 'Activity Sync Run Details', 'The decision made about ONE message, written for every item considered INCLUDING every skip — which is what makes "why did my email not appear" answerable. ExternalID and the decision are always safe to keep: an opaque provider id and the name of a rule, not content. CapturedContent is different in kind and is governed by the effective SkippedContentPolicy. Give this entity permissions DISTINCT from Activity: it can hold fragments of messages that were deliberately not ingested.', NULL, 'ActivitySyncRunDetail', 'vwActivitySyncRunDetails', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'ac16b066-9460-44f5-b027-3fd397e61f34', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ac16b066-9460-44f5-b027-3fd397e61f34', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ac16b066-9460-44f5-b027-3fd397e61f34', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'ac16b066-9460-44f5-b027-3fd397e61f34' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ac16b066-9460-44f5-b027-3fd397e61f34', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."Entity" WHERE "ID" = 'c7e5ece1-f347-4bc9-ac53-e2f33577b449') THEN
    INSERT INTO "__mj"."Entity" ("ID", "Name", "DisplayName", "Description", "NameSuffix", "BaseTable", "BaseView", "SchemaName", "IncludeInAPI", "AllowUserSearchAPI", "AllowCaching", "TrackRecordChanges", "AuditRecordAccess", "AuditViewRuns", "AllowAllRowsAPI", "AllowCreateAPI", "AllowUpdateAPI", "AllowDeleteAPI", "UserViewMaxRows", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c7e5ece1-f347-4bc9-ac53-e2f33577b449', 'MJ_BizApps_Common: Activity Sync Extensions', 'Activity Sync Extensions', 'Registration of an in-process enrichment plugin that runs inside the Activity write transaction. Common ships this table; each consumer app ships its own rows, so a downstream app adds links (a deal, a campaign) without Common knowing it exists. Extensions ENRICH — they never veto an activity, because qualification has already run and capture must not depend on which apps are installed.', NULL, 'ActivitySyncExtension', 'vwActivitySyncExtensions', '__mj_bizappscommon', TRUE, TRUE, FALSE, TRUE, FALSE, FALSE, FALSE, TRUE, TRUE, TRUE, 1000, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F' AND "EntityID" = 'c7e5ece1-f347-4bc9-ac53-e2f33577b449') THEN
    INSERT INTO "__mj"."ApplicationEntity" ("ApplicationID", "EntityID", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('B479EB79-1260-40AF-A5EA-F8AA0B71384F', 'c7e5ece1-f347-4bc9-ac53-e2f33577b449', (SELECT COALESCE(MAX("Sequence"), 0) + 1 FROM "__mj"."ApplicationEntity" WHERE "ApplicationID" = 'B479EB79-1260-40AF-A5EA-F8AA0B71384F'), NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c7e5ece1-f347-4bc9-ac53-e2f33577b449' AND "RoleID" = 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c7e5ece1-f347-4bc9-ac53-e2f33577b449', 'E0AFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, FALSE, FALSE, FALSE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c7e5ece1-f347-4bc9-ac53-e2f33577b449' AND "RoleID" = 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c7e5ece1-f347-4bc9-ac53-e2f33577b449', 'DEAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityPermission" WHERE "EntityID" = 'c7e5ece1-f347-4bc9-ac53-e2f33577b449' AND "RoleID" = 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E') THEN
    INSERT INTO "__mj"."EntityPermission" ("EntityID", "RoleID", "CanRead", "CanCreate", "CanUpdate", "CanDelete", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c7e5ece1-f347-4bc9-ac53-e2f33577b449', 'DFAFCCEC-6A37-EF11-86D4-000D3A4E707E', TRUE, TRUE, TRUE, TRUE, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '210d070a-bc54-43e3-83aa-999b27982e16' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('210d070a-bc54-43e3-83aa-999b27982e16', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '25052037-85a8-4f55-a64f-a17de48ae3fb' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'ActivitySyncConnectionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('25052037-85a8-4f55-a64f-a17de48ae3fb', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 2, 'ActivitySyncConnectionID', 'Activity Sync Connection ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7bb4c198-cf87-4258-aeb5-99bf1f035baa' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'ActivitySyncRuleSetID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7bb4c198-cf87-4258-aeb5-99bf1f035baa', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 3, 'ActivitySyncRuleSetID', 'Activity Sync Rule Set ID', 'The rule set bound to this connection. A mailbox composes several sets (org baseline, team overlay, mailbox-specific) through this join; Sequence on the binding is the evaluation order.', 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '47ccf48d-b837-44e0-9475-ff1b42076f34' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('47ccf48d-b837-44e0-9475-ff1b42076f34', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 4, 'Sequence', 'Sequence', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7f25d600-b7d0-4548-816c-fa78ffe59044' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'IsEnabled')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7f25d600-b7d0-4548-816c-fa78ffe59044', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 5, 'IsEnabled', 'Is Enabled', NULL, 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '813e93a7-d167-45f0-87f5-c05f70947b92' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('813e93a7-d167-45f0-87f5-c05f70947b92', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 6, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '70644c38-265d-492e-a219-b17262d3736c' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('70644c38-265d-492e-a219-b17262d3736c', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 7, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1fb477c2-553d-479c-907f-af425f214adc' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1fb477c2-553d-479c-907f-af425f214adc', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '84d4e65c-c18b-4a52-bd56-1fc459420563' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'ActivitySyncRuleSetID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('84d4e65c-c18b-4a52-bd56-1fc459420563', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 2, 'ActivitySyncRuleSetID', 'Activity Sync Rule Set ID', 'Optional rule set this exclusion belongs to. Null means global — the identity is never ingested on any connection. A legal hold or opt-out is usually global; a mailbox-specific mute is not.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ad5a0fb1-1144-408a-a0e8-3f300bc786ac' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'IdentityKind')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ad5a0fb1-1144-408a-a0e8-3f300bc786ac', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 3, 'IdentityKind', 'Identity Kind', NULL, 'nvarchar', 40, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7a54676f-41bd-466b-9bb6-26425b32f8b0' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'IdentityValue')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7a54676f-41bd-466b-9bb6-26425b32f8b0', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 4, 'IdentityValue', 'Identity Value', NULL, 'nvarchar', 640, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '568087ee-b48d-43b3-9411-28302a37b0c5' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'PersonID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('568087ee-b48d-43b3-9411-28302a37b0c5', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 5, 'PersonID', 'Person ID', 'Optional link to the Person this identity belongs to. Optional because an address is often excluded before anyone knows whose it is, and because a Person has several ContactMethods — the identity is the durable key here, not the record.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '9560bace-04ee-4b7e-826b-a5e64e8513e1' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'Reason')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9560bace-04ee-4b7e-826b-a5e64e8513e1', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 6, 'Reason', 'Reason', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8f9e007e-b597-44e8-ab81-7bb7d2aca504' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'EffectiveFrom')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8f9e007e-b597-44e8-ab81-7bb7d2aca504', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 7, 'EffectiveFrom', 'Effective From', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '85b42461-d8db-4d00-ad4e-9b9cc42eaf3e' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'EffectiveTo')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('85b42461-d8db-4d00-ad4e-9b9cc42eaf3e', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 8, 'EffectiveTo', 'Effective To', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b741ade2-f250-40d7-b0d2-61d28b331f3e' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'IsEnabled')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b741ade2-f250-40d7-b0d2-61d28b331f3e', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 9, 'IsEnabled', 'Is Enabled', NULL, 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a572f4c8-52e8-49ec-a42d-de68c3c730b5' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a572f4c8-52e8-49ec-a42d-de68c3c730b5', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 10, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '64004f94-0e95-4424-91e9-86aa9cd5d167' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('64004f94-0e95-4424-91e9-86aa9cd5d167', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 11, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '57a720bd-8cb1-4429-95dd-150c529ff1dd' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('57a720bd-8cb1-4429-95dd-150c529ff1dd', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '52553d7e-79da-4dfd-9cc3-5f551e411de5' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'Code')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('52553d7e-79da-4dfd-9cc3-5f551e411de5', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 2, 'Code', 'Code', NULL, 'nvarchar', 120, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e3a328e8-5b81-48d7-9021-21ef3e67e3c2' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e3a328e8-5b81-48d7-9021-21ef3e67e3c2', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 3, 'Name', 'Name', NULL, 'nvarchar', 200, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b4ba9bc4-5776-424b-b009-5ebb50ca712f' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b4ba9bc4-5776-424b-b009-5ebb50ca712f', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 4, 'Description', 'Description', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b89e3f6e-bedb-4ce4-82f8-29c1ff23b809' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DriverClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b89e3f6e-bedb-4ce4-82f8-29c1ff23b809', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 5, 'DriverClass', 'Driver Class', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '43042f34-0dd3-4789-bd19-f3ae56cc733c' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'IconClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('43042f34-0dd3-4789-bd19-f3ae56cc733c', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 6, 'IconClass', 'Icon Class', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2c86f25a-3816-4ec0-8885-06e4399313e0' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'SupportedKinds')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2c86f25a-3816-4ec0-8885-06e4399313e0', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 7, 'SupportedKinds', 'Supported Kinds', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2b27de14-383f-4d07-9dcf-050237cec7c7' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultQualificationPolicy')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2b27de14-383f-4d07-9dcf-050237cec7c7', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 8, 'DefaultQualificationPolicy', 'Default Qualification Policy', 'What an Undecided qualification verdict means for this provider once every rule stage has abstained. Exclude (the default) fails CLOSED — correct for anything mailbox-shaped, where capturing a private message is worse than missing a business one.', 'nvarchar', 40, 0, 0, FALSE, 'Exclude', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '10fdaf3a-2042-41f1-b148-beffc8fcb001' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultSkippedContentPolicy')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('10fdaf3a-2042-41f1-b148-beffc8fcb001', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 9, 'DefaultSkippedContentPolicy', 'Default Skipped Content Policy', 'Whether a SKIPPED message may have content retained for audit, and how much. None keeps only the opaque external id and the decision. SubjectEncrypted and FullEncrypted additionally keep ciphertext, and are only valid with DefaultEncryptionKeyID set — enforced by CK_ActivitySyncProviderType_KeyRequired. Overridable per connection.', 'nvarchar', 40, 0, 0, FALSE, 'None', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5e2effe9-2376-454d-8f8c-7e967e27e485' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultEncryptionKeyID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5e2effe9-2376-454d-8f8c-7e967e27e485', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 10, 'DefaultEncryptionKeyID', 'Default Encryption Key ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '854DB803-34D4-46CD-8B8D-712974AE592F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd1c50585-1359-49b7-a011-6d590570b9e1' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultStorageProviderID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d1c50585-1359-49b7-a011-6d590570b9e1', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 11, 'DefaultStorageProviderID', 'Default Storage Provider ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '28248F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '827d6b7c-ba37-446c-a9c1-912320c1aff3' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultMaxAttachmentBytes')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('827d6b7c-ba37-446c-a9c1-912320c1aff3', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 12, 'DefaultMaxAttachmentBytes', 'Default Max Attachment Bytes', NULL, 'bigint', 8, 19, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8f863005-aa6e-40a3-8ede-5601e45281e0' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8f863005-aa6e-40a3-8ede-5601e45281e0', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 13, 'Sequence', 'Sequence', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f609014d-e4d4-41a9-b26c-a12871cc782c' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'IsSystem')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f609014d-e4d4-41a9-b26c-a12871cc782c', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 14, 'IsSystem', 'Is System', NULL, 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd6351250-3c56-41cb-a5c1-003df4812fc3' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'IsActive')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d6351250-3c56-41cb-a5c1-003df4812fc3', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 15, 'IsActive', 'Is Active', NULL, 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5e0546dd-7ea6-48ed-81df-3b9bfae705cd' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5e0546dd-7ea6-48ed-81df-3b9bfae705cd', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 16, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ffcd695a-8745-44ba-af76-b532f8bd5db5' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ffcd695a-8745-44ba-af76-b532f8bd5db5', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 17, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '87194352-7d59-4bb2-af24-c815d3d43892' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('87194352-7d59-4bb2-af24-c815d3d43892', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '92dd62bb-d66f-401b-8830-33b3246b0e26' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ActivitySyncRunID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('92dd62bb-d66f-401b-8830-33b3246b0e26', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 2, 'ActivitySyncRunID', 'Activity Sync Run ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '36d13a87-c5b8-472a-9cda-eb3731afcc41' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ExternalID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('36d13a87-c5b8-472a-9cda-eb3731afcc41', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 3, 'ExternalID', 'External ID', NULL, 'nvarchar', 800, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '15dd6494-57f4-42ca-bd84-0a15426a96be' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ExternalThreadID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('15dd6494-57f4-42ca-bd84-0a15426a96be', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 4, 'ExternalThreadID', 'External Thread ID', NULL, 'nvarchar', 800, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7e700ed9-c6e6-487c-9304-aa7bb9fc222b' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'OccurredAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7e700ed9-c6e6-487c-9304-aa7bb9fc222b', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 5, 'OccurredAt', 'Occurred At', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0078772b-133b-45cd-b584-0d96cbf51a88' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'Decision')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0078772b-133b-45cd-b584-0d96cbf51a88', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 6, 'Decision', 'Decision', NULL, 'nvarchar', 40, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '38a89e25-30dd-4d1b-83d2-5e824d542e6d' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'DecidedByStage')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('38a89e25-30dd-4d1b-83d2-5e824d542e6d', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 7, 'DecidedByStage', 'Decided By Stage', 'Which stage of the qualification cascade decided — a rule set name, KnownParticipant, Inference, or DefaultPolicy. Paired with Reason it explains an outcome without retaining the message that produced it.', 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f9d3b360-0da7-4fb7-ac4f-8ca065aa9bf3' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ActivitySyncRuleID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f9d3b360-0da7-4fb7-ac4f-8ca065aa9bf3', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 8, 'ActivitySyncRuleID', 'Activity Sync Rule ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '21B78371-132C-4507-AED8-D44E366468F2', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b7be5c0e-e4d5-42fc-9b82-c0fd25de4b2a' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ActivitySyncExclusionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b7be5c0e-e4d5-42fc-9b82-c0fd25de4b2a', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 9, 'ActivitySyncExclusionID', 'Activity Sync Exclusion ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'f31cbd79-1083-435a-9d00-39a89f03b524' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'Reason')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f31cbd79-1083-435a-9d00-39a89f03b524', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 10, 'Reason', 'Reason', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '74f9bdc0-2b51-4f54-80dd-62677c682d67' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'Confidence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('74f9bdc0-2b51-4f54-80dd-62677c682d67', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 11, 'Confidence', 'Confidence', NULL, 'decimal', 5, 5, 4, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '21e93bc8-0535-445f-aafd-f3468f1eb62d' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'AIPromptRunID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('21e93bc8-0535-445f-aafd-f3468f1eb62d', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 12, 'AIPromptRunID', 'AI Prompt Run ID', 'The MJ: AI Prompt Run behind an inference-stage verdict. Non-null only when a model actually decided this item, which is the audit trail for every automated judgement the engine makes.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4087a170-cd32-4b2a-a59e-e2747f272aa8' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ActivityID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4087a170-cd32-4b2a-a59e-e2747f272aa8', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 13, 'ActivityID', 'Activity ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '72E55425-8822-4E70-A075-116219CA5A5D', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7905d4d1-557e-4693-92a9-8cd497d793cd' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'CapturedContent')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7905d4d1-557e-4693-92a9-8cd497d793cd', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 14, 'CapturedContent', 'Captured Content', 'Ciphertext, always — never plaintext, whatever the policy. Present only when the effective SkippedContentPolicy allows retention, and always paired with the EncryptionKeyID that opens it (CK_ActivitySyncRunDetail_ContentKey). Encrypted through MJ''s EncryptionEngine against an MJ: Encryption Keys row; this app never implements its own crypto.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1e55257f-d2be-4817-82c9-723aee6f8e42' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'EncryptionKeyID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1e55257f-d2be-4817-82c9-723aee6f8e42', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 15, 'EncryptionKeyID', 'Encryption Key ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '854DB803-34D4-46CD-8B8D-712974AE592F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '07f6ab2b-c765-45a5-bafe-6166ec42f137' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('07f6ab2b-c765-45a5-bafe-6166ec42f137', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 16, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5cda5908-7b09-4ea1-bfdf-75fa10555031' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5cda5908-7b09-4ea1-bfdf-75fa10555031', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 17, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0eeefd0a-3809-4be9-b54e-c7c7efc8dbd0' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'ActivitySyncProviderTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0eeefd0a-3809-4be9-b54e-c7c7efc8dbd0', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 14, 'ActivitySyncProviderTypeID', 'Activity Sync Provider Type ID', 'The provider type this connection reads. Supersedes the Provider string column, whose CHECK constraint made every new source a migration to Common.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '55161592-6265-4026-a501-72a6eb5a0e14' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'StartAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('55161592-6265-4026-a501-72a6eb5a0e14', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 15, 'StartAt', 'Start At', 'Activation window. Combines with Status: a connection syncs only when Status = Active AND now is within [StartAt, EndAt], treating either bound as open when null. Lets a mailbox be provisioned ahead of time, or retired on a date, without anyone remembering to flip a switch.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '068bee66-56da-445d-946e-514b1f3410c0' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'EndAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('068bee66-56da-445d-946e-514b1f3410c0', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 16, 'EndAt', 'End At', 'End of the activation window; see StartAt. Null means open-ended.', 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1e88da7c-c64b-4d7a-b218-804a9aeea2fa' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'SkippedContentPolicy')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1e88da7c-c64b-4d7a-b218-804a9aeea2fa', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 17, 'SkippedContentPolicy', 'Skipped Content Policy', 'Per-connection override of the provider type''s DefaultSkippedContentPolicy. Null inherits. This is the knob for "this one mailbox is sensitive" without changing the estate.', 'nvarchar', 40, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2a5381dd-a180-4e03-9c04-9815703ddee3' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'EncryptionKeyID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2a5381dd-a180-4e03-9c04-9815703ddee3', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 18, 'EncryptionKeyID', 'Encryption Key ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '854DB803-34D4-46CD-8B8D-712974AE592F', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '136ff7b4-bc67-4c96-98b2-9fd82c21363b' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'StorageProviderID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('136ff7b4-bc67-4c96-98b2-9fd82c21363b', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 19, 'StorageProviderID', 'Storage Provider ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '28248F34-2837-EF11-86D4-6045BDEE16E6', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a8e6fdd3-f038-42cb-a9da-d92c5105ec34' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'MaxAttachmentBytes')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a8e6fdd3-f038-42cb-a9da-d92c5105ec34', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 20, 'MaxAttachmentBytes', 'Max Attachment Bytes', NULL, 'bigint', 8, 19, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ab8bb2dc-fde4-400d-bc2f-a2e77bd22d57' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ab8bb2dc-fde4-400d-bc2f-a2e77bd22d57', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '721edd40-b7f9-4227-bde7-f276389364f0' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'ActivitySyncConnectionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('721edd40-b7f9-4227-bde7-f276389364f0', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 2, 'ActivitySyncConnectionID', 'Activity Sync Connection ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '23d4f371-f534-4ff6-880d-d3b7a9eb5032' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'StartedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('23d4f371-f534-4ff6-880d-d3b7a9eb5032', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 3, 'StartedAt', 'Started At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'sysdatetimeoffset()', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3b1e4e05-435b-4f9d-8288-c1961123b8ec' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'EndedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3b1e4e05-435b-4f9d-8288-c1961123b8ec', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 4, 'EndedAt', 'Ended At', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ba933d11-ce9f-4f78-863f-8c73443df808' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Status')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ba933d11-ce9f-4f78-863f-8c73443df808', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 5, 'Status', 'Status', NULL, 'nvarchar', 40, 0, 0, FALSE, 'Running', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1b3e1546-1ce5-417f-bf91-e64d591079ed' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'TriggerType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1b3e1546-1ce5-417f-bf91-e64d591079ed', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 6, 'TriggerType', 'Trigger Type', NULL, 'nvarchar', 40, 0, 0, FALSE, 'Scheduled', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd29a08ef-c6c7-4aac-8239-d3db29a2d011' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'IsDryRun')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d29a08ef-c6c7-4aac-8239-d3db29a2d011', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 7, 'IsDryRun', 'Is Dry Run', NULL, 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fbbbe636-ee2a-4b4c-92a4-17e9b872495e' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Fetched')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fbbbe636-ee2a-4b4c-92a4-17e9b872495e', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 8, 'Fetched', 'Fetched', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '666aadeb-9b84-4b06-b89c-6b46eba5c9a8' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Included')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('666aadeb-9b84-4b06-b89c-6b46eba5c9a8', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 9, 'Included', 'Included', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '930f7630-5819-4b43-a54f-b2de76900ea0' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Excluded')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('930f7630-5819-4b43-a54f-b2de76900ea0', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 10, 'Excluded', 'Excluded', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '77461d70-12ab-4f6a-97b8-253140d4efbd' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Duplicates')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('77461d70-12ab-4f6a-97b8-253140d4efbd', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 11, 'Duplicates', 'Duplicates', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '674b8800-2821-494e-a291-6c1f3ad8764e' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'Failed')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('674b8800-2821-494e-a291-6c1f3ad8764e', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 12, 'Failed', 'Failed', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '18d52c2d-5d4e-4c33-840f-fffc866a3ee5' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'ExtensionErrors')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('18d52c2d-5d4e-4c33-840f-fffc866a3ee5', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 13, 'ExtensionErrors', 'Extension Errors', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c886d78b-82d5-4d3c-8a05-94f8db060525' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'WatermarkBefore')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c886d78b-82d5-4d3c-8a05-94f8db060525', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 14, 'WatermarkBefore', 'Watermark Before', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '0221e342-6338-48cf-a821-12f7ed4af644' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'WatermarkAfter')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0221e342-6338-48cf-a821-12f7ed4af644', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 15, 'WatermarkAfter', 'Watermark After', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '22813953-a45f-4a63-97b9-440330021ad4' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'ErrorMessage')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('22813953-a45f-4a63-97b9-440330021ad4', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 16, 'ErrorMessage', 'Error Message', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7fb56db3-4235-473e-8034-34fde9f8458e' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7fb56db3-4235-473e-8034-34fde9f8458e', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 17, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8474a9be-ca44-4467-816a-65d885e0e44e' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8474a9be-ca44-4467-816a-65d885e0e44e', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 18, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5f781a56-a58e-4f5e-9fb6-9e602bc31892' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5f781a56-a58e-4f5e-9fb6-9e602bc31892', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7b94c459-6d4f-45f6-85a8-c6f436d83b1c' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7b94c459-6d4f-45f6-85a8-c6f436d83b1c', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 2, 'Name', 'Name', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e56c30dd-befc-4a2f-8447-314d1a1578e5' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e56c30dd-befc-4a2f-8447-314d1a1578e5', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 3, 'Description', 'Description', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1cb40317-e514-4bb1-86bf-c8b2b18ae84c' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'ActivitySyncProviderTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1cb40317-e514-4bb1-86bf-c8b2b18ae84c', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 4, 'ActivitySyncProviderTypeID', 'Activity Sync Provider Type ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '990e8112-4f9b-439e-8a0d-8472b630c5f9' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'InternalDomains')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('990e8112-4f9b-439e-8a0d-8472b630c5f9', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 5, 'InternalDomains', 'Internal Domains', 'JSON array of the domains this deployment considers INTERNAL, e.g. ["bluecypress.io"]. Required for any rule using ParticipantScope: "internal" is a property of the deployment, not of a message. Held on the rule set so one definition serves every mailbox bound to it.', 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7bafea34-d767-4b1b-8d6f-c304bc765ca5' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7bafea34-d767-4b1b-8d6f-c304bc765ca5', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 6, 'Sequence', 'Sequence', NULL, 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '9fc296ef-bd9d-417d-b75b-bcc67a253534' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'IsEnabled')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9fc296ef-bd9d-417d-b75b-bcc67a253534', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 7, 'IsEnabled', 'Is Enabled', NULL, 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a239da06-157e-477e-905d-d306159cc1f3' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'IsSystem')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a239da06-157e-477e-905d-d306159cc1f3', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 8, 'IsSystem', 'Is System', NULL, 'bit', 1, 1, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '4fd3836b-cea9-43c3-b81e-3b0f3a5c0c21' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4fd3836b-cea9-43c3-b81e-3b0f3a5c0c21', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 9, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5515d121-d16f-4aea-a77a-6e094274ddee' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5515d121-d16f-4aea-a77a-6e094274ddee', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 10, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '3b472ade-9440-46fc-ab87-9cb4b27fe729' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivitySyncRuleSetID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3b472ade-9440-46fc-ab87-9cb4b27fe729', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, 15, 'ActivitySyncRuleSetID', 'Activity Sync Rule Set ID', 'The rule set this rule belongs to. Exactly one of ActivitySyncRuleSetID and ActivitySyncConnectionID is set (CK_ActivitySyncRule_Owner) — the connection form is the deprecated original and remains only so existing rows stay valid.', 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ae0a8eb2-3130-4cbf-98fa-ca3c3676795b' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ParticipantScope')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ae0a8eb2-3130-4cbf-98fa-ca3c3676795b', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, 16, 'ParticipantScope', 'Participant Scope', 'Which participants must be present for this rule to apply — the internal/external control. AllInternal excludes purely internal chatter; HasExternal catches a thread with any outside party on it; Mixed is the case an all-or-nothing rule gets wrong. Requires the rule set to define InternalDomains. Null means the rule does not test participants.', 'nvarchar', 60, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dca96b15-b3ee-4f41-bbd1-146c71922ba8' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'MaxAttachmentBytes')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dca96b15-b3ee-4f41-bbd1-146c71922ba8', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, 17, 'MaxAttachmentBytes', 'Max Attachment Bytes', NULL, 'bigint', 8, 19, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8ff6284e-9816-42da-939c-b353b11dafeb' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'ID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8ff6284e-9816-42da-939c-b353b11dafeb', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 1, 'ID', 'ID', NULL, 'uniqueidentifier', 16, 0, 0, FALSE, 'newsequentialid()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, TRUE, FALSE, FALSE, TRUE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'e6722a67-7051-46f8-8c6f-b3475b4f6b69' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'Name')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e6722a67-7051-46f8-8c6f-b3475b4f6b69', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 2, 'Name', 'Name', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, TRUE, TRUE, FALSE, TRUE, FALSE, TRUE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '2665d26d-e5d2-42eb-acd0-6dab290d3b9e' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'Description')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2665d26d-e5d2-42eb-acd0-6dab290d3b9e', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 3, 'Description', 'Description', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd75c9fd1-f6a9-450a-b405-aff4728750d6' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'DriverClass')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d75c9fd1-f6a9-450a-b405-aff4728750d6', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 4, 'DriverClass', 'Driver Class', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'cefe0ec3-92e4-4890-b36a-3e9ce5f60ee6' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'ActivitySyncConnectionID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cefe0ec3-92e4-4890-b36a-3e9ce5f60ee6', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 5, 'ActivitySyncConnectionID', 'Activity Sync Connection ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6c142921-feee-4d50-a601-adb0b370ee47' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'ActivitySyncProviderTypeID')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6c142921-feee-4d50-a601-adb0b370ee47', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 6, 'ActivitySyncProviderTypeID', 'Activity Sync Provider Type ID', NULL, 'uniqueidentifier', 16, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'ID', FALSE, FALSE, TRUE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '7790ea43-823f-4fa3-963d-a1110d614029' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'Sequence')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7790ea43-823f-4fa3-963d-a1110d614029', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 7, 'Sequence', 'Sequence', 'Ascending run order. REQUIRED rather than incidental: two extensions both adding links must not depend on registration order, which varies with package load order and is not reproducible.', 'int', 4, 10, 0, FALSE, '(0)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fd76a168-2af9-462d-b284-549ab7cced6f' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'FailurePolicy')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fd76a168-2af9-462d-b284-549ab7cced6f', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 8, 'FailurePolicy', 'Failure Policy', 'What happens when this extension throws. Skip (the default) records the error and commits the activity without the enrichment; Abort rolls the whole write back. Skip is the default because the activity is worth more than the enrichment, and one buggy consumer app must not be able to halt ingestion for every other app on the host.', 'nvarchar', 40, 0, 0, FALSE, 'Skip', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'a12a8c4c-dbd9-40fb-97b4-3872aa966fc3' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'TimeoutMS')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a12a8c4c-dbd9-40fb-97b4-3872aa966fc3', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 9, 'TimeoutMS', 'Timeout MS', NULL, 'int', 4, 10, 0, FALSE, '(5000)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '70ff0fe5-2a34-430f-85e4-10a5a38f83ca' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'IsEnabled')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('70ff0fe5-2a34-430f-85e4-10a5a38f83ca', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 10, 'IsEnabled', 'Is Enabled', NULL, 'bit', 1, 1, 0, FALSE, '(1)', FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b0acf26a-484c-4a19-899b-b6995030ead7' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'LastRunAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b0acf26a-484c-4a19-899b-b6995030ead7', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 11, 'LastRunAt', 'Last Run At', NULL, 'datetimeoffset', 10, 34, 7, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '840551bd-057b-44cb-9651-d8cda50f7f06' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'LastError')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('840551bd-057b-44cb-9651-d8cda50f7f06', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 12, 'LastError', 'Last Error', NULL, 'nvarchar', -1, 0, 0, TRUE, NULL, FALSE, TRUE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ee946000-7849-412f-ae49-71d092d7c389' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = '__mj_CreatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ee946000-7849-412f-ae49-71d092d7c389', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 13, '__mj_CreatedAt', 'Created At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'fbf026fb-33e9-4a3e-ac40-63062a60d26b' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = '__mj_UpdatedAt')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fbf026fb-33e9-4a3e-ac40-63062a60d26b', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 14, '__mj_UpdatedAt', 'Updated At', NULL, 'datetimeoffset', 10, 34, 7, FALSE, 'getutcdate()', FALSE, FALSE, FALSE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '25b1b24b-41ab-49a1-8c75-6a199530db14') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('25b1b24b-41ab-49a1-8c75-6a199530db14', '2B27DE14-383F-4D07-9DCF-050237CEC7C7', 1, 'Exclude', 'Exclude', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '05d3c571-b899-4096-8070-b9c0ca79cbc8') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('05d3c571-b899-4096-8070-b9c0ca79cbc8', '2B27DE14-383F-4D07-9DCF-050237CEC7C7', 2, 'Include', 'Include', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '01a9fe4e-e4bc-4633-b7f5-ad601bac07c3') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('01a9fe4e-e4bc-4633-b7f5-ad601bac07c3', '10FDAF3A-2042-41F1-B148-BEFFC8FCB001', 1, 'FullEncrypted', 'FullEncrypted', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '03618c22-8a98-4271-b82f-cfaf956a789c') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('03618c22-8a98-4271-b82f-cfaf956a789c', '10FDAF3A-2042-41F1-B148-BEFFC8FCB001', 2, 'None', 'None', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'ab6ef7c0-c416-4bbd-be89-43cc412b3915') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ab6ef7c0-c416-4bbd-be89-43cc412b3915', '10FDAF3A-2042-41F1-B148-BEFFC8FCB001', 3, 'SubjectEncrypted', 'SubjectEncrypted', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '2731345f-de5d-4412-95a5-5a0a0b6e9a12') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('2731345f-de5d-4412-95a5-5a0a0b6e9a12', 'AD5A0FB1-1144-408A-A0E8-3F300BC786AC', 1, 'Domain', 'Domain', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'cbf21b53-1347-4cec-9712-d913b9ec339a') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('cbf21b53-1347-4cec-9712-d913b9ec339a', 'AD5A0FB1-1144-408A-A0E8-3F300BC786AC', 2, 'Email', 'Email', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '9042e972-cdb1-41f6-bdb6-0b4e1249536a') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9042e972-cdb1-41f6-bdb6-0b4e1249536a', 'AD5A0FB1-1144-408A-A0E8-3F300BC786AC', 3, 'Handle', 'Handle', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '3f07ec49-12b2-4875-aaf3-4fa8434d4e9d') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3f07ec49-12b2-4875-aaf3-4fa8434d4e9d', 'AD5A0FB1-1144-408A-A0E8-3F300BC786AC', 4, 'Phone', 'Phone', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'fcb5f25d-ff42-4974-bdbf-51d2b11e72cb') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('fcb5f25d-ff42-4974-bdbf-51d2b11e72cb', 'BA933D11-CE9F-4F78-863F-8C73443DF808', 1, 'Cancelled', 'Cancelled', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '1c5136d1-112c-4651-a167-942583ebd13e') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1c5136d1-112c-4651-a167-942583ebd13e', 'BA933D11-CE9F-4F78-863F-8C73443DF808', 2, 'Completed', 'Completed', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '90a1362f-d2a9-44e0-a6da-aed6cde885f8') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('90a1362f-d2a9-44e0-a6da-aed6cde885f8', 'BA933D11-CE9F-4F78-863F-8C73443DF808', 3, 'Failed', 'Failed', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '4fcd310a-bd97-48b4-8d97-8d01ac772037') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('4fcd310a-bd97-48b4-8d97-8d01ac772037', 'BA933D11-CE9F-4F78-863F-8C73443DF808', 4, 'Running', 'Running', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '890b8ebb-6c06-46a1-a107-db0acf6e8d18') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('890b8ebb-6c06-46a1-a107-db0acf6e8d18', '1B3E1546-1CE5-417F-BF91-E64D591079ED', 1, 'Backfill', 'Backfill', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '92e464e1-440d-45f1-8e6c-5186a2ca3441') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('92e464e1-440d-45f1-8e6c-5186a2ca3441', '1B3E1546-1CE5-417F-BF91-E64D591079ED', 2, 'Manual', 'Manual', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '42560280-9d99-46b7-8900-754df07d9112') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('42560280-9d99-46b7-8900-754df07d9112', '1B3E1546-1CE5-417F-BF91-E64D591079ED', 3, 'Scheduled', 'Scheduled', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '9b6315cb-4e56-4c2d-93bf-1fc09ae49ad2') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('9b6315cb-4e56-4c2d-93bf-1fc09ae49ad2', '1B3E1546-1CE5-417F-BF91-E64D591079ED', 4, 'Webhook', 'Webhook', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'ce1dc7c4-a826-4449-97c8-47edcd0b504d') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ce1dc7c4-a826-4449-97c8-47edcd0b504d', '0078772B-133B-45CD-B584-0D96CBF51A88', 1, 'Duplicate', 'Duplicate', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'a39c03f5-c710-4932-affe-7b5ee5b530fd') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a39c03f5-c710-4932-affe-7b5ee5b530fd', '0078772B-133B-45CD-B584-0D96CBF51A88', 2, 'Excluded', 'Excluded', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'a25ceea6-43d8-47c2-9fb1-e12b230f9fec') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a25ceea6-43d8-47c2-9fb1-e12b230f9fec', '0078772B-133B-45CD-B584-0D96CBF51A88', 3, 'Failed', 'Failed', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'a7d50b65-25fb-47cf-8ac6-64aa1057f8c0') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a7d50b65-25fb-47cf-8ac6-64aa1057f8c0', '0078772B-133B-45CD-B584-0D96CBF51A88', 4, 'Included', 'Included', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'dd50c232-862e-49d3-84b6-2926039d9ad3') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dd50c232-862e-49d3-84b6-2926039d9ad3', '0078772B-133B-45CD-B584-0D96CBF51A88', 5, 'WouldExclude', 'WouldExclude', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'd72fbcac-6439-4277-aa15-2cf7db8df547') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d72fbcac-6439-4277-aa15-2cf7db8df547', '0078772B-133B-45CD-B584-0D96CBF51A88', 6, 'WouldInclude', 'WouldInclude', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '0bc3676c-d8e2-4fc7-8897-ad9b288a0f6d') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('0bc3676c-d8e2-4fc7-8897-ad9b288a0f6d', 'FD76A168-2AF9-462D-B284-549AB7CCED6F', 1, 'Abort', 'Abort', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'ef9ada9c-bad3-46dc-948e-2a2cb5575477') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ef9ada9c-bad3-46dc-948e-2a2cb5575477', 'FD76A168-2AF9-462D-B284-549AB7CCED6F', 2, 'Skip', 'Skip', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'a6d8c080-28cf-49e7-8419-1df6cfdb571a') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a6d8c080-28cf-49e7-8419-1df6cfdb571a', '1E88DA7C-C64B-4D7A-B218-804A9AEEA2FA', 1, 'FullEncrypted', 'FullEncrypted', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'aca33bb4-76e5-4054-aa9d-23393c36efe5') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('aca33bb4-76e5-4054-aa9d-23393c36efe5', '1E88DA7C-C64B-4D7A-B218-804A9AEEA2FA', 2, 'None', 'None', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '1f650d73-be6b-4379-9a3c-d9a7dc496182') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1f650d73-be6b-4379-9a3c-d9a7dc496182', '1E88DA7C-C64B-4D7A-B218-804A9AEEA2FA', 3, 'SubjectEncrypted', 'SubjectEncrypted', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'b30788bf-f564-42d7-a9f5-8355f79f9a3a') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b30788bf-f564-42d7-a9f5-8355f79f9a3a', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 1, 'AllExternal', 'AllExternal', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'f064dfd9-bf58-4a37-87aa-36c7e74ba0ed') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f064dfd9-bf58-4a37-87aa-36c7e74ba0ed', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 2, 'AllInternal', 'AllInternal', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '844d7163-57ba-4f54-aaaa-14f0b7d7d3fc') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('844d7163-57ba-4f54-aaaa-14f0b7d7d3fc', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 3, 'Any', 'Any', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = '7e50f5e5-b5f6-44f9-a071-ff55564d0032') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('7e50f5e5-b5f6-44f9-a071-ff55564d0032', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 4, 'HasExternal', 'HasExternal', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'c5c5d108-3bce-4841-a467-bd0c03aa418e') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c5c5d108-3bce-4841-a467-bd0c03aa418e', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 5, 'HasInternal', 'HasInternal', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityFieldValue" WHERE "ID" = 'f19c30ef-9e98-4f4a-8e54-2210ab9984ab') THEN
    INSERT INTO "__mj"."EntityFieldValue" ("ID", "EntityFieldID", "Sequence", "Value", "Code", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('f19c30ef-9e98-4f4a-8e54-2210ab9984ab', 'AE0A8EB2-3130-4CBF-98FA-CA3C3676795B', 6, 'Mixed', 'Mixed', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '821a47b0-e690-4474-aed9-1e70bd1702ae') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('821a47b0-e690-4474-aed9-1e70bd1702ae', '72E55425-8822-4E70-A075-116219CA5A5D', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'ActivityID', 'One To Many', TRUE, TRUE, 4, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '1fec4588-519e-42cf-be19-67ca38ee5a70') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1fec4588-519e-42cf-be19-67ca38ee5a70', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'ActivitySyncExclusionID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '886131d1-502e-4c18-9dc1-76adf339f530') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('886131d1-502e-4c18-9dc1-76adf339f530', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'ActivitySyncProviderTypeID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '40ef7fd6-5a93-4888-9ae7-ed5ecfce65a0') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('40ef7fd6-5a93-4888-9ae7-ed5ecfce65a0', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ActivitySyncProviderTypeID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '37a0cf73-58af-48d4-a14e-39f981f1eb8f') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('37a0cf73-58af-48d4-a14e-39f981f1eb8f', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'ActivitySyncProviderTypeID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'c635ab08-b8fc-424a-a2af-1e16b38439e9') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c635ab08-b8fc-424a-a2af-1e16b38439e9', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449', 'ActivitySyncConnectionID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'b719e155-0210-4961-8791-1483fb940527') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b719e155-0210-4961-8791-1483fb940527', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1', 'ActivitySyncConnectionID', 'One To Many', TRUE, TRUE, 4, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '88704d93-dc17-4c52-8865-d0d6236b23ed') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('88704d93-dc17-4c52-8865-d0d6236b23ed', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'ActivitySyncConnectionID', 'One To Many', TRUE, TRUE, 5, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '3773ae43-a556-4df7-9d3e-b56dea6756b0') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3773ae43-a556-4df7-9d3e-b56dea6756b0', '28248F34-2837-EF11-86D4-6045BDEE16E6', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'StorageProviderID', 'One To Many', TRUE, TRUE, 6, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '1ce6d16a-a447-4d17-a434-9b2e5750fadd') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1ce6d16a-a447-4d17-a434-9b2e5750fadd', '28248F34-2837-EF11-86D4-6045BDEE16E6', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'DefaultStorageProviderID', 'One To Many', TRUE, TRUE, 7, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '5fb3fdd8-3dcd-4c7c-b865-39bb874defa0') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5fb3fdd8-3dcd-4c7c-b865-39bb874defa0', '854DB803-34D4-46CD-8B8D-712974AE592F', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'EncryptionKeyID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'e7dfa7ca-fd8c-4621-adc7-93bedf3ff0f3') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('e7dfa7ca-fd8c-4621-adc7-93bedf3ff0f3', '854DB803-34D4-46CD-8B8D-712974AE592F', 'C22591BB-B33A-439C-9567-5494A7B71D8A', 'EncryptionKeyID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'd3838578-45b5-4f6c-9c12-63b47e8e761e') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d3838578-45b5-4f6c-9c12-63b47e8e761e', '854DB803-34D4-46CD-8B8D-712974AE592F', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75', 'DefaultEncryptionKeyID', 'One To Many', TRUE, TRUE, 4, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'd277b718-0a26-4828-b741-d2298ee52f72') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d277b718-0a26-4828-b741-d2298ee52f72', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'ActivitySyncRunID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '3099ec33-190e-480b-b5ee-54125e8b3249') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3099ec33-190e-480b-b5ee-54125e8b3249', '7ED9F26E-B01D-472A-87C9-B163287F80B4', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0', 'ActivitySyncRuleSetID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '3ab4bc5f-59ee-47d0-8574-de643ef6bd88') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('3ab4bc5f-59ee-47d0-8574-de643ef6bd88', '7ED9F26E-B01D-472A-87C9-B163287F80B4', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'ActivitySyncRuleSetID', 'One To Many', TRUE, TRUE, 2, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '45cbf900-c66f-4edf-b103-c758b411d8b0') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('45cbf900-c66f-4edf-b103-c758b411d8b0', '7ED9F26E-B01D-472A-87C9-B163287F80B4', '21B78371-132C-4507-AED8-D44E366468F2', 'ActivitySyncRuleSetID', 'One To Many', TRUE, TRUE, 3, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = 'a9714372-a5a1-4477-bb5e-a1f5235c4088') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('a9714372-a5a1-4477-bb5e-a1f5235c4088', '21B78371-132C-4507-AED8-D44E366468F2', 'AC16B066-9460-44F5-B027-3FD397E61F34', 'ActivitySyncRuleID', 'One To Many', TRUE, TRUE, 1, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityRelationship" WHERE "ID" = '28baf494-3ee7-4a6f-a388-6cfbc9bc4af2') THEN
    INSERT INTO "__mj"."EntityRelationship" ("ID", "EntityID", "RelatedEntityID", "RelatedEntityJoinField", "Type", "BundleInAPI", "DisplayInForm", "Sequence", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('28baf494-3ee7-4a6f-a388-6cfbc9bc4af2', '7A94ADA9-7880-4FAE-97D8-DB0E934C3F5F', '556381BF-9ACE-4A69-85BB-22EAE1856C88', 'PersonID', 'One To Many', TRUE, TRUE, 29, NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '6321804a-a19f-44d7-828b-5d6f68b2a633' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'ActivitySyncConnection')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('6321804a-a19f-44d7-828b-5d6f68b2a633', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 8, 'ActivitySyncConnection', 'Activity Sync Connection', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '36a25924-2dbb-4082-9c26-ed805b9bddce' OR ("EntityID" = 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' AND "Name" = 'ActivitySyncRuleSet')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('36a25924-2dbb-4082-9c26-ed805b9bddce', 'D2A4DA75-FCCD-4196-B6EB-0C15B28C95B0' /* Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets */, 9, 'ActivitySyncRuleSet', 'Activity Sync Rule Set', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '1e3b2d01-0bb3-4546-901a-b314226dea2a' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'ActivitySyncRuleSet')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('1e3b2d01-0bb3-4546-901a-b314226dea2a', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 12, 'ActivitySyncRuleSet', 'Activity Sync Rule Set', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b61dd372-ede6-4b46-80fc-bcd0bce3714f' OR ("EntityID" = '556381BF-9ACE-4A69-85BB-22EAE1856C88' AND "Name" = 'Person')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b61dd372-ede6-4b46-80fc-bcd0bce3714f', '556381BF-9ACE-4A69-85BB-22EAE1856C88' /* Entity: MJ_BizApps_Common: Activity Sync Exclusions */, 13, 'Person', 'Person', NULL, 'nvarchar', 402, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'ae2c135e-282f-485c-947b-396cc6e36548' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultEncryptionKey')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('ae2c135e-282f-485c-947b-396cc6e36548', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 18, 'DefaultEncryptionKey', 'Default Encryption Key', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '51369d06-bcee-4156-93bb-e8c09bf0d7f1' OR ("EntityID" = 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' AND "Name" = 'DefaultStorageProvider')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('51369d06-bcee-4156-93bb-e8c09bf0d7f1', 'AD8B1485-8BE1-4E5C-8EFB-3B4FEA363F75' /* Entity: MJ_BizApps_Common: Activity Sync Provider Types */, 19, 'DefaultStorageProvider', 'Default Storage Provider', NULL, 'nvarchar', 100, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '33f6dc61-4a5b-4367-87d9-4b50fd89f1f3' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'ActivitySyncRule')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('33f6dc61-4a5b-4367-87d9-4b50fd89f1f3', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 18, 'ActivitySyncRule', 'Activity Sync Rule', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '5bf4cf4b-b9e3-4237-8d0c-eea4df89cad4' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'Activity')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('5bf4cf4b-b9e3-4237-8d0c-eea4df89cad4', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 19, 'Activity', 'Activity', NULL, 'nvarchar', 1000, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '49c089a3-71f3-46a2-8182-e3a351b60a8c' OR ("EntityID" = 'AC16B066-9460-44F5-B027-3FD397E61F34' AND "Name" = 'EncryptionKey')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('49c089a3-71f3-46a2-8182-e3a351b60a8c', 'AC16B066-9460-44F5-B027-3FD397E61F34' /* Entity: MJ_BizApps_Common: Activity Sync Run Details */, 20, 'EncryptionKey', 'Encryption Key', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '8b8e6e5a-015d-4f82-8b01-36d0e20e6072' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'ActivitySyncProviderType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('8b8e6e5a-015d-4f82-8b01-36d0e20e6072', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 22, 'ActivitySyncProviderType', 'Activity Sync Provider Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'd7b744c6-6756-4f40-b9ae-32debe51322b' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'EncryptionKey')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('d7b744c6-6756-4f40-b9ae-32debe51322b', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 23, 'EncryptionKey', 'Encryption Key', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'df8219d5-e2b4-4460-97bd-25e6efc8002b' OR ("EntityID" = 'C22591BB-B33A-439C-9567-5494A7B71D8A' AND "Name" = 'StorageProvider')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('df8219d5-e2b4-4460-97bd-25e6efc8002b', 'C22591BB-B33A-439C-9567-5494A7B71D8A' /* Entity: MJ_BizApps_Common: Activity Sync Connections */, 24, 'StorageProvider', 'Storage Provider', NULL, 'nvarchar', 100, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'c270fa0d-d8ca-4a7e-9441-fa3bcdc7eaaf' OR ("EntityID" = 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' AND "Name" = 'ActivitySyncConnection')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('c270fa0d-d8ca-4a7e-9441-fa3bcdc7eaaf', 'ECF19741-CBA6-4DB7-95A3-85FA37BEC2F1' /* Entity: MJ_BizApps_Common: Activity Sync Runs */, 19, 'ActivitySyncConnection', 'Activity Sync Connection', NULL, 'nvarchar', 400, 0, 0, FALSE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'dd283888-a644-4070-ac78-fc167b2d0a7c' OR ("EntityID" = '7ED9F26E-B01D-472A-87C9-B163287F80B4' AND "Name" = 'ActivitySyncProviderType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('dd283888-a644-4070-ac78-fc167b2d0a7c', '7ED9F26E-B01D-472A-87C9-B163287F80B4' /* Entity: MJ_BizApps_Common: Activity Sync Rule Sets */, 11, 'ActivitySyncProviderType', 'Activity Sync Provider Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '29a07a5e-2f5a-40de-87cf-6c89368ab7d7' OR ("EntityID" = '21B78371-132C-4507-AED8-D44E366468F2' AND "Name" = 'ActivitySyncRuleSet')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('29a07a5e-2f5a-40de-87cf-6c89368ab7d7', '21B78371-132C-4507-AED8-D44E366468F2' /* Entity: MJ_BizApps_Common: Activity Sync Rules */, 20, 'ActivitySyncRuleSet', 'Activity Sync Rule Set', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Sequence" < 100000) THEN
    UPDATE "__mj"."EntityField" SET "Sequence" = "Sequence" + 100000 WHERE "EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Sequence" < 100000;
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = '24fc40b3-8cd9-4c23-9202-87b0b63b3b15' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'ActivitySyncConnection')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('24fc40b3-8cd9-4c23-9202-87b0b63b3b15', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 15, 'ActivitySyncConnection', 'Activity Sync Connection', NULL, 'nvarchar', 400, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM "__mj"."EntityField" WHERE "ID" = 'b90d18ef-6655-47ba-a664-0a9ac97cd44f' OR ("EntityID" = 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' AND "Name" = 'ActivitySyncProviderType')) THEN
    INSERT INTO "__mj"."EntityField" ("ID", "EntityID", "Sequence", "Name", "DisplayName", "Description", "Type", "Length", "Precision", "Scale", "AllowsNull", "DefaultValue", "AutoIncrement", "AllowUpdateAPI", "IsVirtual", "IsComputed", "RelatedEntityID", "RelatedEntityFieldName", "IsNameField", "IncludeInUserSearchAPI", "IncludeRelatedEntityNameFieldInBaseView", "DefaultInView", "IsPrimaryKey", "IsUnique", "RelatedEntityDisplayType", "__mj_CreatedAt", "__mj_UpdatedAt") VALUES ('b90d18ef-6655-47ba-a664-0a9ac97cd44f', 'C7E5ECE1-F347-4BC9-AC53-E2F33577B449' /* Entity: MJ_BizApps_Common: Activity Sync Extensions */, 16, 'ActivitySyncProviderType', 'Activity Sync Provider Type', NULL, 'nvarchar', 200, 0, 0, TRUE, NULL, FALSE, FALSE, TRUE, FALSE, NULL, NULL, FALSE, FALSE, FALSE, FALSE, FALSE, FALSE, 'Search', NOW(), NOW());
  END IF;
END $$;

-- ===================== CodeGen (native PG, baked) =====================

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_rule_set_activity_syn"
    ON "__mj_bizappscommon"."ActivitySyncConnectionRuleSet" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_rule_set_activity_syn"
    ON "__mj_bizappscommon"."ActivitySyncConnectionRuleSet" ("ActivitySyncRuleSetID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: vwActivitySyncConnectionRuleSets
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Connection Rule Sets
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncConnectionRuleSet
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."Name" AS "ActivitySyncRuleSet"
FROM
    "__mj_bizappscommon"."ActivitySyncConnectionRuleSet" AS a
INNER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
INNER JOIN
    "__mj_bizappscommon"."ActivitySyncRuleSet" AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    "a"."ActivitySyncRuleSetID" = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncConnectionRuleSets'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncConnectionRuleSets'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spCreateActivitySyncConnectionRuleSet
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncConnectionRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnectionRuleSet"(
    p_id UUID DEFAULT NULL,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncConnectionRuleSet"
        (
            "ID",
            "ActivitySyncConnectionID",
                "ActivitySyncRuleSetID",
                "Sequence",
                "IsEnabled"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncconnectionid,
                p_activitysyncrulesetid,
                COALESCE(p_sequence, 0),
                COALESCE(p_isenabled, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnectionRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnectionRuleSet" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spUpdateActivitySyncConnectionRuleSet
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncConnectionRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnectionRuleSet"(
    p_id UUID,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncConnectionRuleSet"
    SET
        "ActivitySyncConnectionID" = COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID"),
        "ActivitySyncRuleSetID" = COALESCE(p_activitysyncrulesetid, "ActivitySyncRuleSetID"),
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncConnectionRuleSets"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnectionRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnectionRuleSet" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncConnectionRuleSet table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_connection_rule_set"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_connection_rule_set" ON "__mj_bizappscommon"."ActivitySyncConnectionRuleSet";

CREATE TRIGGER "trg_update_activity_sync_connection_rule_set"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncConnectionRuleSet"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_connection_rule_set"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connection Rule Sets
-- Item: spDeleteActivitySyncConnectionRuleSet
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncConnectionRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncConnectionRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnectionRuleSet"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncConnectionRuleSet"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnectionRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnectionRuleSet" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_activity_sync_provide"
    ON "__mj_bizappscommon"."ActivitySyncConnection" ("ActivitySyncProviderTypeID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_encryption_key_id"
    ON "__mj_bizappscommon"."ActivitySyncConnection" ("EncryptionKeyID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_storage_provider_id"
    ON "__mj_bizappscommon"."ActivitySyncConnection" ("StorageProviderID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_connection_owner_user_id"
    ON "__mj_bizappscommon"."ActivitySyncConnection" ("OwnerUserID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: vwActivitySyncConnections
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Connections
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncConnection
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncConnections"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."Name" AS "ActivitySyncProviderType",
    MJEncryptionKey_EncryptionKeyID."Name" AS "EncryptionKey",
    MJFileStorageProvider_StorageProviderID."Name" AS "StorageProvider",
    MJUser_OwnerUserID."Name" AS "OwnerUser"
FROM
    "__mj_bizappscommon"."ActivitySyncConnection" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncProviderType" AS mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID
  ON
    "a"."ActivitySyncProviderTypeID" = mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."ID"
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_EncryptionKeyID
  ON
    "a"."EncryptionKeyID" = MJEncryptionKey_EncryptionKeyID."ID"
LEFT OUTER JOIN
    "__mj"."FileStorageProvider" AS MJFileStorageProvider_StorageProviderID
  ON
    "a"."StorageProviderID" = MJFileStorageProvider_StorageProviderID."ID"
INNER JOIN
    "__mj"."User" AS MJUser_OwnerUserID
  ON
    "a"."OwnerUserID" = MJUser_OwnerUserID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncConnections'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncConnections'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncConnections" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnections" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnections" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncConnections" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spCreateActivitySyncConnection
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncConnection
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncConnection'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnection"(
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_startat_clear boolean DEFAULT false,
    p_startat TIMESTAMPTZ DEFAULT NULL,
    p_endat_clear boolean DEFAULT false,
    p_endat TIMESTAMPTZ DEFAULT NULL,
    p_skippedcontentpolicy_clear boolean DEFAULT false,
    p_skippedcontentpolicy varchar(20) DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL,
    p_storageproviderid_clear boolean DEFAULT false,
    p_storageproviderid UUID DEFAULT NULL,
    p_maxattachmentbytes_clear boolean DEFAULT false,
    p_maxattachmentbytes bigint DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_provider varchar(40) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_owneruserid UUID DEFAULT NULL,
    p_credentialsref_clear boolean DEFAULT false,
    p_credentialsref varchar(200) DEFAULT NULL,
    p_mailbox_clear boolean DEFAULT false,
    p_mailbox varchar(320) DEFAULT NULL,
    p_lastsyncat_clear boolean DEFAULT false,
    p_lastsyncat TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror TEXT DEFAULT NULL,
    p_settings_clear boolean DEFAULT false,
    p_settings TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncConnections" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncConnection"
        (
            "ID",
            "ActivitySyncProviderTypeID",
                "StartAt",
                "EndAt",
                "SkippedContentPolicy",
                "EncryptionKeyID",
                "StorageProviderID",
                "MaxAttachmentBytes",
                "Name",
                "Provider",
                "Status",
                "Direction",
                "OwnerUserID",
                "CredentialsRef",
                "Mailbox",
                "LastSyncAt",
                "LastError",
                "Settings"
        )
    VALUES
        (
            v_new_id,
            CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, NULL) END,
                CASE WHEN p_startat_clear = true THEN NULL ELSE COALESCE(p_startat, NULL) END,
                CASE WHEN p_endat_clear = true THEN NULL ELSE COALESCE(p_endat, NULL) END,
                CASE WHEN p_skippedcontentpolicy_clear = true THEN NULL ELSE COALESCE(p_skippedcontentpolicy, NULL) END,
                CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, NULL) END,
                CASE WHEN p_storageproviderid_clear = true THEN NULL ELSE COALESCE(p_storageproviderid, NULL) END,
                CASE WHEN p_maxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_maxattachmentbytes, NULL) END,
                p_name,
                p_provider,
                COALESCE(p_status, 'Active'),
                COALESCE(p_direction, 'Inbound'),
                p_owneruserid,
                CASE WHEN p_credentialsref_clear = true THEN NULL ELSE COALESCE(p_credentialsref, NULL) END,
                CASE WHEN p_mailbox_clear = true THEN NULL ELSE COALESCE(p_mailbox, NULL) END,
                CASE WHEN p_lastsyncat_clear = true THEN NULL ELSE COALESCE(p_lastsyncat, NULL) END,
                CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, NULL) END,
                CASE WHEN p_settings_clear = true THEN NULL ELSE COALESCE(p_settings, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncConnections"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnection" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncConnection" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spUpdateActivitySyncConnection
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncConnection
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncConnection'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnection"(
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_startat_clear boolean DEFAULT false,
    p_startat TIMESTAMPTZ DEFAULT NULL,
    p_endat_clear boolean DEFAULT false,
    p_endat TIMESTAMPTZ DEFAULT NULL,
    p_skippedcontentpolicy_clear boolean DEFAULT false,
    p_skippedcontentpolicy varchar(20) DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL,
    p_storageproviderid_clear boolean DEFAULT false,
    p_storageproviderid UUID DEFAULT NULL,
    p_maxattachmentbytes_clear boolean DEFAULT false,
    p_maxattachmentbytes bigint DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_provider varchar(40) DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_direction varchar(20) DEFAULT NULL,
    p_owneruserid UUID DEFAULT NULL,
    p_credentialsref_clear boolean DEFAULT false,
    p_credentialsref varchar(200) DEFAULT NULL,
    p_mailbox_clear boolean DEFAULT false,
    p_mailbox varchar(320) DEFAULT NULL,
    p_lastsyncat_clear boolean DEFAULT false,
    p_lastsyncat TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror TEXT DEFAULT NULL,
    p_settings_clear boolean DEFAULT false,
    p_settings TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncConnections" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncConnection"
    SET
        "ActivitySyncProviderTypeID" = CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, "ActivitySyncProviderTypeID") END,
        "StartAt" = CASE WHEN p_startat_clear = true THEN NULL ELSE COALESCE(p_startat, "StartAt") END,
        "EndAt" = CASE WHEN p_endat_clear = true THEN NULL ELSE COALESCE(p_endat, "EndAt") END,
        "SkippedContentPolicy" = CASE WHEN p_skippedcontentpolicy_clear = true THEN NULL ELSE COALESCE(p_skippedcontentpolicy, "SkippedContentPolicy") END,
        "EncryptionKeyID" = CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, "EncryptionKeyID") END,
        "StorageProviderID" = CASE WHEN p_storageproviderid_clear = true THEN NULL ELSE COALESCE(p_storageproviderid, "StorageProviderID") END,
        "MaxAttachmentBytes" = CASE WHEN p_maxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_maxattachmentbytes, "MaxAttachmentBytes") END,
        "Name" = COALESCE(p_name, "Name"),
        "Provider" = COALESCE(p_provider, "Provider"),
        "Status" = COALESCE(p_status, "Status"),
        "Direction" = COALESCE(p_direction, "Direction"),
        "OwnerUserID" = COALESCE(p_owneruserid, "OwnerUserID"),
        "CredentialsRef" = CASE WHEN p_credentialsref_clear = true THEN NULL ELSE COALESCE(p_credentialsref, "CredentialsRef") END,
        "Mailbox" = CASE WHEN p_mailbox_clear = true THEN NULL ELSE COALESCE(p_mailbox, "Mailbox") END,
        "LastSyncAt" = CASE WHEN p_lastsyncat_clear = true THEN NULL ELSE COALESCE(p_lastsyncat, "LastSyncAt") END,
        "LastError" = CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, "LastError") END,
        "Settings" = CASE WHEN p_settings_clear = true THEN NULL ELSE COALESCE(p_settings, "Settings") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncConnections"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnection" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncConnection" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncConnection table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_connection"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_connection" ON "__mj_bizappscommon"."ActivitySyncConnection";

CREATE TRIGGER "trg_update_activity_sync_connection"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncConnection"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_connection"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Connections
-- Item: spDeleteActivitySyncConnection
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncConnection
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncConnection'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnection"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncConnection"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnection" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncConnection" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_exclusion_activity_sync_rule_set"
    ON "__mj_bizappscommon"."ActivitySyncExclusion" ("ActivitySyncRuleSetID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_exclusion_person_id"
    ON "__mj_bizappscommon"."ActivitySyncExclusion" ("PersonID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: vwActivitySyncExclusions
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Exclusions
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncExclusion
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncExclusions"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."Name" AS "ActivitySyncRuleSet",
    mjBizAppsCommonPerson_PersonID."DisplayName" AS "Person"
FROM
    "__mj_bizappscommon"."ActivitySyncExclusion" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncRuleSet" AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    "a"."ActivitySyncRuleSetID" = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."Person" AS mjBizAppsCommonPerson_PersonID
  ON
    "a"."PersonID" = mjBizAppsCommonPerson_PersonID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncExclusions'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncExclusions'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncExclusions" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExclusions" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExclusions" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExclusions" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spCreateActivitySyncExclusion
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncExclusion
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncExclusion'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExclusion"(
    p_id UUID DEFAULT NULL,
    p_activitysyncrulesetid_clear boolean DEFAULT false,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_identitykind varchar(20) DEFAULT NULL,
    p_identityvalue varchar(320) DEFAULT NULL,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_effectivefrom_clear boolean DEFAULT false,
    p_effectivefrom TIMESTAMPTZ DEFAULT NULL,
    p_effectiveto_clear boolean DEFAULT false,
    p_effectiveto TIMESTAMPTZ DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncExclusions" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncExclusion"
        (
            "ID",
            "ActivitySyncRuleSetID",
                "IdentityKind",
                "IdentityValue",
                "PersonID",
                "Reason",
                "EffectiveFrom",
                "EffectiveTo",
                "IsEnabled"
        )
    VALUES
        (
            v_new_id,
            CASE WHEN p_activitysyncrulesetid_clear = true THEN NULL ELSE COALESCE(p_activitysyncrulesetid, NULL) END,
                p_identitykind,
                p_identityvalue,
                CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, NULL) END,
                CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, NULL) END,
                CASE WHEN p_effectivefrom_clear = true THEN NULL ELSE COALESCE(p_effectivefrom, NULL) END,
                CASE WHEN p_effectiveto_clear = true THEN NULL ELSE COALESCE(p_effectiveto, NULL) END,
                COALESCE(p_isenabled, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncExclusions"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExclusion" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExclusion" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spUpdateActivitySyncExclusion
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncExclusion
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncExclusion'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExclusion"(
    p_id UUID,
    p_activitysyncrulesetid_clear boolean DEFAULT false,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_identitykind varchar(20) DEFAULT NULL,
    p_identityvalue varchar(320) DEFAULT NULL,
    p_personid_clear boolean DEFAULT false,
    p_personid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_effectivefrom_clear boolean DEFAULT false,
    p_effectivefrom TIMESTAMPTZ DEFAULT NULL,
    p_effectiveto_clear boolean DEFAULT false,
    p_effectiveto TIMESTAMPTZ DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncExclusions" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncExclusion"
    SET
        "ActivitySyncRuleSetID" = CASE WHEN p_activitysyncrulesetid_clear = true THEN NULL ELSE COALESCE(p_activitysyncrulesetid, "ActivitySyncRuleSetID") END,
        "IdentityKind" = COALESCE(p_identitykind, "IdentityKind"),
        "IdentityValue" = COALESCE(p_identityvalue, "IdentityValue"),
        "PersonID" = CASE WHEN p_personid_clear = true THEN NULL ELSE COALESCE(p_personid, "PersonID") END,
        "Reason" = CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, "Reason") END,
        "EffectiveFrom" = CASE WHEN p_effectivefrom_clear = true THEN NULL ELSE COALESCE(p_effectivefrom, "EffectiveFrom") END,
        "EffectiveTo" = CASE WHEN p_effectiveto_clear = true THEN NULL ELSE COALESCE(p_effectiveto, "EffectiveTo") END,
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncExclusions"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExclusion" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExclusion" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncExclusion table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_exclusion"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_exclusion" ON "__mj_bizappscommon"."ActivitySyncExclusion";

CREATE TRIGGER "trg_update_activity_sync_exclusion"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncExclusion"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_exclusion"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Exclusions
-- Item: spDeleteActivitySyncExclusion
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncExclusion
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncExclusion'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExclusion"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncExclusion"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExclusion" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExclusion" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_extension_activity_sync_connecti"
    ON "__mj_bizappscommon"."ActivitySyncExtension" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_extension_activity_sync_provider"
    ON "__mj_bizappscommon"."ActivitySyncExtension" ("ActivitySyncProviderTypeID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: vwActivitySyncExtensions
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Extensions
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncExtension
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncExtensions"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."Name" AS "ActivitySyncProviderType"
FROM
    "__mj_bizappscommon"."ActivitySyncExtension" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncProviderType" AS mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID
  ON
    "a"."ActivitySyncProviderTypeID" = mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncExtensions'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncExtensions'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncExtensions" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExtensions" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExtensions" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncExtensions" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spCreateActivitySyncExtension
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncExtension
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncExtension'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExtension"(
    p_id UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass varchar(200) DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_failurepolicy varchar(20) DEFAULT NULL,
    p_timeoutms int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_lastrunat_clear boolean DEFAULT false,
    p_lastrunat TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncExtensions" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncExtension"
        (
            "ID",
            "Name",
                "Description",
                "DriverClass",
                "ActivitySyncConnectionID",
                "ActivitySyncProviderTypeID",
                "Sequence",
                "FailurePolicy",
                "TimeoutMS",
                "IsEnabled",
                "LastRunAt",
                "LastError"
        )
    VALUES
        (
            v_new_id,
            p_name,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                p_driverclass,
                CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, NULL) END,
                CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, NULL) END,
                COALESCE(p_sequence, 0),
                COALESCE(p_failurepolicy, 'Skip'),
                COALESCE(p_timeoutms, 5000),
                COALESCE(p_isenabled, TRUE),
                CASE WHEN p_lastrunat_clear = true THEN NULL ELSE COALESCE(p_lastrunat, NULL) END,
                CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncExtensions"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExtension" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncExtension" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spUpdateActivitySyncExtension
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncExtension
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncExtension'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExtension"(
    p_id UUID,
    p_name varchar(200) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass varchar(200) DEFAULT NULL,
    p_activitysyncconnectionid_clear boolean DEFAULT false,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_failurepolicy varchar(20) DEFAULT NULL,
    p_timeoutms int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_lastrunat_clear boolean DEFAULT false,
    p_lastrunat TIMESTAMPTZ DEFAULT NULL,
    p_lasterror_clear boolean DEFAULT false,
    p_lasterror TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncExtensions" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncExtension"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "DriverClass" = COALESCE(p_driverclass, "DriverClass"),
        "ActivitySyncConnectionID" = CASE WHEN p_activitysyncconnectionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID") END,
        "ActivitySyncProviderTypeID" = CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, "ActivitySyncProviderTypeID") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "FailurePolicy" = COALESCE(p_failurepolicy, "FailurePolicy"),
        "TimeoutMS" = COALESCE(p_timeoutms, "TimeoutMS"),
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled"),
        "LastRunAt" = CASE WHEN p_lastrunat_clear = true THEN NULL ELSE COALESCE(p_lastrunat, "LastRunAt") END,
        "LastError" = CASE WHEN p_lasterror_clear = true THEN NULL ELSE COALESCE(p_lasterror, "LastError") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncExtensions"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExtension" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncExtension" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncExtension table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_extension"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_extension" ON "__mj_bizappscommon"."ActivitySyncExtension";

CREATE TRIGGER "trg_update_activity_sync_extension"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncExtension"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_extension"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Extensions
-- Item: spDeleteActivitySyncExtension
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncExtension
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncExtension'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExtension"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncExtension"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExtension" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncExtension" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_provider_type_default_encryption"
    ON "__mj_bizappscommon"."ActivitySyncProviderType" ("DefaultEncryptionKeyID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_provider_type_default_storage_pr"
    ON "__mj_bizappscommon"."ActivitySyncProviderType" ("DefaultStorageProviderID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: vwActivitySyncProviderTypes
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Provider Types
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncProviderType
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncProviderTypes"
AS
SELECT
    a.*,
    MJEncryptionKey_DefaultEncryptionKeyID."Name" AS "DefaultEncryptionKey",
    MJFileStorageProvider_DefaultStorageProviderID."Name" AS "DefaultStorageProvider"
FROM
    "__mj_bizappscommon"."ActivitySyncProviderType" AS a
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_DefaultEncryptionKeyID
  ON
    "a"."DefaultEncryptionKeyID" = MJEncryptionKey_DefaultEncryptionKeyID."ID"
LEFT OUTER JOIN
    "__mj"."FileStorageProvider" AS MJFileStorageProvider_DefaultStorageProviderID
  ON
    "a"."DefaultStorageProviderID" = MJFileStorageProvider_DefaultStorageProviderID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncProviderTypes'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncProviderTypes'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncProviderTypes" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncProviderTypes" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spCreateActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType"(
    p_id UUID DEFAULT NULL,
    p_code varchar(60) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_supportedkinds_clear boolean DEFAULT false,
    p_supportedkinds TEXT DEFAULT NULL,
    p_defaultqualificationpolicy varchar(20) DEFAULT NULL,
    p_defaultskippedcontentpolicy varchar(20) DEFAULT NULL,
    p_defaultencryptionkeyid_clear boolean DEFAULT false,
    p_defaultencryptionkeyid UUID DEFAULT NULL,
    p_defaultstorageproviderid_clear boolean DEFAULT false,
    p_defaultstorageproviderid UUID DEFAULT NULL,
    p_defaultmaxattachmentbytes_clear boolean DEFAULT false,
    p_defaultmaxattachmentbytes bigint DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncProviderTypes" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncProviderType"
        (
            "ID",
            "Code",
                "Name",
                "Description",
                "DriverClass",
                "IconClass",
                "SupportedKinds",
                "DefaultQualificationPolicy",
                "DefaultSkippedContentPolicy",
                "DefaultEncryptionKeyID",
                "DefaultStorageProviderID",
                "DefaultMaxAttachmentBytes",
                "Sequence",
                "IsSystem",
                "IsActive"
        )
    VALUES
        (
            v_new_id,
            p_code,
                p_name,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, NULL) END,
                CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, NULL) END,
                CASE WHEN p_supportedkinds_clear = true THEN NULL ELSE COALESCE(p_supportedkinds, NULL) END,
                COALESCE(p_defaultqualificationpolicy, 'Exclude'),
                COALESCE(p_defaultskippedcontentpolicy, 'None'),
                CASE WHEN p_defaultencryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_defaultencryptionkeyid, NULL) END,
                CASE WHEN p_defaultstorageproviderid_clear = true THEN NULL ELSE COALESCE(p_defaultstorageproviderid, NULL) END,
                CASE WHEN p_defaultmaxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_defaultmaxattachmentbytes, NULL) END,
                COALESCE(p_sequence, 0),
                COALESCE(p_issystem, FALSE),
                COALESCE(p_isactive, TRUE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncProviderTypes"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncProviderType" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spUpdateActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType"(
    p_id UUID,
    p_code varchar(60) DEFAULT NULL,
    p_name varchar(100) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_driverclass_clear boolean DEFAULT false,
    p_driverclass varchar(200) DEFAULT NULL,
    p_iconclass_clear boolean DEFAULT false,
    p_iconclass varchar(100) DEFAULT NULL,
    p_supportedkinds_clear boolean DEFAULT false,
    p_supportedkinds TEXT DEFAULT NULL,
    p_defaultqualificationpolicy varchar(20) DEFAULT NULL,
    p_defaultskippedcontentpolicy varchar(20) DEFAULT NULL,
    p_defaultencryptionkeyid_clear boolean DEFAULT false,
    p_defaultencryptionkeyid UUID DEFAULT NULL,
    p_defaultstorageproviderid_clear boolean DEFAULT false,
    p_defaultstorageproviderid UUID DEFAULT NULL,
    p_defaultmaxattachmentbytes_clear boolean DEFAULT false,
    p_defaultmaxattachmentbytes bigint DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL,
    p_isactive BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncProviderTypes" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncProviderType"
    SET
        "Code" = COALESCE(p_code, "Code"),
        "Name" = COALESCE(p_name, "Name"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "DriverClass" = CASE WHEN p_driverclass_clear = true THEN NULL ELSE COALESCE(p_driverclass, "DriverClass") END,
        "IconClass" = CASE WHEN p_iconclass_clear = true THEN NULL ELSE COALESCE(p_iconclass, "IconClass") END,
        "SupportedKinds" = CASE WHEN p_supportedkinds_clear = true THEN NULL ELSE COALESCE(p_supportedkinds, "SupportedKinds") END,
        "DefaultQualificationPolicy" = COALESCE(p_defaultqualificationpolicy, "DefaultQualificationPolicy"),
        "DefaultSkippedContentPolicy" = COALESCE(p_defaultskippedcontentpolicy, "DefaultSkippedContentPolicy"),
        "DefaultEncryptionKeyID" = CASE WHEN p_defaultencryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_defaultencryptionkeyid, "DefaultEncryptionKeyID") END,
        "DefaultStorageProviderID" = CASE WHEN p_defaultstorageproviderid_clear = true THEN NULL ELSE COALESCE(p_defaultstorageproviderid, "DefaultStorageProviderID") END,
        "DefaultMaxAttachmentBytes" = CASE WHEN p_defaultmaxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_defaultmaxattachmentbytes, "DefaultMaxAttachmentBytes") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "IsSystem" = COALESCE(p_issystem, "IsSystem"),
        "IsActive" = COALESCE(p_isactive, "IsActive")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncProviderTypes"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncProviderType" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncProviderType table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_provider_type"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_provider_type" ON "__mj_bizappscommon"."ActivitySyncProviderType";

CREATE TRIGGER "trg_update_activity_sync_provider_type"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncProviderType"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_provider_type"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Provider Types
-- Item: spDeleteActivitySyncProviderType
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncProviderType
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncProviderType'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncProviderType"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncProviderType" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_set_activity_sync_provider_"
    ON "__mj_bizappscommon"."ActivitySyncRuleSet" ("ActivitySyncProviderTypeID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: vwActivitySyncRuleSets
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Rule Sets
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRuleSet
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRuleSets"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."Name" AS "ActivitySyncProviderType"
FROM
    "__mj_bizappscommon"."ActivitySyncRuleSet" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncProviderType" AS mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID
  ON
    "a"."ActivitySyncProviderTypeID" = mjBizAppsCommonActivitySyncProviderType_ActivitySyncProviderTypeID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRuleSets'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRuleSets'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRuleSets" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuleSets" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuleSets" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuleSets" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: spCreateActivitySyncRuleSet
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRuleSet"(
    p_id UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_internaldomains_clear boolean DEFAULT false,
    p_internaldomains TEXT DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRuleSets" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRuleSet"
        (
            "ID",
            "Name",
                "Description",
                "ActivitySyncProviderTypeID",
                "InternalDomains",
                "Sequence",
                "IsEnabled",
                "IsSystem"
        )
    VALUES
        (
            v_new_id,
            p_name,
                CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, NULL) END,
                CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, NULL) END,
                CASE WHEN p_internaldomains_clear = true THEN NULL ELSE COALESCE(p_internaldomains, NULL) END,
                COALESCE(p_sequence, 0),
                COALESCE(p_isenabled, TRUE),
                COALESCE(p_issystem, FALSE)
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRuleSets"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRuleSet" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: spUpdateActivitySyncRuleSet
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRuleSet"(
    p_id UUID,
    p_name varchar(200) DEFAULT NULL,
    p_description_clear boolean DEFAULT false,
    p_description TEXT DEFAULT NULL,
    p_activitysyncprovidertypeid_clear boolean DEFAULT false,
    p_activitysyncprovidertypeid UUID DEFAULT NULL,
    p_internaldomains_clear boolean DEFAULT false,
    p_internaldomains TEXT DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_issystem BOOLEAN DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRuleSets" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRuleSet"
    SET
        "Name" = COALESCE(p_name, "Name"),
        "Description" = CASE WHEN p_description_clear = true THEN NULL ELSE COALESCE(p_description, "Description") END,
        "ActivitySyncProviderTypeID" = CASE WHEN p_activitysyncprovidertypeid_clear = true THEN NULL ELSE COALESCE(p_activitysyncprovidertypeid, "ActivitySyncProviderTypeID") END,
        "InternalDomains" = CASE WHEN p_internaldomains_clear = true THEN NULL ELSE COALESCE(p_internaldomains, "InternalDomains") END,
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled"),
        "IsSystem" = COALESCE(p_issystem, "IsSystem")
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRuleSets"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRuleSet" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRuleSet table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule_set"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_rule_set" ON "__mj_bizappscommon"."ActivitySyncRuleSet";

CREATE TRIGGER "trg_update_activity_sync_rule_set"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRuleSet"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule_set"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rule Sets
-- Item: spDeleteActivitySyncRuleSet
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRuleSet
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRuleSet'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRuleSet"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRuleSet"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRuleSet" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRuleSet" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_activity_sync_rule_set_id"
    ON "__mj_bizappscommon"."ActivitySyncRule" ("ActivitySyncRuleSetID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_activity_sync_connection_id"
    ON "__mj_bizappscommon"."ActivitySyncRule" ("ActivitySyncConnectionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_rule_activity_type_id"
    ON "__mj_bizappscommon"."ActivitySyncRule" ("ActivityTypeID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: vwActivitySyncRules
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Rules
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRule
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRules"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."Name" AS "ActivitySyncRuleSet",
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection",
    mjBizAppsCommonActivityType_ActivityTypeID."Name" AS "ActivityType"
FROM
    "__mj_bizappscommon"."ActivitySyncRule" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncRuleSet" AS mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID
  ON
    "a"."ActivitySyncRuleSetID" = mjBizAppsCommonActivitySyncRuleSet_ActivitySyncRuleSetID."ID"
INNER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivityType" AS mjBizAppsCommonActivityType_ActivityTypeID
  ON
    "a"."ActivityTypeID" = mjBizAppsCommonActivityType_ActivityTypeID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRules'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRules'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRules" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRules" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spCreateActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule"(
    p_activitysyncrulesetid_clear boolean DEFAULT false,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_participantscope_clear boolean DEFAULT false,
    p_participantscope varchar(30) DEFAULT NULL,
    p_maxattachmentbytes_clear boolean DEFAULT false,
    p_maxattachmentbytes bigint DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_action varchar(20) DEFAULT NULL,
    p_activitytypeid_clear boolean DEFAULT false,
    p_activitytypeid UUID DEFAULT NULL,
    p_direction_clear boolean DEFAULT false,
    p_direction varchar(20) DEFAULT NULL,
    p_datefrom_clear boolean DEFAULT false,
    p_datefrom TIMESTAMPTZ DEFAULT NULL,
    p_dateto_clear boolean DEFAULT false,
    p_dateto TIMESTAMPTZ DEFAULT NULL,
    p_includeattachments BOOLEAN DEFAULT NULL,
    p_filter_clear boolean DEFAULT false,
    p_filter TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRules" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRule"
        (
            "ID",
            "ActivitySyncRuleSetID",
                "ParticipantScope",
                "MaxAttachmentBytes",
                "ActivitySyncConnectionID",
                "Name",
                "IsEnabled",
                "Sequence",
                "Action",
                "ActivityTypeID",
                "Direction",
                "DateFrom",
                "DateTo",
                "IncludeAttachments",
                "Filter"
        )
    VALUES
        (
            v_new_id,
            CASE WHEN p_activitysyncrulesetid_clear = true THEN NULL ELSE COALESCE(p_activitysyncrulesetid, NULL) END,
                CASE WHEN p_participantscope_clear = true THEN NULL ELSE COALESCE(p_participantscope, NULL) END,
                CASE WHEN p_maxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_maxattachmentbytes, NULL) END,
                p_activitysyncconnectionid,
                p_name,
                COALESCE(p_isenabled, TRUE),
                COALESCE(p_sequence, 0),
                COALESCE(p_action, 'Include'),
                CASE WHEN p_activitytypeid_clear = true THEN NULL ELSE COALESCE(p_activitytypeid, NULL) END,
                CASE WHEN p_direction_clear = true THEN NULL ELSE COALESCE(p_direction, NULL) END,
                CASE WHEN p_datefrom_clear = true THEN NULL ELSE COALESCE(p_datefrom, NULL) END,
                CASE WHEN p_dateto_clear = true THEN NULL ELSE COALESCE(p_dateto, NULL) END,
                COALESCE(p_includeattachments, FALSE),
                CASE WHEN p_filter_clear = true THEN NULL ELSE COALESCE(p_filter, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRules"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRule" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spUpdateActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule"(
    p_activitysyncrulesetid_clear boolean DEFAULT false,
    p_activitysyncrulesetid UUID DEFAULT NULL,
    p_participantscope_clear boolean DEFAULT false,
    p_participantscope varchar(30) DEFAULT NULL,
    p_maxattachmentbytes_clear boolean DEFAULT false,
    p_maxattachmentbytes bigint DEFAULT NULL,
    p_id UUID DEFAULT NULL,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_name varchar(200) DEFAULT NULL,
    p_isenabled BOOLEAN DEFAULT NULL,
    p_sequence int DEFAULT NULL,
    p_action varchar(20) DEFAULT NULL,
    p_activitytypeid_clear boolean DEFAULT false,
    p_activitytypeid UUID DEFAULT NULL,
    p_direction_clear boolean DEFAULT false,
    p_direction varchar(20) DEFAULT NULL,
    p_datefrom_clear boolean DEFAULT false,
    p_datefrom TIMESTAMPTZ DEFAULT NULL,
    p_dateto_clear boolean DEFAULT false,
    p_dateto TIMESTAMPTZ DEFAULT NULL,
    p_includeattachments BOOLEAN DEFAULT NULL,
    p_filter_clear boolean DEFAULT false,
    p_filter TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRules" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRule"
    SET
        "ActivitySyncRuleSetID" = CASE WHEN p_activitysyncrulesetid_clear = true THEN NULL ELSE COALESCE(p_activitysyncrulesetid, "ActivitySyncRuleSetID") END,
        "ParticipantScope" = CASE WHEN p_participantscope_clear = true THEN NULL ELSE COALESCE(p_participantscope, "ParticipantScope") END,
        "MaxAttachmentBytes" = CASE WHEN p_maxattachmentbytes_clear = true THEN NULL ELSE COALESCE(p_maxattachmentbytes, "MaxAttachmentBytes") END,
        "ActivitySyncConnectionID" = COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID"),
        "Name" = COALESCE(p_name, "Name"),
        "IsEnabled" = COALESCE(p_isenabled, "IsEnabled"),
        "Sequence" = COALESCE(p_sequence, "Sequence"),
        "Action" = COALESCE(p_action, "Action"),
        "ActivityTypeID" = CASE WHEN p_activitytypeid_clear = true THEN NULL ELSE COALESCE(p_activitytypeid, "ActivityTypeID") END,
        "Direction" = CASE WHEN p_direction_clear = true THEN NULL ELSE COALESCE(p_direction, "Direction") END,
        "DateFrom" = CASE WHEN p_datefrom_clear = true THEN NULL ELSE COALESCE(p_datefrom, "DateFrom") END,
        "DateTo" = CASE WHEN p_dateto_clear = true THEN NULL ELSE COALESCE(p_dateto, "DateTo") END,
        "IncludeAttachments" = COALESCE(p_includeattachments, "IncludeAttachments"),
        "Filter" = CASE WHEN p_filter_clear = true THEN NULL ELSE COALESCE(p_filter, "Filter") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRules"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRule" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRule table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_rule" ON "__mj_bizappscommon"."ActivitySyncRule";

CREATE TRIGGER "trg_update_activity_sync_rule"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRule"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_rule"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Rules
-- Item: spDeleteActivitySyncRule
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRule
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRule'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRule"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRule" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_run_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRunID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_rule_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncRuleID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_sync_exclusi"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivitySyncExclusionID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_activity_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("ActivityID");

CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_detail_encryption_key_id"
    ON "__mj_bizappscommon"."ActivitySyncRunDetail" ("EncryptionKeyID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: vwActivitySyncRunDetails
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Run Details
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRunDetail
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRunDetails"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."Name" AS "ActivitySyncRule",
    MJEncryptionKey_EncryptionKeyID."Name" AS "EncryptionKey"
FROM
    "__mj_bizappscommon"."ActivitySyncRunDetail" AS a
LEFT OUTER JOIN
    "__mj_bizappscommon"."ActivitySyncRule" AS mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID
  ON
    "a"."ActivitySyncRuleID" = mjBizAppsCommonActivitySyncRule_ActivitySyncRuleID."ID"
LEFT OUTER JOIN
    "__mj"."EncryptionKey" AS MJEncryptionKey_EncryptionKeyID
  ON
    "a"."EncryptionKeyID" = MJEncryptionKey_EncryptionKeyID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRunDetails'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRunDetails'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRunDetails" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRunDetails" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spCreateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail"(
    p_id UUID DEFAULT NULL,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRunDetails" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRunDetail"
        (
            "ID",
            "ActivitySyncRunID",
                "ExternalID",
                "ExternalThreadID",
                "OccurredAt",
                "Decision",
                "DecidedByStage",
                "ActivitySyncRuleID",
                "ActivitySyncExclusionID",
                "Reason",
                "Confidence",
                "AIPromptRunID",
                "ActivityID",
                "CapturedContent",
                "EncryptionKeyID"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncrunid,
                p_externalid,
                CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, NULL) END,
                CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, NULL) END,
                p_decision,
                CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, NULL) END,
                CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, NULL) END,
                CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, NULL) END,
                CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, NULL) END,
                CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, NULL) END,
                CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, NULL) END,
                CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, NULL) END,
                CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, NULL) END,
                CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRunDetails"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRunDetail" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spUpdateActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail"(
    p_id UUID,
    p_activitysyncrunid UUID DEFAULT NULL,
    p_externalid varchar(400) DEFAULT NULL,
    p_externalthreadid_clear boolean DEFAULT false,
    p_externalthreadid varchar(400) DEFAULT NULL,
    p_occurredat_clear boolean DEFAULT false,
    p_occurredat TIMESTAMPTZ DEFAULT NULL,
    p_decision varchar(20) DEFAULT NULL,
    p_decidedbystage_clear boolean DEFAULT false,
    p_decidedbystage varchar(100) DEFAULT NULL,
    p_activitysyncruleid_clear boolean DEFAULT false,
    p_activitysyncruleid UUID DEFAULT NULL,
    p_activitysyncexclusionid_clear boolean DEFAULT false,
    p_activitysyncexclusionid UUID DEFAULT NULL,
    p_reason_clear boolean DEFAULT false,
    p_reason TEXT DEFAULT NULL,
    p_confidence_clear boolean DEFAULT false,
    p_confidence decimal(5, 4) DEFAULT NULL,
    p_aipromptrunid_clear boolean DEFAULT false,
    p_aipromptrunid UUID DEFAULT NULL,
    p_activityid_clear boolean DEFAULT false,
    p_activityid UUID DEFAULT NULL,
    p_capturedcontent_clear boolean DEFAULT false,
    p_capturedcontent TEXT DEFAULT NULL,
    p_encryptionkeyid_clear boolean DEFAULT false,
    p_encryptionkeyid UUID DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRunDetails" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRunDetail"
    SET
        "ActivitySyncRunID" = COALESCE(p_activitysyncrunid, "ActivitySyncRunID"),
        "ExternalID" = COALESCE(p_externalid, "ExternalID"),
        "ExternalThreadID" = CASE WHEN p_externalthreadid_clear = true THEN NULL ELSE COALESCE(p_externalthreadid, "ExternalThreadID") END,
        "OccurredAt" = CASE WHEN p_occurredat_clear = true THEN NULL ELSE COALESCE(p_occurredat, "OccurredAt") END,
        "Decision" = COALESCE(p_decision, "Decision"),
        "DecidedByStage" = CASE WHEN p_decidedbystage_clear = true THEN NULL ELSE COALESCE(p_decidedbystage, "DecidedByStage") END,
        "ActivitySyncRuleID" = CASE WHEN p_activitysyncruleid_clear = true THEN NULL ELSE COALESCE(p_activitysyncruleid, "ActivitySyncRuleID") END,
        "ActivitySyncExclusionID" = CASE WHEN p_activitysyncexclusionid_clear = true THEN NULL ELSE COALESCE(p_activitysyncexclusionid, "ActivitySyncExclusionID") END,
        "Reason" = CASE WHEN p_reason_clear = true THEN NULL ELSE COALESCE(p_reason, "Reason") END,
        "Confidence" = CASE WHEN p_confidence_clear = true THEN NULL ELSE COALESCE(p_confidence, "Confidence") END,
        "AIPromptRunID" = CASE WHEN p_aipromptrunid_clear = true THEN NULL ELSE COALESCE(p_aipromptrunid, "AIPromptRunID") END,
        "ActivityID" = CASE WHEN p_activityid_clear = true THEN NULL ELSE COALESCE(p_activityid, "ActivityID") END,
        "CapturedContent" = CASE WHEN p_capturedcontent_clear = true THEN NULL ELSE COALESCE(p_capturedcontent, "CapturedContent") END,
        "EncryptionKeyID" = CASE WHEN p_encryptionkeyid_clear = true THEN NULL ELSE COALESCE(p_encryptionkeyid, "EncryptionKeyID") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRunDetails"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRunDetail" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRunDetail table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_run_detail" ON "__mj_bizappscommon"."ActivitySyncRunDetail";

CREATE TRIGGER "trg_update_activity_sync_run_detail"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRunDetail"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run_detail"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Run Details
-- Item: spDeleteActivitySyncRunDetail
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRunDetail
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRunDetail'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRunDetail"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRunDetail" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: Index for Foreign Keys
-- ============================================================
CREATE INDEX IF NOT EXISTS "idx_auto_mj_fkey_activity_sync_run_activity_sync_connection_id"
    ON "__mj_bizappscommon"."ActivitySyncRun" ("ActivitySyncConnectionID");

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: vwActivitySyncRuns
-- ============================================================

------------------------------------------------------------
----- BASE VIEW FOR ENTITY:      MJ_BizApps_Common: Activity Sync Runs
-----               SCHEMA:      __mj_bizappscommon
-----               BASE TABLE:  ActivitySyncRun
-----               PRIMARY KEY: ID
------------------------------------------------------------
DO $vw_regen$
DECLARE
  vsql CONSTANT TEXT := $vsql$CREATE OR REPLACE VIEW "__mj_bizappscommon"."vwActivitySyncRuns"
AS
SELECT
    a.*,
    mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."Name" AS "ActivitySyncConnection"
FROM
    "__mj_bizappscommon"."ActivitySyncRun" AS a
INNER JOIN
    "__mj_bizappscommon"."ActivitySyncConnection" AS mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID
  ON
    "a"."ActivitySyncConnectionID" = mjBizAppsCommonActivitySyncConnection_ActivitySyncConnectionID."ID"
$vsql$;
  rec RECORD;
BEGIN
  EXECUTE vsql;
EXCEPTION WHEN invalid_table_definition THEN
  -- 42P16: column rename/reorder/type change. CREATE OR REPLACE can't handle
  -- non-additive shape changes — must DROP CASCADE + recreate. CASCADE drops
  -- every dependent view (anything that JOINs this view in its body), so we
  -- capture each dependent's definition + grants BEFORE the drop and replay
  -- them afterward (best-effort). Without this, on a fresh-DB replay where
  -- one entity's wrapper triggers (e.g. vwAIModelTypes shape changed since
  -- baseline V202605021056), CASCADE wipes downstream views (vwAIModels)
  -- that the wrapper for this entity doesn't know how to recreate, and
  -- those views stay permanently missing.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_deps (
    schema_name TEXT,
    view_name   TEXT,
    relkind     CHAR(1),
    definition  TEXT,
    grants_sql  TEXT,
    depth       INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_deps;

  -- Every view that DROP ... CASCADE removes: direct dependents AND theirs, transitively.
  -- Capturing only direct dependents restored vwTestRuns after a vwTestSuiteRuns regen but
  -- not vwConversations / vwConversationDetails, which select from vwTestRuns — they and their
  -- CRUD functions stayed permanently missing. depth is the LONGEST path from the target, so
  -- replaying in depth order always recreates a view after every view it reads.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_dep_oids (
    view_oid OID,
    depth    INT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_dep_oids;
  INSERT INTO _vw_regen_dep_oids (view_oid, depth)
  WITH RECURSIVE deps(view_oid, depth) AS (
      SELECT DISTINCT dc.oid, 1
      FROM pg_depend d
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      JOIN pg_class tc ON tc.oid = d.refobjid
      JOIN pg_namespace tn ON tn.oid = tc.relnamespace
      WHERE tn.nspname = '__mj_bizappscommon'
        AND tc.relname = 'vwActivitySyncRuns'
        AND tc.relkind IN ('v', 'm')
        AND dc.oid <> tc.oid
    UNION
      SELECT dc.oid, deps.depth + 1
      FROM deps
      JOIN pg_depend d ON d.refobjid = deps.view_oid
      JOIN pg_rewrite r ON r.oid = d.objid AND d.classid = 'pg_rewrite'::regclass
      JOIN pg_class dc ON dc.oid = r.ev_class AND dc.relkind IN ('v', 'm')
      WHERE dc.oid <> deps.view_oid
        AND deps.depth < 50
  )
  SELECT view_oid, MAX(depth) FROM deps GROUP BY view_oid;

  -- Capture dependent FUNCTIONS too. CASCADE drops every function with
  -- RETURNS SETOF <view> (the codegen-emitted spCreate/spUpdate/spDelete
  -- pattern) when the target view is dropped. Without restoring them,
  -- post-codegen CRUD validation reports those routines as missing —
  -- e.g. "MJ: Recommendation Items → missing create routine
  -- spCreateRecommendationItem" — even though the next codegen pass
  -- emits them. The restored definitions are pg_get_functiondef() output
  -- which is a complete CREATE OR REPLACE FUNCTION statement plus a
  -- trailing semicolon; replaying them verbatim recreates the function
  -- with its original body, parameter list, and return type.
  CREATE TEMP TABLE IF NOT EXISTS _vw_regen_fn_deps (
    schema_name TEXT,
    fn_name     TEXT,
    fn_oid      OID,
    definition  TEXT
  ) ON COMMIT DROP;
  DELETE FROM _vw_regen_fn_deps;

  -- Capture dependents. NOTES on the grants_sql build:
  --   - Resolve role name via pg_get_userbyid(oid) — returns the bare,
  --     unquoted role name (or 'unknown (OID=N)' if the oid no longer
  --     exists). pg_get_userbyid is a public catalog function available to
  --     every database user, including unprivileged accounts on managed
  --     PostgreSQL services (Amazon RDS, Azure Database for PostgreSQL,
  --     Cloud SQL) where pg_authid is restricted to the rds_superuser /
  --     azure_pg_admin / cloudsqlsuperuser group. Earlier revisions joined
  --     to pg_authid which works on self-hosted PG but fails with
  --     "permission denied for table pg_authid" on managed services.
  --   - The earlier (broken) approach cast (aclexplode).grantee::regrole::text
  --     which RETURNS the role name pre-quoted when it contains uppercase
  --     (e.g. cdp_Developer comes back already wrapped); calling quote_ident
  --     on the already-quoted string double-wrapped and the GRANT failed at
  --     replay with "role does not exist". Using
  --     pg_get_userbyid returns a bare name and lets quote_ident wrap it
  --     correctly exactly once.
  --   - PUBLIC is grantee oid 0; pg_get_userbyid(0) returns 'unknown
  --     (OID=0)' so handle the PUBLIC case explicitly and use it as the
  --     literal 'PUBLIC' rather than quote_ident on the synthetic name.
  INSERT INTO _vw_regen_deps (schema_name, view_name, relkind, definition, grants_sql, depth)
  SELECT
      dn.nspname,
      dc.relname,
      dc.relkind,
      pg_get_viewdef(dc.oid),
      (SELECT string_agg(
          'GRANT ' || g.privilege || ' ON ' || quote_ident(dn.nspname) || '.' || quote_ident(dc.relname) ||
          ' TO ' || (CASE WHEN g.grantee_oid = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(g.grantee_oid)) END) || ';',
          E'
')
       FROM (
           SELECT (aclexplode(dc.relacl)).grantee AS grantee_oid,
                  (aclexplode(dc.relacl)).privilege_type AS privilege
       ) g
       WHERE g.privilege IN ('SELECT', 'INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER')),
      o.depth
  FROM _vw_regen_dep_oids o
  JOIN pg_class dc ON dc.oid = o.view_oid
  JOIN pg_namespace dn ON dn.oid = dc.relnamespace;

  -- Capture dependent functions. Two paths matter on PG:
  --   1. Functions whose RETURN type references the view (RETURNS SETOF
  --      <view>) — pg_depend records this as type=pg_type → pg_class.
  --   2. Functions whose body references the view (used by sql functions
  --      and by some plpgsql edge cases) — pg_depend records this as
  --      pg_proc → pg_class.
  -- pg_get_functiondef returns a complete CREATE OR REPLACE FUNCTION
  -- statement that we replay verbatim. We DO include RETURNS-only
  -- references because that's the dominant codegen pattern (sp* CRUD
  -- functions all RETURNS SETOF the matching vwX).
  -- The set is the target view plus every view captured above, because CASCADE drops the
  -- functions of each of them, not only the target's.
  INSERT INTO _vw_regen_fn_deps (schema_name, fn_name, fn_oid, definition)
  SELECT DISTINCT
      pn.nspname,
      pp.proname,
      pp.oid,
      pg_get_functiondef(pp.oid)
  FROM pg_proc pp
  JOIN pg_namespace pn ON pn.oid = pp.pronamespace
  WHERE pp.prokind IN ('f', 'p')
    AND EXISTS (
      SELECT 1
      FROM pg_class c
      WHERE (c.oid IN (SELECT view_oid FROM _vw_regen_dep_oids)
             OR c.oid = (SELECT tc.oid FROM pg_class tc
                         JOIN pg_namespace tn ON tn.oid = tc.relnamespace
                         WHERE tn.nspname = '__mj_bizappscommon'
                           AND tc.relname = 'vwActivitySyncRuns'
                           AND tc.relkind IN ('v', 'm')))
        AND (pp.prorettype = c.reltype
             OR EXISTS (SELECT 1 FROM pg_depend d
                        WHERE d.classid = 'pg_proc'::regclass
                          AND d.objid = pp.oid
                          AND d.refobjid = c.oid))
  );

  DROP VIEW IF EXISTS "__mj_bizappscommon"."vwActivitySyncRuns" CASCADE;
  EXECUTE vsql;

  -- Replay captured dependents. Best-effort: log + continue on failure.
  -- IMPORTANT: the CREATE VIEW and the GRANTs run in SEPARATE inner BEGIN
  -- blocks. PL/pgSQL's BEGIN ... EXCEPTION creates an implicit savepoint
  -- and rolls back EVERY statement in the block on any exception. If we
  -- combined CREATE+GRANT in one block and a GRANT failed (e.g. role not
  -- present in target environment), the just-recreated VIEW would also
  -- get rolled back and stay missing — the exact failure mode this
  -- wrapper exists to prevent.
  FOR rec IN SELECT schema_name, view_name, relkind, definition, grants_sql FROM _vw_regen_deps ORDER BY depth, view_name LOOP
    BEGIN
      IF rec.relkind = 'm' THEN
        EXECUTE 'CREATE MATERIALIZED VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      ELSE
        EXECUTE 'CREATE VIEW ' || quote_ident(rec.schema_name) || '.' || quote_ident(rec.view_name) || ' AS ' || rec.definition;
      END IF;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent %.%: %', rec.schema_name, rec.view_name, SQLERRM;
    END;

    IF rec.grants_sql IS NOT NULL THEN
      BEGIN
        EXECUTE rec.grants_sql;
      EXCEPTION WHEN OTHERS THEN
        RAISE NOTICE 'Best-effort grant restore skipped %.%: %', rec.schema_name, rec.view_name, SQLERRM;
      END;
    END IF;
  END LOOP;

  -- Replay captured dependent functions AFTER all dependent views are
  -- restored — most codegen-emitted sp* functions reference both the
  -- target view AND the dependent views in their bodies/return types.
  -- Wrapped per-function in its own savepoint so a single failure
  -- doesn't poison subsequent restores or the just-recreated target.
  FOR rec IN SELECT schema_name, fn_name, definition FROM _vw_regen_fn_deps LOOP
    BEGIN
      EXECUTE rec.definition;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'Best-effort restore skipped dependent function %.%: %', rec.schema_name, rec.fn_name, SQLERRM;
    END;
  END LOOP;

  DROP TABLE _vw_regen_deps;
  DROP TABLE _vw_regen_dep_oids;
  DROP TABLE _vw_regen_fn_deps;
END $vw_regen$;
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuns" TO "cdp_UI";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuns" TO "cdp_Developer";
GRANT SELECT ON "__mj_bizappscommon"."vwActivitySyncRuns" TO "cdp_Integration";

-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spCreateActivitySyncRun
-- ============================================================

------------------------------------------------------------
----- CREATE FUNCTION FOR ActivitySyncRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spCreateActivitySyncRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRun"(
    p_id UUID DEFAULT NULL,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_triggertype varchar(20) DEFAULT NULL,
    p_isdryrun BOOLEAN DEFAULT NULL,
    p_fetched int DEFAULT NULL,
    p_included int DEFAULT NULL,
    p_excluded int DEFAULT NULL,
    p_duplicates int DEFAULT NULL,
    p_failed int DEFAULT NULL,
    p_extensionerrors int DEFAULT NULL,
    p_watermarkbefore_clear boolean DEFAULT false,
    p_watermarkbefore TIMESTAMPTZ DEFAULT NULL,
    p_watermarkafter_clear boolean DEFAULT false,
    p_watermarkafter TIMESTAMPTZ DEFAULT NULL,
    p_errormessage_clear boolean DEFAULT false,
    p_errormessage TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRuns" AS $$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO "__mj_bizappscommon"."ActivitySyncRun"
        (
            "ID",
            "ActivitySyncConnectionID",
                "StartedAt",
                "EndedAt",
                "Status",
                "TriggerType",
                "IsDryRun",
                "Fetched",
                "Included",
                "Excluded",
                "Duplicates",
                "Failed",
                "ExtensionErrors",
                "WatermarkBefore",
                "WatermarkAfter",
                "ErrorMessage"
        )
    VALUES
        (
            v_new_id,
            p_activitysyncconnectionid,
                COALESCE(p_startedat, NOW() AT TIME ZONE 'UTC'),
                CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, NULL) END,
                COALESCE(p_status, 'Running'),
                COALESCE(p_triggertype, 'Scheduled'),
                COALESCE(p_isdryrun, FALSE),
                COALESCE(p_fetched, 0),
                COALESCE(p_included, 0),
                COALESCE(p_excluded, 0),
                COALESCE(p_duplicates, 0),
                COALESCE(p_failed, 0),
                COALESCE(p_extensionerrors, 0),
                CASE WHEN p_watermarkbefore_clear = true THEN NULL ELSE COALESCE(p_watermarkbefore, NULL) END,
                CASE WHEN p_watermarkafter_clear = true THEN NULL ELSE COALESCE(p_watermarkafter, NULL) END,
                CASE WHEN p_errormessage_clear = true THEN NULL ELSE COALESCE(p_errormessage, NULL) END
        )
    ;

    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRuns"
    WHERE "ID" = v_new_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRun" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spCreateActivitySyncRun" TO "cdp_Integration";


-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spUpdateActivitySyncRun
-- ============================================================

------------------------------------------------------------
----- UPDATE FUNCTION FOR ActivitySyncRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spUpdateActivitySyncRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRun"(
    p_id UUID,
    p_activitysyncconnectionid UUID DEFAULT NULL,
    p_startedat TIMESTAMPTZ DEFAULT NULL,
    p_endedat_clear boolean DEFAULT false,
    p_endedat TIMESTAMPTZ DEFAULT NULL,
    p_status varchar(20) DEFAULT NULL,
    p_triggertype varchar(20) DEFAULT NULL,
    p_isdryrun BOOLEAN DEFAULT NULL,
    p_fetched int DEFAULT NULL,
    p_included int DEFAULT NULL,
    p_excluded int DEFAULT NULL,
    p_duplicates int DEFAULT NULL,
    p_failed int DEFAULT NULL,
    p_extensionerrors int DEFAULT NULL,
    p_watermarkbefore_clear boolean DEFAULT false,
    p_watermarkbefore TIMESTAMPTZ DEFAULT NULL,
    p_watermarkafter_clear boolean DEFAULT false,
    p_watermarkafter TIMESTAMPTZ DEFAULT NULL,
    p_errormessage_clear boolean DEFAULT false,
    p_errormessage TEXT DEFAULT NULL
) RETURNS SETOF "__mj_bizappscommon"."vwActivitySyncRuns" AS $$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE "__mj_bizappscommon"."ActivitySyncRun"
    SET
        "ActivitySyncConnectionID" = COALESCE(p_activitysyncconnectionid, "ActivitySyncConnectionID"),
        "StartedAt" = COALESCE(p_startedat, "StartedAt"),
        "EndedAt" = CASE WHEN p_endedat_clear = true THEN NULL ELSE COALESCE(p_endedat, "EndedAt") END,
        "Status" = COALESCE(p_status, "Status"),
        "TriggerType" = COALESCE(p_triggertype, "TriggerType"),
        "IsDryRun" = COALESCE(p_isdryrun, "IsDryRun"),
        "Fetched" = COALESCE(p_fetched, "Fetched"),
        "Included" = COALESCE(p_included, "Included"),
        "Excluded" = COALESCE(p_excluded, "Excluded"),
        "Duplicates" = COALESCE(p_duplicates, "Duplicates"),
        "Failed" = COALESCE(p_failed, "Failed"),
        "ExtensionErrors" = COALESCE(p_extensionerrors, "ExtensionErrors"),
        "WatermarkBefore" = CASE WHEN p_watermarkbefore_clear = true THEN NULL ELSE COALESCE(p_watermarkbefore, "WatermarkBefore") END,
        "WatermarkAfter" = CASE WHEN p_watermarkafter_clear = true THEN NULL ELSE COALESCE(p_watermarkafter, "WatermarkAfter") END,
        "ErrorMessage" = CASE WHEN p_errormessage_clear = true THEN NULL ELSE COALESCE(p_errormessage, "ErrorMessage") END
    WHERE
        "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;

    IF v_updated_count = 0 THEN
        -- Nothing was updated, return empty result set
        RETURN;
    END IF;

    -- Return the updated record from the base view
    RETURN QUERY
    SELECT * FROM "__mj_bizappscommon"."vwActivitySyncRuns"
    WHERE "ID" = p_id;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRun" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spUpdateActivitySyncRun" TO "cdp_Integration";


------------------------------------------------------------
----- TRIGGER FOR __mj_UpdatedAt field for the ActivitySyncRun table
------------------------------------------------------------
CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run"()
RETURNS TRIGGER AS $$
BEGIN
    NEW."__mj_UpdatedAt" := NOW() AT TIME ZONE 'UTC';
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS "trg_update_activity_sync_run" ON "__mj_bizappscommon"."ActivitySyncRun";

CREATE TRIGGER "trg_update_activity_sync_run"
BEFORE UPDATE ON "__mj_bizappscommon"."ActivitySyncRun"
FOR EACH ROW
EXECUTE FUNCTION "__mj_bizappscommon"."fn_trg_update_activity_sync_run"();



-- ============================================================
-- PostgreSQL Generated SQL for Entity: MJ_BizApps_Common: Activity Sync Runs
-- Item: spDeleteActivitySyncRun
-- ============================================================

------------------------------------------------------------
----- DELETE FUNCTION FOR ActivitySyncRun
------------------------------------------------------------
DO $do$
DECLARE r RECORD;
BEGIN
    FOR r IN SELECT oid::regprocedure AS sig
             FROM pg_proc
             WHERE proname = 'spDeleteActivitySyncRun'
               AND pronamespace = '__mj_bizappscommon'::regnamespace
    LOOP
        EXECUTE 'DROP FUNCTION ' || r.sig::text;
    END LOOP;
END
$do$;

CREATE OR REPLACE FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRun"(
    p_id UUID
) RETURNS TABLE("ID" UUID) AS $$
#variable_conflict use_column
DECLARE
    v_affected_count INTEGER;
BEGIN

    DELETE FROM "__mj_bizappscommon"."ActivitySyncRun"
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_affected_count = ROW_COUNT;

    IF v_affected_count = 0 THEN
        RETURN QUERY SELECT NULL::UUID AS "ID";
    ELSE
        RETURN QUERY SELECT p_id AS "ID";
    END IF;
END;
$$ LANGUAGE plpgsql;
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRun" TO "cdp_Developer";
GRANT EXECUTE ON FUNCTION "__mj_bizappscommon"."spDeleteActivitySyncRun" TO "cdp_Integration";

-- Simulate both RecordID representations. Rows for another Activity, a different
-- entity and a lookalike key must remain untouched. Leave the test database clean.
BEGIN;
DO $test$
DECLARE
    activity uuid := gen_random_uuid();
    other uuid := gen_random_uuid();
    who uuid := (SELECT "ID" FROM __mj."User" LIMIT 1);
    entity uuid := (SELECT "ID" FROM __mj."Entity" WHERE "Name" = 'MJ_BizApps_Common: Activities');
    person uuid := (SELECT "ID" FROM __mj."Entity" WHERE "Name" = 'MJ_BizApps_Common: People');
BEGIN
    INSERT INTO __mj_bizappscommon."Activity"
        ("ID", "ActivityTypeID", "StartedAt", "Title", "Direction", "LoggedByUserID",
         "Source", "SourceSystem", "ExternalID", "Description", "SentimentScore")
    SELECT activity, "ID", now(), 'Lunch', 'Inbound', who, 'Integration', 'Test', activity::text, 'Lunch', 0.9
    FROM __mj_bizappscommon."ActivityType" WHERE "Code" = 'Email';

    INSERT INTO __mj."RecordChange"
        ("EntityID", "RecordID", "UserID", "Type", "FullRecordJSON", "ChangesJSON", "ChangesDescription")
    SELECT e, k, who, t, '{"Title":"Lunch"}', '{"Title":"Lunch"}', 'Lunch'
    FROM (VALUES
        (entity, 'ID|' || upper(activity::text), 'Create'),
        (entity, activity::text, 'Update'),
        (entity, 'ID|' || other::text, 'Create'),
        (person, 'ID|' || activity::text, 'Create'),
        (entity, 'Other|' || activity::text, 'Update')
    ) AS fixture(e, k, t);

    -- The original four fields alone must not scrub history. Completing the
    -- shape on a later save with the same marker must not scrub it either.
    UPDATE __mj_bizappscommon."Activity"
       SET "Title" = '(withdrawn by the mailbox owner)', "Description" = NULL,
           "ExternalID" = 'withdrawn:' || activity::text, "Visibility" = 'Private'
     WHERE "ID" = activity;
    UPDATE __mj_bizappscommon."Activity"
       SET "ExternalID" = "ExternalID", "SentimentScore" = NULL
     WHERE "ID" = activity;
    IF (SELECT count(*) FROM __mj."RecordChange"
        WHERE "EntityID" = entity AND lower("RecordID") IN ('id|' || activity::text, activity::text)
          AND "FullRecordJSON" = '{"Title":"Lunch"}' AND "ChangesJSON" = '{"Title":"Lunch"}') <> 2 THEN
        RAISE EXCEPTION 'Partial or repeated withdrawal changed history';
    END IF;

    -- A real transition from a nullable key with the worker's complete shape.
    UPDATE __mj_bizappscommon."Activity" SET "SourceSystem" = NULL, "ExternalID" = NULL WHERE "ID" = activity;
    UPDATE __mj_bizappscommon."Activity"
       SET "SourceSystem" = 'Test', "ExternalID" = 'withdrawn:' || activity::text, "Visibility" = 'Private',
           "Title" = '(withdrawn by the mailbox owner)', "Description" = NULL, "Details" = NULL,
           "Location" = NULL, "ExternalThreadID" = NULL, "ICalUID" = NULL, "SentimentScore" = NULL,
           "MeaningfulnessScore" = NULL, "MeaningfulnessScoredAt" = NULL, "MeaningfulnessReason" = NULL
     WHERE "ID" = activity;

    IF (SELECT count(*) FROM __mj."RecordChange"
        WHERE "EntityID" = entity AND lower("RecordID") IN ('id|' || activity::text, activity::text)
          AND "FullRecordJSON" = '{}' AND "ChangesJSON" = '{}'
          AND "ChangesDescription" = '(withdrawn by the mailbox owner)') <> 2 THEN
        RAISE EXCEPTION 'Withdrawal left content or deleted an audit event';
    END IF;
    IF (SELECT count(*) FROM __mj."RecordChange"
        WHERE "ChangesDescription" = 'Lunch'
          AND (("EntityID" = person AND "RecordID" = 'ID|' || activity::text)
            OR ("EntityID" = entity AND "RecordID" IN ('ID|' || other::text, 'Other|' || activity::text)))) <> 3 THEN
        RAISE EXCEPTION 'Withdrawal changed unrelated history';
    END IF;
END;
$test$;
ROLLBACK;

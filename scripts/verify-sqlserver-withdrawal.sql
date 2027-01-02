-- Run with sqlcmd -b on a migrated Common database. All fixtures roll back.
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @activity uniqueidentifier = NEWID(), @other uniqueidentifier = NEWID(),
        @who uniqueidentifier = (SELECT TOP (1) ID FROM __mj.[User]),
        @entity uniqueidentifier = (SELECT ID FROM __mj.Entity WHERE Name = N'MJ_BizApps_Common: Activities'),
        @person uniqueidentifier = (SELECT ID FROM __mj.Entity WHERE Name = N'MJ_BizApps_Common: People');
DECLARE @key nvarchar(36) = CONVERT(nvarchar(36), @activity),
        @otherKey nvarchar(36) = CONVERT(nvarchar(36), @other);

INSERT INTO __mj_BizAppsCommon.Activity
    (ID, ActivityTypeID, StartedAt, Title, Direction, LoggedByUserID,
     Source, SourceSystem, ExternalID, Description, SentimentScore)
SELECT @activity, ID, SYSDATETIMEOFFSET(), N'Lunch', N'Inbound', @who,
       N'Integration', N'Test', @key, N'Lunch', 0.9
FROM __mj_BizAppsCommon.ActivityType WHERE Code = N'Email';

INSERT INTO __mj.RecordChange
    (EntityID, RecordID, UserID, Type, FullRecordJSON, ChangesJSON, ChangesDescription)
SELECT e, k, @who, t, N'{"Title":"Lunch"}', N'{"Title":"Lunch"}', N'Lunch'
FROM (VALUES
    (@entity, N'ID|' + @key, N'Create'),
    (@entity, @key, N'Update'),
    (@entity, N'ID|' + @otherKey, N'Create'),
    (@person, N'ID|' + @key, N'Create'),
    (@entity, N'Other|' + @key, N'Update')
) AS fixture(e, k, t);

-- Leave a score on the first update. The second completes the shape but
-- repeats the marker. Neither may clear the original audit payloads.
UPDATE __mj_BizAppsCommon.Activity
   SET Title = N'(withdrawn by the mailbox owner)', Description = NULL,
       ExternalID = N'withdrawn:' + @key, Visibility = N'Private'
 WHERE ID = @activity;
UPDATE __mj_BizAppsCommon.Activity
   SET ExternalID = ExternalID, SentimentScore = NULL
 WHERE ID = @activity;
IF (SELECT COUNT(*) FROM __mj.RecordChange
    WHERE EntityID = @entity AND RecordID IN (N'ID|' + @key, @key)
      AND FullRecordJSON = N'{"Title":"Lunch"}' AND ChangesJSON = N'{"Title":"Lunch"}') <> 2
    THROW 51000, 'Partial or repeated withdrawal changed history', 1;

-- Match the worker's transition from a nullable key and its complete shape.
UPDATE __mj_BizAppsCommon.Activity SET SourceSystem = NULL, ExternalID = NULL WHERE ID = @activity;
UPDATE __mj_BizAppsCommon.Activity
   SET SourceSystem = N'Test', ExternalID = N'withdrawn:' + @key, Visibility = N'Private',
       Title = N'(withdrawn by the mailbox owner)', Description = NULL, Details = NULL,
       Location = NULL, ExternalThreadID = NULL, ICalUID = NULL, SentimentScore = NULL,
       MeaningfulnessScore = NULL, MeaningfulnessScoredAt = NULL, MeaningfulnessReason = NULL
 WHERE ID = @activity;
IF (SELECT COUNT(*) FROM __mj.RecordChange
    WHERE EntityID = @entity AND RecordID IN (N'ID|' + @key, @key)
      AND FullRecordJSON = N'{}' AND ChangesJSON = N'{}'
      AND ChangesDescription = N'(withdrawn by the mailbox owner)') <> 2
    THROW 51001, 'Withdrawal left content or deleted an audit event', 1;
IF (SELECT COUNT(*) FROM __mj.RecordChange
    WHERE ChangesDescription = N'Lunch'
      AND ((EntityID = @person AND RecordID = N'ID|' + @key)
        OR (EntityID = @entity AND RecordID IN (N'ID|' + @otherKey, N'Other|' + @key)))) <> 3
    THROW 51002, 'Withdrawal changed unrelated history', 1;
ROLLBACK TRANSACTION;

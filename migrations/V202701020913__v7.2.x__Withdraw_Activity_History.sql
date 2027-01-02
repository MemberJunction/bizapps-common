-- The sync owner may withdraw an Activity without having permission to read or
-- edit the audit log. Scrub in the same transaction, retaining event IDs, users,
-- timestamps and version-label references. The caller suppresses the new diff.
CREATE TRIGGER [${flyway:defaultSchema}].[trgActivity_WithdrawHistory]
ON [${flyway:defaultSchema}].[Activity]
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(ExternalID) RETURN;

    UPDATE rc
       SET FullRecordJSON = N'{}', ChangesJSON = N'{}',
           ChangesDescription = N'(withdrawn by the mailbox owner)',
           ChangeContext = NULL, ErrorLog = NULL, Comments = NULL, RestoreReason = NULL
    FROM [${mjSchema}].[RecordChange] rc
    INNER JOIN inserted a
        ON rc.RecordID IN (CONVERT(nvarchar(36), a.ID), N'ID|' + CONVERT(nvarchar(36), a.ID))
    INNER JOIN deleted prior ON prior.ID = a.ID
    WHERE rc.EntityID = '72E55425-8822-4E70-A075-116219CA5A5D'
      AND (prior.ExternalID IS NULL OR LOWER(prior.ExternalID) <> LOWER(a.ExternalID))
      AND LOWER(a.ExternalID) COLLATE Latin1_General_100_BIN2 = N'withdrawn:' + LOWER(CONVERT(nvarchar(36), a.ID))
      AND a.Title = N'(withdrawn by the mailbox owner)'
      AND a.Description IS NULL AND a.Details IS NULL
      AND a.Location IS NULL AND a.Visibility = N'Private'
      AND a.ExternalThreadID IS NULL AND a.ICalUID IS NULL
      AND a.SentimentScore IS NULL AND a.MeaningfulnessScore IS NULL
      AND a.MeaningfulnessScoredAt IS NULL AND a.MeaningfulnessReason IS NULL;
END;
GO

-- Existing withdrawals have no marker transition. Scrub only the rows selected
-- by this one-time backfill, without relaxing the runtime trigger.
DECLARE @withdrawn TABLE (ID uniqueidentifier PRIMARY KEY);
UPDATE [${flyway:defaultSchema}].[Activity]
SET SentimentScore = NULL, MeaningfulnessScore = NULL,
    MeaningfulnessScoredAt = NULL, MeaningfulnessReason = NULL
OUTPUT inserted.ID INTO @withdrawn
WHERE LOWER(ExternalID) COLLATE Latin1_General_100_BIN2 = N'withdrawn:' + LOWER(CONVERT(nvarchar(36), ID))
  AND Title = N'(withdrawn by the mailbox owner)'
  AND Description IS NULL AND Details IS NULL
  AND Location IS NULL AND Visibility = N'Private'
  AND ExternalThreadID IS NULL AND ICalUID IS NULL;

UPDATE rc
   SET FullRecordJSON = N'{}', ChangesJSON = N'{}',
       ChangesDescription = N'(withdrawn by the mailbox owner)',
       ChangeContext = NULL, ErrorLog = NULL, Comments = NULL, RestoreReason = NULL
FROM [${mjSchema}].[RecordChange] rc
INNER JOIN @withdrawn a
    ON rc.RecordID IN (CONVERT(nvarchar(36), a.ID), N'ID|' + CONVERT(nvarchar(36), a.ID))
WHERE rc.EntityID = '72E55425-8822-4E70-A075-116219CA5A5D';
GO

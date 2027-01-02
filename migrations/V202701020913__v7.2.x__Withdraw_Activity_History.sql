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
    WHERE rc.EntityID = '72E55425-8822-4E70-A075-116219CA5A5D'
      AND a.ExternalID = N'withdrawn:' + CONVERT(nvarchar(36), a.ID)
      AND a.Title = N'(withdrawn by the mailbox owner)'
      AND a.Description IS NULL AND a.Details IS NULL;
END;
GO

-- Run the same cleanup for prior withdrawals, including their original Update diff.
UPDATE [${flyway:defaultSchema}].[Activity]
SET ExternalID = ExternalID, SentimentScore = NULL, MeaningfulnessScore = NULL,
    MeaningfulnessScoredAt = NULL, MeaningfulnessReason = NULL
WHERE ExternalID = N'withdrawn:' + CONVERT(nvarchar(36), ID)
  AND Title = N'(withdrawn by the mailbox owner)'
  AND Description IS NULL AND Details IS NULL;
GO

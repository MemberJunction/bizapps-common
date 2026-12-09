-- =============================================================================================
-- BizApps Common v5.72.x -- Metadata_Sync (one per release)
-- =============================================================================================
-- Ships the one metadata change since v5.71.0: declares People.CurrentOrganizationID as a soft
-- foreign key to Organizations (from metadata/entity-fields/.person-current-org-soft-fk.json).
--
-- People.CurrentOrganizationID is a virtual column projected by vwPeople (TOP 1 active Employee
-- relationship -> Organization.ID). Setting RelatedEntityID, RelatedEntityFieldName,
-- IsSoftForeignKey = 1, and AutoUpdateRelatedEntityInfo = 0 lets forms render a navigation link
-- and lets structured relationship filters traverse People -> Organizations directly without
-- creating a database FK constraint.
--
-- HOST VALUES KEPT: runs only while AutoUpdateRelatedEntityInfo = 1 (still owned by CodeGen).
-- A host that pinned the soft-FK metadata keeps its own. Idempotent: a second run matches 0 rows.
-- =============================================================================================

UPDATE ef
SET ef.[RelatedEntityID] = org.[ID],
    ef.[RelatedEntityFieldName] = N'ID',
    ef.[IsSoftForeignKey] = 1,
    ef.[AutoUpdateRelatedEntityInfo] = 0
FROM [${mjSchema}].[EntityField] ef
INNER JOIN [${mjSchema}].[Entity] pe
    ON pe.[ID] = ef.[EntityID]
   AND pe.[Name] = N'MJ_BizApps_Common: People'
INNER JOIN [${mjSchema}].[Entity] org
    ON org.[Name] = N'MJ_BizApps_Common: Organizations'
WHERE ef.[Name] = N'CurrentOrganizationID'
  AND ef.[AutoUpdateRelatedEntityInfo] = 1;
GO

-- =============================================================================================
-- PostgreSQL counterpart of V202612091715__v5.72.x__Metadata_Sync.sql
-- =============================================================================================
-- Same row, same values, same guard as the T-SQL file; see its header for what ships and why.
-- =============================================================================================

SET search_path TO __mj_bizappscommon, public;

UPDATE ${mjSchema}."EntityField" AS ef
SET "RelatedEntityID" = org."ID",
    "RelatedEntityFieldName" = 'ID',
    "IsSoftForeignKey" = TRUE,
    "AutoUpdateRelatedEntityInfo" = FALSE
FROM ${mjSchema}."Entity" AS pe,
     ${mjSchema}."Entity" AS org
WHERE ef."EntityID" = pe."ID"
  AND pe."Name" = 'MJ_BizApps_Common: People'
  AND org."Name" = 'MJ_BizApps_Common: Organizations'
  AND ef."Name" = 'CurrentOrganizationID'
  AND ef."AutoUpdateRelatedEntityInfo" = TRUE;

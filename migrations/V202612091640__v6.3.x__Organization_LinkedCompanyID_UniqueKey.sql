-- =============================================================================
-- Migration: V202612091640__v6.3.x__Organization_LinkedCompanyID_UniqueKey.sql
-- Description: Register UQ_Organization_LinkedCompanyID in MJ's EntityUniqueKey on
--              hosts that installed V202611201420 on MJ 6.2.
--
-- V202611201420 adds the unique index and inserts its EntityUniqueKey row only when
-- that table exists. MJ adds EntityUniqueKey in 6.3, so on a 6.2 host the insert is
-- skipped. MJ's own 6.3 migration seeds only core keys, and hosts exclude this schema
-- from CodeGen, so nothing adds the row when such a host moves to MJ 6.3. This
-- migration adds it.
--
-- Edge-only (release-lines.json): it needs MJ 6.3's EntityUniqueKey table.
--
-- The NOT EXISTS is a data condition, not a rerun guard: a host that installed
-- V202611201420 on MJ 6.3 already has the row with this ID, a host that installed it
-- on 6.2 does not, and both run this file once.
-- =============================================================================

INSERT INTO [${mjSchema}].[EntityUniqueKey] ([ID], [EntityID], [Name], [FieldNames], [FilterDefinition])
SELECT 'fb65ca12-a867-400a-9b19-9a2eb1b594dc',
       'C70448F9-9792-41D7-A82C-784B66429D54',
       'UQ_Organization_LinkedCompanyID',
       'LinkedCompanyID',
       '([LinkedCompanyID] IS NOT NULL)'
WHERE NOT EXISTS (
    SELECT 1 FROM [${mjSchema}].[EntityUniqueKey]
    WHERE [EntityID] = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND [Name] = 'UQ_Organization_LinkedCompanyID'
);
GO

-- ============================================================================
-- MemberJunction PostgreSQL Migration — V202611301600__v6.3.x__Organization_LinkedCompanyID_UniqueKey.sql
-- Hand-written twin of the T-SQL file: one metadata row, no DDL and no CodeGen objects.
--
-- Registers UQ_Organization_LinkedCompanyID in MJ's EntityUniqueKey on hosts that
-- installed V202611201420 before MJ core had that table (MJ 6.2). Edge-only: it needs
-- MJ 6.3. The NOT EXISTS is a data condition: hosts that installed V202611201420 on
-- MJ 6.3 already have the row with this ID.
-- ============================================================================

INSERT INTO ${mjSchema}."EntityUniqueKey" ("ID", "EntityID", "Name", "FieldNames", "FilterDefinition")
SELECT 'fb65ca12-a867-400a-9b19-9a2eb1b594dc',
       'C70448F9-9792-41D7-A82C-784B66429D54',
       'UQ_Organization_LinkedCompanyID',
       'LinkedCompanyID',
       '("LinkedCompanyID" IS NOT NULL)'
WHERE NOT EXISTS (
    SELECT 1 FROM ${mjSchema}."EntityUniqueKey"
    WHERE "EntityID" = 'C70448F9-9792-41D7-A82C-784B66429D54'
      AND "Name" = 'UQ_Organization_LinkedCompanyID'
);

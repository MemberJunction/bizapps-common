-- =============================================================================
-- Migration: V202609112330__v5.42.x__Activity_Remove_Phantom_ParentActivity_EntityField.pg.sql
-- Description: Remove the phantom ParentActivity EntityField on Activity when
--              vwActivities does not expose it, and close the Sequence gap.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DO $$
DECLARE
    v_ActivityEntityID UUID;
    v_ViewHasColumn BOOLEAN;
    v_PhantomID UUID;
    v_PhantomSeq INT;
    v_Mismatched INT;
BEGIN
    SELECT "ID" INTO v_ActivityEntityID
    FROM ${mjSchema}."Entity"
    WHERE "BaseTable" = 'Activity'
      AND LOWER("SchemaName") = LOWER('${flyway:defaultSchema}')
    LIMIT 1;

    IF v_ActivityEntityID IS NULL THEN
        RAISE NOTICE 'Activity entity not present in this database - nothing to do.';
        RETURN;
    END IF;

    SELECT EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE LOWER(table_schema) = LOWER('${flyway:defaultSchema}')
          AND table_name = 'vwActivities'
          AND column_name = 'ParentActivity'
    ) INTO v_ViewHasColumn;

    SELECT "ID" INTO v_PhantomID
    FROM ${mjSchema}."EntityField"
    WHERE "EntityID" = v_ActivityEntityID
      AND "Name" = 'ParentActivity'
    LIMIT 1;

    IF v_PhantomID IS NULL THEN
        RAISE NOTICE 'No ParentActivity EntityField - already aligned.';
    ELSIF v_ViewHasColumn THEN
        RAISE NOTICE 'vwActivities exposes ParentActivity on this database - metadata is correct, leaving it.';
    ELSE
        SELECT "Sequence" INTO v_PhantomSeq
        FROM ${mjSchema}."EntityField"
        WHERE "ID" = v_PhantomID;

        DELETE FROM ${mjSchema}."EntityFieldValue" WHERE "EntityFieldID" = v_PhantomID;
        DELETE FROM ${mjSchema}."EntityField" WHERE "ID" = v_PhantomID;

        -- Two-step shift to avoid UQ_EntityField_EntityID_Sequence collisions during UPDATE
        UPDATE ${mjSchema}."EntityField"
        SET "Sequence" = "Sequence" + 100000
        WHERE "EntityID" = v_ActivityEntityID AND "Sequence" > v_PhantomSeq;

        UPDATE ${mjSchema}."EntityField"
        SET "Sequence" = "Sequence" - 100001
        WHERE "EntityID" = v_ActivityEntityID AND "Sequence" > 100000;

        RAISE NOTICE 'Removed phantom ParentActivity (was sequence %) and closed the gap.', v_PhantomSeq;
    END IF;

    IF EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityField"
        WHERE "EntityID" = v_ActivityEntityID
          AND "Name" = 'ParentActivity'
          AND NOT v_ViewHasColumn
    ) THEN
        RAISE EXCEPTION 'Phantom ParentActivity EntityField still exists on Activity.';
    END IF;
END $$;

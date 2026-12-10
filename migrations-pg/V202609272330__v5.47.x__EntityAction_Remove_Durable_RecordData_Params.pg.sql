-- =============================================================================
-- Migration: V202609272330__v5.47.x__EntityAction_Remove_Durable_RecordData_Params.pg.sql
-- Description: Remove the RecordData params from the durable People.AfterCreate
--              and Organizations.AfterUpdate Common.LogActivity bindings (#197).
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

DO $$
DECLARE
    v_deleted INT;
BEGIN
    DELETE FROM ${mjSchema}."EntityActionParam" AS eap
    WHERE (eap."ID", eap."EntityActionID", eap."ActionParamID") IN (
        ('991FB3F3-8101-49BE-B27A-16AF3F77BF10'::UUID, 'DC862BD2-6529-42F6-BBA3-D9602FA76450'::UUID, 'D067FFE0-70B2-4A28-9C31-066BB536E637'::UUID),
        ('7376D962-3CC7-4F57-B3D5-17023621A405'::UUID, 'D7497F2F-DFC6-4B46-B3A5-D677A99A71DB'::UUID, 'D067FFE0-70B2-4A28-9C31-066BB536E637'::UUID)
    );

    GET DIAGNOSTICS v_deleted = ROW_COUNT;
    RAISE NOTICE 'Removed % durable RecordData binding param(s).', v_deleted;

    IF EXISTS (
        SELECT 1 FROM ${mjSchema}."EntityActionParam" AS eap
        WHERE (eap."ID", eap."EntityActionID", eap."ActionParamID") IN (
            ('991FB3F3-8101-49BE-B27A-16AF3F77BF10'::UUID, 'DC862BD2-6529-42F6-BBA3-D9602FA76450'::UUID, 'D067FFE0-70B2-4A28-9C31-066BB536E637'::UUID),
            ('7376D962-3CC7-4F57-B3D5-17023621A405'::UUID, 'D7497F2F-DFC6-4B46-B3A5-D677A99A71DB'::UUID, 'D067FFE0-70B2-4A28-9C31-066BB536E637'::UUID)
        )
    ) THEN
        RAISE EXCEPTION 'A durable RecordData binding param is still present after its removal.';
    END IF;
END $$;

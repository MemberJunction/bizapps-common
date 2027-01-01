-- =============================================================================
-- Migration: V202610031602__v5.49.x__Address_Line1_City_Nullable.pg.sql
-- Description: Make Address.Line1 and Address.City nullable, update column
--              comments and EntityField metadata, and recreate Address CRUD SPs.
-- =============================================================================

SET search_path TO ${flyway:defaultSchema}, public;
SET standard_conforming_strings = on;

-- 1) Make Line1 and City nullable
ALTER TABLE ${flyway:defaultSchema}."Address" ALTER COLUMN "Line1" DROP NOT NULL;
ALTER TABLE ${flyway:defaultSchema}."Address" ALTER COLUMN "City" DROP NOT NULL;

-- 2) Column comments
COMMENT ON COLUMN ${flyway:defaultSchema}."Address"."Line1" IS
    'Street address line 1. Optional: an address may record only a location (country, region, postal code) before a street line is known.';
COMMENT ON COLUMN ${flyway:defaultSchema}."Address"."City" IS
    'City or locality name. Optional: an address may record only a location (country, region, postal code) before a city is known.';

-- 3) Update EntityField metadata
UPDATE ${mjSchema}."EntityField"
SET "AllowsNull" = TRUE,
    "Description" = 'Street address line 1. Optional: an address may record only a location (country, region, postal code) before a street line is known.',
    "__mj_UpdatedAt" = NOW()
WHERE "EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E'
  AND "Name" = 'Line1';

UPDATE ${mjSchema}."EntityField"
SET "AllowsNull" = TRUE,
    "Description" = 'City or locality name. Optional: an address may record only a location (country, region, postal code) before a city is known.',
    "__mj_UpdatedAt" = NOW()
WHERE "EntityID" = '61B5C6FB-7317-46D1-8E05-F669B7BC6F3E'
  AND "Name" = 'City';

-- 4) Drop old spCreateAddress / spUpdateAddress overloads and recreate with _clear flags for Line1 and City
DROP FUNCTION IF EXISTS ${flyway:defaultSchema}."spCreateAddress"(uuid, character varying, boolean, character varying, boolean, character varying, character varying, boolean, character varying, boolean, character varying, character varying, boolean, numeric, boolean, numeric);
DROP FUNCTION IF EXISTS ${flyway:defaultSchema}."spUpdateAddress"(uuid, character varying, boolean, character varying, boolean, character varying, character varying, boolean, character varying, boolean, character varying, character varying, boolean, numeric, boolean, numeric);

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spCreateAddress"(
    p_id uuid DEFAULT NULL::uuid,
    p_line1_clear boolean DEFAULT false,
    p_line1 character varying DEFAULT NULL::character varying,
    p_line2_clear boolean DEFAULT false,
    p_line2 character varying DEFAULT NULL::character varying,
    p_line3_clear boolean DEFAULT false,
    p_line3 character varying DEFAULT NULL::character varying,
    p_city_clear boolean DEFAULT false,
    p_city character varying DEFAULT NULL::character varying,
    p_stateprovince_clear boolean DEFAULT false,
    p_stateprovince character varying DEFAULT NULL::character varying,
    p_postalcode_clear boolean DEFAULT false,
    p_postalcode character varying DEFAULT NULL::character varying,
    p_country character varying DEFAULT NULL::character varying,
    p_latitude_clear boolean DEFAULT false,
    p_latitude numeric DEFAULT NULL::numeric,
    p_longitude_clear boolean DEFAULT false,
    p_longitude numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwAddresses"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_new_id UUID;
BEGIN
    v_new_id := COALESCE(p_id, gen_random_uuid());
    INSERT INTO ${flyway:defaultSchema}."Address"
        ("ID", "Line1", "Line2", "Line3", "City", "StateProvince", "PostalCode", "Country", "Latitude", "Longitude")
    VALUES
        (
            v_new_id,
            CASE WHEN p_line1_clear = true THEN NULL ELSE COALESCE(p_line1, NULL) END,
            CASE WHEN p_line2_clear = true THEN NULL ELSE COALESCE(p_line2, NULL) END,
            CASE WHEN p_line3_clear = true THEN NULL ELSE COALESCE(p_line3, NULL) END,
            CASE WHEN p_city_clear = true THEN NULL ELSE COALESCE(p_city, NULL) END,
            CASE WHEN p_stateprovince_clear = true THEN NULL ELSE COALESCE(p_stateprovince, NULL) END,
            CASE WHEN p_postalcode_clear = true THEN NULL ELSE COALESCE(p_postalcode, NULL) END,
            COALESCE(p_country, 'US'),
            CASE WHEN p_latitude_clear = true THEN NULL ELSE COALESCE(p_latitude, NULL) END,
            CASE WHEN p_longitude_clear = true THEN NULL ELSE COALESCE(p_longitude, NULL) END
        );

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwAddresses" WHERE "ID" = v_new_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spCreateAddress" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

CREATE OR REPLACE FUNCTION ${flyway:defaultSchema}."spUpdateAddress"(
    p_id uuid,
    p_line1_clear boolean DEFAULT false,
    p_line1 character varying DEFAULT NULL::character varying,
    p_line2_clear boolean DEFAULT false,
    p_line2 character varying DEFAULT NULL::character varying,
    p_line3_clear boolean DEFAULT false,
    p_line3 character varying DEFAULT NULL::character varying,
    p_city_clear boolean DEFAULT false,
    p_city character varying DEFAULT NULL::character varying,
    p_stateprovince_clear boolean DEFAULT false,
    p_stateprovince character varying DEFAULT NULL::character varying,
    p_postalcode_clear boolean DEFAULT false,
    p_postalcode character varying DEFAULT NULL::character varying,
    p_country character varying DEFAULT NULL::character varying,
    p_latitude_clear boolean DEFAULT false,
    p_latitude numeric DEFAULT NULL::numeric,
    p_longitude_clear boolean DEFAULT false,
    p_longitude numeric DEFAULT NULL::numeric
)
RETURNS SETOF ${flyway:defaultSchema}."vwAddresses"
LANGUAGE plpgsql
AS $function$
DECLARE
    v_updated_count INTEGER;
BEGIN
    UPDATE ${flyway:defaultSchema}."Address"
    SET
        "Line1" = CASE WHEN p_line1_clear = true THEN NULL ELSE COALESCE(p_line1, "Line1") END,
        "Line2" = CASE WHEN p_line2_clear = true THEN NULL ELSE COALESCE(p_line2, "Line2") END,
        "Line3" = CASE WHEN p_line3_clear = true THEN NULL ELSE COALESCE(p_line3, "Line3") END,
        "City" = CASE WHEN p_city_clear = true THEN NULL ELSE COALESCE(p_city, "City") END,
        "StateProvince" = CASE WHEN p_stateprovince_clear = true THEN NULL ELSE COALESCE(p_stateprovince, "StateProvince") END,
        "PostalCode" = CASE WHEN p_postalcode_clear = true THEN NULL ELSE COALESCE(p_postalcode, "PostalCode") END,
        "Country" = COALESCE(p_country, "Country"),
        "Latitude" = CASE WHEN p_latitude_clear = true THEN NULL ELSE COALESCE(p_latitude, "Latitude") END,
        "Longitude" = CASE WHEN p_longitude_clear = true THEN NULL ELSE COALESCE(p_longitude, "Longitude") END
    WHERE "ID" = p_id;

    GET DIAGNOSTICS v_updated_count = ROW_COUNT;
    IF v_updated_count = 0 THEN
        RETURN;
    END IF;

    RETURN QUERY SELECT * FROM ${flyway:defaultSchema}."vwAddresses" WHERE "ID" = p_id;
END;
$function$;

DO $$ BEGIN GRANT EXECUTE ON FUNCTION ${flyway:defaultSchema}."spUpdateAddress" TO "cdp_Developer", "cdp_Integration"; EXCEPTION WHEN others THEN NULL; END $$;

{{ config(materialized='table') }}

WITH venue_source AS (

    SELECT DISTINCT
        v->>'id' AS venue_id,
        CURRENT_TIMESTAMP AS load_dts,
        'ticketmaster_api' AS record_source

    FROM {{ source('raw', 'raw_events') }} r
    CROSS JOIN LATERAL jsonb_array_elements(r.raw_json->'_embedded'->'venues') v

    WHERE v->>'id' IS NOT NULL

)

SELECT
    venue_id,
    load_dts,
    record_source,
    md5(venue_id) AS hub_hashkey
FROM venue_source
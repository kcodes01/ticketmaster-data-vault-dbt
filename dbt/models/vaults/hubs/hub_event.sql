{{ config(materialized='table') }}

SELECT DISTINCT
    raw_json->>'id' AS event_id,
    CURRENT_TIMESTAMP AS load_dts,
    'ticketmaster_api' AS record_source,
    md5(raw_json->>'id') AS hub_event_key

FROM {{ source('raw', 'raw_events') }}

WHERE raw_json->>'id' IS NOT NULL
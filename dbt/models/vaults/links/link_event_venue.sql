{{ config(materialized='incremental') }}

WITH source AS (

    SELECT
        r.raw_json->>'id' AS event_id,
        v->>'id' AS venue_id,

        CURRENT_TIMESTAMP AS load_dts,
        'ticketmaster_api' AS record_source

    FROM {{ source('raw', 'raw_events') }} r,
    LATERAL jsonb_array_elements(r.raw_json->'venues') v

    WHERE r.raw_json->>'id' IS NOT NULL
      AND v->>'id' IS NOT NULL

),

deduped AS (

    SELECT *,
           ROW_NUMBER() OVER (
               PARTITION BY event_id, venue_id
               ORDER BY load_dts
           ) AS rn
    FROM source

)

SELECT
    event_id,
    venue_id,
    load_dts,
    record_source,
    md5(event_id || '|' || venue_id) AS link_hashkey

FROM deduped
WHERE rn = 1

{% if is_incremental() %}
AND NOT EXISTS (
    SELECT 1
    FROM {{ this }} t
    WHERE t.event_id = deduped.event_id
      AND t.venue_id = deduped.venue_id
)
{% endif %}

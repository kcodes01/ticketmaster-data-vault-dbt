{{ config(
    materialized='incremental'
) }}

WITH source AS (

    SELECT
        raw_json->>'id' AS event_id,
        raw_json->>'name' AS event_name,
        raw_json->>'url' AS event_url,
        raw_json->>'locale' AS locale,
        (raw_json->>'test')::boolean AS is_test,

        CURRENT_TIMESTAMP AS load_dts,
        'ticketmaster_api' AS record_source,

        md5(
            COALESCE(raw_json->>'name','') || '|' ||
            COALESCE(raw_json->>'url','') || '|' ||
            COALESCE(raw_json->>'locale','') || '|' ||
            COALESCE(raw_json->>'test','')
        ) AS hashdiff

    FROM {{ source('raw', 'raw_events') }}

)

SELECT s.*
FROM source s

{% if is_incremental() %}
LEFT JOIN {{ this }} t
    ON s.event_id = t.event_id
   AND s.hashdiff = t.hashdiff
WHERE t.event_id IS NULL
{% endif %}
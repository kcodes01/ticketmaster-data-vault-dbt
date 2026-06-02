{{ config(materialized='view') }}

SELECT
    h.event_id,
    s.event_name,
    s.event_url,
    s.locale,
    s.is_test,
    s.load_dts
FROM {{ ref('hub_event') }} h
LEFT JOIN {{ ref('sat_event_details') }} s
    ON h.event_id = s.event_id
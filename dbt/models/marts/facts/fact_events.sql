-- models/marts/facts/fact_events.sql

{{ config(materialized='table') }}

SELECT
    h.event_id,
    COUNT(*) AS record_count,
    MIN(s.load_dts) AS first_seen,
    MAX(s.load_dts) AS last_seen
FROM {{ ref('hub_event') }} h
JOIN {{ ref('sat_event_details') }} s
    ON h.event_id = s.event_id
GROUP BY h.event_id

-- Day 1: inspect the repeated event_params array and extract useful values.
-- event_params is repeated/nested, so UNNEST returns one row per parameter.
SELECT
  event_date,
  event_timestamp,
  event_name,
  user_pseudo_id,
  param.key AS parameter_key,
  param.value.string_value AS string_value,
  param.value.int_value AS integer_value,
  param.value.float_value AS float_value,
  param.value.double_value AS double_value
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
CROSS JOIN UNNEST(event_params) AS param
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL
LIMIT 100;

-- Extract GA4 session and engagement fields without exporting every event parameter.
SELECT
  PARSE_DATE('%Y%m%d', event_date) AS event_date,
  event_timestamp,
  event_name,
  user_pseudo_id,
  (
    SELECT value.int_value
    FROM UNNEST(event_params)
    WHERE key = 'ga_session_id'
    LIMIT 1
  ) AS ga_session_id,
  (
    SELECT value.int_value
    FROM UNNEST(event_params)
    WHERE key = 'engagement_time_msec'
    LIMIT 1
  ) AS engagement_time_msec
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL
LIMIT 100;

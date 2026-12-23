-- Replace the project and dataset placeholders before running.
-- Example: `my-project.cohortiq.events_clean`
CREATE OR REPLACE TABLE `{{PROJECT_ID}}.{{DATASET}}.events_clean`
PARTITION BY event_date
CLUSTER BY user_pseudo_id, ga_session_id
AS
SELECT
  PARSE_DATE('%Y%m%d', event_date) AS event_date,
  event_timestamp,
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
  ) AS engagement_time_msec,
  event_name,
  ecommerce.transaction_id AS transaction_id,
  ecommerce.purchase_revenue_in_usd AS purchase_revenue_usd,
  device.category AS device_category,
  traffic_source.source AS first_touch_source,
  traffic_source.medium AS first_touch_medium,
  traffic_source.name AS first_touch_campaign
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL;

-- Day 1: count only the minimum fields needed to understand activity.
-- The suffix predicate and explicit column list reduce the amount of data work.
SELECT
  event_name,
  COUNT(*) AS event_rows,
  COUNT(DISTINCT user_pseudo_id) AS distinct_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL
  AND event_name IN ('view_item', 'add_to_cart', 'begin_checkout', 'purchase')
GROUP BY event_name
ORDER BY event_rows DESC;

-- Inspect the first-touch acquisition fields for the purchase funnel exercise.
SELECT
  traffic_source.source AS first_touch_source,
  traffic_source.medium AS first_touch_medium,
  traffic_source.name AS first_touch_campaign,
  device.category AS device_category,
  COUNT(*) AS event_rows
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL
  AND event_name = 'purchase'
GROUP BY
  first_touch_source,
  first_touch_medium,
  first_touch_campaign,
  device_category
ORDER BY event_rows DESC
LIMIT 100;

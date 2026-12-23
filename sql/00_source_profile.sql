-- Day 1: low-cost source profile.
-- The _TABLE_SUFFIX filter limits scanned wildcard tables to the sample window.
SELECT
  PARSE_DATE('%Y%m%d', event_date) AS event_date,
  event_name,
  COUNT(*) AS event_rows,
  COUNT(DISTINCT user_pseudo_id) AS distinct_users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
  AND user_pseudo_id IS NOT NULL
GROUP BY event_date, event_name
ORDER BY event_date, event_rows DESC;

CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.sessions`
PARTITION BY session_date
CLUSTER BY user_pseudo_id, ga_session_id
AS
WITH session_events AS (
  SELECT
    user_pseudo_id,
    ga_session_id,
    event_timestamp,
    event_date,
    event_name,
    transaction_id,
    purchase_revenue_usd,
    engagement_time_msec,
    device_category,
    first_touch_source,
    first_touch_medium
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  WHERE ga_session_id IS NOT NULL
),
purchase_transactions AS (
  SELECT
    *,
    ROW_NUMBER() OVER (
      PARTITION BY
        user_pseudo_id,
        ga_session_id,
        COALESCE(
          NULLIF(transaction_id, ''),
          CONCAT('event:', CAST(event_timestamp AS STRING))
        )
      ORDER BY event_timestamp
    ) AS transaction_rank
  FROM session_events
  WHERE event_name = 'purchase'
),
purchase_totals AS (
  SELECT
    user_pseudo_id,
    ga_session_id,
    COUNT(*) AS purchases,
    SUM(COALESCE(purchase_revenue_usd, 0)) AS purchase_revenue_usd
  FROM purchase_transactions
  WHERE transaction_rank = 1
  GROUP BY user_pseudo_id, ga_session_id
)
SELECT
  e.user_pseudo_id,
  e.ga_session_id,
  MIN(e.event_date) AS session_date,
  TIMESTAMP_MICROS(MIN(e.event_timestamp)) AS session_start_timestamp,
  TIMESTAMP_MICROS(MAX(e.event_timestamp)) AS session_end_timestamp,
  TIMESTAMP_DIFF(
    TIMESTAMP_MICROS(MAX(e.event_timestamp)),
    TIMESTAMP_MICROS(MIN(e.event_timestamp)),
    SECOND
  ) AS session_duration_seconds,
  COUNT(*) AS event_count,
  SUM(COALESCE(e.engagement_time_msec, 0)) AS engagement_time_msec,
  ARRAY_AGG(
    e.device_category IGNORE NULLS
    ORDER BY e.event_timestamp
    LIMIT 1
  )[SAFE_OFFSET(0)] AS device_category,
  ARRAY_AGG(
    e.first_touch_source IGNORE NULLS
    ORDER BY e.event_timestamp
    LIMIT 1
  )[SAFE_OFFSET(0)] AS first_touch_source,
  ARRAY_AGG(
    e.first_touch_medium IGNORE NULLS
    ORDER BY e.event_timestamp
    LIMIT 1
  )[SAFE_OFFSET(0)] AS first_touch_medium,
  COALESCE(p.purchases, 0) AS purchases,
  COALESCE(p.purchase_revenue_usd, 0) AS purchase_revenue_usd
FROM session_events AS e
LEFT JOIN purchase_totals AS p
  USING (user_pseudo_id, ga_session_id)
GROUP BY
  e.user_pseudo_id,
  e.ga_session_id,
  p.purchases,
  p.purchase_revenue_usd;
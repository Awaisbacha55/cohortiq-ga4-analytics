CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.users`
PARTITION BY first_seen_date
CLUSTER BY first_touch_source, first_touch_medium
AS
WITH purchase_transactions AS (
  SELECT
    user_pseudo_id,
    event_timestamp,
    event_date,
    transaction_id,
    purchase_revenue_usd,
    ROW_NUMBER() OVER (
      PARTITION BY
        user_pseudo_id,
        COALESCE(
          NULLIF(transaction_id, ''),
          CONCAT('event:', CAST(event_timestamp AS STRING))
        )
      ORDER BY event_timestamp
    ) AS transaction_rank
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  WHERE event_name = 'purchase'
),
purchase_totals AS (
  SELECT
    user_pseudo_id,
    COUNT(*) AS purchases,
    SUM(COALESCE(purchase_revenue_usd, 0)) AS observed_revenue_usd,
    MIN(event_date) AS first_purchase_date
  FROM purchase_transactions
  WHERE transaction_rank = 1
  GROUP BY user_pseudo_id
),
user_events AS (
  SELECT
    user_pseudo_id,
    MIN(event_date) AS first_seen_date,
    MAX(event_date) AS last_seen_date,
    COUNT(*) AS event_count,
    COUNT(DISTINCT ga_session_id) AS session_count,
    ARRAY_AGG(
      STRUCT(
        device_category,
        first_touch_source,
        first_touch_medium,
        first_touch_campaign
      )
      ORDER BY event_timestamp
      LIMIT 1
    )[OFFSET(0)] AS first_touch
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  GROUP BY user_pseudo_id
)
SELECT
  u.user_pseudo_id,
  u.first_seen_date,
  u.last_seen_date,
  u.event_count,
  u.session_count,
  COALESCE(u.first_touch.device_category, '(not set)') AS first_touch_device,
  COALESCE(NULLIF(u.first_touch.first_touch_source, ''), '(not set)')
    AS first_touch_source,
  COALESCE(NULLIF(u.first_touch.first_touch_medium, ''), '(not set)')
    AS first_touch_medium,
  u.first_touch.first_touch_campaign AS first_touch_campaign,
  COALESCE(p.purchases, 0) AS purchases,
  COALESCE(p.observed_revenue_usd, 0) AS observed_revenue_usd,
  p.first_purchase_date
FROM user_events AS u
LEFT JOIN purchase_totals AS p
  USING (user_pseudo_id);
-- Observed purchase value in the sample window, divided across acquired users.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.ltv_by_channel` AS
WITH normalized_users AS (
  SELECT
    COALESCE(NULLIF(first_touch_source, ''), '(not set)') AS first_touch_source,
    COALESCE(NULLIF(first_touch_medium, ''), '(not set)') AS first_touch_medium,
    purchases,
    observed_revenue_usd
  FROM `composed-anvil-501519-n9.cohortiq.users`
)
SELECT
  first_touch_source,
  first_touch_medium,
  CONCAT(first_touch_source, ' / ', first_touch_medium) AS acquisition_channel,
  COUNT(*) AS acquired_users,
  COUNTIF(purchases > 0) AS purchasers,
  SUM(observed_revenue_usd) AS observed_revenue_usd,
  SAFE_DIVIDE(SUM(observed_revenue_usd), COUNT(*))
    AS observed_revenue_per_acquired_user,
  SAFE_DIVIDE(SUM(observed_revenue_usd), SUM(purchases))
    AS average_order_value,
  SAFE_DIVIDE(SUM(purchases), COUNTIF(purchases > 0))
    AS purchases_per_purchaser,
  SAFE_DIVIDE(COUNTIF(purchases > 0), COUNT(*)) AS purchaser_rate
FROM normalized_users
GROUP BY first_touch_source, first_touch_medium
ORDER BY observed_revenue_per_acquired_user DESC;

-- Most common event sequences immediately before a user's first purchase.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.purchase_paths` AS
WITH first_purchase AS (
  SELECT
    user_pseudo_id,
    MIN(event_timestamp) AS first_purchase_timestamp
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  WHERE event_name = 'purchase'
  GROUP BY user_pseudo_id
),
ordered_events AS (
  SELECT
    e.user_pseudo_id,
    e.event_timestamp,
    e.event_name,
    f.first_purchase_timestamp,
    ARRAY_AGG(e.event_name) OVER (
      PARTITION BY e.user_pseudo_id
      ORDER BY e.event_timestamp, e.event_name
      ROWS BETWEEN 3 PRECEDING AND 1 PRECEDING
    ) AS prior_three_events
  FROM `composed-anvil-501519-n9.cohortiq.events_clean` AS e
  JOIN first_purchase AS f
    USING (user_pseudo_id)
  WHERE e.event_timestamp <= f.first_purchase_timestamp
)
SELECT
  COALESCE(ARRAY_TO_STRING(prior_three_events, ' > '), '(no prior event)')
    AS prior_three_events,
  COUNT(DISTINCT user_pseudo_id) AS purchasing_users
FROM ordered_events
WHERE event_timestamp = first_purchase_timestamp
  AND event_name = 'purchase'
GROUP BY prior_three_events
ORDER BY purchasing_users DESC
LIMIT 100;

-- Simple inactivity rule: at least two sessions or a purchase, and no activity for 28 days.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.churn_risk_users` AS
WITH snapshot AS (
  SELECT MAX(event_date) AS snapshot_date
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
)
SELECT
  u.user_pseudo_id,
  u.first_seen_date,
  u.last_seen_date,
  u.first_touch_source,
  u.first_touch_medium,
  u.session_count,
  u.purchases,
  u.observed_revenue_usd,
  s.snapshot_date,
  DATE_DIFF(s.snapshot_date, u.last_seen_date, DAY) AS inactive_days
FROM `composed-anvil-501519-n9.cohortiq.users` AS u
CROSS JOIN snapshot AS s
WHERE (u.session_count >= 2 OR u.purchases > 0)
  AND u.last_seen_date <= DATE_SUB(s.snapshot_date, INTERVAL 28 DAY)
ORDER BY u.observed_revenue_usd DESC, inactive_days DESC;

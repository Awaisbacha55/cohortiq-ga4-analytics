-- Windowed steps keep one event-table scan and produce one funnel row per user.
-- The funnel may span sessions; source and device are first-touch attributes.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.funnel_by_channel_device` AS
WITH events_with_view AS (
  SELECT
    user_pseudo_id,
    event_timestamp,
    event_name,
    MIN(IF(event_name = 'view_item', event_timestamp, NULL))
      OVER (PARTITION BY user_pseudo_id) AS view_ts
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
),
events_with_cart AS (
  SELECT
    *,
    MIN(IF(
      event_name = 'add_to_cart'
      AND event_timestamp > view_ts,
      event_timestamp,
      NULL
    )) OVER (PARTITION BY user_pseudo_id) AS cart_ts
  FROM events_with_view
),
events_with_checkout AS (
  SELECT
    *,
    MIN(IF(
      event_name = 'begin_checkout'
      AND event_timestamp > cart_ts,
      event_timestamp,
      NULL
    )) OVER (PARTITION BY user_pseudo_id) AS checkout_ts
  FROM events_with_cart
),
events_with_purchase AS (
  SELECT
    *,
    MIN(IF(
      event_name = 'purchase'
      AND event_timestamp > checkout_ts,
      event_timestamp,
      NULL
    )) OVER (PARTITION BY user_pseudo_id) AS purchase_ts
  FROM events_with_checkout
),
user_funnel_steps AS (
  SELECT DISTINCT
    user_pseudo_id,
    view_ts,
    cart_ts,
    checkout_ts,
    purchase_ts
  FROM events_with_purchase
)
SELECT
  COALESCE(u.first_touch_device, '(not set)') AS device_category,
  COALESCE(NULLIF(u.first_touch_source, ''), '(not set)') AS first_touch_source,
  COALESCE(NULLIF(u.first_touch_medium, ''), '(not set)') AS first_touch_medium,
  COUNT(*) AS users_in_segment,
  COUNTIF(f.view_ts IS NOT NULL) AS users_view_item,
  COUNTIF(f.cart_ts IS NOT NULL) AS users_add_to_cart,
  COUNTIF(f.checkout_ts IS NOT NULL) AS users_begin_checkout,
  COUNTIF(f.purchase_ts IS NOT NULL) AS users_purchase,
  SAFE_DIVIDE(
    COUNTIF(f.cart_ts IS NOT NULL),
    COUNTIF(f.view_ts IS NOT NULL)
  ) AS view_to_cart_rate,
  SAFE_DIVIDE(
    COUNTIF(f.checkout_ts IS NOT NULL),
    COUNTIF(f.cart_ts IS NOT NULL)
  ) AS cart_to_checkout_rate,
  SAFE_DIVIDE(
    COUNTIF(f.purchase_ts IS NOT NULL),
    COUNTIF(f.checkout_ts IS NOT NULL)
  ) AS checkout_to_purchase_rate,
  SAFE_DIVIDE(
    COUNTIF(f.purchase_ts IS NOT NULL),
    COUNTIF(f.view_ts IS NOT NULL)
  ) AS view_to_purchase_rate
FROM `composed-anvil-501519-n9.cohortiq.users` AS u
LEFT JOIN user_funnel_steps AS f
  USING (user_pseudo_id)
GROUP BY 1, 2, 3;

ASSERT NOT EXISTS (
  SELECT 1
  FROM `composed-anvil-501519-n9.cohortiq.funnel_by_channel_device`
  WHERE users_view_item < users_add_to_cart
     OR users_add_to_cart < users_begin_checkout
     OR users_begin_checkout < users_purchase
) AS 'ordered funnel counts must be non-increasing';

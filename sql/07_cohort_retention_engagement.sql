-- Cohorts begin in the Monday of the user's first observed event week.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.weekly_cohort_retention` AS
WITH user_cohorts AS (
  SELECT
    user_pseudo_id,
    DATE_TRUNC(first_seen_date, WEEK(MONDAY)) AS cohort_week
  FROM `composed-anvil-501519-n9.cohortiq.users`
),
cohort_sizes AS (
  SELECT
    cohort_week,
    COUNT(*) AS cohort_users
  FROM user_cohorts
  GROUP BY cohort_week
),
active_user_weeks AS (
  SELECT DISTINCT
    c.cohort_week,
    e.user_pseudo_id,
    DATE_TRUNC(e.event_date, WEEK(MONDAY)) AS active_week
  FROM `composed-anvil-501519-n9.cohortiq.events_clean` AS e
  JOIN user_cohorts AS c
    USING (user_pseudo_id)
),
retained_users AS (
  SELECT
    cohort_week,
    DATE_DIFF(active_week, cohort_week, WEEK(MONDAY)) AS weeks_since_cohort,
    COUNT(DISTINCT user_pseudo_id) AS active_users
  FROM active_user_weeks
  WHERE active_week >= cohort_week
  GROUP BY cohort_week, weeks_since_cohort
),
cohort_weeks AS (
  SELECT
    s.cohort_week,
    s.cohort_users,
    week_offset AS weeks_since_cohort
  FROM cohort_sizes AS s
  CROSS JOIN (
    SELECT DATE_TRUNC(MAX(event_date), WEEK(MONDAY)) AS latest_week
    FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  ) AS latest
  CROSS JOIN UNNEST(
    GENERATE_ARRAY(
      0,
      DATE_DIFF(latest.latest_week, s.cohort_week, WEEK(MONDAY))
    )
  ) AS week_offset
)
SELECT
  w.cohort_week,
  w.weeks_since_cohort,
  COALESCE(r.active_users, 0) AS active_users,
  w.cohort_users,
  SAFE_DIVIDE(COALESCE(r.active_users, 0), w.cohort_users) AS retention_rate
FROM cohort_weeks AS w
LEFT JOIN retained_users AS r
  USING (cohort_week, weeks_since_cohort)
ORDER BY w.cohort_week, w.weeks_since_cohort;

-- One row per active date for DAU, calendar-month MAU, and session frequency.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.engagement_daily` AS
WITH daily_users AS (
  SELECT
    event_date,
    COUNT(DISTINCT user_pseudo_id) AS dau
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  GROUP BY event_date
),
active_user_days AS (
  SELECT DISTINCT
    event_date,
    user_pseudo_id
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
),
weekly_users AS (
  SELECT
    d.event_date,
    COUNT(DISTINCT a.user_pseudo_id) AS wau_rolling_7_days
  FROM daily_users AS d
  LEFT JOIN active_user_days AS a
    ON a.event_date BETWEEN DATE_SUB(d.event_date, INTERVAL 6 DAY) AND d.event_date
  GROUP BY d.event_date
),
monthly_users AS (
  SELECT
    DATE_TRUNC(event_date, MONTH) AS month,
    COUNT(DISTINCT user_pseudo_id) AS mau
  FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  GROUP BY month
),
daily_sessions AS (
  SELECT
    session_date AS event_date,
    COUNT(*) AS sessions
  FROM `composed-anvil-501519-n9.cohortiq.sessions`
  GROUP BY session_date
)
SELECT
  d.event_date,
  d.dau,
  w.wau_rolling_7_days,
  SAFE_DIVIDE(d.dau, w.wau_rolling_7_days) AS dau_wau_ratio,
  m.mau AS mau_calendar_month,
  SAFE_DIVIDE(d.dau, m.mau) AS dau_mau_ratio,
  COALESCE(s.sessions, 0) AS sessions,
  SAFE_DIVIDE(COALESCE(s.sessions, 0), d.dau) AS sessions_per_active_user
FROM daily_users AS d
JOIN weekly_users AS w
  USING (event_date)
JOIN monthly_users AS m
  ON DATE_TRUNC(d.event_date, MONTH) = m.month
LEFT JOIN daily_sessions AS s
  USING (event_date)
ORDER BY d.event_date;

-- Summary values used for dashboard scorecards and the later insights memo.
CREATE OR REPLACE TABLE `composed-anvil-501519-n9.cohortiq.engagement_summary` AS
WITH daily AS (
  SELECT
    AVG(dau) AS average_dau,
    AVG(dau_wau_ratio) AS average_daily_dau_wau_ratio,
    AVG(dau_mau_ratio) AS average_daily_dau_mau_ratio
  FROM `composed-anvil-501519-n9.cohortiq.engagement_daily`
),
session_totals AS (
  SELECT
    COUNT(*) AS total_sessions
  FROM `composed-anvil-501519-n9.cohortiq.sessions`
),
user_totals AS (
  SELECT
    COUNT(*) AS total_users
  FROM `composed-anvil-501519-n9.cohortiq.users`
),
purchase_timing AS (
  SELECT
    COUNTIF(first_purchase_date IS NOT NULL) AS purchasers,
    AVG(
      IF(
        first_purchase_date IS NOT NULL,
        DATE_DIFF(first_purchase_date, first_seen_date, DAY),
        NULL
      )
    ) AS average_days_to_first_purchase,
    APPROX_QUANTILES(
      IF(
        first_purchase_date IS NOT NULL,
        DATE_DIFF(first_purchase_date, first_seen_date, DAY),
        NULL
      ),
      100
      IGNORE NULLS
    )[OFFSET(50)] AS median_days_to_first_purchase
  FROM `composed-anvil-501519-n9.cohortiq.users`
)
SELECT
  (
    SELECT MIN(event_date)
    FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  ) AS data_start_date,
  (
    SELECT MAX(event_date)
    FROM `composed-anvil-501519-n9.cohortiq.events_clean`
  ) AS data_end_date,
  d.average_dau,
  d.average_daily_dau_wau_ratio,
  d.average_daily_dau_mau_ratio,
  SAFE_DIVIDE(s.total_sessions, u.total_users) AS sessions_per_user,
  p.purchasers,
  p.average_days_to_first_purchase,
  p.median_days_to_first_purchase
FROM daily AS d
CROSS JOIN session_totals AS s
CROSS JOIN user_totals AS u
CROSS JOIN purchase_timing AS p;

ASSERT NOT EXISTS (
  SELECT 1
  FROM `composed-anvil-501519-n9.cohortiq.weekly_cohort_retention`
  WHERE active_users > cohort_users
     OR retention_rate < 0
     OR retention_rate > 1
) AS 'cohort counts and retention rates must be within bounds';

ASSERT NOT EXISTS (
  SELECT 1
  FROM `composed-anvil-501519-n9.cohortiq.weekly_cohort_retention`
  WHERE weeks_since_cohort = 0
    AND active_users != cohort_users
) AS 'week zero must equal each cohort baseline';

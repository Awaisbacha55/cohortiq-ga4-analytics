# Looker Studio dashboard

Use this guide after the BigQuery tables for Days 1–5 exist.

## 1. Create the report

1. Open <https://lookerstudio.google.com/>.
2. Choose **Create > Report**.
3. Add **BigQuery** as the data source.
4. Select project `composed-anvil-501519-n9`.
5. Select dataset `cohortiq`.
6. Add one source at a time for the required tables.

## 2. Required tables

- `funnel_by_channel_device`
- `weekly_cohort_retention`
- `engagement_daily`
- `engagement_summary`
- `ltv_by_channel`
- `users` (needed for the total-users scorecard)

## 3. Suggested pages

### Executive overview

- Total users from `users`
- Purchasers from `engagement_summary`
- Average DAU
- Average DAU/rolling-seven-day WAU
- Average DAU/MAU
- Sessions per user
- Average and median days to first purchase

Use the `engagement_summary` source for these scorecards. In `engagement_daily`, set DAU, WAU, DAU/WAU, DAU/MAU, and session-frequency scorecard aggregation to **Average**, not Sum. DAU/WAU uses rolling seven-day WAU; DAU/MAU uses the calendar month's MAU.

### Purchase funnel

- Funnel chart using the four `users_*` columns.
- Breakdown by `device_category`, `first_touch_source`, and `first_touch_medium`.
- Show each step conversion rate.
- Explain that the funnel is user-level and can span sessions.

### Weekly retention

- Pivot or heatmap:
  - Row: `cohort_week`
  - Column: `weeks_since_cohort`
  - Metric: `retention_rate`
- Add a note that recent cohorts have less follow-up time.

### Engagement

- Time series of `dau`, `wau_rolling_7_days`, and `mau_calendar_month`.
- Scorecards for `dau_wau_ratio`, `dau_mau_ratio`, and `sessions_per_active_user`.
- Date filter using `event_date`.

### Channel value

- Bar chart of `observed_revenue_per_acquired_user` by `acquisition_channel`.
- Add `acquired_users`, `purchaser_rate`, `average_order_value`, and `purchases_per_purchaser`.
- Label this as observed sample-window value, not a forecast.

Do not sum the distinct-user `users_*` counts across dates; the funnel table is already aggregated by acquisition segment.

## 4. Publication

1. Review every chart against the BigQuery table.
2. Add metric definitions under or next to charts.
3. Test all filters.
4. Use **Share > Manage access**.
5. If public sharing is permitted, select **Anyone with the link** for Viewer access.
6. Open the report in a private/incognito window to confirm that it is public.
7. Record the verified URL in the README.

Do not expose `churn_risk_users` with pseudonymous IDs publicly. Its `user_pseudo_id` values are intended for private/internal analysis only.

# CohortIQ — Product Insights Memo

## Report status

Complete this memo only after the BigQuery tables have been run and the Looker Studio report has been checked.

Do not enter expected or fabricated numbers. Use values exported from `funnel_by_channel_device`, `weekly_cohort_retention`, `engagement_summary`, and `ltv_by_channel`.

## 1. Executive summary

Write three to five sentences describing:

- The largest measured purchase-funnel drop-off.
- The strongest sufficiently large cohort by observed week-one retention.
- The highest-value acquisition channel among channels with enough users.
- One engagement limitation or recent-cohort limitation.

## 2. Funnel findings

Record:

- View-item users:
- Add-to-cart users:
- Begin-checkout users:
- Purchasers:
- Largest step drop-off:
- Largest step drop-off rate:
- Highest-performing device:
- Highest-performing source/medium:

Recommendation tied to a funnel metric:

`[Action] because [measured drop-off] was observed at [step].`

## 3. Retention findings

Record:

- Cohort week with the strongest week-one retention:
- Its week-one retention rate:
- Cohort size:
- Weakest mature cohort:
- Why weak cohorts may be affected by incomplete follow-up:

Recommendation tied to retention:

`[Action] and test [cohort or behavior] because [retention metric] is [finding].`

## 4. Engagement findings

Record:

- Average DAU:
- Average daily DAU/calendar-month MAU ratio:
- Sessions per user:
- Purchasers:
- Average days to first purchase:
- Median days to first purchase:

Explain whether engagement is concentrated in a short window or sustained across dates.

## 5. Channel value findings

Record:

- Highest observed revenue per acquired user:
- Its acquisition channel:
- Acquired users:
- Purchaser rate:
- Average order value:
- Purchases per purchaser:

Describe this metric as observed sample-window value, not predictive lifetime value.

Recommendation tied to channel value:

`[Action] by testing [channel] with [purchaser-rate guardrail] because [measured value] was observed.`

## 6. Prioritized recommendations

### Priority 1

- User problem:
- BigQuery evidence:
- Proposed action:
- Metric to validate:

### Priority 2

- User problem:
- BigQuery evidence:
- Proposed action:
- Metric to validate:

### Priority 3

- User problem:
- BigQuery evidence:
- Proposed action:
- Metric to validate:

## 7. Limitations

- Pseudonymous `user_pseudo_id` values can repeat or reset across devices.
- GA4 traffic fields describe first-touch attribution.
- The observation window is fixed and historical.
- Observed revenue is not profit or predictive LTV.
- Funnel steps can span sessions.
- Small channel and cohort sizes are unstable.
- Churn results are based on an inactivity rule, not a prediction model.

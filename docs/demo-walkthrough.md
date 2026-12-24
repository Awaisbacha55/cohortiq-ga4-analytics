# Demo walkthrough

Keep the recording between two and three minutes. Replace the bracketed text only with verified numbers and the public dashboard URL.

## 0:00–0:20 — Problem

Explain that CohortIQ studies where ecommerce users drop out, whether cohorts return, and which acquisition channels produce observed purchase value.

## 0:20–0:55 — Purchase funnel

Show `funnel_by_channel_device`.

Say:

- The steps are view item, add to cart, begin checkout, and purchase.
- Users are counted once per step.
- Each later event must happen after the previous event.
- The funnel can span sessions.
- The largest measured drop is [step], at [count and percentage].

## 0:55–1:25 — Retention and engagement

Show the weekly cohort heatmap and engagement charts.

Explain:

- Cohort week is the Monday of first observed activity.
- Week zero is the baseline.
- Recent cohorts have less follow-up time.
- DAU is daily distinct users.
- MAU is distinct users in the calendar month.
- Sessions per user is a separate scale.

## 1:25–1:55 — Channel value

Show `ltv_by_channel`.

Explain:

- Acquired users are grouped by first-touch source/medium.
- Observed revenue is sample-window purchase revenue divided by acquired users.
- This is not predictive customer lifetime value.
- The strongest channel is [channel], with [acquired users], [purchaser rate], and [observed value].

## 1:55–2:20 — Recommendations

Present exactly three recommendations, each with:

1. The metric.
2. The observed evidence.
3. The proposed experiment or follow-up action.

## 2:20–2:30 — Close

Summarize that the repository contains reproducible SQL and dashboard instructions. Mention the public dashboard URL once it is verified.

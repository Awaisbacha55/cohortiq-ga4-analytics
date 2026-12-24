# CohortIQ — GA4 Product Analytics

CohortIQ analyzes the public Google Analytics 4 ecommerce sample in BigQuery: user-level purchase funnels, weekly cohort retention, engagement, and observed channel value.

## Business problem

An ecommerce store can attract many visitors but convert few and retain even fewer. CohortIQ uses event-level behavior to identify purchase-funnel drop-offs, compare return activity across first-visit cohorts, and assess observed purchase revenue by first-touch acquisition channel.

## Key outputs

- Purchase funnel by first-touch device and source/medium.
- Weekly cohort-retention table for the Looker Studio heatmap.
- Daily DAU, rolling seven-day WAU, calendar-month MAU, and stickiness ratios.
- Sessions per user and time to first purchase.
- Observed revenue per acquired user, purchaser rate, order value, and purchase frequency by channel.
- Optional pre-purchase paths and a private 28-day inactivity list.

## Day 1 objective

Set up a BigQuery sandbox, explore the GA4 event structure, learn nested-field queries with `UNNEST`, and use cost-aware query patterns.

## Dataset

- Google Analytics 4 public ecommerce sample:
  `bigquery-public-data.ga4_obfuscated_sample_ecommerce`
- Public source documentation:
  https://developers.google.com/analytics/bigquery/web-ecommerce-demo-dataset
- Main table pattern:
  `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
- Sample date range:
  2020-11-01 through 2021-01-31

## BigQuery setup

1. Open Google Cloud Console.
2. Select or create a project.
3. Enable BigQuery.
4. Open BigQuery Studio.
5. Confirm that the signed-in account has permission to create and query datasets.
6. Select **US** as the dataset location.
7. Create a dataset named `cohortiq` if the account has permission.

The project name and project ID are different. SQL queries should use the **project ID**, for example:

```sql
`composed-anvil-501519-n9.cohortiq`
```

The Day 2 table-building SQL is configured for project `composed-anvil-501519-n9` and the US `cohortiq` dataset. If you use another project, change the project ID in all destination and source table references in `sql/03_build_event_clean.sql`, `sql/04_build_users.sql`, and `sql/05_build_sessions.sql`.

Do not upload Google credentials or private keys to this repository.

## Cost-aware querying

The saved queries use a wildcard table suffix filter:

```sql
WHERE _TABLE_SUFFIX BETWEEN '20201101' AND '20210131'
```

They also select only the GA4 fields needed for the exercise. Before running a query:

- Review the estimated bytes in BigQuery.
- Prefer the date range and columns required for the task.
- Avoid `SELECT *` in large event queries.
- Remember that wildcard queries may include only the selected date suffixes.

## SQL files

- [sql/00_source_profile.sql](sql/00_source_profile.sql) — profile events and users.
- [sql/01_schema_and_nested_fields.sql](sql/01_schema_and_nested_fields.sql) — inspect nested `event_params` fields with `UNNEST`.
- [sql/02_cost_aware_profile.sql](sql/02_cost_aware_profile.sql) — compare low-cost source inspection queries.
- [sql/03_build_event_clean.sql](sql/03_build_event_clean.sql) — create a cleaned event-level table.
- [sql/04_build_users.sql](sql/04_build_users.sql) — create one row per pseudonymous user.
- [sql/05_build_sessions.sql](sql/05_build_sessions.sql) — create one row per user session.
- [sql/06_purchase_funnel.sql](sql/06_purchase_funnel.sql) — count ordered purchase-funnel steps by first-touch device and source.
- [sql/07_cohort_retention_engagement.sql](sql/07_cohort_retention_engagement.sql) — create weekly cohort retention and engagement tables.
- [sql/08_ltv_paths_churn.sql](sql/08_ltv_paths_churn.sql) — create channel value, purchase-path, and at-risk-user tables.
- [docs/looker-studio.md](docs/looker-studio.md) — dashboard and publication setup.
- [reports/insights_memo.template.md](reports/insights_memo.template.md) — report structure for measured findings and recommendations.
- [docs/demo-walkthrough.md](docs/demo-walkthrough.md) — two-to-three-minute dashboard demo outline.
- [docs/run-and-publish.md](docs/run-and-publish.md) — SQL execution order, optional Python exports, and publication steps.
- [docs/screenshots-checklist.md](docs/screenshots-checklist.md) — authentic evidence screenshot checklist.
- [scripts/run_pipeline.py](scripts/run_pipeline.py) — optional ordered BigQuery runner, CSV/chart export, and measured memo generator.

## First BigQuery exercise

Open `sql/00_source_profile.sql` in BigQuery and review its estimated bytes before running it.

Then run `sql/01_schema_and_nested_fields.sql` to understand repeated/nested fields. Finally run `sql/02_cost_aware_profile.sql` after confirming that the date range and selected columns are appropriate.

## Day 1 concepts

- BigQuery projects, datasets, and table locations.
- Public BigQuery datasets.
- GA4 daily wildcard tables.
- Nested and repeated fields.
- `UNNEST` for repeated arrays.
- Table suffixes for date filtering.
- Cost-aware column and date selection.

## Day 1 status

The repository setup and exploration SQL are complete.

## Day 2 objective

Build reusable event, user, and session tables from the raw GA4 event dataset.

## Event cleaning

The cleaned event table keeps only fields needed for product analysis:

- Event date and timestamp
- User pseudonymous ID
- GA4 session ID
- Event name
- Device category
- First-touch source and medium
- Transaction ID
- Purchase revenue in USD

The SQL reads the repeated `event_params` array with scalar subqueries and `UNNEST` only where needed.

## User-level table

The user table contains one row per `user_pseudo_id`:

- First seen date
- Last seen date
- Event count
- Distinct session count
- First-touch device
- First-touch source and medium
- Purchase count
- Observed revenue
- First purchase date

## Session-level table

The session table contains one row per user and `ga_session_id`:

- Session date
- Start and end timestamps
- Session duration
- Event count
- Engagement time
- Device category
- First-touch source and medium
- Purchases
- Purchase revenue

Users and sessions are identified only by pseudonymous GA4 values. Live query results require a Google Cloud account with BigQuery dataset creation and query permissions.

## Purchase funnel

After the event and user tables exist, run `sql/06_purchase_funnel.sql`. It creates `cohortiq.funnel_by_channel_device` with one row per first-touch device/source/medium segment. Each user is counted at most once at each step, and a step counts only when its event timestamp is strictly later than the previous step; events with tied timestamps are not treated as ordered. The funnel is user-level and can span sessions; attribution fields are first-touch values. The script asserts that counts do not increase at later steps.

## Cohort retention and engagement

After the user and session tables exist, run `sql/07_cohort_retention_engagement.sql`. It creates:

- `cohortiq.weekly_cohort_retention` — users retained in each Monday-start cohort week.
- `cohortiq.engagement_daily` — DAU, rolling seven-day WAU, calendar-month MAU, DAU/WAU, DAU/MAU, sessions, and sessions per active user.
- `cohortiq.engagement_summary` — dataset window, average engagement, sessions per user, purchasers, and time to first purchase.

The cohort table expands each cohort through the latest observed week, with zero values for weeks where no users returned. Recent cohorts naturally have fewer observable weeks. WAU is a rolling seven-day distinct-user count; MAU and DAU/MAU use the calendar month containing each date.

In plain language: each row starts with all users whose first observed event was in the same Monday-start week. Week 0 is that original group; week 1 is the fraction of those users who had any event in the next Monday-start week. Later weeks use the same original cohort size as the denominator.

## Channel value and dashboard

Run `sql/08_ltv_paths_churn.sql` after the user and event tables exist. It creates:

- `cohortiq.ltv_by_channel` — observed purchase revenue per acquired user, purchaser rate, order value, and purchase frequency.
- `cohortiq.purchase_paths` — common event sequences before first purchase.
- `cohortiq.churn_risk_users` — private list for a simple 28-day inactivity rule.

Use [docs/looker-studio.md](docs/looker-studio.md) to build and publish the dashboard. The LTV metric is sample-window observed revenue per acquired user, not a predictive lifetime-value model. The churn table is an inactivity rule, not a predictive model.

## Publishing and final deliverables

The repository does not claim a live dashboard or measured findings until the BigQuery tables have been run and reviewed.

Before final publication:

1. Run and verify the funnel, retention, engagement, and channel tables.
2. Build and test the Looker Studio report.
3. Complete the memo with verified numbers and exactly three prioritized recommendations.
4. Add the public Looker Studio URL here only after a private/incognito test.
5. Record and add the 2–3 minute demo link.

**Public dashboard URL:** Pending BigQuery execution and Looker Studio publication.

**Demo video URL:** Pending dashboard completion.

## Reproduce the analysis

For BigQuery Studio, follow the SQL execution order in [docs/run-and-publish.md](docs/run-and-publish.md) and run one file at a time. The optional Python runner requires local Google Application Default Credentials and BigQuery access; set `GCP_PROJECT_ID` to the project shown above and run `python scripts/run_pipeline.py`. Dependencies are listed in `requirements.txt`.

Python exports, generated charts, and the generated memo are local outputs and are ignored by Git. Review measured results before publishing or explicitly adding a report to the repository.

## Limitations

- The public GA4 sample is anonymized and historical, not a live store feed.
- `user_pseudo_id` is a browser/device identifier and does not reliably represent a person across devices.
- Acquisition attribution uses GA4 first-touch source/medium fields.
- The funnel is user-level, can span sessions, and requires strictly increasing event timestamps.
- MAU is calendar-month distinct users; DAU/MAU is not a trailing-30-day stickiness calculation.
- Revenue per acquired user is observed revenue in this sample window, not forecast lifetime value or profit.
- Recent retention cohorts have less follow-up; small cohorts/channels are noisy.
- The 28-day churn table is a simple inactivity rule and contains pseudonymous identifiers; keep it private.

## Evidence screenshots

Add real, sanitized screenshots under `screenshots/` after completing the BigQuery and dashboard steps. See [docs/screenshots-checklist.md](docs/screenshots-checklist.md) for suggested filenames and what each image should demonstrate. Do not commit screenshots with credentials, account details, billing information, or pseudonymous user IDs.

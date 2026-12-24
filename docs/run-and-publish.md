# Run and publish CohortIQ

## Before running SQL

1. Open Google Cloud Console and select the project used by the repository.
2. Confirm dataset `cohortiq` exists in **US**.
3. Confirm you can create tables in the dataset and run BigQuery jobs.
4. If access is denied, ask the project administrator for BigQuery job-running permission on the project and table create/read permission on `cohortiq`.
5. Use BigQuery's query validator/cost estimate before running source queries.

## Run SQL in BigQuery Studio

Run each file separately, in this order. Wait for each query to finish successfully before starting the next:

1. `sql/03_build_event_clean.sql`
2. `sql/04_build_users.sql`
3. `sql/05_build_sessions.sql`
4. `sql/06_purchase_funnel.sql`
5. `sql/07_cohort_retention_engagement.sql`
6. `sql/08_ltv_paths_churn.sql`

The Day 2–5 scripts already name the project and dataset used for this repository. Check the first `CREATE OR REPLACE TABLE` statement before running. The scripts replace their output tables each time, so do not run them if the target tables contain data you need to preserve.

After running, confirm the dataset contains:

`events_clean`, `users`, `sessions`, `funnel_by_channel_device`, `weekly_cohort_retention`, `engagement_daily`, `engagement_summary`, `ltv_by_channel`, `purchase_paths`, and `churn_risk_users`.

## Optional Python export, charts, and measured memo

The SQL remains the source of truth. The Python runner executes those SQL files in order, exports aggregate reporting tables to CSV, creates local Plotly HTML charts, and writes a measured memo. It requires local Application Default Credentials with the same BigQuery permissions. If your account is only usable through the browser, run the SQL manually in BigQuery Studio instead.

```powershell
py -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
gcloud auth application-default login
$env:GCP_PROJECT_ID = "composed-anvil-501519-n9"
python scripts\run_pipeline.py
```

Expected local outputs are ignored by Git:

- `outputs\csv\` — aggregate reporting tables.
- `outputs\charts\` — interactive Plotly HTML charts.
- `reports\insights_memo.md` — generated findings; review before sharing.

The churn-risk table contains pseudonymous user IDs and is deliberately not exported by the runner.

## Publish the Looker Studio dashboard

1. Run all six SQL scripts and verify the expected tables above.
2. Open [Looker Studio](https://lookerstudio.google.com/) and create a report.
3. Connect the BigQuery tables listed in [looker-studio.md](looker-studio.md), including `users` for the total-users scorecard.
4. Build the overview, funnel, cohort-retention, engagement, and channel-value pages.
5. Verify charts against BigQuery results and label the source dates and metric definitions.
6. Do not expose `churn_risk_users` or its pseudonymous IDs in a public report.
7. Set link access to viewer only if public sharing is allowed for your account.
8. Test the link in a private/incognito window. Put that verified URL in the README.

## Finish the report and demo

1. Review `reports\insights_memo.md`; use three recommendations tied to measured metrics.
2. Do not publish placeholder values or claim causal effects from observational data.
3. Record a 2–3 minute walkthrough using [demo-walkthrough.md](demo-walkthrough.md).
4. Upload the video to a platform allowed by your course, then add its link to the README.
5. Follow [screenshots-checklist.md](screenshots-checklist.md) to add evidence screenshots.

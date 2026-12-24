"""Run CohortIQ BigQuery SQL and create local reporting exports."""

from __future__ import annotations

import argparse
import os
import re
from pathlib import Path

import pandas as pd
import plotly.graph_objects as go
from google.cloud import bigquery
from plotly.subplots import make_subplots

ROOT = Path(__file__).resolve().parents[1]
SQL_DIR = ROOT / "sql"
OUTPUT_DIR = ROOT / "outputs"
CSV_DIR = OUTPUT_DIR / "csv"
CHART_DIR = OUTPUT_DIR / "charts"
MEMO_PATH = ROOT / "reports" / "insights_memo.md"

SQL_STEPS = (
    "03_build_event_clean.sql",
    "04_build_users.sql",
    "05_build_sessions.sql",
    "06_purchase_funnel.sql",
    "07_cohort_retention_engagement.sql",
    "08_ltv_paths_churn.sql",
)
REPORT_TABLES = (
    "funnel_by_channel_device",
    "weekly_cohort_retention",
    "engagement_daily",
    "engagement_summary",
    "ltv_by_channel",
    "purchase_paths",
)


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Build BigQuery marts and export CohortIQ reporting assets."
    )
    parser.add_argument(
        "--project",
        default=os.environ.get("GCP_PROJECT_ID", ""),
        help="Google Cloud project ID (or set GCP_PROJECT_ID).",
    )
    parser.add_argument(
        "--dataset",
        default=os.environ.get("BQ_DATASET", "cohortiq"),
        help="Existing BigQuery dataset (default: cohortiq).",
    )
    parser.add_argument(
        "--location",
        default=os.environ.get("BQ_LOCATION", "US"),
        help="BigQuery dataset location (default: US).",
    )
    return parser.parse_args()


def validate_config(args: argparse.Namespace) -> None:
    if not re.fullmatch(r"[a-z][a-z0-9-]{4,28}[a-z0-9]", args.project):
        raise SystemExit(
            "Set --project or GCP_PROJECT_ID to a valid 6-30 character "
            "Google Cloud project ID."
        )
    if not re.fullmatch(r"[A-Za-z_][A-Za-z0-9_]{0,1023}", args.dataset):
        raise SystemExit("--dataset must be a valid BigQuery dataset ID.")
    if not args.location.strip():
        raise SystemExit("--location must not be blank.")


def run_sql(client: bigquery.Client) -> None:
    for filename in SQL_STEPS:
        sql_path = SQL_DIR / filename
        sql = sql_path.read_text(encoding="utf-8")
        print(f"Running {filename}...")
        job = client.query(sql, location=client.location)
        job.result()
        print(f"  Completed BigQuery job {job.job_id}.")


def export_tables(
    client: bigquery.Client, project: str, dataset: str
) -> dict[str, pd.DataFrame]:
    CSV_DIR.mkdir(parents=True, exist_ok=True)
    exported: dict[str, pd.DataFrame] = {}
    for table_name in REPORT_TABLES:
        table_id = f"{project}.{dataset}.{table_name}"
        frame = client.query(
            f"SELECT * FROM `{table_id}`",
            location=client.location,
        ).to_dataframe()
        frame.to_csv(CSV_DIR / f"{table_name}.csv", index=False)
        exported[table_name] = frame
        print(f"  Exported {table_name}: {len(frame):,} rows.")
    return exported


def write_charts(tables: dict[str, pd.DataFrame]) -> None:
    CHART_DIR.mkdir(parents=True, exist_ok=True)

    funnel = tables["funnel_by_channel_device"]
    funnel_fields = (
        "users_view_item",
        "users_add_to_cart",
        "users_begin_checkout",
        "users_purchase",
    )
    funnel_totals = funnel[list(funnel_fields)].sum()
    figure = go.Figure(
        go.Funnel(
            y=["View item", "Add to cart", "Begin checkout", "Purchase"],
            x=funnel_totals.tolist(),
            textinfo="value+percent previous",
        )
    )
    figure.update_layout(title="GA4 purchase funnel — unique users")
    figure.write_html(CHART_DIR / "purchase_funnel.html", include_plotlyjs="cdn")

    retention = tables["weekly_cohort_retention"]
    retention_pivot = retention.pivot(
        index="cohort_week",
        columns="weeks_since_cohort",
        values="retention_rate",
    ).sort_index()
    figure = go.Figure(
        go.Heatmap(
            z=retention_pivot.to_numpy(),
            x=[f"Week {int(week)}" for week in retention_pivot.columns],
            y=[str(pd.Timestamp(week).date()) for week in retention_pivot.index],
            zmin=0,
            zmax=1,
            colorscale="Blues",
            colorbar={"tickformat": ".0%"},
            hovertemplate="%{y}<br>%{x}<br>Retention %{z:.1%}<extra></extra>",
        )
    )
    figure.update_layout(
        title="Weekly retention by first-visit cohort",
        xaxis_title="Weeks since cohort start",
        yaxis_title="Cohort week (Monday start)",
    )
    figure.write_html(CHART_DIR / "weekly_retention.html", include_plotlyjs="cdn")

    engagement = tables["engagement_daily"]
    figure = make_subplots(specs=[[{"secondary_y": True}]])
    figure.add_trace(
        go.Scatter(x=engagement["event_date"], y=engagement["dau"], name="DAU"),
        secondary_y=False,
    )
    figure.add_trace(
        go.Scatter(
            x=engagement["event_date"],
            y=engagement["wau_rolling_7_days"],
            name="Rolling 7-day WAU",
        ),
        secondary_y=False,
    )
    figure.add_trace(
        go.Scatter(
            x=engagement["event_date"],
            y=engagement["mau_calendar_month"],
            name="Calendar-month MAU",
        ),
        secondary_y=True,
    )
    figure.update_layout(title="Daily and calendar-month active users")
    figure.update_yaxes(title_text="DAU", secondary_y=False)
    figure.update_yaxes(title_text="Calendar-month MAU", secondary_y=True)
    figure.write_html(CHART_DIR / "engagement.html", include_plotlyjs="cdn")

    ltv = tables["ltv_by_channel"].sort_values(
        "observed_revenue_per_acquired_user", ascending=True
    )
    figure = go.Figure(
        go.Bar(
            x=ltv["observed_revenue_per_acquired_user"],
            y=ltv["acquisition_channel"],
            orientation="h",
            customdata=ltv[["acquired_users", "purchaser_rate"]].to_numpy(),
            hovertemplate=(
                "%{y}<br>Observed revenue/acquired user: $%{x:.2f}"
                "<br>Acquired users: %{customdata[0]}"
                "<br>Purchaser rate: %{customdata[1]:.1%}<extra></extra>"
            ),
        )
    )
    figure.update_layout(
        title="Observed sample-window revenue per acquired user",
        xaxis_title="USD per acquired user (not predictive LTV)",
        yaxis_title="First-touch source / medium",
    )
    figure.write_html(CHART_DIR / "channel_value.html", include_plotlyjs="cdn")


def number(value: object) -> float:
    return 0.0 if pd.isna(value) else float(value)


def write_memo(tables: dict[str, pd.DataFrame]) -> None:
    funnel = tables["funnel_by_channel_device"]
    columns = [
        "users_view_item",
        "users_add_to_cart",
        "users_begin_checkout",
        "users_purchase",
    ]
    counts = funnel[columns].sum().astype(int)
    steps = ["view item", "add to cart", "begin checkout", "purchase"]
    drops = [
        (int(counts.iloc[i] - counts.iloc[i + 1]), i)
        for i in range(len(steps) - 1)
    ]
    largest_drop, drop_index = max(drops)
    prior_count = int(counts.iloc[drop_index])
    next_count = int(counts.iloc[drop_index + 1])
    drop_rate = largest_drop / prior_count if prior_count else 0.0

    retention = tables["weekly_cohort_retention"]
    week_one = retention[
        (retention["weeks_since_cohort"] == 1)
        & (retention["cohort_users"] >= 30)
    ]
    if week_one.empty:
        week_one = retention[retention["weeks_since_cohort"] == 1]
    best_cohort = None
    if not week_one.empty:
        best_cohort = week_one.loc[week_one["retention_rate"].idxmax()]

    channels = tables["ltv_by_channel"]
    qualified_channels = channels[channels["acquired_users"] >= 30]
    if qualified_channels.empty:
        qualified_channels = channels
    best_channel = None
    if not qualified_channels.empty:
        best_channel = qualified_channels.loc[
            qualified_channels["observed_revenue_per_acquired_user"].idxmax()
        ]

    summary = tables["engagement_summary"].iloc[0]
    start = pd.Timestamp(summary["data_start_date"]).date()
    end = pd.Timestamp(summary["data_end_date"]).date()
    if best_cohort is None:
        retention_finding = "No week-one cohort follow-up was available."
        retention_recommendation = (
            "2. **Wait for usable retention follow-up.** Extend the observation "
            "window before selecting an onboarding or lifecycle experiment."
        )
    else:
        cohort_date = pd.Timestamp(best_cohort["cohort_week"]).date()
        retention_rate = number(best_cohort["retention_rate"])
        retention_finding = (
            f"Best observed week-one retention: cohort {cohort_date}, "
            f"{retention_rate:.1%} from {int(best_cohort['cohort_users']):,} users."
        )
        retention_recommendation = (
            "2. **Investigate the strongest returning cohort.** Compare its "
            f"acquisition and early experience with weaker mature cohorts. "
            f"{retention_finding}"
        )

    if best_channel is None:
        channel_finding = "No acquisition channel rows were available."
        channel_recommendation = (
            "3. **Validate acquisition attribution.** Check first-touch "
            "source/medium coverage before comparing or reallocating channels."
        )
    else:
        channel_finding = (
            f"Highest observed revenue per acquired user: "
            f"{best_channel['acquisition_channel']} at "
            f"${number(best_channel['observed_revenue_per_acquired_user']):,.2f} "
            f"across {int(best_channel['acquired_users']):,} acquired users."
        )
        channel_recommendation = (
            "3. **Test the highest-value channel cautiously.** Run a capped "
            f"acquisition test for {best_channel['acquisition_channel']} and "
            f"guard against purchaser-rate decline. {channel_finding}"
        )

    memo = f"""# CohortIQ — Product Insights Memo

## Scope

GA4 public ecommerce sample, observed dates **{start} to {end}**. Users are
pseudonymous browser/device identifiers. This is historical observed behavior,
not a live-store forecast.

## Findings

- **Funnel:** {int(counts.iloc[0]):,} viewed an item, {int(counts.iloc[1]):,}
  added to cart, {int(counts.iloc[2]):,} began checkout, and
  {int(counts.iloc[3]):,} purchased. Largest absolute drop:
  {steps[drop_index]} → {steps[drop_index + 1]} ({largest_drop:,} users;
  {drop_rate:.1%}).
- **Week-one retention:** {retention_finding}
- **Engagement:** average DAU {number(summary['average_dau']):,.1f};
  average daily DAU/rolling-7-day WAU
  {number(summary['average_daily_dau_wau_ratio']):.1%};
  average daily DAU/calendar-month MAU
  {number(summary['average_daily_dau_mau_ratio']):.1%};
  {number(summary['sessions_per_user']):.2f} sessions per user.
- **First purchase:** {int(summary['purchasers']):,} purchasers; mean
  {number(summary['average_days_to_first_purchase']):.1f} days and median
  {number(summary['median_days_to_first_purchase']):.0f} days after first
  observed activity.

## Prioritized recommendations

1. **Investigate the largest funnel loss.** Audit the experience and event
   instrumentation between {steps[drop_index]} and
   {steps[drop_index + 1]} before redesigning it. {largest_drop:,} users were
   lost at this transition ({drop_rate:.1%} of the prior step).

{retention_recommendation}

{channel_recommendation}

## Limitations

Revenue per acquired user is observed sample-window value, not predictive LTV.
Recent cohorts have less follow-up. Funnel steps can span sessions. Small
channels and cohorts are unstable; the channel comparison uses a 30-user
minimum when available. Validate data quality and business context before
acting.
"""
    MEMO_PATH.parent.mkdir(parents=True, exist_ok=True)
    MEMO_PATH.write_text(memo, encoding="utf-8")


def main() -> None:
    args = parse_args()
    validate_config(args)
    client = bigquery.Client(project=args.project, location=args.location)
    dataset_id = f"{args.project}.{args.dataset}"
    dataset = client.get_dataset(dataset_id)
    if dataset.location.upper() != args.location.upper():
        raise SystemExit(
            f"Dataset is in {dataset.location}, not requested location "
            f"{args.location}."
        )

    run_sql(client)
    tables = export_tables(client, args.project, args.dataset)
    write_charts(tables)
    write_memo(tables)
    print(f"Charts: {CHART_DIR}")
    print(f"Measured memo: {MEMO_PATH}")


if __name__ == "__main__":
    main()

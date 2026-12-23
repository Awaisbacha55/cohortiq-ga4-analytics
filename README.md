# CohortIQ — GA4 Product Analytics

CohortIQ is a step-by-step product analytics project using the public Google Analytics 4 ecommerce sample data in BigQuery.

This repository currently contains the **Day 1 setup and data exploration stage**.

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

The repository setup and exploration SQL are complete. Live query results require a Google Cloud account with BigQuery dataset creation and query permissions.

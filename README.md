# Embrasure Pipeline Lab

Databricks-first dbt and pipeline workflow lab for testing Embrasure CLI and `/dashboard/pipelines`.

The repo loads public NYC TLC taxi trip data into Unity Catalog Delta tables, builds SQL-only dbt marts on Databricks, and renders Embrasure pipeline YAML files that exercise dbt authoring and scheduled metric pipeline flows.

## What This Tests

- Databricks connector schema sync and read-only query execution.
- `/dashboard/pipelines` GitHub project import, file browsing, search, lineage, shell checks, working changes, and agent runs.
- Embrasure CLI `pipeline validate`, `explain`, `plan`, `apply`, `run`, `health`, `diagnose`, and `dashboard`.
- Heavy SQL transformations over real public data without requiring dbt Python models or Spark cluster targets.

## Quick Start

```sh
make bootstrap
cp .env.example .env
```

Fill `.env` with Databricks and Embrasure values:

- `DATABRICKS_SERVER_HOSTNAME`
- `DATABRICKS_HTTP_PATH`
- `DATABRICKS_TOKEN`
- `DATABRICKS_CATALOG`
- `EMBRASURE_WORKSPACE_ID`
- `EMBRASURE_CONNECTOR_ID`
- `GITHUB_REPOSITORY_URL`

Then load data and build dbt:

```sh
make load-databricks
make dbt-compile
make bootstrap-databricks-dbt
DBT_RUN_TARGET=databricks make dbt-test
DBT_RUN_TARGET=databricks make dbt-build
make render-embrasure-yaml
```

Rendered Embrasure YAML files land in `.generated/embrasure/`.

`make dbt-parse` and `make dbt-compile` default to an offline dbt profile for syntax checks. Databricks execution uses the `databricks` target and requires `make bootstrap-databricks-dbt`, or it can run through Embrasure's serverless dbt execution path.

## Databricks Requirements

- Unity Catalog enabled.
- Permission to create schemas under `DATABRICKS_CATALOG`.
- Permission to create a volume in `RAW_SCHEMA`.
- Permission to upload files to the volume.
- A SQL warehouse HTTP path.
- A PAT or service principal token accepted by Databricks SQL and Files APIs.

Recommended Embrasure connector settings:

```text
dbt_enabled=true
dbt_cli_compute_mode=serverless
dbt_target_kind=sql_warehouse
dbt_target_http_path=<same SQL warehouse path>
dbt_catalog=<DATABRICKS_CATALOG>
dbt_schema=embrasure_lab_dbt
dbt_databricks_version=1.8.0
```

## Data

Default data is the official NYC TLC January 2024 yellow taxi parquet file plus the taxi zone lookup table.

Use more months for heavier runs:

```sh
TLC_MONTHS=2024-01,2024-02,2024-03 TLC_SAMPLE_ROWS=0 make load-databricks
```

`TLC_SAMPLE_ROWS=0` loads all selected rows into the raw Delta table.

## Embrasure CLI

After rendering YAML:

```sh
embrasure pipeline validate -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline explain -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline plan -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline apply -f .generated/embrasure/dbt-pipeline.yaml --watch

embrasure pipeline apply -f .generated/embrasure/hourly-revenue-pipeline.yaml
embrasure pipeline apply -f .generated/embrasure/airport-corridor-pipeline.yaml
```

Then use the returned pipeline IDs:

```sh
embrasure pipeline run <pipeline_id>
embrasure pipeline health <pipeline_id>
embrasure pipeline diagnose <pipeline_id>
embrasure pipeline dashboard <pipeline_id>
```

## `/dashboard/pipelines`

Import this public GitHub repo as a dbt project. Public archive import works without GitHub write credentials.

Acceptance checks:

- Files load in the project browser.
- Lineage builds.
- Search finds `airport`, `anomaly`, `tip`, and `hourly`.
- Shell commands run: `dbt compile`, `dbt test`, `dbt build --select marts`.
- Editing a Git-backed file creates a working change.
- Agent run can scope or modify the Databricks dbt pipeline.
- PR creation works only after GitHub provider/App write access is connected.

See [docs/runbook.md](docs/runbook.md) for the full workflow.

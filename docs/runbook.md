# Runbook

## 1. Bootstrap Local Tooling

```sh
make bootstrap
```

Edit `.env` and set Databricks plus Embrasure values. Keep `.env` uncommitted.

The default bootstrap installs a lightweight offline dbt adapter for local parse/compile checks. Install the Databricks adapter before running dbt against the SQL warehouse:

```sh
make bootstrap-databricks-dbt
```

If `dbt-databricks==1.8.0` builds native dependencies slowly on Python 3.12, use Python 3.11 for the virtualenv or run the Databricks dbt commands through Embrasure's serverless dbt execution path.

## 2. Load Real Data Into Databricks

```sh
make load-databricks
```

This does the following:

- Downloads NYC TLC yellow trip parquet files and taxi zone lookup CSV.
- Creates `RAW_SCHEMA` and `DBT_SCHEMA` in `DATABRICKS_CATALOG`.
- Creates a Unity Catalog volume under `RAW_SCHEMA`.
- Uploads source files to the volume.
- Creates `yellow_trips` and `taxi_zones` Delta tables in `RAW_SCHEMA`.

For stress data:

```sh
TLC_MONTHS=2024-01,2024-02,2024-03 TLC_SAMPLE_ROWS=0 make load-databricks
```

## 3. Build dbt Marts

```sh
make dbt-parse
make dbt-compile
DBT_RUN_TARGET=databricks make dbt-test
DBT_RUN_TARGET=databricks make dbt-build
```

The mart tables are created in `DBT_SCHEMA` and are the source of truth for Embrasure scheduled metric pipeline tests.

## 4. Connect Databricks In Embrasure

In `/dashboard/connect`, add a Databricks connector:

- Workspace URL: `https://<DATABRICKS_SERVER_HOSTNAME>`
- SQL warehouse HTTP path: `DATABRICKS_HTTP_PATH`
- Token: `DATABRICKS_TOKEN`
- Schemas: `<DATABRICKS_CATALOG>.<RAW_SCHEMA>, <DATABRICKS_CATALOG>.<DBT_SCHEMA>`
- dbt CLI compute mode: `serverless`
- dbt target kind: `sql_warehouse`
- dbt target HTTP path: `DATABRICKS_HTTP_PATH`
- dbt target catalog: `DATABRICKS_CATALOG`
- dbt target schema: `DBT_SCHEMA`
- dbt-databricks version: `1.8.0`

Sync schemas after saving the connector.

## 5. Render Embrasure YAML

Set `EMBRASURE_WORKSPACE_ID`, `EMBRASURE_CONNECTOR_ID`, and `GITHUB_REPOSITORY_URL` in `.env`.

If the repo has already been imported in `/dashboard/pipelines`, also set `EMBRASURE_PROJECT_ID`.

```sh
make render-embrasure-yaml
```

Generated files:

- `.generated/embrasure/dbt-pipeline.yaml`
- `.generated/embrasure/hourly-revenue-pipeline.yaml`
- `.generated/embrasure/airport-corridor-pipeline.yaml`

## 6. Test The CLI

```sh
embrasure pipeline validate -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline explain -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline plan -f .generated/embrasure/dbt-pipeline.yaml
embrasure pipeline apply -f .generated/embrasure/dbt-pipeline.yaml --watch
```

Metric pipeline path:

```sh
embrasure pipeline apply -f .generated/embrasure/hourly-revenue-pipeline.yaml
embrasure pipeline run <pipeline_id>
embrasure pipeline health <pipeline_id>
embrasure pipeline diagnose <pipeline_id>
embrasure pipeline dashboard <pipeline_id>
```

Repeat with `airport-corridor-pipeline.yaml`.

## 7. Test `/dashboard/pipelines`

Import this repo from GitHub.

Expected behavior:

- Public import downloads the dbt project files.
- File tree shows staging, intermediate, marts, tests, macros, selectors, and profiles.
- Lineage build returns source, staging, intermediate, and mart nodes.
- Search returns useful hits for `airport`, `anomaly`, `tip`, and `hourly`.
- `dbt compile`, `dbt test`, and `dbt build --select marts` run through the project shell.
- Editing any Git-backed file creates a working change.
- Agent runs can produce dbt artifacts and Databricks dbt job metadata.

Opening PRs requires GitHub provider or GitHub App write access. Treat PR creation as optional unless that integration is connected.

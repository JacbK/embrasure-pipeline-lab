from __future__ import annotations

from env_utils import env, load_lab_env, table_ref
from databricks_rest import DatabricksStatementClient


def main() -> int:
    load_lab_env()
    hostname = env("DATABRICKS_SERVER_HOSTNAME", required=True).removeprefix("https://").rstrip("/")
    http_path = env("DATABRICKS_HTTP_PATH", required=True)
    token = env("DATABRICKS_TOKEN", required=True)
    catalog = env("DATABRICKS_CATALOG", "main")
    raw_schema = env("RAW_SCHEMA", "embrasure_lab_raw")
    dbt_schema = env("DBT_SCHEMA", "embrasure_lab_dbt")
    checks = [
        ("raw yellow trips", f"select count(*) from {table_ref(catalog, raw_schema, 'yellow_trips')}"),
        ("raw taxi zones", f"select count(*) from {table_ref(catalog, raw_schema, 'taxi_zones')}"),
        ("mart hourly revenue", f"select count(*) from {table_ref(catalog, dbt_schema, 'mart_hourly_revenue')}"),
    ]
    client = DatabricksStatementClient(
        hostname=hostname,
        http_path=http_path,
        token=token,
        catalog=catalog,
        schema=dbt_schema,
    )
    for label, statement in checks:
        result = client.execute(statement)
        print(label, DatabricksStatementClient.rows(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

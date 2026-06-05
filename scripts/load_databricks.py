from __future__ import annotations

from env_utils import RAW_DATA_DIR, csv_list, env, env_int, load_lab_env, quote_ident, table_ref
from databricks_rest import DatabricksStatementClient, upload_file


def main() -> int:
    load_lab_env()
    hostname = env("DATABRICKS_SERVER_HOSTNAME", required=True).removeprefix("https://").rstrip("/")
    http_path = env("DATABRICKS_HTTP_PATH", required=True)
    token = env("DATABRICKS_TOKEN", required=True)
    catalog = env("DATABRICKS_CATALOG", "main")
    raw_schema = env("RAW_SCHEMA", "embrasure_lab_raw")
    dbt_schema = env("DBT_SCHEMA", "embrasure_lab_dbt")
    volume = env("LAB_VOLUME", "embrasure_pipeline_lab")
    months = csv_list("TLC_MONTHS", "2024-01")
    sample_rows = env_int("TLC_SAMPLE_ROWS", 750000)

    client = DatabricksStatementClient(
        hostname=hostname,
        http_path=http_path,
        token=token,
        catalog=catalog,
        schema=raw_schema,
    )
    client.execute(f"CREATE SCHEMA IF NOT EXISTS {quote_ident(catalog)}.{quote_ident(raw_schema)}")
    client.execute(f"CREATE SCHEMA IF NOT EXISTS {quote_ident(catalog)}.{quote_ident(dbt_schema)}")
    client.execute(f"CREATE VOLUME IF NOT EXISTS {quote_ident(catalog)}.{quote_ident(raw_schema)}.{quote_ident(volume)}")

    volume_root = f"/Volumes/{catalog}/{raw_schema}/{volume}"
    zone_file = RAW_DATA_DIR / "taxi_zone_lookup.csv"
    upload_file(hostname=hostname, token=token, local_path=zone_file, volume_path=f"{volume_root}/taxi_zone_lookup.csv")
    for month in months:
        local_file = RAW_DATA_DIR / f"yellow_tripdata_{month}.parquet"
        upload_file(hostname=hostname, token=token, local_path=local_file, volume_path=f"{volume_root}/yellow_tripdata_{month}.parquet")

    yellow_limit = f"LIMIT {sample_rows}" if sample_rows > 0 else ""
    client.execute(
        f"""
        CREATE OR REPLACE TABLE {table_ref(catalog, raw_schema, "yellow_trips")} AS
        SELECT *
        FROM read_files('{volume_root}/yellow_tripdata_*.parquet', format => 'parquet')
        WHERE tpep_pickup_datetime IS NOT NULL
          AND tpep_dropoff_datetime IS NOT NULL
        {yellow_limit}
        """,
    )
    client.execute(
        f"""
        CREATE OR REPLACE TABLE {table_ref(catalog, raw_schema, "taxi_zones")} AS
        SELECT *
        FROM read_files(
          '{volume_root}/taxi_zone_lookup.csv',
          format => 'csv',
          header => true,
          inferSchema => true
        )
        """,
    )
    yellow_rows = client.execute(f"SELECT count(*) AS yellow_rows FROM {table_ref(catalog, raw_schema, 'yellow_trips')}")
    print(DatabricksStatementClient.rows(yellow_rows))
    zone_rows = client.execute(f"SELECT count(*) AS zone_rows FROM {table_ref(catalog, raw_schema, 'taxi_zones')}")
    print(DatabricksStatementClient.rows(zone_rows))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

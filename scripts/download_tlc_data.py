from __future__ import annotations

import sys
from pathlib import Path

import requests

from env_utils import RAW_DATA_DIR, csv_list, load_lab_env


TLC_BASE = "https://d37ci6vzurychx.cloudfront.net"


def download(url: str, target: Path) -> None:
    if target.exists() and target.stat().st_size > 0:
        print(f"ok existing {target}")
        return
    target.parent.mkdir(parents=True, exist_ok=True)
    tmp = target.with_suffix(target.suffix + ".tmp")
    print(f"downloading {url}")
    with requests.get(url, stream=True, timeout=60) as response:
        response.raise_for_status()
        with tmp.open("wb") as handle:
            for chunk in response.iter_content(chunk_size=1024 * 1024):
                if chunk:
                    handle.write(chunk)
    tmp.replace(target)
    print(f"wrote {target} ({target.stat().st_size:,} bytes)")


def main() -> int:
    load_lab_env()
    months = csv_list("TLC_MONTHS", "2024-01")
    for month in months:
        download(
            f"{TLC_BASE}/trip-data/yellow_tripdata_{month}.parquet",
            RAW_DATA_DIR / f"yellow_tripdata_{month}.parquet",
        )
    download(
        f"{TLC_BASE}/misc/taxi_zone_lookup.csv",
        RAW_DATA_DIR / "taxi_zone_lookup.csv",
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

from __future__ import annotations

import re
import time
from typing import Any
from urllib.parse import quote

import requests


TERMINAL_STATES = {"SUCCEEDED", "FAILED", "CANCELED", "CLOSED"}


def host_url(hostname: str) -> str:
    return hostname if hostname.startswith("https://") else f"https://{hostname}"


def warehouse_id_from_http_path(http_path: str) -> str:
    match = re.search(r"/warehouses/([^/?#]+)", http_path)
    if not match:
        raise SystemExit(
            "DATABRICKS_HTTP_PATH must look like /sql/1.0/warehouses/<warehouse_id> "
            "for Databricks Statement Execution API calls."
        )
    return match.group(1)


def upload_file(*, hostname: str, token: str, local_path, volume_path: str) -> None:
    print(f"upload {local_path.name} -> {volume_path}")
    url = f"{host_url(hostname)}/api/2.0/fs/files{quote(volume_path, safe='/')}"
    with local_path.open("rb") as handle:
        response = requests.put(
            url,
            params={"overwrite": "true"},
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/octet-stream",
            },
            data=handle,
            timeout=300,
        )
    if response.status_code >= 400:
        raise SystemExit(f"Databricks file upload failed ({response.status_code}): {response.text[:500]}")


class DatabricksStatementClient:
    def __init__(self, *, hostname: str, http_path: str, token: str, catalog: str, schema: str):
        self.base_url = host_url(hostname)
        self.warehouse_id = warehouse_id_from_http_path(http_path)
        self.catalog = catalog
        self.schema = schema
        self.headers = {
            "Authorization": f"Bearer {token}",
            "Content-Type": "application/json",
        }

    def execute(self, statement: str) -> dict[str, Any]:
        compact = " ".join(statement.split())
        print(f"sql> {compact[:180]}{'...' if len(compact) > 180 else ''}")
        response = requests.post(
            f"{self.base_url}/api/2.0/sql/statements/",
            headers=self.headers,
            json={
                "warehouse_id": self.warehouse_id,
                "catalog": self.catalog,
                "schema": self.schema,
                "statement": statement,
                "wait_timeout": "10s",
                "on_wait_timeout": "CONTINUE",
                "disposition": "INLINE",
                "format": "JSON_ARRAY",
            },
            timeout=30,
        )
        self._raise_for_error(response, "statement submit")
        payload = response.json()
        statement_id = payload.get("statement_id")
        while self._state(payload) not in TERMINAL_STATES:
            if not statement_id:
                raise SystemExit(f"Databricks statement did not return statement_id: {payload}")
            time.sleep(2)
            response = requests.get(
                f"{self.base_url}/api/2.0/sql/statements/{statement_id}",
                headers=self.headers,
                timeout=30,
            )
            self._raise_for_error(response, "statement poll")
            payload = response.json()
        state = self._state(payload)
        if state != "SUCCEEDED":
            error = payload.get("status", {}).get("error") or payload
            raise SystemExit(f"Databricks statement failed with state {state}: {error}")
        return payload

    @staticmethod
    def rows(payload: dict[str, Any]) -> list[Any]:
        return payload.get("result", {}).get("data_array") or []

    @staticmethod
    def _state(payload: dict[str, Any]) -> str:
        return str(payload.get("status", {}).get("state") or "").upper()

    @staticmethod
    def _raise_for_error(response: requests.Response, operation: str) -> None:
        if response.status_code >= 400:
            raise SystemExit(f"Databricks {operation} failed ({response.status_code}): {response.text[:1000]}")

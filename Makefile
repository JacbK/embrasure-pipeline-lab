SHELL := /bin/bash
PYTHON ?= .venv/bin/python
PIP ?= .venv/bin/pip
DBT ?= .venv/bin/dbt
DBT_TARGET ?= offline
DBT_RUN_TARGET ?= databricks
DBT_COMPILE_FLAGS ?= --no-populate-cache

.PHONY: bootstrap bootstrap-databricks-dbt download-data load-databricks render-embrasure-yaml dbt-parse dbt-compile dbt-test dbt-build smoke-sql clean

bootstrap:
	python3 -m venv .venv
	$(PIP) install --upgrade pip
	$(PIP) install -r requirements.txt
	@test -f .env || cp .env.example .env
	@echo "Created .env from .env.example. Fill Databricks and Embrasure values before loading or rendering."

bootstrap-databricks-dbt:
	$(PIP) install -r requirements-databricks.txt

download-data:
	$(PYTHON) scripts/download_tlc_data.py

load-databricks: download-data
	$(PYTHON) scripts/load_databricks.py

render-embrasure-yaml:
	node scripts/render-embrasure-yaml.mjs

dbt-parse:
	$(DBT) parse --profiles-dir . --target $(DBT_TARGET)

dbt-compile:
	$(DBT) compile --profiles-dir . --target $(DBT_TARGET) $(DBT_COMPILE_FLAGS)

dbt-test:
	$(DBT) test --profiles-dir . --target $(DBT_RUN_TARGET)

dbt-build:
	$(DBT) build --profiles-dir . --target $(DBT_RUN_TARGET) --select marts

smoke-sql:
	$(PYTHON) scripts/smoke_databricks_sql.py

clean:
	rm -rf target logs dbt_packages .generated

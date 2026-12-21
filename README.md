# AutoCare Data Platform

[![Integration tests](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/workflows/integration.yml/badge.svg)](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/workflows/integration.yml) [![Python unit tests](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/workflows/tests.yml/badge.svg)](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/workflows/tests.yml)

**Automotive service analytics across batch, distributed and streaming data warehouse architectures**

AutoCare explores how warehouse architecture changes ingestion latency, analytical queries, operational complexity and scalability. This portfolio edition consolidates a five-member academic project into an independently configurable local demonstration.

> **Verified:** All three Docker-backed integration jobs and the Python unit tests passed on 21 December 2026. [Integration run #2](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/runs/50730624072) · [Unit tests run #2](https://github.com/himanshukawale24/AutoCare-DataPlatform/actions/runs/50730624076). This is a validated demonstration, not a production deployment.

## Automated cloud testing

Open the repository’s **Actions** tab and choose **Integration tests → Run workflow** to validate the three modules on separate hosted Linux runners. Pushes to main also trigger the checks. The workflow generates synthetic data, tests record counts and revenue, exercises SQL queries and refresh behavior, checks Citus worker placement, and verifies Kafka → Spark → ClickHouse ingestion and Grafana provisioning. It cleans up disposable containers and volumes after each job. No Docker installation is required on your computer to run these checks. See workflow logs for actual results; Power BI Desktop and visual dashboard rendering are not covered.

### Verified results

| Check | Result |
|---|---|
| Batch snapshot ETL | 10,000 rows; repeatable refresh to 10,001 rows with matching revenue |
| Distributed warehouse | 100,000 rows; two active workers and repeatable load |
| Streaming ingestion | 100/100 synthetic events received by ClickHouse; revenue reconciled |
| Grafana | Data source and dashboard provisioning API checks passed |
| Python | Six unit tests passed |

The first streaming run exposed an unwritable Spark Ivy dependency cache. The [fix](https://github.com/himanshukawale24/AutoCare-DataPlatform/commit/53bb101c29bdf1972462d89b4bf9a379368abab4) configures an explicit writable cache and detects early container exits. The second run passed without bypassing any integration check. Dashboard visual rendering and production-scale throughput are not verified.

## Architecture

```mermaid
flowchart LR
    A[Synthetic service records] --> B[PostgreSQL operational database]
    B --> C[Python snapshot ETL]
    C --> D[PostgreSQL dimensional warehouse]
    D --> E[OLAP SQL / Power BI]
    A --> F[Citus coordinator]
    F --> G[(Worker 1)]
    F --> H[(Worker 2)]
    A --> I[Kafka event producer]
    I --> J[Apache Kafka]
    J --> K[Spark Structured Streaming]
    K --> L[(ClickHouse)]
    L --> M[Grafana]
```

## Modules

| Architecture | Demonstration | Technologies |
|---|---|---|
| Traditional | 10,000 synthetic jobs, star schema, transactional full snapshot ETL, OLAP queries and refresh validation | PostgreSQL, Python |
| Distributed | 100,000 synthetic jobs, shard distribution, city-wise aggregation and execution plan comparison | PostgreSQL, Citus |
| Streaming | Finite or repeatable event replay, micro-batch transformations, checkpointing and live analytical views | Kafka, Spark, ClickHouse, Grafana |

## Quick start (Windows PowerShell)

Install Docker Desktop with Linux containers, Python 3.12, and Git. From the repository root:

```powershell
Copy-Item .env.example .env
notepad .env
python scripts/generate_demo_data.py
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r traditional/requirements.txt -r streaming/requirements.txt
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

Replace the example credentials in `.env` with your own local-only values before starting Docker. Do not commit that file. Prefer a single module at a time to limit resource use.

### 1. Traditional

```powershell
docker compose --env-file .env -f traditional/docker-compose.yml up -d --wait
$env:AUTOCARE_POSTGRES_PASSWORD = Read-Host "Enter the PostgreSQL password from your .env"
.\.venv\Scripts\python.exe traditional/etl_batch_job.py
Get-Content traditional/sql/olap_queries.sql | docker compose --env-file .env -f traditional/docker-compose.yml exec -T warehouse_db psql -U postgres -d warehouse_db -v ON_ERROR_STOP=1
```

Run the ETL again and compare counts and totals: it replaces the local warehouse snapshot inside one transaction. Insert the additional source row using `traditional/sql/incremental_refresh.sql` against `source_db`, then rerun ETL. This demonstrates refresh, **not incremental change-data capture**.

Power BI can connect to `localhost:5433`, database `warehouse_db`; see [dashboard instructions](docs/powerbi.md).

### 2. Distributed

```powershell
docker compose --env-file .env -f distributed/docker-compose.yml up -d --wait
docker compose --env-file .env -f distributed/docker-compose.yml exec -T coordinator psql -U postgres -d autocare -f /sql/bootstrap.sql
docker compose --env-file .env -f distributed/docker-compose.yml exec -T coordinator psql -U postgres -d autocare -f /sql/shard_inspection.sql
docker compose --env-file .env -f distributed/docker-compose.yml exec -T coordinator psql -U postgres -d autocare -f /sql/performance_comparison.sql
```

The coordinator and workers use an isolated local Docker network and no published ports; the internal trust authentication is unsuitable for production. The cluster is sharded, not configured for replicated high availability. Stopping a worker can cause queries to fail until it is restarted.

### 3. Streaming

```powershell
docker compose --env-file .env -f streaming/docker-compose.yml up -d --build
docker compose --env-file .env -f streaming/docker-compose.yml logs -f spark
```

Wait for Spark streaming to start (first startup pulls Maven dependencies). In a separate PowerShell terminal at the repo root:

```powershell
.\.venv\Scripts\python.exe streaming/producer.py --limit 100 --interval 0.2
docker compose --env-file .env -f streaming/docker-compose.yml exec clickhouse clickhouse-client --user autocare --password
```

In ClickHouse, run `SELECT count() FROM default.services_stream FINAL;`. Open Grafana at http://localhost:3000, user `admin` and the configured Grafana password. The original dashboard queries have been adapted to a provisioned dashboard.

The sink uses a stable event ID and ReplacingMergeTree with FINAL queries to mitigate duplicate deliveries. This is not an exactly-once delivery guarantee; malformed records are filtered and not sent to a dead-letter queue.

### Stop a module

```powershell
docker compose --env-file .env -f traditional/docker-compose.yml down
```

Repeat with the appropriate module path. Named volumes are preserved; do not use `down -v` unless you explicitly want to erase demo state. PostgreSQL init scripts run on fresh volumes only.

## Repository map

- `traditional/` — source/warehouse SQL, ETL and OLAP.
- `distributed/` — Citus setup, sharding and benchmark queries.
- `streaming/` — replay producer, Spark consumer, ClickHouse and Grafana.
- `scripts/` — deterministic dataset generation.
- `tests/` — Python unit tests.
- `docs/` — local validation and limitations.

## Evidence and limitations

The team's original report documents 10K and 100K record experiments, Docker deployment screenshots and Power BI/Grafana demonstrations. This edition intentionally uses a new synthetic dataset and has not reproduced original run metrics. See [validation checklist](docs/validation.md) and [team contributions](CONTRIBUTORS.md).

The original Power BI file and raw Drive CSVs are excluded pending permission and privacy checks. Five zero-byte distributed SQL files were reconstructed, and several existing scripts refactored. All generated credentials are local configuration only; review database and network security before production use.

## License

No open-source redistribution license is declared until all relevant team members and asset owners approve publication.

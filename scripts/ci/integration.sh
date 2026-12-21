#!/usr/bin/env bash
set -euo pipefail
module="${1:?Specify traditional, distributed, or streaming}"
compose=(docker compose -f "$module/docker-compose.yml")
dc() { "${compose[@]}" "$@"; }
export AUTOCARE_POSTGRES_PASSWORD=ci-local-postgres
export AUTOCARE_CLICKHOUSE_PASSWORD=ci-local-clickhouse
export AUTOCARE_GRAFANA_PASSWORD=ci-local-grafana
cleanup() {
  rc=$?
  if (( rc != 0 )); then dc ps -a || true; dc logs --tail=150 || true; fi
  dc down -v --remove-orphans || true
}
trap cleanup EXIT
python scripts/generate_demo_data.py
dc config --quiet
case "$module" in
traditional)
  python -m pip install -r traditional/requirements.txt
  dc up -d --wait --wait-timeout 180
  source_sql() { dc exec -T source_db psql -U postgres -d source_db -v ON_ERROR_STOP=1 "$@"; }
  warehouse_sql() { dc exec -T warehouse_db psql -U postgres -d warehouse_db -v ON_ERROR_STOP=1 "$@"; }
  validate() {
    src=$(source_sql -Atc 'SELECT count(*),sum(amount) FROM vehicle_services')
    dst=$(warehouse_sql -Atc 'SELECT count(*),sum(amount) FROM fact_services')
    [[ "$src" == "$dst" && "$src" == "$1|"* ]]
    echo "Verified $dst (rows | revenue)"
  }
  python traditional/etl_batch_job.py
  validate 10000
  python traditional/etl_batch_job.py
  validate 10000
  source_sql < traditional/sql/incremental_refresh.sql
  python traditional/etl_batch_job.py
  validate 10001
  warehouse_sql < traditional/sql/olap_queries.sql
  ;;
distributed)
  dc up -d --wait --wait-timeout 240
  sql() { dc exec -T coordinator psql -U postgres -d autocare -v ON_ERROR_STOP=1 "$@"; }
  sql -f /sql/bootstrap.sql
  [[ "$(sql -Atc 'SELECT count(*) FROM vehicle_services')" == 100000 ]]
  [[ "$(sql -Atc "SELECT count(*) FROM pg_dist_node WHERE nodename IN ('worker1','worker2') AND isactive")" == 2 ]]
  [[ "$(sql -Atc "SELECT count(DISTINCT nodename) FROM citus_shards WHERE table_name = 'vehicle_services'::regclass")" == 2 ]]
  sql -f /sql/city_analysis.sql
  sql -f /sql/shard_inspection.sql
  sql -f /sql/performance_comparison.sql
  sql -f /sql/bootstrap.sql
  [[ "$(sql -Atc 'SELECT count(*) FROM vehicle_services')" == 100000 ]]
  echo "Verified 100000 rows, two workers and repeatable load"
  ;;
streaming)
  python -m pip install -r streaming/requirements.txt
  dc up -d --wait --wait-timeout 240 kafka clickhouse
  dc exec -T kafka kafka-topics --bootstrap-server kafka:29092 --create --if-not-exists --topic service-events --partitions 1 --replication-factor 1
  dc up -d --build spark grafana
  python streaming/producer.py --limit 100 --interval 0
  check() { dc exec -T clickhouse clickhouse-client --user autocare --password "$AUTOCARE_CLICKHOUSE_PASSWORD" --query "$1"; }
  spark_id=$(dc ps --all --quiet spark)
  [[ -n "$spark_id" ]]
  actual=0
  for attempt in $(seq 1 90); do
    if [[ "$(docker inspect --format '{{.State.Running}}' "$spark_id")" != true ]]; then
      echo 'Spark exited before ingestion completed; see container logs' >&2
      exit 1
    fi
    actual=$(check 'SELECT count() FROM default.services_stream FINAL') || actual=0
    echo "Streaming ingestion: $actual/100 events"
    if [[ "$actual" == 100 ]]; then break; fi
    sleep 5
  done
  if [[ "$actual" != 100 ]]; then
    echo "Timed out waiting for 100 events; received $actual" >&2
    exit 1
  fi
  echo "Verified 100 events through Kafka, Spark and ClickHouse"
  python - <<'PY'
import csv, decimal, subprocess, os
with open("data/AutoCare_Realtime_Events.csv") as f:
    expected = sum(decimal.Decimal(row["amount"]) for row in list(csv.DictReader(f))[:100])
actual = subprocess.check_output(["docker","compose","-f","streaming/docker-compose.yml","exec","-T","clickhouse","clickhouse-client","--user","autocare","--password",os.environ["AUTOCARE_CLICKHOUSE_PASSWORD"],"--query","SELECT sum(amount) FROM default.services_stream FINAL"],text=True).strip()
assert decimal.Decimal(actual) == expected, (actual, expected)
print("Verified streaming revenue:", actual)
PY
  for attempt in $(seq 1 60); do
    if curl -fsS -u "admin:$AUTOCARE_GRAFANA_PASSWORD" http://localhost:3000/api/datasources/uid/autocare-clickhouse > /dev/null; then break; fi
    sleep 5
  done
  curl -fsS -u "admin:$AUTOCARE_GRAFANA_PASSWORD" http://localhost:3000/api/datasources/uid/autocare-clickhouse > /dev/null
  curl -fsS -u "admin:$AUTOCARE_GRAFANA_PASSWORD" http://localhost:3000/api/dashboards/uid/autocare-live > /dev/null
  echo "Verified Grafana data source provisioning"
  ;;
*) echo "Unknown module: $module" >&2; exit 2 ;;
esac

# Validation plan and evidence

## Executed in preparation environment

- Python compilation of scripts and test modules.
- Six unit tests: deterministic synthetic generation, CSV schemas/counts, unique batch IDs, event payload formatting, invalid amount rejection, Grafana provisioning UID consistency.

## Required local integration checks (not executed here)

| Layer | Check | Expected |
|---|---|---|
| Batch | Initial ETL | Source and warehouse counts and total amount match |
| Batch | Rerun unchanged source | No count or revenue change |
| Batch | Insert sample job; refresh | One additional job and corresponding revenue, if not already inserted |
| Distributed | Bootstrap and validation | 100,000 generated records, no duplicate city/id keys |
| Distributed | Shard inspection | Worker nodes registered and shards present |
| Distributed | Query plan benchmark | Save measured results; compare identical aggregates |
| Distributed | Worker outage and recovery | Record actual failure/recovery behavior; do not claim high availability |
| Streaming | Replay 100 events | Compare before/after distinct event count; account for persisted history |
| Streaming | Consumer restarts | Verify checkpoint and duplicate mitigation; record actual behavior |
| Grafana | Dashboard load | Panels connected, visibly updating after producer sends events |

For streaming, measure end-to-end event-to-query visibility using event timestamps and wall-clock ingestion time in a controlled run. This is not yet implemented as an automated benchmark.

## Baseline result template

Record machine specs, Docker image versions and workload configuration. For each run record row count, elapsed time and any errors. Report median and variation across repeated runs rather than a single best measurement. No performance advantage is claimed until these tests are executed.

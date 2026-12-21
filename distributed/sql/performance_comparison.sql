-- Run in one psql session. Same rows, query, and database; no speedup is assumed.
\timing on
CREATE TEMP TABLE services_local AS SELECT * FROM vehicle_services;
ANALYZE services_local;
ANALYZE vehicle_services;
EXPLAIN (ANALYZE, BUFFERS)
SELECT city, service_type, COUNT(*), SUM(amount)
FROM services_local GROUP BY city, service_type;
EXPLAIN (ANALYZE, BUFFERS)
SELECT city, service_type, COUNT(*), SUM(amount)
FROM vehicle_services GROUP BY city, service_type;

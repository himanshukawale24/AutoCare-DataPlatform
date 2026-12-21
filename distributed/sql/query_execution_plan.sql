EXPLAIN (ANALYZE, BUFFERS)
SELECT city, COUNT(*), SUM(amount) FROM vehicle_services GROUP BY city;

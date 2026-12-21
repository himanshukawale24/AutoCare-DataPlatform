\set ON_ERROR_STOP on
CREATE EXTENSION IF NOT EXISTS citus;
SELECT citus_set_coordinator_host('coordinator', 5432);
SELECT citus_add_node('worker1', 5432)
WHERE NOT EXISTS (SELECT 1 FROM pg_dist_node WHERE nodename = 'worker1');
SELECT citus_add_node('worker2', 5432)
WHERE NOT EXISTS (SELECT 1 FROM pg_dist_node WHERE nodename = 'worker2');
CREATE TABLE IF NOT EXISTS vehicle_services (
    id BIGINT NOT NULL, city TEXT NOT NULL, service_type TEXT NOT NULL,
    service_date DATE NOT NULL, amount NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (city, id)
);
SELECT create_distributed_table('vehicle_services', 'city')
WHERE NOT EXISTS (
  SELECT 1 FROM pg_dist_partition WHERE logicalrelid = 'vehicle_services'::regclass
);
CREATE TEMP TABLE staging_services (LIKE vehicle_services INCLUDING DEFAULTS);
COPY staging_services(id, city, service_type, service_date, amount)
FROM '/data/AutoCare_Distributed_100000.csv' WITH (FORMAT csv, HEADER true);
INSERT INTO vehicle_services SELECT * FROM staging_services
ON CONFLICT (city, id) DO NOTHING;
SELECT count(*) AS loaded_records, sum(amount) AS revenue FROM vehicle_services;

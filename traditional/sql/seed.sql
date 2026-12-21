COPY vehicle_services(job_id, customer_name, city, service_type, service_date, amount)
FROM '/data/AutoCare_Traditional_10000.csv' WITH (FORMAT csv, HEADER true);

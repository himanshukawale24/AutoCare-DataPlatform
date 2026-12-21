-- A1: Source Database Table Creation

CREATE TABLE IF NOT EXISTS vehicle_services (
    job_id INTEGER PRIMARY KEY,
    customer_name TEXT,
    city TEXT,
    service_type TEXT,
    service_date DATE,
    amount NUMERIC(12,2)
);

-- Validate record count and total revenue

SELECT COUNT(*) AS total_records,
       SUM(amount) AS total_revenue
FROM vehicle_services;

-- Preview first 10 records

SELECT *
FROM vehicle_services
ORDER BY job_id
LIMIT 10;

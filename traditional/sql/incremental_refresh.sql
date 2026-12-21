-- A6: Insert additional service record

INSERT INTO vehicle_services
(job_id, customer_name, city, service_type, service_date, amount)
VALUES
(10001, 'Customer_NEW', 'Pune', 'Premium', '2026-11-30', 2800)
ON CONFLICT (job_id) DO NOTHING;

-- Verify new record

SELECT *
FROM vehicle_services
WHERE job_id = 10001;

-- Validate updated source totals

SELECT COUNT(*) AS total_records,
       SUM(amount) AS total_revenue
FROM vehicle_services;

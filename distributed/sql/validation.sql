SELECT COUNT(*) AS total_records, SUM(amount) AS revenue FROM vehicle_services;
SELECT city, id, COUNT(*) FROM vehicle_services GROUP BY city,id HAVING COUNT(*) > 1;

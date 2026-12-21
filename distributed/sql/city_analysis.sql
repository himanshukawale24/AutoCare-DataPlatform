SELECT city, COUNT(*) AS service_jobs, SUM(amount) AS revenue
FROM vehicle_services GROUP BY city ORDER BY revenue DESC;

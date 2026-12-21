-- AutoCare | Himanshu | A4

-- 1. Roll-up: month, year and grand total
SELECT
    d.year,
    d.month,
    SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_date d ON f.date_key = d.date_key
GROUP BY ROLLUP(d.year, d.month)
ORDER BY d.year, d.month;

-- 2. Drill-down: October daily revenue
SELECT
    d.year,
    d.month,
    d.day,
    COUNT(*) AS total_jobs,
    SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_date d ON f.date_key = d.date_key
WHERE d.year = 2026 AND d.month = 10
GROUP BY d.year, d.month, d.day
ORDER BY d.day;

-- 3. Slice: October city-wise revenue
SELECT c.city_name, COUNT(*) AS total_jobs,
       SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_city c ON f.city_key = c.city_key
JOIN dim_date d ON f.date_key = d.date_key
WHERE d.month = 10 AND d.year = 2026
GROUP BY c.city_name
ORDER BY total_revenue DESC;

-- 4. City-wise revenue aggregation
SELECT
    c.city_name,
    SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_city c
    ON f.city_key = c.city_key
GROUP BY c.city_name
ORDER BY c.city_name;

-- 5. City and service-type detail
SELECT
    c.city_name,
    s.service_type_name,
    SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_city c
    ON f.city_key = c.city_key
JOIN dim_service_type s
    ON f.service_type_key = s.service_type_key
GROUP BY c.city_name, s.service_type_name
ORDER BY c.city_name, s.service_type_name;

-- 6. Slice: November service-type revenue
SELECT
    s.service_type_name,
    SUM(f.amount) AS total_revenue
FROM fact_services f
JOIN dim_service_type s
    ON f.service_type_key = s.service_type_key
JOIN dim_date d
    ON f.date_key = d.date_key
WHERE d.year = 2026 AND d.month = 11
GROUP BY s.service_type_name
ORDER BY total_revenue DESC;


-- Query 1: Total Service Jobs
SELECT
    count() AS total_jobs
FROM default.services_stream FINAL;


-- Query 2: Total Service Amount
SELECT
    sum(amount) AS total_amount
FROM default.services_stream FINAL;

-- Query 3: City-wise Service Jobs
SELECT
    city,
    count() AS jobs
FROM default.services_stream FINAL
GROUP BY city
ORDER BY jobs DESC;

-- Query 4: Service Type Distribution
SELECT
    service_type,
    count() AS jobs
FROM default.services_stream FINAL
GROUP BY service_type
ORDER BY jobs DESC;

-- Query 5: Real-Time Service Events
SELECT
    toStartOfMinute(event_time) AS time,
    count() AS events
FROM default.services_stream FINAL
WHERE event_time >= now() - INTERVAL 1 HOUR
GROUP BY time
ORDER BY time;

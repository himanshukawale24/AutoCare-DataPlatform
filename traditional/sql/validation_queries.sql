-- Check warehouse connection

SELECT current_database(), current_user;

-- Check available warehouse tables

SELECT table_name
FROM information_schema.tables
WHERE table_schema = 'public'
ORDER BY table_name;

-- Validate warehouse records and revenue

SELECT
    COUNT(*) AS total_records,
    SUM(amount) AS total_revenue
FROM fact_services;


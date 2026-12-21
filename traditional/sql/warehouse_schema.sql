
-- A2: AutoCare Traditional Data Warehouse

-- Date dimension
CREATE TABLE IF NOT EXISTS dim_date (
    date_key SERIAL PRIMARY KEY,
    full_date DATE UNIQUE NOT NULL,
    year INTEGER NOT NULL,
    month INTEGER NOT NULL,
    day INTEGER NOT NULL
);

-- City dimension
CREATE TABLE IF NOT EXISTS dim_city (
    city_key SERIAL PRIMARY KEY,
    city_name TEXT UNIQUE NOT NULL
);

-- Service type dimension
CREATE TABLE IF NOT EXISTS dim_service_type (
    service_type_key SERIAL PRIMARY KEY,
    service_type_name TEXT UNIQUE NOT NULL
);

-- Fact table
CREATE TABLE IF NOT EXISTS fact_services (
    fact_id SERIAL PRIMARY KEY,
    date_key INTEGER NOT NULL,
    city_key INTEGER NOT NULL,
    service_type_key INTEGER NOT NULL,
    amount NUMERIC(12,2) NOT NULL,

    FOREIGN KEY (date_key)
        REFERENCES dim_date(date_key),

    FOREIGN KEY (city_key)
        REFERENCES dim_city(city_key),

    FOREIGN KEY (service_type_key)
        REFERENCES dim_service_type(service_type_key)
);


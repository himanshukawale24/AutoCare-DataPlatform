
import psycopg2
from psycopg2.extras import execute_values
from contextlib import closing
import time
import os

SOURCE_CONFIG = {
    "host": "localhost",
    "port": int(os.getenv("AUTOCARE_SOURCE_PORT", "5434")),
    "database": "source_db",
    "user": "postgres",
    "password": os.environ["AUTOCARE_POSTGRES_PASSWORD"]
}

WAREHOUSE_CONFIG = {
    "host": "localhost",
    "port": int(os.getenv("AUTOCARE_WAREHOUSE_PORT", "5433")),
    "database": "warehouse_db",
    "user": "postgres",
    "password": os.environ["AUTOCARE_POSTGRES_PASSWORD"]
}


def run_etl():
    start_time = time.time()

    print("=" * 50)
    print("AUTOCARE BATCH SNAPSHOT ETL")
    print("=" * 50)

    # 1. EXTRACT
    with closing(psycopg2.connect(**SOURCE_CONFIG)) as source:
        with source.cursor() as cursor:
            cursor.execute("""
                SELECT job_id, customer_name, city,
                       service_type, service_date, amount
                FROM vehicle_services
                ORDER BY job_id
            """)
            records = cursor.fetchall()

    source_count = len(records)
    source_total = sum(row[5] for row in records)

    print("\nEXTRACT PHASE")
    print("Extracted records:", source_count)
    print("Source total amount:", source_total)

    if not records:
        raise ValueError("Source table is empty")

    # 2. TRANSFORM
    dates = sorted({row[4] for row in records})
    cities = sorted({row[2] for row in records})
    services = sorted({row[3] for row in records})

    date_rows = [
        (d, d.year, d.month, d.day)
        for d in dates
    ]

    print("\nTRANSFORM PHASE")
    print("Unique dates:", len(dates))
    print("Unique cities:", len(cities))
    print("Unique service types:", len(services))

    # 3. LOAD
    with closing(psycopg2.connect(**WAREHOUSE_CONFIG)) as warehouse:
        with warehouse:
            with warehouse.cursor() as cursor:

                # Transactional full snapshot refresh for the local demo warehouse
                cursor.execute("""
                    TRUNCATE TABLE
                        fact_services,
                        dim_date,
                        dim_city,
                        dim_service_type
                    RESTART IDENTITY
                """)

                # Load date dimension
                execute_values(cursor, """
                    INSERT INTO dim_date
                    (full_date, year, month, day)
                    VALUES %s
                """, date_rows)

                # Load city dimension
                execute_values(cursor, """
                    INSERT INTO dim_city (city_name)
                    VALUES %s
                """, [(city,) for city in cities])

                # Load service dimension
                execute_values(cursor, """
                    INSERT INTO dim_service_type
                    (service_type_name)
                    VALUES %s
                """, [(s,) for s in services])

                # Look up dimension keys
                cursor.execute("""
                    SELECT full_date, date_key
                    FROM dim_date
                """)
                date_keys = dict(cursor.fetchall())

                cursor.execute("""
                    SELECT city_name, city_key
                    FROM dim_city
                """)
                city_keys = dict(cursor.fetchall())

                cursor.execute("""
                    SELECT service_type_name,
                           service_type_key
                    FROM dim_service_type
                """)
                service_keys = dict(cursor.fetchall())

                # Prepare fact records
                fact_rows = [
                    (
                        date_keys[row[4]],
                        city_keys[row[2]],
                        service_keys[row[3]],
                        row[5]
                    )
                    for row in records
                ]

                # Load fact table
                execute_values(cursor, """
                    INSERT INTO fact_services
                    (date_key, city_key,
                     service_type_key, amount)
                    VALUES %s
                """, fact_rows, page_size=1000)

                # Validate loaded data
                cursor.execute("""
                    SELECT COUNT(*), SUM(amount)
                    FROM fact_services
                """)

                loaded_count, warehouse_total = cursor.fetchone()

                print("\nLOAD PHASE")
                print("Loaded records:", loaded_count)
                print("Warehouse total amount:", warehouse_total)

                if loaded_count != source_count:
                    raise ValueError("Record count mismatch")

                if warehouse_total != source_total:
                    raise ValueError("Revenue total mismatch")

    print("\nVALIDATION")
    print("Record counts: MATCH")
    print("Revenue totals: MATCH")
    print("ETL completed successfully")
    print("Execution time:",
          round(time.time() - start_time, 2), "seconds")


if __name__ == "__main__":
    try:
        run_etl()
    except Exception as error:
        print("ETL FAILED:", error)
        raise


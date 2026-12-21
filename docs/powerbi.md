# Power BI dashboard

The original teammate-submitted Power BI report includes Himanshu's OLAP reporting and refresh tests. Its PBIX binary is not included in this portfolio edition pending a data and redistribution review.

On Windows, open Power BI Desktop and connect to PostgreSQL:
- Host: localhost:5433
- Database: warehouse_db
- User: postgres
- Password: configured local value (do not save it in Git)

Import fact_services, dim_date, dim_city and dim_service_type. Join each dimension key (one) to the corresponding fact foreign key (many). Create total jobs (COUNTROWS), total revenue (SUM of amount), monthly revenue trend, service-type distribution and city-wise revenue visuals. Add year/month filters. Run the refresh demo described in the README and compare the dashboard totals to validation_queries.sql.

Do not publish a report containing private data or connection credentials.

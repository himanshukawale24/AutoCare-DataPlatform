CREATE TABLE IF NOT EXISTS default.services_stream (
    event_id String,
    city String,
    service_type String,
    amount Decimal(12,2),
    event_time DateTime64(3, 'UTC')
)
ENGINE = ReplacingMergeTree
ORDER BY event_id;

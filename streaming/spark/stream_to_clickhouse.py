"""Consume Kafka events and persist bounded micro-batches in ClickHouse."""
import os
from datetime import timezone
from pyspark.sql import SparkSession
from pyspark.sql.functions import col, from_json, to_timestamp
from pyspark.sql.types import StructType, StructField, StringType, DecimalType
import clickhouse_connect

spark = (SparkSession.builder.appName("AutoCareKafkaToClickHouse")
         .config("spark.sql.session.timeZone", "UTC").getOrCreate())
spark.sparkContext.setLogLevel("WARN")
schema = StructType([StructField(name, StringType(), True)
                     for name in ("event_id", "city", "service_type", "amount", "event_time")])
events = (spark.readStream.format("kafka")
          .option("kafka.bootstrap.servers", "kafka:29092")
          .option("subscribe", "service-events").option("startingOffsets", "earliest")
          .option("maxOffsetsPerTrigger", 5000).load()
          .select(from_json(col("value").cast("string"), schema).alias("data"))
          .select("data.*")
          .withColumn("amount", col("amount").cast(DecimalType(12, 2)))
          .withColumn("event_time", to_timestamp(col("event_time")))
          .filter(col("event_id").isNotNull() & col("city").isNotNull()
                  & col("service_type").isNotNull() & (col("amount") >= 0)
                  & col("event_time").isNotNull()))

def write_to_clickhouse(batch_df, batch_id):
    client = clickhouse_connect.get_client(
        host="clickhouse", port=8123, username="autocare",
        password=os.environ["AUTOCARE_CLICKHOUSE_PASSWORD"])
    try:
        rows = []
        for row in batch_df.toLocalIterator():
            rows.append((row.event_id, row.city, row.service_type, row.amount,
                         row.event_time.replace(tzinfo=timezone.utc)))
            if len(rows) >= 1000:
                client.insert("default.services_stream", rows, column_names=["event_id","city","service_type","amount","event_time"])
                rows = []
        if rows:
            client.insert("default.services_stream", rows, column_names=["event_id","city","service_type","amount","event_time"])
        print(f"Processed batch {batch_id}", flush=True)
    finally:
        client.close()

(events.writeStream.foreachBatch(write_to_clickhouse).outputMode("append")
 .option("checkpointLocation", "/tmp/autocare-checkpoint")
 .start().awaitTermination())

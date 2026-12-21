FROM apache/spark:3.5.5
USER root
RUN pip install --no-cache-dir clickhouse-connect==0.8.15
COPY stream_to_clickhouse.py /opt/autocare/stream_to_clickhouse.py
RUN mkdir -p /tmp/autocare-checkpoint && chown -R 185:0 /tmp/autocare-checkpoint /opt/autocare
USER 185

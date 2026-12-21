"""Replay synthetic service events once (or loop explicitly)."""
import argparse
import csv
import json
import time
from datetime import datetime, timezone
from decimal import Decimal
from pathlib import Path
from uuid import uuid4

def event_from_row(row, event_id=None, now=None):
    city = row["city"].strip()
    service = row["service_type"].strip()
    amount = Decimal(row["amount"])
    if not city or not service or not amount.is_finite() or amount < 0:
        raise ValueError("Invalid event")
    return {"event_id": event_id or str(uuid4()), "city": city,
            "service_type": service, "amount": str(amount.quantize(Decimal("0.01"))),
            "event_time": (now or datetime.now(timezone.utc)).isoformat()}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--csv", type=Path, default=Path(__file__).resolve().parents[1] / "data/AutoCare_Realtime_Events.csv")
    parser.add_argument("--broker", default="localhost:9092")
    parser.add_argument("--interval", type=float, default=0.2)
    parser.add_argument("--loop", action="store_true")
    parser.add_argument("--limit", type=int)
    args = parser.parse_args()
    if args.interval < 0 or (args.limit is not None and args.limit < 1):
        parser.error("interval must be non-negative and limit positive")
    from kafka import KafkaProducer
    producer = KafkaProducer(bootstrap_servers=[args.broker], acks="all",
                             value_serializer=lambda value: json.dumps(value).encode())
    sent = 0
    try:
        while True:
            with args.csv.open(newline="", encoding="utf-8-sig") as handle:
                for row in csv.DictReader(handle):
                    event = event_from_row(row)
                    producer.send("service-events", value=event).get(timeout=15)
                    sent += 1
                    if args.limit and sent >= args.limit:
                        return
                    time.sleep(args.interval)
            if not args.loop:
                return
    finally:
        producer.flush()
        producer.close()
        print(f"Published {sent} events")

if __name__ == "__main__":
    main()

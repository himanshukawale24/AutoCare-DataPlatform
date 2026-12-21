"""Generate deterministic, synthetic AutoCare datasets; no real personal data."""
import argparse
import csv
import random
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CITIES = ("Pune", "Mumbai", "Nagpur", "Nashik", "Akola")
SERVICES = ("Basic", "Premium", "Repair", "Inspection", "Wheel Alignment")

def rows(count, seed=42):
    rng = random.Random(seed)
    for n in range(1, count + 1):
        yield (n, f"Demo Customer {n:06}", rng.choice(CITIES),
               rng.choice(SERVICES), (date(2026, 10, 1) + timedelta(days=rng.randrange(61))).isoformat(),
               f"{rng.randint(40000, 1000000)/100:.2f}")

def generate(folder, batch=10000, distributed=100000, events=250):
    folder.mkdir(parents=True, exist_ok=True)
    plans = [
        ("AutoCare_Traditional_10000.csv", ("job_id", "customer_name", "city", "service_type", "service_date", "amount"),
         rows(batch)),
        ("AutoCare_Distributed_100000.csv", ("id", "city", "service_type", "service_date", "amount"),
         ((n, city, service, day, amount) for n, _, city, service, day, amount in rows(distributed))),
        ("AutoCare_Realtime_Events.csv", ("city", "service_type", "amount"),
         ((city, service, amount) for _, _, city, service, _, amount in rows(events))),
    ]
    for name, header, data in plans:
        with (folder / name).open("w", newline="", encoding="utf-8") as handle:
            writer = csv.writer(handle)
            writer.writerow(header)
            writer.writerows(data)
    return [folder / p[0] for p in plans]

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "data")
    parser.add_argument("--batch", type=int, default=10000)
    parser.add_argument("--distributed", type=int, default=100000)
    parser.add_argument("--events", type=int, default=250)
    args = parser.parse_args()
    if min(args.batch, args.distributed, args.events) < 1:
        parser.error("record counts must be positive")
    for path in generate(args.output, args.batch, args.distributed, args.events):
        print(path.name)

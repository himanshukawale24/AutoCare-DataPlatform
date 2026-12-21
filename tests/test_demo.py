import csv
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path
from scripts.generate_demo_data import generate, rows
from streaming.producer import event_from_row

class DemoTests(unittest.TestCase):
    def test_deterministic_generator(self):
        self.assertEqual(list(rows(5)), list(rows(5)))
    def test_csv_shapes_and_counts(self):
        with tempfile.TemporaryDirectory() as name:
            paths = generate(Path(name), 10, 15, 6)
            for path, count, fields in zip(paths, (10, 15, 6), (6, 5, 3)):
                with path.open(newline="") as handle:
                    data = list(csv.reader(handle))
                self.assertEqual(len(data), count + 1)
                self.assertTrue(all(len(line) == fields for line in data))
    def test_unique_batch_ids(self):
        values = list(rows(100))
        self.assertEqual(len({r[0] for r in values}), 100)
    def test_event_format(self):
        val = event_from_row({"city":" Pune ","service_type":"Basic","amount":"120.50"},
                             event_id="demo", now=datetime(2026,12,21,tzinfo=timezone.utc))
        self.assertEqual(val["amount"],"120.50")
        self.assertEqual(val["city"],"Pune")
        self.assertEqual(val["event_id"],"demo")
    def test_invalid_event(self):
        for amount in ("-1", "NaN", "Infinity"):
            with self.subTest(amount=amount), self.assertRaises(ValueError):
                event_from_row({"city":"Pune","service_type":"Basic","amount":amount})
    def test_dashboards_reference_provisioned_datasource(self):
        import json
        dashboard = json.loads(Path("streaming/grafana/dashboards/autocare.json").read_text())
        self.assertEqual(len(dashboard["panels"]), 6)
        self.assertTrue(all(p["datasource"]["uid"] == "autocare-clickhouse" for p in dashboard["panels"]))

if __name__ == "__main__":
    unittest.main()

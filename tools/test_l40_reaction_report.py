"""Receipt integrity tests; never modify a flight or frozen balance evidence."""
import gzip
import json
from pathlib import Path
import unittest

from l40_reaction_report import validate_timing


def timing_row(ms=300, submitted=403):
    ticks = ms * 60 // 1000
    applied = max(0, submitted - ticks)
    observed = ticks if applied else -1
    return {
        "seconds": round(submitted / 60, 3),
        "primary_fire_seconds": round(applied / 60, 3),
        "reaction": {
            "delay_ticks": ticks, "submitted": submitted, "applied": applied,
            "pending": min(submitted, ticks), "violations": 0,
            "first_applied_tick": observed, "min_delay": observed,
            "max_delay": observed,
        },
    }


class ReactionReceiptTests(unittest.TestCase):
    def test_valid_both_profiles_and_short_flight(self):
        for ms in (150, 300):
            for count in (1, 9, 18, 19, 403):
                with self.subTest(ms=ms, submitted=count):
                    validate_timing(timing_row(ms, count), ms)

    def test_positive_duration_with_empty_or_shortened_command_stream_rejected(self):
        # Every internal FIFO field is coherent; only independent elapsed
        # flight duration exposes an omitted command stream or partial one.
        for count in (0, 17, 200):
            row = timing_row(submitted=count)
            row["seconds"] = 6.717
            with self.subTest(submitted=count), self.assertRaises(ValueError):
                validate_timing(row, 300)

    def test_impossible_count_and_types_rejected(self):
        for field in ("delay_ticks", "submitted", "applied", "pending", "violations",
                      "first_applied_tick", "min_delay", "max_delay"):
            row = timing_row()
            row["reaction"][field] = float(row["reaction"][field])
            with self.subTest(field=field), self.assertRaises(ValueError):
                validate_timing(row, 300)
        row = timing_row()
        row["reaction"]["violations"] = False
        with self.assertRaises(ValueError):
            validate_timing(row, 300)
        with self.assertRaises(ValueError):
            validate_timing(timing_row(submitted=-1), 300)

    def test_invalid_time_or_wrong_latency_rejected(self):
        for field in ("seconds", "primary_fire_seconds"):
            for invalid in (float("nan"), float("inf"), -1, True, "6.7", None):
                row = timing_row()
                row[field] = invalid
                with self.subTest(field=field, invalid=invalid), self.assertRaises(ValueError):
                    validate_timing(row, 300)
        for delay in (0, 150, 301, 300.0):
            with self.subTest(delay=delay), self.assertRaises(ValueError):
                validate_timing(timing_row(), delay)

    def test_archived_matched_rows_are_unchanged_and_accepted(self):
        evidence = Path(__file__).resolve().parents[1] / "docs/design/evidence"
        for name in ("base-difficulty/L40-300ms-Completed-rows.jsonl.gz", "base-difficulty/L41-Completed-rows.jsonl.gz",
                     "base-difficulty/L42-Completed-rows.jsonl.gz", "cyclic-flight/V9-Completed-entry-rows.jsonl.gz"):
            with self.subTest(archive=name), gzip.open(evidence / name, "rt", encoding="utf-8") as source:
                rows = [json.loads(line) for line in source]
                self.assertEqual(len(rows), 1296)
                for row in rows:
                    validate_timing(row, 300)


if __name__ == "__main__":
    unittest.main()

"""Replay actual openings and check rejection of fabricated reach and actor evidence."""
from copy import deepcopy
from pathlib import Path
import unittest

from entry_damage_continuity_report import read_logs
from entry_opening_lane_report import analyze, verify_windows

EVIDENCE = Path(__file__).resolve().parents[1] / "docs/design/evidence/entry-opening-placement"


class EntryOpeningLaneTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = read_logs([EVIDENCE / "orbital.log.gz", EVIDENCE / "colony.log.gz"])

    def test_matched_flights(self):
        results = {(r["cohort"], r["arm"]): r for r in analyze(self.rows)}
        self.assertEqual(results[0, "plasma_spreader"]["stage"], "censored")
        self.assertEqual(results[0, "fan_placement"]["stage"], "clear")
        self.assertGreater(results[3, "committed_lane"]["seconds"], results[3, "crossline_cannon"]["seconds"])

    def test_reject_reach_flip(self):
        row = deepcopy(next(r for r in self.rows if r["arm"] == "committed_lane"))
        candidate = next(c for w in row["opening_windows"] for c in w["candidates"])
        candidate["reachable"] = not candidate["reachable"]
        with self.assertRaisesRegex(ValueError, "Forged reach classification"):
            verify_windows(row)

    def test_reject_wrong_actor(self):
        row = deepcopy(next(r for r in self.rows if r["arm"] == "fan_placement"))
        row["opening_windows"][0]["id"] += "_altered"
        with self.assertRaisesRegex(ValueError, "actual visible damageable actor"):
            verify_windows(row)


if __name__ == "__main__":
    unittest.main()

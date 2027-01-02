"""Mutate receipts from the actual Orbital Normal flight, preserving actor IDs."""
from copy import deepcopy
from pathlib import Path
import unittest

from entry_damage_continuity_report import read_logs, report, validate

EVIDENCE = Path(__file__).resolve().parents[1] / "docs/design/evidence/entry-damage-continuity"


class EntryDamageContinuityTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.rows = read_logs([EVIDENCE / "orbital-normal.log.gz"])
        cls.by_arm = {row["arm"]: row for row in cls.rows}

    def test_actual_three_arms(self):
        result = {row["arm"]: row for row in report(self.rows)}
        self.assertEqual(
            [result[a]["median_longest_damage_gap_s"] for a in ("pulse_cannon", "crossline_cannon", "persistent")],
            [0.117, 6.475, 7.842],
        )
        self.assertEqual(result["plasma_spreader"]["stage"], "censored")
        self.assertEqual(result["threadbeam"]["shot_objects"], 0)

    def test_reject_wrong_fifo_or_visibility_switch(self):
        row = deepcopy(self.by_arm["persistent"])
        row["decisions"][18]["applied_x"] += 0.5
        with self.assertRaisesRegex(ValueError, "Exact queued steering"):
            validate(row)
        row = deepcopy(self.by_arm["persistent"])
        for previous, current in zip(row["decisions"], row["decisions"][1:]):
            if previous["selected"] in current["targetable"]:
                current["selected"] = -1
                break
        else:
            self.fail("No persistent targetable command in the real witness")
        with self.assertRaisesRegex(ValueError, "Persistent visible target switched"):
            validate(row)

    def test_reject_projectile_and_actor_misattribution(self):
        row = deepcopy(self.by_arm["crossline_cannon"])
        row["shots"][0]["decision_tick"] += 1
        with self.assertRaisesRegex(ValueError, "applied command witness"):
            validate(row)
        row = deepcopy(self.by_arm["crossline_cannon"])
        accepted = next(e for e in row["impacts"] if e["kind"] == "actor" and e["before"] > e["after"])
        accepted["id"] += "_edited"
        with self.assertRaisesRegex(ValueError, "Invalid physical actor"):
            validate(row)

    def test_reject_censor_relabel_and_source_change(self):
        row = deepcopy(self.by_arm["plasma_spreader"])
        row["stage"] = "defeat"
        with self.assertRaisesRegex(ValueError, "Incorrect terminal outcome"):
            validate(row)
        row = deepcopy(self.by_arm["crossline_cannon"])
        row["certificate_hash"] = "0" * 64
        with self.assertRaisesRegex(ValueError, "Mismatched actual packet source"):
            report([row, self.by_arm["persistent"]])


if __name__ == "__main__":
    unittest.main()

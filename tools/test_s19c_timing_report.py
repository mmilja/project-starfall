import json
import unittest
from pathlib import Path

import s19c_timing_report as timing


def line(prefix, row):
    return prefix + json.dumps(row, sort_keys=True)


def proof(timing_enabled=True):
    rows = []
    total = 0
    for mode_idx, (mode, root_base, floor) in enumerate(timing.MODES):
        end_rank = 1
        for idx, route in enumerate(timing.ROUTES):
            rank = max(floor[idx], end_rank)
            end_rank = rank + 1
            q = 300 if mode_idx in (2, 3) else 200
            original = {"route": route, "seed": f"{root_base + idx:032x}", "rank": rank,
                        "end_tier": end_rank, "clear": True, "alive": True, "timeout": False,
                        "mouse": idx % 2 == 1, "style": "careful", "seconds": 150.25,
                        "quiet": 2.5, "source_q": q, "settled_q": q}
            rows += [line("R16 row ", original),
                     f"R38 mode={mode} route={route} seconds=150.25 quiet=2.5" +
                     ("" if mode_idx == 0 else f" q={q}")]
            if timing_enabled:
                sample = {"mode": mode, "route": route, "index": idx, "seed": original["seed"],
                          "entry_rank": rank, "end_rank": end_rank, "seconds": 150.25,
                          "quiet": 2.5, "source_q": q, "settled_q": q,
                          "launch_us": 20, "retry_us": 0 if mode_idx == 0 else 10,
                          "prep_us": 30, "flight_bank_us": 100, "postflight_us": 5}
                sample["total_us"] = sum(sample[key] for key in timing.PHASES)
                total += sample["total_us"]
                rows.append(line("S19c TIMING ROW ", sample))
    rows += [
        "Q14 actual tuned terminal witnesses=24 failures=0",
        "Q08 actual Orbital hull witnesses=4 failures=0",
        "S09d2 actual four-mode rank carry stages=24 links=20 failures=0",
        "R48b actual four mode source stages=24 bolts=1149 kinds=6 failures=0",
        "R38 actual four mode clears=24 max_delta=0.000 worst_quiet=2.500 failures=0",
        "S19c actual four mode strategy clears=24 max_delta=0.000 worst_quiet=2.500 failures=0",
    ]
    if timing_enabled:
        rows.append(line("S19c TIMING TOTAL ", {"rows": 24, "campaign_us": total + 100,
                                                "stage_total_us": total, "other_us": 100, "failures": 0}))
    return "\n".join(rows) + "\n"


class S19cTimingTests(unittest.TestCase):
    def test_exact_baseline_matched_and_phase_totals(self):
        result = timing.report(proof(), proof(False))
        self.assertTrue(result["matched_predecessor"])
        self.assertEqual(len(result["rows"]), 24)
        self.assertEqual(len(result["slowest_stages"]), 5)
        self.assertEqual(result["phase_totals_us"]["retry_us"], 180)
        self.assertEqual(result["aggregate"]["other_us"], 100)
        self.assertEqual(result["aggregate"]["stage_total_us"], sum(result["phase_totals_us"].values()))
        self.assertEqual(result["proof_sha256"], timing.proof(proof(False))[1])

    def test_missing_duplicate_unmatched_proof_and_bad_time_rejected(self):
        original = proof()
        timing_line = next(row for row in original.splitlines() if row.startswith("S19c TIMING ROW "))
        for bad in (
            original.replace(timing_line + "\n", "", 1),
            original.replace(timing_line + "\n", timing_line + "\n" + timing_line + "\n", 1),
            original.replace('"flight_bank_us": 100', '"flight_bank_us": -100', 1),
            original.replace('"postflight_us": 5', '"postflight_us": 6', 1),
            original.replace('"entry_rank": 3', '"entry_rank": 4', 1),
            original.replace('"source_q": 200', '"source_q": 300', 1),
            original.replace('"seed": "000000000000000000000000000005dd"', '"seed": "000000000000000000000000000005de"', 1),
            original.replace('"other_us": 100', '"other_us": 101', 1),
            original.replace("S09d2 actual four-mode rank carry stages=24 links=20 failures=0",
                             "S09d2 actual four-mode rank carry stages=24 links=19 failures=0"),
            original + "SCRIPT ERROR: artificial\n",
            original.replace('"flight_bank_us": 100', '"flight_bank_us": 100, "flight_bank_us": 100', 1),
        ):
            with self.subTest(bad=bad[:80]):
                with self.assertRaises((ValueError, TypeError)):
                    timing.report(bad)

    def test_reject_actual_evidence_mismatch_despite_valid_timing_partition(self):
        text = proof()
        candidate = text.replace('"style": "careful"', '"style": "careful", "extra_metric": 1', 1)
        self.assertEqual(len(timing.report(candidate)["rows"]), 24)
        with self.assertRaises(ValueError):
            timing.report(candidate, proof(False))

    def test_self_consistent_marker_does_not_override_original_pacing(self):
        original = proof()
        for bad in (
            original.replace("max_delta=0.000", "max_delta=0.124"),
            original.replace("worst_quiet=2.500", "worst_quiet=3.717"),
            original.replace('"quiet": 2.5', '"quiet": 4.5').replace("quiet=2.5", "quiet=4.5")
                    .replace("worst_quiet=2.500", "worst_quiet=4.500"),
            original.replace('"source_q": 300', '"source_q": 200')
                    .replace('"settled_q": 300', '"settled_q": 200').replace("q=300", "q=200"),
            original.replace("R38 actual four mode clears=24 max_delta=0.000",
                             "R38 actual four mode clears=24 max_delta=0.001"),
        ):
            with self.subTest(bad=bad[:80]):
                with self.assertRaises((ValueError, TypeError)):
                    timing.report(bad)

    def test_exact_hosted_601_receipt_and_consistent_mutations(self):
        fixture = Path(__file__).resolve().parents[1] / "docs/design/evidence/rc7-measurable-c05-ci"
        original = (fixture / "S19c-601-markers.txt").read_text(encoding="utf-8")
        expected = json.loads((fixture / "S19c-601-Timing.json").read_text(encoding="utf-8"))
        self.assertEqual(timing.report(original), expected)

        def mutate_row(idx, **updates):
            lines = original.splitlines()
            original_index = [i for i, row in enumerate(lines) if row.startswith("R16 row ")][idx]
            actual = timing.decode(lines[original_index][len("R16 row "):])
            actual.update(updates)
            lines[original_index] = line("R16 row ", actual)
            label_idx = next(i for i in range(original_index + 1, len(lines)) if lines[i].startswith("R38 mode="))
            mode, route, _, _, q = timing.ROW_MODE.fullmatch(lines[label_idx]).groups()
            lines[label_idx] = (f"R38 mode={mode} route={route} seconds={actual['seconds']} quiet={actual['quiet']}"
                                + ("" if q is None else f" q={actual['source_q']}"))
            timing_idx = next(i for i in range(label_idx + 1, len(lines)) if lines[i].startswith("S19c TIMING ROW "))
            observed = timing.decode(lines[timing_idx][len("S19c TIMING ROW "):])
            observed.update(updates)
            lines[timing_idx] = line("S19c TIMING ROW ", observed)
            return "\n".join(lines) + "\n"

        cases = {
            "forged_delta_both": original.replace("max_delta=0.124", "max_delta=0.125"),
            "forged_quiet_both": original.replace("worst_quiet=3.717", "worst_quiet=3.716"),
            "inconsistent_aggregate_markers": original.replace(
                "R38 actual four mode clears=24 max_delta=0.124",
                "R38 actual four mode clears=24 max_delta=0.125"),
            "self_consistent_quiet_above_limit": mutate_row(0, quiet=4.5).replace(
                "worst_quiet=3.717", "worst_quiet=4.500"),
            "self_consistent_dense_source_q_not_higher": mutate_row(18, source_q=1, settled_q=1),
            "self_consistent_duration_delta_above_limit": mutate_row(
                18, seconds=expected["rows"][0]["seconds"] * 1.25, source_q=3000, settled_q=3000
            ).replace("max_delta=0.124", "max_delta=0.250"),
        }
        for name, bad in cases.items():
            with self.subTest(case=name):
                with self.assertRaises(ValueError):
                    timing.report(bad)

    def test_original_proof_not_inferred_from_telemetry(self):
        with self.assertRaises(ValueError):
            timing.report("\n".join(line for line in proof().splitlines() if line.startswith("S19c TIMING")))


if __name__ == "__main__":
    unittest.main()

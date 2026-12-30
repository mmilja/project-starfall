import sys
import tempfile
import unittest
from pathlib import Path
from benchmark_rc7_headless_pairs import PAIRS, ROOT, case_actions, run_batch, run_command, verify
from run_rc7_headless_pair_gate import require_passed, run_required_pair
from unittest.mock import patch


class HeadlessPairBenchmarkTest(unittest.TestCase):
    def test_exact_gate_markers(self):
        good = ('S13b2 actual Hive return clears=2 failures=0',
                'S13c actual Hive demo clears=2 collected=1 banked=1 failures=0',
                'L02 encounter actual clears=24 visible=11 bolt_peak_sum=9 failures=0',
                'L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=0')
        markers = [m for pair in PAIRS.values() for _, m in pair]
        for marker, line in zip(markers, good):
            self.assertTrue(verify(0, line + '\nERROR: 2 resources still in use at exit\n', marker))
            self.assertFalse(verify(1, line, marker))
            self.assertFalse(verify(0, line + '\nSCRIPT ERROR: bad\n', marker))
            self.assertFalse(verify(0, line + '\nERROR: real failure\n', marker))
            self.assertFalse(verify(0, line.replace('failures=0', 'failures=1'), marker))

    def test_real_synthetic_pair_and_isolated_environment(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            argv = [sys.executable, '-c', "import os;print(os.environ['APPDATA']);print('READY')"]
            actions = [lambda i=i: run_command(argv, '^READY$', work / f'{i}.log', work) for i in range(2)]
            for workers in (1, 2):
                result = run_batch(actions, workers)
                self.assertTrue(result['passed'])
                self.assertEqual(len(result['cases']), 2)
                self.assertNotEqual((work / '0.log').read_text().splitlines()[0], (work / '1.log').read_text().splitlines()[0])
                self.assertGreater(result['wall_seconds'], 0)

    def test_real_failing_process_does_not_cancel_other(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            failed = [sys.executable, '-c', "print('READY');raise SystemExit(4)"]
            good = [sys.executable, '-c', "print('READY')"]
            actions = [lambda: run_command(failed, '^READY$', work / 'fail.log', work),
                       lambda: run_command(good, '^READY$', work / 'good.log', work)]
            for workers in (1, 2):
                result = run_batch(actions, workers)
                self.assertFalse(result['passed'])
                self.assertEqual([x['passed'] for x in result['cases']], [False, True])
                self.assertEqual(result['cases'][0]['returncode'], 4)
                self.assertTrue((work / 'good.log').exists())


class RequiredHeadlessPairTest(unittest.TestCase):
    def test_exact_argv_marker_mapping(self):
        expected = {
            "hive": [("s13b2_hive_return_campaign_smoke.gd", "^S13b2 actual Hive return clears=2 failures=0$"), ("s13c_hive_equipment_demo_smoke.gd", "^S13c actual Hive demo clears=2 collected=1 banked=1 failures=0$")],
            "lab": [("l02_encounter_lab_smoke.gd", "^L02 encounter actual clears=24 visible=[1-9][0-9]* bolt_peak_sum=[1-9][0-9]* failures=0$"), ("l39_calibrated_lab_smoke.gd", "^L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=0$")],
        }
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            godot = work / "godot-console.exe"
            for pair, entries in expected.items():
                with patch("benchmark_rc7_headless_pairs.run_command") as run:
                    run.return_value = {"passed": True}
                    result = run_batch(case_actions(godot, pair, work, "required"), 2)
                    self.assertTrue(result["passed"])
                    self.assertCountEqual([c.args for c in run.call_args_list],
                        [([str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(ROOT / "tools" / script), "res://rc/private_core_entry.tscn"], marker, work / f"required-{Path(script).stem}.log", ROOT) for script, marker in entries])

    def test_required_pair_both_execute_and_emit_logs_on_failure(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            out = work / "out"
            def synthetic(godot, pair, output, prefix):
                return [lambda code=code: run_command([sys.executable, "-c", f"print('READY');raise SystemExit({code})"], "^READY$", output / f"{prefix}-{code}.log", work) for code in (4, 0)]
            with patch("builtins.print") as printed:
                result = run_required_pair(Path(sys.executable), "hive", out, actions=synthetic)
            self.assertFalse(result["passed"])
            self.assertEqual([x["passed"] for x in result["cases"]], [False, True])
            self.assertEqual({p.name for p in out.glob("*.log")}, {"required-4.log", "required-0.log"})
            self.assertTrue(any("required-4.log" in str(c.args) for c in printed.call_args_list))
            self.assertTrue(any("required-0.log" in str(c.args) for c in printed.call_args_list))
            with self.assertRaises(RuntimeError):
                require_passed(result)

    def test_required_pair_both_pass(self):
        for pair in PAIRS:
            with tempfile.TemporaryDirectory() as work:
                work = Path(work)
                def synthetic(godot, pair, output, prefix):
                    return [lambda i=i: run_command([sys.executable, "-c", "print('READY')"], "^READY$", output / f"{prefix}-{i}.log", work) for i in range(2)]
                result = run_required_pair(Path(sys.executable), pair, work / "out", actions=synthetic)
                self.assertTrue(result["passed"])
                self.assertEqual(len(result["cases"]), 2)
                require_passed(result)


if __name__ == '__main__':
    unittest.main()

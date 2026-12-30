import sys
import tempfile
import unittest
from pathlib import Path
from benchmark_rc7_headless_pairs import PAIRS, run_batch, run_command, verify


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


if __name__ == '__main__':
    unittest.main()

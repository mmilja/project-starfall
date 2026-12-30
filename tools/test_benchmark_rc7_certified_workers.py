import hashlib
from pathlib import Path
import tempfile
import unittest

from benchmark_rc7_certified_workers import WORK_PREFIX, compare_trials, snapshot, run_staged_import
from rc7_certified_sources_package import INDEX_DIR, INDEX_NAME, canonical_json


class TestCertifiedWorkerBenchmark(unittest.TestCase):
    def timing(self, times):
        times = iter(times)
        calls, receipts = [], []
        def trial(workers):
            calls.append(workers)
            return {"wall_ms": next(times)}
        gains, recommended = compare_trials(trial, receipts.append)
        return calls, receipts, gains, recommended

    def test_no_repeat_when_small_or_exact_margin(self):
        for elapsed in [99, 85, 100, 110]:
            calls, receipts, gains, recommended = self.timing([100, elapsed])
            self.assertEqual(calls, [2,4])
            self.assertEqual(len(receipts), 2)
            self.assertFalse(recommended)

    def test_repeat_counterbalanced_and_significant(self):
        calls, receipts, gains, recommended = self.timing([100,70,80,100])
        self.assertEqual(calls, [2,4,4,2])
        self.assertEqual(len(receipts), 4)
        self.assertTrue(recommended)

    def test_repeat_must_confirm(self):
        calls, receipts, gains, recommended = self.timing([100,70,90,100])
        self.assertEqual(calls, [2,4,4,2])
        self.assertFalse(recommended)

    def test_failure_does_not_finish(self):
        calls = []
        def trial(workers):
            if workers == 4:
                raise RuntimeError("Injected generation failure")
            return {"wall_ms":100}
        with self.assertRaises(RuntimeError):
            compare_trials(trial, calls.append)
        self.assertEqual(len(calls), 1)

    def test_disposable_stage_matches_existing_import_guard(self):
        with tempfile.TemporaryDirectory(prefix=WORK_PREFIX) as d:
            work = Path(d)
            stage = work/"game"
            stage.mkdir()
            (stage/"project.godot").touch()
            self.assertEqual(run_staged_import(lambda: "imported", stage, work), "imported")

    def test_snapshot_actual_bytes_and_inventory(self):
        with tempfile.TemporaryDirectory() as d:
            stage = Path(d)
            root = stage/INDEX_DIR
            root.mkdir(parents=True)
            entries = []
            for i in range(48):
                name = f"{i}.cgraph"
                data = str(i).encode()
                (root/name).write_bytes(data)
                entries.append({"file":name,"bytes":len(data),"sha256":hashlib.sha256(data).hexdigest()})
            index = {"entries":entries}
            encoded = canonical_json(index)
            (root/INDEX_NAME).write_bytes(encoded)
            proof = {"roots":48,"index_sha256":hashlib.sha256(encoded).hexdigest()}
            first = snapshot(stage,index,proof)
            self.assertEqual(first, snapshot(stage,index,proof))
            (root/"0.cgraph").write_bytes(b"x")
            with self.assertRaises(ValueError):
                snapshot(stage,index,proof)
            (root/"0.cgraph").write_bytes(b"0")
            (root/"unexpected").touch()
            with self.assertRaises(ValueError):
                snapshot(stage,index,proof)
            (root/"unexpected").unlink()
            (root/INDEX_NAME).write_bytes(encoded+b"\n")
            with self.assertRaises(ValueError):
                snapshot(stage,index,proof)

if __name__ == "__main__":
    unittest.main()

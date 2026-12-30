import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from packaging_timing import PackagingTiming


class PackagingTimingTest(unittest.TestCase):
    def test_numeric_phases_and_proof_unchanged(self):
        ticks = iter([10, 15, 35, 40])
        proof = {"pack_sha256": "a" * 64, "exe_sha256": "b" * 64, "native_verified": True}
        before = proof.copy()
        identity = {"commit": "1" * 40, "tree": "2" * 40, "game_tree": "3" * 40, "engine": "4.7.2"}
        with tempfile.TemporaryDirectory() as directory:
            out = Path(directory)
            timer = PackagingTiming("native", identity, clock=lambda: next(ticks), enabled=True)
            timer.mark("archive")
            timer.mark("import")
            timer.emit(out, proof)
            value = json.loads((out / "packaging-timing.json").read_text())
            self.assertEqual(value["phases"], [{"phase":"archive","elapsed_ns":5},{"phase":"import","elapsed_ns":20},{"phase":"final_bookkeeping","elapsed_ns":5}])
            self.assertEqual(value["total_elapsed_ns"], 30)
            self.assertEqual(proof, before)
            self.assertEqual(value["pack_sha256"], before["pack_sha256"])
            self.assertEqual(value["exe_sha256"], before["exe_sha256"])
            self.assertNotIn("native_verified", value)
            self.assertEqual({k:value[k] for k in identity}, identity)

    def test_disabled_no_clock_or_file(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch("builtins.print") as printed:
                timer=PackagingTiming("source",{},clock=lambda: self.fail("disabled clock"),enabled=False)
                timer.mark("archive")
                timer.emit(Path(directory))
            self.assertFalse(printed.called)
            self.assertEqual(list(Path(directory).iterdir()), [])

    def test_source_no_package_claim_and_write_error_nonfatal(self):
        with tempfile.TemporaryDirectory() as directory:
            timer=PackagingTiming("source",{},clock=lambda:24,enabled=True)
            timer.emit(Path(directory))
            value=json.loads((Path(directory)/"packaging-timing.json").read_text())
            self.assertNotIn("pack_sha256",value)
            self.assertNotIn("exe_sha256",value)
            with patch("builtins.print") as printed:
                timer.emit(Path(directory)/"missing")
            self.assertIn("unavailable",printed.call_args.args[0])


if __name__ == "__main__":
    unittest.main()

import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock
from benchmark_rc7_menu_scale_inventory import CASES, ENGINE_VERSION, read_identity, require_parity, run_trial, sha, verify
from test_verify_rc7_fit_source_inventory import evidence, rows, roadmap_rows

class Benchmark(unittest.TestCase):
    def test_both_original_witnesses(self):
        for scale in (100,125,150,175):
            self.assertEqual(verify(evidence(rows(scale)),"fit-source",scale)[0],16)
            roadmap="\n".join(roadmap_rows(scale)+["ROADMAP READ failures=0"])
            self.assertEqual(verify(roadmap,"roadmap",scale)[0],8)
    def test_reject_error_and_duplicates(self):
        roadmap=roadmap_rows(100)
        bad=[roadmap[0]]*8+["ROADMAP READ failures=0"]
        with self.assertRaises(ValueError):verify("\n".join(bad),"roadmap",100)
        with self.assertRaises(ValueError):verify(evidence(rows(100))+"\nSCRIPT ERROR: test","fit-source",100)
    def test_reject_invalid_worker_count_and_case_order(self):
        for workers, cases in ((0, CASES), (3, CASES), (2, []), (2, CASES[::-1]),
                               (2, [CASES[0], CASES[0]]), (2, [("roadmap", 200)])):
            with self.assertRaises(ValueError):
                run_trial(None, None, None, None, "no-run", workers, cases)

    def test_exact_packed_build_identity(self):
        identity={"commit":"a"*40,"tree":"b"*40,"game_tree":"c"*40,"engine":ENGINE_VERSION}
        with tempfile.TemporaryDirectory() as name:
            folder=Path(name);pack=folder/"ProjectStarfall.pck";pack.write_bytes(b"matched bytes")
            manifest={**identity,"pack_sha256":sha(pack.read_bytes()),"isolated_export_entry_verified":True}
            def check(data, expected=identity["commit"]):
                (folder/"Build.json").write_text(json.dumps(data))
                with mock.patch("benchmark_rc7_menu_scale_inventory.subprocess.check_output",side_effect=[identity[key] for key in ("commit","tree","game_tree","engine")]), \
                        mock.patch("benchmark_rc7_menu_scale_inventory.subprocess.run"):
                    return read_identity(folder/"godot",pack,expected)
            self.assertEqual(check(manifest)["pack_sha256"],manifest["pack_sha256"])
            for key, bad in {"commit":"d"*40,"tree":"d"*40,"game_tree":"d"*40,
                             "pack_sha256":"d"*64,"isolated_export_entry_verified":False}.items():
                with self.assertRaises(ValueError):check({**manifest,key:bad})
            with self.assertRaises(ValueError):check(manifest,"d"*40)
            pack.write_bytes(b"changed actual bytes")
            with self.assertRaises(ValueError):check(manifest)

    def test_strict_identity_and_order(self):
        baseline={"records":[{"case":c,"normalized":str(c),"raw":str(c),"n":8 if c[0]=="roadmap" else 16} for c in CASES]}
        require_parity(baseline,baseline)
        modified={"records":[dict(row) for row in baseline["records"]]}
        modified["records"][0]["normalized"]="not unchanged"
        with self.assertRaises(ValueError):require_parity(baseline,modified)
        with self.assertRaises(ValueError):require_parity(baseline,{"records":baseline["records"][::-1]})
        modified={"records":[dict(row) for row in baseline["records"]]}
        modified["records"][1]["raw"]="different full output"
        with self.assertRaises(ValueError):require_parity(baseline,modified)
        modified={"records":[dict(row) for row in baseline["records"]]}
        modified["records"][2]["n"]=7
        with self.assertRaises(ValueError):require_parity(modified,modified)

if __name__=="__main__":
    unittest.main()

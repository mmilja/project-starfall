import unittest
from benchmark_rc7_menu_scale_inventory import CASES, require_parity, verify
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
    def test_strict_identity_and_order(self):
        baseline={"records":[{"case":c,"normalized":str(c),"n":8 if c[0]=="roadmap" else 16} for c in CASES]}
        require_parity(baseline,baseline)
        modified={"records":[dict(row) for row in baseline["records"]]}
        modified["records"][0]["normalized"]="not unchanged"
        with self.assertRaises(ValueError):require_parity(baseline,modified)
        with self.assertRaises(ValueError):require_parity(baseline,{"records":baseline["records"][::-1]})

if __name__=="__main__":
    unittest.main()

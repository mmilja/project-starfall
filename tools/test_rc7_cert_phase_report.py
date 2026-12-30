import copy
import json
import unittest
from rc7_cert_phase_report import KEYS,collect

class TestCertPhaseReport(unittest.TestCase):
    def setUp(self):
        self.rows=[{"route":str(i//8),"root":str(i),"phases_ms":{k:1.0 for k in KEYS}} for i in range(48)]
        self.proof={"roots":48,"timings":[{"route":r["route"],"root":r["root"]} for r in self.rows],
                    "source_commit":"c","source_tree":"t","game_tree":"g","engine":"e"}

    def logs(self,rows):
        return ["\n".join("CERTIFIED PHASES "+json.dumps(row) for row in rows)]

    def test_exact_coverage(self):
        report=collect(self.proof,self.logs(self.rows))
        self.assertEqual(report["roots"],48)
        self.assertTrue(all(v==48 for v in report["phase_sum_ms"].values()))

    def test_invalid_missing_duplicates(self):
        altered=copy.deepcopy(self.rows)
        altered[0]["phases_ms"][next(iter(KEYS))]=float("nan")
        for rows in [self.rows[:-1],self.rows+[self.rows[0]],altered]:
            with self.assertRaises(ValueError):
                collect(self.proof,self.logs(rows))

if __name__=="__main__":
    unittest.main()

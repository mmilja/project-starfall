import copy
import json
import unittest
from rc7_cert_phase_report import KEYS, collect
from rc7_certified_sources_package import ROUTES


class TestCertPhaseReport(unittest.TestCase):
    def setUp(self):
        self.rows=[{"route":route,"root":f"{8*i+j:032x}","phases_ms":{k:1.0 for k in KEYS}}
                   for i,route in enumerate(ROUTES) for j in range(8)]
        self.proof={"roots":48,"timings":[{"route":r["route"],"root":r["root"],"proof_ms":6.1,
                    "decode_ms":.1,"encode_ms":.1,"decoded_proof_ms":4.1} for r in self.rows],
                    "source_commit":"c","source_tree":"t","game_tree":"g","engine":"e",
                    "workers":2,"shard_ms":{route:90 for route in ROUTES},"wall_ms":300}

    def logs(self,rows,parents=None):
        parent_lines=["CERTIFIED TIME "+json.dumps(row) for row in (self.proof["timings"] if parents is None else parents)]
        phase_lines=["CERTIFIED PHASES "+json.dumps(row) for row in rows]
        return ["\n".join(parent_lines+phase_lines)]

    def test_exact_coverage(self):
        report=collect(self.proof,self.logs(self.rows))
        self.assertEqual(report["roots"],48)
        self.assertTrue(all(v==48 for v in report["phase_sum_ms"].values()))
        self.assertEqual(report["unattributed_enclosing_ms"],{"proof_ms":4.8,"decoded_proof_ms":4.8})
        self.assertEqual(report["worker_observation"]["slot_occupancy"],.9)
        self.assertTrue(all(v==83.2 for v in report["actual_shard_root_spans_ms"].values()))
        self.assertEqual(report["unattributed_shard_process_total_ms"],40.8)

    def test_invalid_missing_duplicates(self):
        altered=copy.deepcopy(self.rows)
        altered[0]["phases_ms"][next(iter(KEYS))]=float("nan")
        for rows in [self.rows[:-1],self.rows+[self.rows[0]],altered]:
            with self.assertRaises(ValueError):
                collect(self.proof,self.logs(rows))

    def test_enclosing_original_log_binding(self):
        parents=copy.deepcopy(self.proof["timings"])
        parents[0]["proof_ms"] += 1
        for rows in [parents,parents[:-1],parents+[parents[0]]]:
            with self.assertRaises(ValueError):
                collect(self.proof,self.logs(self.rows,rows))

    def test_subphase_larger_than_parent_and_workload(self):
        altered=copy.deepcopy(self.rows)
        altered[0]["phases_ms"]["strategy_compile_ms"]=100
        with self.assertRaisesRegex(ValueError,"exceed enclosing"):
            collect(self.proof,self.logs(altered))
        self.proof["wall_ms"]=1
        with self.assertRaisesRegex(ValueError,"worker-slot"):
            collect(self.proof,self.logs(self.rows))

    def test_consistent_root_claim_exceeding_one_shard_rejected(self):
        # Both supplied proof and raw parent marker agree; the only failure
        # is that total root spans now exceed the measured containing shard.
        self.proof["timings"][0]["proof_ms"] += 8
        with self.assertRaisesRegex(ValueError,"actual shard process time"):
            collect(self.proof,self.logs(self.rows))

    def test_duplicate_raw_key_rejected(self):
        lines=self.logs(self.rows)
        first=lines[0].replace('"proof_ms": 6.1','"proof_ms": 6.1, "proof_ms": 6.1',1)
        with self.assertRaises(ValueError):
            collect(self.proof,[first])


if __name__=="__main__":
    unittest.main()

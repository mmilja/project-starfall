import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from benchmark_rc7_authored_source_lanes import CASES, LANES, Q, ROOTS, RANK, VISIBLE, MODES, ROUTES, command, proof, run_arm, verify_trials


def raw_fixture(index):
    rows=[]
    for j,mode in enumerate(MODES):
        for partial in ((False,True) if index==0 else (False,)):
            row={"route":ROUTES[index],"seed":f"{ROOTS[j]+index:032x}","alive":True,
                 "clear":not partial,"timeout":partial,"source_q":Q[index][j],
                 "settled_q":10 if partial else Q[index][j],"seconds":100 if partial else 150,
                 "rank":RANK[index][j],"end_tier":5}
            rows.append("R16 row "+json.dumps(row))
            if index==0:
                pre=f"{mode} {'n04_center' if partial else 'careful'} visible={VISIBLE[index]} commits={2 if partial else 0}"
            else:
                pre=f"{mode} visible={VISIBLE[index]}"
            rows.append(f"V{10+index} live {pre} clear={'false' if partial else 'true'} seconds={row['seconds']} q={Q[index][j]}")
    return ("\n".join(rows+[CASES[index][1][1:-1]])+"\n").encode()


class AuthoredSourceTests(unittest.TestCase):
    def test_exact_arguments_and_lane_inventory(self):
        with tempfile.TemporaryDirectory() as work:
            root=Path(work).resolve(); godot=root/"godot";calls=[]
            def run(argv,marker,path,cwd):
                calls.append((argv,marker,path.name,cwd));return {"passed":True}
            for parallel in (False,True):
                calls.clear()
                receipt=run_arm(godot,root,"test",parallel,runner=run,root=root)
                self.assertTrue(receipt["passed"])
                self.assertEqual(len(calls),6)
                for case in CASES:
                    argv=command(godot,case,root)
                    matched=[x for x in calls if x[0]==argv]
                    self.assertEqual(len(matched),1)
                    self.assertEqual(matched[0][1],case[1])
                    self.assertEqual(argv[:4],[str(godot),"--headless","--path","game"])
                    self.assertEqual(len(argv),9 if case[2] else 6)
                    self.assertEqual("--fixed-fps" in argv,case[2])
                    self.assertEqual("res://rc/private_core_entry.tscn" in argv,case[2])
            self.assertEqual(sorted(i for lane in LANES for i in lane),list(range(6)))

    def test_live_and_source_proof_mutations(self):
        for i in range(len(CASES)):
            raw=raw_fixture(i)
            self.assertEqual(proof(raw,i),hashlib.sha256(raw).hexdigest())
            with self.assertRaises(ValueError):proof(raw.replace(b"failures=0",b"failures=1"),i)
        for i in range(len(CASES)):
            raw=raw_fixture(i)
            with self.assertRaises(ValueError):proof(raw.replace(b'"settled_q": ',b'"bad_q": ',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'R16 row ',b'WRONG row ',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'clear=true seconds=150',b'clear=true seconds=151',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'"rank": ',b'"wrong_rank": ',1),i)

    def test_counterbalanced_receipts_fail_closed(self):
        with tempfile.TemporaryDirectory() as work:
            o=Path(work);trials=[]
            for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
                trial={"index":i,"order":list(order)}
                for arm in order:
                    rows=[]
                    for j,case in enumerate(CASES):
                        raw=raw_fixture(j);p=o/f"{i}-{arm}-{Path(case[0]).stem}.log";p.write_bytes(raw)
                        rows.append({"log":p.name,"passed":True,"returncode":0,"seconds":1,
                                     "log_sha256":hashlib.sha256(raw).hexdigest()})
                    trial[arm]={"wall_seconds":10 if arm=="serial" else 7,"passed":True,"cases":rows}
                trials.append(trial)
            result=verify_trials(trials,o);self.assertTrue(result["material_both_arms"])
            self.assertEqual(result["bounded_orbital_control_rows_per_arm"],4)
            altered=copy.deepcopy(trials)
            altered[0]["parallel"]["cases"][0]["seconds"]=0
            with self.assertRaises(ValueError):verify_trials(altered,o)
            altered=copy.deepcopy(trials)
            p=o/altered[0]["parallel"]["cases"][1]["log"]
            p.write_bytes(p.read_bytes().replace(b'"end_tier": 5',b'"end_tier": 6',1))
            altered[0]["parallel"]["cases"][1]["log_sha256"]=hashlib.sha256(p.read_bytes()).hexdigest()
            with self.assertRaises(ValueError):verify_trials(altered,o)


if __name__=="__main__":
    unittest.main()

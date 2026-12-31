import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from benchmark_rc7_mode_presentation import CASES, LANES, LIVE, Q_NORMAL, Q_EXPERT, ROUTES, command, proof, run_arm, verify_trials


def raw_fixture(index):
    rows=[]
    if index in LIVE:
        prefix,key,commits,slots=LIVE[index]
        paid=Q_NORMAL if index==1 else Q_EXPERT
        first=0x4a9d if index==3 else 0x4b01
        for i,route in enumerate(ROUTES):
            for partial in (True,False):
                row={"route":route,"seed":f"{first+i:032x}","alive":True,
                     "clear":not partial,"timeout":partial,"source_q":paid[i],
                     "settled_q":10 if partial else paid[i],"seconds":60 if partial else 150,
                     "rank":3 if partial else 5,"end_tier":5 if partial else 6}
                rows.append("R16 row "+json.dumps(row))
            rows.append(f"{prefix}{route} slot={slots[i]} {key}={commits[i]} clear=true seconds=150 q={paid[i]}")
    return ("\n".join(rows+[CASES[index][1][1:-1]])+"\n").encode()


class ModePresentationTests(unittest.TestCase):
    def test_exact_arguments_and_lane_inventory(self):
        with tempfile.TemporaryDirectory() as work:
            root=Path(work).resolve(); godot=root/"godot";calls=[]
            def run(argv,marker,path,cwd):
                calls.append((argv,marker,path.name,cwd));return {"passed":True}
            for parallel in (False,True):
                calls.clear()
                receipt=run_arm(godot,root,"test",parallel,runner=run,root=root)
                self.assertTrue(receipt["passed"])
                self.assertEqual(len(calls),5)
                for case in CASES:
                    argv=command(godot,case,root)
                    matched=[x for x in calls if x[0]==argv]
                    self.assertEqual(len(matched),1)
                    self.assertEqual(matched[0][1],case[1])
                    self.assertEqual(argv[:4],[str(godot),"--headless","--path","game"])
                    self.assertEqual(len(argv),9 if case[2] else 6)
                    self.assertEqual("--fixed-fps" in argv,case[2])
                    self.assertEqual("res://rc/private_core_entry.tscn" in argv,case[2])
            self.assertEqual(sorted(i for lane in LANES for i in lane),list(range(5)))

    def test_live_and_source_proof_mutations(self):
        for i in range(len(CASES)):
            raw=raw_fixture(i)
            self.assertEqual(proof(raw,i),hashlib.sha256(raw).hexdigest())
            with self.assertRaises(ValueError):proof(raw.replace(b"failures=0",b"failures=1"),i)
        for i in LIVE:
            raw=raw_fixture(i)
            with self.assertRaises(ValueError):proof(raw.replace(b'"settled_q": ',b'"bad_q": ',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'R16 row ',b'WRONG row ',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'clear=true seconds=150',b'clear=true seconds=151',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'"rank": 5',b'"rank": 4',1),i)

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
            self.assertEqual(result["bounded_partial_rows_per_arm"],18)
            altered=copy.deepcopy(trials)
            altered[0]["parallel"]["cases"][0]["seconds"]=0
            with self.assertRaises(ValueError):verify_trials(altered,o)
            altered=copy.deepcopy(trials)
            p=o/altered[0]["parallel"]["cases"][1]["log"]
            p.write_bytes(p.read_bytes().replace(b'"seconds": 60',b'"seconds": 61',1))
            altered[0]["parallel"]["cases"][1]["log_sha256"]=hashlib.sha256(p.read_bytes()).hexdigest()
            with self.assertRaises(ValueError):verify_trials(altered,o)


if __name__=="__main__":
    unittest.main()

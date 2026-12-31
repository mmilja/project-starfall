import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from benchmark_rc7_expert_profile_tail import CASES, LANES, command, proof, run_arm, verify_trials, ROUTES

MARKERS = [case[1][1:-1] for case in CASES]


def trace(route,seed,q):
    return {"route":route,"seed":f"{seed:032x}","alive":True,"clear":True,"timeout":False,
            "source_q":q,"settled_q":q,"seconds":100,"rank":3,"end_tier":5}


def raw_fixture(index):
    rows=[]
    flights=[]
    if index in (0,1):
        rows=[trace(r,101+i,q) for i,(r,q) in enumerate(zip(ROUTES,(656,772,776,1120,1362,1265)))]
        for j in range(12):
            flights.append({"alive":True,"complete":True,"banked":False,"diagnostic":False,
                            "primary":("threadbeam","crossline_cannon")[index],
                            "seed_root":f"{(2,52)[j%2]:032x}","initial_tier":10+j//2,"resolved_q":358})
    if index==8:
        rows=[trace(r,s,q) for r,s,q in zip(("orbital_defense","dead_colony","dead_colony"),(1539,1544,1541),(720,859,859))]
    if index==9:
        rows=[trace(r,s,q) for r,s,q in zip(ROUTES[:4]+("the_hive",),(1539,1540,1541,1544,1543),(720,859,841,1195,1195))]
    lines=["R16 row "+json.dumps(r) for r in rows]+["C25r trace "+json.dumps(r) for r in flights]
    if flights: lines.append(("X06 actual flights ","X07 actual flights ")[index]+json.dumps(
        [{**r,"tier_cap":15,"unbanked":True} for r in flights]))
    return ("\n".join(lines+[MARKERS[index]])+"\n").encode()


class TailTests(unittest.TestCase):
    def test_exact_arguments_and_lane_inventory(self):
        with tempfile.TemporaryDirectory() as work:
            root=Path(work).resolve()
            godot=root/"godot"
            calls=[]
            def run(argv,marker,path,cwd):
                calls.append((argv,marker,path.name,cwd))
                return {"passed":True}
            for parallel in (False,True):
                calls.clear()
                receipt=run_arm(godot,root,"test",parallel,runner=run,root=root)
                self.assertTrue(receipt["passed"])
                self.assertEqual(len(calls),10)
                for case in CASES:
                    argv=command(godot,case,root)
                    matched=[x for x in calls if x[0]==argv]
                    self.assertEqual(len(matched),1)
                    self.assertEqual(matched[0][1],case[1])
                    self.assertEqual(argv[:7],[str(godot),"--headless","--path","game","--fixed-fps","60","--script"])
                    self.assertEqual(len(argv),9 if case[2] else 8)
            self.assertEqual(sorted(i for lane in LANES for i in lane),list(range(10)))

    def test_actual_proof_mutations(self):
        for i in range(len(CASES)):
            raw=raw_fixture(i)
            self.assertEqual(proof(raw,i),hashlib.sha256(raw).hexdigest())
            with self.assertRaises(ValueError):proof(raw.replace(b"failures=0",b"failures=1"),i)
        for i in (0,1,8,9):
            raw=raw_fixture(i)
            with self.assertRaises(ValueError):proof(raw.replace(b'"settled_q": ',b'"bad_q": ',1),i)
            with self.assertRaises(ValueError):proof(raw.replace(b'R16 row ',b'WRONG row ',1),i)
        raw=raw_fixture(0)
        with self.assertRaises(ValueError):proof(raw.replace(b'"tier_cap": 15',b'"tier_cap": 14',1),0)

    def test_observed_cleanup_trailer_kept_in_raw_hash(self):
        raw=raw_fixture(7)
        trailer=(b"WARNING: 2 ObjectDB instances were leaked at exit (run with `--verbose` for details).\n"
                 b"   at: cleanup (core/object/object.cpp:2536)\n"
                 b"ERROR: 1 resources still in use at exit (run with --verbose for details).\n"
                 b"   at: clear (core/io/resource.cpp:822)\n")
        self.assertNotEqual(proof(raw+trailer,7),proof(raw,7))
        with self.assertRaises(ValueError):proof(raw+trailer+b"extra unexpected output\n",7)

    def test_counterbalanced_receipts_fail_closed(self):
        with tempfile.TemporaryDirectory() as work:
            o=Path(work)
            trials=[]
            for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
                trial={"index":i,"order":list(order)}
                for arm in order:
                    rows=[]
                    for j,case in enumerate(CASES):
                        raw=raw_fixture(j)
                        p=o/f"{i}-{arm}-{Path(case[0]).stem}.log";p.write_bytes(raw)
                        rows.append({"log":p.name,"passed":True,"returncode":0,"seconds":1,
                                     "log_sha256":hashlib.sha256(raw).hexdigest()})
                    trial[arm]={"wall_seconds":10 if arm=="serial" else 7,"passed":True,"cases":rows}
                trials.append(trial)
            result=verify_trials(trials,o)
            self.assertTrue(result["material_both_arms"])
            self.assertEqual(result["actual_weapon_control_flights_per_arm"],24)
            altered=copy.deepcopy(trials)
            altered[0]["parallel"]["cases"][0]["seconds"]=0
            with self.assertRaises(ValueError):verify_trials(altered,o)
            altered=copy.deepcopy(trials)
            p=o/altered[0]["parallel"]["cases"][0]["log"]
            p.write_bytes(p.read_bytes().replace(b'"seconds": 100',b'"seconds": 101',1))
            altered[0]["parallel"]["cases"][0]["log_sha256"]=hashlib.sha256(p.read_bytes()).hexdigest()
            with self.assertRaises(ValueError):verify_trials(altered,o)


if __name__=="__main__":
    unittest.main()

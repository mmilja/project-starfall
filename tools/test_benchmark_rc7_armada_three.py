import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import benchmark_rc7_armada_three as b


def original(index):
    routes=b.PREFIX_ROUTES+("final_armada",)*(2 if index==2 else 3)
    roots=b.PREFIX_SEEDS+((f"{2:032x}",f"{4:032x}",f"{4:032x}") if index==1 else
        (f"{1546:032x}",f"{1547:032x}") if index==2 else (f"{1546:032x}",f"{1547:032x}",f"{1547:032x}"))
    rows=[]
    for pos,(route,seed) in enumerate(zip(routes,roots)):
        partial=index!=2 and pos==6
        q=b.SOURCE_Q[pos] if pos<5 else 1312
        rows.append("R16 row "+json.dumps({"route":route,"seed":seed,"alive":True,
                                         "clear":not partial,"timeout":partial,"seconds":100,
                                         "rank":3,"end_tier":7,"source_q":q,"settled_q":42 if partial else q}))
    return ("Godot Engine v4.7.2.stable.official.ed1daf0bf\n"+"\n".join(rows)+"\n"+
            b.CASES[index][1].strip("^$")+"\n").encode()


def trials(out):
    samples=[]
    for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
        trial={"index":i,"order":list(order)}
        for arm in order:
            cases=[]
            for idx,(script,_) in enumerate(b.CASES):
                name=f"{i}-{arm}-{Path(script).stem}.log";raw=original(idx)
                (out/name).write_bytes(raw)
                cases.append({"log":name,"passed":True,"returncode":0,"log_sha256":hashlib.sha256(raw).hexdigest()})
            trial[arm]={"passed":True,"cases":cases,"wall_seconds":3.0 if arm=="serial" else 1.8}
        samples.append(trial)
    return samples


class ArmadaBenchTests(unittest.TestCase):
    def test_exact_arguments_and_existing_full_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            path=(Path(temp)/"Godot editor.exe").resolve()
            path.touch()
            workflow=(b.ROOT/".github/workflows/windows-full-playtest.yml").read_text()
            for script,marker in b.CASES:
                argv=b.command(path,script)
                self.assertEqual(argv[:7],[str(path),"--headless","--path","game","--fixed-fps","60","--script"])
                self.assertEqual(Path(argv[7]).name,script)
                self.assertEqual(argv[8:],["res://rc/private_core_entry.tscn"])
                self.assertIn("tools/"+script,workflow)
                self.assertIn(marker,workflow)

    def test_counterbalanced_raw_parity_and_rejection(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);samples=trials(path)
            proof=b.verify_trials(samples,path)
            self.assertTrue(proof["material_both_arms"])
            self.assertEqual(proof["full_stage_clears_per_arm"],21)
            self.assertEqual(proof["bounded_partial_rows_per_arm"],2)
            for alter in (
                lambda s:s[0]["serial"]["cases"].pop(),
                lambda s:s[0]["serial"]["cases"][0].update(returncode=1),
                lambda s:s[1].update(order=["serial","parallel"]),
            ):
                candidate=copy.deepcopy(samples);alter(candidate)
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file=path/samples[1]["parallel"]["cases"][0]["log"];raw=file.read_bytes()
            for changed in (
                raw.replace(b'"timeout": true',b'"timeout": false'),
                raw.replace(b'"clear": false',b'"clear": true'),
                raw.replace(b'"source_q": 720',b'"source_q": 719',1),
                raw.replace(b'"seconds": 100',b'"seconds": 101',1),
                raw.replace(b"failures=0",b"failures=1"),
            ):
                file.write_bytes(changed);candidate=copy.deepcopy(samples)
                candidate[1]["parallel"]["cases"][0]["log_sha256"]=hashlib.sha256(changed).hexdigest()
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file.write_bytes(raw)

    def test_three_original_commands_and_logs(self):
        calls=[]
        def runner(argv,marker,path,root):
            calls.append((Path(argv[7]).name,marker,path.name))
            return {"passed":True}
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp).resolve()
            result=b.run_batch(b.actions(path/"Godot editor.exe",path,"parallel",runner),3)
        self.assertTrue(result["passed"])
        self.assertEqual(set(calls),{(script,marker,"parallel-"+Path(script).stem+".log")
                                     for script,marker in b.CASES})


if __name__=="__main__":
    unittest.main()

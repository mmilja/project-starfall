import copy
import json
from pathlib import Path
import tempfile
import unittest

import benchmark_rc7_bullet_expert_tail as b


def original(index):
    total,clears,_=b.COUNTS[index]
    lines=[]
    for i in range(total):
        ok=i<clears
        lines.append("R16 row "+json.dumps({"alive":True,"clear":ok,"timeout":not ok,
                                          "source_q":100,"settled_q":100 if ok else 1}))
    if index==0:
        lines.extend(["R35 actual fixed row"]*24)
        lines.extend(["R35 entry fixed row"]*6)
        lines.append("R35 matched pressure fixed witness")
    for marker in b.CASES[index][1]:
        lines.append(marker.strip("^$").replace("[0-9.]+","1.0").replace("[0-9]+","1"))
    return ("\n".join(lines)+"\n").encode()


def samples(path):
    trials=[]
    for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
        trial={"index":i,"order":list(order)}
        for arm in order:
            rows=[]
            for idx,(script,_,_) in enumerate(b.CASES):
                name=f"{i}-{arm}-{Path(script).stem}.log";raw=original(idx)
                (path/name).write_bytes(raw)
                rows.append({"log":name,"passed":True,"returncode":0,"seconds":.5,"log_sha256":b.sha(raw)})
            trial[arm]={"wall_seconds":3. if arm=="serial" else 2.,"cases":rows,"passed":True}
        trials.append(trial)
    return trials


class BulletExpertTailTests(unittest.TestCase):
    def test_exact_arguments_and_existing_full_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            path=(Path(temp)/"Godot editor.exe").resolve();path.touch()
            workflow=(b.ROOT/".github/workflows/windows-full-playtest.yml").read_text()
            for script,markers,extra in b.CASES:
                argv=b.command(path,(script,markers,extra))
                self.assertEqual(argv[:7],[str(path),"--headless","--path","game","--fixed-fps","60","--script"])
                self.assertEqual(Path(argv[7]).name,script);self.assertEqual(argv[8:],["res://rc/private_core_entry.tscn",*extra])
                self.assertIn("tools/"+script,workflow)
                for marker in markers:self.assertIn(marker,workflow)
            self.assertIn("res://rc/private_core_entry.tscn -- --strategy-matrix-mode=1",workflow)

    def test_raw_parity_and_failed_marker_mutations(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);values=samples(path)
            check=b.verify_trials(values,path)
            self.assertEqual(check["actual_clears_per_arm"],39)
            self.assertEqual(check["intentional_bounded_rows_per_arm"],3)
            self.assertTrue(check["material_both_arms"])
            for edit in (
                lambda r:r[0]["serial"]["cases"].pop(),
                lambda r:r[0]["serial"].update(wall_seconds=.1),
                lambda r:r[0]["serial"]["cases"][0].update(returncode=1),
                lambda r:r[0].update(order=["parallel","serial"]),
            ):
                candidate=copy.deepcopy(values);edit(candidate)
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file=path/values[1]["parallel"]["cases"][2]["log"];raw=file.read_bytes()
            for changed in (
                raw.replace(b"S19b representative matrix shard",b"Wrong marker"),
                raw.replace(b"S19b actual Lab strategy",b"Wrong marker"),
                raw.replace(b'"settled_q": 100',b'"settled_q": 99',1),
                raw.replace(b'"alive": true',b'"alive": false',1),
                raw.replace(b'"source_q": 100',b'"source_q": 101',1),
            ):
                file.write_bytes(changed);candidate=copy.deepcopy(values)
                candidate[1]["parallel"]["cases"][2]["log_sha256"]=b.sha(changed)
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file.write_bytes(raw)

    def test_secondary_marker_verified_crlf_and_exact_order(self):
        calls=[]
        def runner(argv,marker,path,root):
            calls.append(Path(argv[7]).name)
            idx=[x[0] for x in b.CASES].index(Path(argv[7]).name)
            raw=original(idx).replace(b"\n",b"\r\n")
            path.write_bytes(raw)
            return {"passed":True,"returncode":0,"log":path.name,"log_sha256":b.sha(raw)}
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp).resolve()
            self.assertTrue(b.run_arm(path/"Godot editor.exe",path,"parallel",True,runner)["passed"])
        self.assertEqual(set(calls),{c[0] for c in b.CASES})
        self.assertLess(calls.index(b.CASES[1][0]),calls.index(b.CASES[2][0]))


if __name__=="__main__":unittest.main()

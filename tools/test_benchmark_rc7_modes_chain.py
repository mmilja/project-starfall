import copy
import json
import os
from pathlib import Path
import tempfile
import threading
import unittest

import benchmark_rc7_modes_chain as b


def r36_log(seed_base):
    lines=["Godot Engine v4.7.2.stable.official.ed1daf0bf"]
    for i in range(14):
        mode,idx=divmod(i,7);replay=idx==6
        route=b.ROUTES[0 if replay else idx]
        seed=f"{(seed_base+mode if idx==0 else 1200+mode if replay else 900+idx+100*mode):032x}"
        rank=b.FLOORS[mode][0 if replay else idx];q=b.Q[mode][0 if replay else idx]
        row={"route":route,"rank":rank,"source_q":q,"settled_q":q,"seed":seed,
             "mouse":True if replay else idx%2==1,"primary":"pulse_cannon","alive":True,
             "clear":True,"timeout":False,"end_tier":rank,"peak_tier":rank,"hits":0,
             "collected":2,"offers":3,"seconds":121.0}
        lines.append("R16 row "+json.dumps(row,sort_keys=True))
        if not replay:lines.append(f"R36 actual {b.MODES[mode]} {route} active=121.0 complete=true")
    lines.append("R36 actual full Bullet stages=12 min=121.000 replays=2 failures=0")
    return ("\n".join(lines)+"\n").encode()


def make_samples(out):
    rows=[];seed=0xabc000
    for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
        trial={"index":i,"order":list(order)}
        for arm in order:
            cases=[]
            for idx,(script,markers,_) in enumerate(b.CASES):
                name=f"{i}-{arm}-{Path(script).stem}.log"
                raw=r36_log(seed) if idx==1 else ("\n".join(m.strip("^$").replace("[0-9.]+","121.0").replace("[0-9]+","2").replace("[1-9][0-9]*","2") for m in markers)+"\n").encode()
                if idx==1:seed+=2
                (out/name).write_bytes(raw)
                row={"script":script,"log":name,"passed":True,"returncode":0,"seconds":.5,"log_sha256":b.sha(raw)}
                if idx<3:row.update(profile_before=(None,"a"*64,"b"*64)[idx],profile_after=("a"*64,"b"*64,"b"*64)[idx])
                cases.append(row)
            trial[arm]={"wall_seconds":5. if arm=="serial" else 3.,"passed":True,"cases":cases}
        rows.append(trial)
    return rows


class ModesChainTests(unittest.TestCase):
    def test_exact_arguments_and_existing_full_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            path=(Path(temp)/"Godot editor.exe").resolve();path.touch()
            workflow=(b.ROOT/".github/workflows/windows-full-playtest.yml").read_text()
            for script,markers,extra in b.CASES:
                argv=b.command(path,script)
                self.assertEqual(argv[:7],[str(path),"--headless","--path","game","--fixed-fps","60","--script"])
                self.assertEqual(Path(argv[7]).name,script);self.assertEqual(argv[8:],["res://rc/private_core_entry.tscn"])
                self.assertIn("tools/"+script,workflow)
                for marker in markers:self.assertIn(marker,workflow)
                for key,value in extra.items():self.assertIn(f"$env:{key} = '{value}'",workflow)

    def test_real_chain_order_and_isolated_independent_env(self):
        lock=threading.Lock();calls=[]
        def runner(godot,case,path,env):
            script,_,extra=case
            app=Path(env["APPDATA"])
            profile=(app/"Godot/app_userdata" if os.name=="nt" else Path(env["XDG_DATA_HOME"])/"godot/app_userdata")/b.PROFILE_SUFFIX
            with lock:calls.append((script,str(app),dict(extra)))
            # The fake test asserts orchestration only. Original actual
            # GDScript processes are required for real proof.
            names=[c[0] for c in b.CHAIN]
            if script in names:
                index=names.index(script)
                if index==0:self.assertFalse(profile.exists());profile.parent.mkdir(parents=True)
                if index==1:self.assertEqual(profile.read_bytes(),b"first real fixture")
                if index==2:self.assertEqual(profile.read_bytes(),b"second real fixture")
                if index<2:profile.write_bytes((b"first real fixture",b"second real fixture")[index])
            else:self.assertFalse(profile.exists())
            self.assertTrue(all(k not in env for k in b.EXTRA_KEYS))
            return {"script":script,"log":path.name,"passed":True,"returncode":0}
        with tempfile.TemporaryDirectory() as temp:
            r=b.run_arm(Path(temp)/"Godot editor.exe",Path(temp),"arm",True,runner)
        b.chain_proof(r["cases"])
        names=[c[0] for c in b.CHAIN]
        chain=[row for row in calls if row[0] in names];other=[row for row in calls if row[0] not in names]
        self.assertEqual([x[0] for x in chain],names)
        self.assertEqual(len(set(x[1] for x in chain)),1)
        self.assertEqual(len(set(x[1] for x in other)),4)
        self.assertFalse(set(x[1] for x in chain)&set(x[1] for x in other))
        self.assertEqual({x[0]:x[2] for x in other},{c[0]:c[2] for c in b.INDEPENDENT})

    def test_counterbalanced_real_proof_and_reject_mutations(self):
        with tempfile.TemporaryDirectory() as temp:
            path=Path(temp);samples=make_samples(path)
            good=b.verify_trials(samples,path)
            self.assertEqual(good["independent_retry_roots"],8)
            self.assertTrue(good["material_both_arms"])
            for edit in (
                lambda s:s[0]["serial"]["cases"][1].update(profile_before="0"*64),
                lambda s:s[0]["serial"]["cases"][0].pop("profile_before"),
                lambda s:s[0]["serial"].update(wall_seconds=.1),
                lambda s:s[0]["serial"]["cases"][2].update(profile_after="0"*64),
                lambda s:s[0]["serial"]["cases"].pop(),
                lambda s:s[0]["serial"]["cases"][0].update(returncode=1),
            ):
                candidate=copy.deepcopy(samples);edit(candidate)
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file=path/samples[1]["parallel"]["cases"][1]["log"];raw=file.read_bytes()
            for changed in (
                raw.replace(b'"source_q": 812',b'"source_q": 811',1),
                raw.replace(b'active=121.0 complete=true',b'active=119.0 complete=true',1),
                raw.replace(b'min=121.000',b'min=120.000'),
                raw.replace(b'"seed": "00000000000000000000000000abc004"',b'"seed": "00000000000000000000000000abc000"',1),
            ):
                self.assertNotEqual(raw,changed)
                file.write_bytes(changed);candidate=copy.deepcopy(samples)
                candidate[1]["parallel"]["cases"][1]["log_sha256"]=b.sha(changed)
                with self.assertRaises(ValueError):b.verify_trials(candidate,path)
            file.write_bytes(raw)


if __name__=="__main__":unittest.main()

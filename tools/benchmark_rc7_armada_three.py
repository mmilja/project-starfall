"""Opt-in three independent Armada campaign proofs, unchanged original commands."""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import re
import subprocess

from benchmark_rc7_headless_pairs import ROOT, run_batch, run_command, verify
from s19c_timing_report import decode

CASES = (
    ("s15a_armada_strategy_campaign_smoke.gd", r"^S15a actual Armada strategic clears=2 failures=0$"),
    ("s15b_armada_return_campaign_smoke.gd", r"^S15b actual Armada return clears=2 failures=0$"),
    ("s15c_armada_dart_smoke.gd", r"^S15c actual Armada Dart clears=2 collected=1 failures=0$"),
)
PREFIX_ROUTES = ("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon")
PREFIX_SEEDS = tuple(f"{1539 + i:032x}" for i in range(5))
SOURCE_Q = (720,859,841,1195,1394)
ENGINE = "4.7.2.stable.official.ed1daf0bf"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def command(godot, script, root=ROOT):
    return [str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script",
            str(root / "tools" / script), "res://rc/private_core_entry.tscn"]


def actions(godot, output, label, runner=run_command):
    result = []
    for script, marker in CASES:
        argv = command(godot, script)
        path = output / f"{label}-{Path(script).stem}.log"
        result.append(lambda argv=argv, marker=marker, path=path: runner(argv, marker, path, ROOT))
    return result


def proof(raw, index):
    text = raw.decode("utf-8-sig").replace("\r\n","\n")
    marker = CASES[index][1]
    require(verify(0,text,marker) and re.fullmatch(marker,text.splitlines()[-1]),
            "Missing actual original Armada completion marker")
    rows = [decode(line[len("R16 row "):]) for line in text.splitlines() if line.startswith("R16 row ")]
    routes = PREFIX_ROUTES + ("final_armada",)*(2 if index==2 else 3)
    roots = PREFIX_SEEDS + ((f"{2:032x}", f"{4:032x}", f"{4:032x}") if index==1 else
        (f"{1546:032x}",f"{1547:032x}") if index==2 else
        (f"{1546:032x}",f"{1547:032x}",f"{1547:032x}"))
    require(len(rows)==len(routes) and tuple(r.get("route") for r in rows)==routes and
            tuple(r.get("seed") for r in rows)==roots, "Wrong actual contiguous campaign or replay")
    for pos, row in enumerate(rows):
        partial = index != 2 and pos==6
        expected_q = SOURCE_Q[pos] if pos<5 else 1312
        require(row.get("alive") is True and row.get("clear") is (not partial) and row.get("timeout") is partial
                and row.get("source_q")==expected_q and (type(row.get("settled_q")) is int and 0 <= row["settled_q"] < expected_q if partial
                     else row.get("settled_q")==expected_q),
                "Invalid actual paid source or expected bounded partial/clear")
        for key in ("seconds","rank","end_tier"):
            require(type(row.get(key)) in (int,float) and math.isfinite(row[key]) and row[key]>0,
                    "Invalid physical stage observation")
    require(sum(row["clear"] is True for row in rows)==7,
            "Missing seven original actual full-stage clears")
    return hashlib.sha256(raw).hexdigest()


def verify_trials(samples, output):
    require(len(samples)==2 and [s["order"] for s in samples]==[["serial","parallel"],["parallel","serial"]],
            "Two counterbalanced trials required")
    fixed, gains = {}, []
    for i, sample in enumerate(samples):
        require(sample["index"]==i,"Wrong trial index")
        for arm in sample["order"]:
            batch=sample[arm]
            require(batch["passed"] is True and len(batch["cases"])==3,"Missing/failed original process")
            for idx, ((script, _), case) in enumerate(zip(CASES,batch["cases"])):
                name=f"{i}-{arm}-{Path(script).stem}.log"
                require(case["log"]==name and case["passed"] is True and case["returncode"]==0,
                        "Wrong/failed original Armada process")
                raw=(output/name).read_bytes()
                digest=proof(raw,idx)
                require(case["log_sha256"]==digest and fixed.setdefault(script,digest)==digest,
                        "Raw original proof changed")
            require(math.isfinite(batch["wall_seconds"]) and batch["wall_seconds"]>0,
                    "Invalid wall time")
        gains.append(1-sample["parallel"]["wall_seconds"]/sample["serial"]["wall_seconds"])
    return {"passed":True,"raw_sha256":fixed,"full_stage_clears_per_arm":21,
            "bounded_partial_rows_per_arm":2,"execution_reduction":gains,
            "material_both_arms":all(g>=.10 for g in gains)}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--expected-head",required=True)
    args=parser.parse_args()
    require(os.name=="nt" and (os.cpu_count() or 0)>=4,"Actual four-CPU native comparison required")
    identity={k:subprocess.check_output(["git","rev-parse",ref],cwd=ROOT,text=True).strip()
              for k,ref in (("commit","HEAD"),("tree","HEAD^{tree}"),("game_tree","HEAD:game"))}
    identity["engine"]=subprocess.check_output([str(args.godot.resolve()),"--version"],text=True).strip()
    require(identity["commit"]==args.expected_head and identity["engine"]==ENGINE,"Wrong candidate or engine")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"],cwd=ROOT,check=True)
    output=args.output.resolve();output.mkdir(parents=True,exist_ok=False)
    receipt={**identity,"platform":platform.platform(),"native_windows":True,"cpu_count":os.cpu_count(),
             "samples":[],"complete":False}
    path=output/"timing.json"
    for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
        trial={"index":i,"order":list(order)};receipt["samples"].append(trial)
        for arm in order:
            trial[arm]=run_batch(actions(args.godot,output,f"{i}-{arm}"),1 if arm=="serial" else 3)
            path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
            print(json.dumps({"index":i,"arm":arm,**trial[arm]}),flush=True)
    receipt["parity"]=verify_trials(receipt["samples"],output);receipt["complete"]=True
    path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"],cwd=ROOT,check=True)
    print("OPTIONAL ARMADA THREE PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":
    main()

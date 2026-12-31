"""Optional R35 / S11b→S19b mode-1 proof timing; no gate or source changes."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import re
import subprocess
import time

from benchmark_rc7_headless_pairs import ROOT, run_command, verify
from s19c_timing_report import decode

CASES=(
    ("r35_expert_bullet_campaign_smoke.gd",(r"^R35 full Expert Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$",),()),
    ("s11b_colony_command_return_smoke.gd",(r"^S11b actual Colony command return clears=2 failures=0$",),()),
    ("s19_strategy_rank_matrix_smoke.gd",(r"^S19b actual Lab strategy rows=6 clears=6 low_recovery=0 deaths=0 timeouts=0 min_clear=[0-9.]+ peak_quiet=[0-9.]+ contacts=[0-9]+ failures=0$",
                                          r"^S19b representative matrix shard mode=1 rows=6 failures=0$"),
        ("--","--strategy-matrix-mode=1")),
)
ENGINE="4.7.2.stable.official.ed1daf0bf"
COUNTS=((32,30,2),(4,3,1),(6,6,0))


def require(ok,message):
    if not ok:raise ValueError(message)


def sha(raw):return hashlib.sha256(raw).hexdigest()


def command(godot,case):
    script,_,extra=case
    return [str(godot.resolve()),"--headless","--path","game","--fixed-fps","60","--script",
            str(ROOT/"tools"/script),"res://rc/private_core_entry.tscn",*extra]


def original_proof(raw,index):
    script,markers,_=CASES[index]
    text=raw.decode("utf-8-sig").replace("\r\n","\n")
    require(all(verify(0,text,marker) for marker in markers),"Missing original marker or source error: "+script)
    rows=[decode(line[8:]) for line in text.splitlines() if line.startswith("R16 row ")]
    total,clears,partials=COUNTS[index]
    require(len(rows)==total and sum(r.get("clear") is True for r in rows)==clears and
            sum(r.get("timeout") is True for r in rows)==partials,"Missing original actual matched or bounded partial rows")
    require(all(r.get("alive") is True and (r.get("clear") is True and r.get("timeout") is False
                or r.get("clear") is False and r.get("timeout") is True) for r in rows),
            "Wrong original actual clear or intentional bounded witness")
    for row in rows:
        require(type(row.get("source_q")) is int and type(row.get("settled_q")) is int and
                0<=row["settled_q"]<=row["source_q"] and
                (not row["clear"] or row["settled_q"]==row["source_q"]),
                "Missing paid source or partial settlement evidence")
    if index==0:
        require(sum(line.startswith("R35 actual ") for line in text.splitlines())==24 and
                sum(line.startswith("R35 entry ") for line in text.splitlines())==6 and
                sum(line.startswith("R35 matched pressure ") for line in text.splitlines())==1,
                "Missing original matched pressure/entry proof")
    return sha(raw)


def run_case(godot,index,output,prefix,runner=run_command):
    case=CASES[index]
    path=output/f"{prefix}-{Path(case[0]).stem}.log"
    result=runner(command(godot,case),case[1][0],path,ROOT)
    raw=path.read_bytes()
    # Existing shared runner authenticates the first marker; preserve
    # S19b's second independent representative-mode marker as well.
    result["passed"]=result["passed"] and all(verify(result["returncode"],
                                  raw.decode("utf-8-sig",errors="replace").replace("\r\n","\n"),m) for m in case[1])
    return result


def run_arm(godot,output,prefix,parallel,runner=run_command):
    start=time.perf_counter()
    def lane(indices):return [run_case(godot,i,output,prefix,runner) for i in indices]
    if parallel:
        with ThreadPoolExecutor(max_workers=2) as pool:
            long=pool.submit(lane,(0,))
            short=pool.submit(lane,(1,2))
            rows=long.result()+short.result()
    else:rows=lane((0,1,2))
    return {"wall_seconds":time.perf_counter()-start,"cases":rows,
            "passed":all(row["passed"] for row in rows)}


def verify_trials(samples,output):
    require(len(samples)==2 and [s["order"] for s in samples]==[["serial","parallel"],["parallel","serial"]],
            "Two counterbalanced trials required")
    fixed,gains={},[]
    for i,trial in enumerate(samples):
        require(trial["index"]==i,"Wrong repeat index")
        for arm in trial["order"]:
            batch=trial[arm]
            require(batch["passed"] is True and len(batch["cases"])==3,"Missing/failed original command")
            for index,(case,row) in enumerate(zip(CASES,batch["cases"])):
                script=case[0]
                name=f"{i}-{arm}-{Path(script).stem}.log"
                require(row["log"]==name and row["passed"] is True and row["returncode"]==0,
                        "Wrong/failed original command")
                digest=original_proof((output/name).read_bytes(),index)
                require(row["log_sha256"]==digest and fixed.setdefault(script,digest)==digest,
                        "Original complete raw proof differs")
            durations=[row.get("seconds") for row in batch["cases"]]
            require(all(type(v) in (float,int) and math.isfinite(v) and v>0 for v in durations),
                    "Missing original process duration")
            lower=sum(durations) if arm=="serial" else max(durations[0],sum(durations[1:]))
            require(type(batch.get("wall_seconds")) in (float,int) and math.isfinite(batch["wall_seconds"])
                    and batch["wall_seconds"]>=lower,
                    "Arm duration shorter than original process lane work")
        gains.append(1-trial["parallel"]["wall_seconds"]/trial["serial"]["wall_seconds"])
    return {"passed":True,"raw_sha256":fixed,"actual_rows_per_arm":42,"actual_clears_per_arm":39,
            "intentional_bounded_rows_per_arm":3,"execution_reduction":gains,
            "material_both_arms":all(g>=.10 for g in gains)}


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True);parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--expected-head",required=True);parser.add_argument("--allow-local",action="store_true")
    args=parser.parse_args()
    require((os.name=="nt" and (os.cpu_count() or 0)>=4) or args.allow_local,"Explicit local diagnostic or native Windows required")
    identity={k:subprocess.check_output(["git","rev-parse",ref],cwd=ROOT,text=True).strip()
              for k,ref in (("commit","HEAD"),("tree","HEAD^{tree}"),("game_tree","HEAD:game"))}
    identity["engine"]=subprocess.check_output([str(args.godot.resolve()),"--version"],text=True).strip()
    require(identity["commit"]==args.expected_head and identity["engine"]==ENGINE,"Wrong candidate or engine")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"],cwd=ROOT,check=True)
    output=args.output.resolve();output.mkdir(parents=True,exist_ok=False)
    receipt={**identity,"platform":platform.platform(),"native_windows":os.name=="nt","cpu_count":os.cpu_count(),
             "samples":[],"complete":False}
    path=output/"timing.json"
    for i,order in enumerate((("serial","parallel"),("parallel","serial"))):
        trial={"index":i,"order":list(order)};receipt["samples"].append(trial)
        for arm in order:
            trial[arm]=run_arm(args.godot,output,f"{i}-{arm}",arm=="parallel")
            path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
            print(json.dumps({"index":i,"arm":arm,**trial[arm]}),flush=True)
    receipt["parity"]=verify_trials(receipt["samples"],output);receipt["complete"]=True
    path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"],cwd=ROOT,check=True)
    print("OPTIONAL BULLET EXPERT TAIL PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":main()

"""Optional whole modes-worker timing; preserve actual R32→R36→R37 parent chain."""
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
import tempfile
import time

from benchmark_rc7_headless_pairs import ROOT, verify
from s19c_timing_report import decode

CHAIN = (
    ("r32_integrated_candidate_smoke.gd", (r"^R32 actual Normal=6 min=[0-9.]+ Expert=6 min=[0-9.]+ Bullet=[0-9.]+ physical_offers=[0-9]+ failures=0$",), {}),
    ("r36_full_bullet_authority_smoke.gd", (r"^R36 actual full Bullet stages=12 min=[0-9.]+ replays=2 failures=0$",), {}),
    ("r37_full_mode_ui_smoke.gd", (r"^R37 actual four mode menu starts=2 replay=2 failures=0$",), {}),
)
INDEPENDENT = (
    ("s01_rc2_strategy_baseline.gd", (r"^S01 actual rows=1 sources=1 failures=0$",), {"S01_MODE":"Normal","S01_QUICK":"1"}),
    ("s03_existing_role_smoke.gd", (r"^S03 existing role actual roles=6 shots=16 motion=3 failures=0$",
                                    r"^S03 actual planned pairs=1 commits=[1-9][0-9]* failures=0$"), {"S03_QUICK":"1"}),
    ("r43_core_sector_rewards_smoke.gd", (r"^R43 Core sector recovery sources=96 spawned=8 banked=8 upgrade_offers=[0-9]+ lab_misses=1 failures=0$",), {}),
    ("r30_mode_redesign_smoke.gd", (r"^R30 actual Expert rows=12 min=[0-9.]+ expected=6 Bullet rows=2 min=[0-9.]+ reckless_hits=[0-9]+ failures=0$",), {}),
)
CASES=CHAIN+INDEPENDENT
ENGINE="4.7.2.stable.official.ed1daf0bf"
ROUTES=("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
FLOORS=((3,6,8,8,9,9),(8,11,13,14,14,14))
Q=((812,979,1114,1479,1838,1841),(1051,1260,1584,2060,2522,2386))
MODES=("bullet_campaign","expert_bullet_campaign")
EXTRA_KEYS=("S01_MODE","S01_QUICK","S03_QUICK")
PROFILE_SUFFIX=Path("Project Starfall/c16-probe/rc2-editor/human-session.save")


def require(ok,message):
    if not ok: raise ValueError(message)


def sha(raw): return hashlib.sha256(raw).hexdigest()


def command(godot,script):
    return [str(godot.resolve()),"--headless","--path","game","--fixed-fps","60","--script",
            str(ROOT/"tools"/script),"res://rc/private_core_entry.tscn"]


def profile_env(folder):
    env=os.environ.copy()
    for key in EXTRA_KEYS: env.pop(key,None)
    for key in ("APPDATA","LOCALAPPDATA","XDG_DATA_HOME","XDG_CACHE_HOME","XDG_CONFIG_HOME"):
        target=folder/key.lower();target.mkdir()
        env[key]=str(target)
    root=Path(env["APPDATA"])/"Godot/app_userdata" if os.name=="nt" else Path(env["XDG_DATA_HOME"])/"godot/app_userdata"
    return env,root/PROFILE_SUFFIX


def profile_hash(path):
    if not path.exists(): return None
    require(path.is_file() and not path.is_symlink() and path.stat().st_size>0,"Invalid generated chain profile")
    return sha(path.read_bytes())


def run_case(godot,case,path,env):
    script,markers,extra=case
    local={**env,**extra}
    start=time.perf_counter()
    with path.open("wb") as stream:
        process=subprocess.run(command(godot,script),cwd=ROOT,env=local,stdout=stream,
                               stderr=subprocess.STDOUT,check=False)
    elapsed=time.perf_counter()-start
    raw=path.read_bytes()
    text=raw.decode("utf-8-sig",errors="replace").replace("\r\n","\n")
    passed=all(verify(process.returncode,text,marker) for marker in markers)
    return {"script":script,"log":path.name,"seconds":elapsed,"returncode":process.returncode,
            "passed":passed,"log_sha256":sha(raw)}


def run_chain(godot,output,prefix,runner=run_case):
    rows=[]
    with tempfile.TemporaryDirectory(prefix="rc7-actual-modes-chain-") as work:
        env,profile=profile_env(Path(work))
        require(profile_hash(profile) is None,"Chain must start with empty generated profile")
        for case in CHAIN:
            before=profile_hash(profile)
            row=runner(godot,case,output/f"{prefix}-{Path(case[0]).stem}.log",env)
            after=profile_hash(profile)
            row.update(profile_before=before,profile_after=after)
            rows.append(row)
            # Do not manufacture a failed predecessor or proceed with
            # dependent stages after an actual source failure.
            if not row["passed"]:break
    return rows


def run_independent(godot,output,prefix,runner=run_case):
    rows=[]
    for case in INDEPENDENT:
        with tempfile.TemporaryDirectory(prefix="rc7-independent-modes-") as work:
            env,_=profile_env(Path(work))
            rows.append(runner(godot,case,output/f"{prefix}-{Path(case[0]).stem}.log",env))
    return rows


def run_arm(godot,output,prefix,parallel,runner=run_case):
    start=time.perf_counter()
    if parallel:
        with ThreadPoolExecutor(max_workers=2) as pool:
            chain=pool.submit(run_chain,godot,output,prefix,runner)
            separate=pool.submit(run_independent,godot,output,prefix,runner)
            rows=chain.result()+separate.result()
    else:
        rows=run_chain(godot,output,prefix,runner)+run_independent(godot,output,prefix,runner)
    return {"wall_seconds":time.perf_counter()-start,"cases":rows,
            "passed":len(rows)==len(CASES) and all(row["passed"] for row in rows)}


def hash_field(value):
    return isinstance(value,str) and re.fullmatch("[0-9a-f]{64}",value) is not None


def chain_proof(cases):
    require(len(cases)==len(CASES),"Missing actual chain or independent command")
    a,b,c=cases[:3]
    x,y=a.get("profile_after"),b.get("profile_after")
    require("profile_before" in a and a.get("profile_before") is None and hash_field(x) and b.get("profile_before")==x and
            hash_field(y) and y!=x and c.get("profile_before")==y and c.get("profile_after")==y,
            "Broken actual R32→R36→R37 parent and no-bank profile continuity")
    require(all("profile_before" not in row and "profile_after" not in row for row in cases[3:]),
            "Independent checks must not inherit the genuine chained profile")


def r36_comparable(raw,roots):
    lines=raw.splitlines(keepends=True)
    row_positions=[i for i,line in enumerate(lines) if line.startswith(b"R16 row ")]
    labeled=[i for i,line in enumerate(lines) if line.startswith(b"R36 actual ") and not line.startswith(b"R36 actual full ")]
    require(len(row_positions)==14 and len(labeled)==12,"Incomplete actual 12 stages plus two replays")
    rows=[decode(lines[pos][8:]) for pos in row_positions]
    schema=set(rows[1])
    require(all(set(row)==schema for row in rows),"Changed actual R16 stage schema")
    dynamic=[]
    campaign_seconds=[]
    label_idx=0
    for i,row in enumerate(rows):
        mode_index=i//7
        idx=i%7
        replay=idx==6
        route=ROUTES[0 if replay else idx]
        limit=10 if mode_index==0 else 15
        rank=FLOORS[mode_index][0 if replay else idx]
        source=Q[mode_index][0 if replay else idx]
        expected_seed=f"{(1200+mode_index if replay else 900+idx+100*mode_index):032x}"
        require(row.get("route")==route and row.get("rank")==rank and row.get("source_q")==source==row.get("settled_q") and
                row.get("mouse") is (True if replay else idx%2==1) and row.get("primary")=="pulse_cannon" and
                row.get("alive") is True and row.get("clear") is True and row.get("timeout") is False,
                "Invalid actual R36 stage/rank/paid source/replay")
        require(type(row.get("end_tier")) is int and 1<=row["end_tier"]<=limit and
                type(row.get("peak_tier")) is int and row["end_tier"]<=row["peak_tier"]<=limit and
                type(row.get("hits")) is int and row["hits"]>=0 and
                type(row.get("collected")) is int and type(row.get("offers")) is int and 0<=row["collected"]<=row["offers"] and
                type(row.get("seconds")) in (int,float) and math.isfinite(row["seconds"]) and row["seconds"]>0,
                "Invalid actual stage survival/recovery/timing")
        if idx==0:
            seed=row.get("seed")
            require(isinstance(seed,str) and re.fullmatch("[0-9a-f]{32}",seed) and seed!=expected_seed and seed not in roots,
                    "Missing independent first-stage actual Retry stream")
            roots.add(seed);dynamic.append(row_positions[i])
        else:
            require(row.get("seed")==expected_seed,"Fixed actual stage/replay root changed")
        if not replay:
            require(row["seconds"]>=120,"Original actual campaign duration minimum")
            campaign_seconds.append(row["seconds"])
            pos=labeled[label_idx];label_idx+=1
            require(pos==row_positions[i]+1,"Actual stage and labeled completion missing or reordered")
            label=re.fullmatch(rb"R36 actual ([a-z_]+) ([a-z_]+) active=([0-9.]+) complete=true",lines[pos].rstrip(b"\r\n"))
            require(label is not None and label[1].decode()==MODES[mode_index] and label[2].decode()==route
                    and float(label[3])==row["seconds"],"Actual stage completion/duration mismatch")
            if idx==0:dynamic.append(pos)
    marker=re.fullmatch(rb"R36 actual full Bullet stages=12 min=([0-9.]+) replays=2 failures=0",lines[-1].rstrip(b"\r\n"))
    require(marker is not None and float(marker[1])==min(campaign_seconds),"Actual aggregate differs from all 12 clear durations")
    # Keep every fixed byte; exclude only two actual independently rerolled
    # rows and corresponding labels, plus their calculated aggregate minimum.
    dynamic.append(len(lines)-1)
    return b"".join(line for i,line in enumerate(lines) if i not in dynamic)


def verify_trials(samples,output):
    require(len(samples)==2 and [s["order"] for s in samples]==[["serial","parallel"],["parallel","serial"]],
            "Two counterbalanced trials required")
    fixed,roots,gains={},set(),[]
    for i,trial in enumerate(samples):
        require(trial["index"]==i,"Wrong trial index")
        for arm in trial["order"]:
            batch=trial[arm];cases=batch["cases"]
            require(batch["passed"] is True,"Original process failed")
            chain_proof(cases)
            for (script,markers,_),row in zip(CASES,cases):
                name=f"{i}-{arm}-{Path(script).stem}.log"
                require(row["script"]==script and row["log"]==name and row["passed"] is True and row["returncode"]==0,
                        "Wrong/failed original mode command")
                raw=(output/name).read_bytes()
                text=raw.decode("utf-8-sig").replace("\r\n","\n")
                require(sha(raw)==row["log_sha256"] and all(verify(0,text,marker) for marker in markers),
                        "Original raw log or marker/error check failed")
                comparable=r36_comparable(raw,roots) if script==CHAIN[1][0] else raw
                digest=sha(comparable)
                require(fixed.setdefault(script,digest)==digest,"Fixed actual mode proof changed: "+script)
            durations=[row.get("seconds") for row in cases]
            require(all(type(v) in (float,int) and math.isfinite(v) and v>0 for v in durations),
                    "Missing original process duration")
            lower=sum(durations) if arm=="serial" else max(sum(durations[:3]),sum(durations[3:]))
            require(type(batch.get("wall_seconds")) in (float,int) and math.isfinite(batch["wall_seconds"])
                    and batch["wall_seconds"]>=lower,
                    "Arm duration shorter than original process lane work")
        gains.append(1-trial["parallel"]["wall_seconds"]/trial["serial"]["wall_seconds"])
    require(len(roots)==8,"Missing eight independent original Retry streams")
    return {"passed":True,"fixed_sha256":fixed,"independent_retry_roots":len(roots),
            "actual_parent_chains":4,"execution_reduction":gains,"material_both_arms":all(g>=.10 for g in gains)}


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
    print("OPTIONAL MODES CHAIN PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":main()

"""Optional matched V21/V22 source and live mode presentation proof experiment."""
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

ENGINE = "4.7.2.stable.official.ed1daf0bf"
CASES = (
    ("v21_bullet_density_source_smoke.gd", r"^V21 Bullet sources routes=6 slots=39 profiles=22 variants=118 failures=0$", False),
    ("v21_bullet_cadence_smoke.gd", r"^V21 Bullet routes=6 wings=6 commits=38 clears=6 failures=0$", True),
    ("v22_hybrid_density_source_smoke.gd", r"^V22 Hybrid sources routes=6 slots=18 profiles=10 variants=46 failures=0$", False),
    ("v22_hybrid_tactics_smoke.gd", r"^V22 Hybrid routes=6 defense=4 lateral=2 clears=6 failures=0$", True),
    ("v22_hybrid_cadence_smoke.gd", r"^V22 Hybrid cadence routes=6 wings=6 commits=44 clears=6 failures=0$", True),
)
# C7 measured lane sums 173.446s / 173.186s. Separate generated profiles.
LANES = ((3,2,0),(4,1))
ROUTES = ("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
Q_NORMAL=(879,1078,1221,1635,2008,1734)
Q_EXPERT=(1098,1389,1668,2242,2658,2255)
LIVE = {
    1:("V21 live ","wing_commits",(6,6,8,6,6,6),("r18_relay_patrol","r19_gantry_rail","r20_1_1","r21_2_3","r22_1_4","r23_1_7")),
    3:("V22 tactical live ","defense_commits",(2,2,0,2,2,0),("r18_patrol_relief","r19_gantry_rail","r20_3_1","r21_1_2","r22_1_4","r23_1_6")),
    4:("V22 cadence live ","wing_commits",(8,8,6,8,6,8),("r18_relay_patrol","r19_salvage_link","r20_4_4","r21_2_4","r22_4_2","r23_1_2")),
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def command(godot, case, root=ROOT):
    script, _, scene = case
    argv = [str(godot.resolve()), "--headless", "--path", "game"]
    if scene: argv.extend(["--fixed-fps", "60"])
    argv.extend(["--script", str(root / "tools" / script)])
    if scene:
        argv.append("res://rc/private_core_entry.tscn")
    return argv


def run_arm(godot, output, label, parallel, runner=run_command, root=ROOT):
    require(sorted(i for lane in LANES for i in lane) == list(range(len(CASES))), "Incomplete or repeated lane")
    def lane(indices):
        rows = []
        for i in indices:
            case = CASES[i]
            path = output / f"{label}-{Path(case[0]).stem}.log"
            rows.append((i, runner(command(godot, case, root), case[1], path, root)))
        return rows
    start = time.perf_counter()
    if parallel:
        with ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(lane, indices) for indices in LANES]
            rows = [r for f in futures for r in f.result()]
    else:
        rows = lane(range(len(CASES)))
    cases = [row for _, row in sorted(rows)]
    return {"wall_seconds":time.perf_counter()-start,"cases":cases,
            "passed":len(cases)==len(CASES) and all(r["passed"] for r in cases)}


def proof(raw, index):
    text = raw.decode("utf-8-sig").replace("\r\n","\n")
    marker = CASES[index][1]
    lines = text.splitlines()
    markers = [i for i,line in enumerate(lines) if re.fullmatch(marker,line)]
    require(verify(0,text,marker) and len(markers)==1, "Missing actual original V21/V22 completion marker")
    # Original PowerShell permits only the known resource-exit ERROR; native
    # matched trial raw bytes still include any cleanup trailer.
    trailer = lines[markers[0]+1:]
    allowed = (r"WARNING: [0-9]+ ObjectDB instances were leaked at exit \(run with `--verbose` for details\)\.",
               r"   at: cleanup \(core/object/object\.cpp:[0-9]+\)",
               r"ERROR: [0-9]+ resources still in use at exit \(run with (?:`--verbose`|--verbose) for details\)\.",
               r"   at: clear \(core/io/resource\.cpp:[0-9]+\)")
    require(not trailer or tuple(bool(re.fullmatch(pattern,line)) for pattern,line in zip(allowed,trailer))==(True,True,True,True)
            and len(trailer)==4,"Unexpected output after original completion marker")
    rows = [decode(line[len("R16 row "):]) for line in text.splitlines() if line.startswith("R16 row ")]
    if index not in LIVE:
        require(not rows, "Unexpected physical rows in source-only proof")
    else:
        prefix,commit_key,commits,slots=LIVE[index]
        summary=[line[len(prefix):] for line in lines if line.startswith(prefix)]
        require(len(rows)==12 and len(summary)==6,"Missing paired original partial/clear or actual live source witness")
        paid=Q_NORMAL if index==1 else Q_EXPERT
        first_seed=0x4a9d if index==3 else 0x4b01
        for i,(before,after) in enumerate(zip(rows[::2],rows[1::2])):
            for r,partial in ((before,True),(after,False)):
                require(r.get("route")==ROUTES[i] and r.get("seed")==f"{first_seed+i:032x}"
                        and r.get("alive") is True and r.get("clear") is (not partial)
                        and r.get("timeout") is partial and r.get("source_q")==paid[i]
                        and (type(r.get("settled_q")) is int and 0<=r["settled_q"]<paid[i] if partial else r.get("settled_q")==paid[i])
                        and all(type(r.get(k)) in (int,float) and math.isfinite(r[k]) and r[k]>0 for k in ("seconds","rank","end_tier")),
                        "Invalid actual paid source or expected bounded partial/clear")
            require(after["rank"]==before["end_tier"] and after["seconds"]>=120,
                    "Actual same-flight continuation or duration witness differs")
            m=re.fullmatch(r"(\w+) slot=(\w+) "+commit_key+r"=(\d+) clear=true seconds=([0-9.]+) q=(\d+)",summary[i])
            require(m is not None and m[1]==ROUTES[i] and m[2]==slots[i] and int(m[3])==commits[i]
                    and float(m[4])==after["seconds"] and int(m[5])==paid[i],"Live source/commit summary differs")
    return hashlib.sha256(raw).hexdigest()


def verify_trials(samples, output):
    require(len(samples)==2 and [s["order"] for s in samples]==[["serial","parallel"],["parallel","serial"]],
            "Two counterbalanced trials required")
    fixed,gains={},[]
    for i, sample in enumerate(samples):
        require(sample["index"]==i,"Wrong trial index")
        for arm in sample["order"]:
            batch=sample[arm]
            require(batch["passed"] is True and len(batch["cases"])==len(CASES),"Missing or failed original process")
            for idx,(case,row) in enumerate(zip(CASES,batch["cases"])):
                name=f"{i}-{arm}-{Path(case[0]).stem}.log"
                require(row["log"]==name and row["passed"] is True and row["returncode"]==0 and
                        math.isfinite(row["seconds"]) and row["seconds"]>0,"Invalid original command receipt")
                digest=proof((output/name).read_bytes(),idx)
                require(row["log_sha256"]==digest and fixed.setdefault(case[0],digest)==digest,
                        "Raw original proof changed")
            require(math.isfinite(batch["wall_seconds"]) and batch["wall_seconds"]>0,"Invalid wall time")
        gains.append(1-sample["parallel"]["wall_seconds"]/sample["serial"]["wall_seconds"])
    return {"passed":True,"raw_sha256":fixed,"actual_paid_campaign_clears_per_arm":18,
            "bounded_partial_rows_per_arm":18,"source_assertion_commands_per_arm":2,
            "execution_reduction":gains,"material_both_arms":all(g>=.10 for g in gains)}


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
            trial[arm]=run_arm(args.godot,output,f"{i}-{arm}",arm=="parallel")
            path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
            print(json.dumps({"index":i,"arm":arm,**trial[arm]}),flush=True)
    receipt["parity"]=verify_trials(receipt["samples"],output);receipt["complete"]=True
    path.write_text(json.dumps(receipt,indent=2)+"\n",encoding="utf-8")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"],cwd=ROOT,check=True)
    print("OPTIONAL MODE PRESENTATION PAIR PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":
    main()

"""Optional matched six independent authored-sector live proof experiment."""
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
    ("v10_orbital_picket_live_smoke.gd", r"^V10 Orbital live cases=8 clears=4 visible=8 commits=8 failures=0$", True),
    ("v11_colony_industrial_live_smoke.gd", r"^V11 Colony live modes=4 visible=16 effect_cases=32 failures=0$", True),
    ("v12_crimson_ghostwing_live_smoke.gd", r"^V12 Crimson clears=4 visible=12 source_cases=24 failures=0$", True),
    ("v13_hive_brood_live_smoke.gd", r"^V13 Hive clears=4 visible=12 source_cases=36 failures=0$", True),
    ("v14_horizon_sources_live_smoke.gd", r"^V14 Horizon clears=4 visible=32 source_cases=88 failures=0$", True),
    ("v15_armada_sources_live_smoke.gd", r"^V15 Armada clears=4 visible=28 source_cases=96 failures=0$", True),
)
# C7 observed ~168.9s and ~169.5s, using genuinely independent profiles.
LANES = ((0,1,4),(5,3,2))
ROUTES = ("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
MODES = ("Normal","Expert","Bullet Hell","Expert Bullet Hell")
Q = ((720,769,879,1098),(859,884,1078,1389),(841,882,1221,1668),
     (1195,1269,1635,2242),(1394,1472,2008,2658),(1312,1396,1734,2255))
ROOTS = (0x4a39,0x4a9d,0x4b01,0x4b65)
RANK = ((3,8,3,8),(6,11,6,11),(8,13,8,13),(8,14,8,14),(9,14,9,14),(9,14,9,14))
VISIBLE = (2,4,3,3,8,7)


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
    require(verify(0,text,marker) and len(markers)==1, "Missing actual original V10-V15 completion marker")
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
    prefix=f"V{10+index} live "
    summaries=[l[len(prefix):] for l in lines if l.startswith(prefix)]
    size=8 if index==0 else 4
    require(len(rows)==len(summaries)==size,"Missing original actual four-mode source witness or Orbital control")
    for pos,(row,summary) in enumerate(zip(rows,summaries)):
        j=pos//2 if index==0 else pos
        partial=index==0 and pos%2==1
        paid=Q[index][j]
        require(row.get("route")==ROUTES[index] and row.get("seed")==f"{ROOTS[j]+index:032x}"
                and row.get("alive") is True and row.get("clear") is (not partial)
                and row.get("timeout") is partial and row.get("source_q")==paid
                and (type(row.get("settled_q")) is int and 0<=row["settled_q"]<paid if partial else row.get("settled_q")==paid)
                and row.get("rank")==RANK[index][j]
                and all(type(row.get(k)) in (int,float) and math.isfinite(row[k]) and row[k]>0 for k in ("seconds","end_tier")),
                "Invalid actual paid source or expected bounded control/clear")
        require(row["seconds"]==100 if partial else row["seconds"]>=120,"Actual sector duration/control differs")
        if index==0:
            expected_prefix=f"{MODES[j]} {'n04_center' if partial else 'careful'} visible={VISIBLE[index]} commits={2 if partial else 0}"
        else:
            expected_prefix=f"{MODES[j]} visible={VISIBLE[index]}"
        m=re.fullmatch(re.escape(expected_prefix)+r" clear=(true|false) seconds=([0-9.]+) q=(\d+)",summary)
        require(m is not None and (m[1]=="true") is (not partial) and float(m[2])==row["seconds"] and int(m[3])==paid,
                "Actual source/visible/commit summary differs")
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
    return {"passed":True,"raw_sha256":fixed,"actual_paid_sector_clears_per_arm":24,
            "bounded_orbital_control_rows_per_arm":4,"authored_four_mode_sector_commands_per_arm":6,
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
    print("OPTIONAL AUTHORED SECTOR LANE PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":
    main()

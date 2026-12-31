"""Optional matched Expert Profiles tail experiment; original commands only.

X01-X05 retain their original sequential steps and fresh random campaign
controls. This experiment runs only the ten deterministically witnessed
independent tail commands and never replaces an existing required job.
"""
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
from rc7_certified_sources_package import strict_json

ENGINE = "4.7.2.stable.official.ed1daf0bf"
CASES = (
    ("x06_expert_threadbeam_smoke.gd", r"^X06 Expert Threadbeam ranks=5 controls=12 failures=0$", True),
    ("x07_expert_crossline_smoke.gd", r"^X07 Expert Crossline ranks=5 controls=12 failures=0$", True),
    ("t03_extended_pulse_smoke.gd", r"^T03 Pulse absolute ranks=15 actual_peak=48 max_payload=2 failures=0$", False),
    ("t04_extended_spreader_smoke.gd", r"^T04 Spreader absolute ranks=15 actual_peak=91 max_payload=2 failures=0$", False),
    ("t05_extended_warden_smoke.gd", r"^T05 Warden absolute ranks=15 actual_peak=34 max_payload=4 failures=0$", False),
    ("t06_extended_flare_smoke.gd", r"^T06 Flare absolute ranks=15 actual_peak=35 max_payload=2 failures=0$", False),
    ("t07_extended_crossline_smoke.gd", r"^T07 Crossline absolute ranks=15 actual_peak=23 max_payload=3 failures=0$", False),
    ("t08_extended_threadbeam_smoke.gd", r"^T08 Threadbeam absolute ranks=15 max_200_tick_damage=195 max_grace_ticks=6 failures=0$", False),
    ("s11a_colony_strategy_campaign_smoke.gd", r"^S11a actual Colony strategic clears=2 failures=0$", True),
    ("s13b1_hive_delivery_campaign_smoke.gd", r"^S13b1 actual Hive delivery clears=2 failures=0$", True),
)
# C7 observed ~36+93s vs 46+29+50s. Start the longer campaign each lane first;
# independent profiles and original commands remain unchanged.
LANES = ((9, 0), (8, 1, 2, 3, 4, 5, 6, 7))
ROUTES = ("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def command(godot, case, root=ROOT):
    script, _, scene = case
    argv = [str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60",
            "--script", str(root / "tools" / script)]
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
    require(verify(0,text,marker) and len(markers)==1, "Missing actual original Expert Profiles completion marker")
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
    flights = [decode(line[len("C25r trace "):]) for line in text.splitlines() if line.startswith("C25r trace ")]
    if index in (0,1):
        routes, roots, q = ROUTES,tuple(range(101,107)),(656,772,776,1120,1362,1265)
        require(len(flights)==12,"Missing original 12 actual weapon flights")
        expected_primary = ("threadbeam","crossline_cannon")[index]
        for j,r in enumerate(flights):
            require(r.get("alive") is True and r.get("complete") is True and r.get("banked") is False
                    and r.get("diagnostic") is False and r.get("primary")==expected_primary
                    and r.get("seed_root")==f"{(2,52)[j%2]:032x}"
                    and r.get("initial_tier")==10+j//2 and r.get("resolved_q")==358,
                    "Invalid physical weapon control and paid source")
        label=("X06 actual flights ","X07 actual flights ")[index]
        aggregate=[strict_json(line[len(label):]) for line in text.splitlines() if line.startswith(label)]
        require(aggregate==[[{**r,"tier_cap":15,"unbanked":True} for r in flights]],"Actual weapon aggregate mismatch")
    elif index==8:
        routes, roots, q = ("orbital_defense","dead_colony","dead_colony"),(1539,1544,1541),(720,859,859)
        require(not flights,"Unexpected extra authored weapon trace")
    elif index==9:
        routes, roots, q = ROUTES[:4]+("the_hive",),(1539,1540,1541,1544,1543),(720,859,841,1195,1195)
        require(not flights,"Unexpected extra authored weapon trace")
    else:
        routes, roots, q=(),(),()
        require(not flights,"Unexpected extra authored weapon trace")
    require(len(rows)==len(routes) and tuple(r.get("route") for r in rows)==routes and
            tuple(r.get("seed") for r in rows)==tuple(f"{root:032x}" for root in roots),
            "Wrong actual campaign root/route set")
    for r,paid in zip(rows,q):
        require(r.get("alive") is True and r.get("clear") is True and r.get("timeout") is False
                and r.get("source_q")==paid and r.get("settled_q")==paid
                and all(type(r.get(k)) in (int,float) and math.isfinite(r[k]) and r[k]>0
                        for k in ("seconds","rank","end_tier")), "Invalid actual paid campaign clear")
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
    return {"passed":True,"raw_sha256":fixed,"actual_paid_campaign_clears_per_arm":20,
            "actual_weapon_control_flights_per_arm":24,"absolute_rank_witnesses_per_arm":90,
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
    print("OPTIONAL EXPERT PROFILE TAIL PARITY "+json.dumps(receipt["parity"]),flush=True)


if __name__=="__main__":
    main()

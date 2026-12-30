"""Opt-in exact focused scheduling comparison; no mandatory gate changes."""
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from unittest.mock import patch

import ci_fast_checks as fast
from benchmark_rc7_headless_pairs import ERROR

ROOT = Path(__file__).resolve().parents[1]
CASE = {
    "c16_core_outcome_smoke.gd": ("c16-profile", r"^C16 Core outcome verified: actual carrier, Warden selection, atomic Retry Save, bounded receipt and cold Legacy compatibility$"),
    "l03_encounter_lab_ui_smoke.gd": ("l03-encounter-lab-ui", r"^L03 actual menu fixed_repeat=1 loss=1 profile_isolation=1 failures=0$"),
    "l12_bullet_stress_smoke.gd": ("l12-bullet-stress", r"^L12 actual stress companions=[1-9][0-9]* base_bolts=[1-9][0-9]* stress_bolts=[1-9][0-9]* failures=0$"),
}
ADMIT = frozenset(CASE) - {"c16_core_outcome_smoke.gd"}
CHILD = ('import sys,json; sys.path.insert(0,"tools"); '
         'from ci_fast_checks import execute_step; print(json.dumps(execute_step(json.load(sys.stdin))))')


def selected_cases(full):
    rows = fast.read_blocks(full)
    rows += fast.required_pair_registry(full, rows)
    selected = []
    for script, (profile, marker) in CASE.items():
        hits = [(t, c) for t, n, c, e in rows if n == {script} and e]
        if len(hits) != 1:
            raise ValueError(f"Exact singleton missing/duplicate: {script}")
        title, command = hits[0]
        if fast.PROFILE_DIR.findall(command) != [profile] or marker not in command or ERROR.pattern not in command or "$code -ne 0" not in command:
            raise ValueError("Original exact profile/marker/exit contract changed")
        entry = "" if script.startswith("c16_") else " res://rc/private_core_entry.tscn"
        if f"--headless --path game --fixed-fps 60 --script $pilot{entry} 2>&1" not in command:
            raise ValueError("Original command changed")
        selected.append((title, command))
    return selected


def schedules(selected):
    with patch.object(fast, "PARALLEL_SCRIPTS", fast.PARALLEL_SCRIPTS - ADMIT):
        baseline = fast.partition(selected)
    with patch.object(fast, "PARALLEL_SCRIPTS", fast.PARALLEL_SCRIPTS | ADMIT):
        candidate = fast.partition(selected)
    if [len(x) for x in baseline] != [2, 1] or [len(x) for x in candidate] != [0, 3]:
        raise ValueError("Unexpected focused partition")
    return {"baseline": baseline, "candidate": candidate}


def run_trial(schedule, out, prefix, runner_temp):
    env = os.environ.copy()
    env["RUNNER_TEMP"] = str(runner_temp)
    runner_temp.mkdir()

    def run(item):
        p = subprocess.run([sys.executable, "-c", CHILD], input=json.dumps(item),
                           cwd=ROOT, env=env, capture_output=True, text=True, encoding="utf-8", check=True)
        i, title, code, text, seconds = json.loads(p.stdout)
        script = next(iter(fast.TOOL.findall(item[2])))
        if i != item[0] or title != item[1]:
            raise RuntimeError("Unexpected focused case identity")
        marker = CASE[script][1]
        log = out / f"{prefix}-{Path(script).stem}.log"
        raw = text.encode("utf-8")
        log.write_bytes(raw)
        return {"script": script, "code": code, "seconds": seconds, "log": log.name,
                "log_sha256": hashlib.sha256(raw).hexdigest(),
                "passed": code == 0 and not ERROR.search(text) and bool(re.search(marker, text, re.M | re.I))}

    serial, parallel = schedule
    start = time.perf_counter()
    rows = [run(i) for i in serial]
    with ThreadPoolExecutor(max_workers=3) as pool:
        rows += list(pool.map(run, parallel))
    return {"wall_seconds": time.perf_counter()-start, "cases": sorted(rows, key=lambda x:x["script"]),
            "passed": {r["script"] for r in rows} == set(CASE) and len(rows) == 3 and all(x["passed"] for x in rows)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    args = parser.parse_args()
    if os.name != "nt" or (os.cpu_count() or 0) < 3:
        raise RuntimeError("Expected Windows runner with >=3 logical CPUs")
    engine = subprocess.check_output([os.environ["GODOT_EDITOR"], "--version"], text=True).strip()
    identity = {k:subprocess.check_output(["git","rev-parse",ref], cwd=ROOT, text=True).strip()
                for k,ref in [("commit","HEAD"),("tree","HEAD^{tree}"),("game_tree","HEAD:game")]}
    if identity["commit"] != args.expected_head or engine != "4.7.2.stable.official.ed1daf0bf":
        raise RuntimeError("Wrong exact source/editor")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"], cwd=ROOT, check=True)
    out = args.output.resolve()
    out.mkdir(parents=True, exist_ok=False)
    plans = schedules(selected_cases(fast.FULL.read_text(encoding="utf-8")))
    receipt = {**identity,"engine":engine,"cpu_count":os.cpu_count(),"workers":3,"samples":[],"complete":False}
    path = out/"timing.json"
    expected = None
    with tempfile.TemporaryDirectory(prefix="starfall-focused-lab-") as tmp:
        for i, order in enumerate([("baseline","candidate"),("candidate","baseline")]):
            row = {"index":i,"order":order}
            for mode in order:
                trial = run_trial(plans[mode],out,f"{i}-{mode}",Path(tmp)/f"{i}-{mode}")
                row[mode] = trial
                hashes = {c["script"]:c["log_sha256"] for c in trial["cases"]}
                if expected is None:
                    expected = hashes
                elif hashes != expected:
                    raise RuntimeError("Exact focused stdout changed")
                if not trial["passed"]:
                    raise RuntimeError("Original focused verification failed; see retained logs")
            receipt["samples"].append(row)
            path.write_text(json.dumps(receipt,indent=2)+"\n")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"], cwd=ROOT,check=True)
    receipt["complete"] = True
    receipt["gains"] = [1-r["candidate"]["wall_seconds"]/r["baseline"]["wall_seconds"] for r in receipt["samples"]]
    receipt["recommend_adoption"] = min(receipt["gains"]) > .15
    path.write_text(json.dumps(receipt,indent=2)+"\n")
    print(json.dumps(receipt),flush=True)


if __name__ == "__main__":
    main()

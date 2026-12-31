"""Opt-in timing experiment: preserve required Bullet/Hive pair and source proof."""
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
import sys
import time

from benchmark_rc7_headless_pairs import ROOT, PAIRS, verify
from package_private_rc import (
    SETTINGS_MARKER, HUD_MARKER, PRACTICE_MARKER, LAB_MARKER, LAB_BOSS_MARKER,
    PAGE_MARKER, FIT_MARKER, TIER_MARKER, INTEGRATED_MARKER, FULL_MODES_MARKER,
    FINAL_PACING_MARKER, STRATEGY_MARKER, TITLE_VERSION_MARKER,
)

PAIR = "bullet-normal-hive"
MARKERS = (
    SETTINGS_MARKER, HUD_MARKER, PRACTICE_MARKER, LAB_MARKER, LAB_BOSS_MARKER,
    PAGE_MARKER, FIT_MARKER, TIER_MARKER, INTEGRATED_MARKER, FULL_MODES_MARKER,
    FINAL_PACING_MARKER, STRATEGY_MARKER, TITLE_VERSION_MARKER,
    "CI private deterministic verification source passed",
    "R01 source editor entry and ordinary save isolation passed",
)
PHASES = ("archive_and_extract", "ordinary_import", "source_entry_proof", "final_bookkeeping")
ENGINE = "4.7.2.stable.official.ed1daf0bf"


def require(predicate, message):
    if not predicate:
        raise ValueError(message)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def read_json(raw):
    def pairs(items):
        row = dict(items)
        require(len(row) == len(items), "Duplicate JSON key")
        return row
    return json.loads(raw, object_pairs_hook=pairs, parse_constant=lambda x: (_ for _ in ()).throw(ValueError(x)))


def log_rows(path, expected):
    matching = [line[len(expected):] for line in path.read_text(encoding="utf-8-sig", errors="replace").splitlines()
                if line.startswith(expected + "{")]
    require(len(matching) == 1, "Missing or duplicate " + expected)
    return read_json(matching[0])


def validate_pair(folder, identity):
    log = folder / "pair.log"
    receipt = log_rows(log, "REQUIRED HEADLESS PAIR ")
    require(receipt == read_json((folder / "pair/timing.json").read_bytes()),
            "Raw pair receipt differs from console")
    require(all(receipt.get(k) == v for k, v in identity.items()), "Wrong pair source/engine identity")
    require(receipt.get("pair") == PAIR and receipt.get("workers") == 2 and receipt.get("passed") is True
            and len(receipt.get("cases", [])) == 2, "Required pair did not actually pass")
    require(log.read_text(encoding="utf-8").splitlines().count("REQUIRED HEADLESS PAIR PASSED " + PAIR) == 1,
            "Missing wrapper completion")
    hashes = {}
    for case, (script, marker) in zip(receipt["cases"], PAIRS[PAIR]):
        expected = "required-" + Path(script).stem + ".log"
        raw = (folder / "pair" / expected).read_bytes()
        require(case.get("log") == expected and case.get("passed") is True and case.get("returncode") == 0
                and case.get("log_sha256") == sha(raw)
                and verify(0, raw.decode("utf-8-sig", errors="replace"), marker),
                "Original pair command failed or lost evidence")
        require(math.isfinite(case["seconds"]) and case["seconds"] > 0, "Invalid process duration")
        hashes[script] = sha(raw)
    return hashes


def validate_source(folder, identity):
    log = folder / "source.log"
    lines = log.read_text(encoding="utf-8-sig", errors="replace").splitlines()
    require(tuple(line for line in lines if line in MARKERS) == MARKERS,
            "Missing, duplicate or reordered original source marker")
    timing = log_rows(log, "PACKAGING TIMING ")
    require(timing == read_json((folder / "source/packaging-timing.json").read_bytes()),
            "Missing or changed actual package source receipt")
    require(all(timing.get(k) == v for k, v in identity.items()), "Wrong package source identity")
    require(timing.get("schema") == 1 and timing.get("kind") == "private_source"
            and timing.get("pack_only") is False, "Wrong or non-source package proof")
    phases = timing.get("phases", [])
    require(tuple(row.get("phase") for row in phases) == PHASES and all(
            type(row.get("elapsed_ns")) is int and row["elapsed_ns"] >= 0 for row in phases)
            and timing.get("total_elapsed_ns") == sum(row["elapsed_ns"] for row in phases),
            "Malformed package source timing")
    duration = [line for line in lines if re.fullmatch(r"CI private deterministic verification source seconds=[0-9.]+ failures=0", line)]
    require(len(duration) == 1, "Missing original deterministic verification duration")
    measured = float(duration[0].split("seconds=")[1].split()[0])
    require(math.isfinite(measured) and abs(measured - phases[2]["elapsed_ns"]/1e9) < 1.0,
            "Actual source duration incompatible with phase receipt")
    require({p.name for p in (folder / "source").iterdir()} == {"packaging-timing.json"},
            "Source-only check unexpectedly created extra output or package")
    return sha(("\n".join(MARKERS)+"\n").encode())


def commands(godot, output, head):
    return (
        [sys.executable, "tools/run_rc7_headless_pair_gate.py", "--godot", str(godot.resolve()),
         "--pair", PAIR, "--output", str(output / "pair"), "--expected-head", head],
        [sys.executable, "tools/package_private_rc.py", "--godot", str(godot.resolve()),
         "--output-dir", str(output / "source"), "--verify", "--verify-phase", "source"],
    )


def run_case(argv, log):
    env = dict(os.environ, STARFALL_PACKAGE_TIMINGS="1", PYTHONIOENCODING="utf-8")
    start = time.perf_counter()
    with log.open("wb") as stream:
        result = subprocess.run(argv, cwd=ROOT, env=env, stdout=stream, stderr=subprocess.STDOUT, check=False)
    return {"seconds": time.perf_counter() - start, "returncode": result.returncode, "sha256": sha(log.read_bytes())}


def run_arm(godot, output, identity, arm, runner=run_case):
    output.mkdir(parents=True, exist_ok=False)
    args = commands(godot, output, identity["commit"])
    paths = [output / "pair.log", output / "source.log"]
    start = time.perf_counter()
    if arm == "serial":
        rows = [runner(command, path) for command, path in zip(args, paths)]
    elif arm == "parallel":
        with ThreadPoolExecutor(max_workers=2) as pool:
            futures = [pool.submit(runner, command, path) for command, path in zip(args, paths)]
            rows = [future.result() for future in futures]
    else:
        raise ValueError("Invalid benchmark arm")
    wall = time.perf_counter() - start
    require(all(row.get("returncode") == 0 for row in rows), "Required check failed")
    return {"wall_seconds": wall, "cases": rows, "pair_hashes": validate_pair(output, identity),
            "source_marker_sha256": validate_source(output, identity)}


def verify_trials(rows, output, identity):
    require(len(rows) == 2, "Expected two counterbalanced trials")
    parity, results = None, []
    for index, (trial, order) in enumerate(zip(rows, (("serial", "parallel"), ("parallel", "serial")))):
        require(trial.get("index") == index and tuple(trial.get("order", [])) == order, "Wrong comparison order")
        for arm in order:
            sample = trial[arm]
            folder = output / f"{index}-{arm}"
            require(len(sample["cases"]) == 2 and all(r.get("returncode") == 0 and math.isfinite(r["seconds"])
                    and r["seconds"] > 0 and r["sha256"] == sha((folder / f"{name}.log").read_bytes())
                    for r, name in zip(sample["cases"], ("pair", "source"))), "Missing actual raw case")
            require(math.isfinite(sample["wall_seconds"]) and sample["wall_seconds"] >= max(r["seconds"] for r in sample["cases"]),
                    "Invalid arm timing")
            current = (validate_pair(folder, identity), validate_source(folder, identity))
            require(current == (sample["pair_hashes"], sample["source_marker_sha256"]), "Changed receipt proof")
            if parity is None:
                parity = current
            require(current == parity, "Original raw pair or source marker proof differs")
        results.append(1.0 - trial["parallel"]["wall_seconds"] / trial["serial"]["wall_seconds"])
    return {"passed": True, "pair_raw_sha256": parity[0], "source_marker_sha256": parity[1],
            "wall_reductions": results, "material_both_arms": all(gain >= .10 for gain in results)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    args = parser.parse_args()
    require(os.name == "nt" and (os.cpu_count() or 0) >= 4, "Expected actual four-CPU Windows runner")
    identity = {k: subprocess.check_output(["git", "rev-parse", rev], cwd=ROOT, text=True).strip()
                for k, rev in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game"))}
    identity["engine"] = subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip()
    require(identity["commit"] == args.expected_head and identity["engine"] == ENGINE, "Wrong exact candidate/editor")
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)
    target = args.output.resolve()
    target.mkdir(parents=True, exist_ok=False)
    receipt = {**identity, "platform": platform.platform(), "native_windows": True, "cpu_count": os.cpu_count(),
               "samples": [], "complete": False}
    path = target / "timing.json"
    for index, order in enumerate((("serial", "parallel"), ("parallel", "serial"))):
        trial = {"index": index, "order": list(order)}
        receipt["samples"].append(trial)
        for arm in order:
            trial[arm] = run_arm(args.godot, target / f"{index}-{arm}", identity, arm)
            path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
            print(json.dumps({"index": index, "arm": arm, **trial[arm]}), flush=True)
    receipt["parity"] = verify_trials(receipt["samples"], target, identity)
    receipt["complete"] = True
    path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)
    print("OPTIONAL BULLET PACKAGE SOURCE PARITY " + json.dumps(receipt["parity"]), flush=True)


if __name__ == "__main__":
    main()

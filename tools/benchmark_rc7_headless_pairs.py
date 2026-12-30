"""Opt-in paired serial/concurrent headless verification timing; never a gate."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import os
from pathlib import Path
import platform
import re
import subprocess
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
PAIRS = {
    "hive": (("s13b2_hive_return_campaign_smoke.gd", r"^S13b2 actual Hive return clears=2 failures=0$"),
             ("s13c_hive_equipment_demo_smoke.gd", r"^S13c actual Hive demo clears=2 collected=1 banked=1 failures=0$")),
    "lab": (("l02_encounter_lab_smoke.gd", r"^L02 encounter actual clears=24 visible=[1-9][0-9]* bolt_peak_sum=[1-9][0-9]* failures=0$"),
            ("l39_calibrated_lab_smoke.gd", r"^L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=0$")),
    "paced-expert": (("r38_expert_pacing_smoke.gd", r"^R38 paced full Expert Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"),
                     ("s16_expert_strategy_campaign_smoke.gd", r"^S16 actual Expert strategic clears=6 defense_cycles=2 lateral_routes=6 failures=0$")),
    "bullet-normal-hive": (
        ("r34_bullet_campaign_smoke.gd", r"^R34 full Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"),
        ("s13a_hive_strategy_campaign_smoke.gd", r"^S13a actual Hive strategic clears=2 failures=0$"),
    ),
}
# The counterbalanced timing workflow remains independently opt-in.
BENCHMARK_PAIRS = {
    **PAIRS,
    "orbital-colony-qualification": (
        ("c25r_orbital_qualification_smoke.gd", r"^C25r Orbital qualification rows=64 paid_fits=2 failures=0$"),
        ("c26r_colony_qualification_smoke.gd", r"^C26r Colony qualification rows=44 slow=8 alternate=2 failures=0$"),
    ),
}
# These two original Windows commands do not specify a scene argument.
# Every existing mandatory pair retains its original trailing scene.
NO_SCENE_PAIRS = {"orbital-colony-qualification"}
EXACT_RAW_PARITY_PAIRS = {"bullet-normal-hive", "orbital-colony-qualification"}
ERROR = re.compile(r"SCRIPT ERROR:|^ERROR:(?! [0-9]+ resources still in use at exit)", re.MULTILINE | re.IGNORECASE)


def verify(code, text, marker):
    return code == 0 and not ERROR.search(text) and bool(re.search(marker, text, re.MULTILINE | re.IGNORECASE))


def run_command(command, marker, path, cwd):
    with tempfile.TemporaryDirectory(prefix="rc7-headless-pair-") as temp:
        temp = Path(temp)
        env = os.environ.copy()
        for key in ("APPDATA", "LOCALAPPDATA", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME"):
            folder = temp / key.lower()
            folder.mkdir()
            env[key] = str(folder)
        start = time.perf_counter()
        with path.open("wb") as stream:
            process = subprocess.run(command, cwd=cwd, env=env, stdout=stream, stderr=subprocess.STDOUT, check=False)
        elapsed = time.perf_counter() - start
        text = path.read_text(encoding="utf-8-sig", errors="replace")
        return {"seconds": elapsed, "returncode": process.returncode,
                "passed": verify(process.returncode, text, marker), "log": path.name,
                "log_sha256": hashlib.sha256(path.read_bytes()).hexdigest()}


def run_batch(actions, workers):
    start = time.perf_counter()
    if workers == 1:
        rows = [action() for action in actions]
    else:
        with ThreadPoolExecutor(max_workers=workers) as pool:
            futures = [pool.submit(action) for action in actions]
            rows = [future.result() for future in futures]
    return {"wall_seconds": time.perf_counter() - start, "cases": rows,
            "passed": all(row["passed"] for row in rows)}



def case_actions(godot, pair, output, prefix, root=ROOT):
    actions = []
    for script, marker in BENCHMARK_PAIRS[pair]:
        cmd = [str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(root / "tools" / script)]
        if pair not in NO_SCENE_PAIRS:
            cmd.append("res://rc/private_core_entry.tscn")
        log = output / f"{prefix}-{Path(script).stem}.log"
        actions.append(lambda cmd=cmd, marker=marker, log=log: run_command(cmd, marker, log, root))
    return actions

def paired_log_hashes_match(trial):
    # The script order is identical in each arm, and neither a missing
    # row nor a failed marker can be mistaken for matched output.
    serial, parallel = trial["serial"], trial["parallel"]
    return (serial["passed"] and parallel["passed"] and
            len(serial["cases"]) == len(parallel["cases"]) == 2 and
            all(a["log_sha256"] == b["log_sha256"]
                for a, b in zip(serial["cases"], parallel["cases"])))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--pair", choices=tuple(BENCHMARK_PAIRS), required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--repeats", type=int, choices=(1, 2), default=1)
    args = parser.parse_args()
    if os.name != "nt":
        raise RuntimeError("Windows-only measured comparison")
    args.output = args.output.resolve()
    args.output.mkdir(parents=True, exist_ok=False)
    engine = subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip()
    if not engine.startswith("4.7.2.stable.official.ed1daf0bf"):
        raise RuntimeError("Wrong matching editor")
    identity = {k: subprocess.check_output(["git", "rev-parse", rev], cwd=ROOT, text=True).strip()
                for k, rev in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game"))}
    receipt = {**identity, "engine": engine, "platform": platform.platform(), "cpu_count": os.cpu_count(),
               "pair": args.pair, "repeats": args.repeats, "samples": []}
    out = args.output / "timing.json"
    for index in range(args.repeats):
        order = ("serial", "parallel") if (index + (args.pair == "lab")) % 2 == 0 else ("parallel", "serial")
        trial = {"index": index, "order": list(order)}
        for variant in order:
            actions = case_actions(args.godot, args.pair, args.output, f"{index}-{variant}")
            trial[variant] = run_batch(actions, 1 if variant == "serial" else 2)
        trial["ratio_serial_over_parallel"] = trial["serial"]["wall_seconds"] / trial["parallel"]["wall_seconds"]
        if args.pair in EXACT_RAW_PARITY_PAIRS:
            trial["matched_serial_parallel_logs"] = paired_log_hashes_match(trial)
        receipt["samples"].append(trial)
        out.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        print(json.dumps(trial), flush=True)
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)
    if not all(sample[v]["passed"] for sample in receipt["samples"] for v in sample["order"]):
        raise RuntimeError("A source verification failed; see retained original logs")
    if args.pair in EXACT_RAW_PARITY_PAIRS:
        # Strict raw parity is a promotion criterion, not a way of skipping
        # a result. A mismatch retains every log and fails this optional run.
        hashes = [[row["log_sha256"] for row in sample["serial"]["cases"]]
                  for sample in receipt["samples"]]
        receipt["matched_all_serial_parallel_logs"] = all(sample["matched_serial_parallel_logs"]
                                                          for sample in receipt["samples"]) and all(
            row == hashes[0] for row in hashes)
        out.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        if not receipt["matched_all_serial_parallel_logs"]:
            raise RuntimeError("Optional serial/parallel raw outputs differ; inspect original logs")


if __name__ == "__main__":
    main()

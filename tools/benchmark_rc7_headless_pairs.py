"""Opt-in paired serial/concurrent headless verification timing; never a gate."""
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
    "orbital-colony-qualification": (
        ("c25r_orbital_qualification_smoke.gd", r"^C25r Orbital qualification rows=64 paid_fits=2 failures=0$"),
        ("c26r_colony_qualification_smoke.gd", r"^C26r Colony qualification rows=44 slow=8 alternate=2 failures=0$"),
    ),
}
# The counterbalanced timing workflow remains independently opt-in.
BENCHMARK_PAIRS = {**PAIRS}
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



# The first Orbital/Colony experiment failed raw parity because the final
# authenticated routes intentionally use fresh campaign seeds. This alternative
# criterion is opt-in only; raw parity remains the default and is recorded.
# Bound the exception to the exact observed lines. Unexpected retry rows,
# schema changes, extra output or altered fixed traces fail closed.
LIVE_LAYOUTS = (
    (71, 68, ("C25r",), "C25r"),
    (60, 56, ("C25r", "C26r"), "C26r"),
)
LIVE_KEYS = {
    "C25r": set("absorbs alive banked boss_entry_tier carriers collected complete contacts diagnostic finish_tier forced gates initial_tier ledger mouse movement offered paid_rank paid_secondary peak peak_tier preboss_seconds primary quiet quiet_begin quiet_end quiet_source_ticks recovery_base resolved_q salvage samples save_retry_exercised seconds seed_root selected_paid_probe shape wave wraiths".split()),
    "C26r": set("absorbed alive banked boss_hp boss_tier carrier clear_corridors collected complete contacts crossing_details crossings diagnostic finish_tier forced gate_clock initial_tier ledger margin mouse movement offered overlap_witness pace paid paid_rank peak peak_tier preboss_seconds preserve_coil primary profile quiet quiet_begin quiet_end quiet_sources rail_contacts resolved_q safe_crossings salvage save_retry score secondary_rank seconds seed_root shape slow_carrier utility_rank wave".split()),
}


def unique_json_pairs(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError(f"Duplicate trace field: {key}")
        result[key] = value
    return result


def require_live_row(line, kind, standalone):
    prefix = (kind + " trace ").encode()
    if not line.startswith(prefix):
        raise ValueError("Unexpected authenticated route row")
    row = json.loads(line[len(prefix):], object_pairs_hook=unique_json_pairs)
    if not isinstance(row, dict) or set(row) != LIVE_KEYS[kind]:
        raise ValueError("Unexpected authenticated route schema")
    required = {"alive": True, "banked": True, "complete": True,
                "movement": True, "diagnostic": False, "primary": "pulse_cannon"}
    if kind == "C25r":
        required.update(initial_tier=3, wave=10, ledger=20, resolved_q=358,
                        save_retry_exercised=standalone, selected_paid_probe=False,
                        paid_rank=0, paid_secondary=0, recovery_base=2500,
                        salvage="warden_missile_rack",
                        carriers=["plasma_spreader", "engine_accelerator", "reflection_lens"])
    else:
        required.update(initial_tier=6, wave=7, ledger=14, resolved_q=266,
                        save_retry=True, carrier=True, salvage="induction_coil",
                        paid=True, paid_rank=5, secondary_rank=5, utility_rank=5,
                        clear_corridors=5, safe_crossings=5, crossings=5,
                        rail_contacts=0, pace="combined", preserve_coil=False,
                        slow_carrier=False, profile="colony_c26r_carryover_candidate_v1")
    if any(type(row[k]) is not type(v) or row[k] != v for k, v in required.items()):
        raise ValueError("Authenticated route authority or action predicate failed")
    if not isinstance(row["seed_root"], str) or not re.fullmatch(r"[0-9a-f]{32}", row["seed_root"]):
        raise ValueError("Malformed authenticated route seed root")
    # The original source also checks real fatal contact, Retry independent
    # streams, frozen entries, real banking/access and same-origin Continue
    # before its zero-failure marker. Keep it mandatory and do not synthesize
    # those receipts from the output. Preserve every variable gameplay field.
    for key in ("finish_tier", "peak_tier", "offered", "collected", "forced", "contacts"):
        if type(row[key]) is not int or row[key] < 0:
            raise ValueError(f"Invalid live trace metric {key}")
    if not 1 <= row["finish_tier"] <= row["peak_tier"] or row["collected"] > row["offered"]:
        raise ValueError("Invalid live trace tier/recovery")
    if any(type(row[k]) not in (int, float) or not math.isfinite(row[k]) for k in ("seconds", "preboss_seconds")) or not 0 < row["preboss_seconds"] <= row["seconds"]:
        raise ValueError("Invalid live trace timing")
    if type(row["mouse"]) is not bool:
        raise ValueError("Missing authenticated input witness")
    return row


def verify_orbital_live_parity(samples, output):
    if len(samples) != 2 or [s["order"] for s in samples] != [["serial", "parallel"], ["parallel", "serial"]]:
        raise ValueError("Two counterbalanced repeats required")
    fixed = {}
    live_roots = set()
    live_rows = []
    for sample in samples:
        for variant in sample["order"]:
            batch = sample[variant]
            if not batch["passed"] or len(batch["cases"]) != 2:
                raise ValueError("Missing or failed original qualification")
            for case_index, case in enumerate(batch["cases"]):
                script, marker = BENCHMARK_PAIRS["orbital-colony-qualification"][case_index]
                name = f'{sample["index"]}-{variant}-{Path(script).stem}.log'
                if case["log"] != name or not case["passed"] or case["returncode"] != 0:
                    raise ValueError("Wrong or failed original qualification log")
                raw = (output / name).read_bytes()
                if hashlib.sha256(raw).hexdigest() != case["log_sha256"]:
                    raise ValueError("Retained raw log hash mismatch")
                if not verify(case["returncode"], raw.decode("utf-8-sig").replace("\r\n", "\n"), marker):
                    raise ValueError("Original marker/error check failed")
                lines = raw.splitlines(keepends=True)
                count, start, kinds, decision = LIVE_LAYOUTS[case_index]
                if len(lines) != count or len(kinds) != count - start - 2:
                    raise ValueError("Unexpected original qualification log layout")
                if not lines[-2].startswith((decision + " decision ").encode()) or not re.fullmatch(marker.encode(), lines[-1].rstrip(b"\r\n")):
                    raise ValueError("Unexpected aggregate decision/marker")
                aggregate = json.loads(lines[-2].split(b" decision ", 1)[1], object_pairs_hook=unique_json_pairs)
                if aggregate.get("public_hold") is not True:
                    raise ValueError("Public completion hold missing")
                # Keep exact bytes of all fixed traces and aggregate/marker;
                # separately validate only the explicitly typed dynamic rows.
                immutable = (b"".join(lines[:start]), b"".join(lines[-2:]))
                if case_index in fixed and fixed[case_index] != immutable:
                    raise ValueError("Deterministic qualification bytes differ")
                fixed.setdefault(case_index, immutable)
                for i, kind in enumerate(kinds):
                    row = require_live_row(lines[start + i], kind, case_index == 0)
                    root = row["seed_root"]
                    if root in live_roots:
                        raise ValueError("Authenticated seed reused across independent attempts")
                    live_roots.add(root)
                    live_rows.append({"log": name, "line": start + i + 1,
                                      "kind": kind, "row": row})
    if len(live_rows) != 12 or len(live_roots) != 12:
        raise ValueError("Missing authenticated route proof")
    return {"passed": True, "deterministic_prefix_sha256": {
                str(k): hashlib.sha256(v[0]).hexdigest() for k, v in fixed.items()},
            "aggregate_marker_sha256": {
                str(k): hashlib.sha256(v[1]).hexdigest() for k, v in fixed.items()},
            "distinct_live_roots": len(live_roots), "live_rows": live_rows}


def verify_required_orbital_live(result, output):
    """Validate single original qualification; no synthetic parity."""
    if not result["passed"] or len(result["cases"]) != 2:
        raise ValueError("Missing or failed original qualification")
    roots = set()
    evidence = []
    for index, case in enumerate(result["cases"]):
        script, marker = PAIRS["orbital-colony-qualification"][index]
        name = f"required-{Path(script).stem}.log"
        if case["log"] != name or not case["passed"] or case["returncode"] != 0:
            raise ValueError("Wrong or failed original qualification log")
        raw = (output / name).read_bytes()
        if hashlib.sha256(raw).hexdigest() != case["log_sha256"]:
            raise ValueError("Retained raw log hash mismatch")
        if not verify(case["returncode"], raw.decode("utf-8-sig").replace("\r\n", "\n"), marker):
            raise ValueError("Original marker/error check failed")
        lines = raw.splitlines(keepends=True)
        count, start, kinds, decision = LIVE_LAYOUTS[index]
        if len(lines) != count or len(kinds) != count - start - 2:
            raise ValueError("Unexpected original qualification log layout")
        if not lines[-2].startswith((decision + " decision ").encode()) or not re.fullmatch(marker.encode(), lines[-1].rstrip(b"\r\n")):
            raise ValueError("Unexpected aggregate decision/marker")
        aggregate = json.loads(lines[-2].split(b" decision ", 1)[1], object_pairs_hook=unique_json_pairs)
        if aggregate.get("public_hold") is not True:
            raise ValueError("Public completion hold missing")
        for i, kind in enumerate(kinds):
            row = require_live_row(lines[start + i], kind, index == 0)
            if row["seed_root"] in roots:
                raise ValueError("Authenticated seed reused across independent attempts")
            roots.add(row["seed_root"])
        evidence.append({"script": script,
                         "deterministic_prefix_sha256": hashlib.sha256(b"".join(lines[:start])).hexdigest(),
                         "aggregate_marker_sha256": hashlib.sha256(b"".join(lines[-2:])).hexdigest()})
    if len(roots) != 3:
        raise ValueError("Missing authenticated route proof")
    return {"passed": True, "distinct_live_roots": 3, "cases": evidence}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--pair", choices=tuple(BENCHMARK_PAIRS), required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--repeats", type=int, choices=(1, 2), default=1)
    parser.add_argument("--orbital-live-proof", action="store_true")
    args = parser.parse_args()
    if args.orbital_live_proof and (args.pair != "orbital-colony-qualification" or args.repeats != 2):
        parser.error("--orbital-live-proof requires the optional Orbital/Colony pair and two repeats")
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
        if args.orbital_live_proof:
            receipt["orbital_live_proof"] = verify_orbital_live_parity(receipt["samples"], args.output)
            out.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        elif not receipt["matched_all_serial_parallel_logs"]:
            raise RuntimeError("Optional serial/parallel raw outputs differ; inspect original logs")


if __name__ == "__main__":
    main()

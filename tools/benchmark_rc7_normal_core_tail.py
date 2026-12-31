"""Opt-in timing experiment: two original independent Normal-Core test lanes.

Never a required gate. The original C27r–C30r and L10 commands, markers,
assertions and authenticated campaign chains remain untouched.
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

from benchmark_rc7_headless_pairs import ROOT, LIVE_KEYS, run_command, unique_json_pairs, verify

ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive",
          "event_horizon", "final_armada")
QUALIFICATIONS = (
    ("c27r_crimson_qualification_smoke.gd", r"^C27r Crimson qualification rows=32 failures=0$", 32),
    ("c28r_hive_qualification_smoke.gd", r"^C28r Hive qualification rows=40 failures=0$", 40),
    ("c29r_horizon_qualification_smoke.gd", r"^C29r Horizon qualification rows=56 failures=0$", 56),
    ("c30r_armada_qualification_smoke.gd", r"^C30r Armada qualification rows=56 failures=0$", 56),
)
RECOVERY = ("l10_recovery_order_smoke.gd", r"^L10 recovery sources=24 failures=0$", 24)
CASES = QUALIFICATIONS + (RECOVERY,)
TRACE_KEYS = {
    **LIVE_KEYS,
    "C27r": set("absorbed alive alternate banked boss_entry boss_hp collected complete contacts crosswind_contacts cues destroy_requested diagnostic extended finish_tier gates initial_tier ledger marked mouse offered paid paid_rank peak peak_tier preboss_seconds primary quiet quiet_sources raw_rewards reduced resolved_q salvage save_retry secondary_rank seconds seed_root shape shortened utility_rank wraith_progress wraith_start wraith_threat wraith_visible".split()),
    "C28r": set("absorbed active_diver alive alternate announcements bad_tail banked boss_entry boss_fired boss_hp boss_marks boss_target collected complete contacts defeated diagnostic dodge_first finish_tier firings gates ledger mouse offered paid paid_rank peak peak_tier preboss_seconds primary quiet quiet_sources raw_rewards reduced resolved_q salvage save_retry secondary_rank seconds seed_root shape shed_contacts shed_overlap starts tier utility_rank withdrawals".split()),
    "C29r": set("absorbed actual_flyby_x alive alternate bad_tail banked boss_entry boss_hp boss_shots bridge_margin bridge_overlap bridge_start collected complete contact_causes contacts destroy diagnostic finish_tier gates launched ledger lens_kill lens_mode mouse offered paid paid_rank peak peak_tier preboss_seconds primary probe probe_x probe_y quiet quiet_sources rail_contacts raw_rewards reduced regulator_destroyed resolved_q rim_contacts salvage samples save_retry secondary_rank seconds seed_root shape tail_samples tier utility_rank".split()),
    "C30r": set("absorbed adverse_x alive bad_tail banked boss_bolts boss_curves boss_cycles boss_entry boss_hp boss_mode collected collected_ammo complete contact_causes contacts defeats diagnostic finish_tier first_opening_hp gap_margin gates launched ledger lens_kill lens_mode linked missile_seen mouse offered openings paid paid_rank part_damage peak peak_tier picket preboss_seconds primary quiet quiet_sources rail_contacts raw_rewards reduced relay_mode resolved_q salvage samples save_retry secondary_rank seconds seed_root shape tail_samples tier utility_rank".split()),
}
# Observed original authenticated rows are intentionally re-generated on each
# invocation. Fixed fields below are also asserted by the original scripts.
LIVE_FACTS = (
    (3, 20, 358, "warden_missile_rack"),
    (6, 14, 266, "induction_coil"),
    (8, 12, 106, "flare_cannon"),
    (8, 12, 235, "relay_pod"),
    (9, 12, 106, "flux_regulator"),
    (9, 8, 93, ""),
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def parse_trace(raw, name, suffix="trace"):
    prefix = f"{name} {suffix} ".encode()
    require(raw.startswith(prefix), f"Missing exact {name} {suffix}")
    row = json.loads(raw[len(prefix):], object_pairs_hook=unique_json_pairs)
    require(isinstance(row, dict), f"{name} {suffix} must be an object")
    return row


def valid_root(value):
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{32}", value) is not None


def validate_live(raw, route_idx, terminal, roots):
    name = f"C{25 + route_idx}r"
    row = parse_trace(raw, name)
    require(set(row) == TRACE_KEYS[name], f"{name}: unexpected live trace schema")
    tier, ledger, source_q, salvage = LIVE_FACTS[route_idx]
    required = {"alive": True, "banked": True, "complete": True, "diagnostic": False,
                "primary": "pulse_cannon", "mouse": route_idx != 0,
                "initial_tier" if route_idx <= 2 else "tier": tier,
                "ledger": ledger, "resolved_q": source_q, "salvage": salvage,
                "save_retry_exercised" if route_idx == 0 else "save_retry": terminal}
    require(all(type(row[k]) is type(v) and row[k] == v for k, v in required.items()),
            f"{name}: authenticated route authority/action mismatch")
    root = row["seed_root"]
    require(valid_root(root) and root not in roots, f"{name}: reused or invalid actual seed")
    roots.add(root)
    for k in ("finish_tier", "peak_tier", "offered", "collected", "contacts"):
        require(type(row[k]) is int and row[k] >= 0, f"{name}: invalid metric {k}")
    require(1 <= row["finish_tier"] <= row["peak_tier"] and row["collected"] <= row["offered"],
            f"{name}: invalid rank or recovery")
    require(all(type(row[k]) in (int, float) and math.isfinite(row[k]) for k in
                ("seconds", "preboss_seconds")) and 0 < row["preboss_seconds"] <= row["seconds"],
            f"{name}: invalid stage timing")
    return root


def validate_armada_witness(raw, roots, origins):
    row = parse_trace(raw, "C30r", "internal witness")
    common = {"mode": "normal", "qualification": "guarded_normal_live_candidate_v1",
              "rule": "CoreV1", "version": 1}
    require(set(row) == set(common) | {"ordered_receipts", "origin_id", "public_eligible"},
            "Unexpected actual witness schema")
    require(all(type(row[k]) is type(v) and row[k] == v for k, v in common.items()) and
            row["public_eligible"] is False, "Actual internal witness public hold")
    origin = row["origin_id"]
    require(valid_root(origin) and origin not in origins and origin not in roots,
            "Reused or invalid live origin")
    origins.add(origin)
    receipts = row["ordered_receipts"]
    require(isinstance(receipts, list) and len(receipts) == len(ROUTES), "Missing actual receipt")
    for idx, (route, root, receipt) in enumerate(zip(ROUTES, roots, receipts)):
        wanted = {**common, "entry_profile": route + ":normal_live_candidate_v1",
                  "field": "Classic", "origin_id": origin, "origin_kind": "campaign",
                  "receipt": root, "revision": idx, "route": route, "score": None}
        require(isinstance(receipt, dict) and set(receipt) == set(wanted) and
                all(type(receipt[k]) is type(v) and receipt[k] == v for k, v in wanted.items()),
                "Six actual ordered same-origin receipts do not match trace roots")


def validate_recovery(lines):
    # All 24 exact mode/route offers, source IDs and lexical recovery tokens
    # are deterministic and must be present in their original order.
    expected = [(mode, route, 19001 + m * 100 + r)
                for m, mode in enumerate(("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell"))
                for r, route in enumerate(ROUTES)]
    rows = [parse_trace(line, "L10", "recovery") for line in lines if line.startswith(b"L10 recovery {")]
    require(len(rows) == len(expected), "Missing canonical recovery traces")
    for row, (mode, route, seed) in zip(rows, expected):
        require(set(row) == {"actual", "expected", "mode", "route", "seed", "source", "tokens"} and
                row["mode"] == mode and row["route"] == route and type(row["seed"]) is int and
                row["seed"] == seed and isinstance(row["source"], str) and
                re.fullmatch(r"[0-9a-f]{64}", row["source"]), "Unexpected canonical recovery proof")
        names, tokens = row["actual"], row["tokens"]
        require(isinstance(names, list) and all(isinstance(n, str) for n in names) and
                names == row["expected"] == sorted(set(names)) and isinstance(tokens, list) and
                len(tokens) == len(names) and all(isinstance(token, str) and
                token.startswith("rc2.new:" + name + ":") for name, token in zip(names, tokens)),
                "Recovery token/source order mismatch")


def command(godot, script, root=ROOT):
    argv = [str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60",
            "--script", str(root / "tools" / script)]
    if script == RECOVERY[0]:
        argv.append("res://rc/private_core_entry.tscn")
    return argv


def run_arm(godot, output, prefix, parallel, runner=run_command, root=ROOT):
    def one(case):
        script, marker, _ = case
        path = output / f"{prefix}-{Path(script).stem}.log"
        return runner(command(godot, script, root), marker, path, root)

    def qualifications():
        return [one(case) for case in QUALIFICATIONS]

    start = time.perf_counter()
    if parallel:
        with ThreadPoolExecutor(max_workers=2) as pool:
            recovery = pool.submit(one, RECOVERY)
            rows = qualifications() + [recovery.result()]
    else:
        rows = qualifications() + [one(RECOVERY)]
    return {"wall_seconds": time.perf_counter() - start, "cases": rows,
            "passed": all(row["passed"] for row in rows)}


def verify_arm(batch, output, prefix, fixed, roots, origins):
    require(batch["passed"] and len(batch["cases"]) == len(CASES), "Original test failed or missing")
    for idx, ((script, marker, count), case) in enumerate(zip(CASES, batch["cases"])):
        name = f"{prefix}-{Path(script).stem}.log"
        require(case["log"] == name and case["passed"] and case["returncode"] == 0,
                "Wrong/failed original test log")
        raw = (output / name).read_bytes()
        require(hashlib.sha256(raw).hexdigest() == case["log_sha256"], "Raw log hash differs")
        require(verify(0, raw.decode("utf-8-sig").replace("\r\n", "\n"), marker),
                "Original marker/error contract failed")
        lines = raw.splitlines(keepends=True)
        require(lines and re.fullmatch(marker.encode(), lines[-1].rstrip(b"\r\n")),
                "Missing exact final marker")
        if script == RECOVERY[0]:
            # All L10 roots and recovery tokens are deterministic: no exceptions.
            validate_recovery(lines)
            comparable = raw
        else:
            name = f"C{27 + idx}r"
            live_count = 3 + idx
            witness_count = int(idx == 3)
            start = len(lines) - (live_count + witness_count + 2)
            require(start >= count and
                    sum(line.startswith((name + " trace ").encode()) for line in lines[:start]) == count,
                    "Wrong fixed qualification row count")
            deterministic = [line for line in lines[:start] if line.startswith((name + " trace ").encode())]
            for line in deterministic:
                row = parse_trace(line, name)
                require(set(row) == TRACE_KEYS[name] and row.get("diagnostic") is True,
                        "Unexpected diagnostic row in fixed prefix")
            # All originals run the real chained title/Continue/Retry,
            # fresh-stream, salvage, cold-bank and no-public-mutation assertions.
            # Only these fixed-position actual traces may vary between runs:
            # retain raw bytes and check them instead of hiding them.
            live_roots = [validate_live(lines[start + j], j, j == live_count - 1, roots)
                          for j in range(live_count)]
            if witness_count:
                validate_armada_witness(lines[start + live_count], live_roots, origins)
            decision = parse_trace(lines[-2], name, "decision")
            require(decision.get("public_hold") is True and decision.get("rows") == count and
                    decision.get("clears") == count, "Exact aggregate qualification failed")
            comparable = b"".join(lines[:start] + lines[-2:])
        digest = hashlib.sha256(comparable).hexdigest()
        require(fixed.setdefault(script, digest) == digest, f"Fixed source proof differs: {script}")

def verify_trials(samples, output):
    require(len(samples) == 2 and [s["order"] for s in samples] ==
            [["serial", "parallel"], ["parallel", "serial"]], "Two counterbalanced repeats required")
    fixed, roots, origins = {}, set(), set()
    for i, sample in enumerate(samples):
        require(sample["index"] == i, "Wrong repeat index")
        for arm in sample["order"]:
            verify_arm(sample[arm], output, f"{i}-{arm}", fixed, roots, origins)
    require(len(roots) == 72 and len(origins) == 4, "Missing independent authenticated roots or origins")
    return {"passed": True, "distinct_live_roots": len(roots), "distinct_armada_origins": len(origins),
            "fixed_and_aggregate_sha256": fixed}


def verify_required_arm(batch, output):
    fixed, roots, origins = {}, set(), set()
    verify_arm(batch, output, "required", fixed, roots, origins)
    require(len(roots) == 18 and len(origins) == 1, "Missing required independent authenticated roots or origin")
    return {"passed": True, "distinct_live_roots": len(roots), "distinct_armada_origins": len(origins),
            "fixed_and_aggregate_sha256": fixed}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    args = parser.parse_args()
    args.output = args.output.resolve()
    args.output.mkdir(parents=True, exist_ok=False)
    engine = subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip()
    require(engine.startswith("4.7.2.stable.official.ed1daf0bf"), "Wrong exact editor")
    identity = {k: subprocess.check_output(["git", "rev-parse", rev], cwd=ROOT, text=True).strip()
                for k, rev in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game"))}
    require(identity["commit"] == args.expected_head, "Wrong candidate commit")
    receipt = {**identity, "engine": engine, "platform": platform.platform(),
               "cpu_count": os.cpu_count(), "native_windows": os.name == "nt",
               "workers": 2, "samples": []}
    path = args.output / "timing.json"
    for i, order in enumerate((("serial", "parallel"), ("parallel", "serial"))):
        trial = {"index": i, "order": list(order)}
        for arm in order:
            trial[arm] = run_arm(args.godot, args.output, f"{i}-{arm}", arm == "parallel")
            print(json.dumps({"index": i, "arm": arm, **trial[arm]}), flush=True)
        receipt["samples"].append(trial)
        path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    receipt["parity"] = verify_trials(receipt["samples"], args.output)
    path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print("OPTIONAL NORMAL CORE TAIL PARITY " + json.dumps(receipt["parity"]), flush=True)
    # This optional comparison may be run against clean candidate source, no
    # script or game source can be modified by the test invocations.
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()

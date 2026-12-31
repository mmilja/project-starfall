"""Opt-in C3 X10/X11 paired native timing experiment, never a gate.

Both original source commands keep their own actual six-route Normal
authorization and 17-row Expert stage proof. Fresh Normal roots are
validated separately; every other original output byte must match
between the two counterbalanced serial/concurrent trials.
"""
import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import platform
import re
import subprocess

from benchmark_rc7_headless_pairs import ROOT, run_batch, run_command, unique_json_pairs, verify
from benchmark_rc7_normal_core_tail import LIVE_FACTS, TRACE_KEYS, parse_trace, valid_root

CASES = (
    ("x10_expert_crimson_stage_smoke.gd", r"^X10 Expert Crimson stage rows=17 failures=0$",
     {"X08": 18, "X09": 18, "X10": 17}),
    ("x11_expert_hive_stage_smoke.gd", r"^X11 Expert Hive stage rows=17 failures=0$",
     {"X08": 18, "X09": 18, "X10": 18, "X11": 17}),
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def command(godot, script, root=ROOT):
    # Both original Windows steps omit the optional trailing scene.
    return [str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps",
            "60", "--script", str(root / "tools" / script)]


def actions(godot, output, prefix, root=ROOT, runner=run_command):
    result = []
    for script, marker, _ in CASES:
        argv = command(godot, script, root)
        path = output / f"{prefix}-{Path(script).stem}.log"
        result.append(lambda argv=argv, marker=marker, path=path: runner(argv, marker, path, root))
    return result


def normal_authority(lines, roots):
    # X10/X11 use normal_warden_chain(), not the C27-C30 authentication
    # fixture: it selects Warden plasma from the first real bank and does
    # not force a final Retry Save. These six logged rows precede the fixed
    # Expert stage trials and are the only intentionally varying bytes.
    indices = [i for i, line in enumerate(lines) if re.match(rb"C\d+r trace ", line)]
    require(len(indices) == 6 and indices == list(range(indices[0], indices[0] + 6)),
            "Missing/out-of-order original Normal authority traces")
    for idx, position in enumerate(indices):
        name = f"C{25 + idx}r"
        row = parse_trace(lines[position], name)
        require(set(row) == TRACE_KEYS[name], f"{name}: actual Normal schema mismatch")
        tier, ledger, source_q, salvage = LIVE_FACTS[idx]
        if idx == 0:
            salvage = "warden_plasma_cannon"
        required = {"alive": True, "banked": True, "complete": True, "diagnostic": False,
                    "primary": "pulse_cannon", "mouse": idx != 0,
                    "initial_tier" if idx <= 2 else "tier": tier,
                    "ledger": ledger, "resolved_q": source_q, "salvage": salvage,
                    "save_retry_exercised" if idx == 0 else "save_retry": False}
        require(all(type(row[k]) is type(v) and row[k] == v for k, v in required.items()),
                f"{name}: actual Normal authorization predicate failed")
        seed = row["seed_root"]
        require(valid_root(seed) and seed not in roots, "Invalid/repeated authentic Normal seed")
        roots.add(seed)
        require(all(type(row[k]) is int and row[k] >= 0 for k in
                    ("finish_tier", "peak_tier", "offered", "collected", "contacts")) and
                1 <= row["finish_tier"] <= row["peak_tier"] and row["collected"] <= row["offered"],
                "Invalid actual Normal rank/recovery evidence")
        require(all(type(row[k]) in (int, float) and math.isfinite(row[k]) for k in
                    ("seconds", "preboss_seconds")) and 0 < row["preboss_seconds"] <= row["seconds"],
                "Invalid actual Normal route timing")
    return indices


def strict_json(raw):
    def nonfinite(raw):
        raise ValueError(f"Invalid Expert trace number: {raw}")
    return json.loads(raw, object_pairs_hook=unique_json_pairs, parse_constant=nonfinite)


def validate_fixed(lines, case_idx, marker, expected_counts, roots):
    require(lines and re.fullmatch(marker.encode(), lines[-1].rstrip(b"\r\n")),
            "Missing original Expert stage completion marker")
    dynamic = normal_authority(lines, roots)
    actual = f"X{10 + case_idx:02}"
    trace_indices = [i for i, line in enumerate(lines) if re.match(rb"X\d+ trace ", line)]
    require(trace_indices and min(trace_indices) > dynamic[-1], "Expert trials before actual Normal authorization")
    grouped = {kind: [] for kind in expected_counts}
    for position in trace_indices:
        kind = lines[position].split(b" ", 1)[0].decode()
        require(kind in grouped, "Unexpected Expert trial kind")
        row = strict_json(lines[position][len(kind + " trace "):])
        require(isinstance(row, dict) and row.get("accepted") is True and row.get("banked") is False and
                valid_root(row.get("seed_root")), "Invalid original Expert diagnostic trace")
        grouped[kind].append(row)
    require({kind: len(rows) for kind, rows in grouped.items()} == expected_counts,
            "Incomplete original Expert stage/prior-stage trial matrix")
    prefix = f"{actual} actual stages ".encode()
    require(lines[-2].startswith(prefix), "Missing actual Expert stage aggregate")
    aggregate = strict_json(lines[-2][len(prefix):])
    require(isinstance(aggregate, list) and aggregate == grouped[actual] and len(aggregate) == 17,
            "Actual Expert aggregate does not match all 17 original traces")
    # Keep every original fixed trace, aggregate and other log line, with
    # only six exactly positioned and validated live rows excluded.
    return b"".join(line for i, line in enumerate(lines) if i not in dynamic)


def verify_arm(batch, output, prefix, fixed, roots):
    require(batch["passed"] and len(batch["cases"]) == len(CASES), "Original Expert test failed or missing")
    for idx, ((script, marker, expected), case) in enumerate(zip(CASES, batch["cases"])):
        name = f"{prefix}-{Path(script).stem}.log"
        require(case["log"] == name and case["passed"] and case["returncode"] == 0,
                "Wrong/failed original Expert test log")
        raw = (output / name).read_bytes()
        require(hashlib.sha256(raw).hexdigest() == case["log_sha256"], "Raw log hash differs")
        require(verify(0, raw.decode("utf-8-sig").replace("\r\n", "\n"), marker),
                "Original marker/error contract failed")
        comparable = validate_fixed(raw.splitlines(keepends=True), idx, marker, expected, roots)
        digest = hashlib.sha256(comparable).hexdigest()
        require(fixed.setdefault(script, digest) == digest, f"Fixed Expert trial proof differs: {script}")


def verify_trials(samples, output):
    require(len(samples) == 2 and [s["order"] for s in samples] ==
            [["serial", "parallel"], ["parallel", "serial"]], "Two counterbalanced trials required")
    fixed, roots = {}, set()
    for i, sample in enumerate(samples):
        require(sample["index"] == i, "Wrong repeat index")
        for arm in sample["order"]:
            verify_arm(sample[arm], output, f"{i}-{arm}", fixed, roots)
    require(len(roots) == 48, "Missing independent authentic Normal roots")
    return {"passed": True, "distinct_normal_live_roots": len(roots),
            "fixed_and_aggregate_sha256": fixed}


def verify_required_arm(batch, output):
    fixed, roots = {}, set()
    verify_arm(batch, output, "required", fixed, roots)
    require(len(roots) == 12, "Missing required independent authentic Normal roots")
    return {"passed": True, "distinct_normal_live_roots": len(roots),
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
            trial[arm] = run_batch(actions(args.godot, args.output, f"{i}-{arm}"), 1 if arm == "serial" else 2)
            print(json.dumps({"index": i, "arm": arm, **trial[arm]}), flush=True)
        a, b = trial["serial"]["wall_seconds"], trial["parallel"]["wall_seconds"]
        trial["execution_reduction_percent"] = 100 * (1 - b / a)
        receipt["samples"].append(trial)
        path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    receipt["parity"] = verify_trials(receipt["samples"], args.output)
    path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print("OPTIONAL EXPERT EARLY PAIR PARITY " + json.dumps(receipt["parity"]), flush=True)
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()

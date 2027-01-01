"""Run paired, disposable-profile RC7 lifecycle benchmarks on one machine.

An exported PCK is opened with the matching Godot editor, not the standalone
EXE. No campaign progress is banked; capture outputs contain no playable build.
"""
import argparse
import hashlib
import json
import math
import os
import re
from pathlib import Path
import subprocess
import tempfile
import shutil
import statistics
import time
from rc7_certified_sources_package import strict_json

FIXTURE_SHA = "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
MODES = ("normal", "expert", "bullet_campaign", "expert_bullet_campaign")
ROUTES = ("orbital_defense", "final_armada")


TRANSITION_LABELS = ("launch_fresh_process", "retry_other_root", "retry_warm_root_1", "retry_warm_root_2")


def _finite_number(value):
    return type(value) in (int, float) and math.isfinite(value)


def _hex_digest(value, digits):
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{%d}" % digits, value) is not None


def verify_transition_evidence(measurements):
    """Check exact measurement integrity, not a performance threshold."""
    transitions = measurements.get("transitions", [])
    if (measurements.get("transition_profile_unchanged") is not True or measurements.get("fixture_sha256") != FIXTURE_SHA
            or not isinstance(transitions, list) or not all(isinstance(row, dict) for row in transitions)
            or tuple(row.get("label") for row in transitions) != TRANSITION_LABELS):
        raise RuntimeError("Missing transition/profile evidence")
    installed = {"certified_active", "alias_ok", "fresh_attempt_graph", "live_source_signature"}
    for index, row in enumerate(transitions):
        intervals = row.get("intervals_ms", [])
        if (not isinstance(intervals, list) or not intervals or type(row.get("frame_count")) is not int
                or row["frame_count"] != len(intervals) or not all(_finite_number(x) and x >= 0 for x in intervals)):
            raise RuntimeError("Invalid delivered process-frame samples")
        ordered = sorted(intervals)
        stats = {f"p{int(p*100)}_ms": ordered[max(0, math.ceil(len(ordered)*p)-1)] for p in (.50, .95, .99)}
        stats["max_ms"] = ordered[-1]
        if (not isinstance(row.get("wall"), dict) or set(row["wall"]) != set(stats)
                or any(not _finite_number(row["wall"][k]) or
                       not math.isclose(stats[k], row["wall"][k], rel_tol=1e-10, abs_tol=1e-8) for k in stats)):
            raise RuntimeError("Inconsistent transition percentiles")
        for threshold in (33, 100, 1000):
            count = row.get(f"intervals_over_{threshold}ms")
            if type(count) is not int or count != sum(x > threshold for x in intervals):
                raise RuntimeError("Inconsistent transition gap counts")
        if not all(_finite_number(row.get(k)) and row[k] >= 0 for k in ("elapsed_ms", "callback_ms", "first_process_frame_ms")):
            raise RuntimeError("Invalid transition timestamps")
        if not all(_finite_number(row.get(k)) and (row[k] == -1 or row[k] >= 0) for k in ("ack_control_ms", "ack_process_frame_ms")):
            raise RuntimeError("Invalid acknowledgement timestamps")
        elapsed, callback, first = (row[k] for k in ("elapsed_ms", "callback_ms", "first_process_frame_ms"))
        ack_control, ack_frame = (row[k] for k in ("ack_control_ms", "ack_process_frame_ms"))
        # The first frame gap begins before begin_transition. Every further
        # gap lies between actual delivered frames inside the measured window.
        # Allow only microsecond representation rounding, no time budget.
        rounding = .001 + .0005 * len(intervals)
        if (callback > first + rounding or first > elapsed + rounding
                or intervals[0] + rounding < first
                or first + math.fsum(intervals[1:]) > elapsed + rounding):
            raise RuntimeError("Impossible transition callback/frame timing partition")
        if (index > 0 and (ack_control != -1 or ack_frame != -1)) or (
                ack_control >= 0 and not callback - rounding <= ack_control <= elapsed + rounding) or (
                ack_frame >= 0 and not first - rounding <= ack_frame <= elapsed + rounding) or (
                ack_control >= 0 and ack_frame >= 0 and ack_control > ack_frame + rounding):
            raise RuntimeError("Impossible transition acknowledgement order")
        if (not _hex_digest(row.get("root"), 32)
                or not all(_hex_digest(row.get(k), 64) for k in ("source_signature", "receipts_sha256"))
                or type(row.get("total_q")) is not int or row["total_q"] <= 0
                or type(row.get("entry_tier")) is not int or not 1 <= row["entry_tier"] <= 30):
            raise RuntimeError("Invalid exact transition source/rank receipt")
        if installed & row.keys() and (not installed <= row.keys()
                or type(row["certified_active"]) is not bool or row["alias_ok"] is not True
                or row["fresh_attempt_graph"] is not True or row["live_source_signature"] != row["source_signature"]):
            raise RuntimeError("Invalid installed transition graph receipt")
    keys = ("root", "source_signature", "receipts_sha256", "total_q", "entry_tier")
    if transitions[0]["root"] == transitions[1]["root"] or any(
            any(transitions[i][k] != transitions[i+2][k] for k in keys) for i in range(2)):
        raise RuntimeError("Invalid repeated-root evidence")
    launch, retry = transitions[:2]
    if (type(measurements.get("entry_tier")) is not int or measurements["entry_tier"] != launch["entry_tier"]
            or measurements.get("source_root") != launch["root"] or measurements.get("source_signature") != launch["source_signature"]
            or measurements.get("retry_root") != retry["root"] or measurements.get("retry_signature") != retry["source_signature"]
            or not all(_finite_number(measurements.get(k)) and measurements[k] >= 0 for k in
                       ("launch_callback_ms", "launch_scene_ready_ms", "retry_ms"))
            or measurements["launch_callback_ms"] != launch["callback_ms"]
            or not launch["callback_ms"] <= measurements["launch_scene_ready_ms"] <= launch["elapsed_ms"] + .001
            or not retry["callback_ms"] <= measurements["retry_ms"] <= retry["elapsed_ms"] + .001):
        raise RuntimeError("Top-level launch/retry identity or timing differs from actual transition")


def run_one(args, variant, mode, route, expectation=None):
    pack = getattr(args, variant).resolve()
    root = args.output.resolve() / f"{mode}-{route}" / variant
    root.mkdir(parents=True, exist_ok=True)
    captures = root / "captures"
    captures.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="starfall-lifecycle-") as temp:
        temp = Path(temp)
        for name in ("data", "config", "cache", "local"):
            (temp / name).mkdir()
        env = dict(os.environ, APPDATA=str(temp / "data"), LOCALAPPDATA=str(temp / "local"),
                   XDG_DATA_HOME=str(temp / "data"), XDG_CONFIG_HOME=str(temp / "config"),
                   XDG_CACHE_HOME=str(temp / "cache"), PERF_FIXTURE=str(args.fixture.resolve()),
                   PERF_CAPTURE_DIR=str(captures) if not args.headless else "")
        command = [str(args.godot.resolve()), "--main-pack", str(pack), "--audio-driver", "Dummy",
                   "--max-fps", "120", "--script", str(args.probe.resolve())]
        if args.headless:
            command.insert(1, "--headless")
        command += ["--", mode, route]
        if args.transition_frames:
            command.append("--transition-frames")
        if expectation:
            command.append("--expect-" + expectation)
        print(f"Starting {mode}/{route} {variant}", flush=True)
        # Stream stage receipts instead of hiding long transitions until exit.
        proc = subprocess.Popen(command, env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, errors="replace")
        lines = []
        with (root / "run.log").open("w", encoding="utf-8") as log:
            for line in proc.stdout:
                lines.append(line)
                log.write(line)
                log.flush()
                if line.startswith(("LIFECYCLE STAGE ", "LIFECYCLE FAIL", "SCRIPT ERROR:")):
                    print(line.rstrip(), flush=True)
        code = proc.wait()
        output = "".join(lines)
        prefix = "LIFECYCLE RESULT "
        rows = [strict_json(line[len(prefix):]) for line in output.splitlines() if line.startswith(prefix)]
        errors = [line for line in output.splitlines() if line.startswith("ERROR:") and "resources still in use at exit" not in line]
        if code or len(rows) != 1 or errors or "SCRIPT ERROR:" in output or "LIFECYCLE FAIL" in output:
            raise RuntimeError(f"{mode}/{route} {variant}: {output[-3000:]}")
        row = rows[0]
        if (row["mode"], row["route"], row["headless"]) != (mode, route, args.headless):
            raise RuntimeError(f"Unexpected benchmark scope: {row}")
        (root / "result.json").write_text(json.dumps(row, indent=2) + "\n", encoding="utf-8")
        print(f"{variant} launch={row['measurements']['launch_scene_ready_ms']:.1f}ms "
              f"retry={row['measurements']['retry_ms']:.1f}ms", flush=True)
        return row


def boot_sample(args, variant, populated):
    pack = getattr(args, variant).resolve()
    root = args.output.resolve() / "startup" / variant / ("populated" if populated else "fresh")
    root.mkdir(parents=True, exist_ok=True)
    values = []
    for index in range(3):
        with tempfile.TemporaryDirectory(prefix="starfall-startup-") as temp:
            temp = Path(temp)
            for name in ("data", "config", "cache", "local"):
                (temp / name).mkdir()
            if populated:
                profile = temp / "data" / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / "Project Starfall RC7 L42 Cyclic" / "c16-probe" / "rc2" / "human-session.save"
                profile.parent.mkdir(parents=True)
                shutil.copyfile(args.fixture, profile)
            env = dict(os.environ, APPDATA=str(temp / "data"), LOCALAPPDATA=str(temp / "local"),
                       XDG_DATA_HOME=str(temp / "data"), XDG_CONFIG_HOME=str(temp / "config"), XDG_CACHE_HOME=str(temp / "cache"))
            command = [str(args.godot.resolve()), "--main-pack", str(pack), "--audio-driver", "Dummy", "--quit-after", "12"]
            if args.headless:
                command.insert(1, "--headless")
            start = time.monotonic()
            proc = subprocess.Popen(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                    text=True, errors="replace")
            marker_ms, lines = None, []
            for line in proc.stdout:
                lines.append(line)
                if "R01 PRIVATE CORE READY:" in line and marker_ms is None:
                    marker_ms = (time.monotonic() - start) * 1000
            code = proc.wait()
            output = "".join(lines)
            (root / f"run-{index}.log").write_text(output, encoding="utf-8")
            if code or marker_ms is None or "SCRIPT ERROR:" in output:
                raise RuntimeError(f"Startup probe {variant}/{populated}: {output[-2000:]}")
            if populated and hashlib.sha256(profile.read_bytes()).hexdigest() != FIXTURE_SHA:
                raise RuntimeError("Startup changed the pinned generated profile")
            values.append(marker_ms)
            print(f"STARTUP {variant} {'populated' if populated else 'fresh'} {index} {marker_ms:.1f}ms", flush=True)
    return {"samples_ms": values, "median_ms": statistics.median(values)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("godot", "baseline", "candidate", "fixture", "output"):
        parser.add_argument(f"--{arg}", required=True, type=Path)
    parser.add_argument("--probe", type=Path, default=Path(__file__).with_name("rc7_lifecycle_probe.gd"))
    parser.add_argument("--mode", choices=MODES, required=True)
    parser.add_argument("--route", choices=ROUTES, action="append")
    parser.add_argument("--headless", action="store_true")
    parser.add_argument("--transition-frames", action="store_true", help="Measure every delivered process-frame gap on Launch and three Retries (including both warm roots)")
    parser.add_argument("--boot", action="store_true", help="Also record three fresh and three populated unmodified application boots per pack")
    args = parser.parse_args()
    if hashlib.sha256(args.fixture.read_bytes()).hexdigest() != FIXTURE_SHA:
        raise ValueError("Not the pinned generated historic profile")
    args.output.mkdir(parents=True, exist_ok=True)
    # Counterbalance order between modes, on the same runner, using a fresh
    # disposable data folder per invocation. Fixed caps are not FPS targets.
    order = ["baseline", "candidate"] if args.mode in ("normal", "bullet_campaign") else ["candidate", "baseline"]
    if args.boot:
        bootstrap = {variant: {"fresh": boot_sample(args, variant, False), "populated": boot_sample(args, variant, True)} for variant in order}
        (args.output / "startup.json").write_text(json.dumps({"headless": args.headless, "time_basis": "process start to observed ready log line", "samples": bootstrap}, indent=2) + "\n", encoding="utf-8")
    pairs = []
    for route in args.route or ROUTES:
        results = {variant: run_one(args, variant, args.mode, route) for variant in order}
        before, after = results["baseline"], results["candidate"]
        a, b = before["measurements"], after["measurements"]
        keys = ("source_root", "source_signature", "retry_root", "retry_signature", "entry_tier")
        if any(a[k] != b[k] for k in keys) or before["renderer"] != after["renderer"] or before["engine"] != after["engine"]:
            raise RuntimeError("Not a matched real source/renderer pair")
        if args.transition_frames:
            evidence_keys = ("label", "root", "source_signature", "receipts_sha256", "total_q", "entry_tier")
            for measurements in (a, b):
                verify_transition_evidence(measurements)
            if any(any(x[k] != y[k] for k in evidence_keys) for x, y in zip(a["transitions"], b["transitions"])):
                raise RuntimeError("Warm/cold transition roots or receipts mismatch")
        scalar = {k: {"before": a[k], "after": b[k]} for k in sorted(a.keys() & b.keys())
                  if k.endswith("_ms") and isinstance(a[k], (int, float)) and isinstance(b[k], (int, float))}
        pairs.append({"mode": args.mode, "route": route, "engine": before["engine"], "renderer": before["renderer"],
                      "headless": args.headless, "matched_source": {k: a[k] for k in keys}, "callback_ms": scalar,
                      "samples": {"baseline": a, "candidate": b}})
    (args.output / f"paired-{args.mode}.json").write_text(json.dumps(pairs, indent=2) + "\n", encoding="utf-8")
    print(f"LIFECYCLE PAIRS {len(pairs)} verified", flush=True)


if __name__ == "__main__":
    main()

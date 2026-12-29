"""Measure the exact standalone Windows game's title entry, not editor startup.

Use the already verified native EXE and PCK. Every sample uses a disposable
profile. Record only timing receipts and logs; never publish game binaries.
"""
import hashlib
import json
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import tempfile
import time

ENTRY_READY = "R01 PRIVATE CORE READY: isolated settings and campaign; live Core entry"
READY = "RC7 TITLE FRAME READY: deferred combat offer"
PROFILE_NAMESPACE = Path("Godot/app_userdata/Project Starfall RC7 L42 Cyclic/c16-probe/rc2/human-session.save")
POLL_SECONDS = 0.02


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def observe_logged_process(command, env, cwd, log, marker=READY):
    """Use log observations as upper bounds, including observation latency.

    If the marker is first visible only at process exit, do not claim a
    live title timing. No artificial process timeout is introduced.
    """
    start = time.monotonic_ns()
    first_log_ms = renderer_ms = entry_ms = ready_ms = None
    renderer_line = None
    ready_live = False
    with subprocess.Popen(command, env=env, cwd=cwd,
                          stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as proc:
        while True:
            finished = proc.poll() is not None
            try:
                output = log.read_text(encoding="utf-8", errors="replace") if log.is_file() else ""
            except PermissionError:
                if finished:
                    raise
                # The Windows logger may have the file open exclusively.
                # Wait for the next observation; never infer a live marker.
                output = ""
            elapsed = (time.monotonic_ns() - start) / 1e6
            if output and first_log_ms is None:
                first_log_ms = elapsed
            if renderer_ms is None:
                for line in output.splitlines():
                    if line.startswith("OpenGL API "):
                        renderer_ms, renderer_line = elapsed, line
                        break
            if ENTRY_READY in output and entry_ms is None:
                entry_ms = elapsed
            if marker in output and ready_ms is None:
                ready_ms = elapsed
                ready_live = not finished and proc.poll() is None
            if finished:
                break
            time.sleep(POLL_SECONDS)
        code = proc.wait()
    errors = [line for line in output.splitlines() if line.startswith(("SCRIPT ERROR:", "ERROR:"))
              and "resources still in use at exit" not in line]
    if code or output.count(marker) != 1 or errors:
        raise RuntimeError(f"Native title boot failed (exit={code}): {output[-1800:]}")
    return {"first_log_observed_ms": first_log_ms, "renderer_observed_ms": renderer_ms,
            "entry_observed_ms": entry_ms,
            "renderer_line": renderer_line, "angle_fallback": "switching to ANGLE" in output,
            "ready_observed_ms": ready_ms,
            "ready_observed_while_running": ready_live, "exit_observed_ms": elapsed}


def measure_native_boot(exe, pack, proof, fixture, fixture_sha, output):
    """Three fresh and populated graphical boots, plus three fresh headless.

    Both modes use Dummy audio, matching existing Windows CI (which has no
    physical audio endpoint). Headless is diagnostic, not a usability target.
    """
    if os.name != "nt" or digest(exe) != proof["exe_sha256"] or digest(pack) != proof["pack_sha256"]:
        raise RuntimeError("Wrong native Windows executable or package")
    if exe.parent != pack.parent or digest(fixture) != fixture_sha:
        raise RuntimeError("Wrong native layout or historical fixture")
    output.mkdir(parents=True, exist_ok=True)
    results = {}
    for name, headless, populated in (("graphical_fresh", False, False),
                                      ("graphical_populated", False, True),
                                      ("headless_fresh", True, False)):
        samples = []
        for index in range(3):
            with tempfile.TemporaryDirectory(prefix="rc7-native-boot-") as temp:
                temp = Path(temp)
                for folder in ("data", "config", "cache", "local"):
                    (temp / folder).mkdir()
                profile = temp / "data" / PROFILE_NAMESPACE
                if populated:
                    profile.parent.mkdir(parents=True)
                    shutil.copyfile(fixture, profile)
                env = dict(os.environ, APPDATA=str(temp / "data"), LOCALAPPDATA=str(temp / "local"),
                           XDG_DATA_HOME=str(temp / "data"), XDG_CONFIG_HOME=str(temp / "config"),
                           XDG_CACHE_HOME=str(temp / "cache"))
                log = temp / "boot.log"
                command = [str(exe.resolve()), "--audio-driver", "Dummy", "--quit-after", "60", "--log-file", str(log)]
                if headless:
                    command.insert(1, "--headless")
                row = observe_logged_process(command, env, exe.parent, log)
                if row["entry_observed_ms"] is None:
                    raise RuntimeError("Initial title entry marker missing")
                if populated and digest(profile) != fixture_sha:
                    raise RuntimeError("Native title boot modified the generated historical profile")
                row["populated_profile_unchanged"] = True if populated else None
                shutil.copyfile(log, output / f"{name}-{index}.log")
                samples.append(row)
                print(f"NATIVE TITLE {name} {index} observed_ms={row['ready_observed_ms']:.1f} live={row['ready_observed_while_running']}", flush=True)
        live = all(row["ready_observed_while_running"] for row in samples)
        results[name] = {"samples": samples, "all_ready_observed_while_running": live,
                         "median_live_ready_observed_ms": statistics.median(row["ready_observed_ms"] for row in samples) if live else None}
    receipt = {"commit": proof["commit"], "tree": proof["tree"], "game_tree": proof["game_tree"],
               "exe_sha256": proof["exe_sha256"], "pack_sha256": proof["pack_sha256"],
               "fixture_sha256": fixture_sha, "audio_driver": "Dummy", "poll_seconds": POLL_SECONDS,
               "time_basis": "process start to deferred-combat idle-title marker after a complete process frame; an upper bound, not first-pixel timing", "results": results}
    (output / "native-startup.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    return receipt

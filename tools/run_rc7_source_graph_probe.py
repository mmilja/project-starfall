"""Nonbanking RC7 graph feasibility: create/read only temporary local data.

No profile from the player, no runtime admission, no publication of artifacts.
The output contains only timings and parity results. This is not a shipping
artifact decoder or a substitute for independent runtime verification.
"""
import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile

MODES = ("normal_campaign_contract_v1", "bullet_campaign_contract_v1", "expert_bullet_campaign_contract_v1")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot", type=Path, required=True)
    p.add_argument("--pack", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--mode", choices=MODES, action="append")
    args = p.parse_args()
    engine = subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip()
    if engine != "4.7.2.stable.official.ed1daf0bf":
        raise ValueError(f"Expected exact Godot 4.7.2: {engine}")
    results = []
    with tempfile.TemporaryDirectory(prefix="starfall-source-graph-diagnostic-") as temp:
        temp = Path(temp)
        for name in ("data", "config", "cache", "local"):
            (temp / name).mkdir()
        base = Path(__file__).resolve().parent
        env = dict(os.environ, XDG_DATA_HOME=str(temp / "data"), XDG_CONFIG_HOME=str(temp / "config"),
                   XDG_CACHE_HOME=str(temp / "cache"), APPDATA=str(temp / "data"), LOCALAPPDATA=str(temp / "local"),
                   RC7_GRAPH_DIAGNOSTIC="generated-disposable", GRAPH_CODEC=str(base / "rc7_source_graph_codec.gd"))
        for mode in args.mode or MODES:
            for phase in ("build", "load"):
                command = [str(args.godot.resolve()), "--headless", "--main-pack", str(args.pack.resolve()),
                           "--audio-driver", "Dummy", "--script", str(base / "rc7_source_graph_probe.gd"), "--", phase, mode]
                proc = subprocess.run(command, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace")
                prefix = f"ARTIFACT {phase.upper()} "
                rows = [json.loads(line[len(prefix):]) for line in proc.stdout.splitlines() if line.startswith(prefix)]
                if proc.returncode or len(rows) != (1 if phase == "build" else 2) or "ARTIFACT FAIL" in proc.stdout or "SCRIPT ERROR:" in proc.stdout or "ERROR:" in proc.stdout:
                    raise RuntimeError(proc.stdout[-4000:])
                results.extend(rows)
                print(f"{mode} {phase}: {len(rows)} exact diagnostic result(s)", flush=True)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps({"engine": engine, "local_nonbanking_only": True, "samples": results}, indent=2) + "\n")


if __name__ == "__main__":
    main()

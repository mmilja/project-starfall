"""Run the two original independent Expert witnesses in the measured two lanes."""
import argparse
import json
import os
from pathlib import Path
import subprocess

from benchmark_rc7_expert_early_pair import ROOT, actions, run_batch, verify_required_arm


def run_required(godot, output, runner=run_batch):
    output.mkdir(parents=True, exist_ok=False)
    try:
        return runner(actions(godot, output, "required"), 2)
    finally:
        # Keep original process evidence even when a command or marker fails.
        for path in sorted(output.glob("required-*.log")):
            print("--- " + path.name + " ---", flush=True)
            print(path.read_text(encoding="utf-8-sig", errors="replace"), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    args = parser.parse_args()
    if os.name != "nt":
        raise RuntimeError("Required Windows verification")
    engine = subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip()
    if not engine.startswith("4.7.2.stable.official.ed1daf0bf"):
        raise RuntimeError("Wrong matching editor")
    identity = {k: subprocess.check_output(["git", "rev-parse", rev], cwd=ROOT, text=True).strip()
                for k, rev in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game"))}
    if identity["commit"] != args.expected_head:
        raise RuntimeError("Wrong candidate commit")
    output = args.output.resolve()
    result = run_required(args.godot, output)
    receipt = {**identity, "engine": engine, "cpu_count": os.cpu_count(),
               "workers": 2, **result}
    path = output / "timing.json"
    path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print("REQUIRED EXPERT EARLY PAIR " + json.dumps(receipt, separators=(",", ":")), flush=True)
    receipt["actual_live_proof"] = verify_required_arm(result, output)
    path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)
    print("REQUIRED EXPERT EARLY PAIR PROOF " + json.dumps(receipt["actual_live_proof"], separators=(",", ":")), flush=True)
    print("REQUIRED EXPERT EARLY PAIR PASSED", flush=True)


if __name__ == "__main__":
    main()

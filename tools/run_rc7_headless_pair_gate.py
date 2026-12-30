"""Run both measured isolated test pairs as required concurrent checks."""
import argparse
import json
import os
from pathlib import Path
import subprocess
from benchmark_rc7_headless_pairs import ROOT, PAIRS, case_actions, run_batch, verify_required_orbital_live


def run_required_pair(godot, pair, output, batch=run_batch, actions=case_actions):
    # Both original outputs are retained, even if a process or marker fails.
    output.mkdir(parents=True, exist_ok=False)
    try:
        return batch(actions(godot, pair, output, "required"), 2)
    finally:
        for path in sorted(output.glob("required-*.log")):
            print("--- " + path.name + " ---", flush=True)
            print(path.read_text(encoding="utf-8-sig", errors="replace"), flush=True)


def require_passed(result):
    if not result["passed"]:
        raise RuntimeError("Required headless pair failed; both original logs printed above")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--pair", choices=tuple(PAIRS), required=True)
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
    result = run_required_pair(args.godot, args.pair, output)
    receipt = {**identity, "engine": engine, "cpu_count": os.cpu_count(), "pair": args.pair,
               "workers": 2, **result}
    (output / "timing.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print("REQUIRED HEADLESS PAIR " + json.dumps(receipt, separators=(",", ":")), flush=True)
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)
    require_passed(result)
    if args.pair == "orbital-colony-qualification":
        receipt["orbital_live_proof"] = verify_required_orbital_live(result, output)
        (output / "timing.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        print("REQUIRED ORBITAL COLONY LIVE PROOF " + json.dumps(receipt["orbital_live_proof"], separators=(",", ":")), flush=True)
    print("REQUIRED HEADLESS PAIR PASSED " + args.pair, flush=True)


if __name__ == "__main__":
    main()

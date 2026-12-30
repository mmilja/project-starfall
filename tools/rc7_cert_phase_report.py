"""Detached exact-root numeric subphase receipt. Never changes certification."""
import argparse
import json
import math
from pathlib import Path

KEYS = frozenset(("seed_setup_ms","dynamic_compile_ms","density_compile_ms",
    "strategy_compile_ms","original_checked_ms","original_leaf_ms",
    "decoded_signature_topology_ms","decoded_checked_ms","decoded_leaf_ms","reencode_ms"))


def collect(proof, logs):
    expected = {(r["route"],r["root"]) for r in proof["timings"]}
    if proof["roots"] != 48 or len(proof["timings"]) != 48 or len(expected) != 48:
        raise ValueError("Incomplete existing exact generator proof")
    rows = {}
    for text in logs:
        for line in text.splitlines():
            if not line.startswith("CERTIFIED PHASES "):
                continue
            row = json.loads(line.removeprefix("CERTIFIED PHASES "))
            if set(row) != {"route","root","phases_ms"}:
                raise ValueError("Unexpected subphase row")
            key = row["route"],row["root"]
            if key not in expected or key in rows:
                raise ValueError("Unexpected or duplicate exact root subphase")
            phases = row["phases_ms"]
            if set(phases) != KEYS or not all(type(v) in (int,float) and math.isfinite(v) and v >= 0 for v in phases.values()):
                raise ValueError("Invalid numeric subphase timings")
            rows[key] = row
    if set(rows) != expected:
        raise ValueError("Missing source subphase timing")
    return {"schema":1,"commit":proof["source_commit"],"tree":proof["source_tree"],
            "game_tree":proof["game_tree"],"engine":proof["engine"],"roots":len(rows),
            "phase_sum_ms":{k:round(sum(r["phases_ms"][k] for r in rows.values()),3) for k in sorted(KEYS)},
            "rows":[rows[k] for k in sorted(rows)]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--directory", type=Path, required=True)
    args = parser.parse_args()
    folder=args.directory
    proof=json.loads((folder/"certified-source-proof.json").read_text(encoding="utf-8"))
    report=collect(proof,[p.read_text(encoding="utf-8") for p in sorted(folder.glob("certified-*.log"))])
    (folder/"certified-phase-timing.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf-8")
    print("CERTIFIED PHASE REPORT roots=48")


if __name__=="__main__":
    main()

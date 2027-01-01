"""Detached exact-root numeric subphase receipt. Never changes certification."""
import argparse
import json
import math
from collections import Counter
from pathlib import Path

from rc7_certified_sources_package import ROUTES, strict_json

KEYS = frozenset(("seed_setup_ms","dynamic_compile_ms","density_compile_ms",
    "strategy_compile_ms","original_checked_ms","original_leaf_ms",
    "decoded_signature_topology_ms","decoded_checked_ms","decoded_leaf_ms","reencode_ms"))


ORIGINAL = frozenset(("seed_setup_ms", "dynamic_compile_ms", "density_compile_ms",
    "strategy_compile_ms", "original_checked_ms", "original_leaf_ms"))
DECODED = KEYS - ORIGINAL
PARENT_KEYS = frozenset(("proof_ms", "encode_ms", "decode_ms", "decoded_proof_ms"))


def finite_number(value):
    return type(value) in (int, float) and math.isfinite(value) and value >= 0


def parent_timings(rows):
    result = {}
    for row in rows:
        if set(row) != PARENT_KEYS | {"route", "root"} or not all(finite_number(row[k]) for k in PARENT_KEYS):
            raise ValueError("Invalid enclosing generator time receipt")
        key = row["route"], row["root"]
        if key in result:
            raise ValueError("Duplicate enclosing generator time receipt")
        result[key] = row
    return result


def collect(proof, logs):
    parents = parent_timings(proof["timings"])
    expected = set(parents)
    if (proof["roots"] != 48 or len(proof["timings"]) != 48 or len(expected) != 48
            or Counter(route for route, _ in expected) != Counter({route: 8 for route in ROUTES})):
        raise ValueError("Incomplete existing exact generator proof")
    rows, raw_parents = {}, []
    for text in logs:
        for line in text.splitlines():
            if line.startswith("CERTIFIED TIME "):
                raw_parents.append(strict_json(line.removeprefix("CERTIFIED TIME ")))
                continue
            if not line.startswith("CERTIFIED PHASES "):
                continue
            row = strict_json(line.removeprefix("CERTIFIED PHASES "))
            if set(row) != {"route", "root", "phases_ms"}:
                raise ValueError("Unexpected subphase row")
            key = row["route"],row["root"]
            if key not in expected or key in rows:
                raise ValueError("Unexpected or duplicate exact root subphase")
            phases = row["phases_ms"]
            if set(phases) != KEYS or not all(finite_number(v) for v in phases.values()):
                raise ValueError("Invalid numeric subphase timings")
            rows[key] = row
    if set(rows) != expected:
        raise ValueError("Missing source subphase timing")
    if parent_timings(raw_parents) != parents:
        raise ValueError("Detached timing receipt differs from original exact root log")
    # These are disjoint monotonic intervals measured inside the two enclosing
    # spans. A microsecond-resolution representation may introduce floating
    # point arithmetic noise only; no duration or performance cap is imposed.
    residual = {"proof_ms": 0.0, "decoded_proof_ms": 0.0}
    for key, row in rows.items():
        for span, phases in (("proof_ms", ORIGINAL), ("decoded_proof_ms", DECODED)):
            slack = parents[key][span] - math.fsum(row["phases_ms"][k] for k in phases)
            if slack < -1e-6:
                raise ValueError(f"Subphase timings exceed enclosing interval: {key} {span}")
            residual[span] += max(0.0, slack)
    parent_sums = {k: round(math.fsum(r[k] for r in parents.values()), 3) for k in sorted(PARENT_KEYS)}
    worker_count = proof["workers"]
    shard_ms = proof["shard_ms"]
    wall_ms = proof["wall_ms"]
    if (type(worker_count) is not int or not 1 <= worker_count <= len(ROUTES)
            or set(shard_ms) != set(ROUTES) or not all(finite_number(v) for v in shard_ms.values())
            or not finite_number(wall_ms) or wall_ms <= 0):
        raise ValueError("Invalid wall-time workload receipt")
    worker_slot_ms = wall_ms * worker_count
    shard_work_ms = math.fsum(shard_ms.values())
    # Each root phase timer is disjoint and contained in its actual route
    # process timer. Reject even an internally consistent proof/log pair
    # when claimed root work exceeds the enclosing measured shard.
    root_work = {route: math.fsum(
        parent[k] for (r, _), parent in parents.items() if r == route
        for k in PARENT_KEYS) for route in ROUTES}
    # Independent millisecond representations can introduce only rounding
    # noise per phase and the shard timer itself. Preserve no speed target.
    rounding_slack = .5e-3 * (8 * len(PARENT_KEYS) + 1) + 1e-6
    shard_residual = {}
    for route in ROUTES:
        if root_work[route] > shard_ms[route] + rounding_slack:
            raise ValueError(f"Exact root phases exceed actual shard process time: {route}")
        shard_residual[route] = max(0.0, shard_ms[route] - root_work[route])
    # Every actual shard timer is contained in the outer pool timer. Only
    # independent millisecond rounding contributes at most 0.006ms of noise.
    if shard_work_ms > worker_slot_ms + .006:
        raise ValueError("Shard wall-time exceeds available worker-slot time")
    return {"schema":1,"commit":proof["source_commit"],"tree":proof["source_tree"],
            "game_tree":proof["game_tree"],"engine":proof["engine"],"roots":len(rows),
            "phase_sum_ms":{k:round(sum(r["phases_ms"][k] for r in rows.values()),3) for k in sorted(KEYS)},
            "enclosing_sum_ms":parent_sums,
            "unattributed_enclosing_ms":{k:round(v,3) for k,v in residual.items()},
            "actual_shard_root_spans_ms": {r:round(root_work[r],3) for r in sorted(ROUTES)},
            "unattributed_shard_process_ms": {r:round(shard_residual[r],3) for r in sorted(ROUTES)},
            "unattributed_shard_process_total_ms":round(math.fsum(shard_residual.values()),3),
            "shard_residual_note":"Actual process wall spans outside timed roots, including startup, output and bookkeeping; not exclusive function cost or CPU utilization.",
            "worker_observation":{"workers":worker_count,"wall_ms":wall_ms,
                "shard_work_ms":round(shard_work_ms,3),
                "available_worker_slot_ms":round(worker_slot_ms,3),
                "slot_occupancy":round(shard_work_ms / worker_slot_ms,6),
                "note":"Wall-time process occupancy, not CPU utilization or a speed claim"},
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

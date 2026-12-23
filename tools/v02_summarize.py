#!/usr/bin/env python3
"""Validate complete V02 model census logs; output concise source/observed data.

Usage: python tools/v02_summarize.py LOG_DIR. Requires one actual sector shard
per sector, each with 4 mode rows and successful completion marker. Context
model labels are an audit classification, not a new game type registry.
"""
from collections import Counter
from pathlib import Path
import hashlib
import json
import sys

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def census(root):
    rows = {}
    digests = {}
    for sector, route in enumerate(ROUTES):
        path = root / f"sector-{sector}.log"
        raw = path.read_bytes()
        digests[path.name] = hashlib.sha256(raw).hexdigest()
        lines = raw.decode("utf-8").splitlines()
        # Godot may report a resource leak at exit; a script error is never admissible.
        require(not any(line.startswith("SCRIPT ERROR:") for line in lines), f"Script error: {path}")
        require(lines.count("V02 complete rows=4 failures=0") == 1, f"Missing successful completion: {path}")
        found = [json.loads(line[len("V02 row "):]) for line in lines if line.startswith("V02 row ")]
        require(len(found) == 4, f"Missing or extra rows: {path}")
        for row in found:
            mode = int(row["id"].split("/")[1])
            require(0 <= mode < 4 and row["id"] == f"role/{mode}/{sector}", f"Wrong row: {row['id']}")
            require(row["route"] == route and row["mode"] == MODES[mode], f"Wrong source: {row['id']}")
            require(row["id"] not in rows and row["source_signature"], f"Duplicate/unsigned row: {row['id']}")
            require(row["unobserved_bolt_sources"] == 0, f"Unobserved muzzle: {row['id']}")
            outcome = row["outcome"]
            require(outcome["source_q"] > 0 and outcome["settled_q"] <= outcome["source_q"], f"Unpaid: {row['id']}")
            if outcome["clear"]:
                require(outcome["settled_q"] == outcome["source_q"] and outcome["seconds"] >= 120, f"Invalid clear: {row['id']}")
            planned, observed = row["planned"], row["observed"]
            require(planned and observed and len({a["serial"] for a in observed}) == len(observed), f"Empty/duplicate actor: {row['id']}")
            for actor in observed:
                if actor["context_model"] != "unbound":
                    require(actor["wave"] in planned, f"Missing context: {actor['wave']}")
                    expected = planned[actor["wave"]]
                    require(all(actor[k] == expected[k] for k in ("definition", "hull", "context_model")), f"Model/source mismatch: {actor['wave']}")
            rows[row["id"]] = row
    require(len(rows) == 24, "Incomplete route/mode matrix")
    table = []
    planned_all, observed_all, render_all, mismatches = Counter(), Counter(), Counter(), Counter()
    for row in sorted(rows.values(), key=lambda r: r["id"]):
        planned = Counter(a["context_model"] for a in row["planned"].values())
        visible = [a for a in row["observed"] if a["visible"]]
        observed = Counter(a["context_model"] for a in visible)
        render = Counter(a["hull"] for a in visible)
        mismatch = Counter(f"{a['context_model']} -> {a['hull']}" for a in visible if a["context_model"] != a["hull"])
        planned_all.update(planned); observed_all.update(observed); render_all.update(render); mismatches.update(mismatch)
        table.append({"id": row["id"], "route": row["route"], "mode": row["mode"], "signature": row["source_signature"], "rank": row["rank"], "planned": dict(planned), "visible": dict(observed), "rendered": dict(render), "mismatches": dict(mismatch), "observed_count": len(row["observed"]), "clear": row["outcome"]["clear"], "seconds": row["outcome"]["seconds"], "bolt_commits": sum(a["bolts"] for a in row["observed"]), "class_plan_events": len(row["class_events"]), "support_plan_events": len(row["support_events"]), "return_events": len(row["returns"])})
    return {"schema": 1, "rows": table, "planned": dict(planned_all), "visible": dict(observed_all), "rendered": dict(render_all), "mismatches": dict(mismatches), "log_sha256": digests}


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    print(json.dumps(census(Path(sys.argv[1])), indent=2, sort_keys=True, allow_nan=False))

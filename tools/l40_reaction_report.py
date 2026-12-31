#!/usr/bin/env python3
"""Matched reaction latency diagnostics; strictly identical L37 source and fits."""
import argparse
import gzip
import itertools
import json
import math
import statistics
from collections import Counter
from pathlib import Path
from l12_bullet_stress_report import require, read_rows

MODES = ("Normal", "Bullet Hell", "Bullet Hell ×2")
DELAYS = (150, 300)
SHARDS = 18
STABLE = ("entry_rank", "fit_primary", "fit_secondary", "fit_utility", "aim",
          "policy", "effective_policy", "policy_fallback", "variant", "enemy_seed",
          "source_signature", "base_signature", "pressure_revision", "debit_q",
          "actual_source_slots", "actual_source_tuning", "hazard_census",
          "source_models", "source_families", "observation_hold_ticks")

def key(r):
    return r["route"], r["packet"], r["root"], r["mode"], r["fit_primary"]

def context(r):
    return r["route"], r["packet"], r["root"], r["mode"]

def validate_timing(r, ms):
    require(type(ms) is int and ms in DELAYS, "Unsupported reaction profile")
    t = r["reaction"]
    fields = ("delay_ticks", "submitted", "applied", "pending", "violations",
              "first_applied_tick", "min_delay", "max_delay")
    require(isinstance(t, dict) and all(type(t.get(k)) is int for k in fields),
            "Noninteger command timing evidence")
    require(t["submitted"] > 0 and t["applied"] >= 0 and t["pending"] >= 0,
            "Invalid or empty flight command stream")
    # The FIFO's internally consistent counts alone cannot prove that a
    # command was submitted for every simulated 60 Hz flight frame. Use the
    # independent elapsed-time observation as the denominator (rounded to ms).
    require(type(r.get("seconds")) in (int, float) and math.isfinite(r["seconds"])
            and abs(r["seconds"] - t["submitted"] / 60) <= .001,
            "Flight duration does not match submitted commands")
    ticks = ms * 60 // 1000
    applied = max(0, t["submitted"] - ticks)
    require(t["delay_ticks"] == ticks and t["violations"] == 0
            and t["applied"] == applied and t["pending"] == min(t["submitted"], ticks),
            "Wrong command delay/count")
    expected = ticks if applied else -1
    require(all(t[k] == expected for k in ("first_applied_tick", "min_delay", "max_delay")),
            "Incorrect observed delay")
    require(type(r.get("primary_fire_seconds")) in (int, float)
            and math.isfinite(r["primary_fire_seconds"]) and r["primary_fire_seconds"] >= 0
            and abs(r["primary_fire_seconds"] - applied / 60) <= .001,
            "Primary held-fire timing not delayed exactly")

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--root", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--source", required=True)
    p.add_argument("--game-tree", required=True)
    p.add_argument("--plan", type=Path, required=True)
    p.add_argument("--baseline", type=Path, required=True)
    a = p.parse_args()
    plan = json.loads(a.plan.read_text())
    require(plan["modes"] == list(MODES), "Unexpected modes")
    expected_ctx = {(s["route"], s["packet"], root, mode): s
                    for s in plan["contexts"] for root, mode in itertools.product(s["roots"], MODES)}
    expected_keys = {(*c, w) for c, w in itertools.product(expected_ctx, plan["primaries"])}
    with gzip.open(a.baseline, "rt", encoding="utf-8") as f:
        baseline_rows = list(map(json.loads, f))
    baseline = {key(r): r for r in baseline_rows}
    require(len(baseline_rows) == len(baseline) and set(baseline) == expected_keys, "Bad frozen baseline")
    profiles = {0: baseline_rows}
    for ms in DELAYS:
        rows, contexts = [], []
        for shard in range(SHARDS):
            d = a.root / f"reaction-{ms}-group-{shard}"
            require((d/"source.txt").read_text().strip() == a.source
                    and (d/"game-tree.txt").read_text().strip() == a.game_tree,
                    "Exact source/game tree mismatch")
            require((d/"reaction.txt").read_text().strip() == str(ms), "Incorrect profile receipt")
            log = d/"matrix.log"
            s = log.read_text()
            require("L40 reaction FIFO contract passed: 9 and 18 ticks" in s, "Missing FIFO self-test")
            require(f"L22 matrix shard={shard}/{SHARDS} selected=2 contexts=12 cases=72 failures=0" in s,
                    "Incomplete shard")
            require(not any(l.startswith(("SCRIPT ERROR:", "ERROR:")) and
                            "resources still in use at exit" not in l for l in s.splitlines()), "Engine error")
            rows += read_rows(log, "L22 row ")
            contexts += read_rows(log, "L22 context ")
        cs = {context(c): c for c in contexts}
        require(len(cs) == len(contexts) and set(cs) == set(expected_ctx), "Missing source context")
        indexed = {key(r): r for r in rows}
        require(len(indexed) == len(rows) and set(indexed) == expected_keys, "Missing/duplicate flight")
        for r in rows:
            b = baseline[key(r)]
            require(all(r[k] == b[k] for k in STABLE), f"Environment or policy changed: {key(r)}")
            require(r["entry_rank"] == expected_ctx[context(r)]["entry_rank"], "Wrong starting rank")
            require(r["pressure_revision"] == 17 and not r["policy_fallback"] and not r["error"], "Invalid runtime")
            c = cs[context(r)]
            require(all(c[k] == r[k] for k in ("source_signature", "base_signature",
                    "pressure_revision", "debit_q", "variant", "enemy_seed")) and c["rank"] == r["entry_rank"],
                    "Source context mismatch")
            require(sum((bool(r["clear"]), not r["alive"], bool(r["unfinished"]))) == 1, "Invalid outcome")
            accepted = r["hazard_observation"]["accepted_contacts"]
            require(sum(not c["absorbed"] for c in accepted) == r["unshielded_contacts"]
                    and sum(c["absorbed"] for c in accepted) == r["shields_spent"], "Damage telemetry mismatch")
            validate_timing(r, ms)
        profiles[ms] = rows
    report = ["# L40 matched reaction-delay comparison", "",
              "Frozen L37 reference (0 ms) and two new 1,296-flight profiles. Same exact source, starting ranks, "
              "enemy seeds, fits, aim and threat policy. Only command latency changes. These are isolated "
              "encounter outcomes, not human loss probabilities.", "",
              "| Reaction | Mode | Flights | Clears | Defeats | Unfinished | Bolts | Contacts | Median end tier |",
              "|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    for ms, rows in profiles.items():
        for mode in MODES:
            rs = [r for r in rows if r["mode"] == mode]
            report.append("|"+"|".join(map(str,(ms, mode, len(rs), sum(r["clear"] for r in rs),
                sum(not r["alive"] for r in rs), sum(r["unfinished"] for r in rs),
                sum(r["bolt_commits"] for r in rs), sum(r["unshielded_contacts"] for r in rs),
                statistics.median(r["end_tier"] for r in rs))))+"|")
    report += ["", "## Bullet Hell ×2 per primary", "",
               "| Primary | 0 ms losses | 150 ms losses | 300 ms losses |",
               "|---|---:|---:|---:|"]
    for w in plan["primaries"]:
        counts = []
        for rows in profiles.values():
            rs = [r for r in rows if r["mode"] == MODES[-1] and r["fit_primary"] == w]
            require(len(rs) == 72, "Incorrect denominator")
            counts.append(f"{sum(not r['alive'] for r in rs)}/72")
        report.append("|"+"|".join([w,*counts])+"|")
    report += ["", "## Accepted unshielded damage by cause", ""]
    for ms, rows in profiles.items():
        for m in MODES:
            counts = Counter(c["cause"] for r in rows if r["mode"] == m
                             for c in r["hazard_observation"]["accepted_contacts"] if not c["absorbed"])
            report.append(f"- {ms} ms / {m}: " + (", ".join(f"{k}: {v}" for k,v in sorted(counts.items())) or "none"))
    report += ["", "No player or enemy balance changes. A delayed command after the encounter ends is discarded.",
               "Do not relabel unfinished, escaped enemies or accepted damage as a defeat."]
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out/"summary.md").write_text("\n".join(report)+"\n", encoding="utf-8")
    for ms in DELAYS:
        text = "".join(json.dumps(r, sort_keys=True, ensure_ascii=False)+"\n" for r in profiles[ms]).encode()
        (a.out/f"reaction-{ms}-rows.jsonl.gz").write_bytes(gzip.compress(text, mtime=0))
    print("L40 verified 2592 new matched flights and 1296 archived controls")
if __name__ == "__main__":
    main()

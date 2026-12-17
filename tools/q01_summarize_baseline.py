#!/usr/bin/env python3
"""Validate and summarize actual Q01 diagnostic JSONL, not synthetic results."""
import argparse
import json
from collections import Counter
from pathlib import Path
from statistics import median

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive",
          "event_horizon", "final_armada")
RANKS = ("low", "expected", "high", "rare")
GEARS = ("pulse_cannon", "plasma_spreader")


def load_rows(paths, gear, representative=False):
    """Reject missing cases, repeated cases, invalid ledgers and engine errors."""
    rows, completed = {}, 0
    for path in paths:
        for line in path.read_text(encoding="utf-8").splitlines():
            if line.startswith(("SCRIPT ERROR:", "ERROR:")) and "resources still in use at exit" not in line:
                raise ValueError(f"{path}: {line}")
            if line.startswith("S19b actual Lab strategy rows="):
                if not line.endswith(" failures=0"):
                    raise ValueError(f"Failed Godot shard: {line}")
                completed += 1
            if line.startswith("Q01 row "):
                row = json.loads(line.removeprefix("Q01 row "))
                key = row["mode"], row["route"], row["rank_class"], row["mouse"]
                if key in rows or row["primary"] != gear or row["gear"]["primary"] != gear:
                    raise ValueError(f"Repeated case or wrong fitting: {key}")
                if not row["source_signature"] or row["source_q"] <= 0 or row["settled_q"] > row["source_q"]:
                    raise ValueError(f"Invalid source receipt: {key}")
                if row["clear"] and (not row["alive"] or row["timeout"] or row["settled_q"] != row["source_q"]):
                    raise ValueError(f"Invalid clear: {key}")
                evidence = row["boss_evidence"]
                started = evidence["boss_start"]
                exposure = evidence["first_core_exposure"]
                damage = evidence["first_part_damage"]
                loss = evidence["first_part_loss"]
                if row["clear"] and not (0 <= started <= damage <= row["seconds"]):
                    raise ValueError(f"Missing actual boss damage on clear: {key}")
                if (loss >= 0 and not 0 <= damage <= loss <= row["seconds"]
                    or exposure >= 0 and not 0 <= started <= exposure <= row["seconds"]
                    or bool(exposure >= 0) != bool(evidence["opening_windows"])
                    or not 0 <= evidence["sampled_hazard_seconds"] <= row["seconds"] + .017):
                    raise ValueError(f"Impossible observed event order: {key}")
                rows[key] = row
    if not completed:
        raise ValueError("No completed Godot shard")
    if representative:
        wanted = {(mode, route, "expected", bool((m + i) % 2))
                  for m, mode in enumerate(MODES) for i, route in enumerate(ROUTES)}
    else:
        wanted = {(mode, route, rank, mouse) for mode in MODES for route in ROUTES
                  for rank in RANKS for mouse in (False, True)}
    if set(rows) != wanted:
        raise ValueError(f"Matrix incomplete: {len(rows)} rows, {len(wanted - rows.keys())} missing")
    for mode in MODES:
        for route in ROUTES:
            same = {(r["seed"], r["source_signature"], r["source_q"])
                    for k, r in rows.items() if k[:2] == (mode, route)}
            if len(same) != 1:
                raise ValueError(f"Source changed across paired ranks or inputs: {mode} / {route}")
    return rows


def load_historical(path):
    """Read the frozen S01 per-case table; it is not live RC4 telemetry."""
    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        bits = [x.strip() for x in line.strip("|").split("|")]
        if len(bits) != 4 or " / " not in bits[0] or " / " not in bits[1]:
            continue
        mode, route = bits[0].split(" / ", 1)
        rank, entry = bits[1].split(" / ", 1)
        if mode not in MODES or route not in ROUTES or rank not in RANKS:
            continue
        for mouse, cell in enumerate(bits[2:]):
            result, seconds, hits, _upgrades, _end = map(str.strip, cell.split(";"))
            key = mode, route, rank, bool(mouse)
            if key in out or result not in ("C", "T", "D"):
                raise ValueError(f"Invalid RC2 baseline row: {key}")
            out[key] = {"clear": result == "C", "seconds": float(seconds.removesuffix("s")),
                        "hits": int(hits), "rank": int(entry)}
    if len(out) != 192:
        raise ValueError(f"Expected 192 frozen RC2 rows, found {len(out)}")
    return out


def summary(rows):
    results = Counter("clear" if r["clear"] else "timeout" if r["timeout"] else "death" for r in rows)
    bosses = [r["boss_seconds"] for r in rows if r["clear"]]
    return (results["clear"], results["death"], results["timeout"], sum(r["hits"] for r in rows),
            f"{median(bosses):.2f}" if bosses else "n/a",
            sum(r["clear"] and r["boss_evidence"]["opening_windows"] <= 1 for r in rows))


def render(rows, alternate, historical=None):
    out = ["## Expanded Q01 measurements", "",
           "Pulse Cannon control: low, expected, high and cap-entry ranks, both inputs, same source within each mode/sector.",
           "Opening windows count observed core exposure transitions; part damage and destruction are actual damage events.",
           "Hazard occupancy counts ticks with live hostile projectiles or an active wave rail; it is not a fairness metric.", "",
           "| Mode | Rank | Clears | Deaths | Timeouts | Contacts | Median boss seconds (clears) | Clears with ≤1 opening |",
           "|---|---|---:|---:|---:|---:|---:|---:|"]
    for mode in MODES:
        for rank in RANKS:
            data = [r for (m, _, tier, _), r in rows.items() if m == mode and tier == rank]
            out.append("| " + " | ".join(map(str, (mode, rank, *summary(data)))) + " |")
    if historical is not None:
        if set(historical) != set(rows) or any(historical[k]["rank"] != r["rank"] for k, r in rows.items()):
            raise ValueError("RC2 and Q01 rank/input cases differ")
        out.extend(["", "### Frozen RC2 comparison", "",
                    "Same sector, mode, entry rank and input classes. Source and authentic mode domains changed, so these are descriptive before/after observations, not the effect of an isolated balance change.", "",
                    "| Mode | RC2 → current clears / 48 | Accepted contacts | Median seconds on paired clears |",
                    "|---|---:|---:|---:|"])
        for mode in MODES:
            keys = [k for k in rows if k[0] == mode]
            old, current = [historical[k] for k in keys], [rows[k] for k in keys]
            pairs = [(historical[k]["seconds"], rows[k]["seconds"]) for k in keys
                     if historical[k]["clear"] and rows[k]["clear"]]
            elapsed = " → ".join(f"{median(column):.2f}" for column in zip(*pairs)) if pairs else "n/a"
            out.append(f"| {mode} | {sum(r['clear'] for r in old)} → {sum(r['clear'] for r in current)} | {sum(r['hits'] for r in old)} → {sum(r['hits'] for r in current)} | {elapsed} |")
    if alternate:
        for key, r in alternate.items():
            a = rows[key]
            if (r["seed"], r["source_signature"], r["source_q"]) != (a["seed"], a["source_signature"], a["source_q"]):
                raise ValueError(f"Gear comparison changed source: {key}")
        out.extend(["", "Expected-entry gear pairs use the same seed, input and encounter source.",
                    "", "| Mode | Primary | Clears / six | Contacts | Median boss seconds (clears) |",
                    "|---|---|---:|---:|---:|"])
        for mode in MODES:
            keys = [k for k in alternate if k[0] == mode]
            for gear, cases in ((GEARS[0], rows), (GEARS[1], alternate)):
                s = summary([cases[k] for k in keys])
                out.append(f"| {mode} | {gear} | {s[0]} | {s[3]} | {s[4]} |")
    return "\n".join(out) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", type=Path)
    parser.add_argument("--alternate", nargs="+", type=Path, default=[])
    parser.add_argument("--historical", type=Path, help="Frozen RC2 S01 baseline Markdown")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    rows = load_rows(args.logs, GEARS[0])
    alternate = load_rows(args.alternate, GEARS[1], True) if args.alternate else {}
    args.output.write_text(render(rows, alternate, load_historical(args.historical) if args.historical else None), encoding="utf-8")


if __name__ == "__main__":
    main()

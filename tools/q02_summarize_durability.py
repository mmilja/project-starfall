#!/usr/bin/env python3
"""Verify the paired Q02 Lab matrix and print role-level evidence."""
import argparse
import collections
import itertools
import json
from math import ceil
from pathlib import Path
from statistics import median

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "the_hive")
CASES = (("low", False), ("expected", False), ("expected", True), ("high", True))
FACTORS = (1.0, 1.5, 2.0)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs="+", type=Path)
    args = parser.parse_args()
    pairs = collections.defaultdict(dict)
    for path in args.logs:
        data = path.read_text().splitlines()
        rows = [json.loads(line[8:]) for line in data if line.startswith("Q02 row ")]
        if len(rows) != 3 or "Q02 matched durability cases=3 failures=0" not in data:
            parser.error(f"{path}: missing successful matched triplet")
        if any(line.startswith(("ERROR:", "SCRIPT ERROR:")) for line in data):
            parser.error(f"{path}: Godot reported an error")
        for row in rows:
            key = row["mode"], row["route"], row["rank_class"], row["mouse"]
            factor = row["durability"]
            if factor not in FACTORS or factor in pairs[key]:
                parser.error(f"{path}: invalid or duplicate factor for {key}")
            pairs[key][factor] = row
    expected = {(m, r, k, i) for (m, r), (k, i) in itertools.product(itertools.product(MODES, ROUTES), CASES)}
    if set(pairs) != expected:
        parser.error(f"unexpected {sorted(set(pairs) - expected)}; missing {sorted(expected - set(pairs))}")

    roles = collections.defaultdict(list)
    runs = collections.defaultdict(list)
    for key, variants in pairs.items():
        stock = variants[1.0]
        for factor, row in variants.items():
            for field in ("rank", "primary", "seed", "source_signature", "source_q"):
                if not row[field] == stock[field]:
                    parser.error(f"{key}: {field} changed")
            runs[key[0], factor].append(row)
            for actor in row["actors"]:
                if actor["max_hp"] != ceil(actor["stock_hp"] * factor):
                    parser.error(f"{key}: reported HP disagrees with factor")
                roles[key[0], factor, actor["role"]].append(actor)

    print("| Mode | HP | Clears | Contacts | Low collected | Max quiet |")
    print("|---|---:|---:|---:|---:|---:|")
    for mode in MODES:
        for factor in FACTORS:
            rows = runs[mode, factor]
            lo = [r for r in rows if r["rank_class"] == "low"]
            print(f"| {mode} | {factor:g}× | {sum(r['clear'] for r in rows)}/{len(rows)} | "
                  f"{sum(r['hits'] for r in rows)} | {sum(r['collected'] > 0 for r in lo)}/{len(lo)} | "
                  f"{max(r['quiet'] for r in rows):.3f}s |")

    print("\n| Mode | HP | Role | Entered | Defeated | Withdrew/left | Actors firing | Muzzle commits | Median hit→defeat |")
    print("|---|---:|---|---:|---:|---:|---:|---:|---:|")
    for mode in MODES:
        for factor in FACTORS:
            for role in ("rook", "coordinator", "escort"):
                actors = roles[mode, factor, role]
                kills = [a for a in actors if a["outcome"] == "defeated"]
                delays = [a["end"] - a["first_hit"] for a in kills if a["first_hit"] >= 0]
                mid = f"{median(delays):.3f}s" if delays else "n/a"
                print(f"| {mode} | {factor:g}× | {role} | {len(actors)} | {len(kills)} | "
                      f"{sum(a['outcome'] in ('withdrew', 'left') for a in actors)} | "
                      f"{sum(a['shots'] > 0 for a in actors)} | {sum(a['shots'] for a in actors)} | {mid} |")


if __name__ == "__main__":
    main()

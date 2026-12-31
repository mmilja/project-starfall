#!/usr/bin/env python3
"""Bounded exact menu-scale stage runner; candidate scheduling only."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

from benchmark_rc7_menu_scale_inventory import (
    CASES, FIXTURE_HASH, read_identity, run_trial, sha,
)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--pack", type=Path, required=True)
    parser.add_argument("--fixture", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    parser.add_argument("--kind", choices=("roadmap", "fit-source"), required=True)
    parser.add_argument("--workers", type=int, choices=(1, 2), required=True)
    args = parser.parse_args()
    godot, pack, fixture, out = (p.resolve() for p in (args.godot, args.pack, args.fixture, args.output))
    identity = read_identity(godot, pack, args.expected_head)
    if sha(fixture.read_bytes()) != FIXTURE_HASH:
        raise ValueError("Historic fixture differs")
    out.mkdir(parents=True, exist_ok=False)
    cases = [case for case in CASES if case[0] == args.kind]
    receipt = run_trial(godot, pack, fixture, out, args.kind, args.workers, cases=cases)
    # Retain exact original raw logs and per-scale marker visibility on CI.
    # Publish only after all 4 subprocesses and original checks pass.
    for row in receipt["records"]:
        kind, scale = row["case"]
        data = (out / args.kind / f"{kind}-{scale}" / "probe.log").read_bytes()
        if sha(data) != row["raw"]:
            raise ValueError("Raw proof changed after validation")
        sys.stdout.write(data.decode("utf-8"))
        print(f"{'ROADMAP' if kind == 'roadmap' else 'FIT SOURCE'} INVENTORY scale={scale} exact={row['n']} failures=0", flush=True)
    if read_identity(godot, pack, args.expected_head) != identity or sha(fixture.read_bytes()) != FIXTURE_HASH:
        raise ValueError("Input source/package/fixture changed")
    (out / "stage-receipt.json").write_text(json.dumps({**identity, "fixture_sha256": FIXTURE_HASH, **receipt}, indent=2)+"\n")
    print(f"RC7 MENU SCALE STAGE {args.kind} workers={args.workers} cases={sum(r['n'] for r in receipt['records'])} failures=0", flush=True)


if __name__ == "__main__":
    main()

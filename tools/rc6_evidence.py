#!/usr/bin/env python3
"""Run isolated RC6 diagnostic shards and validate their actual receipts.

This is optional local diagnostic tooling. It never writes game data, profiles,
or CI configuration. A clean tracked game tree is required when measuring.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import os
from pathlib import Path
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
ENGINE = "4.7.2.stable.official.ed1daf0bf"
SCHEMA = 1
CARDS = ("N02", "N03", "N04", "N05", "Q14")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def finite(value):
    if isinstance(value, float):
        require(math.isfinite(value), "Nonfinite metric")
    elif isinstance(value, dict):
        for v in value.values():
            finite(v)
    elif isinstance(value, list):
        for v in value:
            finite(v)


def parse_log(raw: str, card: str):
    rows = {}
    markers = []
    for line in raw.splitlines():
        if line.startswith(("ERROR:", "SCRIPT ERROR:")) and not re.fullmatch(
                r"ERROR: \d+ resources still in use at exit.*", line):
            raise ValueError(line)
        if line.startswith(card + " row "):
            row = json.loads(line[len(card) + 5:])
            require(isinstance(row, dict), "Expected an object row")
            if card == "Q14":
                row["id"] = ":".join(str(row[k]) for k in ("mode", "route", "band"))
                require(row["manifest_seed"] and row["signature"] and row["source_q"] > 0,
                        "Invalid Q14 source authority")
                require(row["paid"] is True and row["banked"] is False
                        and row["clear"] is True and row["source_q"] == row["settled_q"],
                        "Q14 unpaid clear or banking")
                require(row["seconds"] >= 120 and row["quiet"] <= 4.0, "Q14 pacing")
            finite(row)
            key = row.get("id")
            require(isinstance(key, str) and key and key not in rows, f"Missing/duplicate id: {key}")
            rows[key] = row
        if card == "Q14":
            match = re.fullmatch(r"Q14 actual sector=\S+ rows=(\d+) clears=(\d+) low=(\d+) worst_quiet=\S+ failures=(\d+)", line)
            if match:
                markers.append((int(match[1]), int(match[4])))
        else:
            match = re.fullmatch(rf"{card} complete rows=(\d+) failures=(\d+)", line)
            if match:
                markers.append((int(match[1]), int(match[2])))
    require(len(markers) == 1 and markers[0] == (len(rows), 0) and rows,
            "Missing, duplicate, failed or mismatched completion marker")
    return rows


def write_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, indent=2, sort_keys=True, allow_nan=False) + "\n",
                    encoding="utf-8")


def clean_game():
    # The pinned Godot editor creates import/UID sidecars for tracked assets.
    # Reject everything else, including edits to tracked sidecars.
    tracked = set(git("ls-files", "--", "game").splitlines())
    for line in git("status", "--porcelain", "--untracked-files=all", "--", "game").splitlines():
        if line.startswith("?? "):
            path = line[3:]
            original = path.removesuffix(".import") if path.endswith(".import") else path.removesuffix(".uid")
            if original != path and original in tracked:
                continue
        return False
    return True


def run(args):
    tool = args.script.resolve()
    require(tool.is_relative_to(ROOT / "tools") and tool.suffix == ".gd" and tool.is_file(),
            "Use a checked project diagnostic in tools/")
    require(clean_game(),
            "Game tree must be clean and committed")
    engine = str(args.godot.resolve())
    version = subprocess.check_output([engine, "--version"], text=True).strip()
    require(version == ENGINE, f"Expected {ENGINE}; got {version}")
    commit = git("rev-parse", "HEAD")
    output = args.output.resolve()
    script_hash = digest(tool.read_bytes())
    game_args = args.game_args[1:] if args.game_args[:1] == ["--"] else args.game_args
    command = [engine, "--headless", "--path", str(ROOT / "game"), "--fixed-fps", "60",
               "--script", str(tool), *game_args]
    log = output.with_suffix(".log")
    log.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="starfall-rc6-") as tmp, log.open("wb") as stream:
        env = os.environ.copy()
        env.update(APPDATA=tmp, XDG_DATA_HOME=tmp, XDG_CONFIG_HOME=tmp, XDG_CACHE_HOME=tmp)
        p = subprocess.run(command, env=env, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                           timeout=args.timeout)
    raw = log.read_bytes()
    require(p.returncode == 0, f"Diagnostic failed: {log}")
    require(git("rev-parse", "HEAD") == commit and clean_game()
            and digest(tool.read_bytes()) == script_hash, "Source or probe changed during measurement")
    rows = parse_log(raw.decode("utf-8", errors="strict"), args.card)
    write_json(output, {"schema": SCHEMA, "evidence": "automated_actual_fixture",
                        "card": args.card, "commit": commit, "tree": git("rev-parse", "HEAD^{tree}"),
                        "engine": version, "probe": str(tool.relative_to(ROOT)), "probe_sha256": script_hash,
                        "args": game_args, "log_sha256": digest(raw), "rows": list(rows.values())})
    print(f"{args.card} receipt rows={len(rows)} failures=0 {output}")


def load_receipt(path):
    value = json.loads(path.read_text(encoding="utf-8"))
    require(value["schema"] == SCHEMA and value["evidence"] == "automated_actual_fixture"
            and value["engine"] == ENGINE and value["card"] in CARDS,
            "Unknown receipt format")
    for key in ("commit", "tree"):
        require(re.fullmatch(r"[a-f0-9]{40}", value[key]), f"Invalid {key}")
    require(re.fullmatch(r"[a-f0-9]{64}", value["probe_sha256"]), "Invalid probe hash")
    raw = path.with_suffix(".log").read_bytes()
    require(digest(raw) == value["log_sha256"], "Raw log hash mismatch")
    rows = parse_log(raw.decode("utf-8"), value["card"])
    require(list(rows.values()) == value["rows"], "Rows do not match raw evidence")
    return value, rows


def combine(args):
    receipts, rows, identity = [], {}, None
    for path in args.receipts:
        receipt, local = load_receipt(path)
        key = tuple(receipt[k] for k in ("card", "commit", "tree", "engine"))
        require(identity is None or identity == key, "Unpaired source/engine/card")
        identity = key
        require(not rows.keys() & local.keys(), "Duplicate case across shards")
        rows.update(local)
        receipts.append({k: v for k, v in receipt.items() if k != "rows"})
    expected = args.expected.read_text(encoding="utf-8").splitlines()
    require(expected and len(expected) == len(set(expected)) and all(expected), "Invalid expected ID set")
    require(set(rows) == set(expected), f"Missing {len(set(expected)-rows.keys())}; unexpected {len(rows.keys()-set(expected))}")
    write_json(args.output, {"schema": SCHEMA, "evidence": "automated_actual_fixture",
                             "card": identity[0], "commit": identity[1], "tree": identity[2],
                             "engine": identity[3], "receipts": receipts,
                             "rows": [rows[k] for k in sorted(rows)]})


def compare(args):
    a, left = load_receipt(args.left)
    b, right = load_receipt(args.right)
    require(all(a[k] == b[k] for k in ("card", "commit", "tree", "engine", "probe_sha256", "args")),
            "Different source, probe or fixture settings")
    require(left == right, "Same fixture produced different rows")
    print(f"Identical actual {a['card']} cases={len(left)} failures=0")


def self_test():
    sample = 'N02 row {"id":"a","value":2}\nN02 complete rows=1 failures=0\n'
    assert parse_log(sample, "N02") == {"a": {"id": "a", "value": 2}}
    for bad in (sample + sample, sample.replace("rows=1", "rows=2"),
                sample.replace("failures=0", "failures=1"),
                sample.replace('"value":2', '"value":NaN'),
                sample + "SCRIPT ERROR: broken\n", sample.splitlines()[0],
                sample.replace('"id":"a"', '"id":null')):
        try:
            parse_log(bad, "N02")
        except ValueError:
            pass
        else:
            raise AssertionError(f"Accepted invalid evidence: {bad}")
    print("N01 malformed, duplicate, failed, missing and nonfinite evidence rejected")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    p = sub.add_parser("run")
    p.add_argument("--godot", type=Path, required=True)
    p.add_argument("--card", choices=CARDS, required=True)
    p.add_argument("--script", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("--timeout", type=int, default=3600)
    p.add_argument("game_args", nargs=argparse.REMAINDER)
    p.set_defaults(func=run)
    p = sub.add_parser("combine")
    p.add_argument("--expected", type=Path, required=True)
    p.add_argument("--output", type=Path, required=True)
    p.add_argument("receipts", nargs="+", type=Path)
    p.set_defaults(func=combine)
    p = sub.add_parser("compare")
    p.add_argument("left", type=Path)
    p.add_argument("right", type=Path)
    p.set_defaults(func=compare)
    sub.add_parser("self-test").set_defaults(func=lambda _: self_test())
    args = parser.parse_args()
    args.func(args)


if __name__ == "__main__":
    main()

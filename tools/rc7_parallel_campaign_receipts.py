"""Validate the complete parallel campaign qualification receipt set.

This is a test-only aggregator. It does not launch a game, create a
progression fixture, publish a release or confer campaign entitlement.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import math
import pathlib
import re

ROUTES = (
    "orbital_defense", "dead_colony", "crimson_nebula", "the_hive",
    "event_horizon", "final_armada",
)
MODES = {
    "normal": "normal_campaign_contract_v1",
    "expert": "expert_foundation_contract_v1",
    "bullet": "bullet_campaign_contract_v1",
    "expert_bullet": "expert_bullet_campaign_contract_v1",
}
PROGRESSION_CHECKS = {
    "fresh_modes_locked", "normal_unlocks_independent_modes",
    "expert_bullet_unlock_independent_of_normal_bullet",
    "same_origin_continuation", "retry_new_certified_source",
    "minimum_and_carried_rank", "shield_reset", "failed_save_retry",
    "normal_contiguous_completion", "cold_reload",
    "all_records_valid", "ordinary_profile_untouched",
    "forged_expert_predecessor_rejected",
    "forged_bullet_predecessor_rejected", "malformed_expert_bullet_rejected",
    "standalone_cannot_unlock",
}
CASE_CHECKS = {
    "actual_export", "isolated_profile", "certified_source",
    "return_certificate", "actual_source_settlement",
    "repeat_preserves_identity", "no_independent_departure",
    "fixed_terminal_parts", "actual_projectile_provenance",
}

def require(condition, description):
    if not condition:
        raise ValueError(description)

def digest(value, length):
    require(isinstance(value, str) and re.fullmatch(r"[a-f0-9]{%d}" % length, value),
            f"invalid {length}-character digest")
    return value

def number(value, lower, upper=None):
    require(type(value) in (int, float) and math.isfinite(value) and value >= lower
            and (upper is None or value <= upper), f"invalid measurement: {value!r}")
    return value

def integer(value, lower=0):
    require(type(value) is int and value >= lower, f"invalid count: {value!r}")
    return value

def read_ranks(path):
    text = path.read_text(encoding="utf-8")
    ranks = {}
    for mode in ("NORMAL", "EXPERT"):
        match = re.search(r"const " + mode + r"_BASE\s*:=\s*\[([^]]+)\]", text)
        require(match is not None, f"missing {mode} authored entry tiers")
        ranks[mode.lower()] = [int(x) for x in match.group(1).split(",")]
        require(len(ranks[mode.lower()]) == len(ROUTES), "incorrect entry tier count")
    return ranks

def load_expected(bank_path, rank_path):
    data = json.loads(bank_path.read_text(encoding="utf-8").split('"""', 1)[1].rsplit('"""', 1)[0])
    ranks = read_ranks(rank_path)
    expected = {}
    for mode, domain in MODES.items():
        for i, route in enumerate(ROUTES):
            matches = [r for r in data if r["route"] == route and r["director"] == domain]
            require(len(matches) == 2 and len({r["root"] for r in matches}) == 2
                    and len({r["total_q"] for r in matches}) == 1, "invalid certified pair")
            first = matches[0]
            expected[(route, mode)] = {
                "root": digest(first["root"], 32),
                "signature": digest(first["source_signature"], 64),
                "total_q": integer(first["total_q"], 1),
                "entry_tier": ranks["expert" if mode in ("expert", "expert_bullet") else "normal"][i],
            }
    require(len(data) == 48, "unexpected seed bank size")
    return expected

def identity(receipt, source, game_tree, archive_sha):
    require(receipt.get("schema_version") == 1, "unsupported receipt schema")
    require(receipt.get("source") == source and receipt.get("game_tree") == game_tree
            and receipt.get("archive_sha256") == archive_sha, "receipt identity mismatch")
    require(receipt.get("failures") == 0 and type(receipt.get("failures")) is int,
            "reported verification failure")

def checks(receipt, required):
    actual = receipt.get("checks")
    require(isinstance(actual, dict) and set(actual) == required
            and all(value is True for value in actual.values()), "missing or failed check")

def validate_sectors(case_files, expected, source, tree, archive):
    digest(source, 40); digest(tree, 40); digest(archive, 64)
    rows = {}
    kinds = set()
    for path in case_files:
        row = json.loads(path.read_text(encoding="utf-8"))
        identity(row, source, tree, archive)
        require(row.get("evidence_kind") == "actual_exported_minimum_entry_sector", "wrong evidence kind")
        key = (row["route"], row["mode"])
        require(key in expected and key not in rows, f"unexpected or duplicate case: {key}")
        spec = expected[key]
        require(all(row.get(k) == v for k, v in spec.items()), f"wrong source or entry tier: {key}")
        require(row.get("clear") is True and row.get("unfinished") is False
                and row.get("settled_q") == spec["total_q"], f"invalid settlement: {key}")
        checks(row, CASE_CHECKS)
        number(row["seconds"], 120, 1200)
        number(row["quiet"], 0, 6)
        number(row["wall_seconds"], 0.001)
        integer(row["source_bolts"], 1)
        integer(row["cyclic_repeats"])
        require(isinstance(row["source_kinds"], list) and row["source_kinds"],
                "missing actual source kinds")
        kinds.update(integer(k) for k in row["source_kinds"])
        rows[key] = row
    require(set(rows) == set(expected), "missing expected sector/mode results")
    require(len(kinds) >= 6 and sum(r["cyclic_repeats"] for r in rows.values()) > 0,
            "missing aggregate provenance or cyclic witness")
    max_delta = 0.0
    for route in ROUTES:
        for first, second in (("normal", "bullet"), ("expert", "expert_bullet")):
            a, b = rows[(route, first)], rows[(route, second)]
            delta = abs(b["seconds"] / a["seconds"] - 1)
            max_delta = max(max_delta, delta)
            require(delta <= .25, f"mode duration difference exceeds 25%: {route}/{second}")
            require(b["total_q"] / b["seconds"] > a["total_q"] / a["seconds"],
                    f"mode density not greater: {route}/{second}")
    return {
        "schema_version": 1, "source": source, "game_tree": tree, "archive_sha256": archive,
        "full_sector_cases": len(rows),
        "max_duration_delta": max_delta, "max_quiet": max(r["quiet"] for r in rows.values()),
        "longest_case_wall_seconds": max(r["wall_seconds"] for r in rows.values()),
        "sum_case_wall_seconds": sum(r["wall_seconds"] for r in rows.values()),
        "source_kinds": sorted(kinds),
        "case_receipt_sha256": {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in case_files},
        "failures": 0, "qualification": False,
    }

def aggregate(case_files, progression_file, expected, source, tree, archive):
    result = validate_sectors(case_files, expected, source, tree, archive)
    progression = json.loads(progression_file.read_text(encoding="utf-8"))
    identity(progression, source, tree, archive)
    require(progression.get("evidence_kind") == "actual_progression_integration_with_explicit_fixtures",
            "progression evidence must identify fixture scope")
    checks(progression, PROGRESSION_CHECKS)
    require(progression.get("transitions_by_mode") == dict.fromkeys(MODES, 5),
            "missing actual campaign transition coverage")
    number(progression["wall_seconds"], 0.001)
    result.update({
        "actual_progression_transitions": 20,
        "progression_wall_seconds": progression["wall_seconds"],
        "progression_receipt_sha256": hashlib.sha256(progression_file.read_bytes()).hexdigest(),
        "qualification": True,
    })
    return result

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cases", required=True, type=pathlib.Path)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--progression", type=pathlib.Path)
    group.add_argument("--diagnostic-only", action="store_true", help="sector benchmark only; never release qualification")
    parser.add_argument("--bank", required=True, type=pathlib.Path)
    parser.add_argument("--ranks", required=True, type=pathlib.Path)
    parser.add_argument("--source", required=True)
    parser.add_argument("--game-tree", required=True)
    parser.add_argument("--archive-sha256", required=True)
    parser.add_argument("--out", required=True, type=pathlib.Path)
    args = parser.parse_args()
    require(not args.out.exists(), "refusing to overwrite an existing receipt")
    files = sorted(args.cases.glob("*.json"))
    expected = load_expected(args.bank, args.ranks)
    if args.diagnostic_only:
        result = validate_sectors(files, expected, args.source, args.game_tree, args.archive_sha256)
    else:
        result = aggregate(files, args.progression, expected, args.source, args.game_tree, args.archive_sha256)
    args.out.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Parallel native qualification: 24 exact sectors, 20 progression transitions, failures=0" if result["qualification"] else "Sector diagnostic only: 24 exact sectors, failures=0; not release qualification")

if __name__ == "__main__":
    main()

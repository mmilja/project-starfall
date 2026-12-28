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
CONTRACT_CHECKS = {
    "fresh_modes_locked", "normal_unlocks_independent_modes",
    "expert_bullet_unlock_independent_of_normal_bullet", "cold_reload",
    "all_records_valid", "ordinary_profile_untouched",
    "forged_expert_predecessor_rejected",
    "forged_bullet_predecessor_rejected", "malformed_expert_bullet_rejected",
}
TRANSITION_CHECKS = {
    "same_origin_continuation", "retry_new_certified_source",
    "minimum_and_carried_rank", "shield_reset", "ordinary_profile_untouched",
}
NORMAL_TRANSITION_CHECKS = TRANSITION_CHECKS | {"failed_save_retry", "standalone_cannot_unlock"}
PROGRESSION_MODES = ("contracts", *MODES)
HISTORICAL_SOURCE = "ce59c95793b1e68ed25870a6572e30959dd8ca00"
HISTORICAL_FIXTURE_SHA = "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
HISTORICAL_LOG_SHA = "6caa01ff41268c817da2185aad0add16bf135345876aaa1f724e521ed3ece8bc"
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

def validate_progression(receipt_files, source, tree, archive):
    """Validate five current probes, plus explicitly historical link evidence.

    Four current transitions are not twenty newly flown transitions. The
    historical source and bytes must agree across all independent probes.
    """
    digest(source, 40); digest(tree, 40); digest(archive, 64)
    rows = {}
    fixtures = set()
    references = set()
    test_sources = set()
    for path in receipt_files:
        row = json.loads(path.read_text(encoding="utf-8"))
        identity(row, source, tree, archive)
        require(row.get("evidence_kind") == "actual_progression_contract_with_historical_fixture",
                "wrong progression evidence kind")
        mode = row.get("mode")
        require(mode in PROGRESSION_MODES and mode not in rows,
                "unexpected or duplicate progression case")
        require(row.get("historical_source") == HISTORICAL_SOURCE,
                "wrong historical fixture source")
        require(row.get("historical_fixture_sha256") == HISTORICAL_FIXTURE_SHA,
                "historical fixture differs from verified reference")
        fixtures.add(digest(row.get("historical_fixture_sha256"), 64))
        digest(row.get("actual_log_sha256"), 64)
        require(row.get("historical_log_sha256") == HISTORICAL_LOG_SHA,
                "historical log differs from verified reference")
        references.add(digest(row.get("historical_log_sha256"), 64))
        test_sources.add(digest(row.get("test_source"), 40))
        number(row["wall_seconds"], .001)
        if mode == "contracts":
            checks(row, CONTRACT_CHECKS)
            require(row.get("historical_rank_links") == dict.fromkeys(MODES, 5),
                    "missing historical rank links")
            require("actual_current_transitions" not in row,
                    "historical records cannot count as current transitions")
        else:
            checks(row, NORMAL_TRANSITION_CHECKS if mode == "normal" else TRANSITION_CHECKS)
            require(type(row.get("actual_current_transitions")) is int
                    and row["actual_current_transitions"] == 1
                    and "historical_rank_links" not in row, "missing actual current transition")
        rows[mode] = row
    require(set(rows) == set(PROGRESSION_MODES) and len(fixtures) == len(references) == len(test_sources) == 1,
            "incomplete progression cases or inconsistent reference fixture")
    return {
        "historical_source": HISTORICAL_SOURCE,
        "historical_fixture_sha256": next(iter(fixtures)),
        "historical_log_sha256": next(iter(references)),
        "progression_test_source": next(iter(test_sources)),
        "historical_rank_links_validated": 20,
        "actual_current_progression_transitions": 4,
        "progression_wall_seconds": max(row["wall_seconds"] for row in rows.values()),
        "progression_runner_seconds": sum(row["wall_seconds"] for row in rows.values()),
        "progression_receipt_sha256": {
            p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in receipt_files
        },
    }

def aggregate(case_files, progression_files, expected, source, tree, archive):
    result = validate_sectors(case_files, expected, source, tree, archive)
    result.update(validate_progression(progression_files, source, tree, archive))
    require(result["progression_test_source"] == source,
            "combined progression test checkout must match exported package source")
    # Opt-in validation only. The existing serial release gate remains
    # authoritative until the replacement protocol is reviewed and adopted.
    result["parallel_candidate_checks_passed"] = True
    return result

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--cases", required=True, type=pathlib.Path)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--progression", type=pathlib.Path, help="directory with five progression receipts")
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
        result = aggregate(files, sorted(args.progression.glob("*.json")), expected, args.source, args.game_tree, args.archive_sha256)
    args.out.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("Parallel candidate checks: 24 exact sectors, 4 actual current transitions, 20 historical rank links; not release qualification" if result.get("parallel_candidate_checks_passed") else "Sector diagnostic only: 24 exact sectors, failures=0; not release qualification")

if __name__ == "__main__":
    main()

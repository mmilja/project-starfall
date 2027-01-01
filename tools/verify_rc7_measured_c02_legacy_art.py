"""Optional strict comparison of eight actual component-residency receipts.

No release, artifact publication or alteration of existing required CI.
"""
import argparse
import copy
import hashlib
import json
from pathlib import Path
import re

ROUTES = {
    "orbital_defense": ["res://art/orbital/sprites/boss/plasma_cannon.png", "res://art/orbital/sprites/boss/mount_wreck.svg"],
    "dead_colony": ["res://art/dead_colony/closed.svg", "res://art/dead_colony/controller.svg", "res://art/dead_colony/coil.svg", "res://art/dead_colony/chassis.svg", "res://art/dead_colony/open.svg"],
}
ALL_PATHS = sum(ROUTES.values(), [])
PREFIX = "C02 COMPONENT RESULT "


def require(ok, detail):
    if not ok:
        raise ValueError(detail)


def read(folder):
    raw = (folder / "run.log").read_bytes()
    lines = raw.decode("utf-8-sig").splitlines()
    rows = [json.loads(line[len(PREFIX):]) for line in lines if line.startswith(PREFIX)]
    require(len(rows) == 1, f"{folder}: require exactly one result")
    row = rows[0]
    require(lines.count(f"C02 COMPONENT checks={row['checks']} failures=0") == 1,
            f"{folder}: missing exact completed marker")
    require(not any(line.startswith(("SCRIPT ERROR:", "ERROR:", "LAZY FLAGSHIP FAIL")) or "ObjectDB instances were leaked" in line for line in lines),
            f"{folder}: engine or test error")
    return row, hashlib.sha256(raw).hexdigest()


def verify_pair(base, candidate, route, legacy):
    for row, is_baseline in [(base, True), (candidate, False)]:
        require((row["route"], row["legacy"], row["baseline"]) == (route, legacy, is_baseline), "wrong run identity")
        require(row["checks"] == (21 if route == "orbital_defense" else 24) + int(not row["headless"]) and row["failures"] == 0,
                "incomplete actual checks")
        require(row["title_cache"] == row["entry_cache"] == row["returned_cache"] == (ALL_PATHS if is_baseline else []),
                "wrong cold or departed texture residency")
        require(row["mount_cache"] == (ALL_PATHS if is_baseline else ROUTES[route]), "wrong actual mounted residency")
        require([texture["path"] for texture in row["textures"]] == ROUTES[route], "missing or changed original part")
        for texture in row["textures"]:
            require(texture["width"] > 0 and texture["height"] > 0 and texture["bytes"] == 4 * texture["width"] * texture["height"] and
                    re.fullmatch(r"[0-9a-f]{64}", texture["rgba_sha256"]), "invalid original decoded RGBA witness")
        require(len(row["states"]) == 3 and all(state["terminal"]["redesign"] != legacy for state in row["states"]), "missing real current/historical phase samples")
        require(row["headless"] == (not row["pixels"]), "invalid scope of graphical claim")
    for key in ("headless", "mount_at", "textures", "source_before", "source_after", "states", "pixels", "checks", "failures"):
        require(base[key] == candidate[key], f"exact paired state differs: {key}")
    return {"route":route,"legacy":legacy,"checks":base["checks"]+candidate["checks"],
            "title_static_bytes_saved":base["title_counts"]["static_bytes"]-candidate["title_counts"]["static_bytes"],
            "returned_static_bytes_saved":base["return_counts"]["static_bytes"]-candidate["return_counts"]["static_bytes"],
            "title_resource_count": [base["title_counts"]["resources"],candidate["title_counts"]["resources"]],
            "source_sha256":base["source_before"]["encounter_signature"],
            "pair_state_sha256": hashlib.sha256(json.dumps({key:base[key] for key in ("source_before","source_after","states","textures")},sort_keys=True,separators=(",",":")).encode()).hexdigest()}


def negatives(base, candidate, route, legacy):
    mutations = [
        lambda r: r["textures"][0].update(rgba_sha256="0" * 64),
        lambda r: r["states"][0].update(clock=-1),
        lambda r: r["mount_cache"].pop(),
        lambda r: r["returned_cache"].append(ALL_PATHS[0]),
        lambda r: r.update(checks=0),
        lambda r: r["source_after"].update(encounter_signature="0" * 64),
        lambda r: r.update(legacy=not legacy),
        lambda r: r.update(headless=not r["headless"]),
    ]
    for mutation in mutations:
        changed = copy.deepcopy(candidate)
        mutation(changed)
        try:
            verify_pair(base,changed,route,legacy)
        except ValueError:
            continue
        raise ValueError("negative mutation unexpectedly admitted")
    return len(mutations)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--evidence", type=Path, required=True)
    args = parser.parse_args()
    pairs = []
    for route in ROUTES:
        for mode in ("current", "legacy"):
            base, base_sha = read(args.evidence / f"{route}-{mode}-b")
            cand, cand_sha = read(args.evidence / f"{route}-{mode}-c")
            summary = verify_pair(base,cand,route,mode=="legacy")
            summary["negative_mutations"] = negatives(base,cand,route,mode=="legacy")
            summary["raw_log_sha256"] = [base_sha,cand_sha]
            pairs.append(summary)
    print("C02 COMPONENT MATCHED " + json.dumps({"pairs":pairs,"checks":sum(p["checks"] for p in pairs),"negatives":sum(p["negative_mutations"] for p in pairs)},sort_keys=True))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Validate complete matched reaction triplets; report pilot sensitivity, not human fairness."""
import argparse
import itertools
import json
import math
import re
from collections import Counter
from pathlib import Path

from l12_bullet_stress_report import require, read_rows
from l22_sector_entry_report import validate_contact_receipts
from l40_reaction_report import validate_timing

COHORTS = (
    ("orbital_defense", "r18_dive_screen", (240001, 250001), "flare_cannon", 3),
    ("the_hive", "r21_4_3", (240004, 250004), "plasma_spreader", 8),
)
MODES = ("Normal", "Bullet Hell", "Bullet Hell ×2")
DELAYS = (0, 150, 300)
STABLE = (
    "source_signature", "base_signature", "variant", "debit_q", "enemy_seed",
    "pressure_revision", "actual_source_slots", "actual_source_tuning",
    "hazard_census", "certificate", "entry_rank", "fit",
)


def expected_keys():
    return set(itertools.product(range(len(COHORTS)), range(2), range(len(MODES))))


def validate_triplet(rows, cohort_id, root_index, mode_id):
    route, packet, roots, primary, rank = COHORTS[cohort_id]
    mode = MODES[mode_id]
    require(len(rows) == len(DELAYS) and [r["reaction_ms"] for r in rows] == list(DELAYS),
            "Missing, duplicate, or unordered latency profile")
    first = rows[0]
    for r in rows:
        require((r["cohort"], r["root_index"], r["root"], r["route"], r["packet"], r["mode"],
                 r["entry_rank"], r["fit_primary"], r["fit_secondary"], r["fit_utility"]) ==
                (cohort_id, root_index, roots[root_index], route, packet, mode,
                 rank, primary, "missile_burst", "standard_shield"), "Unexpected source/rank/fit identity")
        require(r["fit"] == {"primary": primary, "secondary": "missile_burst", "utility": "standard_shield",
                             "secondary_path": "Stock", "utility_path": "Stock"}, "Specialization changed")
        require(r["pressure_revision"] == 20 and r["effective_policy"] == "threat" and
                not r["policy_fallback"] and not r["error"] and r["observation_hold_ticks"] == 0,
                "Invalid runtime or pilot changed")
        require(all(r[k] == first[k] for k in STABLE), "Matched source, roster or certificate changed")
        require(all(isinstance(r[k], str) and re.fullmatch(r"[0-9a-f]{64}",r[k]) for k in ("source_signature","base_signature")), "Invalid source signatures")
        certificate = r["certificate"]
        require(certificate["ok"] is True and certificate["source_signature"] == r["source_signature"]
                and certificate["wave"] == packet, "Missing exact cyclic proof")
        roster = r["actual_source_slots"]
        require(bool(roster) and len({s["slot"] for s in roster}) == len(roster), "Empty/duplicate roster")
        require(r["observation_limit_seconds"] == 180 and 0 < r["seconds"] <= 180.001,
                "Unexpected observation horizon")
        validate_contact_receipts(r)
        require(all(type(r.get(k)) is int and r[k]>=0 for k in ("bolt_commits","peak_bolts")), "Invalid physical bolt counts")
        ms = r["reaction_ms"]
        if ms == 0:
            require("reaction" not in r and abs(r["primary_fire_seconds"]-r["seconds"]) <= .001,
                    "Invalid direct decision timing")
        else:
            validate_timing(r, ms)
        counts = r["stagnation"]
        require(all(type(counts.get(k)) is int for k in ("ticks", "live_ticks", "max_without_progress_ticks", "last_progress_tick"))
                and counts["ticks"] == round(r["seconds"]*60)
                and 0 <= counts["max_without_progress_ticks"] <= counts["live_ticks"] <= counts["ticks"]
                and 0 <= counts["last_progress_tick"] <= counts["ticks"], "Invalid live progress witness")
        require(r["crowd"]["total"]["ticks"] == counts["ticks"], "Incomplete actual pressure observation")
        require(not r["unfinished"] or math.isclose(r["seconds"], 180, abs_tol=.001),
                "Censored outcome did not reach observation limit")
    return rows


def validate_derived_modes(inventory):
    for (cohort, root_index, mode_id), rows in inventory.items():
        if mode_id != 2 or (cohort,root_index,1) not in inventory:
            continue
        base = inventory[(cohort,root_index,1)][0]
        stress = rows[0]
        require(all(stress[k] == base[k] for k in ("base_signature","pressure_revision","enemy_seed","variant","actual_source_slots"))
                and stress["debit_q"] >= base["debit_q"], "Stress source not matched to Bullet Hell parent")
        regular = base["actual_source_tuning"]
        doubled = stress["actual_source_tuning"]
        require(len(regular) == len(doubled) and all(
            all(a[k] == b[k] for k in ("slot","health","interval_scale","attack_interval"))
            and a["rate"] in (1,2) and b["rate"] in (1,2) and b["rate"] >= a["rate"]
            for a,b in zip(regular,doubled)), "Stress shared-base durability or interval changed")

def outcome(r):
    return "clear" if r["clear"] else "defeat" if not r["alive"] else "unfinished"


def render(inventory):
    text = ["# Matched current-source latency sensitivity", "",
            "All rows use the same certified packet, source roster, initial sector tier and Stock support within each triplet. Only the diagnostic command delay differs (0 ms direct branch, 150/300 ms FIFO). No injected damage/shields, no banking or retuning.", "",
            "Clear/defeat/unfinished are separate outcomes. A clear at another delay is evidence for the existence of a successful automated execution for that cell; a contact difference is sensitivity, not proof about an individual contact or an unavoidable hazard. Unfinished runs are censored at 180 simulated seconds. The no-progress interval observes consecutive ticks with visible damageable targets and no accepted enemy hit or kill; it is not, on its own, evidence of a game lock.", "",
            "| Cohort / root / mode | 0 ms outcome / hits / seconds / bolts | 150 ms | 300 ms | Maximum live no-progress seconds (0/150/300) |", "|---|---|---|---|---|"]
    for key, rows in sorted(inventory.items()):
        cells = [f"{outcome(r)} / {r['unshielded_contacts']} / {r['seconds']:.3f} / {r['bolt_commits']}" for r in rows]
        label = f"{rows[0]['route']} / {rows[0]['root']} / {rows[0]['mode']}"
        gaps = "/".join(f"{r['stagnation']['max_without_progress_ticks']/60:.3f}" for r in rows)
        text.append("|" + "|".join([label, *cells, gaps]) + "|")
    text += ["", "| Latency | Flights | Clears | Defeats | Unfinished | Contacts | Absorbed | Bolt commits |", "|---:|---:|---:|---:|---:|---:|---:|---:|"]
    for i, ms in enumerate(DELAYS):
        rows = [v[i] for v in inventory.values()]
        counts = Counter(map(outcome, rows))
        text.append(f"|{ms}|{len(rows)}|{counts['clear']}|{counts['defeat']}|{counts['unfinished']}|{sum(r['unshielded_contacts'] for r in rows)}|{sum(r['shields_spent'] for r in rows)}|{sum(r['bolt_commits'] for r in rows)}|")
    text += ["", "## Accepted unshielded damage by cause", ""]
    for i, ms in enumerate(DELAYS):
        counts = Counter(c["cause"] for v in inventory.values() for c in v[i]["hazard_observation"]["accepted_contacts"] if not c["absorbed"])
        text.append(f"- {ms} ms: {dict(sorted(counts.items()))}")
    unequal = sum(len({outcome(r) for r in rows}) > 1 for rows in inventory.values())
    hits = sum(len({r['unshielded_contacts'] for r in rows}) > 1 for rows in inventory.values())
    rescued = sum(not rows[-1]["clear"] and any(r["clear"] for r in rows[:-1]) for rows in inventory.values())
    text += ["", f"{unequal}/{len(inventory)} triplets vary in outcome; {hits}/{len(inventory)} vary in accepted unshielded contact count; {rescued} cells that do not clear at 300 ms have an observed clear at lower latency.",
             "This is a bounded diagnostic on two historical fragile formations; it is not a representative six-sector difficulty denominator or a human success rate."]
    return "\n".join(text)+"\n"


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--logs", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--source", required=True)
    p.add_argument("--game-tree", required=True)
    p.add_argument("--partial", action="store_true", help="Explicitly label an incomplete subset as diagnostic only")
    args = p.parse_args()
    require(re.fullmatch(r"[0-9a-f]{40}",args.source) and re.fullmatch(r"[0-9a-f]{40}",args.game_tree),"Invalid exact identity")
    for name,expected in (("source.txt",args.source),("game-tree.txt",args.game_tree),("engine.txt","4.7.2.stable.official.ed1daf0bf")):
        require((args.logs/name).read_text(encoding="utf-8").strip()==expected,"Incorrect exact source metadata: "+name)
    inventory = {}
    for key in sorted(expected_keys()):
        log = args.logs / ("%d-%d-%d.log" % key)
        if args.partial and not log.exists():
            continue
        s = log.read_text(encoding="utf-8")
        require("Godot Engine v4.7.2.stable.official.ed1daf0bf" in s, "Missing pinned engine witness")
        marker = f"MATCHED_LATENCY_COMPLETE cohort={key[0]} root={key[1]} mode={MODES[key[2]]} rows=3 failures=0"
        require(s.splitlines().count(marker) == 1, "Missing complete triplet receipt")
        require(not any(l.startswith(("SCRIPT ERROR:", "ERROR:")) and "resources still in use at exit" not in l for l in s.splitlines()), "Engine error")
        inventory[key] = validate_triplet(read_rows(log, "MATCHED_LATENCY_ROW "), *key)
    require(bool(inventory) and (args.partial or set(inventory) == expected_keys()), "Incomplete diagnostic matrix")
    validate_derived_modes(inventory)
    output = render(inventory)
    if args.partial:
        output = "# Partial diagnostic (not a completed matrix)\n\n" + output
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_text(output, encoding="utf-8")
    print(f"Validated {len(inventory)} matched triplets / {sum(map(len, inventory.values()))} actual flights")


if __name__ == "__main__":
    main()

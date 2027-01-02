"""Replay the paired Normal opening and fan placement traces."""
import argparse
from collections import Counter
import json
from pathlib import Path

from entry_damage_continuity_report import SOURCE_FIELDS, read_logs, require, summarize, validate

PRIMARY = dict(crossline_cannon="crossline_cannon", committed_lane="crossline_cannon",
               plasma_spreader="plasma_spreader", fan_placement="plasma_spreader")
FOCUS = {0: "r18_entry_patrol_lead", 3: "r19_salvage_dive_relief"}


def verify_windows(row):
    arm = row["arm"]
    windows = row["opening_windows"]
    indexed = {w["tick"]: w for w in windows}
    decisions = row["decisions"]
    actors = {a["serial"]: a for a in row["actors"]}
    require(len(indexed) == len(windows), "Duplicate opening decision")
    require(bool(windows) == (arm in ("committed_lane", "fan_placement")), "Missing or unexpected openings")
    for tick, witness in indexed.items():
        require(0 <= tick < len(decisions), "Opening outside observed flight")
        decision = decisions[tick]
        serial = witness["serial"]
        require(serial in decision["targetable"] and witness["id"] == actors[serial]["id"],
                "Opening lacks actual visible damageable actor")
        if arm == "committed_lane":
            require(serial == decision["winner"], "Crossline ranker changed")
        else:
            require(witness["id"] == FOCUS[row["cohort"]], "Fan aimed at a different authored actor")
        candidates = witness["candidates"]
        candidate_sides = {c["side"] for c in candidates}
        require(len(candidate_sides) == len(candidates) and candidate_sides <= {-1, 0, 1},
                "Invalid candidate sides")
        for candidate in candidates:
            left, right = candidate["reach"]
            require(72 <= left <= right <= 648 and candidate["launch_tick"] >= 18
                    and candidate["radius_x"] > 0, "Invalid movement envelope")
            overlaps = candidate["x"] + candidate["radius_x"] >= left and candidate["x"] - candidate["radius_x"] <= right
            require(candidate["reachable"] == (candidate["valid"] and overlaps), "Forged reach classification")
        reachable = {c["side"] for c in candidates if c["reachable"]}
        require(witness["reachable"] == bool(reachable), "Inconsistent reachable opening")
        chosen = witness["chosen_side"]
        previous = witness["held_side"]
        require(chosen is None or chosen in reachable, "Chose unreachable lane")
        if previous is not None:
            require(tick < witness["until"] and (chosen is None or chosen == previous),
                    "Switched lanes during commitment")
        elif chosen is not None:
            require(witness["until"] == tick + 24, "Commitment duration changed")
        if chosen is not None:
            option = next(c for c in candidates if c["side"] == chosen)
            left, right = option["reach"]
            require(abs(decision["aim"] - min(right, max(left, option["x"]))) < .00001,
                    "Queued aim did not follow chosen reachable lane")
    return indexed


def analyze(rows):
    expected = {(c, a) for c in FOCUS for a in PRIMARY}
    require(len(rows) == len(expected) and {(r["cohort"], r["arm"]) for r in rows} == expected,
            "Expected four matched arms in each Normal cohort")
    matching = {}
    results = []
    for row in rows:
        cohort = row["cohort"]
        arm = row["arm"]
        require(row["designated_actor"] == FOCUS[cohort], "Incorrect designated actor")
        windows = verify_windows(row)

        def selection_matches(decision):
            witness = windows.get(decision["tick"])
            selected = decision["winner"]
            if witness is not None and witness["chosen_side"] is not None:
                selected = witness["serial"]
            return decision["selected"] == selected

        validate(row, primary=PRIMARY[arm], select_check=selection_matches)
        identity = tuple(row[k] for k in SOURCE_FIELDS)
        require(matching.setdefault(cohort, identity) == identity, "Paired source or certificate mismatch")
        outcome = summarize(row)
        classifications = Counter()
        for tick, w in windows.items():
            if w["chosen_side"] is not None:
                state = "chosen"
            elif w["reachable"]:
                state = "other_side_only"
            elif any(c["valid"] for c in w["candidates"]):
                state = "lateral_envelope"
            else:
                state = "outside_forecast_field_or_range"
            classifications[w["zone"], state] += 1
            if row["decisions"][tick]["override"]:
                classifications[w["zone"], "override"] += 1
        observed_hits = Counter()
        for hit in row["impacts"]:
            if hit.get("source") != "primary" or hit.get("kind") != "actor" or hit["after"] >= hit["before"]:
                continue
            shot = row["shots"][hit["shot"]]
            w = windows.get(shot["decision_tick"])
            if w and w["serial"] == hit["serial"] and not shot["override"] and w["chosen_side"] is not None:
                side = (shot["angle_deg"] > 0) - (shot["angle_deg"] < 0)
                label = "same_side" if side == w["chosen_side"] else "other_side"
                observed_hits[w["zone"], label] += 1
        focus = next((a for a in row["actors"] if a["id"] == FOCUS[cohort]), None)
        if focus is not None:
            serial = focus["serial"]
            hp = [h for h in row["hp_events"] if h["serial"] == serial]
            focus = {**focus, "last_observed_hp": hp[-1]["hp"] if hp else focus["hp"], "hp_events": len(hp)}
        outcome.update({
            "opening_decisions": {f"{zone}:{state}": n for (zone, state), n in classifications.items()},
            "actual_primary_hits_during_chosen_commands": {
                f"{zone}:{state}": n for (zone, state), n in observed_hits.items()
            },
            "focus_actor": focus,
        })
        results.append(outcome)
    return sorted(results, key=lambda row: (row["cohort"], row["arm"]))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", nargs=2, type=Path)
    args = parser.parse_args()
    print(json.dumps(analyze(read_logs(args.logs)), indent=2, sort_keys=True))

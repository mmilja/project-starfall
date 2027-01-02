"""Verify and summarize actual nonbanking entry-packet damage traces."""
import argparse
from collections import Counter, defaultdict
import gzip
import hashlib
import json
import math
from pathlib import Path
import re
from statistics import median

from measured_cycle02_route_resource_report import validate_fifo, validate_pickup
from measured_cycle14_crossline_fitting_report import CONTEXTS, MODES, require
from l22_sector_entry_report import validate_contact_receipts

PRIMARIES = ("pulse_cannon", "crossline_cannon", "plasma_spreader",
             "warden_plasma_cannon", "flare_cannon", "threadbeam")
SOURCE_FIELDS = ("source_signature", "base_signature", "certificate_hash", "packet_receipt", "seed", "rank")
ARM_PRIMARY = {**{p: p for p in PRIMARIES}, "persistent": "crossline_cannon", "phase": "crossline_cannon"}


def validate_decisions(row, steps, actors, select_check=None):
    decisions = row["decisions"]
    require(len(decisions) == steps, "One decision per submitted command")
    for tick, decision in enumerate(decisions):
        require(decision["tick"] == tick, "Decision tick order")
        require(set(decision["targetable"]) <= actors.keys(), "Unknown targetable serial")
        selected = decision["selected"]
        require(selected in actors or selected == -1, "Unknown selected serial")
        if select_check is not None:
            require(select_check(decision), "Selection differs from the opening witness")
        elif row["arm"] in ("persistent", "phase") and tick and decisions[tick - 1]["selected"] in decision["targetable"]:
            require(selected == decisions[tick - 1]["selected"], "Persistent visible target switched")
        else:
            require(selected == decision["winner"], "Selection differs from common ranking")
        if tick >= 18:
            require(decision["applied_x"] == decisions[tick - 18]["requested"] and decision["applied_fire"], "Exact queued steering and held fire")
        else:
            require(decision["applied_x"] is None and not decision["applied_fire"], "Command applied during FIFO fill")
    return decisions


def validate_shots(row, decisions, steps):
    launches = row["shots"]
    ends = {int(key): value for key, value in row["segment_ends"].items()}
    live = set(row["live_shots"])
    require(set(ends) | live == set(range(len(launches))), "Missing or extra projectile lifetime")
    for index, shot in enumerate(launches):
        require(shot["shot"] == index and 19 <= shot["step"] <= steps and shot["payload"] > 0 and shot["speed"] > 0,
                "Invalid observed projectile")
        require(abs(math.hypot(*shot["direction"]) - 1) < .001, "Invalid launch heading")
        queued = shot["step"] - 19
        require(shot["decision_tick"] == queued and shot["selected"] == decisions[queued]["selected"]
                and shot["override"] == decisions[queued]["override"], "Projectile lacks applied command witness")
        if index in ends:
            end = ends[index]
            require(shot["step"] <= end["step"] <= steps and end["reason"] in
                    ("contact", "in_flight", "fork", "field_exit", "range_end"), "Invalid projectile terminal trace")
            require(index in live or end["reason"] != "in_flight", "Disappeared projectile without a witnessed terminal reason")
        if row["fit"]["primary"] == "crossline_cannon":
            require(not shot["fork_child"] and abs(abs(shot["offset"]) - 6) < .001
                    and shot["offset"] * shot["angle_deg"] > 0, "Unexpected Crossline launch lane")
    if row["fit"]["primary"] == "crossline_cannon":
        require(len(launches) == row["primary_volley_events"], "Crossline projectile and volley counts differ")
        require(all(a["tier"] != b["tier"] or a["offset"] * b["offset"] < 0
                    for a, b in zip(launches, launches[1:])), "Crossline lanes failed to alternate")
    return launches


def validate(row, *, primary=None, select_check=None):
    route, packet, root, rank = CONTEXTS[row["cohort"] // 3]
    mode = MODES[row["cohort"] % 3]
    require((row["route"], row["packet"], row["root"], row["rank"], row["mode"], row["pressure_revision"])
            == (route, packet, root, rank, mode, 20), "Unmatched cohort")
    require(row["fit"] == dict(primary=primary or ARM_PRIMARY[row["arm"]], secondary="missile_burst",
                               utility="standard_shield", secondary_path="Stock", utility_path="Stock"), "Wrong stock fitting")
    require(all(re.fullmatch(r"[a-f0-9]{64}", row[k]) for k in SOURCE_FIELDS[:3]), "Invalid source identity")
    root_hex = f"{root:032x}"
    namespace = "" if mode == "Normal" else "bullet_campaign:"
    director = "normal_campaign_contract_v1" if mode == "Normal" else "bullet_campaign_contract_v1"

    def stream(name):
        label = f"starfall:attempt:1:{namespace}{name}:{root_hex}"
        return int(hashlib.sha256(label.encode()).hexdigest()[:15], 16)

    require(row["seed"] == dict(root=root_hex, director=director, version=1,
                               enemy=stream("attack"), loot=stream("recovery")), "Invalid independent seed identity")
    require(row["effective_policy"] == "threat" and not row["policy_fallback"] and not row["error"], "Invalid flight policy")
    validate_fifo(row["reaction"], row["seconds"])
    steps = row["reaction"]["submitted"]
    validate_contact_receipts(dict(row, hazard_observation={"accepted_contacts": row["player_hits"]}))
    stage = "clear" if row["clear"] else ("censored" if row["alive"] else "defeat")
    require(row["stage"] == stage and steps <= 10_800 and (stage != "censored" or steps == 10_800), "Incorrect terminal outcome")
    receipt = row["packet_receipt"]
    budget = row["budget_events"]
    require(receipt["wave"] == packet and receipt["end_q"] - receipt["start_q"] == receipt["debit_q"], "Unmatched packet debit")
    entry = dict(event="commit", packet="rc2/" + packet, variant=receipt["variant"], kind="packet",
                 committed_q=receipt["end_q"], resolved_q=receipt["start_q"])
    require(1 <= len(budget) <= 2 and budget[0] == entry, "Missing paid entry")
    if stage == "clear":
        require(len(budget) == 2 and budget[1] == dict(entry, event="settle", resolved_q=receipt["end_q"]), "Missing actual packet settlement")
    elif len(budget) == 2:
        require(budget[1]["event"] == "loss" and stage == "defeat", "False packet settlement")
    require(row["initial"] == dict(primary=rank, shield=0, missiles=2, score=0), "Incorrect stock starting resources")
    for pickup in row["pickups"]:
        validate_pickup(pickup, dict(primary=20, shield=3, missiles=2))
    charge_gain = sum(e["after"]["missiles"] - e["before"]["missiles"] for e in row["pickups"])
    require(row["initial"]["missiles"] + charge_gain - row["secondary_spent"] == row["final"]["missiles"],
            "Paid secondary stock did not reconcile")
    actors = {a["serial"]: a for a in row["actors"]}
    require(len(actors) == len(row["actors"]), "Duplicate raw actor serial")
    decisions = validate_decisions(row, steps, actors, select_check)
    launches = validate_shots(row, decisions, steps)
    hp = Counter((e["step"], e["serial"], e["id"], e["hp"]) for e in row["hp_events"])
    require(sum(hp.values()) == row["accepted_enemy_hit_events"], "HP callbacks did not reconcile")
    contacts = Counter()
    projectile_hits = 0
    for impact in row["impacts"]:
        shot = impact["shot"]
        require(shot == -1 or 0 <= shot < len(launches) and launches[shot]["step"] <= impact["step"], "Contact without its actual projectile")
        if impact["kind"] != "actor":
            require(shot >= 0 and impact["kind"] in ("mine", "unattributed_blocker"), "Invalid blocker receipt")
            continue
        actor = actors[impact["serial"]]
        require(actor["id"] == impact["id"] and actor["step"] <= impact["step"] <= steps
                and 0 <= impact["after"] <= impact["before"], "Invalid physical actor contact")
        source = impact["source"]
        require(source in ("primary", "secondary", "beam") and (source == "primary") == (shot >= 0), "Incorrect source attribution")
        if impact["after"] < impact["before"]:
            contacts[(impact["step"], impact["serial"], impact["id"], impact["after"])] += 1
            projectile_hits += source == "primary"
    require(contacts == hp and projectile_hits == row["primary_projectile_damage_events"], "Accepted HP receipt lacks exact source lineage")
    lethal = {(s, tick) for tick, s, _, new_hp in hp if new_hp == 0}
    require(lethal == {(e["serial"], e["step"]) for e in row["kills_by_serial"]}
            and len(lethal) == row["kills"] == len(row["kills_by_serial"]), "Lethal HP and kill receipts differ")


def summarize(row):
    damage = defaultdict(list)
    accepted = [e for e in row["impacts"] if e["kind"] == "actor" and e["after"] < e["before"]]
    for event in accepted:
        damage[event["serial"]].append(event["step"])
    launches = row["shots"]
    landed = {e["shot"] for e in accepted if e["source"] == "primary"}
    intended = set()
    placement = Counter()
    for event in accepted:
        if event["source"] != "primary":
            continue
        shot = launches[event["shot"]]
        if shot["override"]:
            placement["override"] += 1
        elif shot["selected"] < 0:
            placement["no_selection"] += 1
        elif shot["selected"] == event["serial"]:
            placement["selected_actor"] += 1
            intended.add(event["shot"])
        else:
            placement["different_actor"] += 1
    positions = defaultdict(Counter)
    for event in accepted:
        positions[event["serial"]][event["source"]] += 1
    decisions = row["decisions"]
    longest = []
    lethal = []
    selected_targetable = []
    targetable = []
    gap_witnesses = []
    for kill in row["kills_by_serial"]:
        actor = kill["serial"]
        times = damage[actor]
        start, end = max(zip(times, times[1:]), key=lambda v: v[1] - v[0], default=(times[0], times[0]))
        window = decisions[start:end]
        ticks_targetable = sum(actor in d["targetable"] for d in window)
        ticks_selected = sum(
            actor in d["targetable"] and tick >= 18 and decisions[tick - 18]["selected"] == actor
            and not decisions[tick - 18]["override"] for tick, d in enumerate(window, start)
        )
        longest.append((end - start) / 60)
        lethal.append((times[-1] - times[0]) / 60)
        targetable.append(ticks_targetable / 60)
        selected_targetable.append(ticks_selected / 60)
        gap_witnesses.append(dict(serial=actor, start=start, end=end, targetable_ticks=ticks_targetable,
                                  applied_selected_targetable_ticks=ticks_selected))
    return {
        **{k: row[k] for k in ("cohort", "arm", "stage", "seconds", "kills", "bolt_commits", "secondary_spent")},
        "player_contacts": len(row["player_hits"]),
        "shot_objects": len(launches),
        "damaging_shot_objects": len(landed),
        "damaging_shots_on_selected_actor": len(intended),
        "primary_hp_placement": dict(placement),
        "hp_events_by_source": dict(Counter(e["source"] for e in accepted)),
        "hp_events_by_actor": [
            dict(serial=a["serial"], id=a["id"], by_source=dict(positions[a["serial"]]))
            for a in row["actors"]
        ],
        "projectile_end_reasons": dict(Counter(e["reason"] for e in row["segment_ends"].values())),
        "target_switches": sum(a["selected"] != b["selected"] for a, b in zip(decisions, decisions[1:])),
        "median_longest_damage_gap_s": round(median(longest), 3) if longest else None,
        "median_first_hit_to_kill_s": round(median(lethal), 3) if lethal else None,
        "median_targetable_in_longest_gap_s": round(median(targetable), 3) if targetable else None,
        "median_selected_targetable_in_longest_gap_s": round(median(selected_targetable), 3) if selected_targetable else None,
        "gaps_by_serial": gap_witnesses,
    }


def read_logs(paths):
    rows = []
    for path in paths:
        opener = gzip.open if path.suffix == ".gz" else open
        with opener(path, "rt", encoding="utf-8") as log:
            lines = log.read().splitlines()
        require(not any(line.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:", "FAIL")) for line in lines),
                f"Engine diagnostic in {path}")
        actual = [json.loads(line.removeprefix("DAMAGE_TRACE ")) for line in lines if line.startswith("DAMAGE_TRACE ")]
        require(actual and {r["cohort"] for r in actual} == {actual[0]["cohort"]}
                and lines.count(f"DAMAGE_TRACE_COMPLETE cohort={actual[0]['cohort']} rows={len(actual)} failures=0") == 1,
                f"Missing clean completion marker in {path}")
        rows.extend(actual)
    return rows


def report(rows, full=False):
    keys = {(r["cohort"], r["arm"]) for r in rows}
    require(len(keys) == len(rows), "Duplicate cohort/arm")
    if full:
        expected = {(cohort, arm) for cohort in range(6) for arm in (*PRIMARIES, "persistent")}
        expected.update((cohort, "phase") for cohort in (0, 3))
        require(keys == expected, "Incomplete matched roster or phase matrix")
    by_cohort = {}
    for row in sorted(rows, key=lambda r: (r["cohort"], r["arm"])):
        validate(row)
        identity = {k: row[k] for k in SOURCE_FIELDS}
        require(by_cohort.setdefault(row["cohort"], identity) == identity, "Mismatched actual packet source")
    for normal_bh, stress_bh in ((1, 2), (4, 5)):
        if normal_bh in by_cohort and stress_bh in by_cohort:
            base = by_cohort[normal_bh]
            stress = by_cohort[stress_bh]
            require(base["base_signature"] == stress["base_signature"] and base["seed"] == stress["seed"]
                    and base["packet_receipt"]["variant"] == stress["packet_receipt"]["variant"]
                    and base["packet_receipt"]["debit_q"] < stress["packet_receipt"]["debit_q"],
                    "Stress packet does not match its certified base and seed")
    return [summarize(row) for row in sorted(rows, key=lambda r: (r["cohort"], r["arm"]))]


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--full", action="store_true", help="Require all 44 matched arms")
    parser.add_argument("logs", nargs="+", type=Path)
    args = parser.parse_args()
    print(json.dumps(report(read_logs(args.logs), full=args.full), indent=2, sort_keys=True))

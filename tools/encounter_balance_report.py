#!/usr/bin/env python3
"""Source-grounded encounter matrix validation and descriptive reporting.

Standard library only. Never interprets a static-pilot loss as a harness failure.
A complete matrix means all independently planned case keys and controls are
present and valid; it does not mean all models attacked, nor prove human fun.
"""
from __future__ import annotations

import argparse
import collections
import itertools
import json
import math
import statistics
import sys
from pathlib import Path
from typing import Any, Iterable

ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive",
          "event_horizon", "final_armada")
MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
BANDS = ("low", "expected", "high")
FITS = ("A", "B")
POLICIES = ("commander", "escort", "threat", "center")
KEY_FIELDS = ("route", "mode", "packet", "seed", "band", "fit", "policy")
SITUATION_FIELDS = KEY_FIELDS[:4]
GEAR_FIELDS = ("primary", "secondary", "utility", "secondary_path", "utility_path")
CONTROL_FIELDS = ("rank", *GEAR_FIELDS)
SOURCE_PIN_FIELDS = ("variant", "source_signature", "debit_q", "packet_signature")
BASELINE_PIN_ALIASES = tuple("baseline_" + f for f in SOURCE_PIN_FIELDS)
SOURCE_FIELDS = (*SOURCE_PIN_FIELDS, "target_models", "model_composition")
COUNT_FIELDS = ("visible", "kills", "exits", "bolt_commits", "peak_bolts",
                "unshielded_contacts", "shields_spent", "pickup_offered", "pickup_collected",
                "warning_count", "observed_safe_rail_ticks", "rail_contact_ticks")
REQUIRED_FIELDS = (*KEY_FIELDS, *CONTROL_FIELDS, "variant", "source_signature", "debit_q",
                   "clear", "alive", "seconds", *COUNT_FIELDS, "first_damage_kill_median",
                   "bolt_occupancy_seconds", "end_tier", "enemy_attack_counts",
                   "model_seen_counts", "error")
THRESHOLDS = {
    "spike_min_expected_targeted_n": 12,
    "spike_clear_rate_max": .80,
    "spike_peer_clear_gap": .20,
    "spike_peer_median_clear_time_ratio": 1.5,
    "spike_contact_median_min": 2,
    "fit_min_targeted_pairs": 12,
    "fit_min_clear_discordance_advantage": 3,
    "fit_min_common_clear_pairs": 8,
    "fit_min_directional_fraction": .75,
    "fit_faster_fraction": .15,
    "fit_contact_gain_max_time_cost": .10,
    "tier_min_targeted_pairs": 12,
    "tier_min_common_clear_pairs": 8,
    "tier_min_median_time_improvement": .05,
    "no_attack_min_held_situations": 2,
}
Key = tuple


class EvidenceError(ValueError):
    """Invalid or incomplete evidence, not an ordinary pilot loss."""


def key(row: dict, fields=KEY_FIELDS) -> Key:
    return tuple(row[f] for f in fields)


def describe(k: Key) -> str:
    return " / ".join(map(str, k))


def integer(v: Any, minimum=0) -> bool:
    return type(v) is int and v >= minimum


def number(v: Any, minimum=0) -> bool:
    return type(v) in (int, float) and math.isfinite(v) and v >= minimum


def nonempty(v: Any) -> bool:
    return isinstance(v, str) and bool(v.strip())


def str_list(v: Any, name: str, allow_string=False) -> list[str]:
    if allow_string and isinstance(v, str):
        v = [v]
    if not isinstance(v, list) or not all(nonempty(x) for x in v):
        raise EvidenceError(f"{name} must be a list of non-empty strings")
    if len(set(v)) != len(v):
        raise EvidenceError(f"{name} contains duplicates")
    return sorted(v)


def family_list(row: dict) -> list[str]:
    return str_list(row.get("family", []), "family", True)


def validate_controls(row: dict, loc: str) -> None:
    cap=30 if row.get("mode") in ("Expert","Expert Bullet Hell") else 20
    if not integer(row.get("rank"), 1) or row["rank"]>cap:
        raise EvidenceError(f"{loc}: rank must be an integer within the current mode cap")
    for f in GEAR_FIELDS:
        if not nonempty(row.get(f)):
            raise EvidenceError(f"{loc}: missing/non-string {f}")


def validate_key(row: dict, loc: str) -> None:
    for f, accepted in (("route", ROUTES), ("mode", MODES), ("band", BANDS),
                        ("fit", FITS), ("policy", POLICIES)):
        if row.get(f) not in accepted:
            raise EvidenceError(f"{loc}: unsupported {f}={row.get(f)!r}; expected {accepted}")
    if not nonempty(row.get("packet")) or not integer(row.get("seed"), 1):
        raise EvidenceError(f"{loc}: packet must be a stable nonempty ID and seed a positive integer")


def validate_row(row: Any, loc: str) -> dict:
    if not isinstance(row, dict):
        raise EvidenceError(f"{loc}: JSON row is not an object")
    missing = [f for f in REQUIRED_FIELDS if f not in row]
    if missing:
        raise EvidenceError(f"{loc}: missing fields {missing}")
    validate_key(row, loc)
    validate_controls(row, loc)
    for f in ("variant", "source_signature"):
        if not nonempty(row[f]):
            raise EvidenceError(f"{loc}: missing/non-string {f}")
    if "packet_signature" in row and not nonempty(row["packet_signature"]):
        raise EvidenceError(f"{loc}: packet_signature must be nonempty when present")
    if not integer(row["debit_q"], 1):
        raise EvidenceError(f"{loc}: debit_q must be positive")
    if type(row["clear"]) is not bool or type(row["alive"]) is not bool:
        raise EvidenceError(f"{loc}: clear/alive must be boolean")
    if row["clear"] and not row["alive"]:
        raise EvidenceError(f"{loc}: isolated clear cannot also be dead")
    cap=30 if row["mode"] in ("Expert","Expert Bullet Hell") else 20
    if not integer(row["end_tier"], 1) or row["end_tier"]>cap:
        raise EvidenceError(f"{loc}: end_tier must be within current mode cap")
    for f in COUNT_FIELDS:
        if not integer(row[f]):
            raise EvidenceError(f"{loc}: {f} must be a nonnegative integer")
    if not number(row["seconds"]) or not number(row["bolt_occupancy_seconds"]):
        raise EvidenceError(f"{loc}: negative/nonfinite elapsed or occupancy")
    if row["first_damage_kill_median"] is not None and not number(row["first_damage_kill_median"]):
        raise EvidenceError(f"{loc}: first_damage_kill_median must be null or a nonnegative finite number")
    for f in ("enemy_attack_counts", "model_seen_counts"):
        v = row[f]
        if not isinstance(v, dict) or not all(nonempty(k) and integer(n) for k, n in v.items()):
            raise EvidenceError(f"{loc}: {f} must map nonempty IDs to nonnegative integers")
    if not isinstance(row["error"], str):
        raise EvidenceError(f"{loc}: error must be a string (empty for valid rows)")
    if row["seconds"] <= 0 and not row["error"]:
        raise EvidenceError(f"{loc}: valid simulation must have positive elapsed time")
    if row["pickup_collected"] > row["pickup_offered"]:
        raise EvidenceError(f"{loc}: collected exceeds offered; use the same pickup ledger for both")
    for f in ("capsules_collected","secondary_spent","observation_hold_ticks","primary_volley_events",
              "primary_projectile_damage_events","accepted_enemy_hit_events"):
        if f in row and not integer(row[f]):
            raise EvidenceError(f"{loc}: {f} must be a nonnegative integer")
    if "policy_fallback" in row and not isinstance(row["policy_fallback"], (str, bool, int)):
        raise EvidenceError(f"{loc}: policy_fallback must be text, boolean or integer")
    if "effective_policy" in row and not nonempty(row["effective_policy"]):
        raise EvidenceError(f"{loc}: effective_policy must be nonempty text")
    for f in ("primary_fire_seconds","beam_lock_seconds"):
        if f in row and not number(row[f]):
            raise EvidenceError(f"{loc}: {f} must be a nonnegative finite number")
    for f in ("model_attack_opportunity_counts","source_action_counts","source_kind_counts"):
        if f in row:
            v=row[f]
            if not isinstance(v,dict) or not all(nonempty(k) and integer(n) for k,n in v.items()):
                raise EvidenceError(f"{loc}: {f} must map actual IDs to nonnegative integers")
    if "expected_projectile_models" in row:
        row["expected_projectile_models"]=str_list(row["expected_projectile_models"], "expected_projectile_models")
    if "model_composition" in row:
        v = row["model_composition"]
        if not isinstance(v, dict) or not all(nonempty(k) and integer(n) for k,n in v.items()):
            raise EvidenceError(f"{loc}: model_composition must map model IDs to authored counts")
    if "family" in row:
        row["family"] = family_list(row)
    if "target_models" in row:
        row["target_models"] = str_list(row["target_models"], "target_models")
    return row


def no_duplicate_json_keys(pairs):
    out = {}
    for k, v in pairs:
        if k in out:
            raise EvidenceError(f"duplicate JSON key {k!r}")
        out[k] = v
    return out


def parse_json(raw: str, loc: str) -> Any:
    try:
        # Python json otherwise accepts NaN/Infinity and duplicate member names.
        return json.loads(raw, object_pairs_hook=no_duplicate_json_keys,
                          parse_constant=lambda x: (_ for _ in ()).throw(EvidenceError(f"invalid number {x}")))
    except (ValueError, TypeError) as e:
        raise EvidenceError(f"{loc}: {e}") from e


def load_rows(paths: list[str], prefix: str | None) -> dict[Key, dict]:
    rows = {}
    locations = {}
    for fn in paths:
        with Path(fn).open("r", encoding="utf-8-sig") as file:
            for i, line in enumerate(file, 1):
                line = line.strip()
                if not line:
                    continue
                loc = f"{fn}:{i}"
                if prefix is not None:
                    if not line.startswith(prefix):
                        continue
                    line = line[len(prefix):].strip()
                row = validate_row(parse_json(line, loc), loc)
                k = key(row)
                if k in rows:
                    raise EvidenceError(f"duplicate case {describe(k)}: {locations[k]}, {loc}")
                rows[k] = row
                locations[k] = loc
    if not rows:
        raise EvidenceError(f"no rows read (prefix={prefix!r})")
    return rows


def expand_plan(path: str) -> tuple[dict[Key, dict], dict]:
    """Accept an independently authored cases list or compact situation products."""
    doc = parse_json(Path(path).read_text(encoding="utf-8-sig"), path)
    if not isinstance(doc, dict):
        raise EvidenceError("plan must be a JSON object")
    if ("cases" in doc) == ("situations" in doc):
        raise EvidenceError("plan must contain either 'cases' or 'situations' (not both)")
    raw_cases = []
    if "cases" in doc:
        if not isinstance(doc["cases"], list):
            raise EvidenceError("plan.cases must be a list")
        raw_cases = doc["cases"]
    else:
        if not isinstance(doc["situations"], list):
            raise EvidenceError("plan.situations must be a list")
        for i, s in enumerate(doc["situations"], 1):
            loc = f"plan.situations[{i}]"
            if not isinstance(s, dict):
                raise EvidenceError(f"{loc}: must be an object")
            ranks, fits = s.get("ranks"), s.get("fits")
            policies = s.get("policies", doc.get("policies", list(POLICIES)))
            if not isinstance(ranks, dict) or not ranks or not isinstance(fits, dict) or not fits:
                raise EvidenceError(f"{loc}: nonempty ranks and fits maps required")
            if not isinstance(policies, list) or not policies or not all(nonempty(x) for x in policies) or len(set(policies)) != len(policies):
                raise EvidenceError(f"{loc}: nonempty unique policies list required")
            base = {f: s.get(f) for f in SITUATION_FIELDS}
            for f in ("family", "target_models", "model_composition", "expected_projectile_models", *SOURCE_PIN_FIELDS, *BASELINE_PIN_ALIASES):
                if f in s:
                    base[f] = s[f]
            for (band, rank), (fit, gear), policy in itertools.product(ranks.items(), fits.items(), policies):
                if not isinstance(gear, dict):
                    raise EvidenceError(f"{loc}: each fit needs five equipment/path fields")
                raw_cases.append({**base, "band": band, "rank": rank, "fit": fit, "policy": policy,
                                  **{f: gear.get(f) for f in GEAR_FIELDS}})
    plan = {}
    for i, r in enumerate(raw_cases, 1):
        if not isinstance(r, dict):
            raise EvidenceError(f"plan case {i}: expected object")
        r = r.copy()
        validate_key(r, f"plan case {i}")
        validate_controls(r, f"plan case {i}")
        # Manifest selectors may use explicit baseline_* names; normalize them to
        # the same baseline-only contract as the historical unprefixed pins.
        for f, alias in zip(SOURCE_PIN_FIELDS, BASELINE_PIN_ALIASES):
            if alias in r:
                if f in r and r[f] != r[alias]:
                    raise EvidenceError(f"plan case {i}: conflicting source pins {f} and {alias}")
                r[f] = r.pop(alias)
            if f in r and not (integer(r[f], 1) if f == "debit_q" else nonempty(r[f])):
                raise EvidenceError(f"plan case {i}: invalid baseline source pin {f}")
        if "family" in r:
            r["family"] = family_list(r)
        if "target_models" in r:
            r["target_models"] = str_list(r["target_models"], "target_models")
        if "expected_projectile_models" in r:
            r["expected_projectile_models"]=str_list(r["expected_projectile_models"],"expected_projectile_models")
        if "model_composition" in r:
            c=r["model_composition"]
            if not isinstance(c,dict) or not all(nonempty(model) and integer(n) for model,n in c.items()):
                raise EvidenceError(f"plan case {i}: invalid model_composition")
        k = key(r)
        if k in plan:
            raise EvidenceError(f"duplicate planned case {describe(k)}")
        plan[k] = r
    if not plan:
        raise EvidenceError("plan contains no cases")
    controls_consistent(plan,"plan")
    return plan, {"expected_models": str_list(doc.get("expected_models", []), "expected_models"),
                  "expected_families": str_list(doc.get("expected_families", []), "expected_families"),
                  "full_sector_only_models": str_list(doc.get("full_sector_only_models", []), "full_sector_only_models"),
                  "projectile_models":str_list(doc.get("projectile_models",[]),"projectile_models")}


def controls_consistent(rows: dict[Key, dict], name: str) -> None:
    """A rank/fit change cannot be hidden behind a policy label or seed."""
    source = {}
    route_sources = {}
    ranks = {}
    gear = {}
    for k, r in rows.items():
        sit = key(r, SITUATION_FIELDS)
        ss = tuple(json.dumps(r.get(f),sort_keys=True,ensure_ascii=False) for f in SOURCE_FIELDS)
        route_seed=(r["route"],r["mode"],r["seed"])
        full_source=r.get("source_signature")
        if full_source is not None:
            if route_seed in route_sources and route_sources[route_seed] != full_source:
                raise EvidenceError(f"{name}: full manifest signature changed between packets for {describe(route_seed)}")
            route_sources[route_seed]=full_source
        if sit in source and source[sit] != ss:
            raise EvidenceError(f"{name}: source changed inside one situation {describe(sit)}")
        source[sit] = ss
        # For a packet/mode, rank and fitting stay fixed across seeds and other controls.
        rk = (r["route"], r["mode"], r["packet"], r["band"])
        gk = (r["route"], r["mode"], r["packet"], r["fit"])
        g = tuple(r[f] for f in GEAR_FIELDS)
        if rk in ranks and ranks[rk] != r["rank"]:
            raise EvidenceError(f"{name}: rank changed within band {describe(rk)}")
        if gk in gear and gear[gk] != g:
            raise EvidenceError(f"{name}: equipment changed within fit {describe(gk)}")
        ranks[rk], gear[gk] = r["rank"], g
    for route, mode, packet, _ in list(ranks):
        values = [ranks[(route, mode, packet, b)] for b in BANDS if (route, mode, packet, b) in ranks]
        if values != sorted(set(values)):
            raise EvidenceError(f"{name}: bands not strictly increasing for {route}/{mode}/{packet}")


def validate_against(rows: dict[Key, dict], plan: dict[Key, dict] | None, name: str,
                     partial: bool, baseline: bool) -> dict:
    controls_consistent(rows, name)
    missing = set(plan or {}) - rows.keys()
    unexpected = rows.keys() - set(plan or {}) if plan is not None else set()
    if unexpected:
        raise EvidenceError(f"{name}: {len(unexpected)} unexpected case keys, e.g. {describe(sorted(unexpected)[0])}")
    for k, r in rows.items():
        if plan is None:
            continue
        p = plan[k]
        changed = [f for f in CONTROL_FIELDS if p[f] != r[f]]
        if changed:
            raise EvidenceError(f"{name}: plan controls differ {describe(k)}: {changed}")
        if baseline:
            drift = [f for f in SOURCE_PIN_FIELDS if f in p and p[f] != r.get(f)]
            if drift:
                raise EvidenceError(f"{name}: baseline source pin differs {describe(k)}: {drift}")
        # Family is a plan label, not a result inferred from the pilot.
        if "expected_projectile_models" in p:
            if "expected_projectile_models" in r and p["expected_projectile_models"]!=r["expected_projectile_models"]:
                raise EvidenceError(f"{name}: planned projectile roles differ {describe(k)}")
            r.setdefault("expected_projectile_models",p["expected_projectile_models"])
        if "family" in p:
            if "family" in r and p["family"] != r["family"]:
                raise EvidenceError(f"{name}: planned tactical family differs {describe(k)}")
            r.setdefault("family", p["family"])
    errors = [{"key": list(k), "error": r["error"]} for k, r in sorted(rows.items()) if r["error"]]
    if not partial:
        if plan is None:
            raise EvidenceError("full claims require independent --plan; use --partial for exploratory smoke")
        if missing:
            raise EvidenceError(f"{name}: missing {len(missing)} planned keys, e.g. {describe(sorted(missing)[0])}")
        if errors:
            raise EvidenceError(f"{name}: {len(errors)} simulation errors; first {errors[0]}")
    return {"planned": len(plan) if plan is not None else None, "rows": len(rows),
            "valid": len(rows) - len(errors), "missing": len(missing), "errors": errors,
            "missing_examples": [list(x) for x in sorted(missing)[:20]],
            "complete": bool(plan is not None and not missing and not errors)}


def med(vals: Iterable[float]) -> float | None:
    a = list(vals)
    return statistics.median(a) if a else None


def ratio(a, b):
    return a / b if b else None


def metrics(rows: list[dict]) -> dict:
    clear = [r for r in rows if r["clear"]]
    loss = [r for r in rows if not r["alive"]]
    n = len(rows)
    def m(f, seq=rows):
        return med(r[f] for r in seq if r.get(f) is not None)
    return {
        "n": n, "clear": len(clear), "loss": len(loss), "unfinished": n - len(clear) - len(loss),
        "clear_rate": ratio(len(clear), n),
        "median_clear_seconds": m("seconds", clear),
        "median_elapsed_seconds": m("seconds"),
        "median_run_first_damage_kill": m("first_damage_kill_median"),
        "kill_median_sample_n": sum(r["first_damage_kill_median"] is not None for r in rows),
        "median_kills": m("kills"), "median_exits": m("exits"),
        "median_bolt_commits": m("bolt_commits"),
        "median_bolt_commit_rate": med(r["bolt_commits"]/r["seconds"] for r in rows if r["seconds"] > 0),
        "median_peak_bolts": m("peak_bolts"),
        "median_bolt_occupancy_seconds": m("bolt_occupancy_seconds"),
        "median_contacts": m("unshielded_contacts"), "median_clear_contacts": m("unshielded_contacts", clear),
        "median_shields_spent": m("shields_spent"), "median_end_tier": m("end_tier"),
        "median_secondary_spent": m("secondary_spent"),
        "capsules_collected": sum(r["capsules_collected"] for r in rows if "capsules_collected" in r) if any("capsules_collected" in r for r in rows) else None,
        "median_primary_fire_seconds":m("primary_fire_seconds"),
        "median_primary_volley_events":m("primary_volley_events"),
        "median_primary_damage_events":m("primary_projectile_damage_events"),
        "median_accepted_enemy_hit_events":m("accepted_enemy_hit_events"),
        "median_beam_lock_seconds":m("beam_lock_seconds"),
        "median_damage_events_per_volley":med(r["primary_projectile_damage_events"]/r["primary_volley_events"]
                for r in rows if "primary_projectile_damage_events" in r and r.get("primary_volley_events",0)>0),
        "damage_per_volley_sample_n":sum("primary_projectile_damage_events" in r and r.get("primary_volley_events",0)>0 for r in rows),
        "optional_metric_sample_n":{f:sum(f in r for r in rows) for f in ("secondary_spent","capsules_collected",
            "primary_fire_seconds","primary_volley_events","primary_projectile_damage_events","accepted_enemy_hit_events","beam_lock_seconds")},
        "pickup_offered": sum(r["pickup_offered"] for r in rows),
        "pickup_collected": sum(r["pickup_collected"] for r in rows),
        "warning_count": sum(r["warning_count"] for r in rows),
        "observed_safe_rail_ticks": sum(r["observed_safe_rail_ticks"] for r in rows),
        "rail_contact_ticks": sum(r["rail_contact_ticks"] for r in rows),
    }


def grouped(rows, fields):
    out = collections.defaultdict(list)
    for r in rows:
        out[key(r, fields)].append(r)
    return out


def group_table(rows, fields):
    return [{"group": dict(zip(fields, k)), **metrics(v)}
            for k, v in sorted(grouped(rows, fields).items())]


def situation_coverage(rows, plan, metadata, key_space):
    planned_sits = grouped(list(plan.values()) if plan else [], SITUATION_FIELDS)
    actual_sits = grouped(rows, SITUATION_FIELDS)
    planned_model_ids = set()
    planned_families = set()
    for r in (plan or {}).values():
        planned_model_ids.update(r.get("target_models", []))
        planned_families.update(family_list(r))
    observed = collections.Counter()
    seen_runs = collections.Counter()
    attacked = collections.Counter()
    attacked_runs = collections.Counter()
    explicit_zero_runs = collections.Counter()
    aligned_runs = collections.Counter()
    plan_targets_not_seen = []
    held_opportunity_runs=collections.Counter()
    held_opportunity_situations=collections.defaultdict(set)
    held_opportunity_counts=collections.Counter()
    source_actions=collections.Counter()
    source_kinds=collections.Counter()
    planned_projectiles=set(metadata.get("projectile_models",[]))
    for p in (plan or {}).values():planned_projectiles.update(p.get("expected_projectile_models",[]))
    for r in rows:
        source_actions.update(r.get("source_action_counts",{}))
        source_kinds.update(r.get("source_kind_counts",{}))
        planned_projectiles.update(r.get("expected_projectile_models",[]))
        if r.get("observation_hold_ticks",0)>0:
            for model,n in r.get("model_attack_opportunity_counts",{}).items():
                if n>0 and r["model_seen_counts"].get(model,0)>0:
                    held_opportunity_runs[model]+=1
                    held_opportunity_counts[model]+=n
                    held_opportunity_situations[model].add(key(r,SITUATION_FIELDS))
        observed.update(r["model_seen_counts"])
        for m, n in r["model_seen_counts"].items():
            if n:
                seen_runs[m] += 1
                if m in r["enemy_attack_counts"]:
                    aligned_runs[m] += 1
                    if r["enemy_attack_counts"][m] == 0:
                        explicit_zero_runs[m] += 1
        attacked.update(r["enemy_attack_counts"])
        for m, n in r["enemy_attack_counts"].items():
            if n:
                attacked_runs[m] += 1
    family_rows = collections.defaultdict(list)
    for r in rows:
        for f in family_list(r):
            family_rows[f].append(r)
    for sit, cases in sorted(actual_sits.items()):
        targets = set().union(*(set(x.get("target_models", [])) for x in planned_sits.get(sit, cases)))
        seen = {m for r in cases for m, n in r["model_seen_counts"].items() if n}
        if targets - seen:
            plan_targets_not_seen.append({"situation": list(sit), "not_observed": sorted(targets - seen)})
    identical_fit_labels=[]
    for sit,cases in sorted(actual_sits.items()):
        fits={r["fit"]:tuple(r[f] for f in GEAR_FIELDS) for r in cases}
        if "A" in fits and "B" in fits and fits["A"]==fits["B"]:
            identical_fit_labels.append(list(sit))
    duplicates = collections.defaultdict(list)
    for sit, cases in actual_sits.items():
        r = cases[0]
        if "packet_signature" in r:
            sig = ("packet_signature", r["packet_signature"], r["debit_q"])
        else:
            sig = ("manifest+packet", r["source_signature"], r["packet"], r["variant"], r["debit_q"])
        duplicates[sig].append(sit)
    dupe_groups = [{"basis": k[0], "fingerprint": list(k[1:]), "situations": [list(s) for s in sorted(v)]}
                   for k, v in sorted(duplicates.items()) if len(v) > 1]
    # Potentially redundant tactical labels: same family + model presence/actor counts.
    # This is deliberately not geometry equivalence or a reason to drop a scenario.
    structural=collections.defaultdict(list)
    mode_variants=collections.defaultdict(dict)
    for sit, cases in actual_sits.items():
        r=cases[0]
        planned_ref=planned_sits.get(sit, cases)[0]
        models=r.get("model_composition") or planned_ref.get("model_composition")
        targets=r.get("target_models") or planned_ref.get("target_models") or []
        fam=tuple(family_list(r) or family_list(planned_ref))
        if fam and (models or targets):
            composition=("counts",tuple(sorted(models.items()))) if models else ("presence",tuple(sorted(targets)))
            structural[(fam, composition)].append(sit)
        mv_key=(r["route"],r["packet"],r["seed"])
        mode_variants[mv_key][r["mode"]]={"variant":r["variant"],"source_signature":r["source_signature"],
            "packet_signature":r.get("packet_signature"),"debit_q":r["debit_q"]}
    structural_clusters=[{"families":list(k[0]),"composition_basis":k[1][0],
        "model_composition":[list(x) if isinstance(x,tuple) else x for x in k[1][1]],
        "situations":[list(sit) for sit in sorted(v)]}
        for k,v in sorted(structural.items()) if len(v)>1]
    expected_models = set(metadata.get("expected_models", []))
    full_sector_only=set(metadata.get("full_sector_only_models",[]))
    expected_families = set(metadata.get("expected_families", []))
    model_rows = []
    for m in sorted(set(observed) | expected_models | planned_model_ids | planned_projectiles):
        n = seen_runs[m]
        # Unknown/source keyspaces cannot interpret absent keys as zero model attacks.
        known_n = n if key_space == "model" else aligned_runs[m] if key_space == "unknown" else 0
        count = attacked[m] if key_space == "model" or (key_space == "unknown" and aligned_runs[m]) else None
        m_row = {"model": m, "visible_instances": observed[m], "seen_runs": n,
                 "model_attack_count": count,
                 "attack_runs": attacked_runs[m] if count is not None else None,
                 "attack_aligned_seen_runs": known_n, "explicit_zero_seen_runs": explicit_zero_runs[m],
                 "planned_target": m in planned_model_ids, "expected": m in expected_models,
                 "declared_projectile_model":m in planned_projectiles,
                 "held_opportunity_runs":held_opportunity_runs[m],
                 "held_opportunity_situations":len(held_opportunity_situations[m]),
                 "held_opportunity_counts":held_opportunity_counts[m],
                 "observed_modes":sorted({r["mode"] for r in rows if r["model_seen_counts"].get(m,0)>0}),
                 "observed_sectors":sorted({r["route"] for r in rows if r["model_seen_counts"].get(m,0)>0}),
                 "planned_target_modes":sorted({r["mode"] for r in (plan or {}).values() if m in r.get("target_models",[])})}
        model_rows.append(m_row)
    coverage = {
        "planned_situations": len(planned_sits) if plan is not None else None,
        "observed_situations": len(actual_sits),
        "expected_model_count": len(expected_models) if expected_models else None,
        "planned_target_models": sorted(planned_model_ids),
        "observed_models": sorted(m for m, n in observed.items() if n),
        "expected_models_not_planned": sorted(expected_models - planned_model_ids),
        "full_sector_only_models_declared": sorted(full_sector_only),
        "other_expected_models_not_planned": sorted(expected_models - planned_model_ids - full_sector_only),
        "potential_structural_duplicate_clusters":structural_clusters,
        "mode_source_variation":[{"route":k[0],"packet":k[1],"seed":k[2],"modes":v}
            for k,v in sorted(mode_variants.items()) if len(v)>1],
        "expected_models_not_observed": sorted(expected_models - {m for m,n in observed.items() if n}),
        "expected_families_not_planned": sorted(expected_families - planned_families),
        "expected_families_not_observed": sorted(expected_families - family_rows.keys()),
        "model_rows": model_rows, "attack_key_space": key_space,
        "projectile_models_declared":sorted(planned_projectiles),
        "situations":[{"situation":list(sit),"source_signature":rr[0]["source_signature"],
            "packet_signature":rr[0].get("packet_signature"),"variant":rr[0]["variant"],
            "debit_q":rr[0]["debit_q"],"family":family_list(rr[0]),
            "target_models":rr[0].get("target_models",[]),
            "planned_targets":sorted(set().union(*(set(p.get("target_models",[])) for p in planned_sits.get(sit,[])))),
            "actually_seen_models":sorted({m for r in rr for m,n in r["model_seen_counts"].items() if n}),
            "runs":len(rr),"clears":sum(r["clear"] for r in rr)}
            for sit,rr in sorted(actual_sits.items())],
        "family_mode_coverage":[{"family":f,"mode":mode,
            "planned_situations":len({key(r,SITUATION_FIELDS) for r in (plan or {}).values()
                                      if f in family_list(r) and r["mode"]==mode}) if plan is not None else None,
            "observed_situations":len({key(r,SITUATION_FIELDS) for r in family_rows.get(f,[]) if r["mode"]==mode})}
            for f in sorted(set(family_rows)|planned_families|expected_families) for mode in MODES],
        "projectile_commit_evidence_gaps":[m for m in model_rows if m["declared_projectile_model"]
                and m["seen_runs"]>0 and m["model_attack_count"]==0 and m["attack_aligned_seen_runs"]>0],
        "source_action_counts":dict(sorted(source_actions.items())),"source_action_metadata_cases":sum("source_action_counts" in r for r in rows),
        "source_kind_counts":dict(sorted(source_kinds.items())),"source_kind_metadata_cases":sum("source_kind_counts" in r for r in rows),
        "attack_ids": [{"id": a, "count": n, "runs": attacked_runs[a]} for a,n in sorted(attacked.items())],
        "target_model_gaps": plan_targets_not_seen,
        "duplicate_situations": dupe_groups,
        "identical_A_B_fit_situations":identical_fit_labels,
        "policy_fallbacks": [{"policy":p,"cases":len(rr),
                              "fallback_cases":sum(bool(r.get("policy_fallback",False)) for r in rr),
                              "fallback_metadata_cases":sum("policy_fallback" in r for r in rr),
                              "effective_policy_counts":dict(collections.Counter(r.get("effective_policy","unreported") for r in rr))}
                             for p,rr in sorted(collections.defaultdict(list, {
                                 p:[r for r in rows if r["policy"]==p] for p in POLICIES
                             }).items())],
        "family_metrics": [{"family": f, "situations": len({key(r,SITUATION_FIELDS) for r in rr}), **metrics(rr)}
                           for f,rr in sorted(family_rows.items())],
        "mode_route_coverage": [{"route": route, "mode": mode,
                                 "situations": sum(k[:2]==(route,mode) for k in actual_sits),
                                 "planned_situations": sum(k[:2]==(route,mode) for k in planned_sits) if plan is not None else None}
                                for route in ROUTES for mode in MODES]
    }
    return coverage


def pair_group(rows, fields, option):
    bucket = collections.defaultdict(dict)
    for r in rows:
        k = key(r, fields)
        label = r[option]
        if label in bucket[k]:
            raise EvidenceError(f"ambiguous {option} pairing for {describe(k)}")
        bucket[k][label] = r
    return bucket


def paired_stats(pairs, left_label="A", right_label="B"):
    """Right-minus-left differences; elapsed comparison only where both clear."""
    both = [(a,b) for a,b in pairs if a["clear"] and b["clear"]]
    delta = [b["seconds"]/a["seconds"]-1 for a,b in both if a["seconds"] > 0]
    return {
        "n": len(pairs),
        f"{left_label}_clear": sum(a["clear"] for a,b in pairs),
        f"{right_label}_clear": sum(b["clear"] for a,b in pairs),
        f"{left_label}_only_clear": sum(a["clear"] and not b["clear"] for a,b in pairs),
        f"{right_label}_only_clear": sum(b["clear"] and not a["clear"] for a,b in pairs),
        "both_clear": len(both),
        "median_clear_seconds_delta_right_minus_left": med(b["seconds"]-a["seconds"] for a,b in both),
        "median_clear_time_fraction_right_vs_left": med(delta),
        "median_clear_contacts_delta_right_minus_left": med(b["unshielded_contacts"]-a["unshielded_contacts"] for a,b in both),
        "both_clear_right_faster_fraction": ratio(sum(b["seconds"] < a["seconds"] for a,b in both), len(both)),
        "median_all_contacts_delta_right_minus_left": med(b["unshielded_contacts"]-a["unshielded_contacts"] for a,b in pairs),
        "median_all_bolt_rate_delta_right_minus_left": med(b["bolt_commits"]/b["seconds"]-a["bolt_commits"]/a["seconds"] for a,b in pairs),
        "median_all_end_tier_delta_right_minus_left": med(b["end_tier"]-a["end_tier"] for a,b in pairs),
        "median_all_shields_spent_delta_right_minus_left": med(b["shields_spent"]-a["shields_spent"] for a,b in pairs),
        "median_all_pickups_collected_delta_right_minus_left": med(b["pickup_collected"]-a["pickup_collected"] for a,b in pairs),
        "median_all_secondary_spent_delta_right_minus_left": med(b["secondary_spent"]-a["secondary_spent"] for a,b in pairs if "secondary_spent" in a and "secondary_spent" in b),
        "median_all_capsules_collected_delta_right_minus_left": med(b["capsules_collected"]-a["capsules_collected"] for a,b in pairs if "capsules_collected" in a and "capsules_collected" in b),
        **{f"median_all_{f}_delta_right_minus_left":med(b[f]-a[f] for a,b in pairs if f in a and f in b)
           for f in ("primary_fire_seconds","primary_volley_events","primary_projectile_damage_events","accepted_enemy_hit_events","beam_lock_seconds")},
    }


def comparison_flags(rows, coverage):
    flags = []
    focus = [r for r in rows if r["policy"] != "center"]
    expected = [r for r in focus if r["band"] == "expected"]
    packet_groups = grouped(expected, ("route","mode","packet"))
    packet_m = {k:metrics(v) for k,v in packet_groups.items()}
    for k, info in sorted(packet_m.items()):
        if info["n"] < THRESHOLDS["spike_min_expected_targeted_n"]:
            continue
        reason = []
        if info["clear_rate"] < THRESHOLDS["spike_clear_rate_max"]:
            reason.append("expected-rank targeted clear rate below 80%")
        if info["median_contacts"] is not None and info["median_contacts"] >= THRESHOLDS["spike_contact_median_min"]:
            reason.append("median unshielded contacts at least two")
        peers = [(p,x) for p,x in packet_m.items() if p[:2]==k[:2] and p!=k
                 and x["n"] >= THRESHOLDS["spike_min_expected_targeted_n"]]
        peers_cmp = []
        for p, x in peers:
            gap = x["clear_rate"] - info["clear_rate"]
            ratio_t = ratio(info["median_clear_seconds"], x["median_clear_seconds"]) if info["median_clear_seconds"] is not None else None
            if gap >= THRESHOLDS["spike_peer_clear_gap"] or (ratio_t is not None and ratio_t >= THRESHOLDS["spike_peer_median_clear_time_ratio"]):
                peers_cmp.append({"packet": p[2], "n":x["n"], "clear":x["clear"], "median_clear_seconds":x["median_clear_seconds"],
                                  "clear_rate_gap": gap, "median_clear_time_ratio": ratio_t,
                                  "median_debit_q": med(r["debit_q"] for r in packet_groups[p])})
        if peers_cmp:
            reason.append("peer packet comparison is an outlier (different tactical source/cost; not a controlled comparison)")
        if reason:
            flags.append({"kind":"pressure_review","route":k[0],"mode":k[1],"packet":k[2],
                          "reasons":reason,"metrics":info,"median_debit_q":med(r["debit_q"] for r in packet_groups[k]),
                          "peer_comparisons":peers_cmp})
    pairs_fit = collections.defaultdict(list)
    for cell, variants in pair_group(focus, tuple(f for f in KEY_FIELDS if f!="fit"), "fit").items():
        if "A" in variants and "B" in variants:
            a,b = variants["A"], variants["B"]
            if all(a[f]==b[f] for f in GEAR_FIELDS): continue
            # Keep each distinct loadout comparison separate.
            pk = (a["route"], a["mode"], a["packet"], tuple(a[f] for f in GEAR_FIELDS), tuple(b[f] for f in GEAR_FIELDS))
            pairs_fit[pk].append((a,b))
    fit_results = []
    for k,p in sorted(pairs_fit.items()):
        st = paired_stats(p)
        n=st["n"]
        both=[(a,b) for a,b in p if a["clear"] and b["clear"]]
        d = st["A_only_clear"]-st["B_only_clear"]
        def wins(a,b):
            return ((a["seconds"] <= b["seconds"]*(1-THRESHOLDS["fit_faster_fraction"]) and a["unshielded_contacts"] <= b["unshielded_contacts"])
                    or (a["unshielded_contacts"] < b["unshielded_contacts"] and a["seconds"] <= b["seconds"]*(1+THRESHOLDS["fit_contact_gain_max_time_cost"])))
        wa=sum(wins(a,b) for a,b in both)
        wb=sum(wins(b,a) for a,b in both)
        result={"route":k[0],"mode":k[1],"packet":k[2],"A":dict(zip(GEAR_FIELDS,k[3])),"B":dict(zip(GEAR_FIELDS,k[4])),
                **st,"A_measured_wins":wa,"B_measured_wins":wb}
        fit_results.append(result)
        winner=None
        if n>=THRESHOLDS["fit_min_targeted_pairs"]:
            if abs(d)>=THRESHOLDS["fit_min_clear_discordance_advantage"]:
                winner="A" if d>0 else "B"
            elif len(both)>=THRESHOLDS["fit_min_common_clear_pairs"]:
                if d>=0 and wa/len(both)>=THRESHOLDS["fit_min_directional_fraction"] and wa>wb:
                    winner="A"
                elif d<=0 and wb/len(both)>=THRESHOLDS["fit_min_directional_fraction"] and wb>wa:
                    winner="B"
        if winner:
            flags.append({"kind":"fitting_review","winner":winner,**result,
                          "reason":"Whole-fitting paired advantage; cannot attribute to a single module or generalize across models."})
    tier_pairs=collections.defaultdict(list)
    for cell, variants in pair_group(focus,tuple(f for f in KEY_FIELDS if f!="band"),"band").items():
        for lo,hi in zip(BANDS,BANDS[1:]):
            if lo in variants and hi in variants:
                a,b=variants[lo],variants[hi]
                if a["rank"] >= b["rank"] or any(a[f]!=b[f] for f in GEAR_FIELDS): continue
                pk=(a["route"],a["mode"],a["packet"],lo,hi,a["rank"],b["rank"])
                tier_pairs[pk].append((a,b))
    tiers=[]
    for k,p in sorted(tier_pairs.items()):
        st=paired_stats(p,"lower","higher")
        datum={"route":k[0],"mode":k[1],"packet":k[2],"lower_band":k[3],"higher_band":k[4],
               "lower_rank":k[5],"higher_rank":k[6],**st}
        tiers.append(datum)
        frac=st["median_clear_time_fraction_right_vs_left"]
        contact=st["median_clear_contacts_delta_right_minus_left"]
        if (st["n"]>=THRESHOLDS["tier_min_targeted_pairs"] and st["both_clear"]>=THRESHOLDS["tier_min_common_clear_pairs"]
                and st["higher_clear"]<=st["lower_clear"] and frac is not None and frac > -THRESHOLDS["tier_min_median_time_improvement"]
                and contact is not None and contact>=0):
            flags.append({"kind":"tier_review",**datum,
                          "reason":"Higher starting band did not improve measured clear/time/contact endpoints; minimum clocks, roles, pickups and trade-offs may explain this. Not proof of a defective rung."})
    for m in coverage["model_rows"]:
        if (coverage["attack_key_space"]=="model" and m["declared_projectile_model"] and m["held_opportunity_situations"]>=THRESHOLDS["no_attack_min_held_situations"]
                and m["held_opportunity_runs"]>=THRESHOLDS["no_attack_min_held_situations"]
                and m["attack_aligned_seen_runs"] >= m["held_opportunity_runs"] and m["model_attack_count"]==0):
            flags.append({"kind":"attack_demonstration_review",**m,"reason":"Declared projectile model had actual model-specific visible opportunities during deliberately preserved observation windows in distinct situations, yet no attributable physical bolt commit was observed. Investigate actual source/state; not automatic defect."})
    return flags, fit_results, tiers

def prioritize(flags):
    out=[]
    sorters={
        "pressure_review":lambda f:(f["metrics"]["clear_rate"],-(f["metrics"]["median_contacts"] or 0),-f["metrics"]["n"]),
        "fitting_review":lambda f:(-abs(f["A_only_clear"]-f["B_only_clear"]),-max(f["A_measured_wins"],f["B_measured_wins"]),-f["n"]),
        "tier_review":lambda f:(f["higher_clear"]-f["lower_clear"],-(f["median_clear_time_fraction_right_vs_left"] or 0),-f["n"]),
        "attack_demonstration_review":lambda f:-f["attack_aligned_seen_runs"],
    }
    for k,sorter in sorters.items():
        subset=[f for f in flags if f["kind"]==k]
        out.extend(sorted(subset,key=sorter)[:5])
    return out


def analyse(rows, plan, metadata, key_space):
    valid=[r for r in rows.values() if not r["error"]]
    cov=situation_coverage(valid,plan,metadata,key_space)
    flags, fits, tiers = comparison_flags(valid,cov)
    return {
        "overall": metrics(valid),
        "targeted": metrics([r for r in valid if r["policy"]!="center"]),
        "center": metrics([r for r in valid if r["policy"]=="center"]),
        "coverage":cov,
        "groups": {
            "sector_mode":group_table(valid,("route","mode")),
            "mode":group_table(valid,("mode",)),
            "tier_band":group_table(valid,("band",)),
            "primary_band":group_table(valid,("primary","band")),
            "primary_packet_rank":group_table(valid,("route","mode","packet","primary","rank")),
            "policy":group_table(valid,("policy",)),
            "sector_mode_band":group_table(valid,("route","mode","band")),
            "fit":group_table(valid,("route","mode","packet","fit")),
            "packet":group_table(valid,("route","mode","packet")),
            "model_target_families":cov["family_metrics"]
        },
        "paired_fit":fits,"paired_tier":tiers,
        "review_flags": flags, "top_review_candidates":prioritize(flags)
    }


def match_cycles(base,post,partial):
    only_base = base.keys()-post.keys();only_post=post.keys()-base.keys()
    if not partial and (only_base or only_post):
        raise EvidenceError(f"cycle mismatch: {len(only_base)} baseline-only, {len(only_post)} post-only")
    pairs=[]
    changes=collections.defaultdict(dict)
    policy_changes=[]
    for k in sorted(base.keys()&post.keys()):
        a,b=base[k],post[k]
        changed=[f for f in CONTROL_FIELDS if a[f]!=b[f]]
        if a.get("observation_hold_ticks",0)!=b.get("observation_hold_ticks",0):
            changed.append("observation_hold_ticks")
        if changed:
            raise EvidenceError(f"untracked control change {describe(k)}: {changed}")
        sit=key(a,SITUATION_FIELDS)
        # Compare actual source identities, not assumptions from numeric seed.
        for f in SOURCE_FIELDS:
            if a.get(f)!=b.get(f):
                item={"before":a.get(f),"after":b.get(f)}
                if f in changes[sit] and changes[sit][f]!=item:
                    raise EvidenceError(f"inconsistent source disclosure {describe(sit)} field {f}")
                changes[sit][f]=item
        if not a["error"] and not b["error"]:
            pairs.append((a,b))
            pf={f:{"before":a.get(f),"after":b.get(f)} for f in ("policy_fallback","effective_policy") if a.get(f)!=b.get(f)}
            if pf:policy_changes.append({"key":list(k),"changes":pf})
    targeted=[(a,b) for a,b in pairs if a["policy"]!="center"]
    static=[(a,b) for a,b in pairs if a["policy"]=="center"]
    def collect(pairs, fields):
        d=collections.defaultdict(list)
        for a,b in pairs: d[key(a, fields)].append((a,b))
        return [{"group":dict(zip(fields,k)),**paired_stats(p,"baseline","post")} for k,p in sorted(d.items())]
    unchanged=[(a,b) for a,b in pairs if key(a,SITUATION_FIELDS) not in changes]
    changed=[(a,b) for a,b in pairs if key(a,SITUATION_FIELDS) in changes]
    return {
        "matched_valid":len(pairs), "baseline_only":len(only_base), "post_only":len(only_post),
        "overall":paired_stats(pairs,"baseline","post"),
        "targeted":paired_stats(targeted,"baseline","post"),
        "center":paired_stats(static,"baseline","post"),
        "source_changed_situations":len(changes),
        "policy_semantic_changes":len(policy_changes),
        "policy_semantic_change_examples":policy_changes[:50],
        "source_changes":[{"situation":list(s),"changes":v} for s,v in sorted(changes.items()) if v],
        # The defaultdict only has keys actually changed, because membership checked within change branch.
        "unchanged_source_pairs":paired_stats(unchanged, "baseline","post"),
        "changed_source_pairs":paired_stats(changed,"baseline","post"),
        "per_sector_mode":collect(pairs,("route","mode")),
        "per_sector_mode_packet_targeted":collect(targeted,("route","mode","packet")),
        "per_rank":collect(pairs,("band",)), "per_policy":collect(pairs,("policy",)),
    }


def fmt(v, digits=2):
    if v is None:return "—"
    if type(v) is float:return f"{v:.{digits}f}"
    return str(v)


def esc(v): return str(v).replace("|","\\|").replace("\n"," ")


def table(headers, rows):
    return "\n".join(["| "+" | ".join(map(esc,headers))+" |",
                       "| "+" | ".join(["---"]*len(headers))+" |",
                       *["| "+" | ".join(map(esc,r))+" |" for r in rows]])


def metric_line(m):
    return [m["n"],f'{m["clear"]}/{m["n"]}',m["loss"],m["unfinished"],
            fmt(m["median_clear_seconds"]),fmt(m["median_contacts"]),
            fmt(m["median_run_first_damage_kill"]),fmt(m["median_bolt_commit_rate"]),
            fmt(m["median_peak_bolts"]),fmt(m["median_bolt_occupancy_seconds"]),
            fmt(m["median_shields_spent"]), f'{m["pickup_collected"]}/{m["pickup_offered"]}', fmt(m["median_secondary_spent"]),fmt(m["capsules_collected"])]


METRIC_HEADERS=["Cases","Clear","Loss","Unfinished","Median clear s","Med contacts","Med kill s*","Med commits/s","Med peak bolts","Med occupancy s","Med shields","Pickups got/offered","Med secondary spent","Capsules"]


def markdown_cycle(name, a, guard, out):
    out.extend([f"## {name} cycle", "",
                f"- Rows: **{guard['rows']}**; valid: **{guard['valid']}**; planned: {fmt(guard['planned'])}; missing: {guard['missing']}; harness errors: {len(guard['errors'])}.",
                f"- Distinct selected situations: **{a['coverage']['observed_situations']}**; observed enemy model IDs: **{len(a['coverage']['observed_models'])}**; planned focus models: {len(a['coverage']['planned_target_models'])}.",
                "",table(["Policy aggregate",*METRIC_HEADERS],[(label,*metric_line(a[label])) for label in ("overall","targeted","center")]),"",
                "### Sector and mode context", "",
                table(["Sector","Mode",*METRIC_HEADERS],[(x["group"]["route"],x["group"]["mode"],*metric_line(x)) for x in a["groups"]["sector_mode"]]),""])
    for section,title,fields in (("tier_band","Rank band",("band",)),("policy","Target policy",("policy",)),
                                 ("packet","Packet",("route","mode","packet")),("fit","Fitting",("route","mode","packet","fit"))):
        rr=a["groups"][section]
        out.extend([f"### {title} summaries","",table([*fields,*METRIC_HEADERS],[( *(x["group"][f] for f in fields),*metric_line(x)) for x in rr]),""])
    out.extend(["### Primary emission and accepted-hit context","",
                "Descriptive by primary and rank band across sampled sources/policies (not a controlled weapon-only comparison). Damage events per volley is not a hit probability: a volley can hit several actors or create follow-up damage; beam families have separate lock evidence. Rates are conditioned on actual emitted work, not nominal damage multipliers.","",
                table(["Primary","Band","Cases","Clear","Med fire s","Med volleys","Med primary damage events","Med accepted enemy hits","Med events/volley","Events/volley rows","Med beam lock s"],
                      [(x["group"]["primary"],x["group"]["band"],x["n"],f'{x["clear"]}/{x["n"]}',fmt(x["median_primary_fire_seconds"]),
                        fmt(x["median_primary_volley_events"]),fmt(x["median_primary_damage_events"]),fmt(x["median_accepted_enemy_hit_events"]),
                        fmt(x["median_damage_events_per_volley"]),x["damage_per_volley_sample_n"],fmt(x["median_beam_lock_seconds"]))
                       for x in a["groups"]["primary_band"]]),""])
    c=a["coverage"]
    out.extend(["### Tactical family, model and source coverage","",
                table(["Family","Situations",*METRIC_HEADERS],[(x["family"],x["situations"],*metric_line(x)) for x in c["family_metrics"]]) if c["family_metrics"] else "No tactical-family labels supplied.","",
                f"- Expected models not planned: {', '.join(c['expected_models_not_planned']) or 'none declared/missing'}.",
                f"- Expected models not actually observed: {', '.join(c['expected_models_not_observed']) or 'none declared/missing'}.",
                f"- Expected tactical families not planned: {', '.join(c['expected_families_not_planned']) or 'none declared/missing'}.",
                f"- Expected tactical families not observed: {', '.join(c['expected_families_not_observed']) or 'none declared/missing'}.",
                f"- Source-identical situation groups: {len(c['duplicate_situations'])}; packet-level signature used when provided, otherwise exact full-manifest signature + packet + variant + q only. Distinct seeds alone do not guarantee distinct scenarios.",
                f"- Identical A/B fitting situations: {len(c['identical_A_B_fit_situations'])}; not treated as distinct equipment comparisons.",
                f"- Actual model target gaps in {len(c['target_model_gaps'])} observed situations (details in machine JSON).",
                f"- Declared full-sector-only model IDs: {', '.join(c['full_sector_only_models_declared']) or 'none supplied'}. These require separate actual full-sector proof; they are not counted as isolated observations.",
                f"- Potential structural-duplicate clusters: {len(c['potential_structural_duplicate_clusters'])}; same family + authored model composition/presence does not imply equivalent geometry.",
                f"- Same route/packet/numeric seed with multiple mode sources: {len(c['mode_source_variation'])}; this is mode variation disclosure, not an exact cross-mode match.",
                "",
                table(["Policy","Cases","Fallback cases","Fallback metadata provided","Effective policy counts"],[(x["policy"],x["cases"],x["fallback_cases"],x["fallback_metadata_cases"],x["effective_policy_counts"]) for x in c["policy_fallbacks"]]),
                "",
                f"- Physical hostile bolt key namespace: {c['attack_key_space']}. Unknown or source IDs cannot prove model-level bolt absence.",
                f"- Declared projectile models: {', '.join(c['projectile_models_declared']) or 'none supplied'}. Visible declared projectile models with no attributable bolt commit: {len(c['projectile_commit_evidence_gaps'])} (exposure gaps only; actual intentional observation opportunities needed for review). Shield, heal, deploy, tether, rail, demo and other nonprojectile behaviors are not penalized for lack of bolts.",
                f"- Separate actual source-action trace metadata: {c['source_action_metadata_cases']} case rows; counts {c['source_action_counts'] or 'not supplied'}. Pair with independent source audit.",
                f"- Physical source-kind trace metadata: {c['source_kind_metadata_cases']} case rows; counts {c['source_kind_counts'] or 'not supplied'}. Source codes are retained as emitted, not renamed without a verified catalogue.",
                "",
                table(["Model","Visible instances","Seen runs","Physical bolts","Bolt runs","Seen runs with model attribution","Projectile role","Held opportunity situations","Planned target"],[
                    (m["model"],m["visible_instances"],m["seen_runs"],fmt(m["model_attack_count"]),fmt(m["attack_runs"]),m["attack_aligned_seen_runs"],m["declared_projectile_model"],m["held_opportunity_situations"],m["planned_target"]) for m in c["model_rows"]]),
                "",
                "### Warnings and escape-route observations","",
                f"- Warning events: {a['overall']['warning_count']}; observed safe rail ticks: {a['overall']['observed_safe_rail_ticks']}; rail-contact ticks: {a['overall']['rail_contact_ticks']}. These are runtime observations, not proof of a reachable safe lane at every instant. A non-rail warning need not produce rail ticks; a contact can be chosen by the center policy. Pair with the independent source/geometry audit.",
                "",
                "### Review candidates (not automatic balance verdicts)",""])
    flags=a["top_review_candidates"]
    counts=collections.Counter(f["kind"] for f in a["review_flags"])
    if counts:
        out.append("Review flags by type: "+", ".join(f"{k}={v}" for k,v in sorted(counts.items()))+". Showing up to five per category (pressure: lowest clear rate; fitting: most discordant clear wins; tier: largest clear drop; demonstration: most seen runs). See the complete machine report for every flag.")
    if not flags:
        out.append("No candidate passed the stated conservative thresholds in the sampled eligible cells; this is not proof of balance.")
    for f in flags:
        k=f["kind"]
        if k=="pressure_review":
            m=f["metrics"]
            peers="; ".join(f"{p['packet']} {p['clear']}/{p['n']} (q median {fmt(p['median_debit_q'])}, clear time {fmt(p['median_clear_seconds'])}s)" for p in f["peer_comparisons"])
            out.append(f"- **Pressure review: {f['route']}/{f['mode']}/{f['packet']}**: {m['clear']}/{m['n']} clear, median clear {fmt(m['median_clear_seconds'])}s, median contacts {fmt(m['median_contacts'])}, q median {fmt(f['median_debit_q'])}. {'; '.join(f['reasons'])}."+(f" Peers: {peers}." if peers else ""))
        elif k=="fitting_review":
            out.append(f"- **Fitting review: {f['route']}/{f['mode']}/{f['packet']}**: {f['winner']} favored; A {f['A_clear']}/{f['n']}, B {f['B_clear']}/{f['n']}; common clears {f['both_clear']}, measured wins A {f['A_measured_wins']}, B {f['B_measured_wins']}. A={f['A']}, B={f['B']}. Whole-fitting contrast only.")
        elif k=="tier_review":
            out.append(f"- **Tier review: {f['route']}/{f['mode']}/{f['packet']} T{f['lower_rank']}→T{f['higher_rank']}**: lower {f['lower_clear']}/{f['n']}, higher {f['higher_clear']}/{f['n']}; common clears {f['both_clear']}, median higher/lower time change {fmt(f['median_clear_time_fraction_right_vs_left']*100)}%, contact change {fmt(f['median_clear_contacts_delta_right_minus_left'])}. {f['reason']}")
        else:
            out.append(f"- **Attack demonstration review: {f['model']}**: seen in {f['seen_runs']} runs ({f['attack_aligned_seen_runs']} attributable), actual held opportunities in {f['held_opportunity_situations']} distinct situations, no physical bolt commits. {f['reason']}")
    out.extend(["", "All paired fit/tier comparisons and source fingerprints are in the machine-readable report. Review candidates are deliberately not blanket HP/drop/cadence prescriptions.",""])


def render(summary):
    out=["# Encounter matrix — descriptive balance evidence","",
         "**EXPLORATORY/PARTIAL — not a complete planned matrix.**" if summary["partial"] else "**Complete independently planned matrix; human playtest still required.**","",
         "This report compares actual isolated encounter runs. The authored packet and source identity, starting rank, gear/path and policy are experimental controls. Packet duration/contacts cannot stand in for full campaign flow or human enjoyment. Clear-time statistics condition on clears; nonclear/survival results are reported separately. Center-policy defeat is an observed outcome, not a harness error; alive nonclear is unfinished.",
         "", "*Med kill s is the median of run-level first-damage-to-kill medians (only runs with observations), not an enemy-weighted median. Commit rate is physical commits divided by measured elapsed seconds; occupancy is the recorded bolt occupancy metric. Losses can shorten exposure. Contact and other all-run comparisons include this caveat.",""]
    markdown_cycle("Baseline",summary["baseline"],summary["baseline_guard"],out)
    if "post" in summary:
        markdown_cycle("Post-change",summary["post"],summary["post_guard"],out)
        d=summary["matched"]
        out.extend(["## Matched before/after comparison","",
                    f"- Exact matched valid case keys: **{d['matched_valid']}**. Baseline-only: {d['baseline_only']}; post-only: {d['post_only']}.",
                    f"- Changed source identity/variant/debit/packet-signature/target-model situations: **{d['source_changed_situations']}**. These are source interventions, not identical geometry. Mode seed domains are distinct; matching numeric seeds across modes does not establish a matched situation.",
                    f"- Matched valid cases whose effective-policy/fallback labels changed: {d['policy_semantic_changes']}. Same requested policy is not proof of identical tactical behavior when source roles change.",
                    ""])
        def ps(label,m):
            pct=m["median_clear_time_fraction_right_vs_left"]
            return [label,m["n"],m["baseline_clear"],m["post_clear"],m["baseline_only_clear"],m["post_only_clear"],
                    m["both_clear"],fmt(m["median_clear_seconds_delta_right_minus_left"]),
                    fmt(pct*100 if pct is not None else None),fmt(m["median_clear_contacts_delta_right_minus_left"]),
                    fmt(m["median_all_bolt_rate_delta_right_minus_left"]),fmt(m["median_all_end_tier_delta_right_minus_left"])]
        ph=["Pair group","Matched","Before clear","After clear","Before-only clear","After-only clear","Both clear","Med clear Δs","Med clear Δ%","Med clear Δcontacts","Med all Δcommits/s","Med all Δend tier"]
        out.extend([table(ph,[ps(label,d[label]) for label in ("overall","targeted","center","unchanged_source_pairs","changed_source_pairs")]),"",
                    table(ph,[ps(x["group"]["route"]+" / "+x["group"]["mode"],x) for x in d["per_sector_mode"]]),"",
                    "### Source changes disclosed",""])
        for item in d["source_changes"]:
            out.append("- "+describe(item["situation"])+": "+json.dumps(item["changes"],ensure_ascii=False,sort_keys=True))
        if not d["source_changes"]:out.append("No recorded source metadata changed in matched keys; this is not a guarantee of every runtime input being identical.")
        out.append("")
    out.extend(["## Decision rules and limitations","",
                "Thresholds are prespecified descriptive triage; they are not hypothesis tests, dominance proofs, safety proofs or balance targets. No multiple-comparison significance or arbitrary multiplier is asserted. Review concrete replay evidence and preserve existing invariants before changing a source. Fixed weapon ladders are not pure percentage-damage ladders: inspect shot geometry, cadence, hit rate, commitment, pressure, contact, recovery and alternative counterplay together; do not optimize kill time alone. The independent physical source/escape audit, full sector CI and human readability/engagement tests remain separate.","",
                "\x60\x60\x60json",json.dumps(summary["thresholds"],indent=2,sort_keys=True),"\x60\x60\x60",""])
    return "\n".join(out)


def main(argv=None):
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--baseline",nargs="+",required=True,help="JSONL paths (multiple shards accepted)")
    p.add_argument("--post",nargs="+",help="Post-change JSONL paths")
    p.add_argument("--plan",help="Independent exact planned cases/situations JSON; required for a full claim")
    p.add_argument("--partial",action="store_true",help="Explicit exploratory scope; report missing/error rows, never claim complete")
    p.add_argument("--row-prefix",help="If mixed Godot logs, consume only lines starting with this exact prefix")
    p.add_argument("--attack-key-space",choices=("model","source","unknown"),default="unknown",
                   help="model only if enemy_attack_counts uses same identifiers as model_seen_counts")
    p.add_argument("--markdown",required=True)
    p.add_argument("--json",dest="summary_json",required=True)
    args=p.parse_args(argv)
    try:
        plan,metadata=expand_plan(args.plan) if args.plan else (None,{})
        if not args.partial and plan is None:
            raise EvidenceError("independent --plan required for full claim; pass --partial for exploratory evidence")
        baseline=load_rows(args.baseline,args.row_prefix)
        bg=validate_against(baseline,plan,"baseline",args.partial,True)
        summary={"format_version":1,"partial":args.partial,"thresholds":THRESHOLDS,
                 "baseline_guard":bg,"baseline":analyse(baseline,plan,metadata,args.attack_key_space),
                 "plan_path":args.plan,"baseline_paths":args.baseline}
        if args.post:
            post=load_rows(args.post,args.row_prefix)
            summary["post_guard"]=validate_against(post,plan,"post",args.partial,False)
            summary["matched"]=match_cycles(baseline,post,args.partial)
            summary["post"]=analyse(post,plan,metadata,args.attack_key_space)
            summary["post_paths"]=args.post
        # Full success requires all intended cases, not pilot victory.
        Path(args.markdown).write_text(render(summary),encoding="utf-8")
        Path(args.summary_json).write_text(json.dumps(summary,ensure_ascii=False,allow_nan=False,indent=2,sort_keys=True)+"\n",encoding="utf-8")
        print(f"Encounter report valid baseline={bg['valid']} planned={bg['planned']} partial={args.partial}"
              + (f" matched={summary['matched']['matched_valid']}" if args.post else ""))
        return 0
    except (EvidenceError,OSError) as exc:
        print(f"INVALID EVIDENCE: {exc}",file=sys.stderr)
        return 2


if __name__=="__main__":
    raise SystemExit(main())

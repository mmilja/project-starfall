#!/usr/bin/env python3
"""N05 offline conditional recovery model from actual source census.

Usage: python tools/n05_recovery_model.py census.log
No gameplay prediction: every nominated lethal source is assumed reached.
Compare immediate offer resolution with a scenario in which a pending offer
suppresses the next source before resolving; no timing frequency is inferred.
Independent Bernoulli rolls use source-emitted integer basis points.
Fixed contact scenarios are unshielded accepted contacts, not simulated hits.
Boss recovery is omitted. Individual root is a source schedule, not a sampled loot trajectory.
"""
from collections import defaultdict
from pathlib import Path
import argparse
import json
import math

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada")
ROOTS = range(101, 117)
COLLECTION = (50, 75, 100)
CONTACT = ("none", "one_middle", "two_spaced", "two_clustered", "three_early")
ASSUMPTIONS = "all_tokens_eligible_independent_rolls_no_shields_no_boss_recovery"
RESOLUTION = ("immediate", "one_token_pending")
SOURCE_PREFIX = "N05 row "
EPS = 1e-10


def require(condition, reason):
    if not condition:
        raise ValueError(reason)


def source_rows(path):
    rows = {}
    markers = []
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        if line.startswith("N05 complete"):
            markers.append(line)
        if not line.startswith(SOURCE_PREFIX):
            continue
        row = json.loads(line[len(SOURCE_PREFIX):])
        require(row["kind"] == "source", "not a source-only census")
        expected_id = f'source/{row["mode"]}/{row["route"]}/{row["root"]}'
        require(row["id"] == expected_id, "wrong census id")
        key = row["mode"], row["route"], row["root"]
        require(key not in rows, f"duplicate row {key}")
        require(key[0] in MODES and key[1] in ROUTES and key[2] in ROOTS, f"unexpected row {key}")
        expert = key[0] in ("Expert", "Expert Bullet Hell")
        i = ROUTES.index(key[1])
        cap = 30 if expert else 20
        entries = [8, 11, 13, 14, 14, 14] if expert else [3, 6, 8, 8, 9, 9]
        targets = [11, 12, 14, 15, 15, 15] if expert else [8, 8, 9, 9, 10, 10]
        counts = [21, 19, 17, 19, 19, 17] if expert else [19, 17, 15, 17, 17, 15]
        require((row["sector_index"], row["cap"], row["entry"], row["expected_finish"], len(row["tokens"])) ==
                (i, cap, entries[i], targets[i], counts[i]), f"unexpected source envelope {key}")
        require(row["source_signature"] and type(row["total_q"]) is int and row["total_q"] > 0, f"bad source identity {key}")
        require(type(row["base_bp"]) is int and 100 <= row["base_bp"] <= 8500, "bad source base chance")
        ids, actors = set(), set()
        last = (-1, "")
        for t in row["tokens"]:
            token_id, source_id = t["token"], (t["wave"], t["actor"])
            require(token_id not in ids and source_id not in actors and all(source_id), f"duplicate/empty identity {key}")
            ids.add(token_id)
            actors.add(source_id)
            order = (t["q"], token_id)
            require(type(t["q"]) is int and 0 <= t["q"] < row["total_q"] and order >= last, f"bad token order {key}")
            last = order
            require(type(t["expected_centi"]) is int and 100 <= t["expected_centi"] <= targets[i] * 100, f"bad target {key}")
            p = t["chance_bp"]
            require(len(p) == cap and all(type(x) is int and 1 <= x <= 8500 for x in p[:-1]) and p[-1] == 0
                    and all(a >= b for a, b in zip(p, p[1:])), f"bad probability grid {key}")
        rows[key] = row
    expected = {(m, r, s) for m in MODES for r in ROUTES for s in ROOTS}
    require(rows.keys() == expected and markers == [f"N05 complete rows={len(expected)} failures=0"], "incomplete/failed census")
    return rows


def contact_indices(count, scenario):
    if scenario == "none":
        return ()
    if scenario == "one_middle":
        return (count // 2,)
    if scenario == "two_spaced":
        return (count // 3, 2 * count // 3)
    if scenario == "two_clustered":
        return (count // 2, count // 2 + 1)
    if scenario == "three_early":
        return (0, 1, 2)
    raise ValueError("unknown contact scenario")


def check_mass(states):
    require(all(math.isfinite(x) and x >= -EPS for x in states.values()), "invalid probability mass")
    require(abs(sum(states.values()) - 1.0) <= EPS, "probability mass is not conserved")


def step(states, token, cap, collect, hit):
    result = defaultdict(float)
    expected = token["expected_centi"]
    for (rank, dry), mass in states.items():
        rank = max(0, rank - int(hit))
        if rank == 0:
            result[0, 0] += mass
            continue
        below = expected - rank * 100 >= 200
        if not below:
            dry = 0
        if rank == cap:
            result[rank, dry] += mass
            continue
        p = 1.0 if below and dry >= 2 else token["chance_bp"][rank - 1] / 10000.0
        # Both collected and missed offers reset pity in the actual evaluator.
        result[rank + 1, 0] += mass * p * collect
        result[rank, 0] += mass * p * (1.0 - collect)
        result[rank, min(2, dry + 1) if below else 0] += mass * (1.0 - p)
    check_mass(result)
    return result


def route_model(row, incoming, collection, scenario):
    states = defaultdict(float)
    for (rank, _), mass in incoming.items():
        # Dead paths cannot reach the next route. Successful paths use authentic carry floor.
        states[(max(rank, row["entry"]) if rank else 0), 0] += mass
    check_mass(states)
    hits = contact_indices(len(row["tokens"]), scenario)
    for i, t in enumerate(row["tokens"]):
        states = step(states, t, row["cap"], collection / 100, i in hits)
    return states, hits


def route_model_pending(row, incoming, collection, scenario):
    """One subsequent eligible source passes while an offer is still pending.

    Resolve after that source (or after last token at terminal boundary).
    Collection probability includes expiry/miss; this is a sensitivity
    schedule, not a measured pickup lifetime or wave frequency.
    """
    cap = row["cap"]
    collect = collection / 100
    states = defaultdict(float)
    for (rank, _), mass in incoming.items():
        states[(max(rank, row["entry"]) if rank else 0, 0, 0)] += mass
    hits = contact_indices(len(row["tokens"]), scenario)
    for i, t in enumerate(row["tokens"]):
        next_states = defaultdict(float)
        for (rank, dry, pending), mass in states.items():
            rank = max(0, rank - int(i in hits))
            if rank == 0:
                next_states[0, 0, 0] += mass
                continue
            effective = min(cap, rank + pending)
            below = t["expected_centi"] - effective * 100 >= 200
            if not below:
                dry = 0
            if pending:
                # The actual evaluator consumes this nominated source without
                # rolling and the still-live offer may collect or expire.
                next_states[min(cap, rank + 1), dry, 0] += mass * collect
                next_states[rank, dry, 0] += mass * (1.0 - collect)
            elif rank >= cap:
                next_states[rank, dry, 0] += mass
            else:
                p = 1.0 if below and dry >= 2 else t["chance_bp"][rank - 1] / 10000.0
                next_states[rank, 0, 1] += mass * p
                next_states[rank, min(2, dry + 1) if below else 0, 0] += mass * (1.0 - p)
        check_mass(next_states)
        states = next_states
    finished = defaultdict(float)
    for (rank, dry, pending), mass in states.items():
        if pending:
            finished[min(cap, rank + 1), dry] += mass * collect
            finished[rank, dry] += mass * (1.0 - collect)
        else:
            finished[rank, dry] += mass
    check_mass(finished)
    return finished, hits


def summarize(states, target, cap):
    by_rank = defaultdict(float)
    for (rank, _), mass in states.items():
        by_rank[rank] += mass
    check_mass(by_rank)
    alive = sum(m for rank, m in by_rank.items() if rank > 0)
    def quantile(p):
        if alive <= EPS:
            return None
        cumulative = 0.0
        for rank in range(1, cap + 1):
            cumulative += by_rank[rank]
            if cumulative + EPS >= alive * p:
                return rank
        return cap
    return {
        "dead_probability": by_rank[0],
        "alive_probability": alive,
        "mean_alive_rank": sum(rank * m for rank, m in by_rank.items()) / alive if alive > EPS else None,
        "p10_alive_rank": quantile(0.1),
        "p50_alive_rank": quantile(0.5),
        "p90_alive_rank": quantile(0.9),
        "below_expected_given_alive": sum(by_rank[r] for r in range(1, target)) / alive if alive > EPS else None,
        "at_intended_frontier_given_alive": sum(by_rank[r] for r in range(15 if cap==30 else 10, cap+1)) / alive if alive > EPS else None,
        "cap_given_alive": by_rank[cap] / alive if alive > EPS else None,
        "rank_probability": [by_rank[r] for r in range(cap + 1)],
    }


def emit_model(row, states, hits, collection, scenario, scope, resolution):
    result = {
        "id": f'{scope}/{row["mode"]}/{row["route"]}/{row["root"]}/{collection}/{scenario}/{resolution}',
        "kind": "model",
        "scope": scope, "mode": row["mode"], "route": row["route"], "root": row["root"],
        "source_id": row["id"], "source_signature": row["source_signature"],
        "collection_percent": collection, "contact_scenario": scenario, "resolution_policy": resolution,
        "unshielded_contact_before_token": list(hits), "assumptions": ASSUMPTIONS,
        "entry_floor": row["entry"], "cap": row["cap"], "expected_finish": row["expected_finish"],
    }
    result.update(summarize(states, row["expected_finish"], row["cap"]))
    print(SOURCE_PREFIX + json.dumps(result, separators=(",", ":"), allow_nan=False))


def self_test():
    t = {"expected_centi": 500, "chance_bp": [2500] * 9 + [0]}
    forced = step({(2, 2): 1.0}, t, 10, 0.5, False)
    require(forced == {(3, 0): 0.5, (2, 0): 0.5, (2, 2): 0.0}, "pity and missed offer reset")
    fatal = step({(1, 0): 1.0}, t, 10, 1.0, True)
    require(fatal == {(0, 0): 1.0}, "fatal at rank one")
    cap = step({(10, 0): 1.0}, t, 10, 1.0, False)
    require(cap == {(10, 0): 1.0}, "no over-cap gains")
    token={"expected_centi":200,"chance_bp":[10000]*9+[0]}
    row={"entry":2,"cap":10,"tokens":[token,token]}
    lagged,_=route_model_pending(row,{(2,0):1.0},100,"none")
    immediate,_=route_model(row,{(2,0):1.0},100,"none")
    require(lagged[(3,0)]==1.0 and immediate[(4,0)]==1.0, "pending suppresses next token")



def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("census_log")
    args = parser.parse_args()
    self_test()
    rows = source_rows(args.census_log)
    count = 0
    for mode in MODES:
        for root in ROOTS:
            for collection in COLLECTION:
                for scenario in CONTACT:
                    for resolution in RESOLUTION:
                        model = route_model if resolution == "immediate" else route_model_pending
                        # Both isolated authored entry and authentic contiguous carry.
                        previous = {(rows[mode, ROUTES[0], root]["entry"], 0): 1.0}
                        for route in ROUTES:
                            row = rows[mode, route, root]
                            isolated, hits = model(row, {(row["entry"], 0): 1.0}, collection, scenario)
                            emit_model(row, isolated, hits, collection, scenario, "isolated", resolution)
                            previous, hits = model(row, previous, collection, scenario)
                            emit_model(row, previous, hits, collection, scenario, "campaign", resolution)
                            count += 2
    require(count == 2 * len(rows) * len(COLLECTION) * len(CONTACT) * len(RESOLUTION), "incomplete model")
    print(f"N05 complete rows={count} failures=0")


if __name__ == "__main__":
    main()


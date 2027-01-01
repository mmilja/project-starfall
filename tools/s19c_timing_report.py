"""Audit S19c test-only monotonic observations against its actual proof.

No timing threshold and no qualification by timing. The original source
script, native gate markers, and all progression assertions remain
authoritative. Wall time is separate from simulated duration.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import statistics

ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive",
          "event_horizon", "final_armada")
MODES = (("Normal", 1501, (3, 6, 8, 8, 9, 9)),
         ("Expert", 1600, (8, 11, 13, 14, 14, 14)),
         ("Expert Bullet Hell", 1700, (8, 11, 13, 14, 14, 14)),
         ("Bullet Hell", 1800, (3, 6, 8, 8, 9, 9)))
PHASES = ("launch_us", "retry_us", "prep_us", "flight_bank_us", "postflight_us")
KEYS = set(PHASES) | {"mode", "route", "index", "seed", "entry_rank", "end_rank",
                      "seconds", "quiet", "source_q", "settled_q", "total_us"}
MARKERS = (
    r"Q14 actual tuned terminal witnesses=24 failures=0",
    r"Q08 actual Orbital hull witnesses=4 failures=0",
    r"S09d2 actual four-mode rank carry stages=24 links=20 failures=0",
    r"R48b actual four mode source stages=24 bolts=[1-9][0-9]* kinds=[6-8] failures=0",
    r"R38 actual four mode clears=24 max_delta=[0-9.]+ worst_quiet=[0-9.]+ failures=0",
    r"S19c actual four mode strategy clears=24 max_delta=[0-9.]+ worst_quiet=[0-9.]+ failures=0",
)
ROW_MODE = re.compile(r"R38 mode=(Normal|Expert|Expert Bullet Hell|Bullet Hell) route=([a-z_]+) seconds=([0-9.]+) quiet=([0-9.]+)(?: q=([0-9]+))?")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def strict_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, "Duplicate JSON field")
        result[key] = value
    return result


def decode(raw):
    def nonfinite(raw):
        raise ValueError(f"Invalid JSON number: {raw}")
    result = json.loads(raw, object_pairs_hook=strict_object, parse_constant=nonfinite)
    require(isinstance(result, dict), "Timing/flight receipt not an object")
    return result


def proof(text):
    """Match the original S19c gameplay markers and all 24 actual R16 rows."""
    lines = text.splitlines()
    require(not re.search(r"SCRIPT ERROR:|^ERROR:(?! [0-9]+ resources still in use at exit)",
                          text, re.MULTILINE | re.IGNORECASE), "Original source error")
    original, actual, mode_rows, markers = [], [], [], []
    for line in lines:
        if line.startswith("R16 row "):
            require(len(actual) == len(mode_rows), "Original route row out of order")
            actual.append(decode(line[len("R16 row "):]))
            original.append(line)
        elif line.startswith("R38 mode="):
            match = ROW_MODE.fullmatch(line)
            require(match is not None and len(actual) == len(mode_rows) + 1,
                    "Original labeled route row missing or malformed")
            mode_rows.append(match.groups())
            original.append(line)
        elif any(line.startswith(prefix) for prefix in (
                "Q14 actual tuned terminal", "Q08 actual Orbital hull",
                "S09d2 actual four-mode", "R48b actual four mode",
                "R38 actual four mode", "S19c actual four mode")):
            markers.append(line)
            original.append(line)
    require(len(actual) == len(mode_rows) == 24 and len(markers) == len(MARKERS) and
            all(re.fullmatch(pattern, line) for pattern, line in zip(MARKERS, markers)),
            "Incomplete original four-mode proof")
    for mode_idx, (mode, root_base, floor) in enumerate(MODES):
        for route_idx, route in enumerate(ROUTES):
            k = mode_idx * len(ROUTES) + route_idx
            row = actual[k]
            label, labeled_route, duration, quiet, source_q = mode_rows[k]
            require(label == mode and labeled_route == row.get("route") == route and
                    row.get("seed") == f"{root_base + route_idx:032x}" and
                    row.get("clear") is True and row.get("alive") is True and
                    row.get("timeout") is False and row.get("mouse") is (route_idx % 2 == 1) and
                    row.get("style") == "careful", "Original route/seed/clear mismatch")
            entry = floor[route_idx] if route_idx == 0 else max(floor[route_idx], actual[k - 1]["end_tier"])
            require(type(row.get("end_tier")) is int and 1 <= row["end_tier"] <= (30 if mode_idx in (1, 2) else 20)
                    and row.get("rank") == entry, "Original contiguous rank witness mismatch")
            require(type(row.get("source_q")) is int and row["source_q"] > 0 and
                    row.get("settled_q") == row["source_q"] and
                    (source_q is None if mode == "Normal" else source_q is not None and int(source_q) == row["source_q"]),
                    "Original paid source receipt mismatch")
            require(all(type(row.get(key)) in (int, float) and math.isfinite(row[key])
                        for key in ("seconds", "quiet")) and row["seconds"] == float(duration) and
                    row["quiet"] == float(quiet) and row["seconds"] >= 120,
                    "Original measured gameplay duration/quiet mismatch")
    # The actual campaign script independently requires higher dense-mode
    # source Q per simulated second, <= 15% duration delta and <= 4s quiet.
    # Reconstruct these from the original R16 witnesses instead of trusting
    # the final marker text alone. The R16 values are already snapped to .001.
    require(all(row["quiet"] >= 0.0 for row in actual), "Negative measured quiet interval")
    worst_quiet = max(row["quiet"] for row in actual)
    max_delta = 0.0
    for base_idx, dense_idx in ((0, 3), (1, 2)):
        for route_idx in range(len(ROUTES)):
            base = actual[base_idx * len(ROUTES) + route_idx]
            dense = actual[dense_idx * len(ROUTES) + route_idx]
            require(dense["source_q"] / dense["seconds"] > base["source_q"] / base["seconds"],
                    "Original paired actual density did not increase")
            max_delta = max(max_delta, abs(dense["seconds"] / base["seconds"] - 1.0))
    require(max_delta <= .15 and worst_quiet <= 4.0,
            "Original campaign duration or quiet acceptance exceeded")
    for marker in markers[-2:]:
        match = re.search(r"max_delta=([0-9.]+) worst_quiet=([0-9.]+)", marker)
        require(match is not None, "Original pacing aggregate missing")
        reported_delta, reported_quiet = map(float, match.groups())
        # Both proof markers format the already sampled aggregate to .3f.
        require(math.isfinite(reported_delta) and math.isfinite(reported_quiet) and
                abs(reported_delta - max_delta) <= .000500000001 and
                abs(reported_quiet - worst_quiet) <= .000500000001,
                "Original pacing aggregate disagrees with actual rows")
    require(markers[-2].split("max_delta=", 1)[1] == markers[-1].split("max_delta=", 1)[1],
            "Original pacing aggregate markers disagree")
    digest = hashlib.sha256(("\n".join(original) + "\n").encode()).hexdigest()
    return actual, digest


def report(text, baseline=None):
    original_rows, proof_sha = proof(text)
    if baseline is not None:
        _, previous_sha = proof(baseline)
        require(proof_sha == previous_sha, "Original full campaign proof changed relative to predecessor")
    rows, totals = [], []
    seen_actual = seen_labels = 0
    for line in text.splitlines():
        if line.startswith("R16 row "):
            seen_actual += 1
        elif line.startswith("R38 mode="):
            seen_labels += 1
        elif line.startswith("S19c TIMING ROW "):
            require(seen_actual == seen_labels == len(rows) + 1,
                    "Timing row not adjacent to its original progression witness")
            rows.append(decode(line[len("S19c TIMING ROW "):]))
        elif line.startswith("S19c TIMING TOTAL "):
            require(len(rows) == 24, "Premature timing summary")
            totals.append(decode(line[len("S19c TIMING TOTAL "):]))
    require(len(rows) == 24 and len(totals) == 1, "Missing or duplicate stage observations")
    for k, (row, original) in enumerate(zip(rows, original_rows)):
        mode, route_idx = MODES[k // 6][0], k % 6
        expected = {"mode": mode, "route": ROUTES[route_idx], "index": route_idx,
                    "seed": original["seed"], "entry_rank": original["rank"],
                    "end_rank": original["end_tier"], "seconds": original["seconds"],
                    "quiet": original["quiet"], "source_q": original["source_q"],
                    "settled_q": original["settled_q"]}
        require(set(row) == KEYS and all(type(row[key]) is type(value) and row[key] == value
                or key in ("seconds", "quiet") and type(row[key]) in (int, float) and row[key] == value
                for key, value in expected.items()), "Timing observation differs from actual flight")
        require(all(type(row[key]) is int and row[key] >= 0 for key in (*PHASES, "total_us")) and
                row["total_us"] == sum(row[key] for key in PHASES) and row["flight_bank_us"] > 0 and
                row["launch_us"] > 0 and (row["retry_us"] == 0 if mode == "Normal" else row["retry_us"] > 0),
                "Invalid timing partition or missing actual launch/Retry")
    aggregate = totals[0]
    require(set(aggregate) == {"rows", "campaign_us", "stage_total_us", "other_us", "failures"}
            and all(type(value) is int and value >= 0 for value in aggregate.values()) and
            aggregate["rows"] == 24 and aggregate["failures"] == 0 and
            aggregate["stage_total_us"] == sum(row["total_us"] for row in rows) and
            aggregate["campaign_us"] == aggregate["stage_total_us"] + aggregate["other_us"],
            "Invalid stage/campaign cumulative timing")
    by_mode = {}
    for mode, _, _ in MODES:
        selected = [row for row in rows if row["mode"] == mode]
        by_mode[mode] = {key: sum(row[key] for row in selected) for key in (*PHASES, "total_us")}
    phase_totals = {key: sum(row[key] for row in rows) for key in PHASES}
    ranked = sorted(rows, key=lambda row: -row["total_us"])
    return {"proof_sha256": proof_sha, "matched_predecessor": baseline is not None,
            "rows": rows, "aggregate": aggregate, "by_mode_us": by_mode,
            "phase_totals_us": phase_totals,
            "slowest_stages": [{key: row[key] for key in ("mode", "route", "total_us", *PHASES)}
                               for row in ranked[:5]],
            "median_stage_us": statistics.median(row["total_us"] for row in rows)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("log", type=Path)
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    baseline = args.baseline.read_text(encoding="utf-8-sig") if args.baseline else None
    result = report(args.log.read_text(encoding="utf-8-sig"), baseline)
    if args.output:
        args.output.write_text(json.dumps(result, indent=2) + "\n", encoding="utf-8")
    print("S19c TIMING SUMMARY " + json.dumps({key: value for key, value in result.items()
                                                   if key != "rows"}, separators=(",", ":"), sort_keys=True))
    print("S19c TIMING OBSERVATIONS VERIFIED rows=24 failures=0")


if __name__ == "__main__":
    main()

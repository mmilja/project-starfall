#!/usr/bin/env python3
"""Summarize only actual S01 Godot telemetry; reject missing/duplicate rows."""
import argparse
import json
from collections import Counter
from pathlib import Path

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada")
RANKS = ("low", "expected", "high", "rare")
BASE = "1924ac30c25d4e27b737a50be1029f05cb8d437a"


def read_logs(paths):
    sources, rows, summaries = {}, {}, []
    for path in paths:
        for line in path.read_text().splitlines():
            if line.startswith("SCRIPT ERROR:") or (line.startswith("ERROR:") and "resources still in use at exit" not in line):
                raise ValueError(f"{path}: {line}")
            if line.startswith("S01 source "):
                payload = json.loads(line[len("S01 source "):])
                key = payload["mode"], payload["route"]
                if key in sources:
                    raise ValueError(f"duplicate source {key}")
                sources[key] = payload
            elif line.startswith("S01 row "):
                row = json.loads(line[len("S01 row "):])
                key = row["mode"], row["route"], row["rank_class"], row["mouse"]
                if key in rows:
                    raise ValueError(f"duplicate row {key}")
                rows[key] = row
            elif line.startswith("S01 actual rows="):
                summaries.append(line)
    expected_sources = {(mode, route) for mode in MODES for route in ROUTES}
    expected_rows = {(mode, route, rank, mouse) for mode, route in expected_sources for rank in RANKS for mouse in (False, True)}
    if set(sources) != expected_sources or set(rows) != expected_rows or len(summaries) != 4 or any(s != "S01 actual rows=48 sources=6 failures=0" for s in summaries):
        raise ValueError("Incomplete actual 24-source / 192-row matrix")
    for key, row in rows.items():
        source = sources[key[:2]]["source"]
        if row["source_q"] != source["q"] or row["seed"] != sources[key[:2]]["seed"] or not row["per_wave"]:
            raise ValueError(f"Source mismatch {key}")
        if row["clear"] and (row["settled_q"] != source["q"] or not row["alive"]):
            raise ValueError(f"False clear {key}")
        if row["collected"] > row["offers"] or any(value["occupied"] > value["ticks"] for value in row["per_wave"].values()):
            raise ValueError(f"Impossible observed counters {key}")
        if "recovery_events" not in row:
            raise ValueError(f"Missing pickup provenance {key}")
    return sources, rows


def span(values, decimals=2):
    if not values:
        return "—"
    def fmt(x):
        return f"{x:.{decimals}f}" if decimals else str(x)
    return fmt(min(values)) if min(values) == max(values) else f"{fmt(min(values))}–{fmt(max(values))}"


def render(sources, rows):
    out = ["# S01: frozen RC2 strategy baseline", "",
           f"Gameplay source: `{BASE}`. No production behavior was changed by S01.",
           "192 actual nonbanking Test Lab runs, 24 source scenes × 4 rank classes × keyboard/mouse. The same deterministic source/loot root is used within each scene; modes derive distinct roots, and entry tier is explicit. Current full campaign authority/24 genuine clears remain independently tested by R38.",
           "", "Run: import Godot 4.7.2, then run `tools/s01_rc2_strategy_baseline.gd` headlessly with `--fixed-fps 60 --path game` and the private entry scene. Set S01_MODE separately to each of the four mode labels; use fresh isolated data directories. Pass four resulting logs to `python tools/s01_summarize_strategy_baseline.py --output <path> <logs...>`. `S01_QUICK=1` is a focused smoke, not the full matrix.",
           "", "Low = configured entry minus two, bounded at 1; expected = configured entry (finish target reported separately); high = 10/15; rare = 20/30. The pilot uses existing careful target selection, actual mouse/keyboard steering and fire, no hit/loot/clear injection. Low/rare deaths or timeouts are measured, not suppressed.",
           "", "## Actual route matrix", "",
           "|Mode / sector|Entry → target|q / fixed gates|Clear count (L/E/H/R, 2 each)|Clear seconds|Hits|Collected upgrades|Worst quiet (s)|",
           "|---|---:|---|---|---:|---:|---:|---:|"]
    for mode in MODES:
        for route in ROUTES:
            src = sources[mode, route]["source"]
            rs = [rows[mode, route, r, m] for r in RANKS for m in (False, True)]
            clears = "/".join(str(sum(int(rows[mode, route, r, m]["clear"]) for m in (False, True))) for r in RANKS)
            gates = "/".join(str(x) for x in sorted(src["gates"].values()))
            out.append(f"|{mode} / {route}|{rs[0]['configured_entry']} → {rs[0]['expected_finish']}|{src['q']} / {gates}|{clears}|{span([x['seconds'] for x in rs if x['clear']])}|{span([x['hits'] for x in rs],0)}|{span([x['collected'] for x in rs],0)}|{max(x['quiet'] for x in rs):.2f}|")
    out.extend(["", "## Matched rank and input observations", "",
                "Each cell is clear/death/timeout, seconds, accepted hits, collected upgrades, final rank. This records the actual pilot results without presenting them as human reaction/skill evidence.", "",
                "|Mode / sector|Rank class / start|Keyboard|Mouse|",
                "|---|---|---|---|"])
    def description(r):
        outcome = "C" if r["clear"] else "T" if r["timeout"] else "D"
        return f"{outcome}; {r['seconds']:.2f}s; {r['hits']}; {r['collected']}; {r['end_tier']}"
    for mode in MODES:
        for route in ROUTES:
            for rank in RANKS:
                a, b = [rows[mode, route, rank, mouse] for mouse in (False, True)]
                out.append(f"|{mode} / {route}|{rank} / {a['rank']}|{description(a)}|{description(b)}|")
    out.extend(["", "## Physical wave source and actual occupancy", "",
                "Quarters q are the actual source receipt. Pair/triple/synergy columns report the compiler overlap premium, not measured player danger. Occupancy counts visible actors and live hazard categories per actual physics tick; it includes harmless actors and the terminal body, and is a directional proxy, **not** a legal independent-channel count or a claim that the wave is fun. Percentages below use observed ticks when the wave was reached; absent waves are not zeroes. Counts aggregate all eight rows per scene. Detailed ordered kill/first-bolt/linked/control and recovery facts remain in reproducible JSONL logs, not committed as large raw traces.", ""])
    for mode in MODES:
        for route in ROUTES:
            data = sources[mode, route]; src = data["source"]
            rs = [rows[mode, route, r, m] for r in RANKS for m in (False, True)]
            out.extend([f"### {mode} / {route}", f"Seed `{data['seed']}`; source signature `{src['signature']}`; dense overlap increment {src['density_overlap_ticks']} ticks.", "",
                        "|Wave|q (pair/triple/link)|Roles (actor count)|Existing ordered group|Observed occupancy %|Peak proxy / bolts|Kill / priority-before / linked|Physical offers / collected|",
                        "|---|---:|---|---|---:|---:|---:|---:|"])
            for index, wave in enumerate(src["waves"]):
                name = wave["id"]
                metrics = [r["per_wave"][name] for r in rs if name in r["per_wave"]]
                events = [e for r in rs for e in r["events"] if e["wave"] in (index, name)]
                kills = sum(e["type"]=="kill" for e in events)
                priority = sum(e["type"]=="priority" and e.get("before_attack") for e in events)
                linked = sum(e["type"]=="linked_attack" for e in events)
                role = ", ".join(f"{k}:{v}" for k,v in sorted(wave["roles"].items())) or "terminal"
                groups = "; ".join(f"{g['coordinator']} → {', '.join(g['escorts'])}" for g in wave["groups"]) or "—"
                price = wave["price"]
                costs = "/".join(str(price.get(k,0)) for k in ("pair","triple","synergy"))
                occup = span([100*m["occupied"]/m["ticks"] for m in metrics],1)
                peaks = f"{max((m['peak_channels'] for m in metrics),default=0)} / {max((m['peak_bolts'] for m in metrics),default=0)}"
                offers = collected = 0
                for row in rs:
                    trace = row["recovery_events"]
                    source_ids = {f["id"] for f in trace if f.get("source_wave") == index and f.get("proof") == "kill"}
                    offers += len(source_ids)
                    collected += sum(f["id"] in source_ids and f.get("removed") == "collected" for f in trace)
                out.append(f"|{name}|{wave['q']} ({costs})|{role}|{groups}|{occup}|{peaks}|{kills}/{priority}/{linked}|{offers}/{collected}|")
            out.append("")
    counts=Counter("clear" if r["clear"] else "timeout" if r["timeout"] else "death" for r in rows.values())
    hits = sum(r["hits"] for r in rows.values())
    no_hit = sum(r["hits"] == 0 for r in rows.values())
    low_clear = sum(r["clear"] for key,r in rows.items() if key[2] == "low")
    out.extend(["## Acceptance and interpretation", "", f"Across the 192 diagnostic rows: {hits} accepted contacts, {no_hit} zero-contact rows, {low_clear}/48 low-entry clears. These measure this careful scripted policy only; a low-contact result is a reason to compare meaningful strategy and pressure, not evidence that real players find the campaign easy.", "", f"Actual outcomes: {counts['clear']} clears, {counts['death']} deaths, {counts['timeout']} timeouts. Fatal and timeout rows are retained. The final RC2 native R38 gate separately observed 24 actual campaign clears, 937 attributed projectiles, max matched duration delta 12.2%, worst quiet 4.0 s, and zero failures.", "",
                "For later cards retain real ownership, immutable committed tails, fixed gates and accurate source pricing, min 120 seconds on successful integrated campaign sectors, matched mode delta ≤15%, no-bank Lab and genuine campaign authority. The diagnostic proxy and outcomes are a before-value, not an automatic buff target. No player-perceived fun, difficulty, accessibility or reference-PC performance claim follows from these scripted observations."])
    return "\n".join(out)+"\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--comparison", type=Path, nargs=4, help="Optional earlier actual four-mode measurement logs")
    args = parser.parse_args()
    sources, rows = read_logs(args.logs)
    report = render(sources, rows)
    if args.comparison:
        previous = {}
        for path in args.comparison:
            for line in path.read_text().splitlines():
                if line.startswith("S01 row "):
                    row = json.loads(line[len("S01 row "):])
                    key = row["mode"], row["route"], row["rank_class"], row["mouse"]
                    if key in previous:
                        raise ValueError(f"duplicate comparison {key}")
                    previous[key] = row
        if set(previous) != set(rows):
            raise ValueError("Incomplete comparison matrix")
        different = {field: sum(previous[k][field] != rows[k][field] for k in rows)
                     for field in ("source_q", "settled_q", "clear", "seconds", "hits", "collected", "end_tier")}
        if any(different[field] for field in ("source_q","settled_q","clear")):
            raise ValueError("Matched source/clear disagreement across measurements")
        max_seconds = max(abs(previous[k]["seconds"] - rows[k]["seconds"]) for k in rows)
        report += (f"\n## Repeated actual measurement\n\nAn independent earlier 192-row measurement used the same fixed roots and pilot. "
                   f"Source q, settled q and clear outcomes matched all 192 rows. Runtime seconds differed in {different['seconds']} rows "
                   f"(largest observed absolute delta {max_seconds:.3f}s), accepted contacts differed in {different['hits']}, "
                   f"collected upgrade counts in {different['collected']}, and final rank in {different['end_tier']}. "
                   "Source replay is fixed; this is not bit-exact replay of engine timing or pickup trajectories. "
                   "Retain the observed range/conditions when comparing subsequent cards, not an exact-physics timing promise.\n")
    args.output.write_text(report,encoding="utf-8")


if __name__ == "__main__":
    main()

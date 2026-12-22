#!/usr/bin/env python3
"""Summarize complete validated N04 merged receipts; reject incomplete pairs."""
import argparse
import collections
import itertools
import json
import statistics
from pathlib import Path

MODES = ("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada")
POLICIES = ("careful", "n04_center", "n04_priority")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def read(path, expected):
    value = json.loads(path.read_text(encoding="utf-8"))
    require(value["schema"] == 1 and value["card"] == "N04" and
            value["evidence"] == "automated_actual_fixture", "Wrong evidence type")
    rows = {r["id"]: r for r in value["rows"]}
    require(len(rows) == len(value["rows"]) and set(rows) == expected, "Missing, duplicate or unrequested case")
    return value, rows


def summary(data):
    clear = [r for r in data if r["clear"]]
    return (len(data), len(clear), sum(not r["alive"] for r in data),
            sum(r["timeout"] for r in data), sum(r["hits"] for r in data),
            f'{statistics.median(r["seconds"] for r in clear):.2f}' if clear else "—",
            f'{statistics.median(r["boss_seconds"] for r in clear):.2f}' if clear else "—",
            f'{statistics.median(r["end_tier"] for r in clear):.1f}' if clear else "—")


def render(pilots, roles):
    expected = {":".join(map(str, k)) for k in itertools.product(range(4), range(6), range(2), range(3), range(3))}
    role_expected = {f"role/{m}/{s}" for m in range(4) for s in range(6)}
    a, rows = read(pilots, expected)
    b, role_rows = read(roles, role_expected)
    require(a["commit"] == b["commit"] and a["tree"] == b["tree"] and a["engine"] == b["engine"], "Mixed source")
    for m,s,root in itertools.product(range(4),range(6),range(2)):
        group = [rows[f"{m}:{s}:{root}:{band}:{policy}"] for band in range(3) for policy in range(3)]
        require(len({(r["source_signature"],r["seed"],r["source_q"],r["mouse"],r["primary"]) for r in group})==1,
                f"Unmatched source {m}:{s}:{root}")
        for band,policy in itertools.product(range(3),range(3)):
            r=rows[f"{m}:{s}:{root}:{band}:{policy}"]
            require(r["mode_index"]==m and r["sector_index"]==s and r["root_index"]==root and r["policy"]==POLICIES[policy],
                    "Wrong row identity")
            require(r["settled_q"]<=r["source_q"] and (not r["clear"] or r["settled_q"]==r["source_q"]),"Invalid budget settlement")
            require(int(r["clear"])+int(not r["alive"])+int(r["timeout"])==1,"Invalid terminal classification")
    out=["# RC6 N04: matched tactical policy and role evidence","",
         f'Pinned game `{a["commit"]}`, engine `{a["engine"]}`. 432 exact policy cases plus 24 representative actual role routes. Strict source-matched and complete-set validation; all fixtures are scripted policies, not human skill estimates. No balance edits.',"",
         "## Four-mode outcomes",
         "| Mode | Policy | Cases | Clears | Deaths | Timeouts | Contacts | Median clear s | Median boss s | Median end rank (clear) |",
         "|---|---|---:|---:|---:|---:|---:|---:|---:|---:|"]
    grouped=collections.defaultdict(list)
    for r in rows.values():grouped[(r["mode"],r["policy"])].append(r)
    for mode in MODES:
        for policy in POLICIES:
            out.append("| "+" | ".join(map(str,(mode,policy,*summary(grouped[mode,policy]))))+" |")
    out.extend(["","## Per-sector and policy", "",
                "| Mode | Sector | Policy | Cases | Clears | Deaths | Timeouts | Contacts | Median clear s | Median boss s | Median end tier |",
                "|---|---|---|---:|---:|---:|---:|---:|---:|---:|---:|"])
    grouped=collections.defaultdict(list)
    for r in rows.values():grouped[(r["mode"],r["route"],r["policy"])].append(r)
    for m,s,p in itertools.product(MODES,ROUTES,POLICIES):
        out.append("| "+" | ".join(map(str,(m,s,p,*summary(grouped[m,s,p]))))+" |")
    out.extend(["","## Ordinary role census","",
                "Counts are sampled visible actors and observed committed bolts by behavior class, not all art roles or all hazards. Zero bolt sources is not zero danger (e.g. dives, shield or commander roles). First-hit→defeat median uses witnessed hits and deaths; not general HP or wall-clock encounter duration.",
                "| Behavior | Visible | Visible bolt sources | Bolts | Hit→defeat median s | Actual sampled max HP values |","|---|---:|---:|---:|---:|---|"])
    roll=collections.defaultdict(lambda:[0,0,0,[],set()])
    for r in role_rows.values():
        for role,v in r["roles"].items():
            z=roll[role];z[0]+=v["visible"];z[1]+=v["visible_bolt_sources"];z[2]+=v["committed_bolts"];z[3].extend(v["first_hit_to_defeat_seconds"]);z[4].update(v["max_health"])
    for role,(vis,fired,bolts,kill,hp) in sorted(roll.items()):
        out.append(f"| {role} | {vis} | {fired} | {bolts} | {statistics.median(kill) if kill else '—'} | {sorted(hp)} |")
    out.extend(["",f'Unobserved bolt source serials: {sum(r["unobserved_bolt_sources"] for r in role_rows.values())}.',
                "No blanket durability, cadence or budget change is inferred from this report. Actual player comfort, dodge readability and overall difficulty remain human-only judgments."])
    return "\n".join(out)+"\n"


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("pilots",type=Path);parser.add_argument("roles",type=Path);parser.add_argument("--output",type=Path,required=True)
    a=parser.parse_args();a.output.write_text(render(a.pilots,a.roles),encoding="utf-8")


if __name__=="__main__":
    main()

#!/usr/bin/env python3
"""Compare all primary families with identically matched support and source.

Never rank an uncompleted living pilot as defeated. An optional partial
screen validates only the supplied complete groups, not a full matrix.
"""
import argparse, itertools, json, statistics
from pathlib import Path
from l12_bullet_stress_report import require, compare, stat, ROUTES, MODES

PRIMARIES=("pulse_cannon","plasma_spreader","warden_plasma_cannon","flare_cannon","threadbeam","crossline_cannon")
POLICIES=("careful","n04_priority")
AIM=("frozen_direct","geometry")
RANKS=(3,6,8,8,9,9)
def key(r):
    return tuple(r[k] for k in ("route","root_index","fit_primary","aim_policy","policy","mode"))
def main():
    p=argparse.ArgumentParser()
    p.add_argument("--root",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    p.add_argument("--groups",type=int,nargs="+",required=True)
    p.add_argument("--aim",choices=AIM,required=True)
    args=p.parse_args()
    require(len(set(args.groups))==len(args.groups) and all(0<=g<18 for g in args.groups),"Invalid group set")
    rows=[]
    for group in args.groups:
        path=args.root/str(group)/"log.txt"
        text=path.read_text()
        require(f"L13 roster group={group} rows=24 failures=0" in text,"Incomplete shard")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in text.splitlines()),"Engine error")
        rs=[json.loads(l[len("L13 roster "):]) for l in text.splitlines() if l.startswith("L13 roster {")]
        require(len(rs)==24,"Missing row")
        for r in rs:
            require(r["primary"]==r["fit_primary"] and r["rank"]==RANKS[group%6] and r["route"]==ROUTES[group%6] and r["root_index"]==group//6 and r["aim_policy"]==args.aim,"Roster key mismatch")
            require(r["fit_secondary"]=="missile_burst" and r["fit_utility"]=="standard_shield","Support fit mismatch")
            require(r["settled_q"]<=r["source_q"] and (not r["clear"] or r["settled_q"]==r["source_q"]),"Source settlement mismatch")
        require(len({(r["source_signature"],r["seed"],r["source_q"],r["rank"],r["mouse"]) for r in rs})==1,"Source differs between weapons")
        rows.extend(rs)
    expected={(ROUTES[g%6],g//6,w,args.aim,p,m) for g,w,p,m in itertools.product(args.groups,PRIMARIES,POLICIES,MODES)}
    compare(rows,key,expected,("rank","seed","mouse","fit_primary","fit_secondary","fit_utility","source_signature","source_q","aim_policy"))
    report=["# Matched primary roster screen",f"Aim policy: {args.aim}; {len(rows)} flights across groups {args.groups}. Nonbanking, fixed missiles/rig, expected entry rank. Pilot does not fire secondary.","","| Primary | Mode | N | Clear | Lost | Unfinished | Contacts | Median peak bolts | Median clear seconds |","|---|---|---:|---:|---:|---:|---:|---:|---:|"]
    for primary,mode in itertools.product(PRIMARIES,MODES):
        fit=[r for r in rows if r["fit_primary"]==primary and r["mode"]==mode]
        report.append("|"+"|".join(map(str,(primary,mode,*stat(fit,"peak_bolts"))))+"|")
    report+=["","## True defeats, if any",""]
    for r in rows:
        if not r["alive"]:report.append(f"- {r['fit_primary']} {r['mode']} {r['route']} root {r['root_index']} {r['policy']}: {r['hits']} contacts, rank {r['end_tier']}, {r['settled_q']}/{r['source_q']} q.")
    report+=["","Unfinished is distinct from genuine defeat. This is not a human skill estimate or a causal determination of global weapon strength."]
    args.out.mkdir(parents=True,exist_ok=True)
    (args.out/"summary.md").write_text("\n".join(report)+"\n")
    (args.out/"rows.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in rows))
    print(f"L13 roster {len(rows)} verified flights")
if __name__=="__main__":main()

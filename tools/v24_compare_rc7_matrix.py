#!/usr/bin/env python3
"""Compare completed matched scripted RC7 matrix with RC6 baseline without conflating human difficulty."""
import argparse, collections, itertools, json, statistics
from pathlib import Path
MODES=("Normal","Expert","Bullet Hell","Expert Bullet Hell")
ROUTES=("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
POLICIES=("careful","n04_center","n04_priority")
EXPECTED={":".join(map(str,row)) for row in itertools.product(range(4),range(6),range(2),range(3),range(3))}
def require(c,msg):
    if not c:raise ValueError(msg)
def read_candidate(path):
    rows={}
    for file in sorted(path.glob("*.log")):
        lines=file.read_text(errors="replace").splitlines()
        for l in lines:
            if l.startswith("N04 row "):
                r=json.loads(l[8:]);require(r["id"] not in rows,"Duplicate case "+r["id"]);rows[r["id"]]=r
        require("N04 complete rows=9 failures=0" in lines,"Incomplete or failing shard "+str(file))
    require(set(rows)==EXPECTED,"Incomplete matrix: "+str(len(rows)))
    return rows
def stats(rows):
    clears=[r for r in rows if r["clear"]]
    median=lambda rs,key:round(statistics.median(r[key] for r in rs),2) if rs else "—"
    return dict(n=len(rows),clears=len(clears),deaths=sum(not r["alive"] for r in rows),limits=sum(r["timeout"] for r in rows),contacts=sum(r["hits"] for r in rows),seconds=median(clears,"seconds"),preboss=median(clears,"preboss"),boss=median(clears,"boss_seconds"),openings=median(clears,"boss_openings"),quiet=median(clears,"quiet"),bolt=median(clears,"preboss_bolt_commits"),p90=median(clears,"preboss_active_bolts_p90"),peak=median(clears,"peak_bolts"),end=median(clears,"end_tier"),offers=median(clears,"offers"),collected=median(clears,"collected"))
def render(a,b):
    require(set(a)==set(b)==EXPECTED,"Exact matched Cartesian set required")
    for key in EXPECTED:
        x=a[key];y=b[key]
        for field in ("seed","rank","mode_index","sector_index","root_index","band","policy","mouse","primary"):
            require(x[field]==y[field],f"{key} unmatched {field}")
        for r in (x,y):
            require(r["settled_q"]<=r["source_q"] and (not r["clear"] or r["settled_q"]==r["source_q"]),"Invalid source receipt "+key)
            require(sum([r["clear"],not r["alive"],r["timeout"]])==1,"Invalid terminal state "+key)
    for m,s,r in itertools.product(range(4),range(6),range(2)):
        for group in (a,b):
            matched=[group[f"{m}:{s}:{r}:{band}:{policy}"] for band,policy in itertools.product(range(3),range(3))]
            require(len({(v["source_signature"],v["source_q"]) for v in matched})==1,"Candidate source varies with performance")
    out=["# RC7 V24 — matched post-change scripted matrix","","432 identical case selectors on each version: 6 sectors × 4 modes × 2 roots × 3 rank bands × 3 policies. Source changed intentionally across versions, but seed, rank, input route, primary and policy match one-for-one. Within each version, all nine rows per root share the exact source signature and paid ledger. All clears settle full source and returns. These are scripted diagnostic policies, not human skill estimates. The simulation classification 'limit' is a bounded diagnostic outcome, not a workflow timeout.","","## Summary by mode and policy","","| Mode | Policy | Clears (of 36) | Accepted contacts | Median clear s | Median boss s | Median openings | Median preboss bolt commits | Median quiet s |","|---|---|---|---|---|---|---|---|---|"]
    pair=lambda x,y,key:f"{x[key]} → {y[key]}"
    for mode,policy in itertools.product(MODES,POLICIES):
        x=stats([r for r in a.values() if r["mode"]==mode and r["policy"]==policy]);y=stats([r for r in b.values() if r["mode"]==mode and r["policy"]==policy])
        out.append("| "+" | ".join([mode,policy,*[pair(x,y,k) for k in ("clears","contacts","seconds","boss","openings","bolt","quiet")]])+" |")
    out.extend(["","## Sector/mode cells: targeted policies","","| Mode | Sector | Clears (of 12) | Contacts | Preboss s | Boss s | Openings | Bolt commits | Active p90 | Quiet s | End rank | Offers/collected |","|---|---|---|---|---|---|---|---|---|---|---|---|"])
    for mode,route in itertools.product(MODES,ROUTES):
        x=stats([r for r in a.values() if r["mode"]==mode and r["route"]==route and r["policy"]!="n04_center"]);y=stats([r for r in b.values() if r["mode"]==mode and r["route"]==route and r["policy"]!="n04_center"])
        out.append("| "+" | ".join([mode,route,*[pair(x,y,k) for k in ("clears","contacts","preboss","boss","openings","bolt","p90","quiet","end")],pair(x,y,"offers")+" / "+pair(x,y,"collected")])+" |")
    out.extend(["","## Low-rank and failed targeted cases",""])
    for band in ("low","expected","high"):
        xs=stats([r for r in a.values() if r["band"]==band and r["policy"]!="n04_center"]);ys=stats([r for r in b.values() if r["band"]==band and r["policy"]!="n04_center"])
        out.append(f"- {band}: clears {xs['clears']} → {ys['clears']} / {ys['n']}, contacts {xs['contacts']} → {ys['contacts']}, offers {xs['offers']} → {ys['offers']}, collected {xs['collected']} → {ys['collected']}.")
    failures=[r for r in b.values() if r["policy"]!="n04_center" and not r["clear"]]
    for r in sorted(failures,key=lambda r:r["id"]):
        out.append(f"- Failed targeted {r['id']} ({r['mode']}, {r['route']}, {r['band']}, {r['policy']}): alive={r['alive']}, limit={r['timeout']}, seconds={r['seconds']}, accepted contacts={r['hits']}, rank={r['end_tier']}, source debit={r['settled_q']}/{r['source_q']}.")
    return "\n".join(out)+"\n"
def main():
    p=argparse.ArgumentParser();p.add_argument("baseline",type=Path);p.add_argument("candidate_logs",type=Path);p.add_argument("output",type=Path);args=p.parse_args()
    base=json.loads(args.baseline.read_text());a={r["id"]:r for r in base["rows"]};require(len(a)==len(base["rows"]),"Duplicate baseline")
    b=read_candidate(args.candidate_logs);args.output.write_text(render(a,b),encoding="utf-8")
    print("V24 matched 432 rows; report "+str(args.output))
if __name__=="__main__":main()

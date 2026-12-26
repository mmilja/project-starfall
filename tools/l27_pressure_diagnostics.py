#!/usr/bin/env python3
"""Compare exposure by actual enemy model and grouping, not sector quotas.

Accept a completed exact report rows.jsonl or a directory of independently
source-pinned Windows/Linux matrix shards. Partial records are explicitly
labeled; the matched 1,296-case defeat denominator is never silently changed.
"""
import argparse, collections, json, statistics, pathlib
def main():
    p=argparse.ArgumentParser()
    p.add_argument("--root",type=pathlib.Path,required=True)
    p.add_argument("--source",required=True)
    p.add_argument("--out",type=pathlib.Path,required=True)
    a=p.parse_args()
    rows=[]
    for shard in sorted(a.root.glob("base-entry-group-*")):
        if not (shard/"matrix.log").exists():continue
        if (shard/"source.txt").read_text().strip()!=a.source:raise SystemExit("Unequal source")
        rows.extend(json.loads(l[8:]) for l in (shard/"matrix.log").read_text().splitlines() if l.startswith("L22 row "))
    key=lambda r:(r["route"],r["packet"],r["root"],r["mode"],r["fit_primary"])
    if len(set(map(key,rows)))!=len(rows):raise SystemExit("Duplicate rows")
    if not rows or any(r["error"] for r in rows):raise SystemExit("Missing or erroneous source rows")
    def stats(rs):
        attacks=collections.Counter();visible=collections.Counter()
        for r in rs:
            attacks.update(r["enemy_attack_counts"]);visible.update(r["model_seen_counts"])
        med=lambda k:statistics.median(v[k] for v in rs if v.get(k) is not None) if any(v.get(k) is not None for v in rs) else None
        return dict(actual_source_models=sorted({slot["model"] for r in rs for slot in r.get("actual_source_slots",[])}),cases=len(rs),defeats=sum(not r["alive"] for r in rs),contacts=sum(r["unshielded_contacts"] for r in rs),no_bolts=sum(r["bolt_commits"]==0 for r in rs),bolts=sum(r["bolt_commits"] for r in rs),median_peak=med("peak_bolts"),median_first_damage_kill=med("first_damage_kill_median"),median_occupancy_seconds=med("bolt_occupancy_seconds"),median_duration=med("seconds"),model_attacks=dict(attacks),model_seen=dict(visible))
    report={"source":a.source,"rows":len(rows),"complete":len(rows)==1296,"modes":{},"groups":[]}
    by_group=collections.defaultdict(list)
    for r in rows:by_group[(tuple(sorted(r["source_models"])),tuple(sorted(r["source_families"])),r["mode"])].append(r)
    for mode in sorted(set(r["mode"] for r in rows)):report["modes"][mode]=stats([r for r in rows if r["mode"]==mode])
    for (models,families,mode),rs in sorted(by_group.items()):
        report["groups"].append({"models":models,"families":families,"mode":mode,**stats(rs)})
    a.out.write_text(json.dumps(report,indent=2,sort_keys=True)+"\n")
    print("L27 diagnostic",len(rows),"rows,",len(report["groups"]),"group/mode cells; complete=",report["complete"])
if __name__=="__main__":main()

#!/usr/bin/env python3
"""Compare the shared-base L42 increment against verified L41 300 ms controls."""
import argparse
import gzip
import json
import sys
from pathlib import Path
from l22_sector_entry_report import main as entry_report, validate_contact_receipts
from l40_reaction_report import key, validate_timing
from l12_bullet_stress_report import require

def main():
    parser = argparse.ArgumentParser()
    for arg in ("root", "out", "plan", "baseline"):
        parser.add_argument("--"+arg, required=True, type=Path)
    for arg in ("source", "game-tree"):
        parser.add_argument("--"+arg, required=True)
    a = parser.parse_args()
    base_rows = list(map(json.loads, gzip.open(a.baseline, "rt", encoding="utf-8")))
    baseline = {key(r): r for r in base_rows}
    require(len(base_rows)==len(baseline)==1296, "Invalid 300 ms control")
    for r in base_rows:
        validate_contact_receipts(r)
        validate_timing(r,300)
        require(r["pressure_revision"]==19 and not r["error"] and not r["policy_fallback"], "Invalid baseline identity")
    sys.argv = [sys.argv[0], "--root", str(a.root), "--out", str(a.out), "--plan", str(a.plan),
        "--source", a.source, "--game-tree", a.game_tree, "--shards", "18",
        "--revision", "20", "--baseline", str(a.baseline), "--baseline-label", "L41 300 ms"]
    entry_report()
    rows = list(map(json.loads,(a.out/"rows.jsonl").read_text().splitlines()))
    require(len(rows)==1296 and set(map(key,rows))==set(baseline), "Wrong matched cohort")
    for r in rows:
        b=baseline[key(r)]
        validate_timing(r,300)
        require(not r["policy_fallback"], "Pilot fallback")
        require(all(r[k]==b[k] for k in ("fit_primary","fit_secondary","fit_utility","aim","policy",
          "effective_policy","entry_rank","enemy_seed","variant","observation_hold_ticks")), "Unrelated source or pilot change")
        old={x["slot"]:x for x in b["actual_source_tuning"]}
        new={x["slot"]:x for x in r["actual_source_tuning"]}
        require(old.keys()<=new.keys(), "Roster removed prior actor")
        for slot,o in old.items():
            n=new[slot]
            require(n["health"]>=o["health"] and n["interval_scale"]<=o["interval_scale"] and n["rate"]==o["rate"], "Unexpected cadence or durability regression")
    with (a.out/"summary.md").open("a",encoding="utf-8") as f:
        f.write("\nAll 1,296 candidate and 1,296 archived control flights verified at exactly 18 ticks (300 ms) command delay. Same seeds, fits, entry tiers and pilot. No injected error.\n")
    # Paired, stratified descriptive bootstrap over encounter families, not
    # independent individual weapon flights. This measures sample variation
    # only; it is not a human success probability or an assumption of monotonic hits.
    from collections import Counter, defaultdict
    import random
    def causes(r):
        return Counter(c["cause"] for c in r["hazard_observation"]["accepted_contacts"] if not c["absorbed"])
    with (a.out/"summary.md").open("a",encoding="utf-8") as f:
        f.write("\n## Matched contact changes and variation\n\n")
        for mode in ("Normal","Bullet Hell","Bullet Hell ×2"):
            pairs=[(baseline[key(r)],r) for r in rows if r["mode"]==mode]
            prior=Counter();current=Counter(); clusters=defaultdict(lambda:defaultdict(int))
            positive=negative=equal=0
            for b,r in pairs:
                prior.update(causes(b));current.update(causes(r))
                delta=r["unshielded_contacts"]-b["unshielded_contacts"]
                positive+=delta>0;negative+=delta<0;equal+=delta==0
                clusters[r["route"]][r["packet"]]+=delta
            rng=random.Random(4200);samples=[]
            for i in range(5000):
                samples.append(sum(sum(rng.choices(list(v.values()),k=len(v))) for v in clusters.values()))
            samples.sort();lo=samples[int(.025*len(samples))];hi=samples[int(.975*len(samples))]
            f.write(f"- {mode}: {sum(prior.values())} → {sum(current.values())} contacts; +/−/same per flight {positive}/{negative}/{equal}. Descriptive grouped 95% resample interval for total change [{lo}, {hi}]. Causes before {dict(sorted(prior.items()))}; after {dict(sorted(current.items()))}.\n")
        f.write("These are matched deterministic-policy comparisons. Changes in steering and survival alter exposure; a higher source-pressure input need not produce a monotonic contact count. The resampling interval groups the six primaries and both roots by encounter family within sector; it is not a guarantee of statistical independence or human difficulty.\n")
    print("L42 verified matched 300 ms latency and monotonic tuning")
if __name__=="__main__":
    main()

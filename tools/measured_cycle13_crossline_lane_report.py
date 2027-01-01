"""Reconcile exact C13 source/terminal records and optional Crossline geometry."""
import argparse
import json
import math
from pathlib import Path
import measured_cycle12_wide_mode_report as shared

KEYS = ("source_signature", "certificate_hash", "source_q", "root", "route", "mode", "rank", "derived_seed", "fit")
COHORTS = {
    i: (mode, route, root, "crossline_cannon", policy, rank, boss, .3)
    for i, (route, root, rank, boss, mode, policy) in enumerate(
        (route, root, rank, boss, mode, policy)
        for route, root, rank, boss in [
            ("orbital_defense", 2201, 3, "warden_encounter"),
            ("dead_colony", 2202, 6, "foundry_sentinel"),
        ]
        for mode in ("Normal", "Bullet Hell", "Bullet Hell ×2")
        for policy in ("visible_clamped", "visible_feasible")
    )
}


def require(ok, label):
    if not ok:
        raise ValueError(label)


def validate(r):
    # Reuse mature actual damage, resource, FIFO, budget and boss validation;
    # pass the C13 cohort contract temporarily rather than editing prior tools.
    previous = shared.COHORTS
    try:
        shared.COHORTS = COHORTS
        result = shared.validate(r)
    finally:
        shared.COHORTS = previous
    steps = r["reaction"]["submitted"]
    n, clipped, impossible, corrected = (r[k] for k in ("geometry_calls", "clipped_choice", "impossible_choices", "corrected_choices"))
    require(all(isinstance(x, int) for x in (n, clipped, impossible, corrected)) and 0 <= corrected <= impossible <= clipped <= n, "geometry count bounds")
    if r["policy"] == "visible_clamped":
        require(corrected == 0, "control does not switch branches")
    examples = r["geometry_examples"]
    require(len(examples) <= 8 and (not corrected or examples), "observed geometry witnesses")
    for e in examples:
        require(0 <= e["step"] < steps and e["serial"] >= 0 and 1 <= e["tier"] <= 20 and 0 < e["radius"] <= 100, "observed visible actor")
        tier = e["tier"]
        angle = 6 + 3*min(tier, 3) if tier <= 3 else 17 if tier <= 10 else 12
        require(e["angle"] == angle, "nominal ranked angle")
        x, y = e["center"]
        lateral = 6 + max(0, e["muzzle_y"]-y)*math.tan(math.radians(angle))
        raw = [x-lateral, x+lateral]
        require(all(abs(a-b) < .001 for a,b in zip(raw,e["raw"])), "nominal target-plane branch coordinates")
        left, right = [min(648,max(72,a)) for a in raw]
        prior = 0 if abs(left-e["ship_x"]) <= abs(right-e["ship_x"]) else 1
        clamp = [left,right]
        require(abs(raw[prior]-clamp[prior]) > e["radius"] and abs(raw[1-prior]-clamp[1-prior]) <= e["radius"], "clipped nominal branch and viable alternative")
        require(abs(e["reference"]-clamp[prior]) < .001 and abs(e["alternative"]-clamp[1-prior]) < .001, "correct alternative geometry")
        require(e["chosen"] == e["alternative" if r["policy"]=="visible_feasible" else "reference"], "executed decision request witness")
    require(all(":" in k and isinstance(v,int) and v>0 for k,v in r["actor_hits"].items()),"actual authored damage callback census")
    result.update(geometry_calls=n,clipped_choice=clipped,impossible_choices=impossible,corrected_choices=corrected,actor_damage_callbacks=sum(r["actor_hits"].values()),distinct_damage_slots=len(r["actor_hits"]),geometry_examples=examples)
    return result


def load_logs(path):
    rows=[]
    for f in sorted(path.glob("*/flight.log")):
        lines=f.read_text().splitlines()
        require((f.parent/"exit").read_text().strip()=="0" and not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:","FAIL")) for l in lines),"clean completed actual process")
        actual=[l.removeprefix("LANE_ROW ") for l in lines if l.startswith("LANE_ROW ")]
        require(len(actual)==1,"one actual row")
        r=json.loads(actual[0]);require(lines.count(f'LANE_COMPLETE cohort={r["cohort"]} rows=1 failures=0')==1,"actual completion")
        rows.append(r)
    return rows


def summarize(rows, previous_rows):
    results=[validate(r) for r in rows]
    require(len(rows)==12 and {r["cohort"] for r in rows}==set(COHORTS),"complete unique cases")
    index={r["cohort"]:r for r in rows}
    previous={r["cohort"]:r for r in previous_rows}
    for control in range(0,12,2):
        a,b=index[control],index[control+1]
        prior=previous[control+1] # C12 Pulse then Crossline, same modes
        require(all(a[k]==b[k]==prior[k] for k in KEYS),"exact matched C12 and C13 source")
        require(set(a["certified"])==set(b["certified"])==set(prior["certified"]),"exact matched certified packet identity set")
    return sorted(results,key=lambda r:r["cohort"])


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--logs",type=Path,required=True)
    p.add_argument("--prior",type=Path,required=True)
    a=p.parse_args()
    print(json.dumps(summarize(load_logs(a.logs),shared.load_logs(a.prior)),indent=2,sort_keys=True))

"""Actual C7 Colony pilot sensitivity: validate fixed-step physical receipts."""
import argparse
import json
import math
import re
from collections import Counter
from pathlib import Path

from measured_cycle02_route_resource_report import validate_fifo, validate_pickup, valid_state, values
from l22_sector_entry_report import validate_contact_receipts

COHORTS = {
    0: ("Bullet Hell", "pulse_cannon", False, 0.0, 6),
    1: ("Bullet Hell", "pulse_cannon", True, 0.0, 6),
    2: ("Bullet Hell", "crossline_cannon", True, 0.0, 6),
    3: ("Bullet Hell", "plasma_spreader", True, 0.0, 6),
    4: ("Expert", "pulse_cannon", True, 0.0, 11),
    5: ("Bullet Hell", "pulse_cannon", True, 0.3, 6),
}


def require(ok, label):
    if not ok:
        raise ValueError(label)


def validate(r):
    i = r["cohort"]
    require(i in COHORTS and r["root"] == 2002 and r["route"] == "dead_colony", "cohort source")
    mode, primary, paid, lead, rank = COHORTS[i]
    require((r["mode"], r["primary"], r["paid_policy"], r["forecast_lead"], r["rank"]) == (mode, primary, paid, lead, rank), "cohort mode fit and policy")
    require(r["fit"] == {"primary": primary, "secondary": "missile_burst", "utility": "standard_shield", "secondary_path": "Stock", "utility_path": "Stock"}, "fit contract")
    require(r["pressure_revision"] == 20 and r["failures"] == 0 and not r["clear"] and r["style"] == "n04_priority" and r["mouse"], "scope and result")
    require(all(re.fullmatch(r"[a-f0-9]{64}", r[k]) for k in ("source_signature", "certificate_hash")), "source digest")
    require(r["certified"] and len(r["certified"]) == len(set(r["certified"])), "certified packet inventory")
    validate_fifo(r["reaction"], r["seconds"])
    validate_fifo(r["secondary_reaction"], r["seconds"])
    require(r["reaction"] == r["secondary_reaction"], "secondary FIFO matches primary/steering")
    steps = r["reaction"]["submitted"]
    require(r["stage"] in ("boss_entry","censored","defeat"), "prefix stage")
    if r["stage"] == "boss_entry":
        require(r["alive"] and r["source_q"] == r["settled_q"], "actual boss entry")
    elif r["stage"] == "censored":
        require(r["alive"] and steps == 72000, "actual censor")
    else:
        require(not r["alive"] and not r["pending"], "actual defeat clears pending")
    caps = r["caps"]
    require(set(caps) == {"primary","shield","missiles"} and caps["primary"] in (20,30) and caps["shield"] == 3 and caps["missiles"] == 2, "frozen capacity")
    initial, final = r["initial"], r["final"]
    valid_state(initial, caps); valid_state(final, caps)
    require(initial == {"primary":rank,"shield":0,"missiles":2,"score":0} and final["primary"] == r["end_tier"], "entry and exit state")
    actors={a["serial"]:a for a in r["actors"]}
    require(len(actors) == len(r["actors"]), "unique actors")
    require(all(0 <= a["step"] <= steps and a["actor"] and a["model"] for a in actors.values()), "actor identity")
    for d in r["defeats"]:
        require(any(a["actor"] == d["actor"] and a["wave"] == d["wave"] and a["step"] <= d["step"] <= steps for a in actors.values()), "physical defeat source")
    bolts={b["serial"]:b for b in r["bolts"]}
    require(len(bolts)==len(r["bolts"]) and all(b["valid"] and 0<=b["step"]<=steps and b["source"] for b in bolts.values()), "valid unique committed hostile bolts")
    contacts = r["contacts"]
    require(len(contacts)==r["hits"], "accepted contact count")
    verify_contacts=dict(r, clear=False, unfinished=r["alive"], unshielded_contacts=sum(not c["absorbed"] for c in contacts), hazard_observation={"accepted_contacts":contacts})
    validate_contact_receipts(verify_contacts)
    for c in contacts:
        if c["id"].startswith("bolt:"):
            b=bolts.get(c["serial"])
            require(b is not None and b["step"] <= c["step"] and c["id"] == f'bolt:{b["serial"]}', "accepted physical bolt source")
    gains=Counter()
    for p in r["pickups"]:
        require(0<=p["step"]<=steps, "pickup time")
        validate_pickup(p,caps)
        for k in ("primary","shield","missiles"):
            gains[k]+=p["after"][k]-p["before"][k]
    opp = {o["tick"]:o for o in r["opportunities"]}
    require(len(opp)==len(r["opportunities"]), "unique decision")
    prev=-180
    for o in r["opportunities"]:
        a=actors.get(o["actor"])
        require(a is not None and a["step"] <= o["step"] == o["tick"] < steps and o["tick"]-prev>=180 and 1<=o["ammo"]<=2, "actually eligible observed secondary decision")
        prev=o["tick"]
    require(paid or not (opp or r["paid"]), "ordinary no secondary inputs")
    cmds={p["decided"]:p for p in r["paid"]}
    require(len(cmds)==len(r["paid"]) and set(cmds)=={t for t in opp if t+18<steps}, "all delayed eligible commands")
    spent=0
    for p in r["paid"]:
        require(p["decided"]+18==p["applied"]==p["step"] and 0<=p["ammo_before"]<=2, "actual delayed paid input")
        paid_charge=int(p["ammo_before"]>0)
        require(p["ammo_before"]-p["ammo_after"]==paid_charge and len(p["launched"])==3*paid_charge, "one charge three physical projectiles or unpaid silence")
        if paid_charge:
            require(all(q["position"]==p["launched"][0]["position"] and abs(math.hypot(*q["direction"])-1)<1e-5 for q in p["launched"]), "same physical muzzle and normalized rays")
            require(len({tuple(q["direction"]) for q in p["launched"]})==3, "three distinct rays")
        spent+=paid_charge
    losses={"primary":sum(c["before"]-c["after"] for c in contacts),"shield":sum(c["shield_before"]-c["shield_after"] for c in contacts),"missiles":spent}
    require(all(initial[k]+gains[k]-losses[k]==final[k] for k in losses), "physical resource conservation")
    # At equal fixed steps: collision precedes pickup; observer paid input
    # follows that completed physics step.
    timeline=[(c["step"],0,c) for c in contacts]+[(p["step"],1,p) for p in r["pickups"]]+[(p["step"],2,p) for p in r["paid"]]
    state=dict(initial)
    for _,kind,e in sorted(timeline,key=lambda e:(e[0], e[1])):
        if kind==0:
            require((state["primary"],state["shield"])==(e["before"],e["shield_before"]), "contact ledger sequencing")
            state.update(primary=e["after"],shield=e["shield_after"])
        elif kind==1:
            require(values(state)==values(e["before"]), "pickup ledger sequencing")
            state.update(e["after"])
        else:
            require(state["missiles"]==e["ammo_before"], "paid ledger sequencing")
            state["missiles"]=e["ammo_after"]
    require(values(state)==values(final), "exact end state")
    return {"cohort":i,"mode":mode,"primary":primary,"paid_policy":paid,"lead":lead,"rank":rank,"stage":r["stage"],"seconds":r["seconds"],"contacts":r["hits"],"absorbed":r["shields_spent"],"contact_causes":dict(Counter(c["cause"] for c in contacts)),"end_rank":r["end_tier"],"enemies":len(actors),"defeats":len(r["defeats"]),"bolts":len(bolts),"paid":spent,"unpaid":len(cmds)-spent,"rays":sum(len(p["launched"]) for p in r["paid"]),"ammo_gain":gains["missiles"],"shield_gain":gains["shield"],"weapon_gain":gains["primary"],"settled_q":r["settled_q"],"source_q":r["source_q"]}


def load_logs(path):
    rows=[]
    for f in sorted(path.glob("*/flight.log")):
        lines=f.read_text().splitlines()
        require((f.parent/"exit").read_text().strip()=="0" and not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:","FAIL")) for l in lines),"clean completed actual process")
        actual=[l.removeprefix("COUNTER_ROW ") for l in lines if l.startswith("COUNTER_ROW ")]
        require(len(actual)==1,"one actual row")
        r=json.loads(actual[0]);require(lines.count(f'COUNTER_COMPLETE cohort={r["cohort"]} rows=1 failures=0')==1,"one completion")
        rows.append(r)
    return rows


def summarize(rows):
    results=[validate(r) for r in rows]
    require(len(rows)==len(COHORTS) and {r["cohort"] for r in rows}==set(COHORTS),"complete unique cohorts")
    index={r["cohort"]:r for r in rows}
    for i in (1,2,3,5):
        require(all(index[0][k]==index[i][k] for k in ("source_signature","certificate_hash","certified","source_q","root","mode","rank","pressure_revision")), "exact matched BH source")
    return sorted(results,key=lambda r:r["cohort"])


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--logs",type=Path,required=True)
    a=p.parse_args()
    print(json.dumps(summarize(load_logs(a.logs)),indent=2,sort_keys=True))

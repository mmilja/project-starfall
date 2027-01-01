"""Validate measured C8 late-route progression, matched source/policy and receipts."""
import argparse
import json
import re
from collections import Counter
from pathlib import Path
from measured_cycle02_route_resource_report import validate_fifo,validate_pickup,valid_state,values,validate_budget
from l22_sector_entry_report import validate_contact_receipts

COHORTS={
    0:("final_armada","Normal",2006,"crossline_cannon","ordinary",9),
    1:("final_armada","Normal",2006,"crossline_cannon","reachable_branch",9),
    2:("final_armada","Normal",2006,"pulse_cannon","ordinary",9),
    3:("event_horizon","Normal",2005,"pulse_cannon","ordinary",9),
    4:("event_horizon","Bullet Hell",2005,"pulse_cannon","ordinary",9),
    5:("event_horizon","Bullet Hell",2005,"pulse_cannon","tether_aware",9),
}


def require(ok,label):
    if not ok:
        raise ValueError(label)


def validate(r):
    i=r["cohort"]
    require(i in COHORTS,"cohort")
    route,mode,root,primary,policy,rank=COHORTS[i]
    require(tuple(r[k] for k in ("route","mode","root","primary","policy","rank"))==(route,mode,root,primary,policy,rank),"exact source cohort")
    require(r["fit"]=={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"},"fit contract")
    require(r["pressure_revision"]==20 and r["failures"]==0 and not r["clear"] and r["style"]=="n04_priority" and r["mouse"],"route prefix scope")
    require(all(re.fullmatch(r"[a-f0-9]{64}",r[k]) for k in ("source_signature","certificate_hash")) and r["certified"] and len(r["certified"])==len(set(r["certified"])),"source proof")
    validate_fifo(r["reaction"],r["seconds"]);steps=r["reaction"]["submitted"]
    stage=r["stage"]
    require(stage in ("boss_entry","defeat","censored"),"stage")
    if stage=="boss_entry":require(r["alive"] and r["settled_q"]==r["source_q"],"actual boss entry")
    elif stage=="censored":require(r["alive"] and steps==72000,"alive censor")
    else:require(not r["alive"] and not r["pending"],"fatal clears pending")
    caps=r["caps"];initial,final=r["initial"],r["final"]
    require(set(caps)=={"primary","shield","missiles"} and caps["primary"]==20 and caps["shield"]==3 and caps["missiles"]==2,"entry capacity")
    valid_state(initial,caps);valid_state(final,caps)
    require(initial=={"primary":rank,"shield":0,"missiles":2,"score":0} and final["primary"]==r["end_tier"],"actual entry and exit")
    contacts=r["contacts"]
    require(len(contacts)==r["hits"],"actual contact count")
    verify=dict(r,clear=False,unfinished=r["alive"],unshielded_contacts=sum(not c["absorbed"] for c in contacts),hazard_observation={"accepted_contacts":contacts})
    validate_contact_receipts(verify)
    actors={a["serial"]:a for a in r["actors"]}
    require(len(actors)==len(r["actors"]) and all(0<=a["step"]<=steps and a["hp"]>0 for a in actors.values()),"unique physical arrivals")
    for key in ("defeats","exits"):
        serials=set()
        for e in r[key]:
            a=actors.get(e["serial"])
            require(a is not None and (a["wave"],a["actor"])==(e["wave"],e["actor"]) and a["step"]<=e["step"]<=steps and e["serial"] not in serials,"source lifecycle")
            serials.add(e["serial"])
    gone={e["serial"] for e in r["defeats"]+r["exits"]}
    require(len(gone)==len(r["defeats"])+len(r["exits"]),"no duplicate defeat/exit")
    for s in r["survivors"]:
        a=actors.get(s["serial"])
        require(a is not None and a["actor"]==s["actor"] and a["model"]==s["model"] and s["serial"] not in gone and 0<s["hp"]<=a["hp"],"remaining physical actor")
    bolts={b["serial"]:b for b in r["bolts"]}
    require(len(bolts)==len(r["bolts"]) and all(b["valid"] and 0<=b["step"]<=steps and b["source"] for b in bolts.values()),"actual unique sourced hostile bolts")
    for c in contacts:
        if c["id"].startswith("bolt:"):
            b=bolts.get(c["serial"])
            require(b is not None and b["step"]<=c["step"] and c["id"]==f'bolt:{b["serial"]}',"accepted bolt source")
    state=dict(initial);gains=Counter()
    for p in r["pickups"]:
        require(0<=p["step"]<=steps,"pickup clock")
        validate_pickup(p,caps)
        for k in ("primary","shield","missiles"):gains[k]+=p["after"][k]-p["before"][k]
    events=[(e["step"],0,e) for e in contacts]+[(e["step"],1,e) for e in r["pickups"]]
    for _,kind,e in sorted(events,key=lambda e:(e[0],e[1])):
        if kind==0:
            require((state["primary"],state["shield"])==(e["before"],e["shield_before"]),"contact ledger sequence")
            state.update(primary=e["after"],shield=e["shield_after"])
        else:
            require(values(state)==values(e["before"]),"pickup ledger sequence")
            state.update(e["after"])
    require(values(state)==values(final),"exact final resource state")
    waves={w["wave"]:w for w in r["waves"]}
    require(len(waves)==len(r["waves"]) and sum(w["samples"] for w in waves.values())==steps,"every observed fixed-step wave sample")
    for w in waves.values():
        require(0<=w["first_step"]<=w["last_step"]<=steps and 0<=w["visible_ticks"]<=w["danger_ticks"]<=w["samples"] and 0<=w["peak_alive"] and w["volleys"]>=0 and w["damage_events"]>=0,"packet census")
        require(w["cleared_step"]==-1 or w["last_step"]<=w["cleared_step"]<=steps,"actual clear boundary")
    require(all(str(w) in r["gates"] for w,x in waves.items() if x["samples"]>0),"samples anchored to actual wave")
    settled=validate_budget(dict(r,outcome=stage))
    corrections=r["reachable_branch_corrections"]
    require(not corrections or policy=="reachable_branch","ordinary unchanged aim comparator")
    for key,c in corrections.items():
        ex=c["example"]
        require(int(key) in waves and c["count"]>0 and 0<=c["first_step"]<=c["last_step"]<=steps,"candidate comparison clock")
        a,b=ex["left"],ex["right"];ok=lambda x:72<=x<=648
        require(ok(a)!=ok(b) and ex["alternative"]==(a if ok(a) else b) and 72<=ex["reference"]<=648 and abs(ex["reference"]-ex["alternative"])>.01,"reachable projection vs clipped branch")
    tethers={(t["wave"],t["id"]):t for t in r["tethers"]}
    require(len(tethers)==len(r["tethers"]),"unique physical tether windows")
    for t in tethers.values():
        require(t["wave"] in waves and 0<=t["warning"]<t["active"]<t["ends"] and t["width"]>0 and t["warning_ticks"]>=0 and 0<=t["overlap_ticks"]<=t["active_ticks"],"actual tether clock and overlap")
    correction=r["tether_corrections"]
    require(not correction or policy=="tether_aware","ordinary unchanged tether policy")
    for key,c in correction.items():
        t=tethers.get((c["wave"],c["id"]));ex=c["example"]
        require(t is not None and key==f'{c["wave"]}/{c["id"]}' and c["count"]>0 and 0<=c["first_step"]<=c["last_step"]<=steps,"visible tether comparison identity")
        require(ex["warning"]<=ex["age"]<ex["ends"] and ex["warning"]==t["warning"] and ex["ends"]==t["ends"] and all(ex[k]==t[k] for k in ("from","to","width","escape")) and min(ex["from"],ex["to"])-ex["width"]/2-12<=ex["reference"]<=max(ex["from"],ex["to"])+ex["width"]/2+12,"visible authored tether geometry")
    longest=sorted((w for w in waves.values() if w["samples"]),key=lambda w:w["samples"],reverse=True)[:3]
    return {"cohort":i,"route":route,"mode":mode,"primary":primary,"policy":policy,"rank":rank,"end_rank":r["end_tier"],"stage":stage,"seconds":r["seconds"],"contacts":r["hits"],"absorbed":r["shields_spent"],"contact_causes":dict(Counter(c["cause"] for c in contacts)),"enemies":len(actors),"defeats":len(r["defeats"]),"exits":len(r["exits"]),"survivors":r["survivors"],"bolts":len(bolts),"packets_settled":settled,"source_q":r["source_q"],"settled_q":r["settled_q"],"visible_seconds":round(sum(w["visible_ticks"] for w in waves.values())/60,3),"danger_seconds":round(sum(w["danger_ticks"] for w in waves.values())/60,3),"longest_packets":[{"id":w["id"],"seconds":round(w["samples"]/60,3),"cleared":w["cleared_step"]>=0} for w in longest],"ending_wave":r["ending_wave"],"reachability_candidate_changes":sum(c["count"] for c in corrections.values()),"tether_requested_changes":sum(c["count"] for c in correction.values()),"tether_windows":len(tethers),"tether_overlap_ticks":sum(t["overlap_ticks"] for t in tethers.values()),"gains":dict(gains)}


def load_logs(path):
    rows=[]
    for f in sorted(path.glob("*/flight.log")):
        lines=f.read_text().splitlines()
        require((f.parent/"exit").read_text().strip()=="0" and not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:","FAIL")) for l in lines),"clean completed actual process")
        actual=[l.removeprefix("LATE_ROW ") for l in lines if l.startswith("LATE_ROW ")]
        require(len(actual)==1,"one actual row")
        r=json.loads(actual[0]);require(lines.count(f'LATE_COMPLETE cohort={r["cohort"]} rows=1 failures=0')==1,"one actual completion")
        rows.append(r)
    return rows


def summarize(rows):
    results=[validate(r) for r in rows]
    require(len(rows)==len(COHORTS) and {r["cohort"] for r in rows}==set(COHORTS),"complete unique cohorts")
    index={r["cohort"]:r for r in rows}
    for ref,other in ((0,1),(0,2),(4,5)):
        require(all(index[ref][k]==index[other][k] for k in ("source_signature","certificate_hash","certified","source_q","root","route","mode","rank","pressure_revision")),"exact matched route certificate")
    return sorted(results,key=lambda r:r["cohort"])


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--logs",type=Path,required=True)
    a=p.parse_args()
    print(json.dumps(summarize(load_logs(a.logs)),indent=2,sort_keys=True))

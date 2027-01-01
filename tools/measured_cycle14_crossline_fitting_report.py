"""Reconcile C14 actual fitted isolated packet observations (not campaign win rates)."""
import argparse
import hashlib
import json
import math
import re
import statistics
from collections import Counter
from pathlib import Path
from measured_cycle02_route_resource_report import valid_state, validate_fifo, validate_pickup
from l22_sector_entry_report import validate_contact_receipts

CONTEXTS=(("orbital_defense","r18_entry_patrol",2201,3),("dead_colony","r19_salvage_dive",2202,6))
MODES=("Normal","Bullet Hell","Bullet Hell ×2")
FITS=tuple(dict(primary=p,secondary="missile_burst",utility=u,secondary_path="Stock",utility_path=path)
    for p,u,path in (("pulse_cannon","standard_shield","Stock"),("crossline_cannon","standard_shield","Stock"),("crossline_cannon","reflection_lens","A"),("crossline_cannon","engine_accelerator","A")))


def require(ok, label):
    if not ok: raise ValueError(label)


def validate(r):
    c,i=r["cohort"],r["fit_index"]
    require(c in range(6) and i in range(4),"cohort identity")
    route,packet,root,rank=CONTEXTS[c//3]
    mode=MODES[c%3]
    require(tuple(r[k] for k in ("route","packet","root","rank","mode"))==(route,packet,root,rank,mode) and r["fit"]==FITS[i],"exact actual context and fitting")
    root_hex=f"{root:032x}"
    director="normal_campaign_contract_v1" if mode=="Normal" else "bullet_campaign_contract_v1"
    prefix="" if mode=="Normal" else "bullet_campaign:"
    def stream(domain):return str(int(hashlib.sha256(f"starfall:attempt:1:{prefix+domain}:{root_hex}".encode()).hexdigest()[:15],16))
    require(r["derived_seed"]=={"root":root_hex,"director":director,"enemy":stream("attack"),"loot":stream("recovery")},"independent actual seed derivation")
    require(r["pressure_revision"]==20 and not r["error"] and not r["failures"] and r["effective_policy"]=="threat" and not r["policy_fallback"] and r["observation_hold_ticks"]==0,"actual ordinary packet diagnostic")
    require(all(re.fullmatch(r"[a-f0-9]{64}",r[k]) for k in ("source_signature","certificate_hash","base_signature")),"exact certificate identity")
    validate_fifo(r["reaction"],r["seconds"]);steps=r["reaction"]["submitted"]
    require(steps<=10800 and r["stage"]==("clear" if r["clear"] else ("censored" if r["alive"] else "defeat")) and (r["stage"]!="censored" or steps==10800),"genuine outcome or alive censor")
    validate_contact_receipts(dict(r,hazard_observation={"accepted_contacts":r["all_contacts"]}))
    p=r["packet_receipt"];b=r["budget_events"]
    require(p["wave"]==packet and p["debit_q"]>0 and p["end_q"]-p["start_q"]==p["debit_q"] and 1<=len(b)<=2,"actual paid packet identity")
    require(b[0]==dict(event="commit",packet="rc2/"+packet,variant=p["variant"],kind="packet",committed_q=p["end_q"],resolved_q=p["start_q"]),"actual paid entry")
    if r["clear"]:
        require(len(b)==2 and b[1]==dict(b[0],event="settle",resolved_q=p["end_q"]),"real packet settlement")
    elif len(b)==2:
        require(b[1]["event"]=="loss" and all(b[1][k]==b[0][k] for k in ("packet","variant","kind","committed_q")),"no false settlement")
    caps={"primary":20,"shield":3,"missiles":2}
    initial,final=r["initial"],r["final"];valid_state(initial,caps);valid_state(final,caps)
    require(initial=={"primary":rank,"shield":0,"missiles":2,"score":0} and final["primary"]==r["end_tier"],"actual resource stock")
    gain=Counter();state=dict(primary=rank,shield=0)
    timeline=[(e["step"],0,e) for e in r["all_contacts"]]+[(e["step"],1,e) for e in r["all_pickups"]]
    for step,kind,e in sorted(timeline,key=lambda e:(e[0],e[1])):
        require(0<step<=steps,"resource clock")
        if kind==0:
            require((e["before"],e["shield_before"])==(state["primary"],state["shield"]),"contact continuity")
            state.update(primary=e["after"],shield=e["shield_after"])
        else:
            validate_pickup(e,caps)
            require(all(e["before"][k]==state[k] for k in state),"pickup continuity")
            state.update({k:e["after"][k] for k in state})
            gain["missiles"]+=e["after"]["missiles"]-e["before"]["missiles"]
    require(all(final[k]==v for k,v in state.items()) and initial["missiles"]+gain["missiles"]-r["secondary_spent"]==final["missiles"],"actual resource conservation incl aggregate paid stock")
    slots={s["slot"]:s["model"] for s in r["source_slots"]}
    actors={e["serial"]:e for e in r["actor_rows"]}
    require(slots and len(slots)==len(r["source_slots"]) and len(actors)==len(r["actor_rows"]) and all(a["id"] in slots and slots[a["id"]]==a["model"] and a["hp"]>0 and a["radius"]>0 and 0<a["step"]<=steps and 0<=a["targetable_ticks"]<=steps-a["step"]+1 and a["wave"]==p["index"] for a in actors.values()),"actual admitted actor targetable samples")
    hits=r["hp_events"];primary=r["primary_hits"];kills=r["kill_events"]
    require(len(hits)==r["accepted_enemy_hit_events"] and len(primary)==r["primary_projectile_damage_events"] and len(kills)==r["kills"],"actual damage/callback/kill observation counts")
    actual_hp={a["serial"]:a["hp"] for a in actors.values()}
    first={};lethal={};actual_damage=Counter()
    for e in hits:
        a=actors.get(e["serial"])
        require(a and a["id"]==e["id"] and e["wave"]==a["wave"] and a["step"]<=e["step"]<=steps and 0<=e["hp"]<actual_hp[e["serial"]],"actual enemy HP decrease (selected nonhealing packets)")
        actual_hp[e["serial"]]=e["hp"];first.setdefault(e["serial"],e["step"])
        actual_damage[(e["step"],e["id"])]+=1
        if e["hp"]==0:
            require(e["serial"] not in lethal,"unique lethal damage")
            lethal[e["serial"]]=e["step"]
    observed_primary=Counter((e["step"],e["id"]) for e in primary)
    require(all(actual_damage[k]>=n for k,n in observed_primary.items()),"primary callback matched actual HP event")
    require(len(kills)==len(lethal) and all(lethal.get(e["serial"])==e["step"] for e in kills),"actual kill receipt matches lethal damage")
    bolts={o["serial"]:o for o in r["actual_bolts"]}
    require(len(bolts)==len(r["actual_bolts"])==r["bolt_commits"] and all(o["valid"] and o["source"] and 0<o["step"]<=steps for o in bolts.values()),"actual unique sourced hostile bolts")
    for e in r["all_contacts"]:
        if e["id"].startswith("bolt:"):
            require(e["serial"] in bolts and bolts[e["serial"]]["step"]<=e["step"],"physical accepted bolt source")
    util=r["utility"]
    require(util==dict(version=1,id="" if i<2 else FITS[i]["utility"],path="" if i<2 else "A",rank=1),"actual admitted utility rank (not primary tier)")
    require((r["initial_width"],r["initial_steering"])==(.95 if i==2 else 1,1.25 if i==3 else 1),"actual admitted utility effect")
    samples=r["utility_samples"]
    require(sum(s["ticks"] for s in samples)==steps and all(s["rank"] in range(1,6) and s["ticks"]>0 and s["width"]==([.95,.93,.9,.85,.8][s["rank"]-1] if i==2 else 1) and s["steering"]==([1.25,1.27,1.3,1.32,1.35][s["rank"]-1] if i==3 else 1) for s in samples),"observed utility effect samples")
    examples=r["launch_examples"]
    require(len(examples)==min(12,r["primary_volley_events"]) and all(18<e["step"]<=steps and e["launch_tier"]==e["tier"] and e["speed"]==800 and e["payload"]>0 and abs(math.hypot(*e["direction"])-1)<.001 for e in examples),"actual launch geometry witnesses")
    if i:
        for e in examples:
            tier=e["tier"];heading=math.degrees(math.atan2(e["direction"][0],-e["direction"][1]));dx=e["position"][0]-e["muzzle"][0]
            options=[6+3*tier] if tier<=3 else ([17,10] if tier==5 else ([17,12,7,8] if tier>=6 else [17]))
            require(abs(abs(dx)-6)<.001 and dx*heading>0 and any(abs(abs(heading)-a*e["width"])<.001 for a in options),"actual Crossline offset and ranked angle")
    delay=[(lethal[s]-first[s])/60 for s in lethal]
    first_entry=[(first[s]-actors[s]["step"])/60 for s in first]
    return {"cohort":c,"fit_index":i,"route":route,"packet":packet,"mode":mode,"fit":r["fit"],"stage":r["stage"],"seconds":r["seconds"],"kills":r["kills"],"contacts":r["unshielded_contacts"]+r["shields_spent"],"shield_absorbed":r["shields_spent"],"primary_callbacks":len(primary),"volley_callbacks":r["primary_volley_events"],"enemy_hp_events":len(hits),"hostile_bolts":len(bolts),"secondary_spent":r["secondary_spent"],"end_tier":r["end_tier"],"targetable_actor_ticks":sum(a["targetable_ticks"] for a in actors.values()),"median_entry_to_first_hit_s":statistics.median(first_entry) if first_entry else None,"median_first_hit_to_kill_s":statistics.median(delay) if delay else None,"first_launch_angle":abs(math.degrees(math.atan2(examples[0]["direction"][0],-examples[0]["direction"][1]))) if examples else None,"packet_debit_q":p["debit_q"],"initial_width":r["initial_width"],"initial_steering":r["initial_steering"]}


def load_logs(path):
    rows=[]
    for f in sorted(path.glob("*/flight.log")):
        lines=f.read_text().splitlines();cohort=int(f.parent.name.split("-")[-1])
        require((f.parent/"exit").read_text().strip()=="0" and lines.count(f"FITTING_COMPLETE cohort={cohort} rows=4 failures=0")==1 and not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:","FAIL")) for l in lines),"actual clean completed source process")
        actual=[json.loads(l.removeprefix("FITTING_ROW ")) for l in lines if l.startswith("FITTING_ROW ")]
        require(len(actual)==4 and all(e["cohort"]==cohort for e in actual),"actual cohort receipt count")
        rows.extend(actual)
    return rows


def summarize(rows):
    results=[validate(r) for r in rows]
    index={(r["cohort"],r["fit_index"]):r for r in rows}
    require(len(rows)==24 and set(index)=={(c,i) for c in range(6) for i in range(4)},"complete exact unique cohort matrix")
    keys=("source_signature","base_signature","certificate_hash","source_slots","packet_receipt","derived_seed","rank")
    for c in range(6):
        require(all(all(index[c,i][k]==index[c,0][k] for k in keys) for i in range(4)),"exact same-source fitting contrast")
    for dense,stress in ((1,2),(4,5)):
        require(all(index[dense,0][k]==index[stress,0][k] for k in ("derived_seed","base_signature","source_slots")) and index[stress,0]["packet_receipt"]["debit_q"]>=index[dense,0]["packet_receipt"]["debit_q"],"actual regular/stress parent and roster")
    return sorted(results,key=lambda r:(r["cohort"],r["fit_index"]))


if __name__=="__main__":
    p=argparse.ArgumentParser();p.add_argument("--logs",type=Path,required=True)
    a=p.parse_args();print(json.dumps(summarize(load_logs(a.logs)),indent=2,sort_keys=True))

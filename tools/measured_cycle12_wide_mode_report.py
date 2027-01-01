"""Reconcile C12 two-sector fixed-policy, primary and actual mode evidence."""
import argparse
import hashlib
import json
import re
from collections import Counter
from pathlib import Path
from measured_cycle03_natural_terminal_report import chance,sample
from measured_cycle02_route_resource_report import validate_fifo,validate_pickup,valid_state,values,validate_budget
from l22_sector_entry_report import validate_contact_receipts

COHORTS={
    0:("Normal","orbital_defense",2201,"pulse_cannon","forecast_continuous",3,"warden_encounter",0.3),
    1:("Normal","orbital_defense",2201,"crossline_cannon","forecast_continuous",3,"warden_encounter",0.3),
    2:("Bullet Hell","orbital_defense",2201,"pulse_cannon","forecast_continuous",3,"warden_encounter",0.3),
    3:("Bullet Hell","orbital_defense",2201,"crossline_cannon","forecast_continuous",3,"warden_encounter",0.3),
    4:("Bullet Hell ×2","orbital_defense",2201,"pulse_cannon","forecast_continuous",3,"warden_encounter",0.3),
    5:("Bullet Hell ×2","orbital_defense",2201,"crossline_cannon","forecast_continuous",3,"warden_encounter",0.3),
    6:("Normal","dead_colony",2202,"pulse_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    7:("Normal","dead_colony",2202,"crossline_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    8:("Bullet Hell","dead_colony",2202,"pulse_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    9:("Bullet Hell","dead_colony",2202,"crossline_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    10:("Bullet Hell ×2","dead_colony",2202,"pulse_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    11:("Bullet Hell ×2","dead_colony",2202,"crossline_cannon","forecast_continuous",6,"foundry_sentinel",0.3),
    12:("Normal","orbital_defense",2201,"crossline_cannon","body_aware",3,"warden_encounter",0.3),
    13:("Normal","dead_colony",2202,"crossline_cannon","body_aware",6,"foundry_sentinel",0.3),
}


def require(ok,label):
    if not ok:
        raise ValueError(label)


def validate(r):
    i=r["cohort"]
    require(i in COHORTS,"cohort")
    mode,route,root,primary,policy,rank,boss,lead=COHORTS[i]
    require(tuple(r[k] for k in ("mode","route","root","primary","policy","rank"))==(mode,route,root,primary,policy,rank) and r["forecast_lead"]==lead,"exact cohort")
    require(r["fit"]=={"primary":primary,"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"},"fit contract")
    root_hex=f"{root:032x}"
    director="normal_campaign_contract_v1" if mode=="Normal" else "bullet_campaign_contract_v1"
    prefix="" if mode=="Normal" else "bullet_campaign:"
    def stream(domain):
        return str(int(hashlib.sha256(f"starfall:attempt:1:{prefix+domain}:{root_hex}".encode()).hexdigest()[:15],16))
    require(r["derived_seed"]=={"root":root_hex,"director":director,"enemy":stream("attack"),"loot":stream("recovery")} and r["seed"]==root_hex,"independent actual seed derivation")
    require(r["pressure_revision"]==20 and r["failures"]==0 and r["style"]=="n04_priority" and r["mouse"],"scope")
    require(all(re.fullmatch(r"[a-f0-9]{64}",r[k]) for k in ("source_signature","certificate_hash")) and r["certified"] and len(r["certified"])==len(set(r["certified"])),"actual source proof")
    validate_fifo(r["reaction"],r["seconds"]);steps=r["reaction"]["submitted"]
    route_cap=30 if mode in ("Expert","Expert Bullet Hell") else 20
    caps={"primary":route_cap,"shield":3,"missiles":2}
    state=dict(r["initial"]);valid_state(state,caps);valid_state(r["final"],caps)
    require(state=={"primary":rank,"shield":0,"missiles":2,"score":0},"authored full-route entry")
    full_contacts=r["all_contacts"];full_pickups=r["all_pickups"]
    require(len(full_contacts)==r["hits"],"full-route accepted contact count")
    verify=dict(r,unfinished=r["alive"] and not r["clear"],unshielded_contacts=sum(not c["absorbed"] for c in full_contacts),hazard_observation={"accepted_contacts":full_contacts})
    validate_contact_receipts(verify)
    timeline=[(c["step"],0,c) for c in full_contacts]+[(p["step"],1,p) for p in full_pickups]
    for _,kind,e in sorted(timeline,key=lambda e:(e[0],e[1])):
        require(0<=e["step"]<=steps,"full-route resource event clock")
        if kind==0:
            require((state["primary"],state["shield"])==(e["before"],e["shield_before"]),"full-route contact ledger")
            state.update(primary=e["after"],shield=e["shield_after"])
        else:
            validate_pickup(e,caps)
            require(values(state)==values(e["before"]),"full-route pickup ledger")
            state.update(e["after"])
    require(values(state)==values(r["final"]) and state["primary"]==r["end_tier"],"full-route resource reconciliation")
    all_bolts={b["serial"]:b for b in r["all_bolts"]}
    require(len(all_bolts)==len(r["all_bolts"]) and all(b["source_valid"] and 0<=b["step"]<=steps and b["source"] for b in all_bolts.values()),"actual unique full-route sourced hostile bolts")
    for c in full_contacts:
        if c["id"].startswith("bolt:"):
            b=all_bolts.get(c["serial"])
            require(b is not None and b["step"]<=c["step"] and c["id"]==f'bolt:{b["serial"]}',"accepted physical bolt source")
    held=r["fire_held_ticks"];sampled=r["sample_ticks"];volleys=r["primary_volley_counts"]
    require(len(held)==len(sampled)==len(volleys)==2 and sum(sampled)==steps and all(0<=h<=n for h,n in zip(held,sampled)) and 0<=volleys[1]<=volleys[0],"observed primary hold/volley census")
    packet_count=validate_budget(dict(r,outcome=r["stage"]))
    changes=r.get("body_avoidance_changes",0);example=r.get("body_example",{})
    require(isinstance(changes,int) and 0<=changes<=steps and (not changes or policy=="body_aware") and bool(changes)==bool(example),"matched visible body diagnostic only")
    if changes:
        require(0<=example["step"]<steps and 72<=example["reference"]<=648 and 72<=example["alternative"]<=648 and abs(example["reference"]-example["alternative"])>.01 and bool(example["bodies"]),"visible body request example")
        for b in example["bodies"]:
            require(b["actor"] and b["serial"]>=0 and b["eta"] in (.3,.45,.6,.75) and b["radius"]>0 and abs(b["position"][0]+b["velocity"][0]*b["eta"]-b["x"])<.001 and abs(b["position"][1]+b["velocity"][1]*b["eta"]-example["ship"][1])<=b["radius"]+.001,"visible body linear sample")
    extras={"body_avoidance_changes":changes,"forecast_lead":lead,"entry_tier":rank,"all_bolts":len(all_bolts),"packets_settled":packet_count,"source_q":r["source_q"],"settled_q":r["settled_q"],"primary_volley_counts":volleys,"fire_held_ticks":held,"sample_ticks":sampled,"contacts_absorbed":r["shields_spent"],"contact_causes":dict(Counter(c["cause"] for c in full_contacts)),"pickups":dict(Counter(str(p["kind"]) for p in full_pickups))}
    entry,end=r["entry"],r["ending"]
    if not entry:
        require(not end and not r["clear"] and (r["stage"]=="defeat" and not r["alive"] or r["stage"]=="censored" and r["alive"] and steps==72000),"preboss outcome")
        require(all(not r[k] for k in ("part_damage","boss_launches","boss_curves","boss_contacts","boss_pickups","recovery_trace","physical_recovery","exposure_changes","phase_ticks","exposure_ticks","pressure_rails","recovery_requests")),"no fabricated boss events before actual entry")
        return {"cohort":i,"route":route,"mode":mode,"policy":policy,"primary":primary,"stage":r["stage"],"seconds":r["seconds"],"boss_seconds":0,"entry_rank":None,"end_rank":r["end_tier"],"entry_hp":[],"end_hp":[],"hits":r["hits"],"boss_hits":0,"boss_hit_causes":{},"damage_events":0,"components_destroyed":0,"boss_bolts":0,"curves":0,"phase_ticks":{},"exposure_ticks":{},"recovery_decisions":0,"physical_offers":0,"removals":{},"recovery_requested":0,"salvage":"","intact":[],**extras}
    require(end and Path(entry["scene"]).stem==boss and entry["recovery"] and entry["rank"]>0 and entry["cap"]==route_cap,"actual boss admission")
    require(sampled==[entry["step"],steps-entry["step"]],"actual approach and boss sample boundaries")
    require(r["boss_contacts"]==[c for c in full_contacts if c["step"]>=entry["step"]] and r["boss_pickups"]==[p for p in full_pickups if p["step"]>=entry["step"]],"actual boss contacts and pickups subset")
    require(0<entry["step"]<steps and abs(entry["time"]-entry["step"]/60)<.001 and abs(entry["time"]-r["preboss"])<.001 and abs(r["boss_seconds"]-(steps-entry["step"])/60)<.001,"natural terminal timing")
    hp=entry["hp"].copy()
    require(len(hp)==len(end["hp"]) and all(h>0 for h in hp),"actual starting HP")
    destroyed={};prior=entry["step"]
    for d in r["part_damage"]:
        p=d["part"]
        require(0<=p<len(hp) and prior<=d["step"]<=steps and d["before"]==hp[p] and 0<=d["after"]<d["before"] and d["destroyed"]==(d["after"]==0),"physical component HP chain")
        hp[p]=d["after"];prior=d["step"]
        if d["destroyed"]:
            require(p not in destroyed,"one part destruction")
            destroyed[p]=d
    require(hp==end["hp"] and end["rank"]==r["end_tier"],"final component stock")
    require(r["settled_q"]==r["source_q"]>0,"settled source budget at terminal")
    stage=r["stage"]
    if stage=="clear":
        require(r["clear"] and r["alive"] and not r["timeout"] and hp[0]==0 and end["outcome"]==3,"genuine core clear")
        require(set(end["survivors"])=={int(p) for p in entry["salvage_ids"] if hp[int(p)]>0},"actual intact salvage")
        require(set(end["offered_salvage"])<=set(end["survivors"]) and bool(end["confirmed_id"])==bool(end["offered_salvage"]),"eligible salvage confirmation")
        if end["confirmed_id"]:
            require(end["confirmed_id"] in {entry["salvage_ids"][str(p)] for p in end["offered_salvage"]} and end["confirmed_id"] in end["pending"],"selected intact actual salvage")
    elif stage=="censored":
        require(not r["clear"] and r["alive"] and r["timeout"] and steps==72000 and end["outcome"]==0 and hp[0]>0 and not end["confirmed_id"],"alive censor not defeat")
    elif stage=="defeat":
        require(not r["clear"] and not r["alive"] and not r["timeout"] and end["outcome"]==1 and not end["pending"],"genuine fatal terminal")
    else:raise ValueError("unknown stage")
    if stage!="censored":require(not end["recovery_remaining"],"terminal cleanup")
    previous=entry["step"]-1;last=None
    for e in r["exposure_changes"]:
        require(previous<e["step"]<=steps and len(set(e["open"]))==len(e["open"]) and all(0<=p<len(hp) for p in e["open"]) and e["open"]!=last,"actual exposure changes")
        previous,last=e["step"],e["open"]
    require(r["exposure_changes"] and r["exposure_changes"][0]["step"]==entry["step"],"initial exposure")
    require(all(isinstance(t,int) and t>0 for t in r["phase_ticks"].values()) and sum(r["phase_ticks"].values())==steps-entry["step"],"actual boss phase samples")
    expected=Counter()
    for j,e in enumerate(r["exposure_changes"]):
        until=r["exposure_changes"][j+1]["step"] if j+1<len(r["exposure_changes"]) else steps
        for p in e["open"]:
            expected[str(p)]+=until-e["step"]
    require({k:v for k,v in expected.items() if v>0}==r["exposure_ticks"],"exposure sample reconciliation")
    bolts={b["serial"]:b for b in r["boss_launches"]}
    require(len(bolts)==len(r["boss_launches"]) and all(b["serial"] in all_bolts and (b["step"],b["source"],b["source_kind"],b["source_valid"])==tuple(all_bolts[b["serial"]][k] for k in ("step","source","source_kind","source_valid")) for b in bolts.values()),"unique actual boss bolts within full-route census")
    for b in bolts.values():
        require(b["source_valid"] and b["source_kind"] in (1,2) and b["source"].startswith(("iron_warden" if boss=="warden_encounter" else boss)+"/") and b["position"]==b["anchor"] and entry["step"]<=b["step"]<=steps,"physical boss source")
    for v in r["boss_curves"]:
        require(v["valid"] and v["source"].startswith(("iron_warden" if boss=="warden_encounter" else boss)+"/") and v["kind"] in (1,2) and v["origin"]==v["anchor"] and sum(b["curve"] and (b["source"],b["at"],b["anchor"],b["step"])==(v["source"],v["at"],v["anchor"],v["step"]) for b in bolts.values())==1,"actual curve commitment to physical bolt")
    require(len(r["boss_curves"])==sum(b["curve"] for b in bolts.values()),"complete boss curve claims")
    contacts=r["boss_contacts"]
    require(len(contacts)<=r["hits"],"boss contact subset")
    previous=entry["step"]-1;seen=set()
    for c in contacts:
        require(previous<c["step"]<=steps and c["id"] not in seen and c["source"] in range(6),"unique actual accepted boss contact")
        previous=c["step"];seen.add(c["id"])
        require((c["shield_before"]>0 and c["shield_after"]==c["shield_before"]-1 and c["after"]==c["before"] and not c["fatal"]) if c["absorbed"] else (c["shield_before"]==c["shield_after"]==0 and c["after"]==max(1,c["before"]-1) and c["fatal"]==(c["before"]==1)),"actual contact resource semantics")
        # A previous-wave bolt can persist into the boss; distinguish
        # physical terminal-launched objects from those carry-over sources.
        if c["id"].startswith("bolt:") and c["serial"] in bolts:
            require(c["id"]==f'bolt:{c["serial"]}' and bolts[c["serial"]]["step"]<=c["step"],"actual boss bolt contact")
    caps={"primary":entry["cap"],"shield":3,"missiles":2}
    state=dict(entry["resources"]);valid_state(state,caps);valid_state(end["resources"],caps)
    require(state["primary"]==entry["rank"] and end["resources"]["primary"]==end["rank"],"boss rank resource")
    timeline=[(c["step"],0,c) for c in contacts]+[(p["step"],1,p) for p in r["boss_pickups"]]
    for _,kind,e in sorted(timeline,key=lambda e:(e[0],e[1])):
        if kind==0:
            require((state["primary"],state["shield"])==(e["before"],e["shield_before"]),"boss contact ledger")
            state.update(primary=e["after"],shield=e["shield_after"])
        else:
            validate_pickup(e,caps)
            require(values(state)==values(e["before"]),"boss pickup ledger")
            state.update(e["after"])
    require(values(state)==values(end["resources"]),"final boss resources")
    rows=r["pressure_rails"]
    require(len({x["serial"] for x in rows})==len(rows) and all(x["left"]<x["right"] and 0<=x["overlap_ticks"]<=x["ticks"] for x in rows),"physical active rail samples")
    decisions={};removed={}
    for rec in r["recovery_trace"]:
        token=rec["id"]
        if "removed" in rec:
            require(token in decisions and decisions[token]["offered"] and token not in removed and rec["step"]>=decisions[token]["step"] and rec["removed"] in ("missed","collected","fatal","victory","retry"),"actual physical removal")
            removed[token]=rec
        else:
            p=rec["part"]
            require(p>0 and p in destroyed and token not in decisions and not any(x["offered"] for x in decisions.values()),"unique component opportunity")
            require(token==f"terminal-part-recovery/v1/{boss}/{p}" and rec["source_position"]==destroyed[p]["center"] and rec["step"]==destroyed[p]["step"],"exact lethal component drop origin")
            expected=chance(entry["expected_centi"],rec["rank"],entry["cap"])
            require(rec["chance"]==expected and rec["offered"]==(sample(entry["loot_seed"],token)*10000<expected*2**32),"deterministic recovery decision")
            decisions[token]=rec
    physical={p["source"]:p for p in r["physical_recovery"]}
    require(len(physical)==len(r["physical_recovery"]) and set(physical)=={k for k,v in decisions.items() if v["offered"]},"actual physical offer")
    require(set(removed)<=set(physical) and (set(removed)==set(physical) or stage=="censored" and end["recovery_remaining"]),"physical offer lifecycle")
    for token,p in physical.items():
        rec=decisions[token]
        require(p["physical"] and p["kind"]==0 and p["birth"]==rec["source_position"] and p["first_step"]==rec["step"] and p["last_step"]<=removed.get(token,{"step":steps})["step"],"physical drop born at destroyed part")
        if token in removed and removed[token]["removed"]=="collected":
            require(any(a["kind"]==0 and a["step"]==removed[token]["step"] and a["after"]["primary"]==min(entry["cap"],a["before"]["primary"]+1) for a in r["boss_pickups"]),"physical collection awards temporary rank")
    requested=r["recovery_requests"]
    require(not requested or policy=="recovery_focus","ordinary boss policy unchanged")
    for token,e in requested.items():
        p=physical.get(token)
        require(p is not None and e["source"]==token and p["first_step"]<=e["first_step"]<=e["last_step"]<=p["last_step"] and e["count"]>0 and -210<=e["example"]["position"][1]-e["example"]["ship"][1]<=26,"visible physical recovery requested")
    gate_events=r["gate_events"]
    for g in gate_events:
        if g["kind"]=="terminal_recovered":
            require(stage=="clear" and g["module"]==end["confirmed_id"] and g["part"] in end["survivors"] and any(e["kind"]=="committed" and e["module"]==g["module"] and e["serial"]==g["demonstration_serial"] for e in gate_events),"terminal salvage requires genuine earlier signature")
    return {"cohort":i,"route":route,"mode":mode,"policy":policy,"primary":primary,"stage":stage,"seconds":r["seconds"],"boss_seconds":r["boss_seconds"],"entry_rank":entry["rank"],"end_rank":end["rank"],"entry_hp":entry["hp"],"end_hp":hp,"hits":r["hits"],"boss_hits":len(contacts),"boss_hit_causes":dict(Counter(c["cause"] for c in contacts)),"damage_events":len(r["part_damage"]),"components_destroyed":sum(p>0 for p in destroyed),"boss_bolts":len(bolts),"curves":len(r["boss_curves"]),"phase_ticks":r["phase_ticks"],"exposure_ticks":r["exposure_ticks"],"recovery_decisions":len(decisions),"physical_offers":len(physical),"removals":{k:x["removed"] for k,x in removed.items()},"recovery_requested":sum(e["count"] for e in requested.values()),"salvage":end["confirmed_id"],"intact":end["survivors"],**extras}


def load_logs(path):
    rows=[]
    for f in sorted(path.glob("*/flight.log")):
        lines=f.read_text().splitlines()
        require((f.parent/"exit").read_text().strip()=="0" and not any(l.startswith(("ERROR:","SCRIPT ERROR:","WARNING:","FAIL")) for l in lines),"clean completed actual process")
        actual=[l.removeprefix("WIDE_ROW ") for l in lines if l.startswith("WIDE_ROW ")]
        require(len(actual)==1,"one actual row")
        r=json.loads(actual[0]);require(lines.count(f'WIDE_COMPLETE cohort={r["cohort"]} rows=1 failures=0')==1,"actual completion")
        rows.append(r)
    return rows


def summarize(rows):
    results=[validate(r) for r in rows]
    require(len(rows)==len(COHORTS) and {r["cohort"] for r in rows}==set(COHORTS),"complete unique cohorts")
    index={r["cohort"]:r for r in rows}
    for left,right in ((0,1),(2,3),(4,5),(6,7),(8,9),(10,11)):
        require(all(index[left][k]==index[right][k] for k in ("source_signature","certificate_hash","certified","source_q","root","route","mode","rank","derived_seed")),"exact matched primary source")
    for reference,control in ((1,12),(7,13)):
        require(all(index[reference][k]==index[control][k] for k in ("source_signature","certificate_hash","certified","source_q","root","route","mode","rank","derived_seed","fit")),"exact matched visible body control")
    for base,stress in ((2,4),(3,5),(8,10),(9,11)):
        require(index[base]["derived_seed"]==index[stress]["derived_seed"] and index[stress]["source_q"]>=index[base]["source_q"],"actual derived stress seed/source")
    return sorted(results,key=lambda r:r["cohort"])


if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--logs",type=Path,required=True)
    a=p.parse_args()
    print(json.dumps(summarize(load_logs(a.logs)),indent=2,sort_keys=True))

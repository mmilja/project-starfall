#!/usr/bin/env python3
"""Validate actual paid resource transitions and natural rank facts; no synthetic grants."""
import argparse
import math
import re
from collections import Counter
from pathlib import Path

from l12_bullet_stress_report import require, read_rows
from l22_sector_entry_report import validate_contact_receipts

COHORTS=(
    ("orbital_defense","Normal",1501,3,"missile_burst","B","standard_shield","Stock"),
    ("orbital_defense","Normal",1501,3,"missile_burst","B","standard_shield","B"),
    ("orbital_defense","Normal",1501,3,"interceptor_pod","B","warden_shield_core","B"),
    ("dead_colony","Bullet Hell",1502,6,"rail_capacitor","B","quick_charge_cell","B"),
)
RES=("primary","shield","missiles")
STABLE=("source_signature","certificate_hash","certified","unchanged","source_q","pressure_revision")


def values(s):return tuple(s[k] for k in RES)


def valid_state(s,caps):
    require(isinstance(s,dict) and set(s)==set(RES)|{"score"} and all(type(s[k]) is int for k in s),"Invalid resource snapshot")
    require(1<=s["primary"]<=caps["primary"] and 0<=s["shield"]<=caps["shield"] and 0<=s["missiles"]<=caps["missiles"] and s["score"]>=0,"Impossible resource capacity")


def validate_fifo(t,seconds):
    fields=("delay_ticks","submitted","applied","pending","violations","first_applied_tick","min_delay","max_delay")
    require(all(type(t.get(k)) is int for k in fields) and t["submitted"]>0 and abs(seconds-t["submitted"]/60)<=.001,"Bad actual FIFO duration")
    applied=max(0,t["submitted"]-18); first=18 if applied else -1
    require(t["delay_ticks"]==18 and t["violations"]==0 and t["applied"]==applied and t["pending"]==min(18,t["submitted"]) and all(t[k]==first for k in ("first_applied_tick","min_delay","max_delay")),"Wrong observed 300ms timing")


def validate_pickup(p,caps):
    require(type(p["kind"]) is int and p["kind"] in range(4),"Invalid accepted pickup kind")
    b,a=p["before"],p["after"];valid_state(b,caps);valid_state(a,caps)
    expected=b.copy()
    if p["kind"]==0:
        if b["primary"]<caps["primary"]:expected["primary"]+=1
        else:expected["score"]+=50
    elif p["kind"]==1:
        require(b["shield"]<caps["shield"],"Overcap shield was incorrectly collected")
        expected["shield"]+=1
    elif p["kind"]==2:expected["missiles"]=min(caps["missiles"],b["missiles"]+1)
    else:expected["score"]+=50
    require(a==expected,"Pickup credited wrong resource or exceeded cap")


def validate_ledger(r):
    caps=r["caps"]
    require(set(caps)==set(RES) and all(type(v) is int for v in caps.values()) and caps["primary"] in (20,30) and caps["shield"]==3 and caps["missiles"]>0,"Unexpected resource caps")
    initial,final=r["initial"],r["final"]
    valid_state(initial,caps);valid_state(final,caps)
    require(initial["primary"]==r["rank"] and initial["shield"]==0 and initial["missiles"]==caps["missiles"] and initial["score"]==0,"Invalid entry resource state")
    changes,pickups,contacts,commands=(r[k] for k in ("resource_changes","pickup_receipts","contact_receipts","secondary_commands"))
    horizon=round(r["seconds"]*60)
    for items in (changes,pickups,contacts,commands):
        steps=[e["step"] for e in items]
        require(all(type(s) is int and 0<=s<=horizon for s in steps) and steps==sorted(steps),"Resource event step outside observed route or unordered")
    previous=values(initial)
    for change in changes:
        b,a=change["before"],change["after"];valid_state(b,caps);valid_state(a,caps)
        require(values(b)==previous and values(a)!=values(b),"Unexplained resource discontinuity or empty change")
        previous=values(a)
    require(previous==values(final),"Final observed resources do not reconcile")
    used=set()
    def consume(predicate,description):
        matches=[i for i,t in enumerate(changes) if i not in used and predicate(t)]
        require(len(matches)==1,description)
        used.add(matches[0])
    counts=Counter()
    for p in pickups:
        validate_pickup(p,caps);counts[f"pickup_{p['kind']}"]+=1
        b,a=p["before"],p["after"]
        if values(b)!=values(a):
            consume(lambda t:t["step"]==p["step"] and t["before"]==b and t["after"]==a,"Accepted pickup lacks exact one resource transition")
        for k in RES: counts[k+"_gain"]+=a[k]-b[k]
    observed_hits=sum(not e["absorbed"] for e in contacts)
    observed_absorbed=len(contacts)-observed_hits
    require(r["hits"]==len(contacts) and r["shields_spent"]==observed_absorbed,"Accepted contact totals disagree")
    # Prefix is never a full-route victory; 'unfinished' is passed only to
    # the existing contact-receipt validator's alive/terminal algebra.
    validate_contact_receipts(dict(r,clear=False,unfinished=r["alive"],unshielded_contacts=observed_hits,
                                   hazard_observation={"accepted_contacts":contacts}))
    for c in contacts:
        if c["before"]!=c["after"] or c["shield_before"]!=c["shield_after"]:
            consume(lambda t:t["step"]==c["step"] and (t["before"]["primary"],t["after"]["primary"],t["before"]["shield"],t["after"]["shield"])==(c["before"],c["after"],c["shield_before"],c["shield_after"]) and t["before"]["missiles"]==t["after"]["missiles"],"Accepted contact lacks exact one tier/shield transition")
        counts["primary_loss"]+=c["before"]-c["after"];counts["shield_loss"]+=c["shield_before"]-c["shield_after"]
    last=-180
    interceptor=r["fit"]["secondary"]=="interceptor_pod"
    for command in commands:
        require(all(type(command[k]) is int for k in ("decided","applied","step","ammo_before")) and command["applied"]==command["decided"]+18==command["step"] and command["decided"]-last>=180 and 0<=command["ammo_before"]<=caps["missiles"],"Invalid actual delayed secondary command")
        last=command["decided"]
        expected_step=command["step"]+int(interceptor)
        if command["ammo_before"]>0:
            consume(lambda t:t["step"]==expected_step and t["before"]["missiles"]==command["ammo_before"] and t["after"]["missiles"]==command["ammo_before"]-1 and t["before"]["primary"]==t["after"]["primary"] and t["before"]["shield"]==t["after"]["shield"],"Paid input lacks exact one missile spend")
            counts["missiles_loss"]+=1
        else:counts["unpaid_commands"]+=1
    require(len(used)==len(changes),"Unexplained/duplicated resource change")
    require(all(initial[k]+counts[k+"_gain"]-counts[k+"_loss"]==final[k] for k in RES),"Physical receipt resource conservation failed")
    counts.update(unshielded=observed_hits,absorbed=observed_absorbed,commands=len(commands))
    return counts


def validate_ranks(r):
    initial=r["initial_ranks"]; final=r["final_ranks"]; previous=initial
    require(initial=={"secondary_rank":1,"secondary_consumed":[],"utility_rank":1,"utility_accepted":[]},"Injected rank credit")
    facts={(f["step"],f["wave"],f["kind"],f["source"]) for f in r["proof_facts"]}
    require(all(type(step) is int and 0<=step<=round(r["seconds"]*60) and kind in ("clear","priority","defeat") and wave and (source if kind!="clear" else not source) for step,wave,kind,source in facts),"Invalid authored proof fact")
    rules={e["id"]:(e["wave"],"defeat" if e["kind"]=="priority" else e["kind"],e["source"]) for e in r["proof_rules"]["secondary"]}
    require(len(rules)==4 and len(set(rules.values()))==4,"Invalid secondary proof manifest")
    uw=r["proof_rules"]["utility_waves"];up=r["proof_rules"]["utility_priority"]
    require(len(set(uw))==len(uw)==2 and len(up)==2,"Invalid utility proof manifest")
    utility={**{f"clear:{w}":(w,"clear","") for w in uw},**{f"priority:{w}":(w,"priority",s) for w,s in up.items()}}
    step=0
    for event in r["rank_changes"]:
        current=event["state"];s=event["step"]
        require(type(s) is int and step<s<=round(r["seconds"]*60),"Unordered module settlement")
        step=s
        for key,tokens,table in (("secondary_rank","secondary_consumed",rules),("utility_rank","utility_accepted",utility)):
            pset,cset=set(previous[tokens]),set(current[tokens])
            require(len(cset)==len(current[tokens]) and pset<=cset and cset<=set(table),"Duplicate/revoked/unknown milestone token")
            require(type(current[key]) is int and previous[key]<=current[key]<=5,"Impossible or regressed module rank")
            added=cset-pset
            for token in added:require((s,*table[token]) in facts,"Rank token lacks same-step actual authored clear, defeat or early-priority fact")
            expected=previous[key]+len(added)
            if key=="secondary_rank" and not r["alive"] and s==round(r["seconds"]*60):
                require(current[key]==previous[key],"Fatal step incorrectly granted secondary rank")
            else:require(current[key]==expected,"Rank increment differs from authored facts")
        previous=current
    require(previous==final,"Final module rank is not independently observed")
    if r["fit"]["utility_path"]=="Stock":require(final["utility_rank"]==1 and not final["utility_accepted"],"Stock unexpectedly earned utility specialization")
    return len(final["secondary_consumed"]),len(final["utility_accepted"])


def validate_budget(r):
    active=None;resolved=committed=0;settled=0;ended=False
    for event in r["budget_events"]:
        require(not ended and all(type(event[k]) is int and event[k]>=0 for k in ("committed_q","resolved_q")) and event["resolved_q"]<=event["committed_q"]<=r["source_q"],"Invalid paid receipt bounds or continuation after loss")
        key=tuple(event[k] for k in ("packet","variant","kind"))
        if event["event"]=="commit":
            require(active is None and event["resolved_q"]==resolved and event["committed_q"]>=committed,"Invalid commit chronology")
            active=key;committed=event["committed_q"]
        elif event["event"] in ("settle","loss"):
            require(active==key and event["committed_q"]==committed and event["resolved_q"]>=resolved,"Receipt settled different paid source")
            if event["event"]=="settle":require(event["resolved_q"]==committed,"Incomplete paid settlement");settled+=1
            else:ended=True
            resolved=event["resolved_q"];active=None
        else:raise ValueError("Unknown paid receipt event")
    require(resolved==r["settled_q"],"Paid Q does not match final actual receipt")
    if r["outcome"]=="boss_entry":require(active is not None and active[2]=="terminal" and r["alive"] and not r["clear"],"Expected actual preboss terminal entry, not victory")
    return settled


def validate_row(r,index):
    route,mode,root,rank,secondary,spath,utility,upath=COHORTS[index]
    require((r["cohort"],r["route"],r["mode"],r["root"],r["rank"])==(index,route,mode,root,rank),"Wrong actual route, root or entry tier")
    require(r["fit"]=={"primary":"pulse_cannon","secondary":secondary,"utility":utility,"secondary_path":spath,"utility_path":upath} and r["primary"]=="pulse_cannon" and r["style"]=="n04_priority" and r["mouse"] is True,"Unexpected actual fit or pilot")
    require(r["pressure_revision"]==20 and all(isinstance(r[k],str) and re.fullmatch(r"[0-9a-f]{64}",r[k]) for k in ("source_signature","certificate_hash")),"Missing exact cyclic route proof")
    require(r["certified"] and len(set(r["certified"]+r["unchanged"]))==len(r["certified"])+len(r["unchanged"]),"Invalid cyclic route census")
    require(r["observation_seconds"]==1200 and 0<r["seconds"]<=1200.001 and r["outcome"] in ("boss_entry","defeat","censored") and ((r["outcome"]=="defeat")== (not r["alive"])) and not r["clear"],"Misclassified route-prefix outcome")
    require(r["outcome"]!="censored" or abs(r["seconds"]-1200)<=.001,"Premature censored observation")
    validate_fifo(r["reaction"],r["seconds"]);validate_fifo(r["secondary_reaction"],r["seconds"])
    require(r["reaction"]==r["secondary_reaction"],"Alternate decision stream timing changed")
    counts=validate_ledger(r);validate_ranks(r);settled=validate_budget(r)
    return counts,settled


def render(inventory):
    lines=["# Current cyclic route resource and natural milestone audit","","All cases retain real certified Lab sources and the sector's actual entry primary rank. The full route is observed only to boss entry, defeat or the explicit 1200-second simulated censor; there is no boss-clear claim. The movement/primary reference pilot and independently delayed paid-secondary decisions both retain exact 300 ms reaction. Pickup and contact signals are reconciled one-to-one with actual resource changes; rank tokens are checked against real same-step authored source facts.","","| Route / mode | Secondary / utility path | Outcome | Seconds | Settled packets | Pickups W/S/M/score | Shield gain/spent | Unshielded | Ammo start/gain/spent/end | Final T/shield | Secondary/utility rank |","|---|---|---|---:|---:|---|---|---:|---|---|---|"]
    totals=Counter()
    for index,r in sorted(inventory.items()):
        counts,settled=validate_row(r,index);totals.update(counts);totals[r["outcome"]]+=1
        p="/".join(str(counts[f"pickup_{k}"]) for k in range(4));fit=r["fit"]
        lines.append(f"|{r['route']} / {r['mode']}|{fit['secondary']} {fit['secondary_path']} / {fit['utility']} {fit['utility_path']}|{r['outcome']}|{r['seconds']:.3f}|{settled}|{p}|{counts['shield_gain']}/{counts['shield_loss']}|{counts['unshielded']}|{r['initial']['missiles']}/{counts['missiles_gain']}/{counts['missiles_loss']}/{r['final']['missiles']}|{r['final']['primary']}/{r['final']['shield']}|{r['final_ranks']['secondary_rank']}/{r['final_ranks']['utility_rank']}|")
    lines += ["",f"Totals across {len(inventory)} route prefixes: {totals['boss_entry']} boss entries, {totals['defeat']} genuine defeats, {totals['censored']} censored; {sum(totals[f'pickup_{k}'] for k in range(4))} actual pickup receipts; {totals['commands']} executed secondary input commands, {totals['missiles_loss']} exact paid spends, {totals['unpaid_commands']} zero-ammo attempts; {totals['shield_gain']} collected shields, {totals['absorbed']} absorbed contacts, {totals['unshielded']} unshielded contacts. Every observed resource delta reconciled and every rank token matched a real authored fact.","The Standard Rig Stock/B pair shares the same ordinary source, primary and Missile Burst B. Other fits broaden the diagnostic; do not infer a single-variable effect or representative campaign fairness."]
    return "\n".join(lines)+"\n"



def validate_supply(r):
    offers=r["authored_supply_offers"]; observed=r["observed_supply"];horizon=round(r["seconds"]*60)
    require(isinstance(offers,list) and isinstance(observed,list),"Missing actual supply census")
    for offer in offers:
        require(offer["kind"] in (1,2) and type(offer["step"]) is int and 0<=offer["step"]<=horizon and len(offer["position"])==2 and all(type(v) in (int,float) and math.isfinite(v) for v in offer["position"]),"Invalid authored supply emission")
        require(isinstance(offer["proof"],str) and offer["proof"] and isinstance(offer["source"],str) and offer["source"],"Missing actual supply source provenance")
    require([p["index"] for p in observed]==list(range(len(observed))),"Duplicate/invalid observed supply object identity")
    matched=set()
    for item in observed:
        require(item["kind"] in (1,2) and all(type(item[k]) is int for k in ("first_step","last_step")) and 0<=item["first_step"]<=item["last_step"]<=horizon,"Invalid observed supply horizon")
        require(type(item["birth_time"]) in (int,float) and math.isfinite(item["birth_time"]) and 0<=item["birth_time"]<=item["first_step"]/60+.001 and len(item["birth"])==2 and all(type(v) in (int,float) and math.isfinite(v) for v in item["birth"]),"Invalid observed physical supply birth")
        require(type(item["min_sampled_distance"]) in (int,float) and math.isfinite(item["min_sampled_distance"]) and item["min_sampled_distance"]>=0,"Invalid sampled supply distance")
        witnesses=[i for i,o in enumerate(offers) if i not in matched and o["kind"]==item["kind"] and o["source"]==item.get("source") and o["proof"]==item.get("proof") and o["position"]==item["birth"] and abs(o["step"]/60-item["birth_time"])<=.001]
        require(len(witnesses)==1,"Observed physical supply lacks unique authored emission")
        matched.add(witnesses[0])
    return Counter(i["kind"] for i in offers),Counter(i["kind"] for i in observed)


def load_route(log,index):
    raw=log.read_text(encoding="utf-8")
    require("Godot Engine v4.7.2.stable.official.ed1daf0bf" in raw and raw.splitlines().count(f"ROUTE_RESOURCE_COMPLETE cohort={index} rows=1 failures=0")==1,"Missing exact complete route receipt")
    require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in raw.splitlines()),"Engine error")
    rows=read_rows(log,"ROUTE_RESOURCE_ROW ");require(len(rows)==1,"Missing/duplicate exact route row")
    validate_row(rows[0],index)
    return rows[0]


def render_counter(baseline,paths):
    repeat,lead=(load_route(path,3) for path in paths)
    require(repeat["forecast_lead"]==0 and lead["forecast_lead"]==.15,"Unexpected counter aim forecast")
    require(all(all(r[k]==baseline[k] for k in STABLE) and r["fit"]==baseline["fit"] for r in (repeat,lead)),"Counter changed exact source or fit")
    repeated=("seconds","outcome","initial","final","contact_receipts","resource_changes","pickup_receipts","secondary_commands","proof_facts","rank_changes","budget_events")
    require(all(repeat[k]==baseline[k] for k in repeated),"Zero-lead supply observer altered actual outcome or receipts")
    lines=["", "## Separate Colony same-source counter and physical supply census", "", "Not blended into the four-route denominator. The zero-lead repeat adds only read-only supply census and must reproduce the ordinary Colony receipts. A separate +0.15-second target forecast changes the test pilot's aim prediction only, retaining the exact 300 ms steering, primary and secondary decision timing.", "", "| Forecast lead | Outcome | Seconds | Unshielded | Ammo paid | Authored S/M emissions | Observed S/M objects | Accepted S/M | Active rail inside ticks |", "|---:|---|---:|---:|---:|---|---|---|---:|"]
    for r in (repeat,lead):
        c,_=validate_row(r,3);offers,observed=validate_supply(r)
        rails=r["rail_witness"];inside=sum(v["inside"] for v in rails.values())
        lines.append(f"|{r['forecast_lead']}|{r['outcome']}|{r['seconds']:.3f}|{c['unshielded']}|{c['missiles_loss']}|{offers[1]}/{offers[2]}|{observed[1]}/{observed[2]}|{c['pickup_1']}/{c['pickup_2']}|{inside}|")
    lines += ["", "Observed physical objects are sampled at step boundaries and may omit a birth/collection entirely inside one step. The authored emission signal and accepted pickup receipt are separately counted; no specific missed pickup or unavoidable contact is inferred solely from sampled distance."]
    return "\n".join(lines)+"\n"

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--logs",type=Path,required=True);parser.add_argument("--out",type=Path,required=True)
    parser.add_argument("--source",required=True);parser.add_argument("--game-tree",required=True)
    parser.add_argument("--partial",action="store_true",help="Only for explicitly absent shards, never incomplete receipts")
    parser.add_argument("--counter-logs",nargs=2,type=Path,metavar=("ZERO_LEAD","FORECAST_LEAD"),help="Separate same-source Colony supply and forecast sensitivity")
    a=parser.parse_args()
    require(re.fullmatch(r"[0-9a-f]{40}",a.source) and re.fullmatch(r"[0-9a-f]{40}",a.game_tree),"Invalid source identity")
    for name,value in (("source.txt",a.source),("game-tree.txt",a.game_tree),("engine.txt","4.7.2.stable.official.ed1daf0bf")):
        require((a.logs/name).read_text(encoding="utf-8").strip()==value,"Incorrect source metadata: "+name)
    inventory={}
    for i in range(len(COHORTS)):
        log=a.logs/f"run{i}"/"flight.log"
        if a.partial and not log.exists():continue
        inventory[i]=load_route(log,i)
    require(bool(inventory) and (a.partial or len(inventory)==len(COHORTS)),"Incomplete route inventory")
    orbital=[r for i,r in inventory.items() if i in (0,1,2)]
    require(not orbital or all(all(r[k]==orbital[0][k] for k in STABLE) for r in orbital),"Matched Orbital fit changed route source/certificate")
    a.out.parent.mkdir(parents=True,exist_ok=True)
    output=("# Partial diagnostic, not full coverage\n\n" if a.partial else "")+render(inventory)
    if a.counter_logs:
        require(3 in inventory,"Counter comparison needs the ordinary Colony receipt")
        output+=render_counter(inventory[3],a.counter_logs)
    a.out.write_text(output,encoding="utf-8")
    print(f"Validated {len(inventory)} actual route-prefix receipts")

if __name__=="__main__":main()

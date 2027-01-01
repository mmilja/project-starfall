#!/usr/bin/env python3
"""Validate actual group cues, linked physical bolts and matched policies; no difficulty retuning."""
import argparse
import math
import re
from collections import Counter
from pathlib import Path

from l12_bullet_stress_report import require, read_rows
from l22_sector_entry_report import validate_contact_receipts
from l40_reaction_report import validate_timing

COHORTS = (
    ("the_hive", "split_brood", 240004, "Normal", 8, ("pulse_cannon", "crossline_cannon")),
    ("the_hive", "split_brood", 240004, "Bullet Hell ×2", 8, ("pulse_cannon", "crossline_cannon")),
    ("final_armada", "relay_wall", 240006, "Expert", 14, ("warden_plasma_cannon", "threadbeam")),
    ("final_armada", "relay_wall", 240006, "Expert Bullet Hell", 14, ("warden_plasma_cannon", "threadbeam")),
)
PRIORITIES = ("commander", "escort")
STABLE = ("source_signature", "base_signature", "variant", "debit_q", "enemy_seed", "pressure_revision", "actual_source_slots",
          "actual_source_tuning", "hazard_census", "certificate", "entry_rank", "groups")
EPS = .00001


def same_time(a, b):
    return type(a) in (int,float) and type(b) in (int,float) and math.isfinite(a) and math.isfinite(b) and abs(a-b) <= EPS


def events_by_key(items):
    require(isinstance(items,list) and all(isinstance(v,dict) and isinstance(v.get("key"),str) and v["key"] for v in items), "Missing event key")
    result = {v["key"]: v for v in items}
    require(len(items)==len(result), "Duplicate event key")
    return result


def validate_linked(row):
    roster = row["actual_source_slots"]
    members = {a["slot"]: a["model"] for a in roster}
    require(bool(roster) and len(members)==len(roster), "Empty/duplicate roster")
    groups = row["groups"]
    require(groups and len(groups)==row["hazard_census"]["groups"], "Missing actual group census")
    escorts = {}
    leaders = set()
    for group in groups:
        leader = group["coordinator"]
        require(leader in members and members[leader]=="coordinator" and leader not in leaders, "Invalid coordinator roster")
        require(type(group["rate"]) is int and group["rate"] in (1,2) and type(group["lead"]) in (int,float) and math.isfinite(group["lead"]) and group["lead"]>0,
                "Invalid group cadence")
        require(group["escorts"] and len(set(group["escorts"]))==len(group["escorts"]), "Missing/duplicate escorts")
        leaders.add(leader)
        for escort in group["escorts"]:
            require(escort in members and members[escort]=="escort" and escort not in escorts, "Invalid escort roster or group ownership")
            escorts[escort]=group
    require(not leaders.intersection(escorts), "Coordinator is also escort")
    cues, fires, bolts = (events_by_key(row[k]) for k in ("linked_cues","linked_fires","linked_bolts"))
    require(not row["linked_errors"] and set(fires)==set(bolts), "Unmatched actual linked physical bolt")
    require(len({b["bolt_serial"] for b in bolts.values()})==len(bolts) and all(type(b["bolt_serial"]) is int and b["bolt_serial"]>=0 for b in bolts.values()), "Duplicate/invalid physical bolt serial")
    require(len(fires)<=row["bolt_commits"], "Linked physical bolt count exceeds total")
    for cue in cues.values():
        require(cue["id"] in escorts and escorts[cue["id"]]["coordinator"]==cue["coordinator"] and all(type(cue[k]) is int and cue[k]>=0 for k in ("serial","coordinator_serial")), "Cue group/member identity mismatch")
        require(type(cue["time"]) in (int,float) and math.isfinite(cue["time"]) and 0<=cue["time"]<=row["seconds"]+.001, "Cue time outside flight")
    used=set()
    for key,fire in fires.items():
        cue=cues.get(fire["cue_key"])
        bolt=bolts[key]
        require(cue is not None and fire["cue_key"] not in used, "Fire has missing or reused cue")
        require(all(fire[k]==cue[k] for k in ("id","serial","coordinator","coordinator_serial")), "Fire used another group/member instance")
        require(same_time(fire["lead"],escorts[cue["id"]]["lead"]) and same_time(fire["time"]-cue["time"],fire["lead"]), "Authored cue lead not retained")
        require(all(fire[k]==bolt[k] for k in ("id","serial","anchor")) and same_time(fire["time"],bolt["time"]), "Physical bolt source or anchor mismatch")
        require(type(fire["time"]) in (int,float) and math.isfinite(fire["time"]) and 0<=fire["time"]<=row["seconds"]+.001, "Fire time outside flight")
        require(len(fire["anchor"])==2 and all(type(v) in (int,float) and math.isfinite(v) for v in fire["anchor"]), "Invalid physical anchor")
        used.add(fire["cue_key"])
    deaths=row["group_departures"]
    require(isinstance(deaths,list) and all(e["id"] in leaders|set(escorts) and e["kind"] in ("defeated","exited") and type(e["time"]) in (int,float) and math.isfinite(e["time"]) and 0<=e["time"]<=row["seconds"]+.001 for e in deaths), "Invalid actual departure ledger")
    unmatched=[c for k,c in cues.items() if k not in used]
    before_due=sum(any(e["id"] in (c["id"],c["coordinator"]) and c["time"]-EPS<=e["time"]<=c["time"]+escorts[c["id"]]["lead"]+EPS for e in deaths) for c in unmatched)
    return dict(cues=len(cues), fires=len(fires), unmatched=len(unmatched), departure_before_due=before_due)


def validate_hold_timing(r,hold):
    t=r["reaction"]
    fields=("delay_ticks","submitted","applied","pending","violations","first_applied_tick","min_delay","max_delay")
    require(all(type(t.get(k)) is int for k in fields) and t["submitted"]>0 and abs(r["seconds"]-t["submitted"]/60)<=.001,"Invalid observed held command duration")
    applied=max(0,t["submitted"]-18);first=18 if applied else -1
    require(t["delay_ticks"]==18 and t["violations"]==0 and t["applied"]==applied and t["pending"]==min(18,t["submitted"]) and all(t[k]==first for k in ("first_applied_tick","min_delay","max_delay")),"Wrong observed held command FIFO")
    require(type(r.get("primary_fire_seconds")) in (int,float) and math.isfinite(r["primary_fire_seconds"]) and abs(r["primary_fire_seconds"]-max(0,applied-hold)/60)<=.001,"Opening observation hold not retained")


def validate_cohort(rows,index,hold=0):
    route,packet,root,mode,rank,primaries=COHORTS[index]
    require(len(rows)==4 and [(r["fit"]["primary"],r["effective_policy"]) for r in rows]==[(w,p) for w in primaries for p in PRIORITIES], "Missing/duplicate ordered group policy cells")
    baseline=rows[0]
    for r in rows:
        require((r["cohort"],r["route"],r["packet"],r["root"],r["mode"],r["entry_rank"])==(index,route,packet,root,mode,rank), "Wrong group source/sector starting tier")
        require(r["fit"]=={"primary":r["fit"]["primary"],"secondary":"missile_burst","utility":"standard_shield","secondary_path":"Stock","utility_path":"Stock"}, "Unexpected support fit")
        require(r["pressure_revision"]==20 and r["reaction_ms"]==300 and not r["policy_fallback"] and not r["error"] and r["observation_hold_ticks"]==hold, "Unexpected pilot or source settings")
        require(all(r[k]==baseline[k] for k in STABLE), "Policy changed source roster, group geometry or certificate")
        require(all(isinstance(r[k],str) and re.fullmatch(r"[0-9a-f]{64}",r[k]) for k in ("source_signature","base_signature")), "Invalid source signatures")
        require(r["certificate"]["ok"] and r["certificate"]["source_signature"]==r["source_signature"] and r["certificate"]["wave"]==packet, "Missing exact cyclic certificate")
        require(r["observation_limit_seconds"]==180 and 0<r["seconds"]<=180.001 and (not r["unfinished"] or math.isclose(r["seconds"],180,abs_tol=.001)), "Wrong observation horizon/censor")
        validate_contact_receipts(r)
        if hold:validate_hold_timing(r,hold)
        else:validate_timing(r,300)
        counts=r["stagnation"]
        require(all(type(counts.get(k)) is int for k in ("ticks","live_ticks","maximum","since_progress")) and counts["ticks"]==round(r["seconds"]*60) and 0<=counts["since_progress"]<=counts["maximum"]<=counts["live_ticks"]<=counts["ticks"] and r["crowd"]["total"]["ticks"]==counts["ticks"], "Incomplete actual progress observer")
        validate_linked(r)
    return rows


def render(inventory,held=False):
    condition=("These separate cases deliberately abstain from firing for 180 ticks; the original 300 ms command delay and starting-sector rank are retained." if held else "All ordinary cases retain the exact 300 ms delay and starting-sector rank; priority or primary changes only.")
    lines=["# Current-source formal group policy matrix", "", condition+" Actual cue-to-bolt witnesses are distinct from conservative source proof channels. Unmatched cues are not automatically defects or inferred cancellations; only an observed member departure before the scheduled fire is classified separately.", "", "| Source / mode | Primary | Priority | Outcome | Seconds | Accepted hits | Cues | Linked physical bolts | Unmatched (departure before due) | Max visible-target no-progress seconds |", "|---|---|---|---|---:|---:|---:|---:|---:|---:|"]
    totals=Counter()
    for rows in inventory.values():
        for r in rows:
            d=validate_linked(r);totals.update(d)
            outcome="clear" if r["clear"] else "defeat" if not r["alive"] else "unfinished"
            totals[outcome]+=1;totals["contacts"]+=r["unshielded_contacts"];totals["absorbed"]+=r["shields_spent"]
            lines.append(f"|{r['route']} / {r['packet']} / {r['mode']}|{r['fit']['primary']}|{r['effective_policy']}|{outcome}|{r['seconds']:.3f}|{r['unshielded_contacts']}|{d['cues']}|{d['fires']}|{d['unmatched']} ({d['departure_before_due']})|{r['stagnation']['maximum']/60:.3f}|")
    lines += ["",f"Totals: {sum(map(len,inventory.values()))} actual flights, {totals['clear']} clears, {totals['defeat']} defeats, {totals['unfinished']} unfinished, {totals['contacts']} accepted unshielded contacts, {totals['absorbed']} absorbed contacts; {totals['cues']} actual linked cues, {totals['fires']} linked fires with exactly one physical bolt each, {totals['unmatched']} unmatched cues including {totals['departure_before_due']} with observed member departures before the scheduled fire.","The cohorts are deliberately bounded and compare policies, not representative campaign success or human fairness."]
    return "\n".join(lines)+"\n"


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--logs",type=Path,required=True);p.add_argument("--out",type=Path,required=True)
    p.add_argument("--source",required=True);p.add_argument("--game-tree",required=True)
    p.add_argument("--partial",action="store_true",help="Only for explicitly absent shards, never incomplete receipts")
    p.add_argument("--hold-log",type=Path,help="Separate dense Armada three-second observation-hold cohort")
    a=p.parse_args()
    require(re.fullmatch(r"[0-9a-f]{40}",a.source) and re.fullmatch(r"[0-9a-f]{40}",a.game_tree),"Invalid exact identity")
    for name,value in (("source.txt",a.source),("game-tree.txt",a.game_tree),("engine.txt","4.7.2.stable.official.ed1daf0bf")):
        require((a.logs/name).read_text(encoding="utf-8").strip()==value,"Incorrect source metadata: "+name)
    inventory={}
    for i in range(len(COHORTS)):
        log=a.logs/f"run{i}"/"flight.log"
        if a.partial and not log.exists():continue
        raw=log.read_text(encoding="utf-8")
        require("Godot Engine v4.7.2.stable.official.ed1daf0bf" in raw and raw.splitlines().count(f"GROUP_POLICY_COMPLETE cohort={i} rows=4 failures=0")==1,"Missing exact complete group cohort")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in raw.splitlines()),"Engine error")
        inventory[i]=validate_cohort(read_rows(log,"GROUP_POLICY_ROW "),i)
    require(bool(inventory) and (a.partial or len(inventory)==len(COHORTS)),"Incomplete cohort inventory")
    a.out.parent.mkdir(parents=True,exist_ok=True)
    output=("# Partial diagnostic, not full coverage\n\n" if a.partial else "")+render(inventory)
    if a.hold_log:
        require(3 in inventory,"Opening observation requires matching ordinary cohort")
        raw=a.hold_log.read_text(encoding="utf-8")
        require("Godot Engine v4.7.2.stable.official.ed1daf0bf" in raw and raw.splitlines().count("GROUP_POLICY_COMPLETE cohort=3 rows=4 failures=0")==1,"Missing complete held cohort")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in raw.splitlines()),"Held engine error")
        held=validate_cohort(read_rows(a.hold_log,"GROUP_POLICY_ROW "),3,180)
        require(all(held[0][k]==inventory[3][0][k] for k in STABLE),"Opening hold changed compiled source")
        output+="\n## Separate opening observation; not part of ordinary matrix\n\nThree simulated seconds of deliberately withheld primary/secondary firing, with the original 300 ms steering and command FIFO. This exercises the actual cues of a group normally defeated before firing.\n\n"+render({3:held},held=True).split("\n",2)[2]
    a.out.write_text(output,encoding="utf-8")
    print(f"Validated {len(inventory)} cohorts / {sum(map(len,inventory.values()))} actual flights")


if __name__=="__main__":main()

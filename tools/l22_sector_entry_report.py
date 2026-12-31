#!/usr/bin/env python3
"""Source and row validation; per-primary start-tier defeat target, not a CI fail."""
import argparse, itertools, json, statistics, math
from pathlib import Path
from l12_bullet_stress_report import require, read_rows
MODES=("Normal","Bullet Hell","Bullet Hell ×2")
def context_key(r):
    return r["route"],r["packet"],r["root"],r["mode"]
def validate_contact_receipts(r):
    require(all(type(r.get(k)) is bool for k in ('clear','alive','unfinished')) and sum((r['clear'],not r['alive'],r['unfinished']))==1,'Invalid flight outcome')
    require(type(r.get('seconds')) in (int,float) and math.isfinite(r['seconds']) and r['seconds']>=0,'Invalid flight time')
    require(all(type(r.get(k)) is int and r[k]>=0 for k in ('unshielded_contacts','shields_spent')),'Invalid contact counters')
    cs=r['hazard_observation']['accepted_contacts']
    require(isinstance(cs,list),'Invalid contact receipt list')
    ids=set(); previous=0
    for c in cs:
        require(isinstance(c,dict) and all(type(c.get(k)) is int for k in ('step','source','serial','before','after','shield_before','shield_after')) and all(type(c.get(k)) is bool for k in ('absorbed','fatal')),'Invalid contact receipt types')
        require(all(isinstance(c.get(k),str) and c[k] for k in ('id','cause')) and c['id'] not in ids and previous<c['step']<=round(r['seconds']*60),'Reused or out-of-order contact')
        require(c['source'] in range(6) and c['serial']>=0 and type(c.get('fraction')) in (int,float) and math.isfinite(c['fraction']) and -1<=c['fraction']<=1,'Unclassified damage source')
        require(1<=c['before']<=30 and 1<=c['after']<=30 and 0<=c['shield_before']<=3 and 0<=c['shield_after']<=3,'Impossible rank or shield counter')
        require((c['shield_before']>0 and c['shield_after']==c['shield_before']-1 and c['after']==c['before'] and not c['fatal']) if c['absorbed'] else (c['shield_before']==c['shield_after']==0 and c['after']==max(1,c['before']-1) and c['fatal']==(c['before']==1)), 'Impossible contact outcome')
        ids.add(c['id']);previous=c['step']
    require(not any(c['fatal'] for c in cs[:-1]) and (not r['alive'])==bool(cs and cs[-1]['fatal']),'Fatal receipt disagrees with flight outcome')
    require(sum(not c['absorbed'] for c in cs)==r['unshielded_contacts'] and sum(c['absorbed'] for c in cs)==r['shields_spent'],'Accepted-contact receipt mismatch')

def main():
    p=argparse.ArgumentParser()
    p.add_argument("--root",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    p.add_argument("--plan",type=Path,required=True)
    p.add_argument("--source",required=True)
    p.add_argument("--game-tree",required=True)
    p.add_argument("--shards",type=int,required=True)
    p.add_argument("--revision",type=int,default=2)
    p.add_argument("--baseline",type=Path,required=True)
    p.add_argument("--baseline-label",default="L20")
    a=p.parse_args()
    plan=json.loads(a.plan.read_text())
    assert plan["modes"]==list(MODES)
    ctx_plan={(s["route"],s["packet"],n,m):s for s in plan["contexts"] for n,m in itertools.product(s["roots"],MODES)}
    raw=[];contexts=[]
    for shard in range(a.shards):
        d=a.root/f"base-entry-group-{shard}"
        require((d/"source.txt").read_text().strip()==a.source and (d/"game-tree.txt").read_text().strip()==a.game_tree,"Source identity mismatch")
        ms=(d/"matrix.log").read_text()
        n=sum(i%a.shards==shard for i in range(len(plan["contexts"])))
        require(f"L22 matrix shard={shard}/{a.shards} selected={n} contexts={n*6} cases={n*36} failures=0" in ms,"Missing complete shard")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in ms.splitlines()),"Engine error")
        raw.extend(read_rows(d/"matrix.log","L22 row "))
        contexts.extend(read_rows(d/"matrix.log","L22 context "))
    seen={context_key(r):r for r in contexts}
    require(len(seen)==len(contexts) and set(seen)==set(ctx_plan),"Missing source context")
    for k,c in seen.items():
        require(c["rank"]==ctx_plan[k]["entry_rank"] and c["pressure_revision"]==a.revision,"Not sector starting rank or exact shared revision")
        if k[-1]=="Bullet Hell ×2":
            b=seen[(*k[:-1],"Bullet Hell")]
            require(all(c[x]==b[x] for x in ("base_signature","pressure_revision","enemy_seed","variant")) and c["debit_q"]>=b["debit_q"],"Derived stress parent mismatch")
    indexed={(*context_key(r),r["fit_primary"]):r for r in raw}
    require(len(indexed)==len(raw) and set(indexed)=={(*k,w) for k,w in itertools.product(ctx_plan,plan["primaries"])},"Missing or duplicate flight")
    for r in raw:
        k=context_key(r);c=seen[k]
        require(r["entry_rank"]==c["rank"] and r["policy"]=="threat" and r["aim"]=="geometry","Pilot/rank changed")
        require(r["fit_secondary"]=="missile_burst" and r["fit_utility"]=="standard_shield","Support fit changed")
        require(all(r[x]==c[x] for x in ("source_signature","base_signature","pressure_revision","debit_q","enemy_seed","variant")),"Runtime manifest changed")
        require(not r["error"] and sum((bool(r["clear"]),not r["alive"],bool(r["unfinished"])))==1,"Invalid flight outcome")
    if a.revision>=7:
        rosters={}
        for r in raw:
            slots=r.get("actual_source_slots",[])
            require(bool(slots) and len({s["slot"] for s in slots})==len(slots) and all(s["model"] for s in slots),"Missing actual source roster")
            k=context_key(r)
            if k not in rosters:rosters[k]=slots
            require(rosters[k]==slots,"Source roster changed between fittings")
        for k,slots in rosters.items():
            if k[-1]=="Bullet Hell ×2":
                require(slots==rosters[(*k[:-1],"Bullet Hell")],"Double-rate source roster differs from regular Bullet Hell")
    report=["# L22 candidate sector-entry difficulty","",f"{len(raw)} real isolated flights; all six primaries; actual sector entry tier; geometry-aware active threat policy; fixed stock support; independent production seed streams documented. This is diagnostic, not a human loss probability.","","| Primary | Mode | Flights | Clear | Genuine losses | Unfinished | Loss rate | Meets ×2 50–60%? | Median peak bolts | Median end tier |","|---|---|---:|---:|---:|---:|---:|---|---:|---:|"]
    for primary,mode in itertools.product(plan["primaries"],MODES):
        rs=[r for r in raw if r["mode"]==mode and r["fit_primary"]==primary]
        lost=sum(not r["alive"] for r in rs);clear=sum(r["clear"] for r in rs)
        report.append("|"+"|".join(map(str,(primary,mode,len(rs),clear,lost,len(rs)-clear-lost,f"{100*lost/len(rs):.1f}%",("yes" if 0.5<=lost/len(rs)<=0.6 else "no") if mode==MODES[-1] else "—",statistics.median(r["peak_bolts"] for r in rs),statistics.median(r["end_tier"] for r in rs))))+"|")
    import gzip
    with (gzip.open(a.baseline,"rt",encoding="utf-8") if a.baseline.suffix==".gz" else a.baseline.open("r",encoding="utf-8")) as f:
        baseline={(*context_key(r),r["fit_primary"]):r for r in map(json.loads,f)}
    require(set(baseline)==set(indexed),"Matched baseline cases changed")
    report+=["",f"## Matched change versus {a.baseline_label}", "", "| Mode | Bolt commits before → after | Contacts before → after | Genuine defeats before → after | Median seconds before → after | Unchanged selected source debit |", "|---|---:|---:|---:|---:|---:|"]
    for mode in MODES:
        rs=[r for r in raw if r["mode"]==mode];bs=[baseline[(*context_key(r),r["fit_primary"])] for r in rs]
        require(all(b["entry_rank"]==r["entry_rank"] and b["variant"]==r["variant"] and b["enemy_seed"]==r["enemy_seed"] for b,r in zip(bs,rs)),"Baseline seed/rank/variant changed")
        report.append(f"|{mode}|{sum(r['bolt_commits'] for r in bs)} → {sum(r['bolt_commits'] for r in rs)}|{sum(r['unshielded_contacts'] for r in bs)} → {sum(r['unshielded_contacts'] for r in rs)}|{sum(not r['alive'] for r in bs)} → {sum(not r['alive'] for r in rs)}|{statistics.median(r['seconds'] for r in bs):.2f} → {statistics.median(r['seconds'] for r in rs):.2f}|{sum(b['debit_q']==r['debit_q'] for b,r in zip(bs,rs))}/{len(rs)}|")
    if a.revision>=8:
        report+=["","## Actual source enemy count (unique matched contexts)","","| Mode | Prior actors | Candidate actors | Change |","|---|---:|---:|---:|"]
        for mode in MODES:
            previous={context_key(r):r.get("actual_source_slots",[]) for r in baseline.values() if r["mode"]==mode}
            current={k:v for k,v in rosters.items() if k[-1]==mode}
            require(set(previous)==set(current),"Unmatched previous source contexts")
            if 9<=a.revision<=11: require(previous==current,"Matched scalar experiment roster changed")
            elif a.revision>=12:
                for k,previous_slots in previous.items():
                    aa={x["slot"]:x["model"] for x in previous_slots};bb={x["slot"]:x["model"] for x in current[k]}
                    if a.revision==13:
                        # Only two explicitly authored role changes accompany
                        # combat-reprise parity; no unrelated count increment.
                        expected=dict(aa)
                        if mode!="Normal" and k[1]=="r18_last_sweep":
                            require(expected.get("r18_last_sweep_lead")=="rook","Missing prior Warden demonstration slot")
                            expected["r18_last_sweep_lead"]="bastion"
                        if mode!="Normal" and k[1]=="r19_approach_rail":
                            require("r19_approach_rail_lead_rail_panel" not in expected,"Unexpected prior rail demo panel")
                            expected["r19_approach_rail_lead_rail_panel"]="escort"
                        require(bb==expected,"Parity changed an unrelated source roster")
                    else:
                        require(all(bb.get(slot)==model for slot,model in aa.items()),"Budget increment replaced or removed a prior actor")
                        require(all("_count_" in slot for slot in set(bb)-set(aa)),"Budget increment introduced a nonbudget actor")
            after=sum(map(len,current.values()))
            if all(previous.values()):
                before=sum(map(len,previous.values()))
                report.append(f"|{mode}|{before}|{after}|{(after/before-1)*100:+.2f}%|")
            else:
                report.append(f"|{mode}|not recorded|{after}|await prior exact roster|")
        if not all(r.get("actual_source_slots") for r in baseline.values()):
            report+=["","The earlier source-exact outcome baseline lacks the new actual-slot census. The current count is verified independently; do not infer a percentage against unrecorded source slots."]
    if a.revision>=8:
        report+=["","## Real actors observed on screen (all actual flights)","","| Mode | Prior observed | Candidate observed | Change |","|---|---:|---:|---:|"]
        for mode in MODES:
            previous=sum(r["visible"] for r in baseline.values() if r["mode"]==mode)
            current=sum(r["visible"] for r in raw if r["mode"]==mode)
            change=f"{(current/previous-1)*100:+.2f}%" if previous else "n/a"
            report.append(f"|{mode}|{previous}|{current}|{change}|")
    if a.revision>=9:
        by_context={}
        for r in raw:
            k=context_key(r); rows=r.get("actual_source_tuning",[])
            require(bool(rows) and len({x["slot"] for x in rows})==len(rows),"Missing actual source tuning")
            require(all(x["interval_scale"] in (1.0,0.9,0.81,0.729,0.6561,0.59049,0.531441,0.4782969,0.43046721,0.387420489,0.3486784401) and x["rate"] in (1,2) and x["health"]>=0 for x in rows),"Invalid tuning source")
            if k not in by_context: by_context[k]=rows
            require(by_context[k]==rows,"Tuning changed across fittings")
        for k,rows in by_context.items():
            if k[-1]=="Bullet Hell ×2":
                other=by_context[(*k[:-1],"Bullet Hell")]
                require([{n:x[n] for n in ("slot","health","interval_scale","attack_interval")} for x in rows]==[{n:x[n] for n in ("slot","health","interval_scale","attack_interval")} for x in other],"Shared base durability/interval differs across Bullet modes")
        report+=["","## Actual source tuning (unique matched contexts)","","| Mode | Total authored HP | Sources with shortened interval scale |","|---|---:|---:|"]
        for mode in MODES:
            rows=[x for k,ss in by_context.items() if k[-1]==mode for x in ss]
            report.append(f"|{mode}|{sum(x['health'] for x in rows)}|{sum(x['interval_scale']<1.0 for x in rows)}|")
    if a.revision>=10:
        prior_tuning={context_key(r):r["actual_source_tuning"] for r in baseline.values()}
        report+=["","## Increment compared with pinned baseline","","| Mode | HP before → after | HP change | New source HP | Sources at 0.43046721 | Sources at 0.4782969 | Sources at 0.531441 | Sources at 0.59049 | Sources at 0.6561 | Sources at 0.729 | Sources at 0.81 | Sources at 0.9 |","|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|"]
        for mode in MODES:
            pairs=[(prior_tuning[k],rows) for k,rows in by_context.items() if k[-1]==mode]
            old=sum(x["health"] for a,_ in pairs for x in a)
            new=sum(x["health"] for a,b in pairs for x in b if x["slot"] in {s["slot"] for s in a})
            additional=sum(x["health"] for a,b in pairs for x in b if x["slot"] not in {s["slot"] for s in a})
            for old_rows,new_rows in pairs:
                aa={x["slot"]:x for x in old_rows};bb={x["slot"]:x for x in new_rows}
                require(set(aa)<=set(bb) if a.revision>=12 else set(aa)==set(bb),"Increment removed or changed prior tuning source slots")
                if a.revision==13:
                    require(all(bb[k]["health"]==aa[k]["health"] and bb[k]["interval_scale"]==aa[k]["interval_scale"] for k in aa if k!="r18_last_sweep_lead"),"Parity changed shared health or interval")
                else:
                    require(all(bb[k]["health"]>=aa[k]["health"] and bb[k]["interval_scale"]<=aa[k]["interval_scale"] for k in aa),"Second increment weakened a source")
            report.append(f"|{mode}|{old} → {new}|{(new/old-1)*100:+.2f}%|{additional}|{sum(x['interval_scale']==.43046721 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.4782969 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.531441 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.59049 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.6561 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.729 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.81 for _,b in pairs for x in b)}|{sum(x['interval_scale']==.9 for _,b in pairs for x in b)}|")
    if a.revision>=13:
        from collections import Counter
        hazard_contexts={}
        for r in raw:
            k=context_key(r); h=r.get("hazard_census"); o=r.get("hazard_observation")
            require(isinstance(h,dict) and isinstance(o,dict),"Missing special hazard telemetry")
            require(all(x in h for x in ("demonstrations","rails","curves","tethers","groups","ambushes")),"Incomplete hazard census")
            require(len({x["slot"] for x in h["demonstrations"]})==len(h["demonstrations"]),"Duplicate special attack owner")
            if k not in hazard_contexts: hazard_contexts[k]=h
            require(hazard_contexts[k]==h,"Hazard roster changed across fittings")
            validate_contact_receipts(r)
            require(all(v>=0 for v in o["nonbolt_attacks"].values()),"Invalid nonbolt count")
        for k,h in hazard_contexts.items():
            if k[-1]=="Bullet Hell ×2":
                regular=hazard_contexts[(*k[:-1],"Bullet Hell")]
                require(all(h[x]==regular[x] for x in ("demonstrations","groups","ambushes")),"Double-rate special owner or formation roster differs")
                require(all(h[x]>=regular[x] for x in ("rails","curves","tethers")),"Double-rate omitted a regular authored hazard")
        report+=["","## Attack telemetry and accepted-contact causes","",
                 "| Mode | Bolt objects committed | Nonbolt special attacks | Pod starts (rays already counted) | Intercepts | Unshielded contacts by cause |",
                 "|---|---:|---|---:|---:|---|"]
        for mode in MODES:
            rs=[r for r in raw if r["mode"]==mode];obs=[r["hazard_observation"] for r in rs]
            specials=Counter();causes=Counter()
            for o in obs:
                specials.update(o["nonbolt_attacks"])
                causes.update(c["cause"] for c in o["accepted_contacts"] if not c["absorbed"])
            fmt=lambda d:", ".join(f"{k}: {v}" for k,v in sorted(d.items())) or "none"
            report.append(f"|{mode}|{sum(r['bolt_commits'] for r in rs)}|{fmt(specials)}|{sum(o['equipment_pod_starts'] for o in obs)}|{sum(o['equipment_intercept_activations'] for o in obs)}|{fmt(causes)}|")
        report+=["","## Normal-only authored hazard differences (unique contexts)","",
                 "| Route | Packet | Root | Normal-only equipment attack slots | Normal vs Bullet rails/curves/tethers/groups/ambushes |",
                 "|---|---|---:|---|---|"]
        for k,h in sorted(hazard_contexts.items()):
            if k[-1]!="Normal":continue
            b=hazard_contexts[(*k[:-1],"Bullet Hell")]
            only={(x["slot"],x["module"]) for x in h["demonstrations"]}-{(x["slot"],x["module"]) for x in b["demonstrations"]}
            require(not only,"Normal-only equipment attack remains in parity candidate")
            diff=[f"{name}: {h[name]}→{b[name]}" for name in ("rails","curves","tethers","groups","ambushes") if h[name]>b[name]]
            if only or diff:report.append(f"|{k[0]}|{k[1]}|{k[2]}|{', '.join(f'{x}: {y}' for x,y in sorted(only)) or 'none'}|{', '.join(diff) or 'none'}|")
        report+=["","Ordinary bolt commits include equipment-generated bolt objects; standalone beams/anchor/disc starts are separately counted. Pod starts and intercepts are not added to projectile totals. The original defeat denominator remains unchanged."]
    report+=["","## Coverage",""]
    for mode in MODES:
        obs={model for r in raw if r["mode"]==mode for model in r["model_seen_counts"]}
        report.append(f"- {mode}: {len(obs)} observed physical models: {', '.join(sorted(obs))}.")
    report+=["","The 50–60% genuine defeat reference is per weapon, not averaged; actual loss rates are reported regardless of whether calibration reaches it. Do not deliberately force damage or relabel escapes. Source context signature and receipt prove admission, not human fairness."]
    a.out.mkdir(parents=True,exist_ok=True)
    (a.out/"summary.md").write_text("\n".join(report)+"\n",encoding="utf-8")
    (a.out/"rows.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in raw),encoding="utf-8")
    (a.out/"contexts.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in contexts),encoding="utf-8")
    print(f"L22 verified {len(contexts)} contexts, {len(raw)} flights")
if __name__=="__main__":main()

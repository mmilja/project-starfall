#!/usr/bin/env python3
"""Select real RC7 packets by model/mechanism coverage, not sector quotas.
Inputs are exact two-seed L06 catalog JSONL, one row per mode/route.
Outputs deterministic frozen scenario manifest and traceable selection report.
"""
from __future__ import annotations
import argparse, collections, gzip, json, math
from pathlib import Path

MODES=("Normal","Expert","Bullet Hell","Expert Bullet Hell")
ROUTES=("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
MODELS=set("barge bastion broadside brood_carrier bulwark coordinator courier dreadnought escort ghostwing grappler guard lens mender mine needle picket pylon rail relay rook scout wellwright wraith".split())
PROJECTILE=set("bastion broadside dreadnought ghostwing picket rook".split())
POLICIES=["commander","escort","threat","center"]
FIRST=(3,6,8,8,9,9); FINISH=(8,8,9,9,10,10)
EX_FIRST=(8,11,13,14,14,14); EX_FINISH=(11,12,14,15,15,15)
# Existing V16 first-entry choices; first sector alternate is a clearly
# labeled Lab loaner so Pulse and Spreader can be compared on the same actor.
FITS=(
 (("pulse_cannon","missile_burst","standard_shield","Stock","Stock"),("plasma_spreader","missile_burst","standard_shield","B","B")),
 (("plasma_spreader","missile_burst","engine_accelerator","B","A"),("pulse_cannon","warden_missile_rack","reflection_lens","A","A")),
 (("crossline_cannon","sweep_disc","reflection_lens","B","B"),("warden_plasma_cannon","rail_capacitor","induction_coil","Stock","A")),
 (("threadbeam","anchor_shot","engine_accelerator","A","B"),("flare_cannon","sweep_disc","reflection_lens","A","B")),
 (("pulse_cannon","interceptor_pod","warden_shield_core","B","B"),("plasma_spreader","relay_pod","standard_shield","B","B")),
 (("threadbeam","rail_capacitor","standard_shield","A","A"),("crossline_cannon","signal_dart","vector_lens","A","B")),
)

def load(path):
    out={}
    raw=gzip.open(path,"rt",encoding="utf-8").read() if str(path).endswith(".gz") else Path(path).read_text()
    for line in raw.splitlines():
        if not line.strip():continue
        r=json.loads(line.removeprefix("L06 source "));k=(r["route"],r["mode"])
        if k in out:raise ValueError(f"duplicate catalog row {k}")
        out[k]=r
    expected={(r,m) for r in ROUTES for m in MODES}
    if set(out)!=expected:raise ValueError(f"incomplete catalog: {expected-set(out)}")
    return out

def family(p):
    """Role-composition labels from actual actor/group/hazard fields.
    Rule kinds remain distinct: expert_defense_tight is not generic armor.
    Linked compositions are distinguished by actual paired models.
    """
    models=set(p['actors']); actors=p['actor_rows']; kinds={x['id']:x['model'] for x in actors}; labels=set()
    if models&{'needle','scout','picket'}:labels.add('interception')
    if models&{'rook','picket','bastion'}:labels.add('direct_fire')
    if models&{'ghostwing','wraith'}:labels.add('evasive_crossing')
    if models&{'bastion','guard','bulwark'} or any(a['field_shield_seconds']>0 for a in actors):labels.add('armor_window')
    if models&{'relay','bulwark','guard'} and any(a['protects'] for a in actors):labels.add('linked_protection')
    if 'mender' in models:labels.add('repair')
    if 'mine' in models:labels.add('mine_deployment')
    if 'barge' in models:labels.add('salvage_logistics')
    if p['groups']:labels.add('commander_escorts')
    if models&{'courier','brood_carrier'} or any(a['call_ids'] or a['convoy_deployment'] for a in actors):labels.add('carrier_deploy')
    if models&{'dreadnought','broadside'}:labels.add('heavy_artillery')
    if models&{'pylon','lens','wellwright','grappler','rail'} or p['hazards']:labels.add('area_denial')
    for h in p['hazards']:labels.add('hazard:'+h['kind'])
    if p['releases']:labels.add('escort_release')
    if len(models)>=3:labels.add('mixed_roles')
    if sum(p['actors'].get(m,0) for m in PROJECTILE)>=3:labels.add('multi_gunner')
    rule=p['rule'].get('kind')
    if rule:labels.add('rule:'+rule)
    if any(a['expert_defense_cycles']>0 for a in actors):labels.add('recurring_defense')
    if any(a['rook_cadence_multiplier']>1 for a in actors):labels.add('raised_cadence')
    for a in actors:
        if a['demo']:labels.add('demo:'+a['demo'])
        for id in a['protects']:
            if id in kinds:labels.add('protects:'+a['model']+'→'+kinds[id])
        for id in a['call_ids']:
            if id in kinds:labels.add('deploys:'+a['model']+'→'+kinds[id])
    for group in p['groups']:
        owner=kinds.get(group['coordinator'],'unknown')
        for id in group['escorts']:
            if id in kinds:labels.add('orders:'+owner+'→'+kinds[id])
    return labels or {'simple_target'}

def eligible(p):return not p['terminal'] and not p['return_endpoint'] and p['debit_q']>0 and bool(p['actors'])

def coverage(p,mode):return {(mode,'model',m) for m in p['actors']} | {(mode,'family',f) for f in family(p)}

def packet_rows(a,b):
    pairs=[]; exclusions=collections.Counter(); all_models=set(); unpaired=set()
    for k in sorted(a):
        aa={p['id']:p for p in a[k]['packets']};bb={p['id']:p for p in b[k]['packets']}
        all_models.update(a[k]['models']);all_models.update(b[k]['models'])
        for id in sorted(aa.keys()|bb.keys()):
            if id not in aa or id not in bb:exclusions['not_present_both_seeds']+=1;continue
            p,q=aa[id],bb[id]
            if not eligible(p) or not eligible(q):
                exclusions['return_endpoint' if p['return_endpoint'] or q['return_endpoint'] else 'terminal_or_empty']+=1;continue
            c=coverage(p,k[1])|coverage(q,k[1])
            pairs.append({'route':k[0],'mode':k[1],'packet':id,'source':[a[k],b[k]],'rows':[p,q],'coverage':c})
    if all_models!=MODELS:raise ValueError(f"unexpected model census: {all_models^MODELS}")
    return pairs,exclusions

def select(pairs):
    # Weighted greedy set cover. Prefer rare objectives; ties favor genuine
    # source variation across both seeds, then shorter stable IDs.
    counts=collections.Counter(k for p in pairs for k in p['coverage'])
    target=set(counts);missing=set(target);picked=[];available=list(pairs)
    while missing:
        def score(p):
            gain=p['coverage']&missing
            distinct=p['rows'][0]['packet_signature']!=p['rows'][1]['packet_signature']
            return (sum(1.0/counts[x] for x in gain),len(gain),int(distinct))
        best=max(available,key=lambda p:(score(p),p['mode'],p['route'],p['packet']))
        newly=best['coverage']&missing
        if not newly:raise ValueError('set cover stalled')
        best['new_coverage']=sorted(newly);picked.append(best);missing-=newly;available.remove(best)
    # Remove redundant selections if every objective remains covered.
    for p in reversed(picked.copy()):
        if set().union(*(q['coverage'] for q in picked if q is not p))==target:picked.remove(p)
    return sorted(picked,key=lambda p:(MODES.index(p['mode']),ROUTES.index(p['route']),p['packet'])),target

def fit_dict(row):return dict(zip(('primary','secondary','utility','secondary_path','utility_path'),row))
def situation(pair,s,p):
    idx=ROUTES.index(pair['route']);expert=pair['mode'] in ('Expert','Expert Bullet Hell')
    start,end=(EX_FIRST[idx],EX_FINISH[idx]) if expert else (FIRST[idx],FINISH[idx])
    # Estimate authored entry band along paid source progression, not
    # achieved player rank or adaptive difficulty; fixed on the baseline.
    mean_progress=sum(r['start_q']/max(1,src['debit_q']) for src,r in zip(pair['source'],pair['rows']))/2.0
    expected=math.floor(start+(end-start)*mean_progress+.5)
    ranks={'low':max(1,expected-3),'expected':expected,'high':min(30 if expert else 20,expected+4)}
    a,b=FITS[idx];fam=sorted(family(p));models=sorted(p['actors'])
    return {'route':pair['route'],'mode':pair['mode'],'packet':pair['packet'],'seed':s['seed'],'family':fam,'target_models':models,'expected_projectile_models':sorted(set(models)&PROJECTILE),'ranks':ranks,'fits':{'A':fit_dict(a),'B':fit_dict(b)},'policies':POLICIES,'baseline_variant':p['variant'] or 'authored','baseline_source_signature':s['source_signature'],'baseline_packet_signature':p['packet_signature'],'baseline_debit_q':p['debit_q'],'ownership_context':'Lab loaner comparison, not first-entry ownership claim'}

def main():
    ap=argparse.ArgumentParser();ap.add_argument('first');ap.add_argument('second');ap.add_argument('--plan',required=True);ap.add_argument('--report',required=True);args=ap.parse_args()
    pairs,exclusions=packet_rows(load(args.first),load(args.second));selected,target=select(pairs)
    situations=[situation(pair,s,p) for pair in selected for s,p in zip(pair['source'],pair['rows'])]
    coverage_all=set().union(*(p['coverage'] for p in selected));assert coverage_all==target
    available_models={m for _,type_,m in target if type_=='model'};families={f for _,type_,f in target if type_=='family'}
    case_count=sum(len(s['ranks'])*len(s['fits'])*len(s['policies']) for s in situations)
    plan={'schema':1,'situations':situations,'expected_models':sorted(MODELS),'expected_families':sorted(families),'projectile_models':sorted(PROJECTILE),'full_sector_only_models':sorted(MODELS-available_models),'selection':{'candidate_pairs':len(pairs),'selected_pairs':len(selected),'coverage_objectives':len(target),'excluded':dict(exclusions),'cases':case_count}}
    Path(args.plan).write_text(json.dumps(plan,indent=2,sort_keys=True)+'\n')
    counts=collections.Counter((p['route'],p['mode']) for p in selected)
    lines=['# L05 — behavior-first encounter selection','',f'Both exact source catalogs yield **{len(pairs)}** common selectable packet pairs; select **{len(selected)}** pairs / **{len(situations)}** seeded situations / **{case_count}** actual flights per cycle. Coverage: **{len(available_models)}/24** model IDs, **{len(families)}** defined mechanism/formation families, **{len(target)}** available model/family × mode objectives. Selection is deterministic weighted set cover, not sector quota.','',f'Excluded before selection: {dict(exclusions)}. Return-dependent and terminal sources retain full-sector/dedicated evidence. **Selection is source census, not completed flight evidence.**','', 'Expected rank is estimated from baseline fixed authored sector entry/finish ladder and mean receipt start fraction for the two seeds; ranks stay identical across the pair, low/high offset from this, never from achieved player rank. Two whole fitting choices are contextual candidates, Lab loans not invented career ownership. Cross-mode seeds/domains are distinct, compare exact same case keys before/after.','', '| Sector | Normal | Expert | Bullet Hell | Expert Bullet Hell |','|---|---:|---:|---:|---:|']
    for route in ROUTES:lines.append('| '+route+' | '+' | '.join(str(counts[(route,m)]) for m in MODES)+' |')
    lines+=['','## Selected packet pairs','', '| Mode | Sector / packet | Models | Tactical coverage |','|---|---|---|---|']
    for p in selected:
        models=sorted({m for _,t,m in p['coverage'] if t=='model'});fam=sorted({f for _,t,f in p['coverage'] if t=='family'});lines.append(f"| {p['mode']} | `{p['route']}/{p['packet']}` | {', '.join(models)} | {', '.join(fam)} |")
    lines+=['','No claim that static packet coverage proves meaningful challenge, actual actor visibility, or human reaction. Actual flight telemetry and separate observation/return/boss witnesses are required.']
    Path(args.report).write_text('\n'.join(lines)+'\n');print(json.dumps(plan['selection']))
if __name__=='__main__':main()

#!/usr/bin/env python3
"""Reconcile exact old actual N02 geometry/cadence receipts with current fixed profiles.
Not a new RC7 live-enemy measurement. Uses measured fields, not nominal damage.
"""
import argparse,csv,gzip,json,re,subprocess
from pathlib import Path
FAMILIES={'pulse_cannon':'pulse','plasma_spreader':'spreader','warden_plasma_cannon':'warden','flare_cannon':'flare','crossline_cannon':'crossline','threadbeam':'threadbeam'}

def git(repo,*args):return subprocess.check_output(['git','-C',repo,*args],text=True)
def source(repo,rev,path):return git(repo,'show',f'{rev}:{path}')
def labels(text):
    m=re.search(r'const LABELS\s*:?=\s*\{(.*?)\}',text,re.S)
    if not m:raise ValueError('missing profile labels')
    return {int(a):b for a,b in re.findall(r'(\d+)\s*:\s*"([^"]+)"',m.group(1))}

def main():
    p=argparse.ArgumentParser();p.add_argument('--repo',required=True);p.add_argument('--evidence',required=True);p.add_argument('--rev',required=True);p.add_argument('--out',required=True);a=p.parse_args()
    e=json.loads(gzip.open(a.evidence,'rt').read() if a.evidence.endswith('.gz') else Path(a.evidence).read_text());old=e.get('prior_commit',e['commit']);rev=git(a.repo,'rev-parse',a.rev).strip()
    changes=git(a.repo,'diff','--name-only',old,rev,'--','game/shared').splitlines()
    diff=git(a.repo,'diff',old,rev,'--','game/shared')
    # Verify measured profiles did not change; the documented read-only
    # firing_recovery_active getter is the only allowed difference.
    if changes and changes!=['game/shared/pulse_cannon.gd']:raise ValueError(f'Profile drift: {changes}')
    if changes and any(x.startswith('-') and not x.startswith('---') for x in diff.splitlines()):raise ValueError('Measured profile source removed/changed')
    plus=[x[1:].strip() for x in diff.splitlines() if x.startswith('+') and not x.startswith('+++') and x[1:].strip()]
    if changes and plus!=['## Read-only movement witness; no firing cadence or projectile changes.', 'func firing_recovery_active() -> bool:', 'return _cooldown > 0.000001']:raise ValueError(f'Unexpected cannon changes: {plus}')
    normal_names={}
    deep=source(a.repo,rev,'game/shared/deep_weapon_profiles.gd')
    m=re.search(r'var names := \[(.*?)\] if module == "pulse_cannon" else \[(.*?)\]',deep)
    if not m:raise ValueError('missing deep names')
    normal_names['pulse']=re.findall(r'"([^"]+)"',m.group(1));normal_names['spreader']=re.findall(r'"([^"]+)"',m.group(2))
    for f in ('warden','flare','crossline'):normal_names[f]=[labels(source(a.repo,rev,f'game/shared/{f}_rank_profile.gd'))[t] for t in range(4,11)]
    normal_names['threadbeam']=[v for _,v in sorted((int(t),v) for t,v in re.findall(r'(\d+)\s*:\s*\[[^\]\n]+?"([^"]+)"\]',source(a.repo,rev,'game/shared/threadbeam_rank_profile.gd')))]
    byid={r['id']:r for r in e['rows']};assert len(byid)==len(e['rows'])==360
    out=[];counts={'geometry_cases':0,'held_controls':0,'tap_comparisons':0,'positive_tap_deltas':0}
    for mod,f in FAMILIES.items():
        expert=labels(source(a.repo,rev,f'game/shared/expert_{f}_profile.gd'));extended=labels(source(a.repo,rev,f'game/shared/extended_{f}_profile.gd'));prev=None
        for t in range(1,31):
            id=f'{mod}:T{t:02d}';g=byid['geometry/'+id];h=byid[id]
            feature=({'pulse':f'{t} straight rays','spreader':f'{t+2} fan rays (base pattern)','warden':f'{t} heavy straight rays','flare':'Split parent with flank children; base cadence','crossline':f'Alternating ±{6+3*t}° ray','threadbeam':'Same-target continuous ramp'}[f] if t<=3 else normal_names[f][t-4] if t<=10 else expert[t] if t<=15 else extended[t])
            src='game/combat/sortie.gd' if t<=3 and f=='threadbeam' else 'game/shared/pulse_cannon.gd' if t<=3 else 'game/shared/deep_weapon_profiles.gd' if t<=10 and f in ('pulse','spreader') else f'game/shared/{f}_rank_profile.gd' if t<=10 else f'game/shared/expert_{f}_profile.gd' if t<=15 else f'game/shared/extended_{f}_profile.gd'
            row={'module':mod,'tier':t,'normal_eligible':t<=20,'expert_eligible':True,'mechanical_feature':feature,'profile_source':src,'qualified_source':rev,'evidence_sha':old,'evidence_kind':'prior actual fixed fixture; not RC7 live hull matchup'}
            dps={}
            assert len(g['cases'])==7
            for c in g['cases']:
                n=c['fixture'];dps[n]=c['damage_per_second'];row[n+'_dps']=dps[n];counts['geometry_cases']+=1
                for field in ('accepted_contacts','fired_signals','lock_ticks','accepted_damage'):
                    if field in c:row[n+'_'+field]=c[field]
            row['no_case_improves_vs_previous']=None if prev is None else all(dps[n]<=prev[n]+1e-8 for n in dps);prev=dps
            for c in h['cases']:
                n=c['fixture'];row[n+'_held_dps']=c['held_damage_per_second'];row[n+'_max_tap_delta']=max(tap['delta_from_held'] for tap in c['taps']);counts['held_controls']+=1;counts['tap_comparisons']+=len(c['taps']);counts['positive_tap_deltas']+=sum(z['delta_from_held']>0 for z in c['taps'])
            out.append(row)
    assert len(out)==180 and counts=={'geometry_cases':1260,'held_controls':330,'tap_comparisons':1980,'positive_tap_deltas':0}
    root=Path(a.out);root.mkdir(parents=True,exist_ok=True)
    with (root/'primary-ladders.csv').open('w',newline='') as f:
        w=csv.DictWriter(f,fieldnames=list(dict.fromkeys(k for r in out for k in r)),lineterminator='\n');w.writeheader();w.writerows(out)
    (root/'primary-ladders.json').write_text(json.dumps({'qualified_source':rev,'evidence_source':old,'evidence_receipts':e['receipts'],'counts':counts,'rows':out},indent=2)+'\n')
    print(json.dumps(counts))
if __name__=='__main__':main()

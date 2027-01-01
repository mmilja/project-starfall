#!/usr/bin/env python3
"""Fail-closed replay of actual C5 isolated hazard and paid-intercept receipts."""
import argparse
from collections import Counter
import json
import math
import re
from pathlib import Path


class Invalid(ValueError):
    pass


def require(condition, reason):
    if not condition:
        raise Invalid(reason)


COHORTS = [
    ('dead_colony', 'r19_salvage_dive', 1902, 6),
    ('event_horizon', 'r22_1_4', 1905, 9),
    ('event_horizon', 'r22_2_4', 1905, 9),
    ('event_horizon', 'r22_2_1', 1905, 9),
    ('dead_colony', 'r19_gantry_rail', 1902, 6),
]
FIT = dict(primary='pulse_cannon', secondary='interceptor_pod', secondary_path='B',
           utility='standard_shield', utility_path='Stock')
B_PROFILE = [(160,45),(170,45),(150,55),(145,65),(140,75)]


def close(a, b, tol=1e-6):
    return abs(a-b) <= tol


def point(v):
    return len(v) == 2 and all(math.isfinite(x) for x in v)


def read_rows(directory, expected_n, cohort):
    d = Path(directory)
    text = (d/'flight.log').read_text()
    marker = f'HAZARD_COMPLETE cohort={cohort} rows={expected_n} failures=0'
    require((d/'exit').read_text().strip() == '0' and text.count(marker) == 1, 'completion marker or process status')
    require('Godot Engine v4.7.2.stable.official.ed1daf0bf' in text, 'engine identity')
    require('R01 PRIVATE CORE READY:' in text, 'real Core entry')
    require(not any(k in text for k in ('SCRIPT ERROR', 'ERROR:', 'WARNING:', 'failed', 'were leaked at exit')), 'unclean runtime log')
    rows = [json.loads(l[len('HAZARD_ROW '):]) for l in text.splitlines() if l.startswith('HAZARD_ROW ')]
    require(len(rows) == expected_n and all(r['cohort'] == cohort for r in rows), 'row count/context')
    for r in rows:
        validate(r)
    return rows


def valid_hex(value):
    return len(value) == 64 and all(c in '0123456789abcdef' for c in value)


def checked_ticks(o, inactive_key):
    require(o['active_ticks'] >= o['overlap_ticks'] >= 0 and o[inactive_key] >= 0, 'physical overlap/ticks')


def validate(r):
    require(0 <= r['cohort'] < len(COHORTS), 'cohort')
    require((r['route'],r['packet'],r['root'],r['rank']) == COHORTS[r['cohort']], 'authored admitted context')
    require(r['fit'] == FIT and r['pressure_revision'] == 20 and r['errors'] == [] and not r['error'] and not r['failures'] and not r['policy_fallback'], 'run authority')
    require(valid_hex(r['source_signature']) and valid_hex(r['certificate_hash']), 'certificate identity')
    require(r['mode'] in ('Normal', 'Bullet Hell ×2') and r['variant'] in ('ordinary','hold_center','tether_aware'), 'mode/variant')
    if r['variant'] == 'hold_center':
        require(r['mode']=='Bullet Hell ×2' and r['effective_policy']=='center' and r['observation_hold_ticks']==300, 'separate hold control')
    else:
        require(r['effective_policy']=='threat' and r['observation_hold_ticks']==0, 'ordinary decision model')
        if r['variant']=='tether_aware':
            require(r['cohort']==2, 'separate tether control')
    f = r['reaction']
    require(f['delay_ticks']==f['first_applied_tick']==f['min_delay']==f['max_delay']==18 and not f['violations']
            and f['submitted']-f['applied']==f['pending']==18, 'unchanged 300 ms reaction')
    require(close(r['seconds'],f['submitted']/60,.002) and r['seconds']<=180.001, 'observed packet duration')
    require(sum((bool(r['clear']),not r['alive'],bool(r['unfinished'])))==1, 'clear/defeat/censor distinction')
    actors={a['serial']:a for a in r['actors']}
    require(len(actors)==len(r['actors']) and all(a['id'] and a['model'] and a['hp']>0 and 0<a['step']<=f['submitted'] for a in actors.values()), 'physical actor entry')
    require(len(actors)==len({a['id'] for a in actors.values()}), 'unique actor slots')
    p=r['packet_receipt']
    require(p['wave']==r['packet'] and p['debit_q']>0 and p['end_q']-p['start_q']==p['debit_q'], 'paid packet identity')
    b=r['budget_events']
    require(1<=len(b)<=2 and b[0]['event']=='commit' and b[0]['resolved_q']==p['start_q'], 'source prepayment')
    require(all(e['kind']=='packet' and e['packet']=='rc2/'+r['packet'] and e['variant']==p['variant'] and e['committed_q']==p['end_q'] for e in b), 'receipt identity')
    if r['clear']:
        require(len(b)==2 and b[1]['event']=='settle' and b[1]['resolved_q']==p['end_q'], 'clear settlement')
    elif len(b)==2:
        require(b[1]['event']=='loss', 'no false settlement')
    launches={l['serial']:l for l in r['launches']}
    require(len(launches)==len(r['launches'])==r['bolt_commits'], 'unique physical bolt commits')
    require(Counter(str(l['kind']) for l in launches.values())==Counter(r['source_kind_counts']), 'bolt type count')
    for l in launches.values():
        require(l['valid'] and l['source'] and 0<=l['source_serial'] and 0<=l['step']<=f['submitted'] and close(l['at'],l['step']/60,.05)
                and point(l['anchor']) and point(l['position']), 'bolt source/time/geometry')
        if l['kind']==0:
            require(l['source_serial'] in actors and actors[l['source_serial']]['id']==l['source'] and actors[l['source_serial']]['step']<=l['step'], 'muzzle ownership')
    cues={}
    for c in r['well_cues']:
        k=(c['serial'],round(c['due']*60),c['pulse'])
        require(k not in cues and actors[c['serial']]['model']=='wellwright' and c['ticks']>0 and c['start']<=c['due'] and point(c['center']),'well cue identity')
        cues[k]=c
    mine_keys={}
    for m in r['mines']:
        require(m['key'] not in mine_keys and m['valid'] and m['source'] and m['serial'] in actors and point(m['origin'])
                and m['ends']>m['active_at']>=m['committed']>=0 and m['width']>0
                and 0<m['first_step']<=m['last_step']<=f['submitted'],'physical mine/pulse ownership/time')
        require(m['fuse_ticks']+m['active_ticks']==m['last_step']-m['first_step']+1,'physical sampled window')
        checked_ticks(m,'fuse_ticks')
        a=actors[m['serial']]
        if m['kind']=='pulse':
            require(a['id']==m['source'] and a['model']=='wellwright' and m['pulse']>=0, 'lens pulse source')
            require(any(c['serial']==m['serial'] and c['pulse']==m['pulse'] and close(c['due'],m['committed'],1/60+1e-6) for c in r['well_cues']), 'actual pulse matches prior cue')
        else:
            require(m['kind']=='mine' and m['pulse']==-1 and a['model']=='mine' and re.fullmatch(r'[^/]+/\d+/mine/'+re.escape(a['id'])+r'(?:__rate2)?(?:__cycle_\d+)?',m['source']), 'authored mine event identity')
        mine_keys[m['key']]=m
    tethers={}
    for t in r['tethers']:
        require(t['id'] not in tethers and t['width']>0 and t['bottom']>t['top'] and t['warning_at']<t['active_at']<t['ends'], 'tether warning/activity')
        checked_ticks(t,'warning_ticks')
        require(any(a['id']==t['owner'] for a in actors.values()) and any(a['id']==t['anchor'] for a in actors.values()), 'tether source/anchor')
        tethers[t['id']]=t
    rails={}
    for rail in r['rails']:
        require(rail['slot'] not in rails and rail['left']<rail['right'] and rail['warning_at']<=rail['active_at']<rail['ends'],'rail window')
        checked_ticks(rail,'warning_ticks')
        rails[rail['slot']]=rail
    for c in r['curves']:
        require(c['source'] and c['serial'] in actors and actors[c['serial']]['id']==c['source']
                and c['step']<=f['submitted'] and point(c['origin']) and c['origin']==c['anchor']
                and close(c['at'],c['step']/60,.05),'curve sourced geometry')
    curve_receipts=Counter((c['source'],c['serial'],c['step'],tuple(c['anchor'])) for c in r['curves'])
    curve_bolts=Counter((l['source'],l['source_serial'],l['step'],tuple(l['anchor'])) for l in launches.values() if l['curve'])
    require(curve_receipts==curve_bolts,'actual curve physical bolt parity')
    for e in r['resolutions']:
        require(e['id'] and e['kind'] in ('belt','controller') and close(e['at'],e['step']/60,.05) and 0<=e['step']<=f['submitted'],'controller receipt identity')
        if e['kind']=='controller':
            require(any(a['id']==e['owner'] for a in actors.values()),'actual controller owner')
    for c in r['curves']:
        require(any(e['kind']=='controller' and e['committed'] and e['step']==c['step'] for e in r['resolutions']), 'curve controller commitment')
    for t in tethers.values():
        if t['active_ticks']>0:
            require(any(e['kind']=='belt' and e['id']==t['id'] and e['committed'] and close(e['at'],t['active_at'],1/60+1e-6) for e in r['resolutions']),'tether commitment')
    for rail in rails.values():
        require(any(e['kind']=='controller' and e['id']==rail['id'] and e['committed'] and close(e['at'],rail['warning_at'],1/60+1e-6) for e in r['resolutions']),'rail controller commitment')
    contacts=r['contacts']
    require(len(contacts)==r['shields_spent']+r['unshielded_contacts'] and len({c['id'] for c in contacts})==len(contacts),'unique accepted contacts')
    require(sum(c['absorbed'] for c in contacts)==r['shields_spent'],'accepted absorbed count')
    last=-1
    spent_bolts=set()
    for c in contacts:
        require(last<c['step']<=f['submitted'] and close(c['at'],c['step']/60,.05) and point(c['ship_from']) and point(c['ship_to']),'contact time/ship')
        if last>=0:
            require((c['step']-last)/60>=r['grace']-1/60-1e-6,'global damage grace')
        last=c['step']
        require(c['shield_after']==c['shield_before']-int(c['absorbed']) and c['absorbed']==(c['shield_before']>0),'absorbed contact conservation')
        require(c['after']==(c['before'] if c['absorbed'] else max(1,c['before']-1)) and c['fatal']==(not c['absorbed'] and c['before']==1),'rank/fatal contact')
        if c['source']==2: # projectile; actual serial's commit precedes accepted hit
            require(c['serial'] in launches and launches[c['serial']]['step']<=c['step'] and c['serial'] not in spent_bolts and c['id']==f"bolt:{c['serial']}", 'accepted projectile source')
            spent_bolts.add(c['serial'])
        elif c['source']==3:
            require(any(p['kind']=='tether' and p['key'] in tethers and p['key'] in c['id'] and p['active_at']-1/60<=c['at']<=p['ends']+1/60 for p in c['physical']), 'physical tether contact')
        elif c['source']==0 and c['cause']=='Rail':
            require(any(p['kind']=='rail' and p['slot'] in rails and rails[p['slot']]['active_at']-1/60<=c['at']<=rails[p['slot']]['ends']+1/60
                        and min(c['ship_from'][0],c['ship_to'][0])<=p['right']+12 and max(c['ship_from'][0],c['ship_to'][0])>=p['left']-12 for p in c['physical']), 'physical rail contact')
        elif c['source']==4 or c['source']==0 and c['cause']=='Lens pulse':
            require(any(p['kind'] in ('mine','pulse') and p['key'] in mine_keys and p['at']-1/60<=c['at']<=p['ends']+1/60 for p in c['physical']), 'physical mine/pulse contact')
        else:
            require(c['source'] in (1,5), 'authored contact source type')
    removed=set()
    for e in r['paid_intercepts']:
        require(e['path']==2 and 1<=e['rank']<=5 and e['cap']==4 and e['charge']==1 and e['seed_root']==f"{r['root']:032x}", 'actual paid B-profile')
        reach,angle=B_PROFILE[e['rank']-1]
        require(close(e['range'],reach) and close(e['half_angle'],math.radians(angle)) and point(e['origin']) and point(e['forward']) and close(e['at'],e['step']/60,.05),'actual paid cone profile')
        ids=e['bolt_serials']
        require(len(ids)==len(set(ids))<=4 and set(ids).isdisjoint(e['remaining']) and removed.isdisjoint(ids) and spent_bolts.isdisjoint(ids), 'paid removal uniqueness')
        require(all(n in launches and launches[n]['step']<=e['step'] and launches[n]['shieldable'] for n in ids),'paid removal source')
        removed.update(ids)
    require(len(r['paid_intercepts'])==r['secondary_spent'],'one paid receipt per charge')
    for k in ('primary','shield','missiles'):
        increment=sum(p['after'][k]-p['before'][k] for p in r['pickups'])
        deduction=sum(c['before']-c['after'] for c in contacts) if k=='primary' else r['shields_spent'] if k=='shield' else r['secondary_spent']
        require(r['initial'][k]+increment-deduction==r['final'][k],f'{k} conservation')
    require(r['initial']['primary']==r['rank'] and r['end_tier']==r['final']['primary'],'entry/end tier authority')


def match_source(a,b):
    for k in ('cohort','mode','route','packet','root','rank','fit','pressure_revision','source_signature','certificate_hash','packet_receipt','initial'):
        require(a[k]==b[k], f'matched actual source {k}')


def run_report(logs):
    logs=Path(logs)
    ordinary=[]; held=[]; counters=[]
    for i in range(len(COHORTS)):
        n,=read_rows(logs/f'final-{i}-normal',1,i)
        s,h=read_rows(logs/f'final-{i}-stress',2,i)
        require(n['variant']==s['variant']=='ordinary' and n['mode']=='Normal' and s['mode']==h['mode']=='Bullet Hell ×2' and h['variant']=='hold_center','ordinary and observation cohort')
        match_source(s,h)
        # Five recovered Normal rows were emitted before a workspace reset;
        # no prior process completion reported. Require exact raw row repeat
        # but count only the completed new process.
        old = [l for l in (logs/f'run-{i}'/'flight.log').read_text().splitlines() if l.startswith('HAZARD_ROW ')]
        new = [l for l in (logs/f'final-{i}-normal'/'flight.log').read_text().splitlines() if l.startswith('HAZARD_ROW ')]
        require(len(old)==1 and old==new,'recovered Normal row repeat')
        ordinary.extend([n,s]); held.append(h)
    for name, idx, mode in [('normal',4,'Normal'),('stress',5,'Bullet Hell ×2')]:
        c,=read_rows(logs/f'final-tether-{name}',1,2)
        require(c['mode']==mode and c['variant']=='tether_aware','tether counter mode')
        match_source(ordinary[idx],c)
        if name=='normal':
            previous,=read_rows(logs/'tether-normal',1,2)
            require(previous==c,'recovered completed tether counter repeat')
        counters.append(c)
    def summary(rows):
        return dict(rows=len(rows),clears=sum(r['clear'] for r in rows),defeats=sum(not r['alive'] for r in rows),
                    censored=sum(r['unfinished'] for r in rows),bolts=sum(r['bolt_commits'] for r in rows),
                    contacts=sum(len(r['contacts']) for r in rows),contact_causes=dict(Counter(c['cause'] for r in rows for c in r['contacts'])),
                    paid=sum(len(r['paid_intercepts']) for r in rows),removed=sum(len(e['bolt_serials']) for r in rows for e in r['paid_intercepts']),
                    mines=sum(len(r['mines']) for r in rows),pulses=sum(m['kind']=='pulse' for r in rows for m in r['mines']),
                    well_cues=sum(len(r['well_cues']) for r in rows),
                    tethers=sum(len(r['tethers']) for r in rows),rail_windows=sum(len(r['rails']) for r in rows),curves=sum(len(r['curves']) for r in rows))
    return dict(ordinary=summary(ordinary),held=summary(held),tether_counters=summary(counters),
                cases=[dict(cohort=r['cohort'],mode=r['mode'],variant=r['variant'],seconds=r['seconds'],contacts=len(r['contacts']),
                            tether_overlap=sum(t['overlap_ticks'] for t in r['tethers']),clear=r['clear'],alive=r['alive'],unfinished=r['unfinished']) for r in ordinary+held+counters])


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--logs', required=True)
    arg=parser.parse_args()
    print(json.dumps(run_report(arg.logs),indent=2,sort_keys=True))


if __name__=='__main__':
    main()

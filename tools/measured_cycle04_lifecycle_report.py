#!/usr/bin/env python3
"""Validate actual cyclic actor, return-reserve and convoy lifecycle receipts."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path


class Invalid(ValueError):
    pass


def require(value, message):
    if not value:
        raise Invalid(message)


def read_row(path, initial_observer=False):
    path = Path(path)
    text = path.read_text()
    prefix = 'LIFECYCLE_ROW '
    rows = [json.loads(s[len(prefix):]) for s in text.splitlines() if s.startswith(prefix)]
    require(len(rows) == 1, 'missing/duplicate actual row')
    row = rows[0]
    marker = f'LIFECYCLE_COMPLETE cohort={row["cohort"]} failures=0'
    require(text.count(marker) == 1 and path.with_name('exit').read_text().strip() == '0', 'completion')
    # First observation retained initial shutdown-only resource messages;
    # fixed observer teardown is verified with independent identical rows.
    require('SCRIPT ERROR' not in text and 'ERROR:' not in text.split(marker)[0], 'runtime error before completion')
    shutdown_errors=[s for s in text.split(marker)[1].splitlines() if s.startswith('ERROR:')]
    require(not shutdown_errors or initial_observer and all('resources still in use at exit' in s or 'RID allocations' in s and 'were leaked at exit' in s for s in shutdown_errors), 'unexpected shutdown errors')
    validate(row)
    return row


def inside(point):
    return 0 <= point[0] < 720 and 0 <= point[1] < 960


def validate(row):
    require(row['errors'] == [] and row['failures'] == 0 and row['pressure_revision'] == 20 and row['source_q'] > 0, 'admission')
    for key in ('source_signature','certificate_hash'):
        require(len(row[key]) == 64 and all(c in '0123456789abcdef' for c in row[key]), key)
    require(row['certified'] and len(row['certified']) == len(set(row['certified'])), 'certificate')
    f = row['reaction']
    require(f['delay_ticks'] == f['first_applied_tick'] == f['min_delay'] == f['max_delay'] == 18 and f['violations'] == 0 and f['pending'] == 18 and f['submitted'] - f['applied'] == 18, 'reaction')
    status = row['status']
    require(status in ('boss_entry','censored','defeat') and not row['clear'] and row['alive'] == (status != 'defeat'), 'prefix is never a full clear')
    if status == 'boss_entry': require(row['source_q'] == row['settled_q'] and row['reserve_completed'], 'source and reserve paid before boss')
    actors = {a['serial']:a for a in row['actor_rows']}
    require(len(actors) == len(row['actor_rows']) and len({(a['wave'],a['id']) for a in actors.values()}) == len(actors), 'unique actor identities')
    clear_map = {r['wave']:r['step'] for r in row['clears']}
    require(len(clear_map) == len(row['clears']), 'unique clear events')
    hits = defaultdict(list)
    for event in row['hit_events']:
        a = actors[event['serial']]
        require(event['kind'] == 'hit' and a['entry_step'] <= event['step'] <= f['submitted'] and 0 <= event['hp'] <= a['hp'], 'hit identity/time/HP')
        if a['end']: require(event['step'] <= a['end_step'], 'hit after disposition')
        hits[a['serial']].append(event)
    returns, repeats = defaultdict(list), defaultdict(list)
    for r in row['returns']:
        a = actors[r['serial']]
        require(a['cyclic'] and a['policy'] == 0 and a['period'] > 0 and r['cycle'] == len(returns[a['serial']]), 'independent return identity')
        require(a['entry_step'] <= r['start_step'] <= f['submitted'] and 0 < r['start_hp'] <= a['hp'], 'return start')
        require(0 <= r['forward_targetable_ticks'] <= r['targetable_ticks'] <= r['visible_ticks'] <= r['ticks'] and r['min_y'] <= r['max_y'], 'nested observed opportunity ticks')
        if r['end_reason']:
            require(r['end_reason'] in ('repeat','kill') and r['start_step'] <= r['end_step'] <= f['submitted'] and 0 <= r['end_hp'] <= a['hp'], 'return settlement')
            require(r['ticks'] == r['end_step'] - r['start_step'], 'exact sampled interval')
            # Selected observed sample had no healing within return; every
            # ending HP is explained by actual accepted hit receipts.
            accepted = [e for e in hits[a['serial']] if e['returning'] and e['cycle']==r['cycle'] and r['start_step']<=e['step']<=r['end_step']]
            require(r['end_hp']==(accepted[-1]['hp'] if accepted else r['start_hp']), 'observed return HP conservation')
            if r['end_reason'] == 'kill': require(r['end_hp'] == 0 and a['end'] == 'kill' and a['end_step'] == r['end_step'], 'physical kill during return')
        else: require(status != 'boss_entry' and a['end'] == '' and r['end_step'] == -1, 'unsettled only on incomplete prefix')
        returns[a['serial']].append(r)
    for event in row['repeats']:
        a = actors[event['serial']]
        prior = returns[a['serial']]
        cycle = event['cycle']
        require(1 <= cycle <= len(prior) and cycle == len(repeats[a['serial']])+1, 'repeat sequence')
        r = prior[cycle-1]
        require(r['end_reason'] == 'repeat' and event['step'] == r['end_step'] and event['hp'] == r['end_hp'] and event['position'] == event['start'] == a['entry'], 'same actor returns to authored entry')
        repeats[a['serial']].append(event)
    for s,a in actors.items():
        end = a['end']
        require(a['policy'] in (0,1,2) and (not a['cyclic'] or a['policy'] == 0), 'completion policy')
        require(a['hit_count'] == len(hits[s]) and a['return_hit_count'] == sum(e['returning'] for e in hits[s]), 'exact accepted hit counts')
        require(a['repeat_count'] == len(repeats[s]) == sum(r['end_reason']=='repeat' for r in returns[s]), 'exact repeat counts')
        for dest, key in [('return_ticks','ticks'),('visible_return_ticks','visible_ticks'),('targetable_return_ticks','targetable_ticks'),('forward_targetable_return_ticks','forward_targetable_ticks')]:
            require(a[dest] == sum(r[key] for r in returns[s]), 'return opportunity conservation')
        if end:
            require(a['entry_step'] <= a['end_step'] <= f['submitted'], 'disposition time')
            if end == 'kill': require(a['end_hp'] == 0 and hits[s] and hits[s][-1]['hp'] == 0, 'actual lethal player hit')
            elif end in ('formation_withdrawal','route_exit'):
                require(a['policy'] == 1 or a['policy'] == 2 and end == 'route_exit', 'only admitted formation/panel departure')
                require(not a['cyclic'] and a['end_hp'] > 0 and not inside(a['end_position']), 'physical retirement outside field')
            else: require(a['policy']==2 and end=='panel_removed' and a['end_hp']==0, 'authored panel removal')
        else: require(status!='boss_entry' and a['wave'] not in clear_map, 'unclassified cleared actor')
        if a['wave'] in clear_map: require(bool(end) and a['end_step'] <= clear_map[a['wave']], 'cleared actor has disposition')
    # Projectiles may have nonactor sources or already committed tails. Only
    # actual source-tagged actor commits are assigned to actor lifetimes.
    serials=set()
    for bolt in row['launches']:
        require(bolt['valid'] and bolt['serial'] not in serials and bolt['source'] and 0<=bolt['step']<=f['submitted'], 'physical projectile source')
        serials.add(bolt['serial'])
        require(not (bolt['kind']==0 and bolt['actor_live'] and bolt['actor_returning']), 'new actor muzzle commit during return')
    require(len(row['contacts']) == row['hits'] and len({e['id'] for e in row['contacts']}) == row['hits'], 'exact accepted contacts')
    deployments = {c['serial']:c for c in row['convoys']}
    require(len(deployments)==len(row['convoys']), 'unique convoy deployment')
    child_ids=defaultdict(set)
    seen=set()
    for c in row['children']:
        a=actors[c['serial']]; dep=deployments[c['source_serial']]
        require(c['serial'] not in seen and c['serial'] != dep['serial'] and c['id'] in dep['children'] and c['id'] == a['id'] and dep['step'] <= c['step'] == a['entry_step'] and a['entry'] == c['origin'], 'authenticated child physical origin')
        seen.add(c['serial']);child_ids[dep['serial']].add(c['id'])
    for s,dep in deployments.items():
        require(actors[s]['id']==dep['id'] and len(dep['children'])==len(set(dep['children'])), 'convoy source')
        if status=='boss_entry': require(child_ids[s]==set(dep['children']), 'all deployed children entered')
    by_key=defaultdict(list)
    for e in row['reserve_events']: by_key[e['key']].append(e)
    for rule in row['reserve_rules']:
        events=by_key.pop(rule['key'],[])
        require(rule['key']==rule['from_wave']+'/'+rule['actor'], 'prepaid rule identity')
        bound=row['reserve_bounds'][rule['to_wave']]
        require(bound['paid']>=bound['maximum']>bound['branches'][0]['q'], 'prepaid branch budget')
        if not events: require(status!='boss_entry', 'missing reserve result');continue
        states=[e['state'] for e in events]
        source=actors[events[0]['source_serial']]
        require(source['id']==rule['actor'] and source['wave']==rule['from_wave'], 'actual original reserve actor')
        if states[0]=='killed': require(source['end']=='kill', 'killed source receipt')
        elif states[0] in ('retreated','escaped'): require(source['end'] in ('formation_withdrawal','route_exit') and source['policy']==1, 'physical original escape')
        else: require(False,'invalid original reserve state')
        if status=='boss_entry':
            if states[0]=='killed':
                require(states==['killed','unused'] and not any(a['wave']==rule['to_wave'] and a['id'] in rule['return_ids'] for a in actors.values()), 'unused branch absent')
            else:
                require(states==[states[0],'admitted']+['returned']*len(rule['return_ids']), 'finite admitted branch')
                targets=[actors[e['return_serial']] for e in events[2:]]
                require({a['id'] for a in targets}==set(rule['return_ids']) and len({a['serial'] for a in targets})==len(targets) and all(a['wave']==rule['to_wave'] and a['serial']!=source['serial'] for a in targets), 'new serials linked to paid formation')
                require(all(e['source_serial']==source['serial'] for e in events), 'same original source serial')
    require(not by_key,'unknown reserve source')


def match(rows):
    require([r['cohort'] for r in rows]==list(range(4)), 'ordinary cohort')
    require([(r['mode'],r['route'],r['root'],r['rank'],r['style']) for r in rows]==[('Normal','the_hive',1801,8,'n04_priority'),('Normal','the_hive',1801,8,'careful'),('Bullet Hell','event_horizon',1802,9,'n04_priority'),('Expert','final_armada',1803,14,'n04_priority')], 'declared contexts')
    for k in ('mode','route','root','rank','fit','source_signature','certificate_hash','certified','source_q','seed','reserve_rules','reserve_bounds'):
        require(rows[0][k]==rows[1][k], f'matched source {k}')


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--logs',type=Path,required=True);a=p.parse_args()
    rows=[read_row(a.logs/f'repeat-{i}'/'flight.log') for i in range(4)]
    match(rows)
    for i,r in enumerate(rows):
        require(r==read_row(a.logs/f'final-{i}'/'flight.log',initial_observer=True), f'repeat differs: {i}')
        actors=r['actor_rows']; dispositions=Counter(a['end'] for a in actors)
        print(f"{i} {r['mode']} {r['route']} {r['status']} {r['seconds']:.3f}s | {len(actors)} arrivals {dict(dispositions)} | {len(r['returns'])} returns/{len(r['repeats'])} repeats | {sum(a['return_hit_count'] for a in actors)} return hits | {len(r['convoys'])}/{len(r['children'])} convoy/child | {len(r['launches'])} physical bolts | {r['hits']} player contacts | reserve {[e['state'] for e in r['reserve_events']]}")
    counter=read_row(a.logs/'counter-0'/'flight.log')
    for k in ('mode','route','root','rank','fit','source_signature','certificate_hash','certified','source_q','seed','reserve_rules','reserve_bounds'):
        require(rows[0][k]==counter[k], f'counter source {k}')
    require(counter['cohort']==0 and counter['style']==rows[0]['style'], 'counter policy context')
    cause=read_row(a.logs/'cause-0'/'flight.log')
    require({k:v for k,v in cause.items() if k!='source_window'}==counter,'read-only source-window observation changed flight')
    w=cause['source_window']
    require(0<=w['forward']<=w['targetable']<=w['visible']<=w['sampled'] and 0<=w['relay_blocked']<=w['visible'] and 0<=w['targetable_before_withdrawal']<=w['targetable'] and 0<=w['withdrawing']<=w['sampled'],'source-window nested opportunity')
    print(f"Source-window observation: {w}")
    print(f"Separate source-priority counter: {counter['status']} {counter['seconds']:.3f}s | {len(counter['actor_rows'])} arrivals | reserve {[e['state'] for e in counter['reserve_events']]}")
    print('Four exact repeated prefix rows plus one matched counter; actor lifecycle and physical paid-source checks passed.')


if __name__=='__main__':main()

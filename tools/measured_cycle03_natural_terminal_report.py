#!/usr/bin/env python3
"""Independent receipt validation for optional natural terminal diagnostics."""
import argparse
import hashlib
import json
from decimal import Decimal, ROUND_HALF_UP, localcontext
from pathlib import Path


class Invalid(ValueError):
    pass


def require(condition, message):
    if not condition:
        raise Invalid(message)


def chance(expected, rank, cap):
    if rank < 1 or rank >= cap or expected <= rank * 100:
        return 0
    whole, remainder = divmod(expected - rank * 100, 100)
    with localcontext() as ctx:
        ctx.prec = 40
        factor = int((Decimal(1_000_000) * (Decimal('1.5') ** (Decimal(remainder) / 100))).to_integral_value(rounding=ROUND_HALF_UP))
    n, d = 2500 * factor * 3 ** whole, 1_000_000 * 2 ** whole
    return max(100, min(8500, (n + d // 2) // d))


def sample(seed, token):
    key = f'starfall/weapon-loot/v1:{seed}:{len(token.encode())}:{token}'
    return int(hashlib.sha256(key.encode()).hexdigest()[:8], 16)


def read_row(path):
    text = Path(path).read_text()
    require('SCRIPT ERROR' not in text and 'ERROR:' not in text, f'{path}: engine error')
    prefix = 'NATURAL_TERMINAL_ROW '
    rows = [json.loads(line[len(prefix):]) for line in text.splitlines() if line.startswith(prefix)]
    require(len(rows) == 1, f'{path}: missing/duplicate row')
    row = rows[0]
    require(text.count(f'NATURAL_TERMINAL_COMPLETE cohort={row["cohort"]} failures=0') == 1, f'{path}: completion')
    require(Path(path).with_name('exit').read_text().strip() == '0', f'{path}: nonzero exit')
    validate(row)
    return row


def validate(r):
    require(r['failures'] == 0 and r['pressure_revision'] == 20 and r['source_q'] > 0, 'admission')
    for key in ('source_signature', 'certificate_hash'):
        require(len(r[key]) == 64 and all(c in '0123456789abcdef' for c in r[key]), key)
    require(r['certified'] and len(set(r['certified'])) == len(r['certified']), 'certified roots')
    f = r['reaction']
    require(f['delay_ticks'] == f['first_applied_tick'] == f['min_delay'] == f['max_delay'] == 18 and f['violations'] == 0 and f['pending'] == 18 and f['submitted'] - f['applied'] == 18, 'reaction')
    entry, end = r['entry'], r['ending']
    require(bool(entry) and bool(end) and entry['recovery'] and entry['rank'] > 0, 'actual boss entry')
    require(entry['step'] <= f['submitted'] and len(entry['hp']) == len(end['hp']) and all(h > 0 for h in entry['hp']), 'starting stock')
    hp = entry['hp'].copy()
    destroyed = {}
    prior_step = entry['step']
    for d in r['part_damage']:
        p = d['part']
        require(0 <= p < len(hp) and prior_step <= d['step'] <= f['submitted'], 'part identity/time')
        require(d['before'] == hp[p] and 0 <= d['after'] < d['before'] and d['destroyed'] == (d['after'] == 0), 'damage conservation')
        hp[p] = d['after']
        if d['destroyed']:
            require(p not in destroyed, 'duplicate destruction')
            destroyed[p] = d
        prior_step = d['step']
    require(hp == end['hp'] and end['rank'] == r['end_tier'], 'final stock/rank')
    require(r['settled_q'] <= r['source_q'] and r['settled_q'] == r['source_q'], 'terminal source budget')
    if r['clear']:
        require(r['alive'] and not r['timeout'] and hp[0] == 0 and end['outcome'] == 3, 'clear settlement')
        require(all(p > 0 and hp[p] > 0 for p in end['survivors']), 'intact salvage')
        require(set(end['offered_salvage']) <= set(end['survivors']), 'demo salvage eligibility')
        require(bool(end['confirmed_id']) == bool(end['offered_salvage']), 'salvage confirmation')
    elif r['alive']:
        require(r['timeout'] and end['outcome'] == 0 and hp[0] > 0, 'censored observation, not defeat')
    else:
        require(not r['timeout'] and end['outcome'] == 1, 'genuine defeat')
    require(not end['recovery_remaining'], 'unsettled terminal recovery')
    prior_step = entry['step'] - 1
    last = None
    for e in r['exposure_changes']:
        require(prior_step < e['step'] <= f['submitted'] and len(set(e['open'])) == len(e['open']) and all(0 <= p < len(hp) for p in e['open']) and e['open'] != last, 'exposure transition')
        prior_step, last = e['step'], e['open']
    require(r['exposure_changes'], 'no exposure observation')
    # Physical projectile commits, not all boss hazards (direct rails/contacts
    # can exist without a projectile). Do not count launches as hits.
    serials = set()
    for attack in r['boss_launches']:
        require(attack['serial'] not in serials and attack['source_valid'] and attack['source_kind'] in (1, 2), 'physical attack source')
        require(attack['source'].startswith(Path(entry['scene']).stem + '/') and attack['position'] == attack['anchor'] and entry['step'] <= attack['step'] <= f['submitted'], 'physical attack anchor')
        serials.add(attack['serial'])
    seen_contacts = set()
    for hit in r['boss_contacts']:
        require(hit['id'] not in seen_contacts and entry['step'] <= hit['step'] <= f['submitted'], 'unique boss contact')
        require(hit['shield_after'] == hit['shield_before'] - int(hit['absorbed']) and hit['after'] == max(1, hit['before'] - int(not hit['absorbed'])), 'contact resource conservation')
        seen_contacts.add(hit['id'])
    require(len(seen_contacts) <= r['hits'], 'boss contacts subset')
    decisions, removed = {}, {}
    for rec in r['recovery_trace']:
        token = rec['id']
        if 'removed' in rec:
            require(token in decisions and decisions[token]['offered'] and token not in removed and rec['step'] >= decisions[token]['step'] and rec['removed'] in ('missed', 'collected', 'fatal', 'victory', 'retry'), 'physical removal')
            removed[token] = rec
            continue
        p = rec['part']
        require(p > 0 and p in destroyed and token not in decisions and not any(d['offered'] for d in decisions.values()), 'unique eligible component recovery')
        require(token == f'terminal-part-recovery/v1/{Path(entry["scene"]).stem}/{p}' and rec['source_position'] == destroyed[p]['center'] and rec['step'] == destroyed[p]['step'], 'recovery origin/settlement')
        expected = chance(entry['expected_centi'], rec['rank'], entry['cap'])
        require(rec['chance'] == expected and rec['offered'] == (sample(entry['loot_seed'], token) * 10000 < expected * 2**32), 'deterministic recovery decision')
        decisions[token] = rec
    physical = {p['source']: p for p in r['physical_recovery']}
    require(len(physical) == len(r['physical_recovery']) and set(physical) == {k for k, v in decisions.items() if v['offered']} == set(removed), 'physical offer lifecycle')
    for token,p in physical.items():
        require(p['physical'] and p['kind'] == 0 and p['birth'] == decisions[token]['source_position'] and p['first_step'] == decisions[token]['step'] and p['last_step'] <= removed[token]['step'], 'physical drop identity')
        if removed[token]['removed'] == 'collected':
            require(any(a['kind'] == 0 and a['step'] == removed[token]['step'] and a['after']['primary'] == min(entry['cap'], a['before']['primary'] + 1) for a in r['boss_pickups']), 'collection grants one temporary rank')


def match(rows, counter):
    require([r['cohort'] for r in rows] == list(range(4)) and all(r['boss_fire'] == 'open' for r in rows), 'ordinary cohort')
    require([(r['mode'], r['route'], r['root'], r['rank'], r['primary'], r['style']) for r in rows] == [('Normal','orbital_defense',1701,3,'pulse_cannon','n04_priority'),('Normal','orbital_defense',1701,3,'pulse_cannon','careful'),('Normal','the_hive',1702,8,'pulse_cannon','n04_priority'),('Expert','orbital_defense',1703,8,'crossline_cannon','n04_priority')], 'declared contexts')
    for a,b in [(rows[0], rows[1]), (rows[3], counter)]:
        for k in ('mode','route','root','rank','fit','source_signature','certificate_hash','certified','source_q','seed'):
            require(a[k] == b[k], f'matched source {k}')
    require(counter['cohort'] == 3 and counter['boss_fire'] == 'hold' and counter['style'] == rows[3]['style'] and counter['entry'] == rows[3]['entry'], 'matched counter entry')


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--logs', type=Path, required=True)
    args = p.parse_args()
    rows = [read_row(args.logs / f'final-{i}' / 'flight.log') for i in range(4)]
    counter = read_row(args.logs / 'counter-3' / 'flight.log')
    match(rows, counter)
    aim = read_row(args.logs / 'aim-3' / 'flight.log')
    match(rows, aim)
    for i, row in enumerate(rows):
        original = read_row(args.logs / f'run-{i}' / 'flight.log')
        require({k:v for k,v in row.items() if k != 'boss_fire'} == original, f'ordinary repeat differed: {i}')
    for label, r in zip(['ordinary'] * 4 + ['hold-only counter','persistent-aim counter'], rows + [counter,aim]):
        status = 'clear' if r['clear'] else 'censored' if r['alive'] else 'defeat'
        print(f"{label}: {r['cohort']} {r['boss_fire']} {r['mode']} {r['route']} {status} {r['seconds']:.3f}s | boss {r['boss_seconds']:.3f}s | rank {r['entry']['rank']}→{r['end_tier']} | all/boss hits {r['hits']}/{len(r['boss_contacts'])} | HP {r['ending']['hp']} | launches {len(r['boss_launches'])} | recovery {len(r['physical_recovery'])} | salvage {r['ending']['confirmed_id'] or 'none'}")
    print('Four ordinary exact repeats; two matched counters; all receipt contracts passed.')


if __name__ == '__main__':
    main()

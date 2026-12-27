"""Generate deterministic, source-probe-derived bank; reject incomplete release."""
import argparse, json, pathlib, collections
p=argparse.ArgumentParser()
p.add_argument('logs', type=pathlib.Path)
p.add_argument('output', type=pathlib.Path)
p.add_argument('--partial-local', action='store_true')
args=p.parse_args()
routes=['orbital_defense','dead_colony','crimson_nebula','the_hive','event_horizon','final_armada']
modes=['normal_campaign_contract_v1','expert_foundation_contract_v1','bullet_campaign_contract_v1','expert_bullet_campaign_contract_v1']
rows=[]
for path in sorted(args.logs.glob('*.log')):
    lines=path.read_text().splitlines()
    matching=[l for l in lines if l.startswith('RC7 L42 CYCLIC BANK {')]
    if not matching:continue
    if len(matching)!=1 or 'RC7 L42 CYCLIC BANK CERTIFIED' not in lines:raise SystemExit(f'Uncertified source: {path}')
    row=json.loads(matching[0].split('BANK ',1)[1])
    assert row['route'] in routes and row['director'] in modes and row['version']==8 and row['total_q']>0
    assert len(row['source_signature'])==64 and len(row['root'])==32 and row['periods']
    rows.append(row)
groups=collections.defaultdict(list)
for row in rows:groups[(row['route'],row['director'])].append(row)
for group,items in groups.items():
    assert len(set(r['root'] for r in items))==len(items)
    assert len(set(r['total_q'] for r in items))==1, group
if not args.partial_local:
    assert len(groups)==24 and all(len(items)>=2 for items in groups.values()), 'RC bank must cover 24 exact route/mode pairs with ≥2 roots each'
rows.sort(key=lambda r:(routes.index(r['route']),modes.index(r['director']),int(r['root'],16)))
args.output.parent.mkdir(parents=True,exist_ok=True)
args.output.write_text('extends RefCounted\n# Generated from exact actual campaign cyclic source probes.\nconst DATA := """'+json.dumps(rows,sort_keys=True,separators=(',',':'))+'"""\n')
print(f'RC7 L42 bank: {len(rows)} qualified roots, {len(groups)}/24 route/mode pairs')

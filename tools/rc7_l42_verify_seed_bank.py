"""Reproduce the exact committed data for every source/mode/root."""
import argparse, pathlib, json
p=argparse.ArgumentParser()
p.add_argument('action',choices=['roots','verify'])
p.add_argument('route')
p.add_argument('mode')
p.add_argument('--logs',type=pathlib.Path)
args=p.parse_args()
bank=pathlib.Path('game/rc/rc7_cyclic_seed_bank_data.gd').read_text()
data=json.loads(bank.split('"""',1)[1].rsplit('"""',1)[0])
assert len({(r['route'],r['director']) for r in data})==24
rows=[r for r in data if r['route']==args.route and r['director']==args.mode]
assert len(rows)>=2 and len({r['root'] for r in rows})==len(rows) and len({r['total_q'] for r in rows})==1
if args.action=='roots':
    print('\n'.join(r['root'] for r in rows))
else:
    assert args.logs
    for row in rows:
        lines=(args.logs/(row['root']+'.log')).read_text().splitlines()
        assert 'RC7 L42 CYCLIC BANK CERTIFIED' in lines
        witnesses=[json.loads(line.split('BANK ',1)[1]) for line in lines if line.startswith('RC7 L42 CYCLIC BANK {')]
        assert witnesses==[row], f"Source certificate mismatch: {args.route}/{args.mode}/{row['root']}"
    print(f'RC7 L42 exact bank verified {args.route}/{args.mode}: {len(rows)} roots')

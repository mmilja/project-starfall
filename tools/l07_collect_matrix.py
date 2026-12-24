#!/usr/bin/env python3
"""Verify complete CI shard identities and markers, then construct exact rows."""
import argparse, json, hashlib, sys
from pathlib import Path
from run_l06_shards import complete, sha
from encounter_balance_report import expand_plan, validate_against, load_rows

def main():
    a=argparse.ArgumentParser()
    for name in ('root','plan','out','identity','game-tree','cycle'):
        a.add_argument('--'+name,required=True)
    q=a.parse_args()
    root=Path(q.root); plan=Path(q.plan); out=Path(q.out)
    out.mkdir(parents=True,exist_ok=True)
    expected={i:(0,0) for i in range(48)}
    for i,scenario in enumerate(json.loads(plan.read_text())['situations']):
        n,c=expected[i%48]
        expected[i%48]=(n+1,c+len(scenario['ranks'])*len(scenario['fits'])*len(scenario['policies']))
    identity={'source_identity':q.identity,'plan_sha256':sha(plan),'shards':48,'cycle':q.cycle,'pilot_sha256':sha(Path(__file__).parent/'l06_encounter_matrix.gd')}
    groups=list(root.glob('encounter-*-group-*'))
    assert len(groups)==12, f'expected 12 groups, got {len(groups)}'
    logs={}; hashes={}
    for group in groups:
        assert json.loads((group/'identity.json').read_text())==identity, group
        assert (group/'game-tree.txt').read_text().strip()==q.game_tree, group
        idx=int(group.name.rsplit('-',1)[1])
        files=sorted(group.glob('[0-9][0-9][0-9].log'))
        assert {int(f.stem) for f in files}==set(range(idx*4,idx*4+4)),group
        for f in files:
            i=int(f.stem)
            assert i not in logs and complete(f,i,48,expected[i]), f
            logs[i]=f; hashes[str(i)]=sha(f)
    assert set(logs)==set(range(48))
    rows=load_rows([str(logs[i]) for i in sorted(logs)],"L06 row ")
    planned,_=expand_plan(str(plan))
    guard=validate_against(rows,planned,q.cycle,False,q.cycle=='baseline')
    assert len(rows)==4752
    (out/'rows.jsonl').write_text(''.join(json.dumps(r,separators=(',',':'),ensure_ascii=False)+'\n' for r in rows.values()))
    (out/'identity.json').write_text(json.dumps({**identity,'game_tree':q.game_tree,'shard_log_sha256':hashes,'guard':guard},indent=2)+'\n')
    print(f'Encounter Lab {q.cycle}: {len(rows)} exact validated rows from 48 shards')
if __name__=='__main__':main()

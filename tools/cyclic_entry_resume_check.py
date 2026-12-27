#!/usr/bin/env python3
"""Verify every actual resumed flight against independently archived source proofs."""
import argparse, gzip, itertools, json
from pathlib import Path
from l40_reaction_report import context, key, validate_timing

def require(test, message):
    if not test: raise ValueError(message)

def main():
    p=argparse.ArgumentParser()
    for arg in ('log','plan','preflight'):
        p.add_argument('--'+arg,type=Path,required=True)
    p.add_argument('--shard',type=int,required=True)
    a=p.parse_args()
    require(0<=a.shard<18,'Invalid shard')
    plan=json.loads(a.plan.read_text())
    lines=a.log.read_text().splitlines()
    require(f'L22 matrix shard={a.shard}/18 selected=2 contexts=12 cases=72 failures=0' in lines,'Incomplete shard')
    require(not any(l.startswith(('SCRIPT ERROR:','ERROR:')) and 'resources still in use at exit' not in l for l in lines),'Engine errors')
    require(sum(l.startswith('L22 memo receipt ') for l in lines)==60,'Missing exact per-fit memo admissions')
    rows=[json.loads(l[8:]) for l in lines if l.startswith('L22 row ')]
    contexts=[json.loads(l[12:]) for l in lines if l.startswith('L22 context ')]
    expected={(s['route'],s['packet'],n,m):s for i,s in enumerate(plan['contexts']) if i%18==a.shard for n,m in itertools.product(s['roots'],plan['modes'])}
    require(len(contexts)==len(expected)==12 and {context(c) for c in contexts}==set(expected),'Wrong actual context')
    require(len(rows)==72 and {key(r) for r in rows}=={(*c,w) for c,w in itertools.product(expected,plan['primaries'])},'Wrong actual flights')
    with gzip.open(a.preflight,'rt') as f: preflight=list(map(json.loads,f))
    certs={context(r):r['certificate'] for r in preflight}
    require(len(preflight)==len(certs)==216,'Wrong archived independent proof coverage')
    current={context(c):c for c in contexts}
    for r in rows:
        k=context(r); c=current[k]
        validate_timing(r,300)
        require(not r['error'] and sum((bool(r['clear']),not r['alive'],bool(r['unfinished'])))==1,'Invalid actual outcome')
        require(r['cyclic_certificate']==certs[k],'Independent proof mismatch')
        require(r['entry_rank']==c['rank']==expected[k]['entry_rank'] and r['pressure_revision']==c['pressure_revision']==20,'Wrong initial rank or revision')
        require(all(r[f]==c[f] for f in ('source_signature','base_signature','debit_q','variant','enemy_seed')),'Wrong runtime source')
        require(r['fit_secondary']=='missile_burst' and r['fit_utility']=='standard_shield' and r['aim']=='geometry' and r['policy']=='threat' and not r['policy_fallback'],'Wrong actual fit/pilot')
    print(f'Verified shard {a.shard}: 72 actual 300 ms flights; 12 independently reproduced certificates; 60 exact memo admissions.')
if __name__=='__main__':main()

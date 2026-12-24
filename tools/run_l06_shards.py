#!/usr/bin/env python3
"""Run exact encounter cases in independent resumable Godot processes.
No process timeout; the pilot detects a simulated packet ceiling as an error.
Use modest workers; log each independent shard atomically after completion.
"""
import argparse, concurrent.futures, hashlib, json, os, re, shutil, subprocess, tempfile, time
from pathlib import Path

MARKER=re.compile(r'^L06 matrix shard=(\d+)/(\d+) situations=(\d+) cases=(\d+) failures=(\d+)$')
def sha(path):return hashlib.sha256(Path(path).read_bytes()).hexdigest()
def complete(path,index,shards,expected):
    if not path.is_file():return False
    try:
        lines=path.read_text().splitlines();marks=[MARKER.fullmatch(l) for l in lines];marks=[m for m in marks if m]
        if len(marks)!=1 or tuple(map(int,marks[0].groups()))!=(index,shards,expected[0],expected[1],0):return False
        rows=[json.loads(l.removeprefix('L06 row ')) for l in lines if l.startswith('L06 row ')]
        return len(rows)==expected[1] and not any(r.get('error') for r in rows)
    except (OSError,ValueError):return False

def main():
    a=argparse.ArgumentParser();a.add_argument('--godot',required=True);a.add_argument('--repo',required=True);a.add_argument('--plan',required=True);a.add_argument('--out',required=True);a.add_argument('--shards',type=int,default=48);a.add_argument('--workers',type=int,default=3);a.add_argument('--indexes',default='');a.add_argument('--cycle',choices=('baseline','post'),default='baseline');a.add_argument('--identity',required=True,help='Exact baseline/candidate source identifier; never reuse output for another identity');q=a.parse_args()
    plan=Path(q.plan).resolve();repo=Path(q.repo).resolve();out=Path(q.out).resolve();out.mkdir(parents=True,exist_ok=True)
    data=json.loads(plan.read_text());situations=data['situations'];expected={i:(0,0) for i in range(q.shards)}
    for i,scenario in enumerate(situations):
        n,c=expected[i%q.shards];expected[i%q.shards]=(n+1,c+len(scenario['ranks'])*len(scenario['fits'])*len(scenario['policies']))
    identity={'source_identity':q.identity,'plan_sha256':sha(plan),'shards':q.shards,'cycle':q.cycle,'pilot_sha256':sha(repo/'tools/l06_encounter_matrix.gd')}
    ip=out/'identity.json'
    if ip.exists() and json.loads(ip.read_text())!=identity:raise ValueError('Refusing to mix different source, plan, pilot or shard identity')
    ip.write_text(json.dumps(identity,indent=2)+'\n')
    chosen=[int(x) for x in q.indexes.split(',') if x] if q.indexes else list(range(q.shards))
    def run(i):
        path=out/f'{i:03d}.log'
        if complete(path,i,q.shards,expected[i]):return (i,'already complete')
        if path.exists():path.rename(out/f'{i:03d}.failed-{time.time_ns()}.log')
        temp=out/f'{i:03d}.partial.log'
        if temp.exists():temp.rename(out/f'{i:03d}.interrupted-{time.time_ns()}.log')
        isolated=Path(tempfile.mkdtemp(prefix=f'starfall-l06-{i:03d}-'))
        for name in ('data','config','cache'): (isolated/name).mkdir(parents=True,exist_ok=True)
        env=dict(os.environ,XDG_DATA_HOME=str(isolated/'data'),XDG_CONFIG_HOME=str(isolated/'config'),XDG_CACHE_HOME=str(isolated/'cache'),APPDATA=str(isolated/'data'))
        cmd=[q.godot,'--headless','--path','game','--fixed-fps','60','--script','../tools/l06_encounter_matrix.gd','res://rc/private_core_entry.tscn','--',f'--plan={plan}',f'--shard={i}',f'--shards={q.shards}',f'--cycle={q.cycle}']
        start=time.monotonic()
        with temp.open('wb') as log:
            rc=subprocess.run(cmd,cwd=repo,env=env,stdout=log,stderr=subprocess.STDOUT).returncode
        shutil.rmtree(isolated,ignore_errors=True)
        if rc==0 and complete(temp,i,q.shards,expected[i]):temp.rename(path);return (i,f'complete {expected[i][1]} cases {time.monotonic()-start:.1f}s')
        temp.rename(out/f'{i:03d}.failed-{time.time_ns()}.log');return (i,f'failed exit {rc}; preserve log')
    pending=[i for i in chosen if expected[i][0]]
    with concurrent.futures.ThreadPoolExecutor(max_workers=q.workers) as pool:
        futures={pool.submit(run,i):i for i in pending}
        for f in concurrent.futures.as_completed(futures):print(*f.result(),flush=True)
    done=sum(complete(out/f'{i:03d}.log',i,q.shards,expected[i]) for i in pending)
    print(f'L06 shard batch selected={len(pending)} complete={done}',flush=True)
    raise SystemExit(0 if done==len(pending) else 1)
if __name__=='__main__':main()

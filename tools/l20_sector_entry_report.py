#!/usr/bin/env python3
"""Source and row validation; per-primary start-tier defeat target, not a CI fail."""
import argparse, itertools, json, statistics, math
from pathlib import Path
from l12_bullet_stress_report import require, read_rows
MODES=("Normal","Bullet Hell","Bullet Hell ×2")
def context_key(r):
    return r["route"],r["packet"],r["root"],r["mode"]
def main():
    p=argparse.ArgumentParser()
    p.add_argument("--root",type=Path,required=True)
    p.add_argument("--out",type=Path,required=True)
    p.add_argument("--plan",type=Path,required=True)
    p.add_argument("--source",required=True)
    p.add_argument("--game-tree",required=True)
    p.add_argument("--shards",type=int,required=True)
    a=p.parse_args()
    plan=json.loads(a.plan.read_text())
    assert plan["modes"]==list(MODES)
    ctx_plan={(s["route"],s["packet"],n,m):s for s in plan["contexts"] for n,m in itertools.product(s["roots"],MODES)}
    raw=[];contexts=[]
    for shard in range(a.shards):
        d=a.root/f"base-entry-group-{shard}"
        require((d/"source.txt").read_text().strip()==a.source and (d/"game-tree.txt").read_text().strip()==a.game_tree,"Source identity mismatch")
        ms=(d/"matrix.log").read_text()
        n=sum(i%a.shards==shard for i in range(len(plan["contexts"])))
        require(f"L20 matrix shard={shard}/{a.shards} selected={n} contexts={n*6} cases={n*36} failures=0" in ms,"Missing complete shard")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in ms.splitlines()),"Engine error")
        raw.extend(read_rows(d/"matrix.log","L20 row "))
        contexts.extend(read_rows(d/"matrix.log","L20 context "))
    seen={context_key(r):r for r in contexts}
    require(len(seen)==len(contexts) and set(seen)==set(ctx_plan),"Missing source context")
    for k,c in seen.items():
        require(c["rank"]==ctx_plan[k]["entry_rank"],"Not sector starting rank")
        if k[-1]=="Bullet Hell ×2":
            b=seen[(*k[:-1],"Bullet Hell")]
            require(all(c[x]==b[x] for x in ("source_signature","debit_q","enemy_seed","variant")),"Experimental stress parent mismatch")
    indexed={(*context_key(r),r["fit_primary"]):r for r in raw}
    require(len(indexed)==len(raw) and set(indexed)=={(*k,w) for k,w in itertools.product(ctx_plan,plan["primaries"])},"Missing or duplicate flight")
    for r in raw:
        k=context_key(r);c=seen[k]
        require(r["entry_rank"]==c["rank"] and r["policy"]=="threat" and r["aim"]=="geometry","Pilot/rank changed")
        require(r["fit_secondary"]=="missile_burst" and r["fit_utility"]=="standard_shield","Support fit changed")
        require(all(r[x]==c[x] for x in ("source_signature","debit_q","enemy_seed","variant")),"Runtime manifest changed")
        require(not r["error"] and sum((bool(r["clear"]),not r["alive"],bool(r["unfinished"])))==1,"Invalid flight outcome")
    report=["# L20 sector-entry difficulty baseline","",f"{len(raw)} real isolated flights; all six primaries; actual sector entry tier; geometry-aware active threat policy; fixed stock support; independent production seed streams documented. This is diagnostic, not a human loss probability.","","| Primary | Mode | Flights | Clear | Genuine losses | Unfinished | Loss rate | Meets ×2 ≥50%? | Median peak bolts | Median end tier |","|---|---|---:|---:|---:|---:|---:|---|---:|---:|"]
    for primary,mode in itertools.product(plan["primaries"],MODES):
        rs=[r for r in raw if r["mode"]==mode and r["fit_primary"]==primary]
        lost=sum(not r["alive"] for r in rs);clear=sum(r["clear"] for r in rs)
        report.append("|"+"|".join(map(str,(primary,mode,len(rs),clear,lost,len(rs)-clear-lost,f"{100*lost/len(rs):.1f}%",("yes" if lost*2>=len(rs) else "no") if mode==MODES[-1] else "—",statistics.median(r["peak_bolts"] for r in rs),statistics.median(r["end_tier"] for r in rs))))+"|")
    report+=["","## Coverage",""]
    for mode in MODES:
        obs={model for r in raw if r["mode"]==mode for model in r["model_seen_counts"]}
        report.append(f"- {mode}: {len(obs)} observed physical models: {', '.join(sorted(obs))}.")
    report+=["","The minimum is ≥50% genuine defeats **per weapon**, not averaged. A baseline can legitimately miss the target; report it and calibrate shared base rather than deliberately force damage. Source context signature and receipt prove admission, not human fairness."]
    a.out.mkdir(parents=True,exist_ok=True)
    (a.out/"summary.md").write_text("\n".join(report)+"\n",encoding="utf-8")
    (a.out/"rows.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in raw),encoding="utf-8")
    (a.out/"contexts.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in contexts),encoding="utf-8")
    print(f"L20 verified {len(contexts)} contexts, {len(raw)} flights")
if __name__=="__main__":main()

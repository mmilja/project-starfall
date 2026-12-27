#!/usr/bin/env python3
"""Cyclic L42 exact-source delayed benchmark. Outcome targets are design
criteria, not CI success conditions; technical source/timing errors fail."""
import argparse, itertools, json, statistics, gzip, subprocess, hashlib
from pathlib import Path
from l12_bullet_stress_report import require, read_rows
from l40_reaction_report import key, context, validate_timing, STABLE

MODES=("Normal","Bullet Hell","Bullet Hell ×2")

def main():
    p=argparse.ArgumentParser()
    for arg in ("root","out","plan"):
        p.add_argument("--"+arg,type=Path,required=True)
    for arg in ("source","game-tree"):
        p.add_argument("--"+arg,required=True)
    p.add_argument("--baseline",type=Path)
    p.add_argument("--preflight",type=Path,required=True)
    p.add_argument("--shards",type=int,default=18)
    p.add_argument("--resumed-source",required=True)
    p.add_argument("--overlap",type=Path,required=True)
    a=p.parse_args()
    plan=json.loads(a.plan.read_text())
    require(plan["modes"]==list(MODES),"Wrong modes")
    expected={(s["route"],s["packet"],n,m):s for s in plan["contexts"] for n,m in itertools.product(s["roots"],MODES)}
    expected_keys={(*c,w) for c,w in itertools.product(expected,plan["primaries"])}
    rows=[];contexts=[]; provenance=[]
    for shard in range(a.shards):
        d=a.root/f"cyclic-entry-group-{shard}"
        source=(d/"source.txt").read_text().strip()
        require(source in (a.source,a.resumed_source) and (d/"game-tree.txt").read_text().strip()==a.game_tree,"Wrong exact source")
        if source==a.resumed_source:
            require(shard in [11,12,13,14,15,16,17],"Unexpected resumed shard")
            require(sum(l.startswith("L22 memo receipt ") for l in (d/"matrix.log").read_text().splitlines())==60,"Incomplete memo admissions")
            subprocess.run(["sha256sum","--check",str(d/"memo-files.txt")],check=True,capture_output=True)
        subprocess.run(["sha256sum","--check",str(d/"pilots.txt")],check=True,capture_output=True)
        provenance.append({"shard":shard,"source":source,"game_tree":a.game_tree,"log_sha256":hashlib.sha256((d/"matrix.log").read_bytes()).hexdigest()})
        log=d/"matrix.log";s=log.read_text()
        n=sum(i%a.shards==shard for i in range(len(plan["contexts"])))
        require(f"L22 matrix shard={shard}/{a.shards} selected={n} contexts={n*6} cases={n*36} failures=0" in s,"Missing complete shard")
        require(not any(l.startswith(("SCRIPT ERROR:","ERROR:")) and "resources still in use at exit" not in l for l in s.splitlines()),"Engine error")
        rows.extend(read_rows(log,"L22 row "));contexts.extend(read_rows(log,"L22 context "))
    overlap=a.overlap
    require((overlap/"source.txt").read_text().strip()==a.resumed_source and (overlap/"game-tree.txt").read_text().strip()==a.game_tree,"Wrong overlap source")
    subprocess.run(["sha256sum","--check",str(overlap/"memo-files.txt")],check=True,capture_output=True)
    subprocess.run(["sha256sum","--check",str(overlap/"pilots.txt")],check=True,capture_output=True)
    require(sum(l.startswith("L22 memo receipt ") for l in (overlap/"matrix.log").read_text().splitlines())==60,"Incomplete overlap admissions")
    original=a.root/"cyclic-entry-group-4"/"matrix.log"
    require(read_rows(original,"L22 row ")==read_rows(overlap/"matrix.log","L22 row "),"Overlap actual flight outcomes differ")
    require(read_rows(original,"L22 context ")==read_rows(overlap/"matrix.log","L22 context "),"Overlap context differs")
    with gzip.open(a.preflight,"rt",encoding="utf-8") as f:
        preflight_rows=[json.loads(line) for line in f]
    certified={context(r):r["certificate"] for r in preflight_rows}
    require(len(certified)==len(preflight_rows)==216 and set(certified)==set(expected),"Incomplete or duplicate frozen preflight")
    contexts_by={context(c):c for c in contexts}
    row_by={key(r):r for r in rows}
    require(len(contexts_by)==len(contexts) and set(contexts_by)==set(expected),"Missing/duplicate context")
    require(len(row_by)==len(rows) and set(row_by)==expected_keys,"Missing/duplicate flight")
    for r in rows:
        k=context(r);c=contexts_by[k]
        require(c["rank"]==expected[k]["entry_rank"]==r["entry_rank"],"Wrong entry tier")
        require(r["pressure_revision"]==c["pressure_revision"]==20,"Wrong L42 source revision")
        require(all(r[f]==c[f] for f in ("source_signature","base_signature","debit_q","variant","enemy_seed")),"Actual runtime source changed")
        require(r["fit_secondary"]=="missile_burst" and r["fit_utility"]=="standard_shield" and r["aim"]=="geometry" and r["policy"]=="threat" and not r["policy_fallback"],"Wrong actual fit/pilot")
        require(not r["error"] and sum((bool(r["clear"]),not r["alive"],bool(r["unfinished"])))==1,"Invalid flight outcome")
        validate_timing(r,300)
        cert=r.get("cyclic_certificate",{})
        require(cert==certified[k],"Actual flight certificate differs from independently certified frozen preflight")
        require(cert.get("ok") and cert.get("source_signature")==r["source_signature"] and cert.get("wave")==r["packet"],"No exact source-bound cyclic proof")
        if not r["cyclic_unchanged"]:
            proof=cert.get("proof",{})
            require(proof.get("ok") and proof["peak"]<=8 and proof["closures"]<=1 and proof["sustainable_cells"]>0,"Invalid recurring proof")
        else:require(cert.get("unchanged",False),"Unproved unchanged source")
    baseline={}
    if a.baseline:
        with (gzip.open(a.baseline,"rt",encoding="utf-8") if a.baseline.suffix==".gz" else a.baseline.open("r",encoding="utf-8")) as f:
            baseline={key(r):r for r in map(json.loads,f)}
        require(set(baseline)==expected_keys,"Incomplete frozen L42 baseline")
        for r in rows:
            b=baseline[key(r)];validate_timing(b,300)
            require(all(r[f]==b[f] for f in STABLE),"L42 actual source, tuning or fit mismatch")
            require(not b["error"],"Invalid frozen control")
    report=["# Cyclic L42 matched 300 ms entry benchmark","",f"{len(rows)} exact source-bound isolated flights (not whole sectors or bosses). All at actual starting tiers. User acceptance: Normal and regular Bullet Hell all clear; only ×2 targets the 50–60% genuine-defeat range per primary. No tuning decision is made from incomplete data.","","| Primary | Mode | Flights | Clears | Defeats | Unfinished | Defeat target |","|---|---|---:|---:|---:|---:|---|"]
    for primary,mode in itertools.product(plan["primaries"],MODES):
        rs=[r for r in rows if r["mode"]==mode and r["fit_primary"]==primary]
        lost=sum(not r["alive"] for r in rs);clear=sum(r["clear"] for r in rs);unfinished=sum(r["unfinished"] for r in rs)
        target=("met" if .5<=lost/len(rs)<=.6 and not unfinished else "outside") if mode==MODES[-1] else ("met" if clear==len(rs) else "REGRESSION")
        report.append(f"| {primary} | {mode} | {len(rs)} | {clear} | {lost} | {unfinished} | {target} |")
    report+=["","| Mode | Emitted bolts | Unshielded contacts | Median seconds | Max observed visible ships |","|---|---:|---:|---:|---:|"]
    for mode in MODES:
        rs=[r for r in rows if r["mode"]==mode];report.append(f"| {mode} | {sum(r['bolt_commits'] for r in rs)} | {sum(r['unshielded_contacts'] for r in rs)} | {statistics.median(r['seconds'] for r in rs):.3f} | {max(r['crowd']['total']['peak_visible_ships'] for r in rs)} |")
        if baseline:
            old=[baseline[key(r)] for r in rs]
            report.append(f"| {mode} frozen L42 control | {sum(r['bolt_commits'] for r in old)} | {sum(r['unshielded_contacts'] for r in old)} | {statistics.median(r['seconds'] for r in old):.3f} | not measured |")
    if not baseline:report+=["","Frozen L42 exact paired report pending its complete artifact. This validates the current cyclic cases, not a paired improvement claim."]
    a.out.mkdir(parents=True,exist_ok=True)
    (a.out/"summary.md").write_text("\n".join(report)+"\n",encoding="utf-8")
    (a.out/"rows.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in rows),encoding="utf-8")
    (a.out/"contexts.jsonl").write_text("".join(json.dumps(r,sort_keys=True,ensure_ascii=False)+"\n" for r in contexts),encoding="utf-8")
    (a.out/"provenance.json").write_text(json.dumps({"shards":provenance,"overlap_source":a.resumed_source,"overlap_sha256":hashlib.sha256((overlap/"matrix.log").read_bytes()).hexdigest(),"overlap_rows":72},indent=2)+"\n")
    print(f"Verified {len(rows)} exact cyclic candidate flights, no technical failures; 72 overlap rows identical")

if __name__=="__main__":main()

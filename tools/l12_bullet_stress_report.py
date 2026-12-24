#!/usr/bin/env python3
"""Strict pair validation; deaths are findings, not test failures."""
import argparse, itertools, json, statistics
from pathlib import Path
BASE="Bullet Hell"
STRESS="Bullet Hell ×2"
MODES=(BASE,STRESS)
ROUTES=("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
def require(value,message):
    if not value: raise ValueError(message)
def read_rows(p,prefix):
    return [json.loads(line[len(prefix):]) for line in p.read_text(encoding="utf-8").splitlines() if line.startswith(prefix+"{")]
def key(r):
    return tuple(r[k] for k in ("route","packet","seed","band","fit","policy","mode"))
def sector_key(r):
    return tuple(r[k] for k in ("route","root_index","policy","mode"))
def compare(rows,k,expected,fields):
    indexed={k(r):r for r in rows}
    require(len(indexed)==len(rows) and set(indexed)==expected,"Missing/duplicate exact cases")
    for case in sorted(expected):
        if case[-1]!=BASE:continue
        a,b=indexed[case],indexed[case[:-1]+(STRESS,)]
        for field in fields:
            require(a[field]==b[field],f"{case}: unmatched {field}")
        for r in (a,b):
            require(not r.get("error"),f"{case}: runtime error")
            require(sum((bool(r["clear"]),not r["alive"],bool(r.get("unfinished",r.get("timeout")))))==1,f"{case}: invalid outcome")
    return indexed
def stat(rows,metric):
    clear=sum(r["clear"] for r in rows);lost=sum(not r["alive"] for r in rows)
    return (len(rows),clear,lost,len(rows)-clear-lost,sum(r.get("unshielded_contacts",r.get("hits",0)) for r in rows),round(statistics.median(r[metric] for r in rows),2),round(statistics.median(r["seconds"] for r in rows if r["clear"]),2) if clear else "—")
def main():
    p=argparse.ArgumentParser()
    for arg in ("root","plan","source","game-tree","out"):p.add_argument("--"+arg,required=True)
    a=p.parse_args();root=Path(a.root);out=Path(a.out);out.mkdir(parents=True,exist_ok=True)
    situations=[s for s in json.loads(Path(a.plan).read_text())["situations"] if s["mode"]==BASE]
    rows=[];sectors=[]
    for group in range(12):
        d=root/f"bullet-stress-group-{group}"
        require((d/"source.txt").read_text().strip()==a.source and (d/"game-tree.txt").read_text().strip()==a.game_tree,"Source identity mismatch")
        ms=(d/"matrix.log").read_text();ss=(d/"sector.log").read_text()
        n=sum(i%12==group for i in range(len(situations)))
        require(f"L12 matrix shard={group}/12 situations={n} cases={n*48} failures=0" in ms,"Missing matrix marker")
        require(f"L12 sector group={group} rows=4 failures=0" in ss,"Missing sector marker")
        rows.extend(read_rows(d/"matrix.log","L12 row "))
        sectors.extend(read_rows(d/"sector.log","L12 sector "))
    expected={(s["route"],s["packet"],s["seed"],band,fit,policy,mode) for s in situations for band,fit,policy,mode in itertools.product(s["ranks"],s["fits"],s["policies"],MODES)}
    compare(rows,key,expected,("rank","source_signature","debit_q","target_models","family","effective_policy"))
    compare(sectors,sector_key,set(itertools.product(ROUTES,range(2),("careful","n04_priority"),MODES)),("rank","seed","mouse","primary","source_signature","source_q"))
    text=["# L12 initial Bullet Hell ×2 calibration","","Exact frozen pilot, source, seed, rank, loadout and policy. Losses are genuine contacts, not timeouts. Experiment only: paired ordinary muzzle projectiles, not a campaign balancing change.","","|Scope|Mode|N|Clear|Lost|Unfinished|Accepted contacts*|Median peak / p90 bolts|Median clear seconds|","|---|---|---:|---:|---:|---:|---:|---:|---:|"]
    for scope,rs,metric in (("Isolated, all",rows,"peak_bolts"),("Isolated, targeted",[r for r in rows if r["policy"]!="center"],"peak_bolts"),("Full sectors",sectors,"preboss_active_bolts_p90")):
        for mode in MODES:text.append("|"+"|".join(map(str,(scope,mode,*stat([r for r in rs if r["mode"]==mode],metric))))+"|")
    text+=["","* Isolated: unshielded contacts; full sector: all accepted contacts (including shield consumption).","A scripted defeat threshold is not a fairness or enjoyment proof; review exposure, duration, recovery, and viable alternative pilots before adopting tuning."]
    (out/"summary.md").write_text("\n".join(text)+"\n",encoding="utf-8")
    for name,rs in (("encounters",rows),("sectors",sectors)):
        (out/f"{name}.jsonl").write_text("".join(json.dumps(r,ensure_ascii=False)+"\n" for r in rs),encoding="utf-8")
    print(f"L12 verified {len(rows)} isolated, {len(sectors)} sector flights")
if __name__=="__main__":main()

#!/usr/bin/env python3
"""Compare the existing Horizon source with the explicitly trialed finite center-crossing tether."""
import json, statistics, itertools, argparse
from pathlib import Path
KEYS={f"{m}:4:{r}:{b}:{p}" for m,r,b,p in itertools.product(range(4),range(2),range(3),range(3))}
def read(path,baseline):
 out={}
 for f in path.glob("*.log"):
  lines=f.read_text(errors="replace").splitlines()
  rows=[json.loads(l[8:]) for l in lines if l.startswith("N04 row ")]
  if not rows or (baseline and rows[0]["sector_index"]!=4):continue
  if "N04 complete rows=9 failures=0" not in lines:raise ValueError("Incomplete shard "+str(f))
  for r in rows:
   if r["id"] in out:raise ValueError("Duplicate "+r["id"])
   out[r["id"]]=r
 if set(out)!=KEYS:raise ValueError(f"Expected 72 exact cases; found {len(out)}")
 return out
def metric(rows):
 c=[r for r in rows if r["clear"]]
 med=lambda k:round(statistics.median(r[k] for r in c),2) if c else "—"
 return [len(c),sum(r["hits"] for r in rows),med("seconds"),med("preboss"),med("boss_seconds"),med("end_tier"),sum(r["offers"] for r in rows)]
def main():
 p=argparse.ArgumentParser();p.add_argument("baseline",type=Path);p.add_argument("candidate",type=Path);args=p.parse_args()
 a=read(args.baseline,True);b=read(args.candidate,False)
 for k in KEYS:
  for field in ("seed","mode","route","rank","band","policy","mouse","primary","source_q"):
   if a[k][field]!=b[k][field]:raise ValueError("Unmatched "+k+" "+field)
 print("V25 matched 72; unchanged exact source prices; compare source signatures in each root")
 for m in range(4):
  for group in ("targeted","center"):
   select=lambda d:[r for r in d.values() if r["mode_index"]==m and (r["policy"]!="n04_center")==(group=="targeted")]
   n=metric(select(a));o=metric(select(b))
   print(m,group,"clears contacts clear_s preboss_s boss_s end_rank offers",n,"→",o)
 print("Candidate targeted failures:",[r["id"] for r in b.values() if r["policy"]!="n04_center" and not r["clear"]])
 print("Candidate center clears:",[r["id"] for r in b.values() if r["policy"]=="n04_center" and r["clear"]])
if __name__=="__main__":main()

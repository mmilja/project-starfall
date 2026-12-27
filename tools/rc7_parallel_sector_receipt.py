"""Bind one observed minimum-sector log to the exact exported Windows ZIP.

This runner accepts only an actual successful Godot process. A sector receipt
is not a campaign progression or release qualification receipt.
"""
import argparse
import hashlib
import json
import pathlib
import re
import sys
import zipfile

from rc7_parallel_campaign_receipts import CASE_CHECKS, digest, number, require

MARKER = "RC7 MINIMUM RECEIPT "

def extract(log, build, archive_sha, route, mode, exit_code, wall_seconds):
    require(exit_code == 0, f"Godot failed: {exit_code}")
    lines = log.splitlines()
    require(not any(re.match(r"^SCRIPT ERROR:|^ERROR:(?! [0-9]+ resources still in use at exit)", line)
                    for line in lines), "runtime error in actual trace")
    rows = [json.loads(line[len(MARKER):]) for line in lines if line.startswith(MARKER)]
    require(len(rows) == 1, "expected exactly one actual sector receipt")
    row = rows[0]
    require(row.get("route") == route and row.get("mode") == mode, "case identity mismatch")
    require(row.get("schema_version") == 1 and row.get("failures") == 0
            and row.get("clear") is True and row.get("unfinished") is False,
            "actual sector failed")
    require(row.get("evidence_kind") == "actual_exported_minimum_entry_sector", "wrong evidence kind")
    require(set(row.get("checks", {})) == CASE_CHECKS and all(v is True for v in row["checks"].values()),
            "actual checks incomplete")
    require(any(line.startswith(f"RC7 MINIMUM START route={route} mode={mode} rank=") for line in lines),
            "missing actual start marker")
    require(not any(k in row for k in ("source", "game_tree", "archive_sha256")), "runner cannot self-assert package identity")
    simulation_wall = number(row["wall_seconds"], .001)
    row["source"] = digest(build["commit"], 40)
    row["game_tree"] = digest(build["game_tree"], 40)
    row["archive_sha256"] = digest(archive_sha, 64)
    row["simulation_wall_seconds"] = simulation_wall
    row["wall_seconds"] = number(wall_seconds, .001)
    return row

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--archive",required=True,type=pathlib.Path)
    p.add_argument("--pack",required=True,type=pathlib.Path)
    p.add_argument("--log",required=True,type=pathlib.Path)
    p.add_argument("--source",required=True)
    p.add_argument("--game-tree",required=True)
    p.add_argument("--archive-sha256",required=True)
    p.add_argument("--route",required=True)
    p.add_argument("--mode",required=True)
    p.add_argument("--exit-code",required=True,type=int)
    p.add_argument("--wall-seconds",required=True,type=float)
    p.add_argument("--out",required=True,type=pathlib.Path)
    a=p.parse_args()
    require(not a.out.exists(), "refusing to overwrite receipt")
    require(hashlib.sha256(a.archive.read_bytes()).hexdigest()==a.archive_sha256,"ZIP digest mismatch")
    with zipfile.ZipFile(a.archive) as z:
        build=json.loads(z.read("Build.json"))
        require(build["commit"]==a.source and build["game_tree"]==a.game_tree
                and build["candidate"]=="RC7-L42-Cyclic" and build["pressure_revision"]==20
                and build["native_windows_entry_verified"] and build["isolated_export_entry_verified"],
                "unexpected native export identity")
        require(hashlib.sha256(z.read("ProjectStarfall.pck")).hexdigest()==build["pack_sha256"]
                and hashlib.sha256(a.pack.read_bytes()).hexdigest()==build["pack_sha256"],
                "executed pack mismatch")
    row=extract(a.log.read_text(encoding="utf-8-sig"),build,a.archive_sha256,a.route,a.mode,a.exit_code,a.wall_seconds)
    a.out.write_text(json.dumps(row,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    print(f"Actual minimum-entry receipt: {a.route}/{a.mode} {row['seconds']} simulated seconds")
if __name__=="__main__":
    try: main()
    except (ValueError, KeyError) as error: sys.exit(str(error))

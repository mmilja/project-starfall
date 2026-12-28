"""Bind a successful actual progression probe to a verified pack and fixture."""
import argparse
import hashlib
import json
import pathlib
import re
import sys
import zipfile

from rc7_parallel_campaign_receipts import (
    CONTRACT_CHECKS, HISTORICAL_SOURCE, HISTORICAL_FIXTURE_SHA, HISTORICAL_LOG_SHA, MODES, NORMAL_TRANSITION_CHECKS,
    PROGRESSION_MODES, TRANSITION_CHECKS, checks, digest, number, require,
)

MARKER = "RC7 PROGRESSION RECEIPT "
ERROR = r"^SCRIPT ERROR:|^ERROR:(?! [0-9]+ resources still in use at exit)"

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def extract(log, history_log, history_source, fixture_sha, build, archive_sha, mode, exit_code, test_source):
    require(exit_code == 0, "actual Godot progression process failed")
    require(mode in PROGRESSION_MODES, "unexpected progression mode")
    require(history_source.strip() == HISTORICAL_SOURCE, "wrong historical fixture source")
    historical = history_log.splitlines()
    require(not any(re.match(ERROR,line) for line in historical), "historical reference error")
    for marker in (r"^RC7 L42 actual four mode strategy clears=24 .*failures=0$",
                   r"^S09d2 actual four-mode rank carry stages=24 links=20 failures=0$"):
        require(sum(bool(re.match(marker,line)) for line in historical) == 1, "incomplete historical reference")
    lines = log.splitlines()
    require(not any(re.match(ERROR,line) for line in lines), "runtime error in actual trace")
    entries = [json.loads(line[len(MARKER):]) for line in lines if line.startswith(MARKER)]
    require(len(entries) == 1, "expected exactly one actual progression receipt")
    row = entries[0]
    require(row.get("mode") == mode and row.get("schema_version") == 1
            and type(row.get("failures")) is int and row["failures"] == 0
            and row.get("evidence_kind") == "actual_progression_contract_with_historical_fixture",
            "wrong or failed actual progression receipt")
    require(not any(k in row for k in ("source","game_tree","archive_sha256","historical_source",
                                        "historical_fixture_sha256","actual_log_sha256","test_source")),
            "runner cannot self-assert package or fixture identity")
    if mode == "contracts":
        checks(row, CONTRACT_CHECKS)
        require(row.get("historical_rank_links") == dict.fromkeys(MODES,5)
                and "actual_current_transitions" not in row, "wrong historical link count")
    else:
        checks(row, NORMAL_TRANSITION_CHECKS if mode == "normal" else TRANSITION_CHECKS)
        require(type(row.get("actual_current_transitions")) is int
                and row["actual_current_transitions"] == 1
                and "historical_rank_links" not in row, "missing actual current transition")
    number(row["wall_seconds"], .001)
    row.update(source=digest(build["commit"],40), game_tree=digest(build["game_tree"],40),
               archive_sha256=digest(archive_sha,64), historical_source=HISTORICAL_SOURCE,
               historical_fixture_sha256=digest(fixture_sha,64), test_source=digest(test_source,40))
    return row

def main():
    p=argparse.ArgumentParser(description=__doc__)
    for name in ("archive","pack","log","fixture","history-log","history-source","out"):
        p.add_argument("--"+name,required=True,type=pathlib.Path)
    for name in ("source","game-tree","archive-sha256","mode","test-source"):
        p.add_argument("--"+name,required=True)
    p.add_argument("--exit-code",required=True,type=int)
    a=p.parse_args()
    require(not a.out.exists(), "refusing to overwrite receipt")
    require(sha(a.archive)==a.archive_sha256, "archive digest mismatch")
    require(sha(a.fixture)==HISTORICAL_FIXTURE_SHA and sha(a.history_log)==HISTORICAL_LOG_SHA,
            "historical reference bytes differ from verified source")
    with zipfile.ZipFile(a.archive) as z:
        build=json.loads(z.read("Build.json"))
        require(build["commit"]==a.source and build["game_tree"]==a.game_tree
                and build["candidate"]=="RC7-L42-Cyclic" and build["pressure_revision"]==20
                and build["native_windows_entry_verified"] and build["isolated_export_entry_verified"],
                "unexpected native export identity")
        require(hashlib.sha256(z.read("ProjectStarfall.pck")).hexdigest()==build["pack_sha256"]
                and sha(a.pack)==build["pack_sha256"], "executed pack mismatch")
    row=extract(a.log.read_text(encoding="utf-8-sig"),a.history_log.read_text(encoding="utf-8-sig"),
                a.history_source.read_text(encoding="utf-8-sig"),sha(a.fixture),
                build,a.archive_sha256,a.mode,a.exit_code,a.test_source)
    row["actual_log_sha256"]=sha(a.log)
    row["historical_log_sha256"]=sha(a.history_log)
    a.out.write_text(json.dumps(row,indent=2,sort_keys=True)+"\n",encoding="utf-8")
    print(f"Actual progression receipt: {a.mode}")

if __name__=="__main__":
    try: main()
    except (ValueError, KeyError) as error: sys.exit(str(error))

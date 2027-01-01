#!/usr/bin/env python3
"""Validate complete exact-head CI timing observations across seven workflows.

This offline diagnostic does not query an API, use credentials, schedule jobs,
verify gameplay, or replace a qualification gate. Its timestamps come from
runner log lines, not GitHub's queue or billable-time metadata.
"""
from __future__ import annotations

import argparse
from collections import Counter
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re

from ci_timing_report import TIMESTAMP

REPOSITORY = "mmilja/project-starfall"
FOCUSED, FULL = "Windows playtest", "Windows full playtest"
AGGREGATE = "windows-full-playtest"
ROUTES = ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada")
MODES = ("normal", "expert", "bullet_campaign", "expert_bullet_campaign")
FULL_WORKERS = frozenset('''windows-package windows-legacy windows-core windows-core-authored-sources
windows-core-mode-presentation windows-normal-core windows-expert-early windows-expert-late
windows-campaign windows-private-package windows-expert-profiles windows-rc2-integration
windows-rc2-lab-sources windows-bullet-normal windows-bullet-expert windows-paced-expert
windows-full-campaign windows-rc3-orbital windows-rc3-colony windows-rc3-crimson-hive
windows-rc3-horizon-armada windows-rc3-armada windows-rc3-modes'''.split())
EXPECTED = {
    FOCUSED: {"windows-playtest"}, FULL: FULL_WORKERS | {AGGREGATE},
    "RC7 verification reference integrity": {f"source-reference-integrity ({r})" for r in ROUTES},
    "RC7 exported menu UI checks": {"menu-ui"},
    "RC7 predecessor layout parity": {f"historical-layout-and-root-parity ({r})" for r in ROUTES},
    "RC7 native lifecycle benchmark": {f"native-lifecycle ({m})" for m in MODES},
    "RC7 certified native entry": {"native-certified-entry"},
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def fields(row, expected, message):
    require(isinstance(row, dict) and set(row) == set(expected.split()), message)


def integer(value):
    return type(value) is int and value > 0


def hex_digest(value, digits):
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{%d}" % digits, value) is not None


def to_ms(value):
    dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
    require(dt.tzinfo is not None and dt.utcoffset().total_seconds() == 0, "Non-UTC log timestamp")
    delta = dt - datetime(1970, 1, 1, tzinfo=timezone.utc)
    return (delta.days*86400 + delta.seconds)*1000 + delta.microseconds//1000


def observe_log(text, reported_nonpost_step_names):
    """Use only timestamped line bounds and Run-group starts; retain no log body."""
    points, groups = [], []
    for line in text.splitlines():
        match = TIMESTAMP.match(line)
        if match is None:
            continue
        at = to_ms(match[1])
        require(not points or at >= points[-1], "Nonmonotone runner log timestamps")
        points.append(at)
        if match[2].startswith("##[group]Run "):
            groups.append(at)
    require(points and groups, "Absent timestamped runner evidence")
    return {"basis": "decoded_runner_log_ms", "sha256_utf8": hashlib.sha256(text.encode("utf-8")).hexdigest(),
            "timestamp_rows": len(points), "first_ms": points[0], "last_ms": points[-1],
            "group_start_ms": groups, "reported_nonpost_step_names": list(reported_nonpost_step_names)}


def validate(receipt, expected_head, expected_merge, expected_pr, raw_log_dir=None):
    fields(receipt, "schema repository head_sha merge_commit_sha pr_number runs", "Unexpected qualification receipt schema")
    require(type(receipt["schema"]) is int and receipt["schema"] == 1 and receipt["repository"] == REPOSITORY and
            hex_digest(expected_head, 40) and receipt["head_sha"] == expected_head and
            hex_digest(expected_merge, 40) and receipt["merge_commit_sha"] == expected_merge and
            integer(expected_pr) and type(receipt["pr_number"]) is int and receipt["pr_number"] == expected_pr,
            "Mismatched exact PR head/repository identity")
    runs = receipt["runs"]
    require(isinstance(runs, list) and len(runs) == len(EXPECTED), "Expected seven exact workflow observations")
    run_ids, names, ids, log_hashes = set(), set(), set(), set()
    observed = []
    for run in runs:
        fields(run, "id name status conclusion jobs", "Unexpected workflow metadata")
        require(integer(run["id"]) and run["id"] not in run_ids and run["name"] in EXPECTED and
                run["name"] not in names and run["status"] == "completed" and run["conclusion"] == "success",
                "Wrong, duplicate or incomplete workflow")
        run_ids.add(run["id"]); names.add(run["name"])
        require(isinstance(run["jobs"], list) and len(run["jobs"]) == len(EXPECTED[run["name"]]),
                "Missing or repeated workflow jobs")
        job_names, known_attempts = set(), set()
        for job in run["jobs"]:
            fields(job, "id name status conclusion run_attempt log_observation", "Unexpected job metadata")
            require(integer(job["id"]) and job["id"] not in ids and job["name"] in EXPECTED[run["name"]] and
                    job["name"] not in job_names and job["status"] == "completed" and job["conclusion"] == "success",
                    "Wrong, duplicate or incomplete required job")
            ids.add(job["id"]); job_names.add(job["name"])
            if job["run_attempt"] is not None:
                require(integer(job["run_attempt"]), "Invalid recorded attempt")
                known_attempts.add(job["run_attempt"])
            o = job["log_observation"]
            fields(o, "basis sha256_utf8 timestamp_rows first_ms last_ms group_start_ms reported_nonpost_step_names",
                   "Unexpected runner observation fields")
            require(o["basis"] == "decoded_runner_log_ms" and hex_digest(o["sha256_utf8"], 64) and
                    integer(o["timestamp_rows"]) and integer(o["first_ms"]) and integer(o["last_ms"]) and
                    o["last_ms"] > o["first_ms"], "Invalid runner log identity or duration")
            require(o["sha256_utf8"] not in log_hashes, "Each required job needs an independently observed raw decoded log")
            log_hashes.add(o["sha256_utf8"])
            starts, step_names = o["group_start_ms"], o["reported_nonpost_step_names"]
            require(isinstance(starts, list) and 0 < len(starts) <= o["timestamp_rows"] and
                    all(integer(t) and o["first_ms"] <= t <= o["last_ms"] for t in starts) and
                    starts == sorted(starts) and isinstance(step_names, list) and len(step_names) > 0 and
                    all(isinstance(s, str) and s and "\n" not in s and "\r" not in s for s in step_names),
                    "Invalid group or step interval metadata")
            if raw_log_dir is not None:
                path = Path(raw_log_dir) / f"{job['id']}.log"
                require(path.is_file() and not path.is_symlink(), "Missing required raw decoded-log recheck")
                require(observe_log(path.read_bytes().decode("utf-8"), step_names) == o,
                        "Raw decoded log and numeric observation differ")
            mapped = len(starts) == len(step_names)
            intervals = [(step_names[i] if mapped else f"unmapped group {i+1}",
                          (starts + [o["last_ms"]])[i+1] - t) for i,t in enumerate(starts)]
            observed.append({"workflow": run["name"], "run_id": run["id"], "job_id": job["id"],
                             "job": job["name"], "run_attempt": job["run_attempt"],
                             "first_ms": o["first_ms"], "last_ms": o["last_ms"], "mapped": mapped,
                             "groups": len(starts), "step_count": len(step_names), "intervals": intervals})
        require(job_names == EXPECTED[run["name"]] and len(known_attempts) <= 1,
                "Missing exact jobs or mixed known job attempts")
    require(names == set(EXPECTED) and len(ids) == 43, "Incomplete exact 43-job observation")
    return observed



def collect(metadata, expected_head, expected_merge, expected_pr, raw_log_dir):
    """Convert exact-head job metadata and separate decoded logs to numeric receipt."""
    fields(metadata, "schema repository head_sha merge_commit_sha pr_number runs", "Unexpected collection metadata schema")
    require(isinstance(metadata["runs"], list) and len(metadata["runs"]) == len(EXPECTED), "Expected seven workflow records")
    receipt = {**metadata, "runs": []}
    for run in metadata["runs"]:
        fields(run, "id name status conclusion jobs", "Unexpected collection run metadata")
        require(isinstance(run["jobs"],list) and run["name"] in EXPECTED and len(run["jobs"])==len(EXPECTED[run["name"]]),
                "Wrong collection run job inventory")
        result = {**run, "jobs": []}
        for job in run["jobs"]:
            fields(job, "id name status conclusion run_attempt reported_nonpost_step_names", "Unexpected collection job metadata")
            require(integer(job["id"]) and isinstance(job["reported_nonpost_step_names"],list), "Invalid collection job id or steps")
            path = Path(raw_log_dir) / f"{job['id']}.log"
            require(path.is_file() and not path.is_symlink(), "Missing required decoded runner log")
            observation = observe_log(path.read_bytes().decode("utf-8"),job["reported_nonpost_step_names"])
            result["jobs"].append({k:v for k,v in job.items() if k != "reported_nonpost_step_names"} | {"log_observation":observation})
        receipt["runs"].append(result)
    validate(receipt,expected_head,expected_merge,expected_pr)
    return receipt


def sec(milliseconds):
    return round(milliseconds/1000, 3)


def occupancy(rows):
    events = sorted((t, d) for r in rows for t,d in ((r["first_ms"], 1), (r["last_ms"], -1)))
    active = peak = 0
    for _, delta in events:
        active += delta
        peak = max(peak, active)
    require(active == 0, "Unbalanced runner intervals")
    return peak


def stats(rows, origin):
    first, last = min(r["first_ms"] for r in rows), max(r["last_ms"] for r in rows)
    latest = max(rows, key=lambda r: (r["last_ms"],r["job_id"]))
    total = sum(r["last_ms"]-r["first_ms"] for r in rows)
    return {"jobs": len(rows), "first_start_offset_seconds": sec(first-origin),
            "last_finish_offset_seconds": sec(last-origin), "observed_window_seconds": sec(last-first),
            "observed_job_seconds_sum": sec(total), "average_observed_active": round(total/(last-first),3),
            "peak_observed_active": occupancy(rows),
            "last_job": latest["job"], "last_job_id": latest["job_id"],
            "last_job_execution_seconds": sec(latest["last_ms"]-latest["first_ms"]),
            "last_job_start_after_first_seconds": sec(latest["first_ms"]-first),
            "last_job_start_offset_seconds": sec(latest["first_ms"]-origin),
            "start_spread_seconds": sec(max(r["first_ms"] for r in rows)-first)}


def summarize(receipt, expected_head, expected_merge, expected_pr, raw_log_dir=None):
    rows = validate(receipt, expected_head, expected_merge, expected_pr, raw_log_dir)
    origin = min(r["first_ms"] for r in rows)
    labeled = [r for r in rows if r["workflow"] != FOCUSED]
    label_origin = min(r["first_ms"] for r in labeled)
    full = [r for r in rows if r["workflow"] == FULL]
    workers = [r for r in full if r["job"] != AGGREGATE]
    aggregate, = [r for r in full if r["job"] == AGGREGATE]
    worker_last = max(r["last_ms"] for r in workers)
    require(aggregate["first_ms"] >= worker_last, "Aggregate runner observation predates observed worker finish")
    setup = Counter()
    for r in workers:
        if not r["mapped"]:
            continue
        for name, duration in r["intervals"]:
            key = ("checkout" if name.startswith("Run actions/checkout") else
                   "editor_install" if name.startswith("Install matching Godot") else
                   "source_import" if name.startswith("Import source project") else None)
            if key:
                setup[key] += duration
    worker_total = sum(r["last_ms"]-r["first_ms"] for r in workers)
    critical = []
    for r in sorted(labeled, key=lambda x:(-x["last_ms"],x["job_id"]))[:6]:
        groups = sorted(r["intervals"], key=lambda pair:-pair[1])[:3] if r["mapped"] else []
        critical.append({"workflow": r["workflow"], "job": r["job"], "job_id": r["job_id"],
                         "start_offset_seconds": sec(r["first_ms"]-label_origin),
                         "execution_seconds": sec(r["last_ms"]-r["first_ms"]),
                         "finish_offset_seconds": sec(r["last_ms"]-label_origin),
                         "largest_observed_group_intervals": [{"name":name,"seconds":sec(ms)} for name,ms in groups]})
    return {"schema":1, "repository": receipt["repository"], "exact_queried_head": expected_head,
            "merged_commit": receipt["merge_commit_sha"], "pr_number": receipt["pr_number"],
            "complete_observation": True, "raw_decoded_logs_rechecked": raw_log_dir is not None,
            "observed_workflows":len(EXPECTED), "observed_jobs":len(rows),
            "all_workflows":stats(rows,origin), "six_label_activated_workflows":stats(labeled,label_origin),
            "per_workflow":{name:stats([r for r in rows if r["workflow"]==name],origin) for name in sorted(EXPECTED)},
            "full_windows_workers":{**stats(workers,min(r["first_ms"] for r in workers)),
                "aggregate_after_last_worker_seconds":sec(aggregate["first_ms"]-worker_last),
                "aggregate_execution_seconds":sec(aggregate["last_ms"]-aggregate["first_ms"]),
                "mapped_setup_component_seconds":{k:sec(v) for k,v in sorted(setup.items())},
                "mapped_setup_fraction_of_worker_sum":round(sum(setup.values())/worker_total,6)},
            "critical_labeled_tail":critical,
            "unmapped_steps":[{"job_id":r["job_id"],"job":r["job"],"groups":r["groups"],"reported_steps":r["step_count"]} for r in rows if not r["mapped"]],
            "unknown_attempt_jobs":sum(r["run_attempt"] is None for r in rows),
            "queue_time_available":False,
            "limitations":["Exact head/query identity is from supplied collection metadata; this tool does not contact GitHub or independently attest source head or gate success.",
                "Runner-log intervals are observed execution bounds, not API execution/queue/billable time. Start offsets are not per-job queue time.",
                "Observed group intervals include inter-step gaps and final cleanup; mismatched group counts are not assigned step names.",
                "Observed concurrency is not runner capacity, and cross-workflow sums are not wall time.",
                "A decoded-log hash records collected content; raw file rechecking is possible only when the separate decoded logs are supplied.",
                "This diagnostic is not qualification, a coverage claim, a speedup, or permission to change any check."]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("receipt",type=Path)
    parser.add_argument("--expected-head",required=True)
    parser.add_argument("--expected-merge",required=True)
    parser.add_argument("--expected-pr",type=int,required=True)
    parser.add_argument("--raw-logs-dir",type=Path,help="Collect/recompute every observation from separate decoded <job-id>.log files")
    parser.add_argument("--collect",action="store_true",help="Collect a numeric receipt from metadata and all 43 decoded logs instead of reporting")
    parser.add_argument("--output",type=Path)
    args=parser.parse_args()
    r=json.loads(args.receipt.read_text(encoding="utf-8"))
    if args.collect and args.raw_logs_dir is None:
        parser.error("--collect requires --raw-logs-dir")
    output=json.dumps(collect(r,args.expected_head,args.expected_merge,args.expected_pr,args.raw_logs_dir)
                      if args.collect else summarize(r,args.expected_head,args.expected_merge,args.expected_pr,args.raw_logs_dir),indent=2)+"\n"
    if args.output:
        args.output.write_text(output,encoding="utf-8")
    else:
        print(output,end="")


if __name__=="__main__":
    main()

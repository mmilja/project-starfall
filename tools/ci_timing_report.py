#!/usr/bin/env python3
"""Offline timing evidence for one exact GitHub Actions run (not a gate).

Input: REST job pages or a {"jobs": [...]} object. Optional <job-id>.log
files provide timestamped observed spans when the API export lacks times.
Only numeric evidence and job/step metadata are emitted, never log bodies.
"""
from __future__ import annotations

import argparse
from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import re
from typing import Any

TIMESTAMP = re.compile(r"^\ufeff?(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?Z) (.*)$")


def timestamp(value: Any) -> float | None:
    if not isinstance(value, str) or not value:
        return None
    try:
        dt = datetime.fromisoformat(value.replace("Z", "+00:00"))
        return dt.timestamp() if dt.tzinfo else None
    except (ValueError, OverflowError):
        return None


def seconds(value: float) -> float:
    return round(value, 3)


def job_rows(payload: Any) -> list[dict]:
    pages = payload if isinstance(payload, list) else [payload]
    rows = []
    for page in pages:
        if not isinstance(page, dict) or not isinstance(page.get("jobs"), list):
            raise ValueError("Expected REST jobs object or --slurp pages")
        rows.extend(page["jobs"])
    ids = set()
    for row in rows:
        ident = row.get("id")
        if not isinstance(ident, int) or ident in ids:
            raise ValueError("Missing or repeated job ID; export a single run without overlapping pages")
        ids.add(ident)
    counts = {p["total_count"] for p in pages if isinstance(p.get("total_count"), int)}
    if counts and (len(counts) != 1 or counts.pop() != len(rows)):
        raise ValueError("Incomplete or inconsistent REST page count")
    run_ids = {row["run_id"] for row in rows if row.get("run_id") is not None}
    if len(run_ids) > 1:
        raise ValueError("Jobs from more than one run; report each run separately")
    return rows


def phase(name: str) -> str:
    if name in {"Set up job"} or name.startswith("Run actions/checkout") or name.startswith("Install matching Godot") or name.startswith("Import source project"):
        return "setup"
    if name.startswith("Post Run") or name == "Complete job":
        return "teardown"
    return "checks_or_other"


def api_steps(job: dict) -> list[dict]:
    steps = []
    for step in job.get("steps", []):
        start, end = timestamp(step.get("started_at")), timestamp(step.get("completed_at"))
        if step.get("conclusion") == "skipped" or start is None or end is None or end < start:
            continue
        name = str(step.get("name", "unnamed step"))
        steps.append({"name": name, "phase": phase(name), "seconds": seconds(end - start), "basis": "api_step"})
    return steps


def log_intervals(log: str, job: dict) -> tuple[float | None, float | None, list[dict]]:
    points = []
    groups = []
    for line in log.splitlines():
        match = TIMESTAMP.match(line)
        if not match:
            continue
        t = timestamp(match.group(1))
        if t is None:
            continue
        points.append(t)
        if match.group(2).startswith("##[group]Run "):
            groups.append(t)
    if not points or points != sorted(points):
        return None, None, []
    # Step groups are starts, not completion timestamps. Only associate API
    # names if there is exactly one group for each non-post, non-setup shell
    # step. Never echo the actual command line out of its log.
    named = [s for s in job.get("steps", [])
             if s.get("conclusion") != "skipped"
             and s.get("name") not in {"Set up job", "Complete job"}
             and not str(s.get("name", "")).startswith("Post Run")]
    map_names = len(named) == len(groups)
    steps = []
    for i, t in enumerate(groups):
        name = str(named[i].get("name", "unnamed step")) if map_names else f"log group {i+1}"
        next_t = groups[i+1] if i+1 < len(groups) else points[-1]
        steps.append({
            "name": name, "phase": phase(name) if map_names else "unmapped",
            "seconds": seconds(next_t - t), "basis": "log_group_interval"
        })
    return points[0], points[-1], steps


def analyze(payload: Any, logs: dict[int, str] | None = None,
            aggregate_name: str = "windows-full-playtest",
            workflow_created_at: str | None = None) -> dict:
    jobs = job_rows(payload)
    logs = logs or {}
    timed = []
    untimed = []
    skipped = []
    for job in jobs:
        row = {"id": job["id"], "name": str(job.get("name", "unnamed")),
               "status": job.get("status"), "conclusion": job.get("conclusion"),
               "attempt": job.get("run_attempt")}
        if row["conclusion"] == "skipped":
            skipped.append(row)
            continue
        start, end = timestamp(job.get("started_at")), timestamp(job.get("completed_at"))
        ls, le, log_steps = log_intervals(logs.get(job["id"], ""), job)
        if row["status"] != "completed":
            untimed.append({**row, "reason": "not_completed"})
            continue
        if start is not None and end is not None and end >= start:
            basis = "api_job"
        elif ls is not None and le is not None:
            start, end, basis = ls, le, "log_observed"
        else:
            untimed.append({**row, "reason": "no_complete_timing"})
            continue
        measured_api_steps = api_steps(job)
        steps = measured_api_steps or log_steps
        completed_steps = sum(s.get("status", "completed") == "completed" and
                              s.get("conclusion") != "skipped"
                              for s in job.get("steps", []))
        totals: dict[str, float] = {}
        for step in steps:
            key = f"{step['basis']}:{step['phase']}"
            totals[key] = totals.get(key, 0) + step["seconds"]
        row.update({
            "start_timestamp_utc": datetime.fromtimestamp(start, tz=timezone.utc).isoformat(),
            "end_timestamp_utc": datetime.fromtimestamp(end, tz=timezone.utc).isoformat(),
            "basis": basis, "seconds": seconds(end - start),
            "phase_totals_seconds": {k: seconds(v) for k, v in sorted(totals.items())},
            "steps": steps, "api_steps_timed": len(measured_api_steps),
            "reported_completed_steps": completed_steps,
            "_start": start, "_end": end,
        })
        if ls is not None:
            row["log_observed_seconds"] = seconds(le - ls)
        created = timestamp(job.get("created_at"))
        if created is not None and start >= created and basis == "api_job":
            row["job_created_to_start_seconds"] = seconds(start - created)
        timed.append(row)
    attempts = sorted({row["attempt"] for row in timed if isinstance(row["attempt"], int)})
    warnings = []
    if len(attempts) > 1:
        warnings.append("Mixed job attempts: first-to-last includes retry gaps; do not compare as an ordinary run.")
    elif any(row["attempt"] is None for row in timed):
        warnings.append("Some attempt identifiers unavailable; verify the run was not retried before comparing.")
    if any(row["basis"] == "log_observed" for row in timed):
        warnings.append("Log-observed spans are not API job runtimes; group intervals include inter-step gaps and final cleanup.")
    if any(0 < row["api_steps_timed"] < row["reported_completed_steps"] for row in timed):
        warnings.append("Some API step timestamps are missing; phase totals omit those steps.")
    if untimed:
        warnings.append("Partial timing; observed spans and sums omit untimed/in-progress jobs.")
    workers = [r for r in timed if r["name"] != aggregate_name]
    aggregate = [r for r in timed if r["name"] == aggregate_name]
    origin = min((r["_start"] for r in timed), default=None)
    last = max((r["_end"] for r in timed), default=None)
    observed = None if origin is None else seconds(last-origin)
    complete = not untimed and bool(workers) and len(aggregate) == 1
    summary = {
        "jobs_total": len(jobs), "workers_timed": len(workers),
        "jobs_skipped": len(skipped), "jobs_untimed": len(untimed),
        "status_counts": dict(Counter(str(row.get("status")) for row in jobs)),
        "conclusions": dict(Counter(str(row.get("conclusion")) for row in jobs)),
        "timing_bases": dict(Counter(r["basis"] for r in timed)),
        "complete_timing": complete,
        "all_reported_timed_jobs_succeeded": bool(timed) and all(r["conclusion"] == "success" for r in timed),
        "observed_first_to_last_seconds": observed,
        "complete_first_to_last_seconds": observed if complete else None,
        "observed_worker_seconds_sum": seconds(sum(r["seconds"] for r in workers)),
        "observed_worker_minutes_sum": round(sum(r["seconds"] for r in workers) / 60, 3),
        "aggregate": None, "worker_start_spread_seconds": None,
        "worker_earliest_start_offset_seconds": None,
        "worker_last_finish_offset_seconds": None,
        "observed_worker_peak_concurrency": None,
        "last_worker_name": None,
    }
    if workers and origin is not None:
        start = min(r["_start"] for r in workers)
        last_worker = max(workers, key=lambda r: (r["_end"], r["id"]))
        summary["worker_earliest_start_offset_seconds"] = seconds(start - origin)
        summary["worker_start_spread_seconds"] = seconds(max(r["_start"] for r in workers)-start)
        summary["worker_last_finish_offset_seconds"] = seconds(last_worker["_end"] - origin)
        summary["last_worker_name"] = last_worker["name"]
        events = sorted((t, delta) for r in workers if r["_end"] > r["_start"]
                        for t, delta in ((r["_start"], 1), (r["_end"], -1)))
        active = peak = 0
        for _, delta in events:
            active += delta
            peak = max(peak, active)
        summary["observed_worker_peak_concurrency"] = peak
        if len(aggregate) == 1:
            a = aggregate[0]
            summary["aggregate"] = {
                "name": a["name"], "start_offset_seconds": seconds(a["_start"]-origin),
                "seconds": a["seconds"],
                "after_last_worker_seconds": seconds(a["_start"]-last_worker["_end"])
            }
    created = timestamp(workflow_created_at)
    if created is not None and origin is not None and origin >= created:
        summary["workflow_created_to_first_observed_seconds"] = seconds(origin-created)
    for row in timed:
        row["start_offset_seconds"] = seconds(row.pop("_start") - origin)
        row["finish_offset_seconds"] = seconds(row.pop("_end") - origin)
    timed.sort(key=lambda r: (-r["finish_offset_seconds"], r["name"], r["id"]))
    return {"summary": summary, "jobs": timed, "untimed": untimed, "skipped": skipped,
            "warnings": warnings, "limitations": [
                "Start offset and start spread are observed scheduling offsets, not per-job queue times.",
                "Worker seconds/minutes are sums of observed durations, not billed runner minutes.",
                "No assertion is made about test coverage, gate success, scheduling priority or causal speedup."
            ]}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("jobs_json", type=Path)
    parser.add_argument("--logs-dir", type=Path, help="Optional numbered <job-id>.log files")
    parser.add_argument("--aggregate", default="windows-full-playtest")
    parser.add_argument("--workflow-created-at", help="Optional exact REST run created_at")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    payload = json.loads(args.jobs_json.read_text(encoding="utf-8-sig"))
    logs = {}
    if args.logs_dir is not None:
        for job in job_rows(payload):
            path = args.logs_dir / f"{job['id']}.log"
            if path.is_file():
                logs[job["id"]] = path.read_text(encoding="utf-8-sig", errors="replace")
    report = json.dumps(analyze(payload, logs, args.aggregate, args.workflow_created_at), indent=2) + "\n"
    if args.output:
        args.output.write_text(report, encoding="utf-8")
    else:
        print(report, end="")


if __name__ == "__main__":
    main()

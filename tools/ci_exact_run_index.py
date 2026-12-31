"""Offline exact-head CI observation index; not a gate or merge authority.

Input complete per-workflow REST run exports and exact selected run job
exports. Global latest-N listings are never proof of absence.
"""
import argparse
import json
from pathlib import Path
import re

from ci_fast_checks import check_full_conditions
from ci_timing_report import job_rows

ROOT = Path(__file__).resolve().parents[1]
REPO = "mmilja/project-starfall"
STANDARD = (
    "windows-playtest.yml",
    "rc7-certified-native-entry.yml",
    "windows-full-playtest.yml",
    "rc7-menu-ui-check.yml",
    "rc7-reference-cache-check.yml",
    "rc7-parent-layout-check.yml",
    "rc7-native-lifecycle-benchmark.yml",
)
ART = "rc7-lazy-flagship-art.yml"
ROUTES = ("orbital_defense","dead_colony","crimson_nebula","the_hive","event_horizon","final_armada")
MODES = ("normal","expert","bullet_campaign","expert_bullet_campaign")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def registry():
    full = (ROOT / ".github/workflows/windows-full-playtest.yml").read_text(encoding="utf-8")
    # Use the established required 24-job contract, not whatever names
    # a possibly incomplete REST export happens to enumerate.
    check_full_conditions(full)
    return {
        "windows-playtest.yml": {"windows-playtest"},
        "rc7-certified-native-entry.yml": {"native-certified-entry"},
        "windows-full-playtest.yml": set(re.findall(r"(?m)^  (windows-[A-Za-z0-9_-]+):$", full)),
        "rc7-menu-ui-check.yml": {"menu-ui"},
        "rc7-reference-cache-check.yml": {f"source-reference-integrity ({route})" for route in ROUTES},
        "rc7-parent-layout-check.yml": {f"historical-layout-and-root-parity ({route})" for route in ROUTES},
        "rc7-native-lifecycle-benchmark.yml": {f"native-lifecycle ({mode})" for mode in MODES},
        ART: {"matched-native-art"},
    }


def run_rows(payload, head, workflow):
    pages = payload if isinstance(payload, list) else [payload]
    require(bool(pages), f"{workflow}: missing run-page export")
    rows, counts = [], set()
    for page in pages:
        require(isinstance(page, dict) and isinstance(page.get("workflow_runs"), list) and
                type(page.get("total_count")) is int and page["total_count"] >= 0,
                f"{workflow}: complete REST run-page export with total_count required")
        rows.extend(page["workflow_runs"])
        counts.add(page["total_count"])
    require(counts == {len(rows)}, f"{workflow}: incomplete or inconsistent run-page count")
    ids, workflow_ids = set(), set()
    for row in rows:
        ident = row.get("id")
        require(type(ident) is int and ident > 0 and ident not in ids, f"{workflow}: repeated/invalid run ID")
        ids.add(ident)
        wid = row.get("workflow_id")
        require(type(wid) is int and wid > 0, f"{workflow}: missing workflow ID")
        workflow_ids.add(wid)
        require(row.get("head_sha") == head and row.get("path") == f".github/workflows/{workflow}" and
                row.get("event") == "pull_request" and
                (row.get("repository") or {}).get("full_name") == REPO and
                (row.get("head_repository") or {}).get("full_name") == REPO,
                f"{workflow}: wrong candidate, workflow, repository or event")
    require(len(workflow_ids) <= 1, f"{workflow}: mixed workflow IDs")
    return rows


def bind_native_jobs(payload, jobs, selected, head, workflow):
    """Validate a complete exact REST jobs?filter=latest observation.

    Failed-job reruns can legitimately retain earlier successful job receipts.
    Require evidence of the selected current attempt, but preserve those
    earlier successes instead of requiring duplicate execution. The caller
    still owns authentication and exact endpoint selection.
    """
    pages = payload if isinstance(payload, list) else [payload]
    require(bool(pages) and all(type(p.get("total_count")) is int and p["total_count"] >= 0 for p in pages),
            f"{workflow}: complete REST job-page count required")
    require({p["total_count"] for p in pages} == {len(jobs)}, f"{workflow}: incomplete job-page count")
    attempt = selected.get("run_attempt")
    require(type(attempt) is int and attempt > 0, f"{workflow}: missing exact run attempt")
    require(isinstance(selected.get("name"), str) and selected["name"] and
            isinstance(selected.get("head_branch"), str) and selected["head_branch"],
            f"{workflow}: missing workflow/branch identity")
    current, carried = [], []
    for row in jobs:
        number = row.get("run_attempt")
        require(type(row.get("id")) is int and row["id"] > 0 and
                row.get("head_sha") == head and row.get("head_branch") == selected["head_branch"] and
                row.get("workflow_name") == selected["name"] and
                row.get("run_url") == f"https://api.github.com/repos/{REPO}/actions/runs/{selected['id']}",
                f"{workflow}: wrong native job head/branch/workflow/run identity")
        require(type(number) is int and 1 <= number <= attempt, f"{workflow}: invalid native job attempt")
        if number == attempt:
            current.append(row["name"])
        else:
            require(row.get("status") == "completed" and row.get("conclusion") == "success",
                    f"{workflow}: earlier attempt carries a non-success job")
            carried.append(row["name"])
    # Empty observations are expected while a run is queued. A nonempty
    # list from an entirely earlier attempt is stale, never a success.
    if jobs and not current:
        return {"binding":"stale_attempt", "current_attempt_jobs":[], "carried_prior_attempt_jobs":sorted(carried)}
    return {"binding":"native_exact_head_attempt", "current_attempt_jobs":sorted(current),
            "carried_prior_attempt_jobs":sorted(carried)}


def inspect(workflow, head, runs, jobs, expected, requested_id=None, strict_job_receipts=False):
    rows = run_rows(runs,head,workflow)
    skipped = [r for r in rows if r.get("status") == "completed" and r.get("conclusion") == "skipped"]
    active = [r for r in rows if r not in skipped]
    # Explicit launch-time ID is authoritative. Never select a latest
    # successful run from several potentially unrelated attempts.
    if requested_id is None:
        require(len(active)==1, f"{workflow}: {len(active)} non-skipped runs; supply exact launch ID")
        selected = active[0]
    else:
        matches = [r for r in active if r["id"] == requested_id]
        require(len(matches)==1, f"{workflow}: exact requested run absent or skipped")
        selected = matches[0]
    run_id=selected["id"]
    actual=job_rows(jobs)
    require(all(row.get("run_id")==run_id for row in actual),f"{workflow}: wrong selected run job receipt")
    names=[row.get("name") for row in actual]
    require(all(isinstance(name,str) for name in names) and len(names)==len(set(names)),
            f"{workflow}: missing/duplicate job name")
    require(set(names)<=expected, f"{workflow}: unexpected jobs {sorted(set(names)-expected)}")
    success=sorted(row["name"] for row in actual if row.get("status")=="completed" and row.get("conclusion")=="success")
    non_success=sorted(row["name"] for row in actual if row.get("status")=="completed" and row.get("conclusion")!="success")
    pending=sorted(row["name"] for row in actual if row.get("status")!="completed")
    missing=sorted(expected-set(names))
    binding=bind_native_jobs(jobs,actual,selected,head,workflow) if strict_job_receipts else {"binding":"compact_exact_run_only"}
    status=selected.get("status");conclusion=selected.get("conclusion")
    if non_success or status=="completed" and conclusion not in ("success",None):
        state="failed_or_non_success"
    elif binding["binding"]=="stale_attempt":
        state="incomplete_or_stale_job_receipt"
    elif status=="completed" and conclusion=="success" and not pending and not missing and len(success)==len(expected):
        state="confirmed_success"
    elif status=="completed":
        state="incomplete_or_stale_job_receipt"
    elif not pending and not missing and len(success)==len(expected):
        state="await_run_confirmation"
    else:
        state="pending"
    return {
        "workflow":workflow,"head_sha":head,"run_id":run_id,
        "run_status":status,"run_conclusion":conclusion,"run_attempt":selected.get("run_attempt"),
        "job_receipt_binding":binding,
        "selection_basis":"explicit_launch_id" if requested_id is not None else "unique_non_skipped_exact_run",
        "other_non_skipped_run_ids":sorted(r["id"] for r in active if r["id"]!=run_id),
        "skipped_fanout_rows":len(skipped),"workflow_rows_seen":len(rows),
        "expected_jobs":len(expected),"observed_jobs":len(actual),
        "succeeded_jobs":success,"non_success_jobs":non_success,
        "pending_jobs":pending,"missing_jobs":missing,"state":state,
    }


def analyze(head, exports, required_ids=None, expected_registry=None, strict_job_receipts=False):
    require(isinstance(head,str) and re.fullmatch("[0-9a-f]{40}",head), "Exact candidate head SHA required")
    require(bool(exports), "Explicit nonempty workflow set required")
    expected = registry() if expected_registry is None else expected_registry
    require(set(exports)<=expected.keys(),"Unknown workflow in explicit plan")
    if required_ids is not None:
        require(set(required_ids)==set(exports) and all(type(v) is int and v>0 for v in required_ids.values())
                and len(set(required_ids.values()))==len(required_ids),
                "Launch run-ID mapping must cover exactly the selected workflow set")
    result=[]
    for workflow, pair in exports.items():
        result.append(inspect(workflow,head,pair["runs"],pair["jobs"],expected[workflow],
                              required_ids[workflow] if required_ids is not None else None, strict_job_receipts))
    ids=[row["run_id"] for row in result]
    require(len(ids)==len(set(ids)),"Same workflow run selected more than once")
    counts={state:sum(row["state"]==state for row in result)
            for state in ("confirmed_success","pending","await_run_confirmation",
                           "incomplete_or_stale_job_receipt","failed_or_non_success")}
    return {
        "head_sha":head,"selected_workflows":len(result),"states":counts,
        "strict_job_receipts":strict_job_receipts,
        "all_selected_complete_success":counts["confirmed_success"]==len(result),
        "ignored_skipped_fanout_rows":sum(row["skipped_fanout_rows"] for row in result),
        "workflows":result,
        "limitations":[
            "Only explicitly selected workflow and exact run/job observations are summarized.",
            "Native binding requires complete authenticated REST jobs?filter=latest exports; compact connector receipts do not independently bind head or attempt.",
            "Run listings and job receipts may be fetched at different times; inconsistent completion is not treated as success.",
            "This is not proof of test coverage, artifact/source integrity, merge authorization, or complete repository CI policy.",
        ]
    }


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--head",required=True)
    parser.add_argument("--directory",type=Path,required=True,help="Complete <workflow>.runs.json and <workflow>.jobs.json exports")
    parser.add_argument("--workflow",action="append",choices=tuple(registry()),help="Explicit workflow plan, default standard seven")
    parser.add_argument("--include-art",action="store_true",help="Include the target-specific matched flagship art test")
    parser.add_argument("--expected-run-ids",type=Path,help="Exact launch-time workflow file to run ID JSON map")
    parser.add_argument("--strict-job-receipts",action="store_true",help="Require complete native exact-head/attempt jobs?filter=latest REST exports")
    parser.add_argument("--output",type=Path)
    args=parser.parse_args()
    files=list(args.workflow or STANDARD)
    if args.include_art and ART not in files:files.append(ART)
    require(len(set(files))==len(files),"Repeated workflow in explicit plan")
    exports={w:{kind:json.loads((args.directory/f"{w}.{kind}.json").read_text(encoding="utf-8-sig"))
                for kind in ("runs","jobs")} for w in files}
    expected=json.loads(args.expected_run_ids.read_text(encoding="utf-8-sig")) if args.expected_run_ids else None
    report=json.dumps(analyze(args.head,exports,expected,strict_job_receipts=args.strict_job_receipts),indent=2)+"\n"
    if args.output: args.output.write_text(report,encoding="utf-8")
    else: print(report,end="")


if __name__=="__main__":
    main()

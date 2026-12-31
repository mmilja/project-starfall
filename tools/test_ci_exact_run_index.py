import copy
import unittest

from ci_exact_run_index import analyze, registry, REPO

HEAD="a"*40
W="windows-playtest.yml"
EXPECTED={W:{"first","aggregate"}}


def run(i=11,status="completed",conclusion="success",head=HEAD):
    return {"id":i,"workflow_id":31,"head_sha":head,"path":".github/workflows/"+W,
            "event":"pull_request","repository":{"full_name":REPO},
            "head_repository":{"full_name":REPO},"status":status,"conclusion":conclusion,
            "run_attempt":1}


def job(i,name,status="completed",conclusion="success",run_id=11):
    return {"id":i,"name":name,"status":status,"conclusion":conclusion,"run_id":run_id}


def export(rows=None,jobs=None):
    rows=[run(),run(12,conclusion="skipped")] if rows is None else rows
    jobs=[job(1,"first"),job(2,"aggregate")] if jobs is None else jobs
    return {W:{"runs":{"total_count":len(rows),"workflow_runs":rows},"jobs":{"jobs":jobs}}}


class ExactRunTests(unittest.TestCase):
    def test_existing_expected_matrix_counts(self):
        r=registry()
        self.assertEqual(len(r["windows-full-playtest.yml"]),24)
        self.assertEqual(len(r["rc7-reference-cache-check.yml"]),6)
        self.assertEqual(len(r["rc7-parent-layout-check.yml"]),6)
        self.assertEqual(len(r["rc7-native-lifecycle-benchmark.yml"]),4)

    def test_complete_exact_and_skipped_fanout(self):
        out=analyze(HEAD,export(),{W:11},EXPECTED)
        self.assertTrue(out["all_selected_complete_success"])
        self.assertEqual(out["states"]["confirmed_success"],1)
        self.assertEqual(out["ignored_skipped_fanout_rows"],1)
        self.assertEqual(out["workflows"][0]["selection_basis"],"explicit_launch_id")
        self.assertEqual(analyze(HEAD,export(),expected_registry=EXPECTED)["workflows"][0]["run_id"],11)

    def test_reject_incomplete_duplicate_wrong_head_or_repository(self):
        for mutate in (
            lambda p:p[W]["runs"].update(total_count=100),
            lambda p:p[W]["runs"]["workflow_runs"][1].update(id=11),
            lambda p:p[W]["runs"]["workflow_runs"][0].update(head_sha="b"*40),
            lambda p:p[W]["runs"]["workflow_runs"][0].update(path=".github/workflows/wrong.yml"),
            lambda p:p[W]["runs"]["workflow_runs"][0].update(event="push"),
            lambda p:p[W]["runs"]["workflow_runs"][0].update(workflow_id=99),
            lambda p:p[W]["runs"]["workflow_runs"][0].update(head_repository={"full_name":"another/fork"}),
            lambda p:p[W]["jobs"]["jobs"][0].update(run_id=12),
            lambda p:p[W]["jobs"]["jobs"][1].update(name="first"),
            lambda p:p[W]["jobs"]["jobs"][1].update(name="unknown"),
        ):
            candidate=export();mutate(candidate)
            with self.assertRaises(ValueError):analyze(HEAD,candidate,{W:11},EXPECTED)

    def test_multiple_active_runs_need_explicit_id(self):
        rows=[run(),run(12),run(13,conclusion="skipped")]
        with self.assertRaisesRegex(ValueError,"supply exact launch ID"):
            analyze(HEAD,export(rows),expected_registry=EXPECTED)
        out=analyze(HEAD,export(rows),{W:11},EXPECTED)
        self.assertEqual(out["workflows"][0]["other_non_skipped_run_ids"],[12])
        with self.assertRaises(ValueError):analyze(HEAD,export(rows),{W:13},EXPECTED)

    def test_pending_failure_and_stale_receipts_not_success(self):
        scenarios=(
            ([run(status="queued",conclusion=None)],[job(1,"first")],"pending"),
            ([run(status="in_progress",conclusion=None)],[job(1,"first"),job(2,"aggregate")],"await_run_confirmation"),
            ([run()],[job(1,"first")],"incomplete_or_stale_job_receipt"),
            ([run()],[job(1,"first"),job(2,"aggregate",status="in_progress",conclusion=None)],"incomplete_or_stale_job_receipt"),
            ([run()],[job(1,"first"),job(2,"aggregate",conclusion="failure")],"failed_or_non_success"),
            ([run()],[job(1,"first"),job(2,"aggregate",conclusion="skipped")],"failed_or_non_success"),
            ([run(conclusion="cancelled")],[job(1,"first"),job(2,"aggregate")],"failed_or_non_success"),
        )
        for rows,jobs,state in scenarios:
            out=analyze(HEAD,export(rows,jobs),{W:11},EXPECTED)
            self.assertFalse(out["all_selected_complete_success"])
            self.assertEqual(out["workflows"][0]["state"],state)

    def test_complete_paginated_exports_and_detect_overlaps(self):
        e=export()
        e[W]["runs"]=[{"total_count":2,"workflow_runs":[run()]},
                      {"total_count":2,"workflow_runs":[run(12,conclusion="skipped")]}]
        self.assertTrue(analyze(HEAD,e,{W:11},EXPECTED)["all_selected_complete_success"])
        broken=copy.deepcopy(e);broken[W]["runs"][1]["workflow_runs"]=[run()]
        with self.assertRaises(ValueError):analyze(HEAD,broken,{W:11},EXPECTED)


if __name__=="__main__":
    unittest.main()

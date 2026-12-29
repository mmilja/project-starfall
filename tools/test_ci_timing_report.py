import unittest
from ci_timing_report import analyze, job_rows, log_intervals

def job(i, name, start=None, end=None, status="completed", conclusion="success", **extra):
    return {"id": i, "run_id": 11, "name": name, "status": status, "conclusion": conclusion,
            "started_at": start, "completed_at": end, **extra}

def t(n): return "2026-12-29T18:00:%02dZ" % n

class TimingTests(unittest.TestCase):
    def test_api_overlap_and_aggregate(self):
        rows = [job(1,"slow",t(5),t(30),run_attempt=1,created_at=t(1),steps=[
            {"name":"Install matching Godot editor","started_at":t(5),"completed_at":t(8),"conclusion":"success"},
            {"name":"Verify actual source","started_at":t(8),"completed_at":t(30),"conclusion":"success"}]),
            job(2,"fast",t(0),t(10),run_attempt=1),
            job(3,"windows-full-playtest",t(33),t(34),run_attempt=1)]
        out=analyze({"jobs":rows,"total_count":3}, workflow_created_at=t(0))
        s=out["summary"]
        self.assertEqual(s["complete_first_to_last_seconds"],34)
        self.assertEqual(s["worker_start_spread_seconds"],5)
        self.assertEqual(s["observed_worker_seconds_sum"],35)
        self.assertEqual(s["observed_worker_peak_concurrency"],2)
        self.assertEqual(s["last_worker_name"],"slow")
        self.assertEqual(s["aggregate"]["after_last_worker_seconds"],3)
        slow=next(j for j in out["jobs"] if j["id"]==1)
        self.assertEqual(slow["job_created_to_start_seconds"],4)
        self.assertEqual(slow["phase_totals_seconds"],{"api_step:setup":3,"api_step:checks_or_other":22})

    def test_log_observed_and_redaction(self):
        rows=[job(1,"a",steps=[{"name":"Set up job"},{"name":"Run actions/checkout@v4"},
                                    {"name":"Verify thing"},{"name":"Complete job"}]),
              job(2,"windows-full-playtest")]
        log="\ufeff"+t(0)+" first\r\n"+t(1)+" ##[group]Run actions/checkout@v4\r\n"+t(3)+" ##[group]Run secret_cmd\r\n"+t(10)+" end"
        gate=t(12)+" ##[group]Run secret aggregate\n"+t(13)+" end"
        out=analyze({"jobs":rows},{1:log,2:gate})
        self.assertEqual(out["summary"]["complete_first_to_last_seconds"],13)
        self.assertEqual(out["summary"]["observed_worker_seconds_sum"],10)
        a=next(j for j in out["jobs"] if j["id"]==1)
        self.assertEqual(a["basis"],"log_observed")
        self.assertEqual(a["steps"][0]["name"],"Run actions/checkout@v4")
        self.assertEqual(a["phase_totals_seconds"],{"log_group_interval:checks_or_other":7,"log_group_interval:setup":2})
        self.assertNotIn("secret_cmd",str(out))
        self.assertNotIn("secret aggregate",str(out))

    def test_partial_and_skipped(self):
        rows=[job(1,"a",t(0),t(10)),job(2,"b",status="in_progress",conclusion=None),
              job(3,"c",conclusion="skipped"),job(4,"windows-full-playtest",status="queued",conclusion=None)]
        out=analyze({"jobs":rows})
        self.assertIsNone(out["summary"]["complete_first_to_last_seconds"])
        self.assertEqual(out["summary"]["observed_first_to_last_seconds"],10)
        self.assertEqual(out["summary"]["jobs_skipped"],1)
        self.assertEqual(out["summary"]["jobs_untimed"],2)

    def test_mixed_retry_and_failed_job(self):
        rows=[job(1,"a",t(0),t(10),run_attempt=1),
              job(2,"b",t(25),t(30),run_attempt=2,conclusion="failure"),
              job(3,"windows-full-playtest",t(33),t(34),run_attempt=2)]
        out=analyze({"jobs":rows})
        self.assertIn("Mixed job attempts",out["warnings"][0])
        self.assertFalse(out["summary"]["all_reported_timed_jobs_succeeded"])

    def test_duplicate_and_pagination_mismatch(self):
        with self.assertRaises(ValueError): job_rows({"jobs":[job(1,"x"),job(1,"y")]})
        with self.assertRaises(ValueError): job_rows({"jobs":[job(1,"x")],"total_count":2})
        with self.assertRaises(ValueError): job_rows({"jobs":[job(1,"x"),{**job(2,"y"),"run_id":12}]})
        self.assertEqual(len(job_rows([{"jobs":[job(1,"x")],"total_count":2},{"jobs":[job(2,"y")],"total_count":2}])),2)

    def test_log_order_and_unmapped_groups(self):
        bad=t(5)+" start\n"+t(0)+" end"
        self.assertEqual(log_intervals(bad,{}),(None,None,[]))
        _,_,steps=log_intervals(t(0)+" ##[group]Run a\n"+t(2)+" end",{})
        self.assertEqual(steps[0]["name"],"log group 1")
        self.assertEqual(steps[0]["phase"],"unmapped")

if __name__=="__main__":
    unittest.main()

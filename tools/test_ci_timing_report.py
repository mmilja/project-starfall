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
        self.assertEqual(s["last_worker_seconds"],25)
        self.assertEqual(s["last_worker_start_after_first_worker_seconds"],5)
        self.assertEqual(s["observed_worker_occupancy"], {
            "window_seconds":30.0,"average_active":1.167,"peak_active":2,
            "duration_by_active_workers_seconds":{"1":25.0,"2":5.0}})
        self.assertEqual(s["observed_setup_component_intervals"], {
            "api_step:editor_install":{"observations":1,"sum_seconds":3.0,"median_seconds":3.0,
                                      "min_seconds":3.0,"max_seconds":3.0}})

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
        self.assertEqual(out["summary"]["observed_setup_component_intervals"], {
            "log_group_interval:checkout":{"observations":1,"sum_seconds":2.0,"median_seconds":2.0,
                                           "min_seconds":2.0,"max_seconds":2.0}})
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
        self.assertEqual(out["summary"]["observed_worker_occupancy"]["duration_by_active_workers_seconds"],
                         {"0":15.0,"1":15.0})
        self.assertEqual(out["summary"]["observed_worker_occupancy"]["average_active"],.5)


    def test_zero_duration_ties_and_distinct_timestamp_bases(self):
        rows=[job(1,"a",t(0),t(10),steps=[
            {"name":"Import source project on this runner","started_at":t(1),"completed_at":t(3),"conclusion":"success"}]),
            job(2,"b",steps=[{"name":"Import source project on this runner"}]),
            job(3,"c",t(10),t(10)), job(4,"windows-full-playtest",t(21),t(22))]
        logs={2:t(10)+" ##[group]Run import command\n"+t(20)+" end"}
        s=analyze({"jobs":rows},logs)["summary"]
        self.assertEqual(s["observed_worker_occupancy"], {
            "window_seconds":20.0,"average_active":1.0,"peak_active":1,
            "duration_by_active_workers_seconds":{"1":20.0}})
        self.assertEqual(set(s["observed_setup_component_intervals"]),{
            "api_step:source_import","log_group_interval:source_import"})
        self.assertEqual(s["observed_setup_component_intervals"]["api_step:source_import"]["sum_seconds"],2)
        self.assertEqual(s["observed_setup_component_intervals"]["log_group_interval:source_import"]["sum_seconds"],10)
        non=analyze({"jobs":[job(5,"same",t(5),t(5))]})["summary"]
        self.assertIsNone(non["observed_worker_occupancy"])
        self.assertEqual(non["observed_worker_peak_concurrency"],0)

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

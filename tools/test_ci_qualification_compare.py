"""Actual archived complete exact C5/C7 qualification receipt regressions."""
import copy
import json
from pathlib import Path
import unittest

from ci_qualification_compare import comparison
from ci_qualification_timing_report import FULL

ROOT=Path(__file__).resolve().parents[1]
P=('4eb044f4e7c648fd6efb7f91edfebbdb8b8083f5','bfec9b9e388115cdad170b4c90bd240c4a4f6364',601)
C=('79a76fc1ab0455929116027d6bb440d5f0467613','05d844b73333314ea6f506c6b485c6da8fcfd5b9',602)


class TestQualificationCompare(unittest.TestCase):
    def setUp(self):
        self.previous=json.loads((ROOT/'docs/design/evidence/rc7-measurable-c05-ci/PR601-Qualification-Observation.json').read_text())
        self.current=json.loads((ROOT/'docs/design/evidence/rc7-measurable-c07-ci/PR602-Qualification-Observation.json').read_text())

    def test_exact_actual_job_partitions_and_changed_step(self):
        report=comparison(self.previous,self.current,P,C)
        self.assertEqual(report['matched_jobs'],43)
        self.assertEqual(report['same_mapped_step_sequence_jobs'],42)
        self.assertEqual(report['changed_or_unmapped_step_sequence'],[dict(workflow=FULL,job='windows-core')])
        job=next(r for r in report['rows'] if r['job']=='windows-bullet-normal')
        self.assertEqual(job['current']['execution_seconds'],496.891)
        self.assertEqual(job['current']['full_worker_start_offset_seconds'],479.744)
        self.assertEqual(job['current_minus_previous_start_seconds'],423.337)
        self.assertEqual(job['current_minus_previous_execution_seconds'],131.174)
        self.assertEqual(job['current_minus_previous_finish_seconds'],554.511)
        self.assertEqual(report['current']['summary']['all_workflows']['observed_window_seconds'],987.127)

    def test_wrong_exact_head_and_missing_job_rejected(self):
        for identity in [('0'*40,C[1],602),(C[0],'0'*40,602),(C[0],C[1],603)]:
            with self.assertRaises(ValueError):
                comparison(self.previous,self.current,P,identity)
        self.current['runs'][0]['jobs'].pop()
        with self.assertRaises(ValueError):
            comparison(self.previous,self.current,P,C)

    def test_reused_log_within_run_rejected(self):
        jobs=[j for run in self.current['runs'] for j in run['jobs']]
        jobs[0]['log_observation']['sha256_utf8']=jobs[1]['log_observation']['sha256_utf8']
        with self.assertRaisesRegex(ValueError,'independently observed'):
            comparison(self.previous,self.current,P,C)

    def test_reused_log_from_different_run_rejected(self):
        self.current['runs'][0]['jobs'][0]['log_observation']['sha256_utf8']=self.previous['runs'][0]['jobs'][0]['log_observation']['sha256_utf8']
        with self.assertRaisesRegex(ValueError,'reused raw decoded log'):
            comparison(self.previous,self.current,P,C)

    def test_changed_mapped_step_sequence_not_paired(self):
        candidate=copy.deepcopy(self.current)
        job=next(j for r in candidate['runs'] for j in r['jobs'] if j['name']=='windows-bullet-normal')
        job['log_observation']['reported_nonpost_step_names'][0]='Different setup'
        result=comparison(self.previous,candidate,P,C)
        row=next(r for r in result['rows'] if r['job']=='windows-bullet-normal')
        self.assertIsNone(row['step_spans'])
        self.assertFalse(row['same_mapped_step_sequence'])


if __name__=='__main__':unittest.main()

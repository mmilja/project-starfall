import copy
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from ci_qualification_timing_report import collect, observe_log, summarize

ROOT=Path(__file__).resolve().parents[1]
RECEIPT=ROOT/'docs/prototype/CI-Next/PR600-Qualification-Observation.json'
HEAD='78ac602d9c07d8523f319a24a10181c42f89c36d'
MERGE='7d24f3198091d33ac2bf52a216ce34d3aef891d2'
PR=600


class QualificationTiming(unittest.TestCase):
    def setUp(self):
        self.observed=json.loads(RECEIPT.read_text())

    def test_exact_actual_43_job_measurement(self):
        r=summarize(self.observed,HEAD,MERGE,PR)
        self.assertEqual((r['observed_workflows'],r['observed_jobs']),(7,43))
        self.assertEqual(r['all_workflows']['observed_window_seconds'],1027.01)
        self.assertEqual(r['six_label_activated_workflows']['observed_window_seconds'],1021.781)
        self.assertEqual(r['six_label_activated_workflows']['last_job'],'native-certified-entry')
        w=r['full_windows_workers']
        self.assertEqual((w['jobs'],w['observed_window_seconds'],w['observed_job_seconds_sum'],w['peak_observed_active']),
                         (23,888.737,8737.081,17))
        self.assertEqual(w['last_job'],'windows-rc2-integration')
        self.assertAlmostEqual(sum(w['mapped_setup_component_seconds'].values()),666.13,delta=.1)
        self.assertEqual(r['unmapped_steps'],[{'job_id':164300730197,'job':'windows-playtest','groups':7,'reported_steps':8}])
        self.assertEqual(r['unknown_attempt_jobs'],43)
        self.assertFalse(r['queue_time_available']);self.assertFalse(r['raw_decoded_logs_rechecked'])

    def test_reject_incomplete_wrong_or_impossible_receipts(self):
        mutations=[
            lambda r:r.update(head_sha='f'*40),
            lambda r:r.update(merge_commit_sha='f'*40),
            lambda r:r.update(pr_number=601),
            lambda r:r['runs'].pop(),
            lambda r:r['runs'][0].update(id=r['runs'][1]['id']),
            lambda r:r['runs'][0].update(name=r['runs'][1]['name']),
            lambda r:r['runs'][0].update(conclusion='failure'),
            lambda r:r['runs'][0]['jobs'].pop(),
            lambda r:r['runs'][0]['jobs'][0].update(id=r['runs'][0]['jobs'][1]['id']),
            lambda r:r['runs'][0]['jobs'][0].update(name=r['runs'][0]['jobs'][1]['name']),
            lambda r:r['runs'][0]['jobs'][0].update(status='in_progress'),
            lambda r:r['runs'][0]['jobs'][0].update(run_attempt=0),
            lambda r:r['runs'][0]['jobs'][0].update(run_attempt=1) or r['runs'][0]['jobs'][1].update(run_attempt=2),
            lambda r:r['runs'][0]['jobs'][0]['log_observation'].update(sha256_utf8='bad'),
            lambda r:r['runs'][0]['jobs'][0]['log_observation'].update(last_ms=1),
            lambda r:r['runs'][0]['jobs'][0]['log_observation'].update(timestamp_rows=1),
            lambda r:r['runs'][0]['jobs'][0]['log_observation']['group_start_ms'].reverse(),
            lambda r:r['runs'][0]['jobs'][0]['log_observation']['group_start_ms'].__setitem__(0,1),
            lambda r:r['runs'][0]['jobs'][0]['log_observation'].update(queue_ms=0),
            lambda r:r.update(pr_number=True),
        ]
        for i,mutate in enumerate(mutations):
            with self.subTest(i=i):
                r=copy.deepcopy(self.observed);mutate(r)
                with self.assertRaises((ValueError,TypeError,KeyError)):summarize(r,HEAD,MERGE,PR)

    def test_timestamp_log_extraction_and_unmapped_groups(self):
        text='\ufeff2027-01-01T00:00:00.0012345Z setup\r\n2027-01-01T00:00:00.0100000Z ##[group]Run check\r\n2027-01-01T00:00:01.0509999Z checked ✓\r\n'
        o=observe_log(text,['one','two']);self.assertEqual(o['timestamp_rows'],3)
        self.assertEqual(o['last_ms']-o['first_ms'],1049)
        self.assertEqual(o['group_start_ms'][0]-o['first_ms'],9)
        self.assertEqual(o['sha256_utf8'],hashlib.sha256(text.encode('utf-8')).hexdigest())
        self.assertEqual(len(o['group_start_ms']),1)
        with self.assertRaises(ValueError):observe_log('\n'.join(reversed(text.splitlines())),['one'])
        with self.assertRaises(ValueError):observe_log('not a timestamped log',[])

    def test_collect_and_recheck_all_exact_ids_with_synthetic_decoded_logs(self):
        metadata=copy.deepcopy(self.observed)
        with tempfile.TemporaryDirectory() as name:
            folder=Path(name)
            for run in metadata['runs']:
                for j in run['jobs']:
                    o=j.pop('log_observation')
                    j['reported_nonpost_step_names']=o['reported_nonpost_step_names']
                    stamp=lambda ms:datetime.fromtimestamp(ms/1000,timezone.utc).isoformat(timespec='milliseconds').replace('+00:00','Z')
                    text=(f"\ufeff{stamp(o['first_ms'])} synthetic setup\r\n"
                          f"{stamp(o['first_ms']+1)} ##[group]Run synthetic fixture\r\n"
                          f"{stamp(o['last_ms'])} synthetic complete\r\n")
                    (folder/f"{j['id']}.log").write_bytes(text.encode('utf-8'))
            r=collect(metadata,HEAD,MERGE,PR,folder)
            actual=summarize(r,HEAD,MERGE,PR,folder)
            self.assertTrue(actual['raw_decoded_logs_rechecked'])
            self.assertEqual(actual['observed_jobs'],43)
            self.assertEqual(actual['all_workflows']['observed_window_seconds'],1027.01)
            self.assertEqual(len(actual['unmapped_steps']),43)
            (folder/f"{metadata['runs'][0]['jobs'][0]['id']}.log").unlink()
            with self.assertRaises(ValueError):collect(metadata,HEAD,MERGE,PR,folder)

    def test_raw_recheck_does_not_silently_accept_missing_logs(self):
        with tempfile.TemporaryDirectory() as name:
            with self.assertRaises(ValueError):summarize(self.observed,HEAD,MERGE,PR,Path(name))


if __name__=='__main__':unittest.main()

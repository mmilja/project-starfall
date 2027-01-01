"""Recheck genuine native boot evidence and exact-current local isolated boots."""
import copy
import hashlib
import json
from pathlib import Path
import unittest

from rc7_native_boot_measurement import ENTRY_READY, READY, verify_observed_boot
from rc7_measured_c10_certified_artifact_replay import verify_boot_receipt

EVIDENCE = Path(__file__).resolve().parents[1] / 'docs/design/evidence/rc7-measurable-c11-ci'


class TestNativeBootEvidence(unittest.TestCase):
    def setUp(self):
        self.rows = json.loads((EVIDENCE / 'PR602-603-Actual-Boot-Receipts.json').read_text())
        self.pr = self.rows['603']
        self.raw = self.pr['logs']['graphical_fresh-0.log']['text']
        self.row = self.pr['boot']['results']['graphical_fresh']['samples'][0]
        self.engine = self.pr['build']['engine']

    def check(self, raw=None, row=None, headless=False, marker=READY):
        verify_observed_boot(self.raw if raw is None else raw, self.row if row is None else row,
                             marker, headless=headless, engine=self.engine)

    def test_exact_historical_native_boots(self):
        for pr in self.rows.values():
            logs = {}
            for name, log in pr['logs'].items():
                self.assertEqual(hashlib.sha256(log['text'].encode()).hexdigest(), log['sha256'])
                logs[name] = log['text']
            verify_boot_receipt(pr['boot'], pr['build'], logs)

    def test_current_matching_headless_actual_boots(self):
        r = json.loads((EVIDENCE / 'C11-Current-Local-Boot.json').read_text())
        self.assertEqual(r['build']['commit'], '2e7ac46196b2b6d8ec31f05a1944623778c4a2e0')
        self.assertEqual(len(r['samples']), 6)
        self.assertEqual(sum(s['populated'] for s in r['samples']), 3)
        for sample in r['samples']:
            q = sample['observation']
            self.check(sample['raw_log'], q, headless=True)
            self.assertEqual(hashlib.sha256(sample['raw_log'].encode()).hexdigest(), sample['raw_log_sha256'])
            if sample['populated']:
                self.assertIs(sample['populated_profile_unchanged'], True)
                self.assertEqual(sample['isolated_save_sha256'], r['fixture_sha256'])

    def test_exact_marker_order_and_renderer(self):
        render = self.row['renderer_line']
        mutations = (
            self.raw.replace(ENTRY_READY, ENTRY_READY+'\n'+ENTRY_READY),
            self.raw.replace(ENTRY_READY, 'diagnostic '+ENTRY_READY),
            self.raw.replace(READY, 'diagnostic '+READY),
            self.raw.replace(ENTRY_READY, 'temp').replace(READY, ENTRY_READY).replace('temp', READY),
            self.raw.replace(render, render+'\n'+render),
            self.raw.replace(render, '').replace(READY, READY+'\n'+render),
            self.raw.replace(self.engine, '4.7.2.stable.official.000000000'),
            self.raw+'\nSCRIPT ERROR: unrelated failure with resources still in use at exit\n',
            self.raw+'\nERROR: unrelated failure with resources still in use at exit\n',
        )
        for raw in mutations:
            with self.assertRaises(RuntimeError):
                self.check(raw)
        with self.assertRaises(RuntimeError):
            self.check(self.raw.replace(render,''), dict(self.row, renderer_line=None, renderer_observed_ms=None))

    def test_typed_and_ordered_observation(self):
        for key, value in (('ready_observed_while_running', 1), ('ready_observed_ms', 0),
                           ('renderer_observed_ms', self.row['entry_observed_ms']+1)):
            with self.assertRaises(RuntimeError):
                self.check(row=dict(self.row, **{key:value}))
        # An exit race may conservatively make the live flag false without
        # requiring ready and final poll timestamps to be identical.
        self.check(row=dict(self.row, ready_observed_while_running=False))

    def test_exact_shutdown_exception_and_synthetic_comparison_marker(self):
        self.check(self.raw+'\nERROR: 2 resources still in use at exit (run with --verbose for details).\n')
        marker = 'RC7 MINIMAL COMPARISON TITLE READY'
        raw = self.raw.replace(ENTRY_READY+'\n', '').replace(READY, marker)
        # Comparison project deliberately has no game entry. The raw sample
        # still needs a single exact synthetic title marker and real renderer.
        self.check(raw, dict(self.row, entry_observed_ms=None), marker=marker)


if __name__ == '__main__':
    unittest.main()

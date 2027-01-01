"""Actual #604 decoded log/observation-projection controls, not new CI runs."""
import copy
import json
from pathlib import Path
import unittest

from ci_qualification_timing_report import summarize
from ci_timing_report import TIMESTAMP
from rc7_measured_c06_native_observation import parse

ROOT = Path(__file__).resolve().parents[1]
EVIDENCE = ROOT / 'docs/design/evidence/rc7-measurable-c13-ci'


class ActualTimingControls(unittest.TestCase):
    def setUp(self):
        self.observed = json.loads((EVIDENCE / 'PR604-Qualification-Observation.json').read_text())
        self.actual = json.loads((EVIDENCE / 'PR604-Actual-Timing-Controls.json').read_text())
        self.lines = self.actual['native_marker_projection']
        self.ids = self.observed['head_sha'], self.observed['merge_commit_sha'], self.observed['pr_number']
        self.identity = self.actual['native_identity']

    def parse(self, lines):
        return parse('\n'.join(lines), self.identity)

    def test_exact_observation_and_actual_native_marker_projection(self):
        report = summarize(self.observed, *self.ids)
        self.assertEqual(report, json.loads((EVIDENCE/'PR604-Qualification-Report.json').read_text()))
        projected = self.parse(self.lines)
        native = json.loads((EVIDENCE/'PR604-Native-Observation.json').read_text())
        # Only the full raw digest and timestamp row count differ; projection
        # deliberately retains no unrelated runner log body.
        for key in native.keys() - {'raw_log_sha256_utf8','timestamp_rows'}:
            self.assertEqual(projected[key], native[key])

    def test_actual_numeric_job_duplicate_and_boolean_schema(self):
        observed = copy.deepcopy(self.observed)
        observed['schema'] = True
        with self.assertRaises(ValueError):
            summarize(observed, *self.ids)
        observed = copy.deepcopy(self.observed)
        jobs = next(run for run in observed['runs'] if run['name']=='RC7 verification reference integrity')['jobs']
        jobs[1]['log_observation'] = copy.deepcopy(jobs[0]['log_observation'])
        with self.assertRaises(ValueError):
            summarize(observed, *self.ids)

    def test_actual_package_phase_inventory_identity_and_containment(self):
        index, marker = next((i,TIMESTAMP.match(line)) for i,line in enumerate(self.lines)
                             if TIMESTAMP.match(line)[2].startswith('PACKAGING TIMING '))
        base = json.loads(marker[2].removeprefix('PACKAGING TIMING '))
        for mutate in (
            lambda p: p.update(schema=True),
            lambda p: p.update(pack_sha256='not-a-digest'),
            lambda p: p.update(cpu_count=True),
            lambda p: p['phases'].pop(0),
            lambda p: p['phases'].reverse(),
            lambda p: p['phases'][0].update(phase='unrelated'),
            lambda p: p['phases'][0].update(elapsed_ns=10**12),
            lambda p: next(r for r in p['phases'] if r['phase']=='certified_source_generation').update(elapsed_ns=1),
        ):
            changed = copy.deepcopy(base)
            mutate(changed)
            changed['total_elapsed_ns'] = sum(r['elapsed_ns'] for r in changed['phases'])
            lines = self.lines[:]
            lines[index] = marker[1]+' PACKAGING TIMING '+json.dumps(changed)
            with self.assertRaises(ValueError):
                self.parse(lines)

    def test_actual_process_marker_outside_verification_step(self):
        prefix = next(i for i,line in enumerate(self.lines) if '##[group]Run $archives = @(Get-ChildItem' in line)
        start = next(i for i,line in enumerate(self.lines) if 'Starting normal/final_armada certified' in line)
        end = next(i for i,line in enumerate(self.lines[start:], start) if 'certified launch=' in line)
        stamp = TIMESTAMP.match(self.lines[prefix-1])[1]
        moved = [stamp+' '+TIMESTAMP.match(line)[2] for line in self.lines[start:end+1]]
        altered = self.lines[:prefix]+moved+self.lines[prefix:start]+self.lines[end+1:]
        with self.assertRaises(ValueError):
            self.parse(altered)


if __name__ == '__main__':
    unittest.main()

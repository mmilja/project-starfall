"""These offline unit controls use synthetic marker text, not actual CI success."""
import copy
from datetime import datetime, timedelta, timezone
import json
import unittest

from rc7_measured_c06_native_observation import ORDERS, PACKAGE_PHASES, parse
from rc7_certified_sources_package import ROUTES


class TestExactNativeObservation(unittest.TestCase):
    def setUp(self):
        self.identity = dict(commit='1'*40, tree='2'*40, game_tree='3'*40,
                             engine='4.7.2.stable.official.ed1daf0bf')
        phases = [dict(phase=name,elapsed_ns=3_000_000_000 if name=='certified_source_generation' else 1_000_000)
                  for name in PACKAGE_PHASES]
        package = dict(self.identity, schema=1, kind='rc7_native_certified', cpu_count=4,
                       phases=phases, total_elapsed_ns=sum(r['elapsed_ns'] for r in phases),
                       pack_sha256='a'*64, exe_sha256='b'*64)
        self.markers = [
            '##[group]Run actions/checkout@v4',
            "##[group]Run $ErrorActionPreference = 'Stop'",
            "##[group]Run $fixtureZip = 'tools/fixtures/rc7-l42-historical-progression.zip'",
            '##[group]Run if ((git rev-parse HEAD).Trim() -ne $env:HEAD_SHA)',
            *[f'RC7 certified {route}: 8 exact source roots, 1.00s' for route in ROUTES],
            'RC7 certified source set: 48 roots, 1769608 graph bytes, 3.00s (2 workers)',
            'PACKAGING TIMING '+json.dumps(package),
            'CERTIFIED PHASE REPORT roots=48',
            '##[group]Run $archives = @(Get-ChildItem',
        ]
        for mode,variant in ORDERS:
            self.markers.extend([f'Starting {mode}/final_armada {variant}',
                *[f'LIFECYCLE STAGE frames {label}' for label in ('launch_fresh_process','retry_other_root',
                   'retry_warm_root_1','retry_warm_root_2')],
                f'{variant} launch=100.0ms retry=80.0ms'])
        self.markers.extend(['CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified',
                            '##[group]Run actions/upload-artifact@v4','Cleanup'])

    def report(self,markers):
        start = datetime(2026,1,1,tzinfo=timezone.utc)
        text='\n'.join((start+timedelta(seconds=i)).isoformat().replace('+00:00','Z')+' '+line
                       for i,line in enumerate(markers))
        return parse(text,self.identity)

    def test_exact_native_order_and_phases(self):
        report=self.report(self.markers)
        self.assertEqual(report['native_transition_markers'],32)
        self.assertEqual(report['generation_wall_seconds_rounded'],3.0)
        self.assertEqual(len(report['lifecycle']),8)

    def test_wrong_step_marker_or_completion(self):
        for source,target in [('##[group]Run actions/checkout@v4','##[group]Run fake'),
                              ('CERTIFIED PHASE REPORT roots=48','CERTIFIED PHASE REPORT roots=47'),
                              ('CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified',
                               'CERTIFIED ENTRY 4 modes, 16 certified and 15 original fallback transitions verified')]:
            lines=copy.copy(self.markers)
            lines[lines.index(source)]=target
            with self.assertRaises(ValueError):
                self.report(lines)

    def test_wrong_frame_order_or_worker_total(self):
        for source,target in [('LIFECYCLE STAGE frames retry_warm_root_1','LIFECYCLE STAGE frames retry_warm_root_2'),
                              ('RC7 certified source set: 48 roots, 1769608 graph bytes, 3.00s (2 workers)',
                               'RC7 certified source set: 48 roots, 1769608 graph bytes, 2.00s (2 workers)')]:
            lines=copy.copy(self.markers)
            lines[lines.index(source)]=target
            with self.assertRaises(ValueError):
                self.report(lines)


if __name__=='__main__':unittest.main()

import copy
import json
import unittest

from rc7_measured_c06_index_replay import FIELDS, replay_rows


class TestExactIndexDigestReplay(unittest.TestCase):
    def setUp(self):
        self.rows = []
        self.probe = []
        for i in range(48):
            expected = dict(route='route', root=f'{i:032x}', mode='normal',
                            source_signature='1'*64, total_q=123, manifest_signature='a'*64)
            expected.update({key:str(j)*64 for j, key in enumerate(FIELDS)})
            self.rows.append(expected)
            self.probe.append({k:expected[k] for k in ('route','root','mode','source_signature','total_q')}
                              | dict(hashes=[expected[k] for k in FIELDS],
                                     manifest=expected['manifest_signature'], arms_us=[100,80,80,100]))

    def run_rows(self, probe, finish=True):
        lines = ['C06 ALIAS ROW '+json.dumps(row) for row in probe]
        if finish:
            lines.append('C06 ALIAS DONE roots=48 distinct_base_controls=48 failures=0')
        return replay_rows('\n'.join(lines), self.rows, 'C06 ALIAS', 'distinct_base_controls')

    def test_exact_coverage(self):
        report = self.run_rows(self.probe)
        self.assertEqual(report['roots'],48)
        self.assertEqual(report['compared_calls'],192)
        self.assertEqual(report['arm_totals_us'],[4800,3840,3840,4800])

    def test_missing_duplicate_and_bad_digest(self):
        stale = copy.deepcopy(self.probe)
        stale[0]['hashes'][0] = 'f'*64
        altered = copy.deepcopy(self.probe)
        altered[0]['manifest'] = 'f'*64
        wrong_source = copy.deepcopy(self.probe)
        wrong_source[0]['total_q'] += 1
        for rows in [self.probe[:-1], self.probe[:-1]+[self.probe[0]], stale, altered, wrong_source]:
            with self.assertRaises(ValueError):
                self.run_rows(rows)

    def test_invalid_timing_and_completion(self):
        for value in (0,-1,True,1.25):
            rows = copy.deepcopy(self.probe)
            rows[0]['arms_us'][0] = value
            with self.assertRaises(ValueError):
                self.run_rows(rows)
        with self.assertRaises(ValueError):
            self.run_rows(self.probe, False)


if __name__ == '__main__':
    unittest.main()

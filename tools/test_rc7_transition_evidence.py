"""Actual archived native + current matching-editor transition receipt tests."""
import copy
import json
from pathlib import Path
import unittest

from rc7_certified_sources_package import load_seed_bank, strict_json
from run_rc7_certified_entry_gate import (
    DIRECTORS, MODES, ROUTE, verify_certified_lifecycle_receipt, verify_certified_pair_receipts,
)
from run_rc7_lifecycle_benchmark import verify_transition_evidence

ROOT=Path(__file__).resolve().parents[1]
EVIDENCE=ROOT/'docs/design/evidence/rc7-measurable-c10-ci'


class TestExactTransitions(unittest.TestCase):
    def setUp(self):
        self.bank,_,_=load_seed_bank(ROOT/'game/rc/rc7_cyclic_seed_bank_data.gd')
        self.pairs={m:[k[2] for k in self.bank if k[:2]==(ROUTE,DIRECTORS[m])] for m in MODES}
        self.projections=json.loads((EVIDENCE/'PR603-Transition-Markers.json').read_text())
        self.original=next(r for r in self.projections if r['mode']=='normal' and r['variant']=='certified')

    @staticmethod
    def row(record):
        return strict_json(next(l.removeprefix('LIFECYCLE RESULT ') for l in record['marker_lines'] if l.startswith('LIFECYCLE RESULT ')))

    def verify(self, record, row=None):
        verify_certified_lifecycle_receipt(row or self.row(record),record['mode'],record['variant'],
                                           self.pairs,self.bank,record['marker_lines'])

    def test_all_actual_native_projections(self):
        for pr in (602,603):
            records=json.loads((EVIDENCE/f'PR{pr}-Transition-Markers.json').read_text())
            self.assertEqual(len(records),8)
            for mode in MODES:
                rows={}
                for record in (r for r in records if r['mode']==mode):
                    self.verify(record);rows[record['variant']]=self.row(record)
                verify_certified_pair_receipts(rows)

    def test_current_exact_local_fallback_receipt(self):
        actual=json.loads((EVIDENCE/'C10-Current-Local-Entry-Receipt.json').read_text())
        self.assertEqual(actual['build']['commit'],'334c6a0d1e10fd8cab1910d7b96d60da5b978bc8')
        for mode,row in actual['rows'].items():
            verify_transition_evidence(row['measurements'])
            for r in row['measurements']['transitions']:
                b=self.bank[(ROUTE,DIRECTORS[mode],r['root'])]
                self.assertEqual((r['source_signature'],r['total_q']),(b['source_signature'],b['total_q']))

    def test_impossible_frame_and_truthy_profile(self):
        original=self.row(self.original)['measurements']
        for field,value in [('transition_profile_unchanged',1),('source_root','f'*32)]:
            changed=copy.deepcopy(original);changed[field]=value
            with self.assertRaises(RuntimeError):verify_transition_evidence(changed)
        for key,value in [('frame_count',5.0),('callback_ms',10**8),('ack_process_frame_ms',10**8)]:
            changed=copy.deepcopy(original);changed['transitions'][0][key]=value
            with self.assertRaises(RuntimeError):verify_transition_evidence(changed)

    def test_actual_bank_and_certified_flags(self):
        row=self.row(self.original)
        for key,value in [('total_q',row['measurements']['transitions'][0]['total_q']+1),
                          ('certified_active',1),('alias_ok',1)]:
            changed=copy.deepcopy(row)
            for i in (0,2):changed['measurements']['transitions'][i][key]=value
            with self.assertRaises((RuntimeError,ValueError)):self.verify(self.original,changed)

    def test_actual_raw_frame_result_and_duplicate_identity(self):
        for prefix,original,changed in [('LIFECYCLE STAGE frames launch_fresh_process',' n=5 ',' n=6 '),
            ('LIFECYCLE RESULT ','"engine":','"engine":"duplicate","engine":')]:
            record=copy.deepcopy(self.original)
            record['marker_lines']=[l.replace(original,changed,1) if l.startswith(prefix) else l for l in record['marker_lines']]
            with self.assertRaises((RuntimeError,ValueError)):self.verify(record)
        record=copy.deepcopy(self.original)
        row=self.row(record);row['measurements']['title_creation_ms']+=1
        with self.assertRaises(ValueError):self.verify(record,row)


if __name__=='__main__':unittest.main()

"""Mutation tests on actual archived C5 packet receipts, not invented rows."""
import copy
import json
from pathlib import Path
import tempfile
import tarfile
import unittest

from measured_cycle05_hazard_report import Invalid, read_rows, run_report, validate, match_source


class ReceiptTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory()
        cls.base=Path(cls.tmp.name)
        archive=Path(__file__).resolve().parents[1]/'docs/design/evidence/measured-cycle05/Hazard-Receipts.tar.xz'
        with tarfile.open(archive) as tf:
            tf.extractall(cls.base,filter='data')
        cls.ordinary=read_rows(cls.base/'final-2-normal',1,2)[0]
        cls.stress,cls.held=read_rows(cls.base/'final-2-stress',2,2)
        cls.counter=read_rows(cls.base/'final-tether-normal',1,2)[0]
        _,cls.mine=read_rows(cls.base/'final-0-stress',2,0)
        _,cls.pulse=read_rows(cls.base/'final-1-stress',2,1)
        _,cls.curve=read_rows(cls.base/'final-3-stress',2,3)
        _,cls.rail=read_rows(cls.base/'final-4-stress',2,4)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def rejects(self, change, row=None):
        data=copy.deepcopy(row or self.ordinary)
        change(data)
        with self.assertRaises((Invalid,KeyError)):
            validate(data)

    def test_archive(self):
        r=run_report(self.base)
        self.assertEqual(r['ordinary']['rows'],10)
        self.assertEqual(r['held']['rows'],5)
        self.assertEqual(r['tether_counters']['rows'],2)

    def test_censor_not_clear(self):
        self.rejects(lambda r:r.update(unfinished=True))

    def test_reaction(self):
        self.rejects(lambda r:r['reaction'].update(max_delay=17))

    def test_actual_fit(self):
        self.rejects(lambda r:r['fit'].update(secondary_path='A'))

    def test_certificate(self):
        self.rejects(lambda r:r.update(certificate_hash='unverified'))

    def test_source_prepayment(self):
        self.rejects(lambda r:r['budget_events'][0].update(resolved_q=0))

    def test_false_settlement(self):
        self.rejects(lambda r:r['budget_events'][1].update(resolved_q=0))

    def test_projectile_duplicate(self):
        self.rejects(lambda r:r['launches'].append(r['launches'][0]))

    def test_projectile_owner(self):
        self.rejects(lambda r:r['launches'][0].update(source='not_an_actor'))

    def test_contact_duplicate(self):
        self.rejects(lambda r:r['contacts'].append(r['contacts'][0]))

    def test_contact_physical_tether(self):
        self.rejects(lambda r:r['contacts'][0].update(physical=[]))

    def test_invalid_tether_time(self):
        self.rejects(lambda r:r['tethers'][0].update(active_at=r['tethers'][0]['warning_at']))

    def test_invalid_tether_overlap(self):
        self.rejects(lambda r:r['tethers'][0].update(overlap_ticks=1000))

    def test_paid_charge(self):
        self.rejects(lambda r:r['paid_intercepts'][0].update(charge=0))

    def test_paid_wrong_cone(self):
        self.rejects(lambda r:r['paid_intercepts'][0].update(range=0))

    def test_paid_nonphysical_serial(self):
        self.rejects(lambda r:r['paid_intercepts'][0].update(bolt_serials=[9999]))

    def test_rank_conservation(self):
        self.rejects(lambda r:r['final'].update(primary=r['final']['primary']+1))

    def test_matched_counter_source(self):
        mutated=copy.deepcopy(self.counter)
        mutated['source_signature']='0'*64
        with self.assertRaises(Invalid):
            match_source(self.ordinary,mutated)

    def test_mine_actor_identity(self):
        self.rejects(lambda r:r['mines'][0].update(source='not_an_actor'),self.mine)

    def test_mine_duplicate(self):
        self.rejects(lambda r:r['mines'].append(r['mines'][0]),self.mine)

    def test_actual_pulse_warning(self):
        self.rejects(lambda r:r['well_cues'].clear(),self.pulse)

    def test_curve_bolt_parity(self):
        self.rejects(lambda r:r['curves'].pop(),self.curve)

    def test_curve_controller_commit(self):
        self.rejects(lambda r:r['resolutions'][0].update(committed=False),self.curve)

    def test_rail_commit(self):
        self.rejects(lambda r:r['resolutions'][0].update(committed=False),self.rail)

    def test_rail_accepted_physical(self):
        self.rejects(lambda r:r['contacts'][0].update(physical=[]),self.rail)

    def test_controller_not_late(self):
        self.rejects(lambda r:r['resolutions'][0].update(step=r['reaction']['submitted']+1))


if __name__=='__main__':
    unittest.main()

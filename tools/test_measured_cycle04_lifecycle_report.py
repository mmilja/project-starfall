"""Reject falsified receipt facts using the actual retained rows."""
import copy
import json
from pathlib import Path
import tarfile
import unittest
from measured_cycle04_lifecycle_report import Invalid, match, validate


class LifecycleTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path=Path(__file__).resolve().parents[1]/'docs/design/evidence/measured-cycle04/Lifecycle-Receipts.tar.xz'
        with tarfile.open(path,'r:xz') as archive:
            def row(name):
                text=archive.extractfile(name+'/flight.log').read().decode()
                return next(json.loads(s.split(' ',1)[1]) for s in text.splitlines() if s.startswith('LIFECYCLE_ROW '))
            cls.rows=[row(f'repeat-{i}') for i in range(4)]
            cls.counter=row('counter-0');cls.cause=row('cause-0')

    def mutate(self,index,change):
        r=copy.deepcopy(self.rows[index]);change(r)
        with self.assertRaises((Invalid,KeyError)):validate(r)

    def test_actual_cohort(self):
        match(self.rows)
        for r in self.rows+[self.counter,self.cause]:validate(r)

    def test_duplicate_arrival(self):self.mutate(0,lambda r:r['actor_rows'].append(r['actor_rows'][0]))
    def test_invalid_lethal_hp(self):self.mutate(0,lambda r:next(a for a in r['actor_rows'] if a['end']=='kill').__setitem__('end_hp',1))
    def test_wrong_return_hp(self):self.mutate(0,lambda r:r['returns'][0].__setitem__('end_hp',-1))
    def test_wrong_repeat_entry(self):self.mutate(0,lambda r:r['repeats'][0].__setitem__('position',[999,999]))
    def test_wrong_repeat_count(self):self.mutate(0,lambda r:next(a for a in r['actor_rows'] if a['repeat_count']>0).__setitem__('repeat_count',99))
    def test_invalid_targetable_window(self):self.mutate(0,lambda r:r['returns'][0].__setitem__('forward_targetable_ticks',999999))
    def test_independent_retirement(self):self.mutate(0,lambda r:next(a for a in r['actor_rows'] if a['end']=='formation_withdrawal').__setitem__('policy',0))
    def test_fake_muzzle(self):
        self.mutate(2,lambda r:next(b for b in r['launches'] if b['kind']==0 and b['actor_live']).__setitem__('actor_returning',True))
    def test_false_match_source(self):
        r=copy.deepcopy(self.rows);r[1]['source_signature']='0'*64
        with self.assertRaises(Invalid):match(r)
    def test_duplicated_child(self):self.mutate(0,lambda r:r['children'].append(r['children'][0]))
    def test_wrong_child_bay(self):self.mutate(0,lambda r:r['children'][0].__setitem__('origin',[1,1]))
    def test_wrong_return_serial(self):self.mutate(0,lambda r:r['reserve_events'][2].__setitem__('return_serial',83))
    def test_unpaid_reserve(self):self.mutate(0,lambda r:next(iter(r['reserve_bounds'].values())).__setitem__('paid',0))
    def test_lost_unused_branch(self):self.mutate(2,lambda r:r['reserve_events'].pop())
    def test_fake_full_clear(self):self.mutate(0,lambda r:r.__setitem__('clear',True))
    def test_wrong_delay(self):self.mutate(0,lambda r:r['reaction'].__setitem__('delay_ticks',9))

if __name__=='__main__':unittest.main()

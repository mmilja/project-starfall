"""Negative controls use genuine retained observations, not synthetic wins."""
import copy
import json
from pathlib import Path
import tarfile
import unittest
from measured_cycle03_natural_terminal_report import Invalid, chance, match, validate


class NaturalTerminalReportTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = Path(__file__).resolve().parents[1] / 'docs/design/evidence/measured-cycle03/Natural-Terminal-Receipts.tar.gz'
        with tarfile.open(path, 'r:gz') as archive:
            def row(name):
                text = archive.extractfile(name + '/flight.log').read().decode()
                return next(json.loads(line.split(' ', 1)[1]) for line in text.splitlines() if line.startswith('NATURAL_TERMINAL_ROW '))
            cls.rows = [row('final-' + str(i)) for i in range(4)]
            cls.counter = row('counter-3')
            cls.aim = row('aim-3')

    def mutate(self, index, function):
        row = copy.deepcopy(self.rows[index]); function(row)
        with self.assertRaises(Invalid): validate(row)

    def test_retained_actual_cohort(self):
        for row in self.rows + [self.counter, self.aim]: validate(row)
        match(self.rows, self.counter)
        match(self.rows, self.aim)

    def test_chance(self):
        self.assertEqual(chance(1100, 6, 30), 8500)
        self.assertEqual(chance(900, 9, 20), 0)
        self.assertEqual(chance(800, 10, 20), 0)
        self.assertEqual(chance(800, 7, 20), 3750)

    def test_changed_hp(self): self.mutate(0, lambda r:r['ending']['hp'].__setitem__(1,1))
    def test_fabricated_damage(self): self.mutate(0, lambda r:r['part_damage'][0].__setitem__('before',999))
    def test_destroyed_salvage(self): self.mutate(0, lambda r:r['ending']['survivors'].append(1))
    def test_false_loss(self): self.mutate(3, lambda r:r.__setitem__('alive',False))
    def test_fake_clear(self): self.mutate(3, lambda r:r.__setitem__('clear',True))
    def test_missing_recovery(self): self.mutate(3, lambda r:r['physical_recovery'].clear())
    def test_wrong_recovery_origin(self): self.mutate(3, lambda r:r['recovery_trace'][0].__setitem__('source_position',[0,0]))
    def test_wrong_chance(self): self.mutate(3, lambda r:r['recovery_trace'][0].__setitem__('chance',0))
    def test_wrong_attack_anchor(self): self.mutate(2, lambda r:r['boss_launches'][0].__setitem__('anchor',[0,0]))
    def test_wrong_command_delay(self): self.mutate(3, lambda r:r['reaction'].__setitem__('min_delay',9))
    def test_changed_matched_seed(self):
        row=copy.deepcopy(self.counter); row['source_signature']='0'*64
        with self.assertRaises(Invalid):match(self.rows,row)


if __name__ == '__main__': unittest.main()

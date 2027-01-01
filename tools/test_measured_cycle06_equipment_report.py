"""Mutation tests on actual archived C6 engine receipt rows."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle06_equipment_report import load_logs, summarize, validate

ARCHIVE = Path(__file__).resolve().parents[1] / "docs/design/evidence/measured-cycle06/Equipment-Receipts.tar.xz"


class EquipmentReceipts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.out = tempfile.TemporaryDirectory()
        subprocess.run(["tar", "-xJf", str(ARCHIVE), "-C", cls.out.name], check=True)
        cls.rows = load_logs(Path(cls.out.name))
        cls.colony = next(r for r in cls.rows if r["cohort"] == 0 and r["policy"] == "ordinary")
        cls.fatal = next(r for r in cls.rows if r["cohort"] == 4)
        cls.hive = next(r for r in cls.rows if r["cohort"] == 2)
        cls.armada = next(r for r in cls.rows if r["cohort"] == 3)

    @classmethod
    def tearDownClass(cls):
        cls.out.cleanup()

    def reject(self, row, change):
        altered = copy.deepcopy(row)
        change(altered)
        with self.assertRaises((ValueError, KeyError)):
            validate(altered)

    def test_archive(self):
        results = summarize(self.rows)
        self.assertEqual(len(results), 6)
        self.assertEqual(sum(r["capsules"] for r in results), 11)
        self.assertEqual(sum(len(r["collected"]) for r in results), 10)
        self.assertEqual(sum(r["gated_recoveries"] for r in results), 9)
        self.assertEqual(sum(r["committed"] for r in results), 12)
        self.assertEqual(sum(r["physical_bolts"] for r in results), 120)
        self.assertEqual(sum(r["actors"] for r in results), 885)
        self.assertEqual(sum(r["defeats"] for r in results), 832)

    def test_mutations(self):
        checks = [
            (self.colony, lambda r:r.update(rank=1)),
            (self.colony, lambda r:r["reaction"].update(delay_ticks=9)),
            (self.colony, lambda r:r["reaction"].update(applied=1)),
            (self.colony, lambda r:r["fit"].update(primary="threadbeam")),
            (self.colony, lambda r:r.update(pressure_revision=19)),
            (self.colony, lambda r:r["initial"].update(shield=3)),
            (self.colony, lambda r:r.update(clear=True)),
            (self.colony, lambda r:r.update(settled_q=1)),
            (self.colony, lambda r:r.update(certified=[])),
            (self.colony, lambda r:r["actors"][0].update(serial=r["actors"][1]["serial"])),
            (self.colony, lambda r:r["defeats"][0].update(serial=999999)),
            (self.colony, lambda r:r["specs"][0].update(carrier_wave=0)),
            (self.colony, lambda r:r["demonstration_events"][0].update(actor="fake")),
            (self.colony, lambda r:r["demonstration_events"][1].update(demonstration_serial=24)),
            (self.colony, lambda r:r["demonstration_events"][0].update(index=1)),
            (self.colony, lambda r:r["demonstrator_bolts"][0].update(valid=False)),
            (self.colony, lambda r:r["capsule_signals"][0].update(position=[0,0])),
            (self.colony, lambda r:r["capsule_trace"][0].update(position=[0,0])),
            (self.colony, lambda r:r["capsule_trace"][1].update(step=1)),
            (self.colony, lambda r:r["collection_signals"][0].update(pending=False)),
            (self.colony, lambda r:r["pending"].append("sweep_disc")),
            (self.hive, lambda r:r["demonstration_events"][0].update(removed=0)),
            (self.hive, lambda r:r["demonstration_events"][0].update(removed=5)),
            (self.armada, lambda r:r["demonstration_events"].pop(1)),
            (self.armada, lambda r:r.update(stage="defeat")),
            (self.fatal, lambda r:r["pending"].append("rail_capacitor")),
            (self.fatal, lambda r:r.update(alive=True)),
        ]
        for n,(row,change) in enumerate(checks):
            with self.subTest(mutation=n):
                self.reject(row,change)

    def test_pair_source_mutation(self):
        rows = copy.deepcopy(self.rows)
        one = next(r for r in rows if r["policy"] == "recovery_focus")
        one["certificate_hash"] = "0"*64
        with self.assertRaisesRegex(ValueError, "matched focus"):
            summarize(rows)

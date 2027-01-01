"""Mutation controls on the six archived actual engine route-prefix records."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle07_colony_counter_report import load_logs, summarize, validate
from measured_cycle06_equipment_report import load_logs as load_c6

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle07/Colony-Counter-Receipts.tar.xz"
C6=ROOT/"docs/design/evidence/measured-cycle06/Equipment-Receipts.tar.xz"


class ColonyCounters(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.out=tempfile.TemporaryDirectory()
        subprocess.run(["tar","-xJf",str(ARCHIVE),"-C",cls.out.name],check=True)
        cls.rows=load_logs(Path(cls.out.name))
        cls.idx={r["cohort"]:r for r in cls.rows}

    @classmethod
    def tearDownClass(cls):
        cls.out.cleanup()

    def reject(self, r, change):
        altered=copy.deepcopy(r)
        change(altered)
        with self.assertRaises((ValueError, KeyError, AssertionError)):
            validate(altered)

    def test_exact_c6_ordinary_reproduction(self):
        with tempfile.TemporaryDirectory() as out:
            subprocess.run(["tar","-xJf",str(C6),"-C",out],check=True)
            older=next(r for r in load_c6(Path(out)) if r["cohort"]==4)
        new=self.idx[0]
        self.assertEqual({k:new[k] for k in ("fit","rank","mode","root","source_signature","certificate_hash","certified","stage","seconds","hits","shields_spent","source_q","settled_q","initial","final","pending")},{k:older[k] for k in ("fit","rank","mode","root","source_signature","certificate_hash","certified","stage","seconds","hits","shields_spent","source_q","settled_q","initial","final","pending")})
        self.assertEqual(len(new["defeats"]),len(older["defeats"]))

    def test_archive(self):
        rows=summarize(self.rows)
        self.assertEqual(len(rows),6)
        self.assertEqual(sum(r["paid"] for r in rows)*3,sum(r["rays"] for r in rows))

    def test_mutations(self):
        base,armed,expert=self.idx[0],self.idx[1],self.idx[4]
        checks=[
            (base,lambda r:r.update(rank=1)),
            (base,lambda r:r.update(mode="Normal")),
            (base,lambda r:r.update(clear=True)),
            (base,lambda r:r.update(alive=True)),
            (base,lambda r:r["reaction"].update(delay_ticks=9)),
            (base,lambda r:r["secondary_reaction"].update(applied=1)),
            (base,lambda r:r["initial"].update(shield=1)),
            (base,lambda r:r["final"].update(primary=2)),
            (base,lambda r:r["pending"].append("rail_capacitor")),
            (base,lambda r:r["contacts"][0].update(before=99)),
            (base,lambda r:r["contacts"][-1].update(fatal=False)),
            (base,lambda r:r["contacts"].append(r["contacts"][0])),
            (base,lambda r:r["actors"].append(r["actors"][0])),
            (base,lambda r:r["defeats"][0].update(actor="fake")),
            (base,lambda r:r["bolts"][0].update(valid=False)),
            (armed,lambda r:r["opportunities"][0].update(actor=999999)),
            (armed,lambda r:r["paid"][0].update(applied=1)),
            (armed,lambda r:r["paid"][0].update(ammo_after=2)),
            (armed,lambda r:r["paid"][0]["launched"].pop()),
            (armed,lambda r:r["paid"][0]["launched"][0].update(direction=[0,0])),
            (armed,lambda r:r["paid"][0]["launched"][0].update(position=[0,0])),
            (armed,lambda r:r["paid"].pop(0)),
            (expert,lambda r:r.update(rank=6)),
            (expert,lambda r:r.update(settled_q=1)),
            (expert,lambda r:r["fit"].update(secondary_path="B")),
        ]
        for n,(row,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(row,change)

    def test_pair_source_mutation(self):
        rows=copy.deepcopy(self.rows)
        next(r for r in rows if r["cohort"]==1)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"exact matched BH source"):summarize(rows)

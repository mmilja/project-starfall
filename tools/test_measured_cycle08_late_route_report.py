"""Mutation tests for the six actual late-route records and C6 censor replay."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle08_late_route_report import load_logs,summarize,validate
from measured_cycle06_equipment_report import load_logs as load_c6

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle08/Late-Route-Receipts.tar.xz"
C6=ROOT/"docs/design/evidence/measured-cycle06/Equipment-Receipts.tar.xz"


class LateRouteReceipts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.out=tempfile.TemporaryDirectory()
        subprocess.run(["tar","-xJf",str(ARCHIVE),"-C",cls.out.name],check=True)
        cls.rows=load_logs(Path(cls.out.name));cls.idx={r["cohort"]:r for r in cls.rows}

    @classmethod
    def tearDownClass(cls):
        cls.out.cleanup()

    def reject(self,r,change):
        altered=copy.deepcopy(r);change(altered)
        with self.assertRaises((ValueError,KeyError,AssertionError)):validate(altered)

    def test_exact_c6_censor_reproduction(self):
        with tempfile.TemporaryDirectory() as out:
            subprocess.run(["tar","-xJf",str(C6),"-C",out],check=True)
            older=next(r for r in load_c6(Path(out)) if r["cohort"]==3)
        new=self.idx[0]
        fields=("fit","rank","mode","root","source_signature","certificate_hash","certified","stage","seconds","hits","shields_spent","source_q","settled_q","initial","final","pending","gates")
        self.assertEqual({k:new[k] for k in fields},{k:older[k] for k in fields})
        self.assertEqual(len(new["defeats"]),len(older["defeats"]))

    def test_archive(self):
        rows=summarize(self.rows)
        self.assertEqual(len(rows),6)
        self.assertEqual(rows[0]["stage"],"censored")
        self.assertEqual(rows[2]["stage"],"boss_entry")

    def test_mutations(self):
        ordinary,branch,pulse,normal,bh,aware=(self.idx[i] for i in range(6))
        checks=[
            (ordinary,lambda r:r.update(rank=1)),
            (ordinary,lambda r:r.update(stage="defeat")),
            (ordinary,lambda r:r.update(clear=True)),
            (ordinary,lambda r:r["reaction"].update(delay_ticks=9)),
            (ordinary,lambda r:r["initial"].update(shield=3)),
            (ordinary,lambda r:r["final"].update(primary=1)),
            (ordinary,lambda r:r["contacts"][0].update(before=99)),
            (ordinary,lambda r:r["contacts"].append(r["contacts"][0])),
            (ordinary,lambda r:r["actors"].append(r["actors"][0])),
            (ordinary,lambda r:r["defeats"][0].update(serial=999999)),
            (ordinary,lambda r:r["exits"][0].update(actor="fake")),
            (ordinary,lambda r:r["survivors"][0].update(serial=999999)),
            (ordinary,lambda r:r["bolts"][0].update(valid=False)),
            (ordinary,lambda r:r["waves"][0].update(samples=999999)),
            (ordinary,lambda r:r["waves"][0].update(visible_ticks=999999)),
            (ordinary,lambda r:r["budget_events"][0].update(resolved_q=-1)),
            (pulse,lambda r:r.update(settled_q=1)),
            (branch,lambda r:next(iter(r["reachable_branch_corrections"].values()))["example"].update(alternative=0)),
            (branch,lambda r:next(iter(r["reachable_branch_corrections"].values())).update(last_step=9999999)),
            (normal,lambda r:r["pickups"][0]["after"].update(primary=99)),
        ]
        if aware["tether_corrections"]:
            checks.extend([
                (aware,lambda r:next(iter(r["tether_corrections"].values()))["example"].update(age=-1)),
                (aware,lambda r:next(iter(r["tether_corrections"].values()))["example"].update(escape=-1)),
            ])
        if bh["tethers"]:
            checks.append((bh,lambda r:r["tethers"][0].update(overlap_ticks=999999)))
        for n,(r,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(r,change)

    def test_source_pair_mutation(self):
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==2)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"exact matched route certificate"):summarize(rows)

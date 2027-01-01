"""Mutation and exact prefix checks on actual natural terminal receipts."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle09_terminal_report import load_logs,summarize,validate
from measured_cycle06_equipment_report import load_logs as load_c6
from measured_cycle08_late_route_report import load_logs as load_c8

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle09/Natural-Terminal-Receipts.tar.xz"
C6=ROOT/"docs/design/evidence/measured-cycle06/Equipment-Receipts.tar.xz"
C8=ROOT/"docs/design/evidence/measured-cycle08/Late-Route-Receipts.tar.xz"


class TerminalReceipts(unittest.TestCase):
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

    def test_exact_previous_approaches(self):
        for archive,loader,pairs in ((C6,load_c6,((0,0),(1,1))),(C8,load_c8,((3,3),(4,4),(2,5)))):
            with tempfile.TemporaryDirectory() as out:
                subprocess.run(["tar","-xJf",str(archive),"-C",out],check=True)
                previous={r["cohort"]:r for r in loader(Path(out)) if r["policy"]=="ordinary"}
            for earlier,new in pairs:
                a=previous[earlier];b=self.idx[new]
                self.assertEqual(a["stage"],"boss_entry")
                self.assertEqual({k:a[k] for k in ("fit","rank","mode","root","source_signature","certificate_hash","certified","source_q","settled_q")},{k:b[k] for k in ("fit","rank","mode","root","source_signature","certificate_hash","certified","source_q","settled_q")})
                self.assertAlmostEqual(a["seconds"],b["entry"]["time"],places=3)
                self.assertEqual(a["final"],b["entry"]["resources"])

    def test_archive(self):
        results=summarize(self.rows)
        self.assertEqual(len(results),8)
        self.assertEqual(results[5]["stage"],"clear")

    def test_mutations(self):
        colony,crimson,focus,horizon,bh,armada,colony_focus,hold=(self.idx[i] for i in range(8))
        checks=[
            (colony,lambda r:r.update(rank=1)),
            (colony,lambda r:r.update(stage="defeat")),
            (colony,lambda r:r["reaction"].update(delay_ticks=9)),
            (colony,lambda r:r["entry"].update(step=1)),
            (colony,lambda r:r["entry"]["hp"].__setitem__(0,999)),
            (colony,lambda r:r["part_damage"][0].update(before=999)),
            (colony,lambda r:r["part_damage"][0].update(after=999)),
            (armada,lambda r:r["ending"]["hp"].__setitem__(0,1)),
            (armada,lambda r:r["ending"].update(confirmed_id="invented")),
            (armada,lambda r:r["ending"].update(survivors=[1])),
            (armada,lambda r:r.update(settled_q=1)),
            (armada,lambda r:r["boss_launches"][0].update(source_valid=False)),
            (horizon,lambda r:r["boss_curves"][0].update(origin=[0,0])),
            (horizon,lambda r:r["boss_launches"][0].update(curve=False)),
            (horizon,lambda r:r["phase_ticks"].update({"fake":1})),
            (horizon,lambda r:r["exposure_ticks"].update({"0":1})),
            (horizon,lambda r:r["exposure_changes"][0].update(step=0)),
            (colony,lambda r:r["recovery_trace"][0].update(chance=0)),
            (colony,lambda r:r["recovery_trace"][0].update(source_position=[0,0])),
            (colony,lambda r:r["physical_recovery"][0].update(birth=[0,0])),
            (colony,lambda r:r["recovery_trace"][1].update(removed="collected")),
            (crimson,lambda r:r["boss_pickups"][0]["after"].update(primary=99)),
            (focus,lambda r:next(iter(r["recovery_requests"].values())).update(last_step=999999)),
            (focus,lambda r:next(iter(r["recovery_requests"].values()))["example"].update(position=[0,0])),
        ]
        for n,(r,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(r,change)

    def test_pair_mutation(self):
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==2)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"matched exact boss entry"):summarize(rows)

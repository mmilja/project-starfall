"""Mutation and exact previous-baseline checks on actual C10 boss receipts."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle10_boss_fire_report import load_logs,summarize,validate
from measured_cycle09_terminal_report import load_logs as load_c9

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle10/Boss-Fire-Receipts.tar.xz"
C9=ROOT/"docs/design/evidence/measured-cycle09/Natural-Terminal-Receipts.tar.xz"


class BossFireReceipts(unittest.TestCase):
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

    def test_exact_previous_baseline_replay(self):
        with tempfile.TemporaryDirectory() as out:
            subprocess.run(["tar","-xJf",str(C9),"-C",out],check=True)
            older={r["cohort"]:r for r in load_c9(Path(out))}
        for previous,current in ((0,0),(1,2),(4,4)):
            a=older[previous];b=self.idx[current]
            self.assertEqual({k:v for k,v in a.items() if k!="cohort"},{k:b[k] for k in a if k!="cohort"})

    def test_archive(self):
        rows=summarize(self.rows)
        self.assertEqual(len(rows),8)
        self.assertEqual(rows[1]["stage"],"clear")
        for a,b in ((0,1),(2,3),(4,5)):
            control=self.idx[a];changed=self.idx[b];step=control["entry"]["step"]
            for field in ("all_contacts","all_pickups"):
                self.assertEqual([x for x in control[field] if x["step"]<step],[x for x in changed[field] if x["step"]<step])
            self.assertEqual(control["entry"],changed["entry"])

    def test_mutations(self):
        colony,held,crimson,crimson_hold,bh,bh_hold,expert,expert_bh=[self.idx[i] for i in range(8)]
        checks=[
            (colony,lambda r:r.update(rank=1)),
            (colony,lambda r:r.update(stage="defeat")),
            (colony,lambda r:r["reaction"].update(delay_ticks=9)),
            (colony,lambda r:r["initial"].update(shield=3)),
            (colony,lambda r:r["final"].update(primary=99)),
            (colony,lambda r:r["all_contacts"][0].update(before=99)),
            (colony,lambda r:r["all_pickups"][0]["after"].update(primary=99)),
            (colony,lambda r:r["entry"].update(step=1)),
            (colony,lambda r:r["entry"]["hp"].__setitem__(0,999)),
            (colony,lambda r:r["part_damage"][0].update(before=999)),
            (colony,lambda r:r["part_damage"][0].update(after=999)),
            (held,lambda r:r["ending"]["hp"].__setitem__(0,1)),
            (held,lambda r:r["ending"].update(confirmed_id="invented")),
            (held,lambda r:r["ending"].update(survivors=[1])),
            (held,lambda r:r.update(settled_q=1)),
            (held,lambda r:r["boss_launches"][0].update(source_valid=False)),
            (bh,lambda r:r["boss_curves"][0].update(origin=[0,0])),
            (bh,lambda r:r["boss_launches"][0].update(curve=False)),
            (bh,lambda r:r["phase_ticks"].update({"fake":1})),
            (bh,lambda r:r["exposure_ticks"].update({"0":1})),
            (bh,lambda r:r["exposure_changes"][0].update(step=0)),
            (colony,lambda r:r["recovery_trace"][0].update(chance=0)),
            (colony,lambda r:r["recovery_trace"][0].update(source_position=[0,0])),
            (colony,lambda r:r["physical_recovery"][0].update(birth=[0,0])),
            (colony,lambda r:r["recovery_trace"][1].update(removed="collected")),
            (crimson,lambda r:r["boss_pickups"][0]["after"].update(primary=99)),
            (expert,lambda r:r["entry"].update(cap=20)),
            (expert_bh,lambda r:r.update(mode="Expert")),
        ]
        for n,(r,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(r,change)

    def test_pair_mutation(self):
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==1)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"matched exact boss entry"):summarize(rows)

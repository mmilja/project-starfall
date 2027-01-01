"""Mutation and same-policy historical comparison on real C11 mode runs."""
import copy
import subprocess
import tempfile
import unittest
from pathlib import Path
from measured_cycle11_mode_report import load_logs,summarize,validate
from measured_cycle10_boss_fire_report import load_logs as load_c10

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle11/Mode-Receipts.tar.xz"
C10=ROOT/"docs/design/evidence/measured-cycle10/Boss-Fire-Receipts.tar.xz"


class ModeReceipts(unittest.TestCase):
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

    def test_exact_previous_expert_replay(self):
        with tempfile.TemporaryDirectory() as out:
            subprocess.run(["tar","-xJf",str(C10),"-C",out],check=True)
            older={r["cohort"]:r for r in load_c10(Path(out))}
        for i in (6,7):
            a=older[i];b=self.idx[i]
            self.assertEqual({k:v for k,v in a.items() if k not in ("cohort","policy")},{k:b[k] for k in a if k not in ("cohort","policy")})

    def test_archive(self):
        rows=summarize(self.rows)
        self.assertEqual(len(rows),11)
        self.assertEqual(rows[0]["stage"],"clear")
        self.assertEqual(rows[1]["stage"],"defeat")
        self.assertEqual([rows[i]["stage"] for i in (2,4,5)],["defeat"]*3)
        self.assertEqual([rows[i]["stage"] for i in (6,7)],["clear"]*2)

    def test_mutations(self):
        normal,bh,stress,forecast,plasma,crossline,expert,expert_bh=self.idx[0],self.idx[1],self.idx[2],self.idx[3],self.idx[4],self.idx[5],self.idx[6],self.idx[7]
        checks=[
            (normal,lambda r:r.update(rank=1)),
            (normal,lambda r:r.update(stage="defeat")),
            (normal,lambda r:r["reaction"].update(delay_ticks=9)),
            (normal,lambda r:r["initial"].update(shield=3)),
            (normal,lambda r:r["final"].update(primary=99)),
            (normal,lambda r:r["all_contacts"][0].update(before=99)),
            (normal,lambda r:r["all_pickups"][0]["after"].update(primary=99)),
            (normal,lambda r:r["entry"].update(step=1)),
            (normal,lambda r:r["entry"]["hp"].__setitem__(0,999)),
            (normal,lambda r:r["part_damage"][0].update(before=999)),
            (normal,lambda r:r["ending"]["hp"].__setitem__(0,1)),
            (normal,lambda r:r["ending"].update(confirmed_id="invented")),
            (normal,lambda r:r.update(settled_q=1)),
            (normal,lambda r:r["phase_ticks"].update({"fake":1})),
            (normal,lambda r:r["exposure_ticks"].update({"0":1})),
            (normal,lambda r:r["recovery_trace"][0].update(chance=0)),
            (normal,lambda r:r["recovery_trace"][0].update(source_position=[0,0])),
            (bh,lambda r:r.update(alive=True)),
            (bh,lambda r:r["all_bolts"][0].update(source_valid=False)),
            (bh,lambda r:r["all_contacts"][0].update(serial=9999999)),
            (bh,lambda r:r["sample_ticks"].__setitem__(0,1)),
            (bh,lambda r:r["fire_held_ticks"].__setitem__(0,99999)),
            (bh,lambda r:r["primary_volley_counts"].__setitem__(1,99999)),
            (stress,lambda r:r["budget_events"][0].update(resolved_q=-1)),
            (stress,lambda r:r.update(stage="censored")),
            (forecast,lambda r:r.update(forecast_lead=0)),
            (plasma,lambda r:r.update(primary="pulse_cannon")),
            (crossline,lambda r:r.update(mode="Bullet Hell")),
            (expert,lambda r:r["entry"].update(cap=20)),
            (expert_bh,lambda r:r.update(mode="Expert")),
        ]
        for n,(r,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(r,change)
        for i in (9,10):
            if self.idx[i]["dodge_changes"]:
                self.reject(self.idx[i],lambda r:r["dodge_example"].update(alternative=0))
                self.reject(self.idx[i],lambda r:r["dodge_example"]["threats"][0].__setitem__(1,99))

    def test_pair_mutation(self):
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==3)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"exact matched stress source"):summarize(rows)

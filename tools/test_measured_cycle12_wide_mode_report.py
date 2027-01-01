"""Mutation and matrix-receipt tests for actual C12 two-sector mode cases."""
import copy
import subprocess
import tempfile
import unittest
from collections import Counter
from pathlib import Path
from measured_cycle12_wide_mode_report import load_logs,summarize,validate

ROOT=Path(__file__).resolve().parents[1]
ARCHIVE=ROOT/"docs/design/evidence/measured-cycle12/Wide-Mode-Receipts.tar.xz"


class WideModeReceipts(unittest.TestCase):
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

    def test_archive(self):
        results=summarize(self.rows)
        self.assertEqual(len(results),14)
        baseline=[r for r in results if r["policy"]=="forecast_continuous"]
        self.assertEqual(len(baseline),12)
        self.assertEqual(Counter((r["route"],r["mode"],r["primary"]) for r in baseline),Counter({(route,mode,primary):1 for route in ("orbital_defense","dead_colony") for mode in ("Normal","Bullet Hell","Bullet Hell ×2") for primary in ("pulse_cannon","crossline_cannon")}))
        self.assertEqual([results[i]["stage"] for i in (0,1,2,3,4,5,6,7)],["clear","defeat","clear","defeat","clear","censored","clear","defeat"])

    def test_mutations(self):
        clear,lost,stress,censor,colony,body=(self.idx[i] for i in (0,1,4,5,6,12))
        checks=[
            (clear,lambda r:r.update(rank=1)),
            (clear,lambda r:r.update(stage="defeat")),
            (clear,lambda r:r["reaction"].update(delay_ticks=9)),
            (clear,lambda r:r["derived_seed"].update(enemy="0")),
            (clear,lambda r:r["derived_seed"].update(loot="0")),
            (clear,lambda r:r["derived_seed"].update(director="bullet_campaign_contract_v1")),
            (clear,lambda r:r["initial"].update(shield=3)),
            (clear,lambda r:r["final"].update(primary=99)),
            (clear,lambda r:r["all_contacts"][0].update(before=99)),
            (clear,lambda r:r["all_pickups"][0]["after"].update(primary=99)),
            (clear,lambda r:r["entry"].update(step=1)),
            (clear,lambda r:r["entry"]["hp"].__setitem__(0,999)),
            (clear,lambda r:r["part_damage"][0].update(before=999)),
            (clear,lambda r:r["ending"]["hp"].__setitem__(0,1)),
            (clear,lambda r:r["ending"].update(confirmed_id="invented")),
            (clear,lambda r:r.update(settled_q=1)),
            (clear,lambda r:r["phase_ticks"].update({"fake":1})),
            (clear,lambda r:r["exposure_ticks"].update({"0":1})),
            (clear,lambda r:r["all_bolts"][0].update(source_valid=False)),
            (clear,lambda r:r["sample_ticks"].__setitem__(0,1)),
            (clear,lambda r:r["fire_held_ticks"].__setitem__(0,999999)),
            (clear,lambda r:r["primary_volley_counts"].__setitem__(1,999999)),
            (lost,lambda r:r.update(alive=True)),
            (lost,lambda r:r.update(stage="censored")),
            (stress,lambda r:r["budget_events"][0].update(resolved_q=-1)),
            (stress,lambda r:r.update(forecast_lead=0)),
            (censor,lambda r:r["boss_contacts"][0].update(before=99)),
            (censor,lambda r:r["recovery_trace"][0].update(chance=0)),
            (censor,lambda r:r["physical_recovery"][0].update(birth=[0,0])),
            (colony,lambda r:r.update(rank=3)),
            (colony,lambda r:r.update(route="orbital_defense")),
            (body,lambda r:r["body_example"].update(alternative=0)),
            (body,lambda r:r["body_example"]["bodies"][0].update(x=999)),
        ]
        for n,(r,change) in enumerate(checks):
            with self.subTest(mutation=n):self.reject(r,change)

    def test_pair_mutation(self):
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==1)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"exact matched primary source"):summarize(rows)
        rows=copy.deepcopy(self.rows);next(r for r in rows if r["cohort"]==12)["certificate_hash"]="0"*64
        with self.assertRaisesRegex(ValueError,"exact matched visible body control"):summarize(rows)

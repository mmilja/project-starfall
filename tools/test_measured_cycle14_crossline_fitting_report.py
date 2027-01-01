"""Replayed actual C14 fitting observations and adversarial receipt checks."""
import copy
import tarfile
import tempfile
import unittest
from pathlib import Path
import measured_cycle14_crossline_fitting_report as report

ROOT=Path(__file__).resolve().parents[1]


class CrosslineFittingReport(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory()
        path=Path(cls.temp.name)
        with tarfile.open(ROOT/"docs/design/evidence/measured-cycle14/Crossline-Fitting-Receipts.tar.xz") as tf:
            tf.extractall(path,filter="data")
        cls.rows=report.load_logs(path)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def test_exact_actual_flights(self):
        results=report.summarize(self.rows)
        self.assertEqual(len(results),24)
        self.assertEqual(sum(r["fit_index"]==2 for r in results),6)
        self.assertTrue(all(r["initial_width"]==.95 for r in results if r["fit_index"]==2))
        self.assertTrue(all(r["initial_steering"]==1.25 for r in results if r["fit_index"]==3))

    def test_forged_receipts(self):
        row=next(r for r in self.rows if r["cohort"]==0 and r["fit_index"]==2)
        for key,value in [
            ("initial_width",1),("initial_steering",2),("primary_volley_events",0),
            ("primary_projectile_damage_events",0),("kill_events",[]),
            ("secondary_spent",row["secondary_spent"]+1),
        ]:
            wrong=copy.deepcopy(row);wrong[key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):report.validate(wrong)
        for key,value in [("direction",[1,0]),("launch_tier",99),("speed",70),("position",[0,0])]:
            wrong=copy.deepcopy(row);wrong["launch_examples"][0][key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):report.validate(wrong)
        wrong=copy.deepcopy(row);wrong["reaction"]["min_delay"]=0
        with self.assertRaises(ValueError):report.validate(wrong)
        wrong=copy.deepcopy(row);wrong["hp_events"][0]["hp"]=10000
        with self.assertRaises(ValueError):report.validate(wrong)

    def test_unmatched_sources(self):
        for key in ["certificate_hash","source_signature","base_signature"]:
            rows=copy.deepcopy(self.rows); target=next(r for r in rows if r["cohort"]==0 and r["fit_index"]==2)
            target[key]="f"*64
            with self.subTest(key=key),self.assertRaises(ValueError):report.summarize(rows)


if __name__=="__main__":
    unittest.main()

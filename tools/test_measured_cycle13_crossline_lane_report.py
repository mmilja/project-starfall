"""Replayed actual C13 evidence plus adversarial receipt checks."""
import copy
import tarfile
import tempfile
import unittest
from pathlib import Path
import measured_cycle13_crossline_lane_report as report

ROOT = Path(__file__).resolve().parents[1]


class CrosslineLaneReport(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temp=tempfile.TemporaryDirectory()
        path=Path(cls.temp.name)
        cls.logs=path/"c13"; cls.logs.mkdir()
        cls.prior=path/"c12"; cls.prior.mkdir()
        for archive, out in [
            (ROOT/"docs/design/evidence/measured-cycle13/Crossline-Lane-Receipts.tar.xz",cls.logs),
            (ROOT/"docs/design/evidence/measured-cycle12/Wide-Mode-Receipts.tar.xz",cls.prior),
        ]:
            with tarfile.open(archive) as tf:
                tf.extractall(out,filter="data")
        cls.rows=report.load_logs(cls.logs)
        cls.prior_rows=report.shared.load_logs(cls.prior)

    @classmethod
    def tearDownClass(cls):
        cls.temp.cleanup()

    def test_exact_actual_flights(self):
        results=report.summarize(self.rows,self.prior_rows)
        self.assertEqual(len(results),12)
        self.assertTrue(all(r["stage"]=="defeat" for r in results))
        self.assertTrue(all(r["corrected_choices"]>0 for r in results[1::2]))
        self.assertTrue(all(r["corrected_choices"]==0 for r in results[::2]))

    def test_forged_geometry_and_delay(self):
        row=next(r for r in self.rows if r["cohort"]==1)
        for key,value in [
            ("geometry_calls",0),("corrected_choices",row["impossible_choices"]+1),
            ("geometry_examples",[]),("actor_hits",{"x":0}),
        ]:
            wrong=copy.deepcopy(row);wrong[key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):report.validate(wrong)
        for key,value in [("radius",100),("angle",2),("chosen",-180),("serial",-1)]:
            wrong=copy.deepcopy(row);wrong["geometry_examples"][0][key]=value
            with self.subTest(key=key),self.assertRaises(ValueError):report.validate(wrong)
        wrong=copy.deepcopy(row);wrong["reaction"]["min_delay"]=0
        with self.assertRaises(ValueError):report.validate(wrong)

    def test_unmatched_sources(self):
        for key in ["certificate_hash","source_signature"]:
            rows=copy.deepcopy(self.rows); target=next(r for r in rows if r["cohort"]==0)
            target[key]="f"*64
            with self.subTest(key=key),self.assertRaises(ValueError):report.summarize(rows,self.prior_rows)


if __name__=="__main__":
    unittest.main()

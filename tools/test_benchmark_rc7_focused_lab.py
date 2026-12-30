import unittest
from unittest.mock import patch
import ci_fast_checks as fast
from benchmark_rc7_focused_lab import CASE,ADMIT,selected_cases,schedules

class FocusedLabTrialTest(unittest.TestCase):
    def setUp(self):
        self.full=fast.FULL.read_text(encoding="utf-8")

    def test_exact_isolated_original_cases(self):
        selected=selected_cases(self.full)
        self.assertEqual(len(selected),3)
        for (_,command),(script,(profile,marker)) in zip(selected,CASE.items()):
            self.assertEqual(fast.TOOL.findall(command),[script])
            self.assertEqual(fast.PROFILE_DIR.findall(command),[profile])
            self.assertIn(marker,command)

    def test_counterbalanced_partition_only(self):
        selected=selected_cases(self.full)
        before=fast.PARALLEL_SCRIPTS
        baseline=schedules(selected)
        self.assertEqual([len(x) for x in baseline["baseline"]],[2,1])
        self.assertEqual([len(x) for x in baseline["candidate"]],[0,3])
        self.assertEqual(fast.PARALLEL_SCRIPTS,before)
        self.assertEqual(sorted(baseline["baseline"][0]+baseline["baseline"][1]),
                         sorted(baseline["candidate"][0]+baseline["candidate"][1]))

    def test_mutated_marker_or_profile_rejected(self):
        for changed in [self.full.replace("L03 actual menu fixed_repeat=1","L03 actual menu fixed_repeat=0",1),
                        self.full.replace("'l12-bullet-stress'","'l03-encounter-lab-ui'",1),
                        self.full.replace("tools/l03_encounter_lab_ui_smoke.gd","tools/l03_missing.gd",1)]:
            with self.assertRaises(ValueError):
                selected_cases(changed)

    def test_candidate_duplicate_still_serial(self):
        selected=selected_cases(self.full)
        with patch.object(fast,"PARALLEL_SCRIPTS",fast.PARALLEL_SCRIPTS|ADMIT):
            serial,concurrent=fast.partition(selected+[selected[1]])
            self.assertEqual(len(serial),2)
            self.assertEqual(len(concurrent),2)

if __name__ == "__main__":
    unittest.main()

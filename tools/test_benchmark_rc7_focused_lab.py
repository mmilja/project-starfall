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

    def test_production_partition_and_trial_remain_reproducible(self):
        selected = selected_cases(self.full)
        self.assertTrue(ADMIT <= fast.PARALLEL_SCRIPTS)
        serial, concurrent = fast.partition(selected)
        self.assertEqual(serial, [])
        self.assertEqual([x[1:] for x in concurrent], selected)
        before = fast.PARALLEL_SCRIPTS
        measured = schedules(selected)
        with patch.object(fast, "PARALLEL_SCRIPTS", before - ADMIT):
            self.assertEqual(schedules(selected), measured)
        self.assertEqual(fast.PARALLEL_SCRIPTS, before)

    def test_admission_is_scheduling_only(self):
        steps = fast.read_blocks(self.full)
        steps += fast.required_pair_registry(self.full, steps)
        paths = ["game/rc/test_lab_menu.gd", "game/ui/navigation.gd"]
        current = fast.plan(paths, steps, lambda _: True)
        with patch.object(fast, "PARALLEL_SCRIPTS", fast.PARALLEL_SCRIPTS - ADMIT):
            previous = fast.plan(paths, steps, lambda _: True)
        self.assertEqual(current, previous)
        self.assertTrue(current[1] and current[2])
        for script in ADMIT:
            self.assertEqual(sum(script in command for _, command in current[0]), 1)
            single = fast.plan(["tools/" + script], steps, lambda _: True)
            self.assertTrue(single[1])
            self.assertEqual(sum(script in command for _, command in single[0]), 1)
            companion = next(iter(ADMIT - {script}))
            self.assertFalse(any(companion in command for _, command in single[0]))

    def test_mutated_marker_or_profile_rejected(self):
        for changed in [self.full.replace("L03 actual menu fixed_repeat=1","L03 actual menu fixed_repeat=0",1),
                        self.full.replace("'l12-bullet-stress'","'l03-encounter-lab-ui'",1),
                        self.full.replace("tools/l03_encounter_lab_ui_smoke.gd","tools/l03_missing.gd",1)]:
            with self.assertRaises(ValueError):
                selected_cases(changed)

    def test_candidate_duplicate_still_serial(self):
        selected=selected_cases(self.full)
        serial,concurrent=fast.partition(selected+[selected[1]])
        self.assertEqual(len(serial),2)
        self.assertEqual(len(concurrent),2)

if __name__ == "__main__":
    unittest.main()

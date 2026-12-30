import sys
import hashlib
import itertools
import json
import re
import tempfile
import unittest
from pathlib import Path
from benchmark_rc7_headless_pairs import BENCHMARK_PAIRS, PAIRS, ROOT, case_actions, paired_log_hashes_match, run_batch, run_command, verify, verify_orbital_live_parity, verify_required_orbital_live, LIVE_KEYS, LIVE_LAYOUTS, NO_SCENE_PAIRS
from run_rc7_headless_pair_gate import require_passed, run_required_pair
from unittest.mock import patch


class HeadlessPairBenchmarkTest(unittest.TestCase):
    def test_required_paced_expert_exact_contract(self):
        self.assertEqual(set(PAIRS), {"hive", "lab", "paced-expert", "bullet-normal-hive", "orbital-colony-qualification"})
        expected = (
            ("r38_expert_pacing_smoke.gd", r"^R38 paced full Expert Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"),
            ("s16_expert_strategy_campaign_smoke.gd", r"^S16 actual Expert strategic clears=6 defense_cycles=2 lateral_routes=6 failures=0$"),
        )
        self.assertEqual(PAIRS["paced-expert"], expected)
        for (_, marker), line in zip(expected, [
            "R38 paced full Expert Bullet actual pairs=12 min=121.300 max_delta=0.062 entry=6 pressure_hits=1 failures=0",
            "S16 actual Expert strategic clears=6 defense_cycles=2 lateral_routes=6 failures=0",
        ]):
            self.assertTrue(verify(0, line, marker))
            self.assertFalse(verify(1, line, marker))
            self.assertFalse(verify(0, line.replace("failures=0", "failures=1"), marker))
            self.assertFalse(verify(0, line + "\nSCRIPT ERROR: bad", marker))
            self.assertFalse(verify(0, line + "\nERROR: bad", marker))
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            godot = work / "godot-console.exe"
            with patch("benchmark_rc7_headless_pairs.run_command") as run:
                run.return_value = {"passed": True}
                self.assertTrue(run_batch(case_actions(godot, "paced-expert", work, "optional"), 2)["passed"])
                self.assertCountEqual([c.args for c in run.call_args_list],
                    [([str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(ROOT / "tools" / script), "res://rc/private_core_entry.tscn"], marker, work / f"optional-{Path(script).stem}.log", ROOT) for script, marker in expected])

    def test_bullet_normal_hive_required_and_optional_exact_contract(self):
        pair = "bullet-normal-hive"
        self.assertIn(pair, PAIRS)
        self.assertEqual(set(BENCHMARK_PAIRS), set(PAIRS))
        expected = (
            ("r34_bullet_campaign_smoke.gd", r"^R34 full Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"),
            ("s13a_hive_strategy_campaign_smoke.gd", r"^S13a actual Hive strategic clears=2 failures=0$"),
        )
        self.assertEqual(PAIRS[pair], expected)
        self.assertEqual(BENCHMARK_PAIRS[pair], expected)
        for (_, marker), line in zip(expected, [
            "R34 full Bullet actual pairs=12 min=121.300 max_delta=0.062 entry=6 pressure_hits=1 failures=0",
            "S13a actual Hive strategic clears=2 failures=0",
        ]):
            self.assertTrue(verify(0, line, marker))
            self.assertFalse(verify(1, line, marker))
            self.assertFalse(verify(0, line.replace("failures=0", "failures=1"), marker))
            self.assertFalse(verify(0, line + "\nSCRIPT ERROR: bad", marker))
            self.assertFalse(verify(0, line + "\nERROR: bad", marker))
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            godot = work / "godot-console.exe"
            for workers in (1, 2):
                with patch("benchmark_rc7_headless_pairs.run_command") as run:
                    run.return_value = {"passed": True}
                    self.assertTrue(run_batch(case_actions(godot, pair, work, "optional"), workers)["passed"])
                    self.assertCountEqual([c.args for c in run.call_args_list],
                        [([str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(ROOT / "tools" / script), "res://rc/private_core_entry.tscn"], marker, work / f"optional-{Path(script).stem}.log", ROOT) for script, marker in expected])

    def test_optional_orbital_colony_preserves_no_scene_argv_and_exact_markers(self):
        pair = "orbital-colony-qualification"
        self.assertIn(pair, PAIRS)
        expected = (
            ("c25r_orbital_qualification_smoke.gd", r"^C25r Orbital qualification rows=64 paid_fits=2 failures=0$"),
            ("c26r_colony_qualification_smoke.gd", r"^C26r Colony qualification rows=44 slow=8 alternate=2 failures=0$"),
        )
        self.assertEqual(BENCHMARK_PAIRS[pair], expected)
        for (_, marker), line in zip(expected, [
            "C25r Orbital qualification rows=64 paid_fits=2 failures=0",
            "C26r Colony qualification rows=44 slow=8 alternate=2 failures=0",
        ]):
            self.assertTrue(verify(0, line, marker))
            self.assertFalse(verify(1, line, marker))
            self.assertFalse(verify(0, line.replace("failures=0", "failures=1"), marker))
            self.assertFalse(verify(0, line + "\nSCRIPT ERROR: bad", marker))
            self.assertFalse(verify(0, line + "\nERROR: bad", marker))
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            godot = work / "godot-console.exe"
            for workers in (1, 2):
                with patch("benchmark_rc7_headless_pairs.run_command") as run:
                    run.return_value = {"passed": True}
                    self.assertTrue(run_batch(case_actions(godot, pair, work, "optional"), workers)["passed"])
                    self.assertCountEqual([c.args for c in run.call_args_list],
                        [([str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(ROOT / "tools" / script)], marker, work / f"optional-{Path(script).stem}.log", ROOT) for script, marker in expected])

    def test_optional_exact_output_parity_requires_every_successful_row(self):
        def result(hashes, passed=True):
            return {"passed": passed, "cases": [{"log_sha256": value} for value in hashes]}
        serial = result(["a", "b"])
        self.assertTrue(paired_log_hashes_match({"serial": serial, "parallel": result(["a", "b"])}))
        for parallel in (result(["a", "c"]), result(["b", "a"]), result(["a"]), result(["a", "b"], False)):
            self.assertFalse(paired_log_hashes_match({"serial": serial, "parallel": parallel}))


    def test_optional_orbital_live_proof_exact_boundaries_and_negative_cases(self):
        def row(kind, standalone, seed):
            r = dict.fromkeys(LIVE_KEYS[kind], 0)
            r.update(alive=True, banked=True, complete=True, movement=True,
                     diagnostic=False, primary="pulse_cannon", initial_tier=3,
                     wave=10, ledger=20, resolved_q=358, save_retry_exercised=standalone,
                     selected_paid_probe=False, paid_rank=0, paid_secondary=0,
                     recovery_base=2500, salvage="warden_missile_rack",
                     carriers=["plasma_spreader", "engine_accelerator", "reflection_lens"],
                     finish_tier=6, peak_tier=7, offered=4, collected=3,
                     seconds=90.0, preboss_seconds=80.0, mouse=False, seed_root=f"{seed:032x}")
            if kind == "C26r":
                r.update(initial_tier=6, wave=7, ledger=14, resolved_q=266,
                         save_retry=True, carrier=True, salvage="induction_coil",
                         paid=True, paid_rank=5, secondary_rank=5, utility_rank=5,
                         clear_corridors=5, safe_crossings=5, crossings=5,
                         rail_contacts=0, pace="combined", preserve_coil=False,
                         slow_carrier=False, profile="colony_c26r_carryover_candidate_v1")
            return {k: v for k, v in r.items() if k in LIVE_KEYS[kind]}

        def write_cases(work, mutate=None):
            seed = 0
            samples = []
            for index in range(2):
                order = ["serial", "parallel"] if index == 0 else ["parallel", "serial"]
                sample = {"index": index, "order": order}
                for variant in order:
                    cases = []
                    for case_index, (count, start, kinds, decision) in enumerate(LIVE_LAYOUTS):
                        script, marker = BENCHMARK_PAIRS["orbital-colony-qualification"][case_index]
                        name = f"{index}-{variant}-{Path(script).stem}.log"
                        lines = [f"fixed {i}" for i in range(start)]
                        for kind in kinds:
                            seed += 1
                            lines.append(f"{kind} trace " + json.dumps(row(kind, case_index == 0, seed)))
                        lines += [f'{decision} decision {{"public_hold":true}}', marker[1:-1]]
                        if mutate and index == 1 and variant == "serial" and case_index == 0:
                            mutate(lines, start)
                        raw = ("\r\n".join(lines) + "\r\n").encode()
                        (work / name).write_bytes(raw)
                        cases.append({"log": name, "passed": True, "returncode": 0,
                                      "log_sha256": hashlib.sha256(raw).hexdigest()})
                    sample[variant] = {"passed": True, "cases": cases}
                samples.append(sample)
            return samples

        def change_live(lines, start, key, value):
            prefix, payload = lines[start].split(" trace ", 1)
            data = json.loads(payload)
            data[key] = value
            lines[start] = prefix + " trace " + json.dumps(data)

        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            samples = write_cases(work)
            proof = verify_orbital_live_parity(samples, work)
            self.assertTrue(proof["passed"])
            self.assertEqual(proof["distinct_live_roots"], 12)
            self.assertEqual(len(proof["live_rows"]), 12)
            self.assertEqual(len(proof["deterministic_prefix_sha256"]), 2)
            self.assertEqual(len(proof["aggregate_marker_sha256"]), 2)
            self.assertFalse(paired_log_hashes_match(samples[0]))
            # A required pair validates its own independent live rows, never
            # claims comparison with a second execution.
            def required_batch():
                result = {"passed": True, "cases": []}
                for case in samples[0]["serial"]["cases"]:
                    name = case["log"].replace("0-serial-", "required-", 1)
                    raw = (work / case["log"]).read_bytes()
                    (work / name).write_bytes(raw)
                    result["cases"].append({**case, "log": name})
                return result
            result = required_batch()
            self.assertEqual(verify_required_orbital_live(result, work)["distinct_live_roots"], 3)
            for mutate in (
                lambda l, i: l.insert(i, "unexpected retry"),
                lambda l, i: l.__setitem__(i, "unexpected row"),
                lambda l, i: l.__setitem__(-2, 'C25r decision {"public_hold":false}'),
                lambda l, i: l.__setitem__(-1, l[-1].replace("failures=0", "failures=1")),
                lambda l, i: change_live(l, i, "banked", False),
                lambda l, i: change_live(l, i, "save_retry_exercised", False),
                lambda l, i: change_live(l, i, "seed_root", f"{2:032x}"),
                lambda l, i: change_live(l, i, "unrecognized_field", 1),
                lambda l, i: change_live(l, i, "complete", 1),
                lambda l, i: change_live(l, i, "collected", 999),
            ):
                result = required_batch()
                case = result["cases"][0]
                path = work / case["log"]
                lines = path.read_text().splitlines()
                mutate(lines, LIVE_LAYOUTS[0][1])
                raw = ("\r\n".join(lines) + "\r\n").encode()
                path.write_bytes(raw)
                case["log_sha256"] = hashlib.sha256(raw).hexdigest()
                with self.subTest(required_mutation=mutate), self.assertRaises(ValueError):
                    verify_required_orbital_live(result, work)
            result = required_batch()
            (work / result["cases"][0]["log"]).write_bytes(b"corrupt")
            with self.assertRaises(ValueError):
                verify_required_orbital_live(result, work)
            result = required_batch()
            result["cases"].pop()
            with self.assertRaises(ValueError):
                verify_required_orbital_live(result, work)
            for mutate in (
                lambda l, i: l.__setitem__(3, "changed deterministic row"),
                lambda l, i: l.insert(i, "unexpected retry"),
                lambda l, i: l.__setitem__(i, "unexpected row"),
                lambda l, i: l.__setitem__(-2, 'C25r decision {"public_hold":true,"changed":1}'),
                lambda l, i: l.__setitem__(-1, l[-1].replace("failures=0", "failures=1")),
                lambda l, i: change_live(l, i, "banked", False),
                lambda l, i: change_live(l, i, "save_retry_exercised", False),
                lambda l, i: change_live(l, i, "seed_root", f"{1:032x}"),
                lambda l, i: change_live(l, i, "unrecognized_field", 1),
                lambda l, i: change_live(l, i, "complete", 1),
                lambda l, i: change_live(l, i, "collected", 999),
            ):
                with self.subTest(mutate=mutate), self.assertRaises(ValueError):
                    verify_orbital_live_parity(write_cases(work, mutate), work)
            samples = write_cases(work)
            name = samples[0]["serial"]["cases"][0]["log"]
            (work / name).write_bytes((work / name).read_bytes() + b"\n")
            with self.assertRaises(ValueError):
                verify_orbital_live_parity(samples, work)
            with self.assertRaises(ValueError):
                verify_orbital_live_parity(samples[:1], work)

    def test_optional_bullet_hive_label_selection(self):
        from ci_label_triggers_check import evaluate, group_value, unwrap
        source = (ROOT / ".github/workflows/rc7-bullet-normal-hive-benchmark.yml").read_text()
        condition, = re.findall(r"^    if: (.+)$", source, re.M)
        group, = re.findall(r"^  group: (.+)$", source, re.M)
        label = "rc7-headless-bullet-normal-hive"
        for labels, event, own, added in itertools.product(
            [[], [label], ["rc7-headless-pair-benchmark"], [label, "rc7-headless-pair-benchmark"]],
            ["labeled", "synchronize", "reopened", "workflow_dispatch"], [False, True], [label, "other"],
        ):
            dispatch = event == "workflow_dispatch"
            context = {"github.event_name": "workflow_dispatch" if dispatch else "pull_request",
                "github.event.action": None if dispatch else event,
                "github.event.label.name": added if event == "labeled" else None,
                "github.event.pull_request.labels.*.name": None if dispatch else labels,
                "github.event.pull_request.head.repo.full_name": None if dispatch else ("mmilja/project-starfall" if own else "fork/project-starfall"),
                "github.event.pull_request.number": None if dispatch else 573,
                "github.repository": "mmilja/project-starfall", "github.ref": "refs/heads/cycle8", "github.run_id": 9865,
            }
            valid = dispatch or (own and label in labels and (event != "labeled" or added == label))
            self.assertEqual(bool(evaluate(unwrap(condition), context)), valid)
            self.assertEqual(group_value(group, context), "rc7-bullet-normal-hive-" +
                             ((context["github.ref"] if dispatch else "573") if valid else "ignored-9865"))

    def test_optional_orbital_colony_label_selection(self):
        from ci_label_triggers_check import evaluate, group_value, unwrap
        source = (ROOT / ".github/workflows/rc7-orbital-colony-qualification-benchmark.yml").read_text()
        condition, = re.findall(r"^    if: (.+)$", source, re.M)
        group, = re.findall(r"^  group: (.+)$", source, re.M)
        label = "rc7-headless-orbital-colony"
        for labels, event, own, added in itertools.product(
            [[], [label], ["rc7-headless-pair-benchmark"], [label, "rc7-headless-pair-benchmark"]],
            ["labeled", "synchronize", "reopened", "workflow_dispatch"], [False, True], [label, "other"],
        ):
            dispatch = event == "workflow_dispatch"
            context = {"github.event_name": "workflow_dispatch" if dispatch else "pull_request",
                "github.event.action": None if dispatch else event,
                "github.event.label.name": added if event == "labeled" else None,
                "github.event.pull_request.labels.*.name": None if dispatch else labels,
                "github.event.pull_request.head.repo.full_name": None if dispatch else ("mmilja/project-starfall" if own else "fork/project-starfall"),
                "github.event.pull_request.number": None if dispatch else 573,
                "github.repository": "mmilja/project-starfall", "github.ref": "refs/heads/cycle8", "github.run_id": 9865,
            }
            valid = dispatch or (own and label in labels and (event != "labeled" or added == label))
            self.assertEqual(bool(evaluate(unwrap(condition), context)), valid)
            self.assertEqual(group_value(group, context), "rc7-orbital-colony-qualification-" +
                             ((context["github.ref"] if dispatch else "573") if valid else "ignored-9865"))

    def test_optional_label_selection(self):
        from ci_label_triggers_check import evaluate, group_value, unwrap
        source = (ROOT / ".github/workflows/rc7-headless-pair-benchmark.yml").read_text()
        condition, = re.findall(r"^    if: (.+)$", source, re.M)
        group, = re.findall(r"^  group: (.+)$", source, re.M)
        matrix, = re.findall(r"^        pair: (.+)$", source, re.M)
        expression = unwrap(matrix)
        self.assertTrue(expression.startswith("fromJSON(") and expression.endswith(")"))
        original, paced = "rc7-headless-pair-benchmark", "rc7-headless-paced-expert"
        for labels, event, own, added, manual in itertools.product(
            [[], [original], [paced], [original, paced]], ["labeled", "synchronize", "reopened", "workflow_dispatch"], [False, True],
            [original, paced, "other"], ["original", "paced-expert"],
        ):
            dispatch = event=="workflow_dispatch"
            context = {"github.event_name":"workflow_dispatch" if dispatch else "pull_request",
                "github.event.action":None if dispatch else event,
                "github.event.label.name":added if event=="labeled" else None,
                "github.event.pull_request.labels.*.name":None if dispatch else labels,
                "github.event.pull_request.head.repo.full_name":None if dispatch else ("mmilja/project-starfall" if own else "fork/project-starfall"),
                "github.event.pull_request.number":None if dispatch else 516,
                "github.repository":"mmilja/project-starfall", "github.ref":"refs/heads/cycle5", "github.run_id":9865,
            }
            valid = dispatch or (own and ((original in labels and (event!="labeled" or added==original)) or (paced in labels and (event!="labeled" or added==paced))))
            self.assertEqual(bool(evaluate(unwrap(condition),context)), valid)
            key=group_value(group,context)
            self.assertEqual(key,"rc7-headless-pair-"+(context["github.ref"] if dispatch else "516") if valid else "rc7-headless-pair-ignored-9865")
            if valid:
                actual = json.loads(evaluate(expression[len("fromJSON("):-1].replace("inputs.pair_set",repr(manual)),context))
                expected = (["paced-expert"] if manual=="paced-expert" else ["hive","lab"]) if dispatch else (["paced-expert"] if event=="labeled" and added==paced else ["hive","lab"] if event=="labeled" else (["hive","lab"] if original in labels else []) + (["paced-expert"] if paced in labels else []))
                self.assertEqual(actual,expected)

    def test_exact_gate_markers(self):
        good = ('S13b2 actual Hive return clears=2 failures=0',
                'S13c actual Hive demo clears=2 collected=1 banked=1 failures=0',
                'L02 encounter actual clears=24 visible=11 bolt_peak_sum=9 failures=0',
                'L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=0',
                'R38 paced full Expert Bullet actual pairs=12 min=160.117 max_delta=0.092 entry=6 pressure_hits=1 failures=0',
                'S16 actual Expert strategic clears=6 defense_cycles=2 lateral_routes=6 failures=0',
                'R34 full Bullet actual pairs=12 min=136.783 max_delta=0.096 entry=6 pressure_hits=1 failures=0',
                'S13a actual Hive strategic clears=2 failures=0',
                'C25r Orbital qualification rows=64 paid_fits=2 failures=0',
                'C26r Colony qualification rows=44 slow=8 alternate=2 failures=0')
        markers = [m for pair in PAIRS.values() for _, m in pair]
        self.assertEqual(len(markers),len(good))
        for marker, line in zip(markers, good):
            self.assertTrue(verify(0, line + '\nERROR: 2 resources still in use at exit\n', marker))
            self.assertFalse(verify(1, line, marker))
            self.assertFalse(verify(0, line + '\nSCRIPT ERROR: bad\n', marker))
            self.assertFalse(verify(0, line + '\nERROR: real failure\n', marker))
            self.assertFalse(verify(0, line.replace('failures=0', 'failures=1'), marker))

    def test_real_synthetic_pair_and_isolated_environment(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            argv = [sys.executable, '-c', "import os;print(os.environ['APPDATA']);print('READY')"]
            actions = [lambda i=i: run_command(argv, '^READY$', work / f'{i}.log', work) for i in range(2)]
            for workers in (1, 2):
                result = run_batch(actions, workers)
                self.assertTrue(result['passed'])
                self.assertEqual(len(result['cases']), 2)
                self.assertNotEqual((work / '0.log').read_text().splitlines()[0], (work / '1.log').read_text().splitlines()[0])
                self.assertGreater(result['wall_seconds'], 0)

    def test_real_failing_process_does_not_cancel_other(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            failed = [sys.executable, '-c', "print('READY');raise SystemExit(4)"]
            good = [sys.executable, '-c', "print('READY')"]
            actions = [lambda: run_command(failed, '^READY$', work / 'fail.log', work),
                       lambda: run_command(good, '^READY$', work / 'good.log', work)]
            for workers in (1, 2):
                result = run_batch(actions, workers)
                self.assertFalse(result['passed'])
                self.assertEqual([x['passed'] for x in result['cases']], [False, True])
                self.assertEqual(result['cases'][0]['returncode'], 4)
                self.assertTrue((work / 'good.log').exists())


class RequiredHeadlessPairTest(unittest.TestCase):
    def test_required_bullet_normal_job_preserves_private_source_gate(self):
        source = (ROOT / ".github/workflows/windows-full-playtest.yml").read_text()
        job, = re.findall(r"^  windows-bullet-normal:\n(.*?)(?=^  [\w-]+:)", source, re.M | re.S)
        self.assertEqual(job.count('--pair bullet-normal-hive'), 1)
        self.assertIn('tools/run_rc7_headless_pair_gate.py --godot "$env:GODOT_EDITOR"', job)
        self.assertIn('--expected-head "$env:HEAD_SHA"', job)
        self.assertIn('Verify private Core RC source editor entry and ordinary save isolation', job)
        self.assertIn('--verify --verify-phase source', job)
        self.assertIn('^CI private deterministic verification source passed$', job)
        self.assertIn('^R01 source editor entry and ordinary save isolation passed$', job)
        self.assertLess(job.index('--pair bullet-normal-hive'), job.index('--verify --verify-phase source'))
        self.assertNotIn('continue-on-error', job)
        self.assertNotIn('timeout-minutes', job)

    def test_exact_argv_marker_mapping(self):
        expected = {
            "hive": [("s13b2_hive_return_campaign_smoke.gd", "^S13b2 actual Hive return clears=2 failures=0$"), ("s13c_hive_equipment_demo_smoke.gd", "^S13c actual Hive demo clears=2 collected=1 banked=1 failures=0$")],
            "lab": [("l02_encounter_lab_smoke.gd", "^L02 encounter actual clears=24 visible=[1-9][0-9]* bolt_peak_sum=[1-9][0-9]* failures=0$"), ("l39_calibrated_lab_smoke.gd", "^L39 calibrated menu full=1 isolated=1 repeat=1 no_bank=1 failures=0$")],
            "paced-expert": [("r38_expert_pacing_smoke.gd", "^R38 paced full Expert Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"), ("s16_expert_strategy_campaign_smoke.gd", "^S16 actual Expert strategic clears=6 defense_cycles=2 lateral_routes=6 failures=0$")],
            "bullet-normal-hive": [("r34_bullet_campaign_smoke.gd", "^R34 full Bullet actual pairs=12 min=[0-9.]+ max_delta=[0-9.]+ entry=6 pressure_hits=[0-9]+ failures=0$"), ("s13a_hive_strategy_campaign_smoke.gd", "^S13a actual Hive strategic clears=2 failures=0$")],
            "orbital-colony-qualification": [("c25r_orbital_qualification_smoke.gd", "^C25r Orbital qualification rows=64 paid_fits=2 failures=0$"), ("c26r_colony_qualification_smoke.gd", "^C26r Colony qualification rows=44 slow=8 alternate=2 failures=0$")],
        }
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            godot = work / "godot-console.exe"
            for pair, entries in expected.items():
                with patch("benchmark_rc7_headless_pairs.run_command") as run:
                    run.return_value = {"passed": True}
                    result = run_batch(case_actions(godot, pair, work, "required"), 2)
                    self.assertTrue(result["passed"])
                    self.assertCountEqual([c.args for c in run.call_args_list],
                        [([str(godot.resolve()), "--headless", "--path", "game", "--fixed-fps", "60", "--script", str(ROOT / "tools" / script)] + ([] if pair in NO_SCENE_PAIRS else ["res://rc/private_core_entry.tscn"]), marker, work / f"required-{Path(script).stem}.log", ROOT) for script, marker in entries])

    def test_required_pair_both_execute_and_emit_logs_on_failure(self):
        with tempfile.TemporaryDirectory() as work:
            work = Path(work)
            out = work / "out"
            def synthetic(godot, pair, output, prefix):
                return [lambda code=code: run_command([sys.executable, "-c", f"print('READY');raise SystemExit({code})"], "^READY$", output / f"{prefix}-{code}.log", work) for code in (4, 0)]
            with patch("builtins.print") as printed:
                result = run_required_pair(Path(sys.executable), "hive", out, actions=synthetic)
            self.assertFalse(result["passed"])
            self.assertEqual([x["passed"] for x in result["cases"]], [False, True])
            self.assertEqual({p.name for p in out.glob("*.log")}, {"required-4.log", "required-0.log"})
            self.assertTrue(any("required-4.log" in str(c.args) for c in printed.call_args_list))
            self.assertTrue(any("required-0.log" in str(c.args) for c in printed.call_args_list))
            with self.assertRaises(RuntimeError):
                require_passed(result)

    def test_required_pair_both_pass(self):
        for pair in PAIRS:
            with tempfile.TemporaryDirectory() as work:
                work = Path(work)
                def synthetic(godot, pair, output, prefix):
                    return [lambda i=i: run_command([sys.executable, "-c", "print('READY')"], "^READY$", output / f"{prefix}-{i}.log", work) for i in range(2)]
                result = run_required_pair(Path(sys.executable), pair, work / "out", actions=synthetic)
                self.assertTrue(result["passed"])
                self.assertEqual(len(result["cases"]), 2)
                require_passed(result)


if __name__ == '__main__':
    unittest.main()

import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import benchmark_rc7_expert_early_pair as bench


def encoded(name, kind, row):
    return f"{name} {kind} ".encode() + json.dumps(row, sort_keys=True).encode() + b"\n"


def normal_row(idx, root):
    name = f"C{25 + idx}r"
    row = dict.fromkeys(bench.TRACE_KEYS[name])
    tier, ledger, source_q, salvage = bench.LIVE_FACTS[idx]
    row.update(alive=True, banked=True, complete=True, diagnostic=False,
               primary="pulse_cannon", mouse=idx != 0, ledger=ledger,
               resolved_q=source_q, salvage="warden_plasma_cannon" if idx == 0 else salvage,
               seed_root=root, finish_tier=tier, peak_tier=tier, offered=1, collected=1,
               contacts=0, seconds=100.0, preboss_seconds=90.0)
    row["initial_tier" if idx <= 2 else "tier"] = tier
    row["save_retry_exercised" if idx == 0 else "save_retry"] = False
    return encoded(name, "trace", row)


def create_trials(output):
    next_id = 100
    samples = []
    for trial, order in enumerate((("serial", "parallel"), ("parallel", "serial"))):
        sample = {"index": trial, "order": list(order)}
        for arm in order:
            rows = []
            for idx, (script, marker, counts) in enumerate(bench.CASES):
                name = f"{trial}-{arm}-{Path(script).stem}.log"
                raw = b"Godot Engine v4.7.2.stable.official.ed1daf0bf\n\n"
                roots = [f"{i:032x}" for i in range(next_id, next_id + 6)]
                next_id += 6
                raw += b"".join(normal_row(j, root) for j, root in enumerate(roots))
                for kind, count in counts.items():
                    stage_rows = [{"seed_root": "0" * 31 + "1", "accepted": True, "banked": False,
                                   "fixed_metric": i} for i in range(count)]
                    raw += b"".join(encoded(kind, "trace", row) for row in stage_rows)
                raw += encoded(kind, "actual stages", stage_rows)
                raw += marker.strip("^$").encode() + b"\n"
                (output / name).write_bytes(raw)
                rows.append({"log": name, "log_sha256": hashlib.sha256(raw).hexdigest(),
                             "passed": True, "returncode": 0})
            sample[arm] = {"passed": True, "cases": rows}
        samples.append(sample)
    return samples


class ExpertEarlyBenchmarkTests(unittest.TestCase):
    def test_exact_arguments_and_unchanged_gate(self):
        with tempfile.TemporaryDirectory() as temp:
            path = (Path(temp) / "Godot editor.exe").resolve()
            path.touch()
            self.assertTrue(path.is_absolute() and path.is_file())
            for script, marker, _ in bench.CASES:
                argv = bench.command(path, script)
                self.assertEqual(argv[:7], [str(path), "--headless", "--path", "game",
                                            "--fixed-fps", "60", "--script"])
                self.assertEqual(Path(argv[7]).name, script)
                self.assertEqual(argv[8:], [])
                source = (bench.ROOT / ".github/workflows/windows-full-playtest.yml").read_text()
                from ci_fast_checks import required_expert_early_registry, read_blocks
                registry = required_expert_early_registry(source, read_blocks(source))
                selected = [cmd for _, scripts, cmd, _ in registry if script in scripts]
                self.assertEqual(len(selected), 1)
                self.assertIn("tools/" + script, selected[0])
                self.assertIn(marker, selected[0])

    def test_counterbalanced_parity_and_corrupt_evidence(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            samples = create_trials(path)
            good = bench.verify_trials(samples, path)
            self.assertEqual(good["distinct_normal_live_roots"], 48)
            self.assertEqual(len(good["fixed_and_aggregate_sha256"]), 2)
            for alter in (
                lambda s: s[0].update(order=["parallel", "serial"]),
                lambda s: s[0]["serial"]["cases"].pop(),
                lambda s: s[0]["serial"]["cases"][0].update(log_sha256="0" * 64),
                lambda s: s[0]["serial"]["cases"][0].update(returncode=1),
            ):
                candidate = copy.deepcopy(samples)
                alter(candidate)
                with self.assertRaises(ValueError):
                    bench.verify_trials(candidate, path)

            def mutate(arm, idx, old, new):
                candidate = copy.deepcopy(samples)
                row = candidate[1][arm]["cases"][idx]
                file = path / row["log"]
                original = file.read_bytes()
                self.assertIn(old, original)
                changed = original.replace(old, new, 1)
                file.write_bytes(changed)
                row["log_sha256"] = hashlib.sha256(changed).hexdigest()
                try:
                    with self.assertRaises(ValueError):
                        bench.verify_trials(candidate, path)
                finally:
                    file.write_bytes(original)

            mutate("serial", 0, b"C25r trace ", b"Unknown trace ")
            mutate("serial", 0, b'"salvage": "warden_plasma_cannon"', b'"salvage": "warden_missile_rack"')
            mutate("serial", 0, b'"resolved_q": 358', b'"resolved_q": 999')
            mutate("serial", 0, b'"fixed_metric": 0', b'"fixed_metric": 999')
            mutate("serial", 1, b'X11 actual stages ', b'Unknown aggregate ')
            mutate("serial", 1, b'"fixed_metric": 0', b'"fixed_metric": NaN')
            mutate("serial", 1, b'"accepted": true', b'"accepted": false')

    def test_required_single_arm(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            batch = create_trials(path)[0]["parallel"]
            for row in batch["cases"]:
                old = path / row["log"]
                row["log"] = row["log"].replace("0-parallel-", "required-")
                old.rename(path / row["log"])
            self.assertEqual(bench.verify_required_arm(batch,path)["distinct_normal_live_roots"],12)
            candidate=copy.deepcopy(batch)
            candidate["cases"][0]["returncode"]=1
            with self.assertRaises(ValueError):
                bench.verify_required_arm(candidate,path)
            row=batch["cases"][0]
            logfile=path/row["log"]
            changed=logfile.read_bytes().replace(b"rows=17 failures=0",b"rows=17 failures=1")
            logfile.write_bytes(changed)
            row["log_sha256"]=hashlib.sha256(changed).hexdigest()
            with self.assertRaises(ValueError):
                bench.verify_required_arm(batch,path)

    def test_required_wrapper_prints_both_logs_when_process_failed(self):
        import contextlib
        import io
        from run_rc7_expert_early_pair_gate import run_required
        with tempfile.TemporaryDirectory() as temp:
            output=Path(temp)/"evidence"
            def failing_runner(actions, workers):
                self.assertEqual(len(actions),2)
                self.assertEqual(workers,2)
                for script,_,_ in bench.CASES:
                    (output/("required-"+Path(script).stem+".log")).write_text(script)
                raise ValueError("fixture failure")
            capture=io.StringIO()
            with contextlib.redirect_stdout(capture), self.assertRaises(ValueError):
                run_required(Path(temp)/"Godot editor.exe",output,failing_runner)
            for script,_,_ in bench.CASES:
                self.assertIn(script,capture.getvalue())

    def test_two_original_commands_execute_in_isolated_logs(self):
        calls = []
        def fake_runner(argv, marker, path, root):
            calls.append((Path(argv[7]).name, marker, path.name))
            return {"passed": True}
        with tempfile.TemporaryDirectory() as temp:
            path = (Path(temp) / "Godot editor.exe").resolve()
            path.touch()
            result = bench.run_batch(bench.actions(path, Path(temp), "parallel", runner=fake_runner), 2)
        self.assertTrue(result["passed"])
        self.assertEqual(len(result["cases"]), 2)
        self.assertEqual(set(calls), {(script, marker, f"parallel-{Path(script).stem}.log")
                                     for script, marker, _ in bench.CASES})


if __name__ == "__main__":
    unittest.main()

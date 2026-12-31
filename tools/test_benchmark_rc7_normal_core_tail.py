import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import benchmark_rc7_normal_core_tail as bench


def encoded(name, kind, row):
    return f"{name} {kind} ".encode() + json.dumps(row, sort_keys=True).encode() + b"\n"


def actual_trace(idx, terminal, root):
    name = f"C{25 + idx}r"
    row = dict.fromkeys(bench.TRACE_KEYS[name])
    tier, ledger, source_q, salvage = bench.LIVE_FACTS[idx]
    row.update(alive=True, banked=True, complete=True, diagnostic=False,
               primary="pulse_cannon", mouse=idx != 0, ledger=ledger,
               resolved_q=source_q, salvage=salvage, seed_root=root,
               finish_tier=tier, peak_tier=tier, offered=1, collected=1,
               contacts=0, seconds=100.0, preboss_seconds=90.0)
    row["initial_tier" if idx <= 2 else "tier"] = tier
    row["save_retry_exercised" if idx == 0 else "save_retry"] = terminal
    return encoded(name, "trace", row)


def witness(roots, origin):
    common = {"mode": "normal", "qualification": "guarded_normal_live_candidate_v1",
              "rule": "CoreV1", "version": 1}
    receipts = [{**common, "entry_profile": route + ":normal_live_candidate_v1",
                 "field": "Classic", "origin_id": origin, "origin_kind": "campaign",
                 "receipt": root, "revision": i, "route": route, "score": None}
                for i, (route, root) in enumerate(zip(bench.ROUTES, roots))]
    return encoded("C30r", "internal witness", {**common, "ordered_receipts": receipts,
                                               "origin_id": origin, "public_eligible": False})


def create_trials(output):
    next_id = 100
    samples = []
    for trial, order in enumerate((("serial", "parallel"), ("parallel", "serial"))):
        sample = {"index": trial, "order": list(order)}
        for arm in order:
            rows = []
            for idx, (script, marker, count) in enumerate(bench.CASES):
                name = f"{trial}-{arm}-{Path(script).stem}.log"
                raw = b"Godot Engine v4.7.2.stable.official.ed1daf0bf\n\n"
                if idx == 4:
                    for m, mode in enumerate(("Normal", "Expert", "Bullet Hell", "Expert Bullet Hell")):
                        for r, route in enumerate(bench.ROUTES):
                            raw += encoded("L10", "recovery", {
                                "actual": ["wave"], "expected": ["wave"], "mode": mode,
                                "route": route, "seed": 19001 + m * 100 + r, "source": "a" * 64,
                                "tokens": ["rc2.new:wave:actor"]})
                else:
                    route = f"C{27 + idx}r"
                    diag = dict.fromkeys(bench.TRACE_KEYS[route])
                    diag["diagnostic"] = True
                    raw += encoded(route, "trace", diag) * count
                    roots = [f"{i:032x}" for i in range(next_id, next_id + idx + 3)]
                    next_id += idx + 3
                    raw += b"".join(actual_trace(j, j == len(roots) - 1, root)
                                    for j, root in enumerate(roots))
                    if idx == 3:
                        raw += witness(roots, f"{next_id:032x}")
                        next_id += 1
                    raw += encoded(route, "decision", {"rows": count, "clears": count, "public_hold": True})
                raw += marker.strip("^$").encode() + b"\n"
                (output / name).write_bytes(raw)
                rows.append({"log": name, "log_sha256": hashlib.sha256(raw).hexdigest(),
                             "passed": True, "returncode": 0})
            sample[arm] = {"passed": True, "cases": rows}
        samples.append(sample)
    return samples


class TailBenchmarkTests(unittest.TestCase):
    def test_exact_arguments_and_unchanged_gate(self):
        # A Windows root-relative path ("/godot") is not fully qualified;
        # command() correctly resolves it to the runner drive. Use a real
        # absolute fixture path, with spaces, on every platform.
        with tempfile.TemporaryDirectory() as temp:
            path = (Path(temp) / "Godot editor.exe").resolve()
            path.touch()
            self.assertTrue(path.is_absolute() and path.is_file())
            for script, marker, _ in bench.CASES:
                argv = bench.command(path, script)
                self.assertEqual(argv[:7], [str(path), "--headless", "--path", "game",
                                            "--fixed-fps", "60", "--script"])
                self.assertEqual(Path(argv[7]).name, script)
                self.assertEqual(argv[8:], ["res://rc/private_core_entry.tscn"] if
                                 script == bench.RECOVERY[0] else [])
                source = (bench.ROOT / ".github/workflows/windows-full-playtest.yml").read_text()
                from ci_fast_checks import required_normal_tail_registry, read_blocks
                registry = required_normal_tail_registry(source, read_blocks(source))
                selected = [cmd for _, scripts, cmd, _ in registry if script in scripts]
                self.assertEqual(len(selected), 1)
                self.assertIn("tools/" + script, selected[0])
                self.assertIn(marker, selected[0])

    def test_counterbalanced_proofs_and_mutations(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            samples = create_trials(path)
            good = bench.verify_trials(samples, path)
            self.assertEqual(good["distinct_live_roots"], 72)
            self.assertEqual(good["distinct_armada_origins"], 4)
            self.assertEqual(len(good["fixed_and_aggregate_sha256"]), 5)

            # Wrong ordering, missing actual case, raw file tampering and
            # wrong exit status must all fail before performance comparison.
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

            # Even a rewritten hash cannot hide changed fixed source proof,
            # missing raw live trace, reused root, changed source facts,
            # manipulated same-origin receipt, or altered L10 token.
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

            mutate("serial", 0, b'"diagnostic": true', b'"diagnostic": false')
            mutate("serial", 0, b'C25r trace ', b'Unknown trace ')
            mutate("serial", 0, b'"resolved_q": 358', b'"resolved_q": 999')
            mutate("serial", 0, b'"rows": 32', b'"rows": 31')
            # Valid deterministic shape but different proof bytes also fails.
            mutate("serial", 0, b'"diagnostic": true', b'"diagnostic": true, "added": 1')
            mutate("serial", 3, b'"public_eligible": false', b'"public_eligible": true')
            mutate("serial", 3, b'"revision": 0', b'"revision": 4')
            mutate("serial", 4, b'"seed": 19001', b'"seed": 19002')

    def test_required_single_arm_proof_and_reject_missing_marker(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            batch = create_trials(path)[0]["parallel"]
            for row in batch["cases"]:
                old = path / row["log"]
                row["log"] = row["log"].replace("0-parallel-", "required-")
                old.rename(path / row["log"])
            proof = bench.verify_required_arm(batch, path)
            self.assertEqual(proof["distinct_live_roots"], 18)
            self.assertEqual(proof["distinct_armada_origins"], 1)
            bad = copy.deepcopy(batch)
            bad["cases"][0]["returncode"] = 1
            with self.assertRaises(ValueError):
                bench.verify_required_arm(bad, path)
            row = batch["cases"][0]
            logfile = path / row["log"]
            raw = logfile.read_bytes().replace(b"rows=32 failures=0", b"rows=32 failures=1")
            logfile.write_bytes(raw)
            row["log_sha256"] = hashlib.sha256(raw).hexdigest()
            with self.assertRaises(ValueError):
                bench.verify_required_arm(batch, path)

    def test_required_wrapper_prints_logs_even_on_failure(self):
        import contextlib
        import io
        from run_rc7_normal_core_tail_gate import run_required
        with tempfile.TemporaryDirectory() as temp:
            output = Path(temp) / "evidence"
            def failing_runner(godot, output, label, parallel):
                self.assertEqual(label, "required")
                self.assertTrue(parallel)
                for script, _, _ in bench.CASES:
                    (output / ("required-" + Path(script).stem + ".log")).write_text(script)
                raise ValueError("fixture failure")
            capture = io.StringIO()
            with contextlib.redirect_stdout(capture), self.assertRaises(ValueError):
                run_required(Path(temp) / "Godot editor.exe", output, failing_runner)
            for script, _, _ in bench.CASES:
                self.assertIn(script, capture.getvalue())

    def test_parallel_runs_every_original_command_in_declared_order(self):
        import threading
        lock = threading.Lock()
        calls = []
        def fake_runner(argv, marker, path, root):
            with lock:
                calls.append((Path(argv[7]).name, marker))
            path.write_bytes(b"test")
            return {"passed": True}
        with tempfile.TemporaryDirectory() as temp:
            result = bench.run_arm(Path("/godot"), Path(temp), "parallel", True, fake_runner)
        self.assertTrue(result["passed"])
        self.assertEqual(len(calls), 5)
        self.assertEqual([script for script, _ in calls if script != bench.RECOVERY[0]],
                         [script for script, _, _ in bench.QUALIFICATIONS])
        self.assertEqual(set(calls), {(script, marker) for script, marker, _ in bench.CASES})


if __name__ == "__main__":
    unittest.main()

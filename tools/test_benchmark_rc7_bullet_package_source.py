import copy
import json
from pathlib import Path
import tempfile
import unittest

import benchmark_rc7_bullet_package_source as bench


IDENTITY = {"commit": "a"*40, "tree": "b"*40, "game_tree": "c"*40, "engine": bench.ENGINE}


def make_arm(out):
    (out / "pair").mkdir(parents=True)
    (out / "source").mkdir()
    cases = []
    for script, marker in bench.PAIRS[bench.PAIR]:
        name = "required-" + Path(script).stem + ".log"
        raw = marker.strip("^$").replace("[0-9.]+", "1.0").replace("[0-9]+", "2").encode() + b"\n"
        (out / "pair" / name).write_bytes(raw)
        cases.append({"log": name, "seconds": 2., "returncode": 0, "passed": True, "log_sha256": bench.sha(raw)})
    pair = {**IDENTITY, "pair": bench.PAIR, "workers": 2, "passed": True, "cases": cases}
    raw = json.dumps(pair)
    (out / "pair/timing.json").write_text(raw)
    (out / "pair.log").write_text("REQUIRED HEADLESS PAIR " + raw + "\nREQUIRED HEADLESS PAIR PASSED " + bench.PAIR + "\n")
    timing = {**IDENTITY, "kind": "private_source", "schema": 1, "pack_only": False,
              "phases": [{"phase": name, "elapsed_ns": 10**9} for name in bench.PHASES],
              "total_elapsed_ns": len(bench.PHASES)*10**9}
    (out / "source/packaging-timing.json").write_text(json.dumps(timing))
    (out / "source.log").write_text("\n".join(bench.MARKERS) +
        "\nCI private deterministic verification source seconds=1.000 failures=0\nPACKAGING TIMING " +
        json.dumps(timing) + "\n")
    return {"wall_seconds": 4., "cases": [{"seconds": 3., "returncode": 0, "sha256": bench.sha((out / (name+".log")).read_bytes())}
                                        for name in ("pair", "source")],
            "pair_hashes": bench.validate_pair(out, IDENTITY), "source_marker_sha256": bench.validate_source(out, IDENTITY)}


class TestBulletPackage(unittest.TestCase):
    def test_exact_existing_command_sequences(self):
        with tempfile.TemporaryDirectory() as task:
            root = Path(task).resolve()
            executable = root / "Godot editor.exe"
            executable.touch()
            pair, source = bench.commands(executable, root, IDENTITY["commit"])
            self.assertEqual(pair[1:], ["tools/run_rc7_headless_pair_gate.py", "--godot", str(executable), "--pair",
                              "bullet-normal-hive", "--output", str(root / "pair"), "--expected-head", IDENTITY["commit"]])
            self.assertEqual(source[1:], ["tools/package_private_rc.py", "--godot", str(executable),
                                "--output-dir", str(root / "source"), "--verify", "--verify-phase", "source"])
            workflow = (bench.ROOT / ".github/workflows/windows-full-playtest.yml").read_text()
            self.assertIn('tools/run_rc7_headless_pair_gate.py --godot "$env:GODOT_EDITOR" --pair bullet-normal-hive', workflow)
            self.assertIn('tools/package_private_rc.py --godot "$env:GODOT_EDITOR" --output-dir "$env:RUNNER_TEMP/private-core-source" --verify --verify-phase source', workflow)

    def test_counterbalanced_proofs_and_mutations(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp)
            rows = []
            for index, order in enumerate((("serial", "parallel"), ("parallel", "serial"))):
                trial = {"index": index, "order": list(order)}
                for arm in order:
                    trial[arm] = make_arm(out / f"{index}-{arm}")
                trial["serial"]["wall_seconds"] = 6.
                rows.append(trial)
            proof = bench.verify_trials(rows, out, IDENTITY)
            self.assertTrue(proof["material_both_arms"])
            for modify in (
                lambda r: r[0]["serial"]["cases"].pop(),
                lambda r: r[0]["serial"]["cases"][0].update(returncode=1),
                lambda r: r[1].update(order=["serial", "parallel"]),
                lambda r: r[1]["parallel"].update(wall_seconds=0.1),
            ):
                candidate = copy.deepcopy(rows)
                modify(candidate)
                with self.assertRaises(ValueError):
                    bench.verify_trials(candidate, out, IDENTITY)
            file = out / "1-parallel/source.log"
            old = file.read_bytes()
            for changed in (
                old.replace(bench.MARKERS[-1].encode(), b"fake source proof"),
                old.replace(b"failures=0", b"failures=1"),
                old.replace(b'"game_tree":', b'"bad_game_tree":', 1),
                old + bench.MARKERS[0].encode() + b"\n",
            ):
                file.write_bytes(changed)
                candidate = copy.deepcopy(rows)
                candidate[1]["parallel"]["cases"][1]["sha256"] = bench.sha(changed)
                with self.assertRaises(ValueError):
                    bench.verify_trials(candidate, out, IDENTITY)
            file.write_bytes(old)
            extra = out / "0-parallel/source/forbidden.zip"
            extra.touch()
            with self.assertRaises(ValueError):
                bench.verify_trials(rows, out, IDENTITY)


if __name__ == "__main__":
    unittest.main()

"""Mocked failure-path checks for the exact import retry policy."""
import contextlib
import io
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch
from staged_import_retry import GodotCommandError, run_staged_import


class ImportRetryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(prefix="starfall-private-rc-")
        self.work = Path(self.tmp.name)
        self.stage = self.work / "game"
        self.stage.mkdir()
        (self.stage / "project.godot").write_text("source")
        self.cache = self.stage / ".godot"
        self.cache.mkdir()
        (self.cache / "old").write_text("generated")
        self.profile = self.work / "profile"
        self.profile.write_text("untouched")

    def tearDown(self):
        self.tmp.cleanup()

    def call(self, invoke, platform="win32", log=None):
        with patch("staged_import_retry.sys.platform", platform), contextlib.redirect_stdout(io.StringIO()):
            return run_staged_import(invoke, self.stage, self.work, log=log)

    def test_signed_and_unsigned_access_violation_retry(self):
        for code in (3221225477, -1073741819):
            self.cache.mkdir(exist_ok=True)
            (self.cache / "old").write_text("generated")
            log = self.work / "import.log"
            log.write_text("first crash")
            calls = []
            def invoke():
                calls.append(1)
                if len(calls) == 1:
                    raise GodotCommandError(code, ["editor"], output="crash")
                self.assertFalse(self.cache.exists())
                self.assertEqual(self.profile.read_text(), "untouched")
                self.assertEqual((self.stage / "project.godot").read_text(), "source")
                log.write_text("second success")
                return 42
            self.assertEqual(self.call(invoke, log=log), 42)
            self.assertEqual(len(calls), 2)
            self.assertEqual((self.work / "import.first-crash.log").read_text(), "first crash")
            self.assertEqual(log.read_text(), "second success")

    def test_success_untouched(self):
        self.assertEqual(self.call(lambda: 7), 7)
        self.assertTrue(self.cache.is_dir())

    def test_other_failure_and_non_windows_propagate(self):
        for code, platform in [(1, "win32"), (3221225477, "linux"), (2, "win32")]:
            calls = []
            def invoke():
                calls.append(1)
                raise subprocess.CalledProcessError(code, ["editor"])
            with self.assertRaises(subprocess.CalledProcessError):
                self.call(invoke, platform)
            self.assertEqual(len(calls), 1)
            self.assertTrue(self.cache.is_dir())

    def test_second_failure_propagates_even_same_code(self):
        calls = []
        def invoke():
            calls.append(1)
            raise subprocess.CalledProcessError(3221225477, ["editor"])
        with self.assertRaises(subprocess.CalledProcessError):
            self.call(invoke)
        self.assertEqual(len(calls), 2)

    def test_reject_checkout_or_wrong_stage(self):
        with self.assertRaises(ValueError):
            run_staged_import(lambda: self.fail("not staged"), self.stage, self.stage)

    def test_refuse_non_directory_cache(self):
        import shutil
        shutil.rmtree(self.cache)
        self.cache.write_text("do not delete")
        def invoke():
            raise subprocess.CalledProcessError(3221225477, ["editor"])
        with self.assertRaises(subprocess.CalledProcessError):
            self.call(invoke)
        self.assertEqual(self.cache.read_text(), "do not delete")


if __name__ == "__main__":
    unittest.main()

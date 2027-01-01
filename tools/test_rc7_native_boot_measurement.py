"""Test observed timing and failure cases with a disposable log writer."""
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch, MagicMock
from rc7_native_boot_measurement import ENTRY_READY, READY, observe_logged_process
from rc7_render_floor_probe import MINIMAL_READY, display_render_sections


class NativeBootObservationTest(unittest.TestCase):
    def run_writer(self, source):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            log = root / "boot.log"
            return observe_logged_process([sys.executable, "-c", source, str(log)], dict(os.environ), root, log)

    def test_live_marker_and_exit_only_marker(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            log = root / "boot.log"
            log.write_text("Engine\nOpenGL API ES 3.0\n" + ENTRY_READY + "\n" + READY, encoding="utf-8")
            with patch("rc7_native_boot_measurement.subprocess.Popen") as popen, patch("rc7_native_boot_measurement.time.sleep"):
                process = MagicMock()
                popen.return_value.__enter__.return_value = process
                process.poll.side_effect = [None, None, 0]
                process.wait.return_value = 0
                result = observe_logged_process(["example"], {}, root, log)
                self.assertTrue(result["ready_observed_while_running"])
                self.assertGreaterEqual(result["ready_observed_ms"], result["first_log_observed_ms"])
                self.assertGreaterEqual(result["exit_observed_ms"], result["ready_observed_ms"])
                process.poll.side_effect = [0]
                result = observe_logged_process(["example"], {}, root, log)
                self.assertFalse(result["ready_observed_while_running"])

    def test_renderer_observation_and_synthetic_identity(self):
        with tempfile.TemporaryDirectory() as work:
            root = Path(work)
            log = root / "boot.log"
            log.write_text("Engine\nswitching to ANGLE\nOpenGL API ES 3.0 ANGLE\n" + MINIMAL_READY, encoding="utf-8")
            with patch("rc7_native_boot_measurement.subprocess.Popen") as popen:
                process = MagicMock()
                popen.return_value.__enter__.return_value = process
                process.poll.side_effect = [0]
                process.wait.return_value = 0
                result = observe_logged_process(["example"], {}, root, log, MINIMAL_READY)
                self.assertEqual(result["renderer_line"], "OpenGL API ES 3.0 ANGLE")
                self.assertTrue(result["angle_fallback"])
                self.assertEqual(result["renderer_observed_ms"], result["ready_observed_ms"])
                process.poll.side_effect = [0]
                with self.assertRaises(RuntimeError):
                    observe_logged_process(["example"], {}, root, log, READY)

    def test_minimal_project_uses_only_exact_display_render_sections(self):
        source = '[application]\nconfig/name="Game"\n[display]\nwindow/test=123\n\n[autoload]\nprivate="never"\n[rendering]\nrenderer/method="gl_compatibility"\n'
        self.assertEqual(display_render_sections(source), '[display]\nwindow/test=123\n\n[rendering]\nrenderer/method="gl_compatibility"\n')
        with self.assertRaises(RuntimeError):
            display_render_sections("[rendering]\nrenderer/test=1\n")

    def test_missing_duplicate_error_and_nonzero_reject(self):
        for contents, code in (("Engine only", 0), (ENTRY_READY, 0), (READY + "\n" + READY, 0), (READY + "\nSCRIPT ERROR: bad", 0), (READY, 1)):
            with self.subTest(contents=contents, code=code), self.assertRaises(RuntimeError):
                self.run_writer(f"import pathlib,sys; pathlib.Path(sys.argv[1]).write_text({contents!r}); sys.exit({code})")


if __name__ == "__main__":
    unittest.main()

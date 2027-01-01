"""Private packaging verification receipt checks; no game or native fixture injection."""
import hashlib
import json
from pathlib import Path
import unittest

from package_private_rc import (
    BOSS_MATRIX_MARKER, DISPLAY_MARKER, FULL_LAB_ENTRY_PREFIX, FULL_MODES_MARKER,
    PRACTICE_MARKER, VERIFICATION_MARKERS, validate_verification_report,
)


class TestPrivateVerificationReceipt(unittest.TestCase):
    def setUp(self):
        # Synthetic receipt for validator behavior only, never gameplay proof.
        self.lines=[m for m in VERIFICATION_MARKERS if m not in (PRACTICE_MARKER,FULL_MODES_MARKER)]
        self.lines.append(PRACTICE_MARKER)
        self.routes=[f'{FULL_LAB_ENTRY_PREFIX}{mode}/{route}' for mode in range(4) for route in range(6)]
        self.lines += self.routes + [BOSS_MATRIX_MARKER,FULL_MODES_MARKER]

    def test_headless_and_native_exact_markers(self):
        validate_verification_report('\n'.join(self.lines), True)
        with self.assertRaises(RuntimeError):
            validate_verification_report('\n'.join(self.lines), False)
        validate_verification_report('\n'.join(self.lines+[DISPLAY_MARKER]), False)

    def test_missing_duplicate_boss_or_wrong_route(self):
        for target in (self.routes[0],BOSS_MATRIX_MARKER,VERIFICATION_MARKERS[0]):
            with self.assertRaises(RuntimeError):
                validate_verification_report('\n'.join(l for l in self.lines if l!=target),True)
            with self.assertRaises(RuntimeError):
                validate_verification_report('\n'.join(self.lines+[target]),True)
        rows=self.lines.copy()
        rows[rows.index(self.routes[5])]=self.routes[4]
        with self.assertRaises(RuntimeError):
            validate_verification_report('\n'.join(rows),True)
        rows=self.lines.copy()
        a,b=rows.index(self.routes[3]),rows.index(self.routes[4])
        rows[a],rows[b]=rows[b],rows[a]
        with self.assertRaises(RuntimeError):
            validate_verification_report('\n'.join(rows),True)

    def test_prefix_suffix_or_aggregate_order_rejected(self):
        marker=VERIFICATION_MARKERS[0]
        for altered in ('not '+marker,marker+' invalid'):
            with self.assertRaises(RuntimeError):
                validate_verification_report('\n'.join(altered if l==marker else l for l in self.lines),True)
        rows=self.lines.copy()
        rows.remove(FULL_MODES_MARKER); rows.insert(0,FULL_MODES_MARKER)
        with self.assertRaises(RuntimeError):
            validate_verification_report('\n'.join(rows),True)

    def test_unexpected_error_and_known_shutdown_warning(self):
        for error in ('ERROR: actual source error','SCRIPT ERROR: bad source',
                      'ERROR: 1 resources still in use at exit (unexpected extra error text)'):
            with self.assertRaises(RuntimeError):
                validate_verification_report('\n'.join(self.lines+[error]),True)
        validate_verification_report('\n'.join(self.lines+
            ['ERROR: 1 resources still in use at exit (run with --verbose for details).']),True)

    def test_exact_actual_source_log_and_receipt(self):
        scope=Path(__file__).resolve().parents[1]/'docs/design/evidence/rc7-measurable-c07-ci'
        raw=(scope/'Private-Core-Actual-Source-Log.txt').read_bytes()
        evidence=json.loads((scope/'Private-Core-Actual-Source-Controls.json').read_text())
        self.assertEqual(hashlib.sha256(raw).hexdigest(),evidence['raw_editor_log_sha256'])
        text=raw.decode('utf-8')
        validate_verification_report(text,True)
        actual=[l for l in text.splitlines() if l.startswith(FULL_LAB_ENTRY_PREFIX)]
        self.assertEqual(len(actual),evidence['actual_full_routes'])
        malformed=text.replace(actual[0]+'\n','',1)
        with self.assertRaises(RuntimeError):
            validate_verification_report(malformed,True)


if __name__=='__main__':unittest.main()

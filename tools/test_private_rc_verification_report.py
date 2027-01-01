"""Private packaging verification receipt checks; no game or native fixture injection."""
import contextlib
import hashlib
import io
import os
import json
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from package_private_rc import (
    BOSS_MATRIX_MARKER, DISPLAY_MARKER, FULL_LAB_ENTRY_PREFIX, FULL_MODES_MARKER,
    PRACTICE_MARKER, VERIFICATION_MARKERS, DIAGNOSTIC_APP_NAME, SENTINEL,
    validate_verification_report, verify_entry,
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

    def test_exact_native_host_audio_failure_still_rejected(self):
        scope=Path(__file__).resolve().parents[1]/'docs/design/evidence/rc7-private-native-audio-fixture'
        raw=(scope/'PR604-Failed-Private-Entry-Log.txt').read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(),
                         '3d2fbbb7ea70c1feadd815deb2c8b5ddd1eaab76338f8ab02e63b59fd19778c2')
        report=raw.decode('utf-8')
        self.assertIn(DISPLAY_MARKER,report.splitlines())
        self.assertEqual([line for line in report.splitlines() if line.startswith(FULL_LAB_ENTRY_PREFIX)],self.routes)
        self.assertIn(BOSS_MATRIX_MARKER,report.splitlines())
        with self.assertRaisesRegex(RuntimeError,'Unexpected private verification source error'):
            validate_verification_report(report,False)

    def test_verifier_audio_backend_is_explicit_without_changing_native_display(self):
        # Command construction only; synthetic profiles are not engine proof.
        for headless,verify_mode in ((False,True),(True,True),(False,False)):
            with self.subTest(headless=headless,verify_mode=verify_mode), tempfile.TemporaryDirectory() as work:
                root=Path(work);profile=root/'private-data';log=root/'entry.log'
                app=profile/('Godot' if os.name=='nt' else 'godot')/'app_userdata'
                ordinary=app/'Project Starfall'/'profile.save';private=app/DIAGNOSTIC_APP_NAME
                report='\n'.join(self.lines+([] if headless else [DISPLAY_MARKER]))
                def simulate(command,**kwargs):
                    # Confirm the existing isolated ordinary profile sentinel before creating private files.
                    self.assertEqual(ordinary.read_bytes(),SENTINEL)
                    self.assertEqual(kwargs['env']['APPDATA'],str(profile))
                    self.assertEqual(kwargs['env']['XDG_DATA_HOME'],str(profile))
                    for relative in ('private_core/settings.save','c16-probe/rc2/human-session.save'):
                        file=private/relative;file.parent.mkdir(parents=True,exist_ok=True);file.write_bytes(b'unit fixture')
                    log.write_text(report,encoding='utf-8')
                    self.assertEqual(command[0],'native-executable')
                    self.assertEqual('--headless' in command,headless)
                    self.assertNotIn('--display-driver',command)
                    self.assertNotIn('--rendering-driver',command)
                    self.assertEqual('--audio-driver' in command,verify_mode)
                    if verify_mode:
                        i=command.index('--audio-driver');self.assertEqual(command[i+1],'Dummy')
                        self.assertEqual(command[-2:],['--','--verify-private-rc'])
                        self.assertIn('--fixed-fps',command)
                        self.assertIsNone(kwargs['timeout'])
                    else:
                        self.assertNotIn('--verify-private-rc',command)
                        self.assertEqual(kwargs['timeout'],600)
                    return SimpleNamespace(stdout=report)
                with patch('package_private_rc.run',side_effect=simulate),contextlib.redirect_stdout(io.StringIO()):
                    result=verify_entry(['native-executable'],profile,log,root,False,verify_mode,headless=headless)
                self.assertEqual(result,report)
                self.assertEqual(ordinary.read_bytes(),SENTINEL)


if __name__=='__main__':unittest.main()

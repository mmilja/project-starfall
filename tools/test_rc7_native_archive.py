"""Final RC7 producer ZIP inventory and copied pack/manifest controls."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
import warnings
import zipfile

from package_rc7_l42_cyclic import (
    REQUIRED_NATIVE_ARCHIVE_MEMBERS, sha, staged_native_archive_inventory,
    verify_final_native_archive, verify_matching_pack_copy,
)


class TestFinalNativeArchive(unittest.TestCase):
    def setUp(self):
        self.work=tempfile.TemporaryDirectory()
        self.root=Path(self.work.name)
        self.stage=self.root/'stage';self.stage.mkdir()
        for name in REQUIRED_NATIVE_ARCHIVE_MEMBERS-{'Build.json'}:
            (self.stage/name).write_bytes(('synthetic '+name).encode())
        self.proof={'pack_sha256':sha(self.stage/'ProjectStarfall.pck'),
                    'exe_sha256':sha(self.stage/'ProjectStarfall.exe'),
                    'native_windows_entry_verified':False}
        (self.stage/'Build.json').write_text(json.dumps(self.proof))
        self.expected=staged_native_archive_inventory(self.stage,self.proof)
        self.archive=self.root/'test-only.zip'

    def tearDown(self):
        self.work.cleanup()

    def write(self,omit=None,replace=None,extra=None,duplicate=False):
        with zipfile.ZipFile(self.archive,'w',zipfile.ZIP_STORED) as z:
            for path in self.stage.iterdir():
                if path.name==omit:continue
                if replace and path.name==replace[0]:z.writestr(path.name,replace[1])
                else:z.write(path,path.name)
            if extra:z.writestr(*extra)
            if duplicate:
                with warnings.catch_warnings():
                    warnings.simplefilter('ignore',UserWarning)
                    z.writestr('Credits.txt',(self.stage/'Credits.txt').read_bytes())

    def test_exact_and_legitimate_additional_staged_member(self):
        (self.stage/'extra-engine-component.dll').write_bytes(b'synthetic optional engine component')
        expected=staged_native_archive_inventory(self.stage,self.proof)
        self.write();verify_final_native_archive(self.archive,expected)
        with zipfile.ZipFile(self.archive) as z:
            self.assertEqual({m.filename:(m.file_size,hashlib.sha256(z.read(m)).hexdigest())
                              for m in z.infolist()},expected)

    def test_missing_duplicate_unexpected_unsafe_member(self):
        for kwargs in ({'omit':'Credits.txt'},{'duplicate':True},{'extra':('untracked.txt',b'x')},
                       {'extra':('../untracked.txt',b'x')}):
            self.write(**kwargs)
            with self.assertRaises(RuntimeError):
                verify_final_native_archive(self.archive,self.expected)
        self.write()
        bad=dict(self.expected);bad['../evil.txt']=(1,'0'*64)
        with self.assertRaises(RuntimeError):
            verify_final_native_archive(self.archive,bad)

    def test_component_manifest_notice_hash(self):
        for name in ('ProjectStarfall.pck','ProjectStarfall.exe','Build.json','Godot-LICENSE.txt'):
            raw=(self.stage/name).read_bytes()
            self.write(replace=(name,bytes([raw[0]^1])+raw[1:]))
            with self.assertRaises(RuntimeError):
                verify_final_native_archive(self.archive,self.expected)

    def test_wrong_staged_build_and_copied_manifest(self):
        verify_matching_pack_copy(self.stage,self.proof)
        changed=dict(self.proof,native_windows_entry_verified=True)
        (self.stage/'Build.json').write_text(json.dumps(changed))
        with self.assertRaises(RuntimeError):
            staged_native_archive_inventory(self.stage,self.proof)
        with self.assertRaises(RuntimeError):
            verify_matching_pack_copy(self.stage,self.proof)
        # Python dict comparison equates False and 0, but canonical JSON
        # proof bytes must preserve their distinct actual types.
        changed=dict(self.proof,native_windows_entry_verified=0)
        (self.stage/'Build.json').write_text(json.dumps(changed))
        with self.assertRaises(RuntimeError):
            staged_native_archive_inventory(self.stage,self.proof)
        with self.assertRaises(RuntimeError):
            verify_matching_pack_copy(self.stage,self.proof)

    def test_changed_copied_pack(self):
        target=self.stage/'ProjectStarfall.pck'
        target.write_bytes(target.read_bytes()+b'x')
        with self.assertRaises(RuntimeError):
            verify_matching_pack_copy(self.stage,self.proof)


if __name__=='__main__':unittest.main()

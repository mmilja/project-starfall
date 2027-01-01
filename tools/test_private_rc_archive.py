"""Private archive inventory and extraction integrity (synthetic controls)."""
import json
from pathlib import Path
import tempfile
import unittest
import warnings
import zipfile

from package_private_rc import (
    PRIVATE_ARCHIVE_MEMBERS, digest, extract_verified_private_archive,
    staged_archive_inventory, verify_copied_private_pack,
)


class TestPrivateArchive(unittest.TestCase):
    def setUp(self):
        self.work=tempfile.TemporaryDirectory()
        self.root=Path(self.work.name)
        self.stage=self.root/'stage';self.stage.mkdir()
        for name in PRIVATE_ARCHIVE_MEMBERS-{'Build.json'}:
            (self.stage/name).write_bytes(('synthetic '+name).encode())
        self.proof={'pack_sha256':digest(self.stage/'ProjectStarfall.pck'),
                    'exe_sha256':digest(self.stage/'ProjectStarfall.exe')}
        (self.stage/'Build.json').write_text(json.dumps(self.proof))
        self.expected=staged_archive_inventory(self.stage,self.proof)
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

    def extracted(self,tag):
        output=self.root/tag;output.mkdir();return output

    def test_exact_and_legitimate_additional_staged_file(self):
        (self.stage/'engine-extra.dll').write_bytes(b'synthetic optional engine component')
        self.expected=staged_archive_inventory(self.stage,self.proof)
        self.write()
        output=self.extracted('actual')
        extract_verified_private_archive(self.archive,output,self.expected)
        self.assertEqual({p.name: (p.stat().st_size,digest(p)) for p in output.iterdir()},self.expected)

    def test_missing_duplicate_unexpected_and_unsafe_members(self):
        for i,kwargs in enumerate([{'omit':'Credits.txt'},{'duplicate':True},
                                  {'extra':('untracked.txt',b'x')},{'extra':('../untracked.txt',b'x')}]):
            self.write(**kwargs)
            with self.assertRaises(RuntimeError):
                extract_verified_private_archive(self.archive,self.extracted(str(i)),self.expected)
        self.write()
        bad=dict(self.expected);bad['../evil.txt']=(1,'0'*64)
        with self.assertRaises(RuntimeError):
            extract_verified_private_archive(self.archive,self.extracted('unsafe'),bad)

    def test_changed_required_hash_and_manifest_and_notice(self):
        for i,name in enumerate(('ProjectStarfall.pck','ProjectStarfall.exe','Build.json','Godot-LICENSE.txt')):
            raw=(self.stage/name).read_bytes()
            self.write(replace=(name,bytes([raw[0]^1])+raw[1:]))
            with self.assertRaises(RuntimeError):
                extract_verified_private_archive(self.archive,self.extracted(str(i)),self.expected)

    def test_nonempty_extract_and_staged_wrong_manifest(self):
        self.write()
        output=self.extracted('existing')
        (output/'old.txt').write_bytes(b'old')
        with self.assertRaises(RuntimeError):
            extract_verified_private_archive(self.archive,output,self.expected)
        (self.stage/'Build.json').write_text(json.dumps({'wrong':True}))
        with self.assertRaises(RuntimeError):
            staged_archive_inventory(self.stage,self.proof)

    def test_copied_pack_hash(self):
        path=self.root/'copy.pck';path.write_bytes((self.stage/'ProjectStarfall.pck').read_bytes())
        verify_copied_private_pack(path,self.proof['pack_sha256'])
        path.write_bytes(path.read_bytes()+b'x')
        with self.assertRaises(RuntimeError):
            verify_copied_private_pack(path,self.proof['pack_sha256'])


if __name__=='__main__':unittest.main()

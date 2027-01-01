"""Synthetic pack mutation integrity; no asset or approval generated."""
import copy
import hashlib
import json
from pathlib import Path
import struct
import tempfile
import unittest
import warnings
import zipfile
from hardening_pck_inventory import pack_directory
from run_rc7_certified_entry_gate import (_damaged_pack, committed_bank_and_generator, damaged_pack,
    INDEX_DIR, ROUTE, read_verified_archive, verified_certificate_inventory)
import rc7_certified_sources_package as cert
from test_rc7_native_boot_measurement import NativeBootObservationTest


def pack(entries):
    payload = bytearray(b"GDPC" + struct.pack("<IIIIIQQ", 4, 4, 7, 2, 2, 40, 0))
    directory = bytearray(struct.pack("<I", len(entries)))
    for path, data in entries.items():
        name = path.encode()
        directory += struct.pack("<I", len(name)) + name + struct.pack("<QQ", len(payload)-40, len(data))
        directory += hashlib.md5(data).digest() + struct.pack("<I", 0)
        payload += data
    struct.pack_into("<Q", payload, 32, len(payload))
    return bytes(payload + directory)


class MutationTest(unittest.TestCase):
    def test_exact_missing_and_corrupt(self):
        a, b = [f"{INDEX_DIR}/{ROUTE}-{n}.cgraph" for n in ("a", "b")]
        original = pack({a: b"one", b: b"two", INDEX_DIR+"/index.json": b"index", "project.binary": b"program"})
        changed = pack_directory(damaged_pack(original, {"normal": ["a", "b"]}))
        self.assertNotIn(a, changed)
        self.assertEqual(changed[a[:-6]+"xgraph"][0], b"one")
        self.assertNotEqual(changed[b][0], b"two")
        self.assertEqual(changed[INDEX_DIR+"/index.json"][0], b"index")
        self.assertEqual(changed["project.binary"][0], b"program")
        with self.assertRaises(ValueError):
            damaged_pack(original, {"normal": ["b", "b"]})
        with self.assertRaises(ValueError):
            damaged_pack(original, {"normal": ["a", "unknown"]})


class ArchiveEvidenceTest(unittest.TestCase):
    def fixture(self):
        bank, bank_sha, valid_bank_sources, generator_sha = committed_bank_and_generator()
        index = dict(commit="1"*40, tree="2"*40, game_tree="3"*40, engine="4.7.2.stable.official.ed1daf0bf",
                     schema=cert.SCHEMA, codec=cert.CODEC_VERSION, pressure_revision=cert.PRESSURE_REVISION,
                     features=cert.FEATURES, bank_sha256=bank_sha,
                     bank_source_sha256=sorted(valid_bank_sources)[0], generator_sha256=generator_sha,
                     base_pack_sha256="4"*64, entries=[])
        payloads = {"project.binary": b"synthetic settings", "test/source.gdc": b"synthetic program"}
        for (route, director, root), value in sorted(bank.items()):
            mode = cert.MODES[director][0]
            filename = f"{route}-{root}.cgraph"
            payload = ("SYNTHETIC TEST ONLY " + filename).encode()
            row = dict.fromkeys(cert.ROW_KEYS, "a"*64)
            row.update(route=route, director=director, root=root, mode=mode,
                       recipe="r38_expert" if mode in ("expert", "expert_bullet") else cert.ROUTES[route],
                       enemy=str(cert.derive_seed(root, director, "attack")),
                       loot=str(cert.derive_seed(root, director, "recovery")), file=filename,
                       codec=cert.CODEC_VERSION, bytes=len(payload), sha256=cert.sha_bytes(payload),
                       source_signature=value["source_signature"], total_q=value["total_q"],
                       density_signature="a"*64 if "bullet" in mode else "",
                       density_receipts="a"*64 if "bullet" in mode else "", alias_witnesses=100, external_witnesses=2)
            index["entries"].append(row)
            payloads[f"{INDEX_DIR}/{filename}"] = payload
        receipt = {k:index[k] for k in ("game_tree", "engine", "schema", "codec", "pressure_revision", "features",
                   "bank_sha256", "bank_source_sha256", "generator_sha256", "base_pack_sha256")}
        receipt.update(source_commit=index["commit"], source_tree=index["tree"], roots=48, verified_payloads=49,
                       graph_bytes=sum(r["bytes"] for r in index["entries"]), base_program_payloads_verified=1,
                       expected_changed_payloads=["project.binary"], actual_export_binding_verified=True,
                       actual_native_entry_roots_verified=sorted(k[2] for k in bank if k[:2] == ("orbital_defense", "normal_campaign_contract_v1")))
        proof = {k:index[k] for k in ("commit", "tree", "game_tree", "engine", "pressure_revision")}
        proof["certified_sources"] = receipt
        return proof, index, payloads, (bank, bank_sha, valid_bank_sources, generator_sha)

    def materials(self, proof, index, payloads, encoded=None):
        proof = copy.deepcopy(proof)
        encoded = cert.canonical_json(index) if encoded is None else encoded
        data = pack({**payloads, INDEX_DIR+"/index.json": encoded})
        proof["pack_sha256"] = cert.sha_bytes(data)
        proof["certified_sources"].update(final_pack_sha256=proof["pack_sha256"],
            index_sha256=cert.sha_bytes(encoded), index_bytes=len(encoded))
        return data, proof

    def test_exact_inventory_and_reused_mutation(self):
        proof, index, payloads, authority = self.fixture()
        data, proof = self.materials(proof, index, payloads)
        entries = verified_certificate_inventory(data, proof, *authority)
        pairs = {mode: [k[2] for k in authority[0] if k[:2] == (ROUTE, director)]
                 for director, (mode, _) in cert.MODES.items()}
        self.assertEqual(len(entries),51)
        self.assertEqual(_damaged_pack(data,pairs,entries), damaged_pack(data,pairs))
        # Both legitimate newline representations of the exact committed bank.
        for source_sha in authority[2]:
            modified = copy.deepcopy(index); modified["bank_source_sha256"] = source_sha
            bound = copy.deepcopy(proof); bound["certified_sources"]["bank_source_sha256"] = source_sha
            data2, bound = self.materials(bound, modified, payloads)
            self.assertEqual(len(verified_certificate_inventory(data2,bound,*authority)),51)

    def test_fail_closed_inventory_mutations(self):
        proof,index,payloads,authority = self.fixture()
        victim = next(name for name in payloads if name.startswith(INDEX_DIR+"/dead_colony-"))
        missing = dict(payloads); missing.pop(victim)
        corrupt = dict(payloads); corrupt[victim] = b"!" + corrupt[victim][1:]
        for files in (missing,corrupt,{**payloads,INDEX_DIR+"/stale.cgraph":b"stale"}):
            data, bound = self.materials(proof,index,files)
            with self.assertRaises(ValueError): verified_certificate_inventory(data,bound,*authority)
        rejected = []
        for field,bad in {"source_commit":"f"*40,"source_tree":"f"*40,"generator_sha256":"f"*64,
                          "bank_source_sha256":"f"*64,"actual_native_entry_roots_verified":["1"*32,"2"*32],
                          "base_program_payloads_verified":2,"graph_bytes":1,"verified_payloads":48,
                          "actual_export_binding_verified":"true"}.items():
            changed = copy.deepcopy(proof); changed["certified_sources"][field]=bad
            rejected.append((changed,index,None))
        for field,bad in {"source_signature":"f"*64,"total_q":1,"enemy":1,"file":"../other.cgraph"}.items():
            changed = copy.deepcopy(index);changed["entries"][0][field]=bad
            rejected.append((proof,changed,None))
        changed = copy.deepcopy(index);changed["entries"][0]=changed["entries"][1]
        rejected.append((proof,changed,None))
        altered = copy.deepcopy(index);altered["commit"]="f"*40
        rejected.append((proof,altered,None))
        rejected.append((proof,index,json.dumps(index).encode()))
        rejected.append((proof,index,b'{"schema":1,"schema":1}'))
        for modified, manifest, encoded in rejected:
            data, bound = self.materials(modified,manifest,payloads,encoded)
            with self.assertRaises(ValueError): verified_certificate_inventory(data,bound,*authority)

    def test_archive_independently_verified_bytes(self):
        proof, index, payloads, _ = self.fixture()
        data, proof = self.materials(proof,index,payloads)
        exe = b"SYNTHETIC TEST ONLY executable placeholder"
        proof.update(exe_sha256=cert.sha_bytes(exe), native_windows_entry_verified=True, isolated_export_entry_verified=True)
        identity = {k:proof[k] for k in ("commit","tree","game_tree")}
        with tempfile.TemporaryDirectory() as work:
            archive = Path(work)/"test.zip"
            def write(proof, duplicate=False):
                with zipfile.ZipFile(archive,"w",zipfile.ZIP_DEFLATED) as z:
                    z.writestr("Build.json",json.dumps(proof));z.writestr("ProjectStarfall.pck",data);z.writestr("ProjectStarfall.exe",exe)
                    if duplicate:
                        with warnings.catch_warnings():
                            warnings.simplefilter("ignore",UserWarning);z.writestr("Build.json",json.dumps(proof))
            write(proof)
            self.assertEqual(read_verified_archive(archive,identity),(proof,data,exe))
            with self.assertRaises(ValueError):read_verified_archive(archive,{**identity,"commit":"9"*40})
            write(proof,duplicate=True)
            with self.assertRaises(ValueError):read_verified_archive(archive,identity)
            for field,bad in (("native_windows_entry_verified",1),("exe_sha256","0"*64),("pack_sha256","0"*64)):
                write({**proof,field:bad})
                with self.assertRaises(ValueError):read_verified_archive(archive,identity)
            # CRC validation must still cover every required and unrelated
            # archive member, even though decompression is now single-pass.
            for name in ("ProjectStarfall.pck", "ProjectStarfall.exe", "Readme.txt"):
                with zipfile.ZipFile(archive,"w",zipfile.ZIP_STORED) as z:
                    z.writestr("Build.json",json.dumps(proof));z.writestr("ProjectStarfall.pck",data)
                    z.writestr("ProjectStarfall.exe",exe);z.writestr("Readme.txt",b"SYNTHETIC READ ME")
                with zipfile.ZipFile(archive) as z:
                    offset=z.getinfo(name).header_offset
                contents=bytearray(archive.read_bytes());name_len,extra_len=struct.unpack_from("<HH",contents,offset+26)
                contents[offset+30+name_len+extra_len]^=1;archive.write_bytes(contents)
                with zipfile.ZipFile(archive) as z:self.assertEqual(z.testzip(),name)
                with self.assertRaises(zipfile.BadZipFile):read_verified_archive(archive,identity)


if __name__ == "__main__":
    unittest.main()

"""Synthetic pack mutation integrity; no asset or approval generated."""
import hashlib
import struct
import unittest
from hardening_pck_inventory import pack_directory
from run_rc7_certified_entry_gate import damaged_pack, INDEX_DIR, ROUTE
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


if __name__ == "__main__":
    unittest.main()

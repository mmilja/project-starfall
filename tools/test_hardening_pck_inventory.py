"""Synthetic byte controls mirroring the actual archived PCK mutations."""
from pathlib import Path
import unittest

from hardening_pck_inventory import pack_directory
from rc7_measured_c12_pack_inventory_replay import control_bytes, reassemble, rows
from test_rc7_certified_entry_gate import pack


class PackDirectoryIntegrityTest(unittest.TestCase):
    def setUp(self):
        self.data = pack({"game/a": b"one"*10, "game/b": b"two"*10, "game/empty": b"",
                          "game/c": b"three"*10, ".godot/asset.remap": b"resource metadata"})

    def test_exact_payload_and_empty_file_retained(self):
        records = pack_directory(self.data)
        self.assertEqual(len(records), 5)
        self.assertEqual(records["game/empty"][0], b"")
        self.assertEqual(records["game/a"][0], b"one"*10)
        self.assertEqual(records[".godot/asset.remap"][0], b"resource metadata")

    def test_all_detached_name_and_range_controls_rejected(self):
        controls = list(control_bytes(self.data))
        self.assertEqual(len(controls), 11)
        for name, data in controls:
            with self.subTest(control=name), self.assertRaises(ValueError):
                pack_directory(data)

    def test_existing_hash_and_truncation_checks_remain(self):
        corrupt = bytearray(self.data)
        corrupt[40] ^= 1
        for bad in (bytes(corrupt), self.data[:20], self.data[:-2]):
            with self.assertRaises(ValueError):
                pack_directory(bad)

    def test_duplicate_exact_name_remains_rejected(self):
        _, _, records = rows(self.data)
        records[1][0] = records[0][0]
        with self.assertRaises(ValueError):
            pack_directory(reassemble(self.data, records))


if __name__ == "__main__":
    unittest.main()

"""Packaging invariants only. Synthetic payloads are never admitted by Godot."""
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import rc7_certified_sources_package as cert

ROOT = Path(__file__).resolve().parents[1]
SIG = "a" * 64


class CertificatePackagingTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.work = Path(self.temp.name)
        self.bank, self.bank_sha, self.source_bank_sha = cert.load_seed_bank(
            ROOT / "game/rc/rc7_cyclic_seed_bank_data.gd")

    def row(self, key, folder):
        route, director, root = key
        mode = cert.MODES[director][0]
        filename = f"{route}-{root}.cgraph"
        payload = f"SYNTHETIC TEST ONLY {filename}".encode()
        (folder / filename).write_bytes(payload)
        row = dict.fromkeys(cert.ROW_KEYS, SIG)
        row.update(route=route, director=director, root=root, mode=mode,
                   recipe="r38_expert" if mode in ("expert", "expert_bullet") else cert.ROUTES[route],
                   enemy=str(cert.derive_seed(root, director, "attack")),
                   loot=str(cert.derive_seed(root, director, "recovery")),
                   file=filename, codec=cert.CODEC_VERSION, bytes=len(payload), sha256=cert.sha_bytes(payload),
                   source_signature=self.bank[key]["source_signature"], total_q=self.bank[key]["total_q"],
                   density_signature=SIG if "bullet" in mode else "",
                   density_receipts=SIG if "bullet" in mode else "", alias_witnesses=100, external_witnesses=2)
        return row

    def shard(self, route, folder):
        rows = [self.row(key, folder) for key in self.bank if key[0] == route]
        lines = []
        for row in rows:
            lines += ["CERTIFIED ROW " + json.dumps(row), "CERTIFIED TIME " + json.dumps(
                {"route": route, "root": row["root"], "proof_ms": 1, "encode_ms": 2,
                 "decode_ms": 3, "decoded_proof_ms": 4})]
        lines.append(f"CERTIFIED DONE {route} count=8")
        return rows, lines

    def test_exact_bank_and_seeds(self):
        self.assertEqual(len(self.bank), 48)
        self.assertEqual(len({(k[0], k[1]) for k in self.bank}), 24)
        key = ("orbital_defense", "normal_campaign_contract_v1", "000000000000000000000000000005dd")
        self.assertEqual(cert.derive_seed(key[2], key[1], "attack"), 1081679840146924454)
        self.assertEqual(cert.derive_seed(key[2], key[1], "recovery"), 938503045690229156)
        self.assertTrue(cert.is_sha(self.bank_sha))
        bad = self.work / "bad.gd"
        bank = ROOT / "game/rc/rc7_cyclic_seed_bank_data.gd"
        bad.write_bytes(bank.read_bytes().replace(key[2].encode(), b"0" * 32, 1))
        self.assertNotEqual(cert.load_seed_bank(bad)[1], self.bank_sha)
        with self.assertRaises(ValueError):
            cert.strict_json('{"root":"a","root":"b"}')

    def test_exact_shard_and_fail_closed(self):
        route = next(iter(cert.ROUTES))
        folder = self.work / "graphs"
        folder.mkdir()
        rows, lines = self.shard(route, folder)
        valid, times = cert.validate_shard(route, folder, "\n".join(lines), self.bank)
        self.assertEqual(len(valid), 8)
        self.assertEqual(len(times), 8)
        for bad in (lines[:-1], lines[:-3] + lines[-1:], lines + [lines[0]],
                    lines + [lines[1]], lines + ["SCRIPT ERROR: bad"],
                    lines + ["CERTIFIED FAIL hidden"], lines + [f"CERTIFIED DONE {route} count=8"]):
            with self.assertRaises(ValueError):
                cert.validate_shard(route, folder, "\n".join(bad), self.bank)
        extra = folder / "stale.cgraph"
        extra.write_bytes(b"not approved")
        with self.assertRaises(ValueError):
            cert.validate_shard(route, folder, "\n".join(lines), self.bank)
        extra.unlink()
        row = rows[0]
        original = (folder / row["file"]).read_bytes()
        (folder / row["file"]).write_bytes(original[:-1] + b"z")
        with self.assertRaises(ValueError):
            cert.validate_shard(route, folder, "\n".join(lines), self.bank)
        (folder / row["file"]).write_bytes(original)

    def test_row_identity_rejections(self):
        folder = self.work
        key = next(iter(self.bank))
        row = self.row(key, folder)
        _, checked = cert.validate_row(row, self.bank, folder)
        self.assertEqual(checked["enemy"], row["enemy"])
        _, checked = cert.validate_row(dict(row, enemy=int(row["enemy"])), self.bank, folder)
        self.assertEqual(checked["enemy"], row["enemy"])
        fields = {
            "enemy": float(int(row["enemy"])), "loot": "1", "route": "final_armada",
            "director": "expert_foundation_contract_v1", "root": "f" * 32,
            "recipe": "r38_expert", "mode": "expert", "file": "../wrong.cgraph",
            "codec": 2, "bytes": -1, "sha256": "0" * 64, "source_signature": "1" * 64,
            "total_q": 1, "topology_signature": "not sha", "density_signature": SIG,
            "alias_witnesses": 0, "external_witnesses": 1000,
        }
        for field, value in fields.items():
            with self.subTest(field=field), self.assertRaises(ValueError):
                cert.validate_row(dict(row, **{field: value}), self.bank, folder)
        with self.assertRaises(ValueError):
            cert.validate_row(dict(row, unknown="unexpected"), self.bank, folder)

    def test_all_shards_canonical_index_and_binding(self):
        # Mock only the generator boundary, not the bank or byte checking.
        # These tiny payloads are clearly synthetic and can't decode a graph.
        def fixture_shard(godot, base_pack, generator, route, work, logs, expected):
            folder = work / route
            folder.mkdir()
            rows, lines = self.shard(route, folder)
            valid, times = cert.validate_shard(route, folder, "\n".join(lines), expected)
            return folder, valid, times, 12.5

        stage = self.work / "game"
        (stage / "rc").mkdir(parents=True)
        source_bank = ROOT / "game/rc/rc7_cyclic_seed_bank_data.gd"
        (stage / "rc/rc7_cyclic_seed_bank_data.gd").write_bytes(source_bank.read_bytes())
        (stage / "project.godot").write_text('[application]\nconfig/name="Starfall test"\n')
        (stage / "export_presets.cfg").write_text('[preset.0]\ncustom_features="starfall_private_rc,starfall_rc7_l42_cyclic"\ninclude_filter=""\n')
        base_pack = self.work / "base.pck"
        generator = self.work / "generator.gd"
        base_pack.write_bytes(b"synthetic base")
        generator.write_bytes(b"synthetic generator")
        logs = self.work / "logs"
        logs.mkdir()
        identity = dict(commit="1" * 40, tree="2" * 40, game_tree="3" * 40,
                        engine="4.7.2.stable.official.ed1daf0bf")
        with patch.object(cert, "generate_shard", side_effect=fixture_shard) as generate:
            index, receipt = cert.stage_certified_sources(None, base_pack, generator, stage,
                self.work / "shards", logs, workers=6, **identity)
            self.assertEqual(receipt["roots"], 48)
            self.assertEqual(len(index["entries"]), 48)
            keys = [(row["route"], row["director"], row["root"]) for row in index["entries"]]
            self.assertEqual(keys, sorted(self.bank))
            self.assertEqual(index["bank_sha256"], self.bank_sha)
            self.assertEqual(cert.sha_file(stage / cert.INDEX_DIR / cert.INDEX_NAME), receipt["index_sha256"])
            first = (stage / cert.INDEX_DIR / cert.INDEX_NAME).read_bytes()
            with self.assertRaises(ValueError):
                cert.stage_certified_sources(None, base_pack, generator, stage,
                    self.work / "shards2", logs, workers=1, **identity)
            import shutil
            shutil.rmtree(stage / cert.INDEX_DIR)
            generate.reset_mock()
            second, receipt_second = cert.stage_certified_sources(None, base_pack, generator, stage,
                self.work / "shards2", logs, workers=1, **identity)
            self.assertEqual([call.args[3] for call in generate.call_args_list], list(cert.SHARD_START_ORDER))
            self.assertCountEqual(cert.SHARD_START_ORDER, cert.ROUTES.keys())
            self.assertEqual(first, (stage / cert.INDEX_DIR / cert.INDEX_NAME).read_bytes())
            self.assertEqual(index, second)
            self.assertEqual(receipt["index_sha256"], receipt_second["index_sha256"])
        cert.bind_project_settings(stage, index, receipt)
        self.assertIn(f'index_sha256="{receipt["index_sha256"]}"', (stage / "project.godot").read_text())
        self.assertIn(cert.FEATURE, (stage / "export_presets.cfg").read_text())
        with self.assertRaises(ValueError):
            cert.bind_project_settings(stage, index, receipt)

    def test_actual_pack_inventory_payload_checks(self):
        # Fake the PCK parser result only; verify path set / size / SHA and exact
        # canonical bytes at the final package verification seam.
        pack = self.work / "final.pck"
        pack.write_bytes(b"synthetic pck")
        graph = b"synthetic test graph"
        row = {"file": "one.cgraph", "sha256": cert.sha_bytes(graph), "bytes": len(graph)}
        index = {"entries": [row]}
        payload = cert.canonical_json(index)
        receipt = {"index_bytes": len(payload), "index_sha256": cert.sha_bytes(payload)}
        graph_key = cert.INDEX_DIR + "/" + row["file"]
        index_key = cert.INDEX_DIR + "/" + cert.INDEX_NAME
        entries = {graph_key: (graph, {"payload_sha256": row["sha256"]}),
                   index_key: (payload, {"payload_sha256": receipt["index_sha256"]})}
        with patch.object(cert, "pack_directory", return_value=entries):
            self.assertEqual(cert.verify_final_pack(pack, index, receipt)["verified_payloads"], 2)
        for invalid in ({index_key: entries[index_key]}, dict(entries, **{cert.INDEX_DIR + "/stale.cgraph": (graph, {})}),
                        {**entries, graph_key: (b"wrong", {"payload_sha256": "bad"})}):
            with patch.object(cert, "pack_directory", return_value=invalid), self.assertRaises(ValueError):
                cert.verify_final_pack(pack, index, receipt)

    def test_exact_base_to_final_program_payloads(self):
        base_pack = self.work / "base.pck"
        base_pack.write_bytes(b"synthetic base")
        pack = self.work / "final.pck"
        pack.write_bytes(b"synthetic final")
        graph = b"synthetic graph"
        index = {"base_pack_sha256": cert.sha_file(base_pack), "entries": [
            {"file": "one.cgraph", "sha256": cert.sha_bytes(graph), "bytes": len(graph)}]}
        payload = cert.canonical_json(index)
        receipt = {"index_bytes": len(payload), "index_sha256": cert.sha_bytes(payload),
                   "base_pack_sha256": index["base_pack_sha256"]}
        def item(data):
            return data, {"payload_sha256": cert.sha_bytes(data)}
        base = {"project.binary": item(b"old settings"), "combat/source.gdc": item(b"exact source"),
                ".godot/uid_cache.bin": item(b"exact UIDs")}
        entries = {**base, "project.binary": item(b"bound settings"),
                   f"{cert.INDEX_DIR}/one.cgraph": item(graph), f"{cert.INDEX_DIR}/{cert.INDEX_NAME}": item(payload)}
        with patch.object(cert, "pack_directory", side_effect=[entries, base]):
            result = cert.verify_final_pack(pack, index, receipt, base_pack=base_pack)
            self.assertEqual(result["base_program_payloads_verified"], 2)
            self.assertEqual(result["expected_changed_payloads"], ["project.binary"])
        for invalid in ({**entries, "combat/source.gdc": item(b"different source")},
                        {**entries, ".godot/uid_cache.bin": item(b"different UIDs")},
                        {**entries, "unexpected.gdc": item(b"extra")},
                        {k: v for k, v in entries.items() if k != "combat/source.gdc"},
                        {**entries, "project.binary": base["project.binary"]}):
            with patch.object(cert, "pack_directory", side_effect=[invalid, base]), self.assertRaises(ValueError):
                cert.verify_final_pack(pack, index, receipt, base_pack=base_pack)


if __name__ == "__main__":
    unittest.main()

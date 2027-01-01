"""Verify one exact locally built native pack and its intentionally damaged copy.

The copy is temporary, never exported or published. The graphical matching
editor probes actual Launch/Retry handlers; the package proof separately
requires the standalone Windows executable entry.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import zipfile

from hardening_pck_inventory import pack_directory, require, sha
from rc7_certified_sources_package import (
    INDEX_DIR, INDEX_NAME, SCHEMA, CODEC_VERSION, PRESSURE_REVISION, FEATURES,
    canonical_json, is_int, is_sha, load_seed_bank, strict_json, validate_row_identity,
)
from run_rc7_lifecycle_benchmark import MODES, FIXTURE_SHA, run_one, verify_transition_evidence
from rc7_native_boot_measurement import measure_native_boot
from rc7_render_floor_probe import compare_renderer_floor

ROOT = Path(__file__).resolve().parents[1]
ROUTE = "final_armada"
DIRECTORS = {
    "normal": "normal_campaign_contract_v1",
    "expert": "expert_foundation_contract_v1",
    "bullet_campaign": "bullet_campaign_contract_v1",
    "expert_bullet_campaign": "expert_bullet_campaign_contract_v1",
}


def damaged_pack(data, pairs):
    """Remove first artifact by same-length name change; corrupt second bytes."""
    return _damaged_pack(data, pairs, pack_directory(data))


def _damaged_pack(data, pairs, before):
    # The caller supplies only the already verified inventory of these exact
    # immutable bytes. The mutated result still undergoes a complete new parse.
    modified = bytearray(data)
    missing = {f"{INDEX_DIR}/{ROUTE}-{p[0]}.cgraph" for p in pairs.values()}
    corrupt = {f"{INDEX_DIR}/{ROUTE}-{p[1]}.cgraph" for p in pairs.values()}
    require(len(missing) == len(corrupt) == len(pairs) and not missing & corrupt
            and missing | corrupt <= before.keys(), "Exact distinct mutation targets required")
    _, directory = struct.unpack_from("<QQ", data, 24)
    count, = struct.unpack_from("<I", data, directory)
    pos = directory + 4
    for _ in range(count):
        size, = struct.unpack_from("<I", data, pos)
        pos += 4
        name_pos = pos
        path = data[pos:pos+size].rstrip(b"\0").decode()
        pos += size
        if path in missing:
            renamed = path[:-6] + "xgraph"
            require(renamed not in before and len(renamed) == len(path), "Bad mutation name")
            modified[name_pos:name_pos+len(path)] = renamed.encode()
        elif path in corrupt:
            payload, info = before[path]
            require(bool(payload), "Empty target")
            offset = info["offset"]
            modified[offset + len(payload) - 1] ^= 1
            modified[pos+16:pos+32] = hashlib.md5(modified[offset:offset+len(payload)]).digest()
        pos += 36
    after = pack_directory(bytes(modified))
    renamed = {p[:-6] + "xgraph" for p in missing}
    require(set(after) == (before.keys() - missing) | renamed, "Unexpected directory changes")
    for path, (payload, _) in before.items():
        name = path[:-6] + "xgraph" if path in missing else path
        require((payload != after[name][0]) == (path in corrupt), "Unexpected payload change: " + path)
    return bytes(modified)


def committed_bank_and_generator():
    def source(path):
        return subprocess.check_output(["git", "show", "HEAD:"+path], cwd=ROOT)
    bank_path = "game/rc/rc7_cyclic_seed_bank_data.gd"
    text = source(bank_path).replace(b"\r\n", b"\n")
    # Git's ordinary Windows checkout/archive conversion can use CRLF. Bind
    # to the same committed bytes, allowing only that normal line ending.
    valid_bank_sources = {sha(text), sha(text.replace(b"\n", b"\r\n"))}
    bank, bank_sha, checkout_sha = load_seed_bank(ROOT / bank_path)
    require(checkout_sha in valid_bank_sources, "Dirty committed bank checkout")
    return bank, bank_sha, valid_bank_sources, sha(source("tools/rc7_certified_sources_generate.gd"))


def verified_certificate_inventory(data, proof, bank, bank_sha, valid_bank_sources, generator_sha):
    """Revalidate the archive's whole actual certificate inventory and identity.

    This is archive verification, not independent source rederivation. The
    package builder and actual native Launch/Retry checks still run unchanged.
    """
    entries = pack_directory(data)
    index_path = f"{INDEX_DIR}/{INDEX_NAME}"
    require(index_path in entries, "Missing certificate index")
    encoded, info = entries[index_path]
    index = strict_json(encoded)
    cert = proof["certified_sources"]
    require(isinstance(index, dict) and set(index) == {
        "schema", "codec", "pressure_revision", "commit", "tree", "game_tree", "engine", "features",
        "bank_sha256", "bank_source_sha256", "generator_sha256", "base_pack_sha256", "entries",
    } and encoded == canonical_json(index), "Wrong canonical certificate index")
    require(all(index[k] == proof[k] for k in ("commit", "tree", "game_tree", "engine")) and
            proof["engine"] == "4.7.2.stable.official.ed1daf0bf" and
            cert["source_commit"] == index["commit"] and cert["source_tree"] == index["tree"] and
            cert["game_tree"] == index["game_tree"] and cert["engine"] == index["engine"],
            "Certificate source identity mismatch")
    require(all(is_int(record[key]) for record in (index, cert) for key in ("schema", "codec", "pressure_revision")) and
            index["schema"] == cert["schema"] == SCHEMA and index["codec"] == cert["codec"] == CODEC_VERSION and
            index["pressure_revision"] == cert["pressure_revision"] == proof["pressure_revision"] == PRESSURE_REVISION and
            index["features"] == cert["features"] == FEATURES and
            index["bank_sha256"] == cert["bank_sha256"] == bank_sha and
            index["bank_source_sha256"] == cert["bank_source_sha256"] and index["bank_source_sha256"] in valid_bank_sources and
            index["generator_sha256"] == cert["generator_sha256"] == generator_sha and
            is_sha(index["base_pack_sha256"]) and index["base_pack_sha256"] == cert["base_pack_sha256"],
            "Certificate bank/generator/protocol identity mismatch")
    require(cert["index_sha256"] == info["payload_sha256"] and cert["index_bytes"] == len(encoded) and
            cert["final_pack_sha256"] == proof["pack_sha256"] == sha(data), "Certificate pack/index digest mismatch")
    require(isinstance(index["entries"], list) and len(index["entries"]) == len(bank) == cert["roots"] == 48,
            "Incomplete exact certificate rows")
    expected_paths = {index_path}
    actual_keys = []
    graph_bytes = 0
    for row in index["entries"]:
        key, canonical = validate_row_identity(row, bank)
        require(canonical == row, "Noncanonical certificate seed row")
        actual_keys.append(key)
        filename = f"{INDEX_DIR}/{row['file']}"
        require(filename not in expected_paths and filename in entries, "Missing/duplicate certificate graph payload")
        expected_paths.add(filename)
        payload, info = entries[filename]
        require(len(payload) == row["bytes"] and info["payload_sha256"] == row["sha256"],
                "Certificate graph payload size/digest mismatch")
        graph_bytes += len(payload)
    require(actual_keys == sorted(bank) and graph_bytes == cert["graph_bytes"], "Wrong exact bank coverage or byte count")
    require({name for name in entries if name.startswith(INDEX_DIR+"/")} == expected_paths and
            len(expected_paths) == cert["verified_payloads"] == 49, "Unexpected/missing certificate paths")
    native_roots = sorted(key[2] for key in bank if key[:2] == ("orbital_defense", "normal_campaign_contract_v1"))
    require(len(native_roots) == 2 and cert["actual_native_entry_roots_verified"] == native_roots and
            cert["actual_export_binding_verified"] is True and cert["expected_changed_payloads"] == ["project.binary"] and
            "project.binary" in entries and is_int(cert["base_program_payloads_verified"]) and
            cert["base_program_payloads_verified"] == len(entries)-len(expected_paths)-1 and
            cert["base_program_payloads_verified"] > 0, "Missing exact native certification")
    return entries


def read_verified_archive(path, identity):
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        require(len(names) == len(set(names)) and all(name in names for name in ("Build.json", "ProjectStarfall.pck", "ProjectStarfall.exe")),
                "Missing/duplicate archive members")
        # ZIP's testzip reads every member to EOF to validate its CRC. Read
        # every member to EOF here too, retaining only the three required
        # payloads so those large files do not need to be decompressed again.
        retained = {}
        for member in z.infolist():
            with z.open(member) as stream:
                if member.filename in ("Build.json", "ProjectStarfall.pck", "ProjectStarfall.exe"):
                    retained[member.filename] = stream.read()
                else:
                    while stream.read(1024*1024):
                        pass
        proof = strict_json(retained["Build.json"])
        require(all(proof[key] == value for key, value in identity.items()), "Wrong exact archive source")
        data = retained["ProjectStarfall.pck"]
        exe_data = retained["ProjectStarfall.exe"]
        require(sha(data) == proof["pack_sha256"] and sha(exe_data) == proof["exe_sha256"] and
                proof["native_windows_entry_verified"] is True and proof["isolated_export_entry_verified"] is True,
                "Native entry identity mismatch")
    return proof, data, exe_data


def verify_certified_lifecycle_receipt(row, mode, variant, pairs, bank, lines):
    # The actual probe still establishes scene/profile/graph identity. Also
    # bind the resulting typed receipt to the independent committed bank and
    # the exact raw result/frame markers that the real process delivered.
    require(mode in DIRECTORS and variant in ("certified", "fallback") and
            row.get("mode") == mode and row.get("route") == ROUTE and row.get("headless") is False,
            "Wrong certified native lifecycle scope")
    renderer = row.get("renderer")
    require(isinstance(renderer, dict) and set(renderer) == {"display", "adapter", "api"} and
            all(isinstance(v, str) and v for v in renderer.values()) and renderer["display"] != "headless",
            "Missing actual graphical renderer receipt")
    ms = row["measurements"]
    verify_transition_evidence(ms)
    roots = pairs[mode] * 2
    require([r["root"] for r in ms["transitions"]] == roots, "Wrong alternating roots")
    for r in ms["transitions"]:
        expected = bank[(ROUTE, DIRECTORS[mode], r["root"])]
        require(r.get("certified_active") is (variant == "certified") and r.get("alias_ok") is True
                and r.get("fresh_attempt_graph") is True and r.get("live_source_signature") == r["source_signature"],
                "Missing installed source identity proof")
        require(r["source_signature"] == expected["source_signature"] and r["total_q"] == expected["total_q"]
                and 1 <= r["entry_tier"] <= (30 if mode in ("expert", "expert_bullet_campaign") else 20),
                "Actual transition differs from exact committed bank/rank authority")
    markers = [line.strip() for line in lines if line.startswith("RC7 CERTIFIED SOURCE ")]
    expected = [f"RC7 CERTIFIED SOURCE READY {ROUTE} {r}" if variant == "certified"
                else f"RC7 CERTIFIED SOURCE FALLBACK {ROUTE} {r} artifact" for r in roots]
    require(markers == expected, "Unexpected actual entry source markers")
    results = [strict_json(line.removeprefix("LIFECYCLE RESULT ")) for line in lines
               if line.startswith("LIFECYCLE RESULT ")]
    require(len(results) == 1 and canonical_json(results[0]) == canonical_json(row),
            "Raw lifecycle result and returned receipt differ")
    frames = [line for line in lines if line.startswith("LIFECYCLE STAGE frames ")]
    require(len(frames) == len(ms["transitions"]), "Missing actual transition frame markers")
    for marker, r in zip(frames, ms["transitions"]):
        parts = marker.split()
        require(len(parts) == 7 and parts[3] == r["label"] and parts[4] == f'n={r["frame_count"]}'
                and parts[5].startswith("max_ms=") and parts[6].startswith("ack_ms="),
                "Malformed actual transition frame marker")
        require(float(parts[5].removeprefix("max_ms=")) == r["wall"]["max_ms"]
                and float(parts[6].removeprefix("ack_ms=")) == r["ack_process_frame_ms"],
                "Actual frame marker and measurement differ")


def verify_certified_pair_receipts(rows):
    a, b = rows["certified"], rows["fallback"]
    keys = ("root", "source_signature", "receipts_sha256", "total_q", "entry_tier", "live_source_signature")
    require(a["engine"] == b["engine"] and a["renderer"] == b["renderer"], "Mismatched execution environments")
    require(all(all(x[k] == y[k] for k in keys) for x, y in zip(a["measurements"]["transitions"], b["measurements"]["transitions"])),
            "Certified/fallback source, receipt or rank differs")


def verify_pair(args, mode, pairs, bank):
    order = ("certified", "fallback") if mode in (MODES[0], MODES[2]) else ("fallback", "certified")
    rows = {}
    for variant in order:
        row = run_one(args, variant, mode, ROUTE, "certified" if variant == "certified" else "certified-fallback")
        lines = (args.output / f"{mode}-{ROUTE}" / variant / "run.log").read_text(encoding="utf-8").splitlines()
        verify_certified_lifecycle_receipt(row, mode, variant, pairs, bank, lines)
        rows[variant] = row
    verify_certified_pair_receipts(rows)
    return rows


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("godot", "archive", "fixture", "output"):
        parser.add_argument("--"+name, type=Path, required=True)
    parser.add_argument("--measure-native-boot", action="store_true", help="Measure exact standalone title startup in disposable profiles")
    parser.add_argument("--measure-render-floor", action="store_true", help="Optional same-EXE synthetic renderer comparison")
    args = parser.parse_args()
    if args.measure_render_floor and not args.measure_native_boot:
        parser.error("--measure-render-floor requires --measure-native-boot")
    args.headless = False
    args.transition_frames = True
    args.probe = ROOT / "tools/rc7_lifecycle_probe.gd"
    require(sha(args.fixture.read_bytes()) == FIXTURE_SHA, "Wrong generated fixture")
    args.output.mkdir(parents=True, exist_ok=True)
    identity = {key: subprocess.check_output(["git", "rev-parse", ref], cwd=ROOT, text=True).strip()
                for key, ref in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game"))}
    proof, data, exe_data = read_verified_archive(args.archive, identity)
    require(subprocess.check_output([str(args.godot.resolve()), "--version"], text=True).strip() == proof["engine"],
            "Wrong exact matching editor")
    bank, bank_sha, valid_bank_sources, generator_sha = committed_bank_and_generator()
    inventory = verified_certificate_inventory(data, proof, bank, bank_sha, valid_bank_sources, generator_sha)
    pairs = {mode: [key[2] for key in bank if key[:2] == (ROUTE, DIRECTORS[mode])] for mode in MODES}
    require(all(len(p) == 2 for p in pairs.values()), "Wrong bank pairs")
    (args.output / "Build.json").write_text(json.dumps(proof, indent=2)+"\n", encoding="utf-8")
    with tempfile.TemporaryDirectory(prefix="rc7-certified-entry-") as work:
        args.certified = Path(work) / "matching.pck"
        args.fallback = Path(work) / "damaged.pck"
        args.certified.write_bytes(data)
        args.fallback.write_bytes(_damaged_pack(data, pairs, inventory))
        del inventory  # avoid retaining an extra pack-sized payload copy during native probes
        if args.measure_native_boot:
            native = Path(work) / "native"
            native.mkdir()
            # Reuse the exact bytes whose CRCs and hashes were verified above.
            (native / "ProjectStarfall.exe").write_bytes(exe_data)
            (native / "ProjectStarfall.pck").write_bytes(data)
            del data, exe_data  # native measurement uses only its verified extracted files
            boot = measure_native_boot(native / "ProjectStarfall.exe", native / "ProjectStarfall.pck", proof,
                                       args.fixture, FIXTURE_SHA, args.output / "native-boot")
            if args.measure_render_floor:
                compare_renderer_floor(args.godot, native / "ProjectStarfall.exe", native / "ProjectStarfall.pck",
                                       proof, boot, ROOT, args.output / "renderer-floor")
        else:
            del data, exe_data
        rows = {mode: verify_pair(args, mode, pairs, bank) for mode in MODES}
    (args.output / "certified-entry-summary.json").write_text(json.dumps(rows, indent=2)+"\n", encoding="utf-8")
    print("CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified", flush=True)


if __name__ == "__main__":
    main()

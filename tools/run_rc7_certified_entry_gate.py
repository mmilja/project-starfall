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
from rc7_certified_sources_package import INDEX_DIR, load_seed_bank
from run_rc7_lifecycle_benchmark import MODES, FIXTURE_SHA, run_one, verify_transition_evidence
from rc7_native_boot_measurement import measure_native_boot
from rc7_render_floor_probe import compare_renderer_floor

ROOT = Path(__file__).resolve().parents[1]
ROUTE = "final_armada"


def damaged_pack(data, pairs):
    """Remove first artifact by same-length name change; corrupt second bytes."""
    before = pack_directory(data)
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


def verify_pair(args, mode, pairs):
    order = ("certified", "fallback") if mode in (MODES[0], MODES[2]) else ("fallback", "certified")
    rows = {}
    for variant in order:
        row = run_one(args, variant, mode, ROUTE, "certified" if variant == "certified" else "certified-fallback")
        ms = row["measurements"]
        verify_transition_evidence(ms)
        roots = pairs[mode] * 2
        require([r["root"] for r in ms["transitions"]] == roots, "Wrong alternating roots")
        for r in ms["transitions"]:
            require(r["certified_active"] == (variant == "certified") and r["alias_ok"]
                    and r["fresh_attempt_graph"] and r["live_source_signature"] == r["source_signature"],
                    "Missing installed source identity proof")
        lines = (args.output / f"{mode}-{ROUTE}" / variant / "run.log").read_text(encoding="utf-8").splitlines()
        markers = [line.strip() for line in lines if line.startswith("RC7 CERTIFIED SOURCE ")]
        expected = [f"RC7 CERTIFIED SOURCE READY {ROUTE} {r}" if variant == "certified"
                    else f"RC7 CERTIFIED SOURCE FALLBACK {ROUTE} {r} artifact" for r in roots]
        require(markers == expected, "Unexpected actual entry source markers")
        rows[variant] = row
    a, b = rows["certified"], rows["fallback"]
    keys = ("root", "source_signature", "receipts_sha256", "total_q", "entry_tier", "live_source_signature")
    require(a["engine"] == b["engine"] and a["renderer"] == b["renderer"], "Mismatched execution environments")
    require(all(all(x[k] == y[k] for k in keys) for x, y in zip(a["measurements"]["transitions"], b["measurements"]["transitions"])),
            "Certified/fallback source, receipt or rank differs")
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
    with zipfile.ZipFile(args.archive) as z:
        require(z.testzip() is None, "Damaged native archive")
        proof = json.loads(z.read("Build.json"))
        for key, ref in (("commit", "HEAD"), ("tree", "HEAD^{tree}"), ("game_tree", "HEAD:game")):
            require(proof[key] == subprocess.check_output(["git", "rev-parse", ref], cwd=ROOT, text=True).strip(), "Wrong " + key)
        data = z.read("ProjectStarfall.pck")
        require(sha(data) == proof["pack_sha256"] and sha(z.read("ProjectStarfall.exe")) == proof["exe_sha256"]
                and proof["native_windows_entry_verified"] and proof["isolated_export_entry_verified"], "Native entry identity mismatch")
    cert = proof["certified_sources"]
    index = pack_directory(data)[f"{INDEX_DIR}/index.json"][0]
    require(cert["roots"] == 48 and cert["verified_payloads"] == 49 and cert["base_program_payloads_verified"] > 0
            and cert["expected_changed_payloads"] == ["project.binary"] and cert["actual_export_binding_verified"]
            and len(cert["actual_native_entry_roots_verified"]) == 2 and cert["index_sha256"] == sha(index), "Missing exact native certification")
    bank, _, _ = load_seed_bank(ROOT / "game/rc/rc7_cyclic_seed_bank_data.gd")
    pairs = {mode: [key[2] for key in bank if key[:2] == (ROUTE, mode+"_contract_v1")] for mode in MODES}
    pairs["normal"] = [key[2] for key in bank if key[:2] == (ROUTE, "normal_campaign_contract_v1")]
    pairs["expert"] = [key[2] for key in bank if key[:2] == (ROUTE, "expert_foundation_contract_v1")]
    require(all(len(p) == 2 for p in pairs.values()), "Wrong bank pairs")
    (args.output / "Build.json").write_text(json.dumps(proof, indent=2)+"\n", encoding="utf-8")
    with tempfile.TemporaryDirectory(prefix="rc7-certified-entry-") as work:
        if args.measure_native_boot:
            native = Path(work) / "native"
            native.mkdir()
            with zipfile.ZipFile(args.archive) as z:
                for name in ("ProjectStarfall.exe", "ProjectStarfall.pck"):
                    (native / name).write_bytes(z.read(name))
            boot = measure_native_boot(native / "ProjectStarfall.exe", native / "ProjectStarfall.pck", proof,
                                       args.fixture, FIXTURE_SHA, args.output / "native-boot")
            if args.measure_render_floor:
                compare_renderer_floor(args.godot, native / "ProjectStarfall.exe", native / "ProjectStarfall.pck",
                                       proof, boot, ROOT, args.output / "renderer-floor")
        args.certified = Path(work) / "matching.pck"
        args.fallback = Path(work) / "damaged.pck"
        args.certified.write_bytes(data)
        args.fallback.write_bytes(damaged_pack(data, pairs))
        rows = {mode: verify_pair(args, mode, pairs) for mode in MODES}
    (args.output / "certified-entry-summary.json").write_text(json.dumps(rows, indent=2)+"\n", encoding="utf-8")
    print("CERTIFIED ENTRY 4 modes, 16 certified and 16 original fallback transitions verified", flush=True)


if __name__ == "__main__":
    main()

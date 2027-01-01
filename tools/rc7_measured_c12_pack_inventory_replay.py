"""Optional actual exported-pack inventory replay; never runs a damaged pack.

The supplied local packs are previously verified matching-editor exports.
This validates the original exact bytes and directory/row digests, not new
Windows native execution. Reproduce the 11 detached controls using the exact
old parser from the committed C11 parent; all CRC/MD5/SHA/size and actual
certificate checks remain. No binaries are copied to evidence.
"""
import argparse
import ast
import copy
import hashlib
import json
from pathlib import Path
import pathlib
import struct
import subprocess

from hardening_pck_inventory import pack_directory, require, sha
from rc7_certified_sources_package import canonical_json, strict_json
from run_rc7_certified_entry_gate import (
    DIRECTORS, MODES, ROUTE, _damaged_pack, committed_bank_and_generator,
    verified_certificate_inventory,
)

ROOT = Path(__file__).resolve().parents[1]
PARENT = "c3709eea1628b20a6716d098387b2dd7263cb8fa"
RECEIPT = ROOT / "docs/design/evidence/rc7-measurable-c12-ci/Actual-Pack-Inventory-Controls.json"


def old_parser():
    source = subprocess.check_output(["git", "show", PARENT+":tools/hardening_pck_inventory.py"], cwd=ROOT, text=True)
    node = next(n for n in ast.parse(source).body
                if isinstance(n, ast.FunctionDef) and n.name == "pack_directory")
    namespace = {"hashlib": hashlib, "struct": struct, "pathlib": pathlib, "require": require, "sha": sha}
    exec(compile(ast.Module(body=[node], type_ignores=[]), "exact_old_pack_directory", "exec"), namespace)
    return namespace["pack_directory"]


def rows(data):
    base, directory = struct.unpack_from("<QQ", data, 24)
    count, = struct.unpack_from("<I", data, directory)
    pos, result = directory+4, []
    for _ in range(count):
        size, = struct.unpack_from("<I", data, pos)
        pos += 4
        field = data[pos:pos+size]
        pos += size
        offset, length = struct.unpack_from("<QQ", data, pos)
        result.append([field, offset, length, data[pos+16:pos+32], data[pos+32:pos+36]])
        pos += 36
    require(pos == len(data), "Wrong raw directory coverage")
    return base, directory, result


def reassemble(data, records, base_override=None):
    _, directory, _ = rows(data)
    output = bytearray(data[:directory])
    output += struct.pack("<I", len(records))
    if base_override is not None:
        struct.pack_into("<Q", output, 24, base_override)
    for name, offset, length, digest, flags in records:
        output += struct.pack("<I", len(name)) + name + struct.pack("<QQ", offset, length) + digest + flags
    return bytes(output)


def control_bytes(data):
    base, _, originals = rows(data)
    names = [row[0].rstrip(b"\0") for row in originals]
    victim = next(i for i, name in enumerate(names) if b"/" in name and originals[i][2] > 16)
    other = next(i for i in range(len(names)) if i != victim and originals[i][2] > 16)
    for name, transform in (
        ("duplicate_separator", lambda n: n.replace(b"/", b"//", 1)),
        ("dot_segment", lambda n: n.replace(b"/", b"/./", 1)),
        ("windows_separator", lambda n: n.replace(b"/", b"\\", 1)),
        ("drive_prefix", lambda n: b"C:"+n),
        ("embedded_nul", lambda n: n+b"\0tail"),
        ("empty_path", lambda n: b"\0"),
        ("trailing_separator", lambda n: n+b"/"),
        ("dot_path", lambda n: b"."),
    ):
        changed = copy.deepcopy(originals)
        changed[victim][0] = transform(names[victim])
        yield name, reassemble(data, changed)
    for name, start_increment, length_increment in (
        ("duplicate_nonempty_payload_range_with_recomputed_md5", 0, 0),
        ("partial_nonempty_payload_overlap_with_recomputed_md5", 1, -1),
    ):
        changed = copy.deepcopy(originals)
        start = base + changed[other][1] + start_increment
        length = changed[other][2] + length_increment
        changed[victim][1:4] = [start-base, length, hashlib.md5(data[start:start+length]).digest()]
        yield name, reassemble(data, changed)
    moved = copy.deepcopy(originals)
    for row in moved:
        row[1] += base-1
    yield "payload_base_inside_fixed_header_with_compensated_offsets", reassemble(data, moved, 1)


def verify_pack(path, expected, prior):
    data = path.read_bytes()
    build = strict_json(path.with_name("Build.json").read_bytes())
    require(build == expected["build"] and sha(data) == build["pack_sha256"]
            and len(data) == expected["pack_bytes"], "Wrong actual original pack/Build identity")
    before, after = prior(data), pack_directory(data)
    require(before == after and len(after) == expected["payloads"], "Actual payload/metadata parity changed")
    _, directory, _ = rows(data)
    require(sha(data[directory:]) == expected["exact_directory_sha256"]
            and sha(canonical_json([after[k][1] for k in sorted(after)])) == expected["canonical_inventory_sha256"],
            "Actual directory identity changed")
    return data, after


def replay(current, certified):
    evidence = strict_json(RECEIPT.read_bytes())
    require(evidence["parent"] == PARENT, "Wrong exact parent receipt")
    prior = old_parser()
    verify_pack(current, evidence["actual_current_fallback"], prior)
    expected = evidence["actual_historical_certified"]
    data, entries = verify_pack(certified, expected, prior)
    authority = committed_bank_and_generator()
    require(verified_certificate_inventory(data, expected["build"], *authority) == entries,
            "Actual historical 48-root proof or payloads changed")
    pairs = {mode: [key[2] for key in authority[0] if key[:2] == (ROUTE, DIRECTORS[mode])] for mode in MODES}
    damaged = _damaged_pack(data, pairs, entries)
    require(sha(damaged) == expected["damaged_pack_sha256"] and prior(damaged) == pack_directory(damaged),
            "Actual deliberate fallback mutation changed")
    controls = []
    for name, changed in control_bytes(data):
        before = prior(changed)
        try:
            pack_directory(changed)
        except ValueError as exc:
            controls.append({"control":name, "prior_accepted_payloads":len(before),
                             "candidate_reject_reason":str(exc), "mutated_pack_sha256":sha(changed)})
        else:
            raise ValueError("Malformed detached directory control passed: "+name)
    require(controls == evidence["controls"], "Exact detached controls changed")
    return {"actual_current_payloads": evidence["actual_current_fallback"]["payloads"],
            "actual_historical_payloads": expected["payloads"], "actual_historical_certified_roots":48,
            "actual_historical_certified_paths":49, "actual_damage_roots":8, "detached_controls":len(controls)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--current", type=Path, required=True)
    parser.add_argument("--certified", type=Path, required=True)
    args = parser.parse_args()
    print(json.dumps(replay(args.current, args.certified), indent=2))

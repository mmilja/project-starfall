"""Build and check the exact RC7 certified source set, without reusing stale proofs.

This orchestrates the Godot independent source generator; it does not certify
an encounter itself. Every native package starts from a fresh staging tree
and six isolated route shards. Only the exact validated raw graph bytes and a
canonical index are copied into the final staging tree.
"""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor, as_completed
import hashlib
import json
import math
import os
from pathlib import Path
import re
import shutil
import subprocess
import time

if __package__:
    from .hardening_pck_inventory import pack_directory
else:
    from hardening_pck_inventory import pack_directory

SCHEMA = CODEC_VERSION = 1
PRESSURE_REVISION = 20
BANK_VERSION = 8
FEATURE = "starfall_rc7_certified_sources"
FEATURES = ["starfall_private_rc", "starfall_rc7_l42_cyclic", FEATURE]
INDEX_DIR = "rc/certified_sources"
INDEX_NAME = "index.json"
MAX_GRAPH_BYTES = 1024 * 1024
ROUTES = {
    "orbital_defense": "r18_orbital",
    "dead_colony": "r19_colony",
    "crimson_nebula": "r20_crimson",
    "the_hive": "r21_hive",
    "event_horizon": "r22_horizon",
    "final_armada": "r23_armada",
}
# Longest previously measured independent route proofs start first. This
# affects scheduling only; canonical bank/index order remains ROUTES/sorted.
SHARD_START_ORDER = ("the_hive", "event_horizon", "final_armada",
                     "crimson_nebula", "dead_colony", "orbital_defense")
MODES = {
    "normal_campaign_contract_v1": ("normal", ""),
    "expert_foundation_contract_v1": ("expert", "expert:"),
    "bullet_campaign_contract_v1": ("bullet", "bullet_campaign:"),
    "expert_bullet_campaign_contract_v1": ("expert_bullet", "expert_bullet_campaign:"),
}
ROW_KEYS = {
    "route", "director", "root", "enemy", "loot", "recipe", "mode", "file",
    "codec", "bytes", "sha256", "manifest_signature", "dynamic_signature",
    "density_signature", "strategy_signature", "dynamic_receipts", "density_receipts",
    "strategy_receipts", "source_signature", "total_q", "topology_signature",
    "alias_witnesses", "external_witnesses",
}
HASH_FIELDS = (
    "sha256", "manifest_signature", "dynamic_signature", "strategy_signature",
    "dynamic_receipts", "strategy_receipts", "source_signature", "topology_signature",
)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha_bytes(value):
    return hashlib.sha256(value).hexdigest()


def sha_file(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def is_sha(value):
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{64}", value) is not None


def is_root(value):
    return isinstance(value, str) and re.fullmatch(r"[0-9a-f]{32}", value) is not None


def is_int(value):
    return type(value) is int


def _unique_object(pairs):
    result = {}
    for key, value in pairs:
        require(key not in result, f"Duplicate JSON key: {key}")
        result[key] = value
    return result


def strict_json(value):
    def bad_number(raw):
        raise ValueError(f"Invalid JSON constant: {raw}")
    return json.loads(value, object_pairs_hook=_unique_object, parse_constant=bad_number)


def canonical_json(value):
    return (json.dumps(value, ensure_ascii=True, sort_keys=True, separators=(",", ":"),
                       allow_nan=False) + "\n").encode("utf-8")


def load_seed_bank(path):
    raw = path.read_bytes()
    text = raw.decode("utf-8")
    # The committed bank is a single literal DATA string. Do not execute it or
    # derive expected identities from the generator under test.
    match = re.fullmatch(r'(?s)\s*extends RefCounted\s*\n(?:#[^\n]*\n)*const DATA\s*:=\s*"""(.*?)"""\s*', text)
    require(match is not None, "Unexpected committed bank literal")
    payload = match.group(1).encode("utf-8")
    rows = strict_json(payload)
    require(isinstance(rows, list) and len(rows) == 48, "Expected exactly 48 bank roots")
    expected = {}
    roots = set()
    for row in rows:
        require(isinstance(row, dict), "Bad bank row")
        require(row.get("route") in ROUTES and row.get("director") in MODES, "Unknown bank route/mode")
        require(is_root(row.get("root")) and row["root"] not in roots, "Bad or duplicate bank root")
        require(is_sha(row.get("source_signature")) and is_int(row.get("total_q")) and row["total_q"] > 0,
                "Bad bank source signature or receipt Q")
        require(row.get("version") == BANK_VERSION, "Unexpected bank format")
        key = (row["route"], row["director"], row["root"])
        roots.add(row["root"])
        expected[key] = row
    counts = Counter((k[0], k[1]) for k in expected)
    require(counts == Counter({(route, mode): 2 for route in ROUTES for mode in MODES}),
            "Bank must contain two roots of every exact campaign route/mode")
    return expected, sha_bytes(payload), sha_bytes(raw)


def derive_seed(root, director, purpose):
    prefix = MODES[director][1]
    return int(sha_bytes(f"starfall:attempt:1:{prefix}{purpose}:{root}".encode("utf-8"))[:15], 16)


def check_seed(value, expected, label):
    # Accept a decimal string or exact literal integer. Reject rounded floats
    # rather than silently accepting a different 60-bit seed. Ship strings
    # (Godot JSON reads numbers as doubles), preserving the full seed.
    require((is_int(value) and value == expected) or
            (isinstance(value, str) and value == str(expected)), f"Wrong exact {label} seed")
    return str(expected)


def validate_row_identity(row, expected):
    require(isinstance(row, dict) and set(row) == ROW_KEYS, "Unexpected certificate fields")
    key = (row["route"], row["director"], row["root"])
    require(key in expected, f"Unapproved or wrong-shard bank root {key}")
    bank = expected[key]
    route, director, root = key
    mode = MODES[director][0]
    require(row["mode"] == mode, "Generator mode differs from exact bank director")
    require(row["recipe"] == ("r38_expert" if mode in ("expert", "expert_bullet") else ROUTES[route]),
            "Wrong exact recipe")
    require(row["source_signature"] == bank["source_signature"] and
            is_int(row["total_q"]) and row["total_q"] == bank["total_q"],
            "Source signature or receipt Q differs from exact bank")
    require(is_int(row["codec"]) and row["codec"] == CODEC_VERSION, "Graph codec mismatch")
    require(all(is_sha(row[field]) for field in HASH_FIELDS), "Malformed certificate hash")
    dense = mode in ("bullet", "expert_bullet")
    require(all(is_sha(row[field]) if dense else row[field] == ""
                for field in ("density_signature", "density_receipts")), "Density graph fields mismatch")
    require(is_int(row["alias_witnesses"]) and 0 < row["alias_witnesses"] <= 120000 and
            is_int(row["external_witnesses"]) and 0 < row["external_witnesses"] <= row["alias_witnesses"],
            "Invalid graph topology witness counts")
    filename = f"{route}-{root}.cgraph"
    require(row["file"] == filename, "Unexpected graph filename")
    require(is_int(row["bytes"]) and 0 < row["bytes"] <= MAX_GRAPH_BYTES,
            "Graph byte size or digest mismatch")
    row = dict(row)
    row["enemy"] = check_seed(row["enemy"], derive_seed(root, director, "attack"), "enemy")
    row["loot"] = check_seed(row["loot"], derive_seed(root, director, "recovery"), "loot")
    return key, row


def validate_row(row, expected, shard_dir):
    key, row = validate_row_identity(row, expected)
    path = shard_dir / row["file"]
    require(path.is_file() and not path.is_symlink(), "Missing/unsafe graph payload")
    require(path.stat().st_size == row["bytes"] and sha_file(path) == row["sha256"],
            "Graph byte size or digest mismatch")
    return key, row


def validate_shard(route, shard_dir, log, expected):
    rows, timings, done = {}, {}, []
    shard_expected = {key: value for key, value in expected.items() if key[0] == route}
    for line in log.splitlines():
        # Fail on actual errors even if the script unexpectedly returns zero.
        if line.startswith(("SCRIPT ERROR:", "CERTIFIED FAIL", "ERROR:")) and "resources still in use at exit" not in line:
            raise ValueError(f"{route}: {line}")
        if line.startswith("CERTIFIED ROW "):
            key, row = validate_row(strict_json(line.removeprefix("CERTIFIED ROW ")), shard_expected, shard_dir)
            require(key not in rows, f"Duplicate generated root {key}")
            rows[key] = row
        elif line.startswith("CERTIFIED TIME "):
            value = strict_json(line.removeprefix("CERTIFIED TIME "))
            require(isinstance(value, dict) and set(value) == {"route", "root", "proof_ms", "encode_ms", "decode_ms", "decoded_proof_ms"},
                    "Unexpected generator time receipt")
            require(value["route"] == route and is_root(value["root"]) and value["root"] not in timings,
                    "Wrong/duplicate timing receipt")
            require(all(type(value[name]) in (int, float) and math.isfinite(value[name]) and value[name] >= 0
                        for name in ("proof_ms", "encode_ms", "decode_ms", "decoded_proof_ms")),
                    "Invalid generator timing")
            timings[value["root"]] = value
        elif line.startswith("CERTIFIED DONE "):
            done.append(line)
    require(set(rows) == set(shard_expected) and len(rows) == 8, f"{route}: incomplete independent proof coverage")
    require(set(timings) == {key[2] for key in rows}, f"{route}: incomplete timing receipts")
    require(done == [f"CERTIFIED DONE {route} count=8"], f"{route}: missing exact completion receipt")
    require({path.name for path in shard_dir.iterdir()} == {row["file"] for row in rows.values()},
            f"{route}: unknown or stale file in generated shard")
    return rows, timings


def generate_shard(godot, base_pack, generator, route, work, logs, expected):
    # Each engine is a fresh, independent process with a private profile and
    # output directory. No source/approval cache or output from another build.
    shard = work / route
    shard.mkdir()
    files = shard / "graphs"
    files.mkdir()
    env = os.environ.copy()
    for name in ("data", "config", "cache", "local"):
        (shard / name).mkdir()
    env.update(APPDATA=str(shard / "data"), LOCALAPPDATA=str(shard / "local"),
               XDG_DATA_HOME=str(shard / "data"), XDG_CONFIG_HOME=str(shard / "config"),
               XDG_CACHE_HOME=str(shard / "cache"), RC7_CERTIFIED_GENERATOR="isolated-exact-build")
    log_path = logs / f"certified-{route}.log"
    command = [godot, "--headless", "--audio-driver", "Dummy", "--main-pack", base_pack,
               "--script", generator, "--", route, files]
    started = time.monotonic()
    with log_path.open("wb") as stream:
        result = subprocess.run([str(x) for x in command], cwd=shard, env=env,
                                stdout=stream, stderr=subprocess.STDOUT, check=False)
    log = log_path.read_text(encoding="utf-8", errors="replace")
    require(result.returncode == 0, f"{route} generator exit {result.returncode}: {log[-5000:]}")
    rows, times = validate_shard(route, files, log, expected)
    elapsed_ms = round((time.monotonic() - started) * 1000, 3)
    print(f"RC7 certified {route}: {len(rows)} exact source roots, {elapsed_ms / 1000:.2f}s", flush=True)
    return files, rows, times, elapsed_ms


def stage_certified_sources(godot, base_pack, generator, stage, work, logs, *, commit, tree, game_tree, engine, workers):
    require(type(workers) is int and 1 <= workers <= len(ROUTES), "Certified workers must be 1..6")
    require(Counter(SHARD_START_ORDER) == Counter(ROUTES.keys()), "Invalid shard scheduling order")
    require(re.fullmatch(r"[0-9a-f]{40}", commit) and re.fullmatch(r"[0-9a-f]{40}", tree) and
            re.fullmatch(r"[0-9a-f]{40}", game_tree), "Wrong source identity")
    require(engine == "4.7.2.stable.official.ed1daf0bf", "Certification requires exact engine identity")
    require(base_pack.is_file() and generator.is_file(), "Missing generator/base exported pack")
    target = stage / INDEX_DIR
    require(not target.exists(), "Refusing stale staged certificate data")
    work.mkdir()
    expected, bank_sha, bank_source_sha = load_seed_bank(stage / "rc/rc7_cyclic_seed_bank_data.gd")
    start = time.monotonic()
    all_rows, all_times, paths, shard_ms = {}, {}, {}, {}
    # No timeouts and no cancellation of required shards; failed shards prevent
    # the whole index and package from being produced.
    with ThreadPoolExecutor(max_workers=workers) as pool:
        futures = {pool.submit(generate_shard, godot, base_pack, generator, route, work, logs, expected): route
                   for route in SHARD_START_ORDER}
        for future in as_completed(futures):
            route = futures[future]
            files, rows, times, elapsed_ms = future.result()
            require(not (set(all_rows) & set(rows)), "Duplicate proof across route shards")
            all_rows.update(rows)
            all_times.update(times)
            paths.update({row["file"]: files / row["file"] for row in rows.values()})
            shard_ms[route] = elapsed_ms
    require(set(all_rows) == set(expected) and len(paths) == len(all_times) == 48,
            "Incomplete exact source set")
    # Index bytes are independent of thread completion order and wall-time
    # measurements; elapsed time receipts stay detached from the runtime index.
    entries = [all_rows[key] for key in sorted(all_rows)]
    index = {"schema": SCHEMA, "codec": CODEC_VERSION, "pressure_revision": PRESSURE_REVISION,
             "commit": commit, "tree": tree, "game_tree": game_tree, "engine": engine,
             "features": FEATURES, "bank_sha256": bank_sha, "bank_source_sha256": bank_source_sha,
             "generator_sha256": sha_file(generator), "base_pack_sha256": sha_file(base_pack),
             "entries": entries}
    encoded = canonical_json(index)
    index_sha = sha_bytes(encoded)
    target.mkdir()
    for row in entries:
        path = target / row["file"]
        require(not path.exists(), "Duplicate artifact path")
        shutil.copyfile(paths[row["file"]], path)
        require(path.stat().st_size == row["bytes"] and sha_file(path) == row["sha256"],
                "Artifact changed during staging")
    (target / INDEX_NAME).write_bytes(encoded)
    elapsed_ms = round((time.monotonic() - start) * 1000, 3)
    receipt = {"index_sha256": index_sha, "source_commit": commit, "source_tree": tree,
               "game_tree": game_tree, "engine": engine, "features": FEATURES,
               "schema": SCHEMA, "codec": CODEC_VERSION, "pressure_revision": PRESSURE_REVISION,
               "bank_sha256": bank_sha, "bank_source_sha256": bank_source_sha,
               "generator_sha256": index["generator_sha256"], "base_pack_sha256": index["base_pack_sha256"],
               "roots": len(entries), "graph_bytes": sum(row["bytes"] for row in entries),
               "index_bytes": len(encoded), "workers": workers, "wall_ms": elapsed_ms,
               "shard_ms": dict(sorted(shard_ms.items())),
               "timings": [all_times[row["root"]] for row in entries]}
    # Record timing evidence in detached non-playable metadata. Don't persist
    # the generated graph directory or any interim pack into output logs.
    (logs / "certified-source-proof.json").write_bytes(canonical_json(receipt))
    print(f"RC7 certified source set: {len(entries)} roots, {receipt['graph_bytes']} graph bytes, "
          f"{elapsed_ms / 1000:.2f}s ({workers} workers)", flush=True)
    return index, receipt


def bind_project_settings(stage, index, receipt):
    path = stage / "project.godot"
    text = path.read_text(encoding="utf-8")
    require("[starfall_certified]" not in text, "Unexpected pre-existing certificate build settings")
    settings = {"schema": SCHEMA, "codec": CODEC_VERSION, "pressure_revision": PRESSURE_REVISION,
                "feature": FEATURE, "index_sha256": receipt["index_sha256"],
                "commit": index["commit"], "tree": index["tree"], "game_tree": index["game_tree"],
                "engine": index["engine"], "bank_sha256": index["bank_sha256"]}
    path.write_text(text.rstrip() + "\n\n[starfall_certified]\n\n" +
                    "\n".join(f"{key}={json.dumps(value)}" for key, value in settings.items()) + "\n", encoding="utf-8")
    presets = stage / "export_presets.cfg"
    text = presets.read_text(encoding="utf-8")
    old = 'custom_features="starfall_private_rc,starfall_rc7_l42_cyclic"'
    require(text.count(old) == 1 and text.count('include_filter=""') == 1, "Unexpected certified export preset")
    text = text.replace(old, f'custom_features="{",".join(FEATURES)}"')
    text = text.replace('include_filter=""', f'include_filter="{INDEX_DIR}/*.cgraph,{INDEX_DIR}/{INDEX_NAME}"')
    presets.write_text(text, encoding="utf-8")


def verify_final_pack(pack, index, receipt, *, base_pack=None):
    # Independent byte check against the actual exported final pack. Godot's
    # raw include filter must really have included every exact graph and index;
    # never assume export copied staging data. No self-referential pack digest.
    entries = pack_directory(pack.read_bytes())
    expected = {f"{INDEX_DIR}/{INDEX_NAME}": (receipt["index_bytes"], receipt["index_sha256"])}
    expected.update({f"{INDEX_DIR}/{row['file']}": (row["bytes"], row["sha256"])
                     for row in index["entries"]})
    actual = {name for name in entries if name.startswith(INDEX_DIR + "/")}
    require(actual == set(expected), "Final PCK certificate paths differ from exact staged set")
    for filename, (size, digest) in expected.items():
        payload, info = entries[filename]
        require(len(payload) == size and info["payload_sha256"] == digest, f"Final PCK certificate bytes changed: {filename}")
    require(entries[f"{INDEX_DIR}/{INDEX_NAME}"][0] == canonical_json(index), "Final PCK index canonical bytes mismatch")
    result = {"verified_payloads": len(expected), "index_sha256": receipt["index_sha256"],
              "final_pack_sha256": sha_file(pack)}
    if base_pack is not None:
        # The proof process read this exact initial export. Check the actual
        # runtime export preserved every pre-existing script/resource payload,
        # including remaps and import metadata. The only expected difference
        # is project.binary (build settings and feature); binding probe checks
        # those actual settings independently. This is intentionally strict:
        # an unexplained resource difference aborts native qualification.
        require(sha_file(base_pack) == index["base_pack_sha256"] == receipt["base_pack_sha256"],
                "Generator base pack identity changed")
        base = pack_directory(base_pack.read_bytes())
        require(set(entries) - set(expected) == set(base), "Final PCK program/resource path set changed")
        require("project.binary" in base and "project.binary" in entries and
                base["project.binary"][1]["payload_sha256"] != entries["project.binary"][1]["payload_sha256"],
                "Expected project settings/feature payload change absent")
        changed = [name for name in sorted(base) if base[name][1]["payload_sha256"] != entries[name][1]["payload_sha256"]]
        require(changed == ["project.binary"], "Unexplained base-to-final PCK payload changes: " + ", ".join(changed[:20]))
        result.update(base_program_payloads_verified=len(base)-1, expected_changed_payloads=changed)
    return result

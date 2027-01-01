"""Optional actual certified source transition/phase report from exact local PCK."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import tempfile

MODES = ("normal", "expert_bullet_campaign")
ENGINE = "4.7.2.stable.official.ed1daf0bf"
FIXTURE_SHA = "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
ROOT = Path(__file__).resolve().parents[1]
from run_rc7_certified_entry_gate import committed_bank_and_generator, verified_certificate_inventory


def require(condition, message):
    if not condition:
        raise ValueError(message)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def identity(pack, head, certified):
    proof = json.loads(pack.with_name("Build.json").read_text())
    require(proof["commit"] == head and proof["tree"] == git("rev-parse", head+"^{tree}")
            and proof["game_tree"] == git("rev-parse", head+":game")
            and proof["engine"] == ENGINE and proof["pack_sha256"] == sha(pack)
            and proof["isolated_export_entry_verified"] is True,
            "Wrong exact exported pack identity")
    cert = proof.get("certified_sources")
    if certified:
        require(cert["roots"] == 48 and cert["verified_payloads"] == 49
                and cert["source_commit"] == head and cert["source_tree"] == proof["tree"]
                and cert["game_tree"] == proof["game_tree"]
                and cert["actual_export_binding_verified"] is True
                and cert["final_pack_sha256"] == proof["pack_sha256"],
                "Missing exact certified source proof")
        verified_certificate_inventory(pack.read_bytes(), proof, *committed_bank_and_generator())
    else:
        require(cert is None, "Fallback pack unexpectedly certified")
    return proof


def run(godot, pack, fixture, mode, certified, output, label):
    script = ROOT / "tools" / ("rc7_measured_c12_certified_phase_probe.gd" if certified
                               else "rc7_measured_c11_source_phase_probe.gd")
    marker = "C12 SOURCE " if certified else "C11 SOURCE "
    path = output / (label + ".log")
    with tempfile.TemporaryDirectory(prefix="c12-isolated-") as xdg:
        env = dict(os.environ, XDG_DATA_HOME=xdg, XDG_CONFIG_HOME=xdg, HOME=xdg,
                   PERF_FIXTURE=str(fixture), C11_OBSERVER="0")
        with path.open("wb") as stream:
            subprocess.run([str(godot), "--headless", "--audio-driver", "Dummy",
                            "--main-pack", str(pack), "--script", str(script), "--", mode],
                           env=env, stdout=stream, stderr=subprocess.STDOUT, check=True)
    lines = path.read_text().splitlines()
    rows = [json.loads(line[len(marker):]) for line in lines if line.startswith(marker)]
    require(len(rows) == 1 and not rows[0]["failures"] and rows[0]["profile_unchanged"]
            and rows[0]["return_cache"] == [0, 0, 0], "Actual lifecycle failed")
    row = rows[0]
    require(len(row["sources"]) == 3 and row["mode"] == mode
            and all(s["alias_ok"] for s in row["sources"]), "Incomplete source witnesses")
    if certified:
        require(all(s["certified_active"] for s in row["sources"]) and
                len(row["independent_phases"]) == 3, "Missing actual certified observations")
        require([line.rsplit(" ", 1)[-1] for line in lines if line.startswith("RC7 CERTIFIED SOURCE READY ")]
                == [s["root"] for s in row["sources"]], "Actual certified marker mismatch")
    require(not any(line.startswith(("SCRIPT ERROR:", "ERROR:", "C12 FAIL", "C11 FAIL"))
                    and "resources still in use at exit" not in line for line in lines),
            "Actual runtime probe error")
    row["raw_log_sha256"] = sha(path)
    return row


def projection(row):
    return [{k:s[k] for k in ("root", "source", "receipts", "q", "rank", "alias_ok")}
            for s in row["sources"]]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--certified-pack", type=Path, required=True)
    parser.add_argument("--fallback-pack", type=Path, required=True)
    parser.add_argument("--fixture", type=Path, required=True)
    parser.add_argument("--head", required=True)
    parser.add_argument("--output", type=Path, required=True)
    a = parser.parse_args()
    godot, certified, fallback, fixture, out = [getattr(a, k).resolve() for k in
            ("godot", "certified_pack", "fallback_pack", "fixture", "output")]
    require(subprocess.check_output([godot, "--version"], text=True).strip() == ENGINE
            and sha(fixture) == FIXTURE_SHA, "Wrong engine or fixture")
    cert = identity(certified, a.head, True)
    base = identity(fallback, a.head, False)
    out.mkdir(parents=True, exist_ok=True)
    result = {"certified_build": cert, "fallback_build": base, "fixture_sha256": FIXTURE_SHA,
              "runs": {}, "scope": "Local headless exact same-source packs; no native/GPU claim; paired timings under uncontrolled host load are descriptive, not a causal optimization."}
    for mode in MODES:
        observed = {}
        order = (True, False) if mode == "normal" else (False, True)
        for variant in order:
            key = "certified" if variant else "fallback"
            observed[key] = run(godot, certified if variant else fallback, fixture, mode,
                                variant, out, mode+"-"+key)
        require(projection(observed["certified"]) == projection(observed["fallback"]),
                "Actual corresponding source or receipt differs")
        result["runs"][mode] = observed
        (out/"report.json").write_text(json.dumps(result, indent=2)+"\n")
    print("Both actual modes: six corresponding certified/fallback source receipts equal; no production edits")


if __name__ == "__main__":
    main()

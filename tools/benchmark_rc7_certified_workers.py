"""Opt-in exact same-base certified worker timing, no playable output."""
import argparse
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import zipfile

from package_rc7_l42_cyclic import ROOT, git, stage_project, run, run_staged_import
from rc7_certified_sources_package import (
    INDEX_DIR, INDEX_NAME, canonical_json, require, sha_file, stage_certified_sources,
)
from hardening_pck_inventory import pack_directory

BANK = "rc/rc7_cyclic_seed_bank_data.gd"
ENGINE = "4.7.2.stable.official.ed1daf0bf"
WORK_PREFIX = "starfall-rc7-l42-cyclic-worker-benchmark-"


def clean_tree():
    subprocess.run(["git", "diff", "--exit-code", "HEAD", "--", "game", "tools"], cwd=ROOT, check=True)


def snapshot(stage, index, proof):
    target = stage / INDEX_DIR
    encoded = (target / INDEX_NAME).read_bytes()
    require(encoded == canonical_json(index) and sha_file(target / INDEX_NAME) == proof["index_sha256"],
            "Wrong actual staged index")
    entries = index["entries"]
    require(len(entries) == proof["roots"] == 48, "Incomplete trial")
    payload = {}
    for row in entries:
        name = row["file"]
        path = target / name
        require(Path(name).name == name and name not in payload and path.is_file() and not path.is_symlink()
                and path.stat().st_size == row["bytes"] and sha_file(path) == row["sha256"],
                "Wrong graph bytes")
        payload[name] = path.read_bytes()
    require(set(p.name for p in target.iterdir()) == set(payload) | {INDEX_NAME}, "Unexpected graph files")
    return encoded, payload


def compare_trials(run_trial, record):
    a = run_trial(2)
    record(a)
    b = run_trial(4)
    record(b)
    gains = [1.0-b["wall_ms"]/a["wall_ms"]]
    recommended = False
    if b["wall_ms"] < .85*a["wall_ms"]:
        c = run_trial(4)
        record(c)
        d = run_trial(2)
        record(d)
        gains.append(1.0-c["wall_ms"]/d["wall_ms"])
        recommended = c["wall_ms"] < .85*d["wall_ms"]
    return gains, recommended


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--expected-head", required=True)
    args = parser.parse_args()
    require(os.name == "nt" and (os.cpu_count() or 0) >= 4, "Expected Windows runner with at least four logical CPUs")
    godot = args.godot.resolve()
    out = args.output.resolve()
    engine = subprocess.check_output([godot, "--version"], text=True).strip()
    commit, tree, game_tree = git("rev-parse","HEAD"), git("rev-parse","HEAD^{tree}"), git("rev-parse","HEAD:game")
    require(engine == ENGINE and commit == args.expected_head, "Wrong exact candidate/editor")
    clean_tree()
    out.mkdir(parents=True, exist_ok=False)
    receipt = {"schema":1,"commit":commit,"tree":tree,"game_tree":game_tree,"engine":engine,
               "cpu_count":os.cpu_count(),"trials":[],"complete":False}
    evidence = out / "worker-timing.json"

    def save():
        evidence.write_bytes(canonical_json(receipt))

    def record(row):
        receipt["trials"].append(row)
        save()

    with tempfile.TemporaryDirectory(prefix=WORK_PREFIX) as tmp:
        work = Path(tmp)
        with zipfile.ZipFile(io.BytesIO(subprocess.check_output(
                ["git","archive","--format=zip","HEAD","game"],cwd=ROOT))) as z:
            z.extractall(work)
        stage = work/"game"
        stage_project(stage, commit)
        env = os.environ.copy()
        run_staged_import(lambda: run([godot,"--headless","--path",stage,"--editor","--import","--quit"],
                                      env,work/"import.log",work),stage,work,log=work/"import.log")
        base = work/"base.pck"
        run([godot,"--headless","--path",stage,"--export-release","Windows Desktop",base.with_suffix(".exe")],
            env,work/"base-export.log",work)
        require(base.is_file() and base.with_suffix(".exe").is_file(), "Missing native-style base")
        require(not any(name.startswith(INDEX_DIR+"/") for name in pack_directory(base.read_bytes())),
                "Base already contains certificate")
        generator = work/"rc7_certified_sources_generate.gd"
        generator.write_bytes(subprocess.check_output(["git","show",f"{commit}:tools/{generator.name}"],cwd=ROOT))
        base_sha = sha_file(base)
        generator_sha = sha_file(generator)
        bank_sha = sha_file(stage/BANK)
        receipt.update(base_pack_sha256=base_sha,generator_sha256=generator_sha,bank_source_sha256=bank_sha)
        reference = None

        def run_trial(workers):
            nonlocal reference
            trial = work/f'trial-{len(receipt["trials"])}-{workers}'
            trial_stage = trial/"stage"
            logs = trial/"logs"
            (trial_stage/"rc").mkdir(parents=True)
            logs.mkdir()
            shutil.copyfile(stage/BANK,trial_stage/BANK)
            index, proof = stage_certified_sources(
                godot,base,generator,trial_stage,trial/"shards",logs,
                commit=commit,tree=tree,game_tree=game_tree,engine=engine,workers=workers)
            actual = snapshot(trial_stage,index,proof)
            require(reference is None or actual == reference, "Worker count changed exact index or graph bytes")
            reference = actual if reference is None else reference
            require(sha_file(base)==base_sha and sha_file(generator)==generator_sha and sha_file(trial_stage/BANK)==bank_sha,
                    "Proof input changed")
            require(proof["workers"]==workers and proof["wall_ms"]>0, "Wrong trial timing")
            return {k:proof[k] for k in ("workers","wall_ms","shard_ms","timings","roots","graph_bytes","index_sha256")} | {"exact_bytes_equal":True}

        gains, recommended = compare_trials(run_trial,record)
        clean_tree()
        receipt.update(complete=True,gains=gains,recommend_four=recommended)
        save()
        print("CERTIFIED WORKER TIMING "+json.dumps(receipt),flush=True)


if __name__ == "__main__":
    main()

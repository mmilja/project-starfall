#!/usr/bin/env python3
"""Run optional matched latency shards from an exact committed project; no profile access."""
import argparse
import io
import os
import subprocess
import tempfile
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from post_c25_matched_latency_report import MODES, expected_keys
from l12_bullet_stress_report import require

ROOT = Path(__file__).resolve().parents[1]
ENGINE = "4.7.2.stable.official.ed1daf0bf"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()


def isolated_env(path):
    env = os.environ.copy()
    for key, name in (("HOME", "home"), ("XDG_DATA_HOME", "data"), ("XDG_CONFIG_HOME", "config"),
                      ("XDG_CACHE_HOME", "cache"), ("APPDATA", "appdata"), ("LOCALAPPDATA", "localappdata")):
        d = path / name
        d.mkdir(parents=True, exist_ok=True)
        env[key] = str(d)
    return env


def run(command, env, log, cwd):
    with log.open("wb") as stream:
        result = subprocess.run([str(x) for x in command], cwd=cwd, env=env,
                                stdout=stream, stderr=subprocess.STDOUT, check=False)
    require(result.returncode == 0, f"Process failed ({result.returncode}): {log}")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--godot", type=Path, required=True)
    p.add_argument("--out", type=Path, required=True)
    p.add_argument("--workers", type=int, choices=range(1,5), default=1)
    p.add_argument("--case", nargs=3, type=int, metavar=("COHORT","ROOT_INDEX","MODE_INDEX"), help="Run exactly one triplet")
    args = p.parse_args()
    godot = args.godot.resolve()
    out = args.out.resolve()
    require(not out.exists(), "Use a fresh output directory")
    engine = subprocess.check_output([godot,"--version"],text=True).strip()
    require(engine == ENGINE, f"Expected exact diagnostic engine: {ENGINE}")
    source, game = git("rev-parse","HEAD"), git("rev-parse","HEAD:game")
    # The runner and its validator must be the same committed tooling staged below.
    for name in (Path(__file__).name,"post_c25_matched_latency_probe.gd","post_c25_matched_latency_report.py"):
        committed=subprocess.check_output(["git","show",f"{source}:tools/{name}"],cwd=ROOT)
        require((ROOT/"tools"/name).read_bytes().replace(b"\r\n",b"\n") == committed.replace(b"\r\n",b"\n"), f"Uncommitted diagnostic tool: {name}")
    keys = sorted(expected_keys()) if args.case is None else [tuple(args.case)]
    require(all(k in expected_keys() for k in keys), "Invalid requested triplet")
    out.mkdir(parents=True)
    (out/"source.txt").write_text(source+"\n",encoding="utf-8")
    (out/"game-tree.txt").write_text(game+"\n",encoding="utf-8")
    (out/"engine.txt").write_text(engine+"\n",encoding="utf-8")
    archive=subprocess.check_output(["git","archive","--format=zip",source,"game","tools"],cwd=ROOT)
    with tempfile.TemporaryDirectory(prefix="starfall-latency-") as temp:
        work=Path(temp)
        with zipfile.ZipFile(io.BytesIO(archive)) as z:
            z.extractall(work)
        project=work/"game"
        run([godot,"--headless","--editor","--path",project,"--import","--quit"], isolated_env(work/"import-profile"),out/"import.log",work)
        def shard(k):
            c,r,m=k
            identifier="%d-%d-%d"%k
            run([godot,"--headless","--path",project,"--script",work/"tools/post_c25_matched_latency_probe.gd",
                 "res://rc/private_core_entry.tscn","--",f"--cohort={c}",f"--root-index={r}",f"--mode={MODES[m]}"],
                isolated_env(work/("profile-"+identifier)),out/(identifier+".log"),work)
            print(f"Finished matched triplet {identifier}",flush=True)
        with ThreadPoolExecutor(max_workers=args.workers) as executor:
            list(executor.map(shard,keys))
    print(f"Finished {len(keys)} matched triplets; validate with post_c25_matched_latency_report.py",flush=True)


if __name__ == "__main__":
    main()

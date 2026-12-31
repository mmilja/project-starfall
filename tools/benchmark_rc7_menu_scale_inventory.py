"""Opt-in same-package serial/two-worker menu-scale timing, never a gate substitute."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
from itertools import product
from pathlib import Path
import subprocess
import os
import time
import hashlib
import json
import re
import zipfile

from verify_rc7_fit_source_inventory import validate_roadmap, validate

ROOT = Path(__file__).resolve().parents[1]
ENGINE_VERSION = "4.7.2.stable.official.ed1daf0bf"
ARCHIVE_HASH = "d47503250c0d395c93528f2edd1a93363ba6acdbfc9c9bfec236115dd975b0dd"
FIXTURE_HASH = "183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b"
CASES = list(product(("roadmap", "fit-source"), (100, 125, 150, 175)))
ARMS = (("A1", 1), ("B1", 2), ("B2", 2), ("A2", 1))
ERROR = re.compile(r"(?m)^(SCRIPT ERROR:|ERROR:)")
LEGACY_PATTERNS = {
    "roadmap": r"seen=22 total=22 focus=22 reverse=true filter=true fixed=true profile=true",
    "fit-source": r"popup=true input_selected=true .* visible=true accessible=true bounds=true arrangement=true .* profile=true",
}


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def read_identity(godot: Path, pack: Path, expected_head: str) -> dict:
    identity = {key: subprocess.check_output(["git", "rev-parse", ref], cwd=ROOT, text=True).strip()
                for key,ref in (("commit","HEAD"),("tree","HEAD^{tree}"),("game_tree","HEAD:game"))}
    if identity["commit"] != expected_head:
        raise ValueError("Wrong exact checkout")
    subprocess.run(["git","diff","--exit-code","HEAD","--","game","tools"], cwd=ROOT, check=True)
    identity["engine"] = subprocess.check_output([str(godot),"--version"], text=True).strip()
    if identity["engine"] != ENGINE_VERSION:
        raise ValueError("Wrong engine")
    build = json.loads(pack.with_name("Build.json").read_text(encoding="utf-8-sig"))
    identity["pack_sha256"] = sha(pack.read_bytes())
    if (any(build[key] != identity[key] for key in ("commit", "tree", "game_tree")) or build["engine"] != ENGINE_VERSION
            or build["pack_sha256"] != identity["pack_sha256"] or build["isolated_export_entry_verified"] is not True):
        raise ValueError("Wrong or unverified exported game package")
    return identity


def verify(text: str, kind: str, scale: int) -> tuple[int,str]:
    if ERROR.search(text):
        raise ValueError("Actual process error")
    checker, prefix, expected = ((validate_roadmap, "ROADMAP READ ", 8) if kind == "roadmap"
                                 else (validate, "FIT SOURCE READ ", 16))
    n = checker(text, scale)
    if n != expected or len(re.findall(LEGACY_PATTERNS[kind], text)) != expected:
        raise ValueError("Original row admission changed")
    rows = [line for line in text.splitlines() if line.startswith(prefix)]
    return n, sha("\n".join(rows).encode("utf-8"))


def run_trial(godot, pack, fixture, out, arm, workers, cases=CASES):
    if workers not in (1, 2) or not cases or len(set(cases)) != len(cases) or list(cases) != [c for c in CASES if c in cases]:
        raise ValueError("Invalid bounded worker count or ordered case inventory")
    def run(case):
        kind, scale = case
        p = out / arm / f"{kind}-{scale}"
        p.mkdir(parents=True, exist_ok=False)
        env = os.environ.copy()
        env.update(PERF_FIXTURE=str(fixture), XDG_DATA_HOME=str(p), XDG_CONFIG_HOME=str(p),
                   XDG_CACHE_HOME=str(p), APPDATA=str(p), LOCALAPPDATA=str(p))
        # Both original stages require the same pinned fixture. No capture files.
        env.pop("RC7_UI_CAPTURE_DIR", None)
        script = ROOT / "tools" / ("rc7_roadmap_reading_probe.gd" if kind == "roadmap"
                                   else "rc7_fit_source_reading_probe.gd")
        t = time.monotonic()
        result = subprocess.run([str(godot),"--headless","--main-pack",str(pack),"--script",str(script),"--",str(scale)],
                                env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        elapsed = time.monotonic()-t
        (p/"probe.log").write_bytes(result.stdout)
        if result.returncode:
            raise RuntimeError(f"Original Godot process failed: {kind}/{scale} ({result.returncode})")
        n, digest = verify(result.stdout.decode("utf-8"),kind,scale)
        return dict(case=case,elapsed=elapsed,raw=sha(result.stdout),normalized=digest,n=n)
    t = time.monotonic()
    records = []
    with ThreadPoolExecutor(max_workers=workers) as pool:
        # Keep the original workflow's roadmap/fitting step barrier.
        for kind in ("roadmap", "fit-source"):
            records.extend(pool.map(run, [case for case in cases if case[0] == kind]))
    return dict(id=arm,workers=workers,elapsed=time.monotonic()-t,records=records)


def require_parity(reference, trial):
    def entries(arm):
        return [(tuple(row["case"]), row["normalized"], row["raw"], row["n"]) for row in arm["records"]]
    for arm in (reference, trial):
        if ([tuple(row["case"]) for row in arm["records"]] != CASES
                or any(row["n"] != (8 if row["case"][0] == "roadmap" else 16) for row in arm["records"])):
            raise ValueError("Incomplete exact successful probe inventory")
    if entries(reference) != entries(trial):
        raise ValueError("Exact successful probe inventory or raw output changed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot",type=Path,required=True)
    parser.add_argument("--pack",type=Path,required=True)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--expected-head",required=True)
    args = parser.parse_args()
    godot,pack,out = args.godot.resolve(),args.pack.resolve(),args.output.resolve()
    identity = read_identity(godot,pack,args.expected_head)
    archive = ROOT/"tools/fixtures/rc7-l42-historical-progression.zip"
    if sha(archive.read_bytes()) != ARCHIVE_HASH:
        raise ValueError("Historical archive differs")
    out.mkdir(parents=True,exist_ok=False)
    fixture = out/"menu-history.save"
    with zipfile.ZipFile(archive) as z:
        fixture.write_bytes(z.read("historical-profile.save"))
    if sha(fixture.read_bytes()) != FIXTURE_HASH:
        raise ValueError("Historical fixture differs")
    cpu_count = os.cpu_count()
    if cpu_count is None or cpu_count < 2:
        raise ValueError("Expected at least two logical CPUs for bounded comparison")
    receipt = {**identity,"fixture_sha256":FIXTURE_HASH,"cpu_count":cpu_count,"complete":False,"arms":[]}
    path = out/"receipt.json"
    for arm, workers in ARMS:
        trial = run_trial(godot,pack,fixture,out,arm,workers)
        require_parity(receipt["arms"][0] if receipt["arms"] else trial,trial)
        receipt["arms"].append(trial)
        path.write_text(json.dumps(receipt,indent=2)+"\n")
        print(arm,workers,trial["elapsed"],flush=True)
    if read_identity(godot,pack,args.expected_head) != identity or sha(fixture.read_bytes()) != FIXTURE_HASH:
        raise ValueError("Input source/package/fixture changed")
    receipt["complete"] = True
    receipt["gain"] = [1-receipt["arms"][1]["elapsed"]/receipt["arms"][0]["elapsed"],
                       1-receipt["arms"][2]["elapsed"]/receipt["arms"][3]["elapsed"]]
    receipt["recommend_two"] = all(gain >= .10 for gain in receipt["gain"])
    path.write_text(json.dumps(receipt,indent=2)+"\n")
    print("All 32 actual subprocesses and 384 cases exact; paired gains",receipt["gain"],
          "recommend_two",receipt["recommend_two"],flush=True)


if __name__ == "__main__":
    main()

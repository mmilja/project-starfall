"""Build the isolated RC7 L42 cyclic human-playtest candidate, never publish it.

Supply the exact qualified checkout. Windows produces the native EXE and PCK;
--pack-only is a local matching-editor smoke/inventory path, not a Windows
release. This tool verifies a real exported campaign launch before packaging.
"""
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time
import urllib.error
import urllib.request
import zipfile
if __package__:
    from .staged_import_retry import GodotCommandError, run_staged_import
    from .packaging_timing import PackagingTiming
    from .rc7_certified_sources_package import (
        stage_certified_sources, bind_project_settings, verify_final_pack, strict_json, canonical_json,
    )
else:
    from staged_import_retry import GodotCommandError, run_staged_import
    from packaging_timing import PackagingTiming
    from rc7_certified_sources_package import (
        stage_certified_sources, bind_project_settings, verify_final_pack, strict_json, canonical_json,
    )

ROOT = Path(__file__).resolve().parents[1]
VERSION = "4.7.2"
NAME = "Project Starfall RC7 L42 Cyclic"
MARKER = "RC7 L42 cyclic exported real Normal entry revision=20"
SENTINEL = b"ordinary-and-prior-private-profile-must-not-change"

def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()

def sha(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


REQUIRED_NATIVE_ARCHIVE_MEMBERS = frozenset((
    "ProjectStarfall.exe", "ProjectStarfall.pck", "Build.json", "Readme.txt",
    "Credits.txt", "Godot-LICENSE.txt", "Godot-COPYRIGHT.txt",
))


def _flat_archive_member(name):
    return (isinstance(name, str) and bool(name) and name not in (".", "..")
            and not any(ch in name for ch in ("/", "\\", ":", "\x00"))
            and Path(name).name == name)


def staged_native_archive_inventory(dist, proof):
    # The actual copied executable/pack entry and source verification already
    # ran against the exact two component bytes named in proof. Preserve those
    # independent digests; bind every other staged member as well.
    paths = {path.name: path for path in dist.iterdir()}
    if not REQUIRED_NATIVE_ARCHIVE_MEMBERS <= paths.keys() or any(
            not _flat_archive_member(name) or not path.is_file() or path.is_symlink()
            for name, path in paths.items()):
        raise RuntimeError("Unexpected staged RC7 native archive inventory")
    if canonical_json(strict_json(paths["Build.json"].read_bytes())) != canonical_json(proof):
        raise RuntimeError("Staged RC7 Build.json differs from exact proof")
    return {
        name: (path.stat().st_size,
               proof["pack_sha256"] if name == "ProjectStarfall.pck" else
               proof["exe_sha256"] if name == "ProjectStarfall.exe" else sha(path))
        for name, path in paths.items()
    }


def verify_final_native_archive(archive, expected):
    # Reading each regular ZIP member to EOF verifies its CRC and also
    # supplies the bytes for SHA-256. Avoid testzip then a second binary read.
    # Preserve the exact component proof and bind every manifest/notice or
    # legitimate additional staged engine file. Nothing is re-exported.
    if not REQUIRED_NATIVE_ARCHIVE_MEMBERS <= expected.keys() or not all(
            _flat_archive_member(name) for name in expected):
        raise RuntimeError("Unexpected expected RC7 archive inventory")
    with zipfile.ZipFile(archive) as z:
        members = z.infolist()
        names = [m.filename for m in members]
        if len(names) != len(expected) or set(names) != set(expected) or any(
                m.is_dir() or m.file_size != expected[m.filename][0]
                for m in members):
            raise RuntimeError("Missing, duplicate or unexpected RC7 native archive member")
        for member in members:
            with z.open(member) as stream:
                digest = hashlib.sha256()
                count = 0
                while chunk := stream.read(1024 * 1024):
                    digest.update(chunk)
                    count += len(chunk)
            if (count, digest.hexdigest()) != expected[member.filename]:
                raise RuntimeError("Final RC7 archive member identity mismatch: " + member.filename)


def verify_matching_pack_copy(out, proof):
    if (sha(out / "ProjectStarfall.pck") != proof["pack_sha256"] or
            canonical_json(strict_json((out / "Build.json").read_bytes())) != canonical_json(proof)):
        raise RuntimeError("Copied RC7 matching-editor pack or manifest differs")

def stage_project(stage, commit):
    p = stage / "project.godot"
    text = p.read_text(encoding="utf-8")
    old = 'config/name="Project Starfall"\nrun/main_scene="res://rc/core_entry.tscn"\nconfig/version="RC5"'
    if text.count(old) != 1:
        raise ValueError("Unexpected ordinary game identity")
    p.write_text(text.replace(old, f'config/name="{NAME}"\nrun/main_scene="res://rc/private_core_entry.tscn"\nconfig/version="RC7-L42-Cyclic-{commit[:7]}"'), encoding="utf-8")
    p = stage / "export_presets.cfg"
    text = p.read_text(encoding="utf-8")
    if text.count('custom_features=""') != 1:
        raise ValueError("Unexpected export preset")
    p.write_text(text.replace('custom_features=""', 'custom_features="starfall_private_rc,starfall_rc7_l42_cyclic"'), encoding="utf-8")

def run(command, env, log, cwd):
    with log.open("wb") as stream:
        result = subprocess.run([str(x) for x in command], cwd=cwd, env=env,
                                stdout=stream, stderr=subprocess.STDOUT, check=False)
    if result.returncode:
        raise GodotCommandError(result.returncode, command,
                                output=log.read_text(encoding="utf-8", errors="replace")[-6000:])

def read_engine_notice(url):
    # The official source occasionally responds with transient 429/5xx errors.
    # Never substitute a different notice or continue without the exact file.
    for attempt in range(5):
        try:
            with urllib.request.urlopen(url, timeout=60) as response:
                return response.read()
        except urllib.error.HTTPError as error:
            if error.code not in (429, 500, 502, 503, 504) or attempt == 4:
                raise
        except urllib.error.URLError:
            if attempt == 4:
                raise
        time.sleep(2 ** attempt)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", required=True, type=Path)
    parser.add_argument("--output-dir", required=True, type=Path)
    parser.add_argument("--pack-only", action="store_true")
    parser.add_argument("--certified-pack", action="store_true",
                        help="Include freshly verified sources in pack-only diagnostics; native release always requires them")
    parser.add_argument("--certified-workers", type=int, choices=range(1, 7), default=2,
                        metavar="1..6", help="Independent route-shard workers (default: 2)")
    args = parser.parse_args()
    godot = args.godot.resolve()
    out = args.output_dir.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if not args.pack_only and os.name != "nt":
        raise RuntimeError("Native Windows candidate must be verified on Windows")
    engine = subprocess.check_output([godot, "--version"], text=True).strip()
    if not engine.startswith(VERSION + ".stable"):
        raise ValueError(f"Incorrect editor: {engine}")
    commit, tree, game_tree = git("rev-parse","HEAD"), git("rev-parse","HEAD^{tree}"), git("rev-parse","HEAD:game")
    certified = not args.pack_only or args.certified_pack
    timer = PackagingTiming("rc7_native_certified" if not args.pack_only else ("rc7_pack_certified" if certified else "rc7_pack_only"),
                            {"commit":commit,"tree":tree,"game_tree":game_tree,"engine":engine})
    if certified:
        # Native qualification cannot execute tooling from a dirty working
        # tree while claiming the exact committed game source. Permit Git's
        # normal checkout newline conversion, but no substantive tool changes.
        for name in ("package_rc7_l42_cyclic.py", "rc7_certified_sources_package.py", "hardening_pck_inventory.py", "staged_import_retry.py", "packaging_timing.py"):
            committed = subprocess.check_output(["git", "show", f"{commit}:tools/{name}"], cwd=ROOT)
            if (ROOT / "tools" / name).read_bytes().replace(b"\r\n", b"\n") != committed.replace(b"\r\n", b"\n"):
                raise RuntimeError(f"Dirty packaging tool: {name}")
    with tempfile.TemporaryDirectory(prefix="starfall-rc7-l42-cyclic-") as workdir:
        work = Path(workdir)
        with zipfile.ZipFile(io.BytesIO(subprocess.check_output(["git","archive","--format=zip","HEAD","game"],cwd=ROOT))) as z:
            z.extractall(work)
        timer.mark("archive_and_extract")
        stage = work/"game"
        stage_project(stage, commit)
        dist = work/"dist"
        dist.mkdir()
        data = work/"data"
        env = os.environ.copy()
        env.update(APPDATA=str(data), XDG_DATA_HOME=str(data), XDG_CONFIG_HOME=str(work/"config"), XDG_CACHE_HOME=str(work/"cache"))
        if os.name == "nt":
            env["LOCALAPPDATA"] = str(work/"local")
        for path in (data, work/"config", work/"cache", work/"local"):
            path.mkdir()
        godot_root = data/("Godot" if os.name=="nt" else "godot")/"app_userdata"
        protected = [godot_root/"Project Starfall"/"core"/"campaign.save",godot_root/"Project Starfall RC2"/"c16-probe"/"rc2"/"human-session.save",godot_root/"Project Starfall RC7 L41"/"c16-probe"/"rc2"/"human-session.save"]
        for path in protected:
            path.parent.mkdir(parents=True,exist_ok=True)
            path.write_bytes(SENTINEL)
        # Use the actual installed export-template directory for editor tasks.
        # Only the extracted executable gets fresh app-data directories.
        editor_env=os.environ.copy()
        if os.name!="nt":
            editor_env.update(XDG_CONFIG_HOME=env["XDG_CONFIG_HOME"],XDG_CACHE_HOME=env["XDG_CACHE_HOME"],XDG_DATA_HOME=env["XDG_DATA_HOME"])
        timer.mark("stage_and_profile_setup")
        run_staged_import(
            lambda: run([godot,"--headless","--path",stage,"--editor","--import","--quit"],
                        editor_env,out/"import.log",work), stage, work, log=out/"import.log")
        timer.mark("staged_import")
        exe=dist/"ProjectStarfall.exe"
        pack=dist/"ProjectStarfall.pck"
        index = certificate = None
        if certified:
            # The generator runs against a real export of the exact staged
            # game WITHOUT any certified artifacts. Thus no runtime shortcut
            # can replace the independent source derivation at build time.
            # Exporting a second time binds the generated data into the pack.
            base_pack = work / "generator-base.pck"
            # Match the final export mode so release-specific program/resource
            # bytes are compared like-for-like. For native builds the interim
            # Windows EXE is temporary and never executed or packaged.
            base_export = base_pack if args.pack_only else base_pack.with_suffix(".exe")
            run([godot,"--headless","--path",stage,"--export-pack" if args.pack_only else "--export-release","Windows Desktop",base_export],
                editor_env,out/"certified-base-export.log",work)
            if not base_pack.is_file():
                raise RuntimeError("Missing exact generator base pack")
            timer.mark("certified_base_export")
            generator = work / "rc7_certified_sources_generate.gd"
            generator.write_bytes(subprocess.check_output(["git", "show", f"{commit}:tools/{generator.name}"], cwd=ROOT))
            index, certificate = stage_certified_sources(godot, base_pack, generator, stage,
                work / "certified-shards", out, commit=commit, tree=tree, game_tree=game_tree,
                engine=engine, workers=args.certified_workers)
            timer.mark("certified_source_generation")
            bind_project_settings(stage, index, certificate)
            timer.mark("bind_certified_settings")
        run([godot,"--headless","--path",stage,"--export-pack" if args.pack_only else "--export-release","Windows Desktop",pack if args.pack_only else exe],editor_env,out/"export.log",work)
        if not pack.is_file() or (not args.pack_only and not exe.is_file()):
            raise RuntimeError("Incomplete export")
        timer.mark("final_export")
        proof={"commit":commit,"tree":tree,"game_tree":game_tree,"engine":engine,
               "candidate":"RC7-L42-Cyclic","pressure_revision":20,"banking_profile":NAME,
               "pack_sha256":sha(pack),"native_windows_entry_verified":False,
               "balance_target_met":False,"human_balance_qualified":False}
        if certificate is not None:
            packed = verify_final_pack(pack, index, certificate, base_pack=base_pack)
            if packed["final_pack_sha256"] != proof["pack_sha256"]:
                raise RuntimeError("Final certified PCK changed")
            timer.mark("verify_final_pack")
            # Independently observe actual project settings and feature flags
            # from that final export, not only the staged text or pack listing.
            binding = work / "rc7_certified_package_binding_probe.gd"
            binding.write_bytes(subprocess.check_output(["git", "show", f"{commit}:tools/{binding.name}"], cwd=ROOT))
            binding_root = work / "binding-profile"
            binding_root.mkdir()
            binding_env = os.environ.copy()
            for name in ("data", "config", "cache", "local"):
                (binding_root / name).mkdir()
            binding_env.update(APPDATA=str(binding_root / "data"), LOCALAPPDATA=str(binding_root / "local"),
                               XDG_DATA_HOME=str(binding_root / "data"), XDG_CONFIG_HOME=str(binding_root / "config"),
                               XDG_CACHE_HOME=str(binding_root / "cache"), RC7_CERTIFIED_GENERATOR="isolated-exact-build")
            binding_log = out / "certified-package-binding.log"
            run([godot,"--headless","--main-pack",pack,"--audio-driver","Dummy","--script",binding,"--",
                 certificate["index_sha256"],commit,tree,game_tree,engine,certificate["bank_sha256"]],
                binding_env,binding_log,binding_root)
            binding_lines = binding_log.read_text(encoding="utf-8", errors="replace").splitlines()
            if (f"RC7 CERTIFIED PACKAGE BINDING VERIFIED {certificate['index_sha256']}" not in binding_lines or
                    any(line.startswith(("SCRIPT ERROR:", "ERROR:")) and "resources still in use at exit" not in line for line in binding_lines)):
                raise RuntimeError("Actual certified export binding failed: " + "\n".join(binding_lines)[-6000:])
            proof["certified_sources"] = {key: value for key, value in certificate.items() if key != "timings"}
            proof["certified_sources"].update(packed, actual_export_binding_verified=True)
            timer.mark("actual_export_binding")
        else:
            proof["certified_sources"] = None
        if not args.pack_only:
            proof["exe_sha256"]=sha(exe)
        # Verify the same files that will be shipped. No explicit time limit.
        # Hosted Windows has no WASAPI endpoint; Dummy affects only this smoke
        # invocation, not the exported game or its ordinary audio defaults.
        extracted=work/"extracted"
        extracted.mkdir()
        for p in ([pack] if args.pack_only else [pack,exe]):
            shutil.copyfile(p,extracted/p.name)
            if sha(extracted/p.name)!=sha(p):raise RuntimeError("Copy checksum mismatch")
        command=[godot,"--main-pack",extracted/pack.name,"--headless"] if args.pack_only else [extracted/exe.name]
        run([*command,"--audio-driver","Dummy","--fixed-fps","60","--log-file",out/"native-entry.log","--","--verify-rc7-l42-cyclic-entry"],env,out/"console.log",extracted)
        logs=(out/"native-entry.log").read_text(encoding="utf-8",errors="replace")
        if MARKER not in logs or any(line.startswith(("SCRIPT ERROR:", "ERROR:")) and "resources still in use at exit" not in line for line in logs.splitlines()):
            raise RuntimeError(logs[-6000:])
        if certificate is not None:
            roots = sorted(row["root"] for row in index["entries"] if row["route"] == "orbital_defense" and row["mode"] == "normal")
            markers = sorted(line.strip() for line in logs.splitlines() if line.startswith("RC7 CERTIFIED SOURCE "))
            if len(roots) != 2 or markers != [f"RC7 CERTIFIED SOURCE READY orbital_defense {root}" for root in roots]:
                raise RuntimeError("Native certified source entries not observed: " + str(markers))
            proof["certified_sources"]["actual_native_entry_roots_verified"] = roots
        if not all(p.read_bytes()==SENTINEL for p in protected):
            raise RuntimeError("An existing profile was overwritten")
        proof["isolated_export_entry_verified"]=True
        proof["native_windows_entry_verified"]=not args.pack_only
        timer.mark("extracted_entry_and_profile_proof")
        if args.pack_only:
            shutil.copyfile(pack,out/pack.name)
            (out/"Build.json").write_text(json.dumps(proof,indent=2)+"\n",encoding="utf-8")
            verify_matching_pack_copy(out, proof)
            print("RC7 L42 cyclic matching-editor pack smoke passed; not a native Windows build")
            timer.mark("copy_pack_and_manifest")
            timer.emit(out,proof)
            return
        for source,name in [("LICENSE.txt","Godot-LICENSE.txt"),("COPYRIGHT.txt","Godot-COPYRIGHT.txt")]:
            (dist/name).write_bytes(read_engine_notice(f"https://raw.githubusercontent.com/godotengine/godot/{VERSION}-stable/{source}"))
        (dist/"Credits.txt").write_text("Project Starfall: original project-created art and sound, AI-led development guided by human design and playtesting. Engine: Godot Engine contributors; see the bundled license and copyright notices.\n",encoding="utf-8")
        (dist/"Readme.txt").write_text("Project Starfall RC7 L42 Cyclic - experimental Windows x86-64 candidate\n\nExtract all files and launch ProjectStarfall.exe. Choose Campaign. This candidate uses L42 shared-base balance and certified recurring independent enemy flights in its own save namespace. Ordinary and prior private saves are untouched. For reproducible playtesting, campaign routes select from a bounded bank of qualified source seeds; this is not unrestricted random seed support. Extras / Test Lab offers nonbanking L42 balance comparison.\nThis candidate is for human testing, not final balance or native reference-PC performance sign-off.\n",encoding="utf-8")
        (dist/"Build.json").write_text(json.dumps(proof,indent=2)+"\n",encoding="utf-8")
        timer.mark("notices_and_manifest")
        archive=out/f"ProjectStarfall-RC7-L42-Cyclic-{commit[:12]}-Windows-x86_64.zip"
        inventory = staged_native_archive_inventory(dist, proof)
        with zipfile.ZipFile(archive,"w",zipfile.ZIP_DEFLATED) as z:
            for path in sorted(dist.iterdir()):
                z.write(path,path.name)
        verify_final_native_archive(archive, inventory)
        archive.with_suffix(".zip.sha256").write_text(f"{sha(archive)}  {archive.name}\n",encoding="ascii")
        timer.mark("archive_and_checksum")
        timer.emit(out,proof)
        print("RC7 L42 cyclic native Windows extracted entry verified:",archive.name)

if __name__=="__main__":
    main()

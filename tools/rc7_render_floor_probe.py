"""Optional, evidence-only renderer startup experiment for the exact native EXE.

The synthetic comparison pack has no Starfall game content or progression.
Never alter the shipped pack or select a graphics driver for actual players.
"""
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import statistics
import subprocess
import tempfile

from rc7_native_boot_measurement import READY, digest, observe_logged_process

MINIMAL_READY = "RC7 MINIMAL COMPARISON TITLE READY"


def isolated_env(root):
    for folder in ("data", "config", "cache", "local"):
        (root / folder).mkdir(parents=True, exist_ok=True)
    return dict(os.environ, APPDATA=str(root / "data"), LOCALAPPDATA=str(root / "local"),
                XDG_DATA_HOME=str(root / "data"), XDG_CONFIG_HOME=str(root / "config"),
                XDG_CACHE_HOME=str(root / "cache"))


def display_render_sections(source):
    """Use exactly the source viewport and renderer config, no autoloads."""
    sections = []
    for name in ("display", "rendering"):
        found = re.findall(rf"(?m)^\[{name}\]\n[\s\S]*?(?=^\[|\Z)", source)
        if len(found) != 1:
            raise RuntimeError(f"Expected one [{name}] section")
        sections.append(found[0].rstrip())
    return "\n\n".join(sections) + "\n"


def build_minimal_pack(godot, source_config, export_presets, work, output):
    project = work / "minimal-project"
    project.mkdir()
    sections = display_render_sections(source_config.read_text(encoding="utf-8"))
    (project / "project.godot").write_text(
        'config_version=5\n\n[application]\n\nconfig/name="RC7 Renderer Comparison"\n'
        'run/main_scene="res://comparison.tscn"\nconfig/features=PackedStringArray("4.7", "GL Compatibility")\n\n'
        + sections, encoding="utf-8")
    shutil.copyfile(export_presets, project / "export_presets.cfg")
    (project / "comparison.gd").write_text(
        'extends Control\n\nfunc _ready() -> void:\n\tvar button := Button.new()\n'
        '\tbutton.text = "Renderer comparison"\n\tadd_child(button)\n\tbutton.grab_focus()\n'
        '\tawait get_tree().process_frame\n\tawait get_tree().process_frame\n\tprint("' + MINIMAL_READY + '")\n', encoding="utf-8")
    (project / "comparison.tscn").write_text(
        '[gd_scene load_steps=2 format=3]\n\n[ext_resource type="Script" path="res://comparison.gd" id="1"]\n\n'
        '[node name="Comparison" type="Control"]\nlayout_mode = 0\nscript = ExtResource("1")\n', encoding="utf-8")
    native = work / "minimal-native"
    native.mkdir()
    pack = native / "ProjectStarfall.pck"
    env = isolated_env(work / "minimal-export-env")
    for name, args in (("import", ["--editor", "--import"]),
                       ("export", ["--export-pack", "Windows Desktop", str(pack)])):
        with (output / ("minimal-" + name + ".log")).open("wb") as log:
            subprocess.run([str(godot.resolve()), "--headless", "--path", str(project), *args],
                           env=env, cwd=project, stdout=log, stderr=subprocess.STDOUT, check=True)
    if not pack.is_file() or pack.stat().st_size == 0:
        raise RuntimeError("Synthetic pack missing")
    return pack, hashlib.sha256(sections.encode()).hexdigest()


def compare_renderer_floor(godot, exe, pack, proof, native_boot, root, output):
    if os.name != "nt" or digest(exe) != proof["exe_sha256"] or digest(pack) != proof["pack_sha256"]:
        raise RuntimeError("Wrong native renderer experiment package")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="rc7-render-floor-") as temp:
        work = Path(temp)
        minimal_pack, display_render_sha = build_minimal_pack(godot, root / "game/project.godot",
                                                               root / "game/export_presets.cfg", work, output)
        minimal_exe = minimal_pack.with_suffix(".exe")
        shutil.copyfile(exe, minimal_exe)
        if digest(minimal_exe) != proof["exe_sha256"]:
            raise RuntimeError("Different executable for synthetic comparison")
        variants = ["automatic", "headless"]
        if all(r.get("angle_fallback", False) for r in native_boot["results"]["graphical_fresh"]["samples"]):
            variants.insert(1, "explicit_angle")
        rows = {name: {"game": [], "minimal": []} for name in variants}
        for index in range(3):
            # Alternate actual/minimal and driver orders rather than biasing
            # all warm-up or shared driver cache effects toward one variant.
            for name in variants if index % 2 == 0 else reversed(variants):
                for kind in ("game", "minimal") if index % 2 == 0 else ("minimal", "game"):
                    run_exe, marker = (exe, READY) if kind == "game" else (minimal_exe, MINIMAL_READY)
                    with tempfile.TemporaryDirectory(prefix="rc7-render-sample-") as sample:
                        home = Path(sample)
                        log = home / "sample.log"
                        command = [str(run_exe.resolve()), "--audio-driver", "Dummy", "--quit-after", "60", "--log-file", str(log)]
                        if name == "headless":
                            command.insert(1, "--headless")
                        elif name == "explicit_angle":
                            command[1:1] = ["--rendering-driver", "opengl3_angle"]
                        row = observe_logged_process(command, isolated_env(home), run_exe.parent, log, marker)
                        if kind == "game" and row["entry_observed_ms"] is None:
                            raise RuntimeError("Initial game title entry marker missing")
                        shutil.copyfile(log, output / f"{name}-{kind}-{index}.log")
                        rows[name][kind].append(row)
                        print(f"RENDER FLOOR {name} {kind} {index} {row['ready_observed_ms']:.1f}ms live={row['ready_observed_while_running']}", flush=True)
        summary = {}
        for name, kinds in rows.items():
            # Non-matching drivers or an exit-only observation are not a
            # valid comparison. Preserve samples rather than infer a gain.
            renderer_lines = {r["renderer_line"] for cases in kinds.values() for r in cases}
            valid = all(r["ready_observed_while_running"] for cases in kinds.values() for r in cases)
            valid = valid and (name == "headless" or (len(renderer_lines) == 1 and None not in renderer_lines))
            if name == "explicit_angle":
                valid = valid and all("ANGLE" in (r["renderer_line"] or "") and not r["angle_fallback"] for cases in kinds.values() for r in cases)
            summary[name] = {"comparable": valid, "samples": kinds,
                             "median_ms": {kind: statistics.median(r["ready_observed_ms"] for r in cases) for kind, cases in kinds.items()} if valid else None}
        receipt = {"commit": proof["commit"], "tree": proof["tree"], "game_tree": proof["game_tree"],
                   "exe_sha256": proof["exe_sha256"], "game_pack_sha256": proof["pack_sha256"],
                   "minimal_pack_sha256": digest(minimal_pack), "display_render_settings_sha256": display_render_sha,
                   "note": "Observed logs, not first-pixel timing. Synthetic pack has a standard Control/Button only.", "results": summary}
        (output / "renderer-floor.json").write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    return receipt

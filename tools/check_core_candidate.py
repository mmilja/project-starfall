"""Verify the exact ordinary Core archive, with a synthetic older save."""
import hashlib
import os
import re
from pathlib import Path
import subprocess
import sys
import tempfile
import zipfile

import package_private_rc as private
from package_windows import PLAYTEST_README

ROOT = Path(__file__).resolve().parents[1]


def verify(archive: Path, commit: str, source_pack: bool = False) -> None:
    digest = hashlib.sha256(archive.read_bytes()).hexdigest()
    if archive.with_suffix(".zip.sha256").read_text().strip() != f"{digest}  {archive.name}":
        raise ValueError("Core candidate archive checksum mismatch")
    if archive.name != f"ProjectStarfall-RC5-{commit}-Windows-x86_64.zip":
        raise ValueError("Core candidate filename mismatch")
    expected = {"ProjectStarfall.exe", "ProjectStarfall.pck", "Build.txt", "Readme.txt",
                "Credits.txt", "Release-notes.txt", "Performance.md", "Godot-LICENSE.txt",
                "Godot-COPYRIGHT.txt", "Run-sheet.md"}
    godot = os.environ["GODOT_EDITOR"]
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        game = work / "game"
        game.mkdir()
        with zipfile.ZipFile(archive) as package:
            entries = package.infolist()
            if len(entries) != len(expected) or {item.filename for item in entries} != expected or any(not item.file_size for item in entries):
                raise ValueError("Unexpected Core archive content")
            package.extractall(game)
        if (game / "Build.txt").read_text().splitlines() != [commit, "RC5", f"Godot {version}", "Windows x86_64 release"]:
            raise ValueError("Build identity mismatch")
        for name in ("Run-sheet.md", "Release-notes.txt", "Performance.md"):
            if (game / name).read_bytes() != (ROOT / "docs/prototype/RC5-Core" / name).read_bytes():
                raise ValueError("Stale Core documentation " + name)
        if (game / "Readme.txt").read_bytes() != PLAYTEST_README.encode("utf-8"):
            raise ValueError("Stale or incorrect Core controls and tier readme")
        if (game / "Credits.txt").read_bytes() != (ROOT / "docs/prototype/O04/Credits.txt").read_bytes():
            raise ValueError("Asset provenance mismatch")
        print(f"Verified {archive.name} SHA-256 {digest}", flush=True)
        user = work / "profile"
        env = os.environ.copy()
        env.update(APPDATA=str(user), XDG_DATA_HOME=str(user))
        userdata = user / ("Godot" if os.name == "nt" else "godot") / "app_userdata" / "Project Starfall"
        userdata.mkdir(parents=True)
        (userdata / "r40c-package-synthetic").touch()
        subprocess.run([godot, "--headless", "--path", str(ROOT / "game"), "--script",
                        str(ROOT / "tools/r40c_seed_legacy.gd")], env=env, check=True, timeout=60)
        old = (userdata / "profile.save").read_bytes()
        command = ([godot, "--main-pack", str(game / "ProjectStarfall.pck"), "--headless"]
                   if source_pack else [str(game / "ProjectStarfall.exe"), "--audio-driver", "Dummy"])
        subprocess.run([*command, "--fixed-fps", "60", "--log-file", str(work / "core.log"),
                                 "--", "--verify-private-rc"], cwd=game, env=env, check=True, timeout=600)
        log = (work / "core.log").read_text(encoding="utf-8", errors="replace")
        markers = [private.MARKER, private.PAGE_MARKER, private.FIT_MARKER, private.SETTINGS_MARKER,
                   private.HUD_MARKER, private.PRACTICE_MARKER, private.LAB_MARKER, private.LAB_BOSS_MARKER,
                   private.TIER_MARKER, private.INTEGRATED_MARKER, private.FULL_MODES_MARKER,
                   private.FINAL_PACING_MARKER, private.STRATEGY_MARKER, private.TITLE_VERSION_MARKER, "R40b CORE DEFAULT READY",
                   "R45 primary action, fixed Lab footer and four mode IDs passed",
                   "R45 actual menu horizontal layout and fixed footer bounds passed",
                   "R46c actual 24 boss routes compact salvage and secondary readout passed",
                   "A22 actual title glyphs, 18 role hulls and 12 terminal hull assets verified"]
        if not source_pack:
            markers.append(private.DISPLAY_MARKER)
            if env.get("STARFALL_CORE_CAPTURES"):
                for sector in ("orbital_defense", "dead_colony", "crimson_nebula", "the_hive", "event_horizon", "final_armada"):
                    markers.append("S20 actual visible sector capture " + sector)
        if not all(x in log for x in markers) or "SCRIPT ERROR:" in log or re.search(r"^ERROR:(?! [0-9]+ resources still in use at exit)", log, re.MULTILINE):
            raise RuntimeError(log[-6000:])
        subprocess.run([godot, "--headless", "--path", str(ROOT / "game"), "--script",
                        str(ROOT / "tools/r40c_seed_legacy.gd"), "--", "--verify-migrated"],
                       env=env, check=True, timeout=60)
        if (userdata / "profile.save").read_bytes() != old or not (userdata / "core/settings.save").is_file() or not (userdata / "core/campaign.save").is_file():
            raise RuntimeError("Core migration or original-byte preservation failed")
        if (userdata / "private_core/settings.save").exists() or (userdata / "private_core_editor/settings.save").exists():
            raise RuntimeError("Ordinary entry touched private isolation")
        print("R40c extracted Core entry, native display, migration and 24+24 nonbanking Lab proof passed" if not source_pack else
              "R40c extracted Core PCK migration and 24+24 nonbanking Lab proof passed", flush=True)
        print("A22 exact RC5 package readme and source identity verified", flush=True)
        print("R45 primary action, fixed Lab footer and four mode IDs passed", flush=True)
        print("R45 actual menu horizontal layout and fixed footer bounds passed", flush=True)
        print("R46c actual 24 boss routes compact salvage and secondary readout passed", flush=True)
        print(private.STRATEGY_MARKER, flush=True)
        print(private.TITLE_VERSION_MARKER, flush=True)
        print("A22 actual title glyphs, 18 role hulls and 12 terminal hull assets verified", flush=True)
        if not source_pack and env.get("STARFALL_CORE_CAPTURES"):
            print("S20 native six visible strategic sector captures passed", flush=True)


if __name__ == "__main__":
    verify(Path(sys.argv[1]), sys.argv[2], "--source-pack" in sys.argv[3:])

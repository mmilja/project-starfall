"""Export and archive the Windows x86-64 prototype candidate."""

import argparse
import hashlib
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path


GODOT_VERSION = "4.7.2"
GODOT_SOURCE = f"https://raw.githubusercontent.com/godotengine/godot/{GODOT_VERSION}-stable"
PROJECT_ROOT = Path(__file__).resolve().parents[1]
PLAYTEST_README = r"""Project Starfall | O04 Phase O Windows x64 candidate

Extract all files together, then open ProjectStarfall.exe. Choose Combat run to
launch, Hangar to equip modules, or Settings for display modes, playfield, controls, visual accessibility and audio.
Choose Loadout Trials to compare three authored scenarios with a temporary loaner or your owned build. Retry repeats the setup; bests are separate by field and gear category. A banked Dead Colony clear opens the optional Derelict Belt mission in Sector Select. Spare Breaker Rig’s winch to recover Anchor Shot; the first banked mission clear unlocks Belt Salvager. A banked original clear opens its remix. Choose an ordinary launch or optional
mastery objective on the remix briefing. Missed goals never prevent normal victory. Choose Classic or Wide on supported briefs; each has its own best score, with shared campaign progression. Hold/Toggle fire and 100–175% UI scale are available in Options.
Steer with horizontal mouse movement, A/D or arrow keys. Fire with left click or
Space, launch a missile with middle click or X, and shield with right click or
Shift. Press Esc to pause. Build.txt identifies the source and engine version.

Windows stores progress in %APPDATA%\Godot\app_userdata\Project Starfall. Extract each update into a fresh folder and launch it under the same Windows account. The game opens the existing profile, including older Orbital Defense saves, and tries profile.save.bak if the primary is missing or damaged. A failed victory save stays pending on the results screen. Keep the game open and choose Retry Save after freeing disk space or restoring write access.
"""


def package(godot: str, output_dir: Path) -> Path:
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if not version.startswith(f"{GODOT_VERSION}.stable"):
        raise ValueError(f"Expected Godot {GODOT_VERSION} stable, found {version}")

    commit = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=PROJECT_ROOT, text=True).strip()
    output_dir.mkdir(parents=True, exist_ok=True)
    project_args = [godot, "--headless", "--path", str(PROJECT_ROOT / "game")]
    subprocess.run([*project_args, "--editor", "--import"], check=True)
    with tempfile.TemporaryDirectory(dir=output_dir) as temporary_dir:
        staging = Path(temporary_dir)
        executable = staging / "ProjectStarfall.exe"
        subprocess.run(
            [*project_args, "--export-release", "Windows Desktop", str(executable)],
            check=True,
        )
        pack = executable.with_suffix(".pck")
        archive = staging / f"ProjectStarfall-O04-{commit}-Windows-x86_64.zip"
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zipped:
            zipped.write(executable, executable.name)
            zipped.write(pack, pack.name)
            zipped.writestr("Readme.txt", PLAYTEST_README)
            zipped.writestr("Build.txt", f"{commit}\nO04\nGodot {version}\nWindows x86_64 release\n")
            zipped.write(PROJECT_ROOT / "docs/prototype/O04/Run-sheet.md", "Run-sheet.md")
            zipped.write(PROJECT_ROOT / "docs/prototype/Phase-F-run-sheet.md", "Phase-F-run-sheet.md")
            zipped.write(PROJECT_ROOT / "docs/prototype/Phase-E-run-sheet.md", "Phase-E-run-sheet.md")
            for name in ("Credits.txt", "Release-notes.txt", "Performance.md"):
                zipped.write(PROJECT_ROOT / "docs/prototype/O04" / name, name)
            for source, name in [("LICENSE.txt", "Godot-LICENSE.txt"), ("COPYRIGHT.txt", "Godot-COPYRIGHT.txt")]:
                with urllib.request.urlopen(f"{GODOT_SOURCE}/{source}", timeout=30) as response:
                    zipped.writestr(name, response.read())
        result = archive.replace(output_dir / archive.name)
        digest = hashlib.sha256(result.read_bytes()).hexdigest()
        result.with_suffix(".zip.sha256").write_text(f"{digest}  {result.name}\n", encoding="ascii")
        return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="path to the Godot editor executable")
    parser.add_argument("--output-dir", type=Path, default=PROJECT_ROOT / "builds")
    arguments = parser.parse_args()
    print(package(arguments.godot, arguments.output_dir.resolve()))

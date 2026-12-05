"""Export and archive the Windows x86-64 movement playtest."""

import argparse
import subprocess
import tempfile
import urllib.request
import zipfile
from pathlib import Path


GODOT_VERSION = "4.7.2"
GODOT_SOURCE = f"https://raw.githubusercontent.com/godotengine/godot/{GODOT_VERSION}-stable"
PROJECT_ROOT = Path(__file__).resolve().parents[1]
ZIP_NAME = "ProjectStarfall-PhaseA-Windows-x86_64.zip"
PLAYTEST_README = """Project Starfall | Orbital Defense movement playtest

Extract the ZIP to a new folder and open ProjectStarfall.exe on Windows x86-64.
Keep ProjectStarfall.pck beside the executable.

Steer with A/D, the arrow keys, or horizontal mouse movement.
Fire with Space or the left mouse button.
Press Esc to pause or choose a flight profile.
Press R to restart and H to toggle hitboxes.

Run the three drill beats and record the results screen after each condition.
Use the same profile selector and repeat with the other steering device.
"""


def package(godot: str, output_dir: Path) -> Path:
    version = subprocess.check_output([godot, "--version"], text=True).strip()
    if not version.startswith(f"{GODOT_VERSION}.stable"):
        raise ValueError(f"Expected Godot {GODOT_VERSION} stable, found {version}")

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
        archive = staging / ZIP_NAME
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zipped:
            zipped.write(executable, executable.name)
            zipped.write(pack, pack.name)
            zipped.writestr("Readme.txt", PLAYTEST_README)
            for source, name in [("LICENSE.txt", "Godot-LICENSE.txt"), ("COPYRIGHT.txt", "Godot-COPYRIGHT.txt")]:
                with urllib.request.urlopen(f"{GODOT_SOURCE}/{source}", timeout=30) as response:
                    zipped.writestr(name, response.read())
        return archive.replace(output_dir / ZIP_NAME)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default="godot", help="path to the Godot editor executable")
    parser.add_argument("--output-dir", type=Path, default=PROJECT_ROOT / "builds")
    arguments = parser.parse_args()
    print(package(arguments.godot, arguments.output_dir.resolve()))

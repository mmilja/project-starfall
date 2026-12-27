"""Export and archive the Windows x86-64 prototype candidate."""

import argparse
import hashlib
import subprocess
import tempfile
import time
import urllib.error
import urllib.request
import zipfile
from pathlib import Path


GODOT_VERSION = "4.7.2"
GODOT_SOURCE = f"https://raw.githubusercontent.com/godotengine/godot/{GODOT_VERSION}-stable"
PROJECT_ROOT = Path(__file__).resolve().parents[1]
PLAYTEST_README = r"""Project Starfall | Core RC5 Windows x64 candidate

Extract all files together, then open ProjectStarfall.exe. Choose Campaign
to start Normal, replay an unlocked sector, or access the other campaigns
after genuine completion. Hangar previews equipment. Settings includes
display, controls, accessibility and audio. Extras includes hands-on flight
practice and a nonbanking Test Lab for all four modes and bosses.

Classic playfield; fullscreen/windowed options change display framing only.
Steer with mouse, A/D or arrow keys. Left click/Space fires primary; right
click/X fires secondary. Shield pickups are passive (up to three). Unshielded
damage lowers your weapon tier; a hit at tier one ends the sortie. Normal
and Normal Bullet Hell support tiers 1–20; Expert and Expert Bullet Hell
support tiers 1–30. Expected upper ranks remain 10 and 15 respectively, not
a mandatory goal. Each sector has its own starting tier. Evolution is only
a future design proposal; ranks never reset through evolution in RC5. On
genuine campaign continuation, a higher earned rank is retained; standalone
replay uses its defined entry rank.
Press Esc to pause. Build.txt identifies the source and engine version.

Core progress and settings are stored separately under
%APPDATA%\Godot\app_userdata\Project Starfall\core.
A validated older profile.save or backup is read once, leaving old bytes
untouched, and meaningful owned gear, records and settings migrate. A corrupt
profile is not silently reset. A failed victory save stays pending; choose
Retry Save after restoring write access. Extract updates into fresh folders.
This is an engineering candidate, not a public release.
"""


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
        archive = staging / f"ProjectStarfall-RC5-{commit}-Windows-x86_64.zip"
        with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as zipped:
            zipped.write(executable, executable.name)
            zipped.write(pack, pack.name)
            zipped.writestr("Readme.txt", PLAYTEST_README)
            zipped.writestr("Build.txt", f"{commit}\nRC5\nGodot {version}\nWindows x86_64 release\n")
            zipped.write(PROJECT_ROOT / "docs/prototype/RC5-Core/Run-sheet.md", "Run-sheet.md")
            zipped.write(PROJECT_ROOT / "docs/prototype/O04/Credits.txt", "Credits.txt")
            for name in ("Release-notes.txt", "Performance.md"):
                zipped.write(PROJECT_ROOT / "docs/prototype/RC5-Core" / name, name)
            for source, name in [("LICENSE.txt", "Godot-LICENSE.txt"), ("COPYRIGHT.txt", "Godot-COPYRIGHT.txt")]:
                zipped.writestr(name, read_engine_notice(f"{GODOT_SOURCE}/{source}"))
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

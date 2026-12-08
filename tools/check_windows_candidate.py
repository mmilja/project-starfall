"""Verify the extracted release and its normal title with an isolated Windows profile."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile


def verify(archive: Path, commit: str) -> None:
    driver = Path(__file__).with_name("access_smoke.gd").resolve()
    with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory(
        prefix="Starfall-Phase-G-", dir=os.environ["APPDATA"]
    ) as profile_folder:
        game = Path(folder)
        profile = Path(profile_folder)
        with zipfile.ZipFile(archive) as package:
            package.extractall(game)
        build = (game / "Build.txt").read_text().splitlines()
        version = subprocess.check_output([os.environ["GODOT_EDITOR"], "--version"], text=True).strip()
        if (archive.name != f"ProjectStarfall-Phase-G-{commit}-Windows-x86_64.zip"
                or not version.startswith("4.7.2.stable.")
                or build != [commit, "Phase G", f"Godot {version}", "Windows x86_64 release"]):
            raise ValueError("Candidate build identity mismatch")
        # Keep the test out of the player's normal save directory.
        def select_profile(directory: Path) -> None:
            (game / "override.cfg").write_text(
                '[application]\nconfig/use_custom_user_dir=true\n'
                f'config/custom_user_dir_name="{directory.name}"\n'
            )

        select_profile(profile)

        def launch(label: str, *args: str, scripted: bool = False) -> None:
            log = game / f"{label}.log"
            # The release template ignores --script. Load the extracted PCK
            # with the matching standard engine for the instrumented launches.
            command = ([os.environ["GODOT_EDITOR"], "--main-pack", str(game / "ProjectStarfall.pck")]
                       if scripted else [str(game / "ProjectStarfall.exe")])
            subprocess.run(
                [*command, "--headless", "--fixed-fps", "60",
                 "--log-file", str(log), *args], cwd=game, check=True, timeout=60
            )
            result = log.read_text(encoding="utf-8")
            if "Godot Engine" not in result or "ERROR:" in result:
                raise RuntimeError(f"{label}: {result}")
            print(f"Passed {label}", flush=True)

        launch("fresh-title", "--quit-after", "120")
        save = profile / "profile.save"
        if not save.is_file():
            raise RuntimeError("Fresh title failed to create the isolated profile")
        installed = str(driver.with_name("installed_profile_smoke.gd"))
        for version in ("v1", "v2"):
            with tempfile.TemporaryDirectory(prefix="Starfall-H03-", dir=profile.parent) as isolated:
                previous = Path(isolated)
                select_profile(previous)
                (previous / "h03-synthetic").touch()
                def inspect(mode: str) -> None:
                    launch(f"{version}-{mode}", "--script", installed, "--", version, mode, scripted=True)

                inspect("seed")
                primary = previous / "profile.save"
                (previous / "previous-install.fixture").replace(primary)
                launch(f"{version}-upgrade-title", "--quit-after", "120")
                inspect("inventory")
                backup = primary.with_suffix(".save.bak")
                primary.replace(backup)
                primary.write_bytes(b"interrupted")
                launch(f"{version}-backup-title", "--quit-after", "120")
                inspect("fly")
                launch(f"{version}-banked-title", "--quit-after", "120")
                inspect("reopen")
        select_profile(profile)
        launch("sector-launch-and-settings", "--script", str(driver), scripted=True)
        progression = str(driver.with_name("combat_opening_waves_smoke.gd"))
        for flag in ("--d07", "--d07-relaunch"):
            launch(flag[2:], "--script", progression, "--", flag, scripted=True)
        launch("crimson-campaign", "--script", str(driver.with_name("crimson_nebula_smoke.gd")), "--", "--campaign", scripted=True)
        launch("hive-campaign", "--script", str(driver.with_name("relay_pod_smoke.gd")), scripted=True)
        launch("profile-migration", "--script", str(driver.with_name("local_profile_smoke.gd")), scripted=True)
        campaign = str(driver.with_name("campaign_smoke.gd"))
        for label, flags in (("starter", []), ("older", ["--older"])):
            launch(label, "--script", campaign, "--", *flags, scripted=True)
            launch(label + "-replay", "--script", campaign, "--", *flags, "--replay", scripted=True)
        launch("returning", "--script", campaign, "--", "--returning", scripted=True)
        # Interrupt the primary after preserving the known remapped settings.
        shutil.copyfile(save, save.with_suffix(".save.bak"))
        save.write_bytes(b"bad")
        launch("recovered-title", "--quit-after", "120")
        launch("recovered-settings-and-input", "--script", str(driver), "--", "--relaunch", scripted=True)


if __name__ == "__main__":
    verify(Path(sys.argv[1]), sys.argv[2])

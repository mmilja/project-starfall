"""Verify the extracted release and its normal title with an isolated Windows profile."""
import hashlib
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import zipfile


def verify(archive: Path, commit: str) -> None:
    pinned_h05 = commit == "08146507e894302f5eff68a4b84877039940b6fc"
    label = "H04" if pinned_h05 else ("J05" if archive.name.startswith("ProjectStarfall-J05-") else "I05")
    if archive.name.startswith("ProjectStarfall-K05-"):
        label = "K05"
    if archive.name.startswith("ProjectStarfall-L04-"):
        label = "L04"
    if archive.name.startswith("ProjectStarfall-M06-"):
        label = "M06"
    if archive.name.startswith("ProjectStarfall-N05-"):
        label = "N05"
    if archive.name.startswith("ProjectStarfall-O04-"):
        label = "O04"
    phase_j = label in ("J05", "K05", "L04", "M06", "N05", "O04")
    driver = Path(__file__).with_name("access_smoke.gd").resolve()
    with tempfile.TemporaryDirectory() as folder, tempfile.TemporaryDirectory(
        prefix=f"Starfall-{label}-", dir=os.environ["APPDATA"]
    ) as profile_folder:
        game = Path(folder)
        profile = Path(profile_folder)
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        if archive.with_suffix(".zip.sha256").read_text().strip() != f"{digest}  {archive.name}":
            raise ValueError("Candidate archive checksum mismatch")
        with zipfile.ZipFile(archive) as package:
            expected = {"ProjectStarfall.exe", "ProjectStarfall.pck", "Build.txt", "Readme.txt",
                        "Credits.txt", "Release-notes.txt", "Performance.md", "Godot-LICENSE.txt",
                        "Godot-COPYRIGHT.txt", "Run-sheet.md", "Phase-F-run-sheet.md", "Phase-E-run-sheet.md"}
            entries = package.infolist()
            if (len(entries) != len(expected) or {item.filename for item in entries} != expected
                    or any(item.file_size == 0 for item in entries)):
                raise ValueError("Unexpected candidate archive contents")
            package.extractall(game)
        if not pinned_h05:
            source = Path(__file__).resolve().parents[1] / "docs/prototype" / label
            for name in ("Run-sheet.md", "Credits.txt", "Release-notes.txt", "Performance.md"):
                if (game / name).read_bytes() != (source / name).read_bytes():
                    raise ValueError(f"Stale candidate document {name}")
            if f"{label} Phase {label[0]}" not in (game / "Readme.txt").read_text():
                raise ValueError("Stale candidate readme")
        build = (game / "Build.txt").read_text().splitlines()
        version = subprocess.check_output([os.environ["GODOT_EDITOR"], "--version"], text=True).strip()
        if (archive.name != f"ProjectStarfall-{label}-{commit}-Windows-x86_64.zip"
                or not version.startswith("4.7.2.stable.")
                or build != [commit, label, f"Godot {version}", "Windows x86_64 release"]):
            raise ValueError("Candidate build identity mismatch")
        print(f"Verified {archive.name} SHA-256 {digest}", flush=True)
        # Keep the test out of the player's normal save directory.
        def select_profile(directory: Path) -> None:
            (game / "override.cfg").write_text(
                '[application]\nconfig/use_custom_user_dir=true\n'
                f'config/custom_user_dir_name="{directory.name}"\n'
            )

        select_profile(profile)

        def launch(label: str, *args: str, scripted: bool = False, native: bool = False, timeout_seconds: int = 60) -> None:
            log = game / f"{label}.log"
            # The release template ignores --script. Load the extracted PCK
            # with the matching standard engine for the instrumented launches.
            command = ([os.environ["GODOT_EDITOR"], "--main-pack", str(game / "ProjectStarfall.pck")]
                       if scripted else [str(game / "ProjectStarfall.exe")])
            subprocess.run(
                [*command, *(["--audio-driver", "Dummy"] if native else ["--headless"]), "--fixed-fps", "60",
                 "--log-file", str(log), *args], cwd=game, check=True, timeout=timeout_seconds
            )
            result = log.read_text(encoding="utf-8")
            if "Godot Engine" not in result or "ERROR:" in result:
                raise RuntimeError(f"{label}: {result}")
            print(f"Passed {label}", flush=True)

        launch("fresh-title", "--quit-after", "120", native=True)
        save = profile / "profile.save"
        if not save.is_file():
            raise RuntimeError("Fresh title failed to create the isolated profile")
        launch("native-logical-size", "--resolution", "720x960", "--quit-after", "120", native=True)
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
        with tempfile.TemporaryDirectory(prefix="Starfall-Hangar-", dir=profile.parent) as isolated:
            select_profile(Path(isolated))
            launch("extracted-hangar", "--script", str(driver.with_name("hangar_smoke.gd")), scripted=True)
        select_profile(profile)
        progression = str(driver.with_name("combat_opening_waves_smoke.gd"))
        for flag in ("--d07", "--d07-relaunch"):
            launch(flag[2:], "--script", progression, "--", flag, scripted=True)
        launch("crimson-campaign", "--script", str(driver.with_name("crimson_nebula_smoke.gd")), "--", "--campaign", scripted=True)
        launch("hive-campaign", "--script", str(driver.with_name("relay_pod_smoke.gd")), scripted=True)
        launch("profile-migration", "--script", str(driver.with_name("local_profile_smoke.gd")), scripted=True)
        campaign = str(driver.with_name("campaign_smoke.gd"))
        for scenario, flags in (("starter", [] if pinned_h05 else ["--i05"]), ("older", ["--older"])):
            launch(scenario, "--script", campaign, "--", *flags, scripted=True)
            launch(scenario + "-replay", "--script", campaign, "--", *flags, "--replay", scripted=True)
        launch("returning", "--script", campaign, "--", "--returning", scripted=True)
        launch("older-mixed-input", "--script", campaign, "--", "--older", "--mixed", scripted=True)
        if not pinned_h05:
            for script, reopen in (("remix_smoke.gd", "--reopen-remix"), ("i04_appearance_smoke.gd", "--reopen")):
                pilot = str(driver.with_name(script))
                launch(script, "--script", pilot, scripted=True)
                launch(script + "-reopen", "--script", pilot, "--", reopen, scripted=True)
        if phase_j:
            for script, flags in (("j02_remix_smoke", []), ("j02_remix_smoke", ["--reopen"]),
                                  ("j03_equipment_smoke", []),
                                  ("j04_appearance_smoke", []), ("j04_appearance_smoke", ["--reopen"])):
                launch(script + "".join(flags), "--script", str(driver.with_name(script + ".gd")),
                       "--", *flags, scripted=True)
        if label in ("K05", "L04", "M06", "N05", "O04"):
            for flags in ([], ["--migrated"]):
                launch("six-remix-selector" + "".join(flags), "--script", str(driver.with_name("k02_remix_smoke.gd")),
                       "--", *flags, scripted=True)
            launch("original-armada-payoff", "--script", str(driver.with_name("k05_original_smoke.gd")), scripted=True)
        if label in ("L04", "M06", "N05", "O04"):
            # Reuse the two actual Phase I objective flights and cold reopen above.
            launch("phase-l-chain-j02", "--script", str(driver.with_name("j02_remix_smoke.gd")), "--", "--l04-chain", scripted=True)
            launch("phase-l-chain-j02-reopen", "--script", str(driver.with_name("j02_remix_smoke.gd")), "--", "--l04-chain", "--reopen", scripted=True)
            launch("phase-l-chain-k02", "--script", str(driver.with_name("k02_remix_smoke.gd")), "--", "--l04-chain", scripted=True)
            launch("phase-l-chain-ending", "--script", str(driver.with_name("k05_original_smoke.gd")), "--", "--l04-chain", scripted=True)
            launch("objective-boundaries", "--script", str(driver.with_name("l01_objective_smoke.gd")), scripted=True)
            launch("campaign-handoff", "--script", str(driver.with_name("l02_handoff_smoke.gd")), scripted=True)
            launch("mastery-hangar", "--resolution", "720x960", "--script", str(driver.with_name("l03_hangar_smoke.gd")), scripted=True, native=True)
            visual = str(driver.with_name("j04_appearance_smoke.gd"))
            launch("phase-l-chain-appearance", "--resolution", "720x960", "--script", visual,
                   "--", "--l04-chain", "--capture", scripted=True, native=True)
            launch("phase-l-chain-appearance-reopen", "--resolution", "720x960", "--script", visual,
                   "--", "--l04-chain", "--reopen", scripted=True, native=True)
            # The named historical L04 archive predates the shared Options view.
            # All subsequent L04-stamped candidates must exercise the M01 boundary.
            if commit != "232513aefea78fbe0d31e399c8f9fc50d604fb24":
                preferences = str(driver.with_name("m01_preferences_smoke.gd"))
                launch("options-preferences", "--resolution", "540x720", "--script", preferences,
                       "--", "--capture", scripted=True, native=True)
                launch("options-preferences-reopen", "--resolution", "540x720", "--script", preferences,
                       "--", "--reopen", scripted=True, native=True)
                if os.environ.get("STARFALL_M01_CAPTURES"):
                    captures = Path(os.environ["STARFALL_M01_CAPTURES"])
                    captures.mkdir(parents=True, exist_ok=True)
                    for page in ("display", "playfield", "controls", "accessibility", "audio"):
                        name = f"m01-{page}.png"
                        shutil.copyfile(profile / name, captures / name)
            # M02 comes after the named L04 and the M01 intermediate package.
            if commit not in ("232513aefea78fbe0d31e399c8f9fc50d604fb24",
                              "1e03ce9b2d6e88ed14586fb846d28e3bc4a25c10"):
                display_pilot = str(driver.with_name("m02_display_smoke.gd"))
                launch("display-modes-and-recovery", "--resolution", "540x720", "--script", display_pilot,
                       scripted=True, native=True, timeout_seconds=110)
                launch("display-relaunch", "--resolution", "540x720", "--script", display_pilot,
                       "--", "--reopen", scripted=True, native=True)
            # M03 adds the live Flat/centered-field contract. Older exact
            # named/intermediate L04 builds intentionally retain Shallow.
            if commit not in ("232513aefea78fbe0d31e399c8f9fc50d604fb24",
                              "1e03ce9b2d6e88ed14586fb846d28e3bc4a25c10",
                              "21d04ff5dddde3dd4426fbfb4d6dbfcedebd389e"):
                field_pilot = str(driver.with_name("m03_field_smoke.gd"))
                launch("flat-and-wide-field", "--script", field_pilot, "--", "--capture",
                       scripted=True, native=True)
                if os.environ.get("STARFALL_M03_CAPTURES"):
                    captures = Path(os.environ["STARFALL_M03_CAPTURES"])
                    captures.mkdir(parents=True, exist_ok=True)
                    for name in ("m03-field-classic.png", "m03-field-wide.png"):
                        shutil.copyfile(profile / name, captures / name)
            # M04: representative public Wide routes, field-specific records
            # and actual Options/Retry in the packaged candidate.
            if commit not in ("232513aefea78fbe0d31e399c8f9fc50d604fb24",
                              "1e03ce9b2d6e88ed14586fb846d28e3bc4a25c10",
                              "21d04ff5dddde3dd4426fbfb4d6dbfcedebd389e",
                              "d4a8bebbc21912d4db7e768da930eef6e6b8f503"):
                for pilot in ("m04_colony_smoke", "m04_remix_smoke", "m04_formation_smoke"):
                    launch(pilot, "--script", str(driver.with_name(pilot + ".gd")), scripted=True)
                launch("m04-field-options-retry", "--resolution", "540x720", "--script",
                       str(driver.with_name("m04_field_choice_smoke.gd")), scripted=True, native=True)
            # M05a accessibility, actual outcome feedback and matching overlap captures.
            if commit not in ("232513aefea78fbe0d31e399c8f9fc50d604fb24",
                              "1e03ce9b2d6e88ed14586fb846d28e3bc4a25c10",
                              "21d04ff5dddde3dd4426fbfb4d6dbfcedebd389e",
                              "d4a8bebbc21912d4db7e768da930eef6e6b8f503",
                              "8fd3a5c50b43ad881e80cb9a7220ef80e88e577c"):
                for pilot in ("m05a_accessibility_smoke", "m05a_salvage_smoke"):
                    launch(pilot, "--resolution", "540x720", "--script",
                           str(driver.with_name(pilot + ".gd")), "--", "--capture",
                           scripted=True, native=True, timeout_seconds=90)
                if os.environ.get("STARFALL_M05A_CAPTURES"):
                    captures = Path(os.environ["STARFALL_M05A_CAPTURES"])
                    captures.mkdir(parents=True, exist_ok=True)
                    for name in ("preview", "classic", "wide", "overlap-classic-standard",
                                 "overlap-classic-low", "overlap-wide-standard", "overlap-wide-low",
                                 "salvage-0", "salvage-1", "salvage-2", "salvage-pending"):
                        shutil.copyfile(profile / f"m05a-{name}.png", captures / f"m05a-{name}.png")
            # M05b actual unhandled keyboard/mouse edges, remap and Retry.
            if commit not in ("232513aefea78fbe0d31e399c8f9fc50d604fb24",
                              "1e03ce9b2d6e88ed14586fb846d28e3bc4a25c10",
                              "21d04ff5dddde3dd4426fbfb4d6dbfcedebd389e",
                              "d4a8bebbc21912d4db7e768da930eef6e6b8f503",
                              "8fd3a5c50b43ad881e80cb9a7220ef80e88e577c",
                              "3cf27a1821bf3668aef0c73c9022d1c5a44e9e65",
                              "867bdf09a56c464aa3e6dd476cf8a0a3d34e1e21",
                              "75cdc6d9fba9f11f693f5e1ee20405966da08ae4"):
                launch("m05b-hold-toggle", "--resolution", "540x720", "--script",
                       str(driver.with_name("m05b_fire_smoke.gd")), scripted=True, native=True)
                launch("m05b-cold-toggle", "--resolution", "540x720", "--script",
                       str(driver.with_name("m05b_fire_smoke.gd")), "--", "--reopen",
                       scripted=True, native=True)
            if os.environ.get("STARFALL_L04_CAPTURES"):
                captures = Path(os.environ["STARFALL_L04_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for name in ("l04-mastery-normal.png", "l04-mastery-reduced.png"):
                    shutil.copyfile(profile / name, captures / name)
        if label in ("M06", "N05", "O04"):
            for pilot in ("m06_original_smoke", "m06_remix_smoke", "m06_branch_smoke"):
                launch(pilot, "--script", str(driver.with_name(pilot + ".gd")), scripted=True, timeout_seconds=180)
            # N01a adds internal Belt threats, not a public route.
            if commit != "ce4e2185c815703ef332d8c00f32ac734eb1370e":
                launch("n01a-belt-threats", "--resolution", "540x720", "--script",
                       str(driver.with_name("n01a_belt_smoke.gd")), "--", "--capture",
                       scripted=True, native=True, timeout_seconds=90)
                if os.environ.get("STARFALL_N01A_CAPTURES"):
                    captures = Path(os.environ["STARFALL_N01A_CAPTURES"])
                    captures.mkdir(parents=True, exist_ok=True)
                    for field in ("classic", "wide"):
                        for cue in ("tether-warning", "tether-live", "barge-warning", "barge-release"):
                            name = f"n01a-{cue}-{field}.png"
                            shutil.copyfile(profile / name, captures / name)
        if label in ("M06", "N05", "O04") and commit not in ("ce4e2185c815703ef332d8c00f32ac734eb1370e",
                                                "4d312429c3c0753b9bb2c55ced47dc450910e830"):
            launch("n01b-jammer", "--resolution", "540x720", "--script",
                   str(driver.with_name("n01b_jammer_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=120)
            if os.environ.get("STARFALL_N01B_CAPTURES"):
                captures = Path(os.environ["STARFALL_N01B_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("rook-normal", "rook-jammed", "mixed", "mixed-high-contrast",
                                "courier_call-normal", "courier_call-jammed", "grappler-normal",
                                "grappler-jammed", "salvage_barge-normal", "salvage_barge-jammed"):
                        name = f"n01b-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
        if label in ("M06", "N05", "O04") and commit not in ("ce4e2185c815703ef332d8c00f32ac734eb1370e",
                                                "4d312429c3c0753b9bb2c55ced47dc450910e830",
                                                "495a059b811e0647f55af69c1914ecae4e1419c6"):
            launch("n02-belt-route", "--resolution", "540x720", "--script",
                   str(driver.with_name("n02_belt_route_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=150)
            if os.environ.get("STARFALL_N02_CAPTURES"):
                captures = Path(os.environ["STARFALL_N02_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("debris", "jammer", "overlap"):
                        name = f"n02-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
        if label in ("M06", "N05", "O04") and commit not in ("ce4e2185c815703ef332d8c00f32ac734eb1370e",
                                                "4d312429c3c0753b9bb2c55ced47dc450910e830",
                                                "495a059b811e0647f55af69c1914ecae4e1419c6",
                                                "bff39d094f30d287a9d6a105d312aa23ca793427"):
            launch("n03-breaker-rig", "--resolution", "540x720", "--script",
                   str(driver.with_name("n03_breaker_rig_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=180)
            if os.environ.get("STARFALL_N03_CAPTURES"):
                captures = Path(os.environ["STARFALL_N03_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("warning", "sweep", "open"):
                        name = f"n03-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
        if label in ("M06", "N05", "O04") and commit not in ("ce4e2185c815703ef332d8c00f32ac734eb1370e",
                                                "4d312429c3c0753b9bb2c55ced47dc450910e830",
                                                "495a059b811e0647f55af69c1914ecae4e1419c6",
                                                "bff39d094f30d287a9d6a105d312aa23ca793427",
                                                "9b4349ea73d38f639b6b9f99bc507862f9273bf6"):
            launch("n04-anchor-shot", "--resolution", "540x720", "--script",
                   str(driver.with_name("n04_anchor_shot_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=150)
            if os.environ.get("STARFALL_N04_CAPTURES"):
                captures = Path(os.environ["STARFALL_N04_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("arming", "ready"):
                        name = f"n04-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
        if label in ("N05", "O04"):
            launch("n05-public-belt", "--resolution", "540x720", "--script",
                   str(driver.with_name("n05_public_belt_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=180)
            if os.environ.get("STARFALL_N05_CAPTURES"):
                captures = Path(os.environ["STARFALL_N05_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("briefing", "jammer", "jammer-standard", "overlap", "overlap-standard", "boss-warning", "results", "anchor-arming", "anchor-ready"):
                        name = f"n05-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
        if label in ("N05", "O04") and commit != "645fb0affa5bedd763a47c6e38b8209456845bf6":
            launch("o01-trial-snapshots", "--script",
                   str(driver.with_name("o01_trial_snapshot_smoke.gd")), scripted=True, timeout_seconds=90)
        if label in ("N05", "O04") and commit not in ("645fb0affa5bedd763a47c6e38b8209456845bf6",
                                                "ee6f8bd6aee2c7a2c3c6d431e1a1885473a9b38f"):
            launch("o02-authored-trials", "--resolution", "540x720", "--script",
                   str(driver.with_name("o02_trials_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=180)
            if os.environ.get("STARFALL_O02_CAPTURES"):
                captures = Path(os.environ["STARFALL_O02_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for field in ("classic", "wide"):
                    for cue in ("hold", "thread", "return"):
                        name = f"o02-{cue}-{field}.png"
                        shutil.copyfile(profile / name, captures / name)
                shutil.copyfile(profile / "o02-crossing-classic.png", captures / "o02-crossing-classic.png")
        if label in ("N05", "O04") and commit not in ("645fb0affa5bedd763a47c6e38b8209456845bf6",
                                                "ee6f8bd6aee2c7a2c3c6d431e1a1885473a9b38f",
                                                "2aacd332986d6ff0df0613328ed4f59423397b82"):
            launch("o03-trial-results", "--resolution", "540x720", "--script",
                   str(driver.with_name("o03_trial_results_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=180)
            if os.environ.get("STARFALL_O03_CAPTURES"):
                captures = Path(os.environ["STARFALL_O03_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for cue in ("first", "triad", "comparison-current", "comparison-one-hit", "comparison-none"):
                    name = f"o03-{cue}.png"
                    shutil.copyfile(profile / name, captures / name)
        if label == "O04":
            launch("o04-public-trials", "--resolution", "540x720", "--script",
                   str(driver.with_name("o04_public_trials_smoke.gd")), "--", "--capture",
                   scripted=True, native=True, timeout_seconds=180)
            if os.environ.get("STARFALL_O04_CAPTURES"):
                captures = Path(os.environ["STARFALL_O04_CAPTURES"])
                captures.mkdir(parents=True, exist_ok=True)
                for cue in ("briefing-hold", "briefing-thread", "briefing-return", "results", "hangar"):
                    name = f"o04-{cue}.png"
                    shutil.copyfile(profile / name, captures / name)
        # Interrupt the primary after preserving the known remapped settings.
        shutil.copyfile(save, save.with_suffix(".save.bak"))
        save.write_bytes(b"bad")
        launch("recovered-title", "--quit-after", "120")
        launch("recovered-settings-and-input", "--script", str(driver), "--", "--relaunch", scripted=True)
        if not pinned_h05:
            backup = save.with_suffix(".save.bak")
            damaged = {save: b"unreadable primary", backup: b"unreadable backup"}
            for path, contents in damaged.items():
                path.write_bytes(contents)
            launch("unreadable-title", "--quit-after", "120", native=True)
            if any(path.read_bytes() != contents for path, contents in damaged.items()):
                raise RuntimeError("Title changed an unreadable save")
            launch("unreadable-bank-and-drill", "--script", str(driver), "--", "--unreadable", scripted=True)
            if any(path.read_bytes() != contents for path, contents in damaged.items()):
                raise RuntimeError("Blocked bank changed an unreadable save")


if __name__ == "__main__":
    verify(Path(sys.argv[1]), sys.argv[2])

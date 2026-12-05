# Orbital Defense movement playtest

## Windows package

Extract `ProjectStarfall-PhaseA-Windows-x86_64.zip` into a clean folder and open `ProjectStarfall.exe`. Keep `ProjectStarfall.pck` next to it. The package uses the Compatibility renderer and the Godot 4.7.2 standard Windows x86-64 release template.

To rebuild, install Godot 4.7.2 stable and its matching standard export templates, then run `python tools/package_windows.py` from the repository root. Pass `--godot` with the editor path if the executable is outside `PATH`. The script writes the ZIP to `builds/`. The Windows playtest workflow builds the archive, starts the extracted executable headlessly, and runs the six scripted movement conditions on a Windows runner.

The ZIP passed integrity and Windows x86-64 executable format checks. The extracted game pack started cleanly with the matching Linux release executable in an otherwise clean folder.

[Godot 4.7.2 downloads](https://godotengine.org/download/archive/4.7.2-stable/) · [Godot Windows export documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html)

## Automated movement trials

The six conditions below ran in the Godot 4.7.2 stable Linux x86-64 editor runtime at 60 physics ticks per second on a 720 × 960 logical field. The gameplay source is `a40a8b7`. The harness used keyboard steering and Space, or mouse steering and the left button, with the same target order and dodge route. A second pass in reverse order reproduced every measurement.

Time to first hit is measured from each target’s activation. The three times in each cell are left, center, and right. Every run hit 3/3 in Aim and 3/3 in Aim while dodging. Aim has zero contacts by design.

| Order | Steering | Profile | Aim hits (s) | Aim while dodging hits (s) | Dodge contacts | Combined contacts | Run (s) |
| --- | --- | --- | --- | --- | ---: | ---: | ---: |
| 1 | Mouse | Flat | 0.80, 0.80, 0.80 | 0.80, 0.80, 0.80 | 0 | 0 | 16.73 |
| 2 | Keyboard | Shallow | 1.10, 1.12, 1.10 | 1.10, 1.12, 1.10 | 0 | 0 | 17.65 |
| 3 | Mouse | Deep | 1.22, 1.20, 1.22 | 1.22, 1.20, 1.22 | 0 | 0 | 17.97 |
| 4 | Keyboard | Flat | 0.80, 0.80, 0.80 | 0.80, 0.80, 0.80 | 0 | 0 | 16.73 |
| 5 | Mouse | Shallow | 1.10, 1.12, 1.10 | 1.10, 1.12, 1.10 | 0 | 0 | 17.65 |
| 6 | Keyboard | Deep | 1.22, 1.20, 1.22 | 1.22, 1.20, 1.22 | 0 | 0 | 17.97 |

Reproduce the scripted routes from the repository root on Linux or macOS.

```sh
godot --headless --path game --fixed-fps 60 --script "$(pwd)/tools/phase_a_trials.gd"
```

Keep **Shallow** as the provisional profile. Both devices completed the scripted route without contacts on it, and its inward-facing arc is the movement behavior this prototype is meant to test. The scripted Flat route hit targets faster. The human trials will determine whether players can find reliable shots on the curved paths and how each path feels. Retest the provisional path against Iron Warden in Phase B.

## Human trial record

Give each tester a short warm-up, then rotate the six profile and device conditions between testers. Record the Windows version, window size, trial order, and package version or commit. Copy the target times and contacts from the results screen after each run. Record comfort from 1 to 5 and note one deliberate aim or dodge attempt per condition. Comfort and warning readability are pending human playtesting.

| Steering | Profile | Aim times or misses | Combined times or misses | Dodge and combined contacts | Comfort 1–5 | Observation |
| --- | --- | --- | --- | --- | --- | --- |
| Mouse | Flat | | | | | |
| Mouse | Shallow | | | | | |
| Mouse | Deep | | | | | |
| Keyboard | Flat | | | | | |
| Keyboard | Shallow | | | | | |
| Keyboard | Deep | | | | | |

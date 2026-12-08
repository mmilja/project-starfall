# Physical Windows capture sheet

All 24 samples are pending. Use one physical reference PC for the entire matrix.
Record CPU, GPU, RAM, Windows build, graphics driver, monitor refresh, scaling,
power mode, vsync, capture tool/version, build SHA and archive SHA-256. Extract
the candidate, launch ProjectStarfall.exe and maximize on a 1920 × 1080 desktop.
Record actual client and rendered playfield dimensions, black bars and clipping.
Also inspect the default 540 × 720 client and the 720 × 960 logical-field size.

Follow Run-sheet.md with starter fittings and the same profile, route and input
for each pair. Capture once with Reduced flash and Reduced shake both off and
once with both on. Keep the refresh, window, loadout and all other settings fixed.

| Sector | Dense wave section | Boss warning section |
| --- | --- | --- |
| Orbital Defense | Wave nine overlap | Iron Warden |
| Dead Colony | Wave six rail overlap | Foundry Sentinel |
| Crimson Nebula | Paired exits and crossing fire | Veil Frigate active exit |
| The Hive | Formation five linked volley | Brood Regent firing order |
| Event Horizon | Anchor Bridge overlap | Gravity Custodian preview |
| Final Armada | Fleet Gate rail and curve | Command Bastion warning |

Start the wave interval at the first formation spawn and end at the last enemy
clear. For each boss record its first complete warning through discharge. Record
the wave name, warning cue and start/end timestamps so the cut can be repeated.
Exclude menus, loads and pauses. Save the raw PresentMon trace filtered to the
game process and main swap chain. Use **Presented Frame Time**, the interval in milliseconds
between consecutive Present calls, for the 16.67 ms comparison. In a per-frame
CSV that exposes this metric, use `MsBetweenPresents`. Preserve long intervals.
If the trace lacks presented intervals or Present-call timestamps from which to
calculate them, mark the sample missing. Label any optional display measurements
**Displayed cadence** and report them separately.

[PresentMon capture metrics](https://github.com/GameTechDev/PresentMon/blob/main/README-CaptureApplication.md) · [PresentMon console CSV columns](https://github.com/GameTechDev/PresentMon/blob/main/README-ConsoleApplication.md)

For each of the 24 sector/section/effects combinations record trace filename,
sample count, median, p95, maximum and count/percentage above 16.67 ms (60 FPS).
Record each deviation and its disposition. Investigate repeatable spikes on the
same scene. If a measured bottleneck warrants a change, retain before/after
traces at both effects settings with identical hardware, scene cuts and controls,
and rerun affected combat and rendered cue checks. CI screenshots and fixed-step
runs supply no physical reference-PC presented frame times.

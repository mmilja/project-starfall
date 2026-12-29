# RC7 settings responsiveness: slider transactions

## Decision

A pointer drag should preview the setting immediately but save only once when released. Keyboard and other non-drag changes remain immediate. Use the existing atomic profile-save contract; do not alter input bindings, career data, warning independence, accessibility limits or audio levels.

Audio sliders update only their live buses during pointer movement (including the existing legacy Effects fallback for Warning Signals). Background brightness keeps the numeric preview and commits on release. A failed save or navigation away during an unfinished drag restores committed audio and does not change the stored preference. Unchanged drags do not write. The existing settings page structure remains intact.

## Evidence

Actual title > Settings > Audio, published RC7 L42 cyclic exported PCK versus locally exported candidate (Godot 4.7.2 stable Linux headless, disposable profile, sixty value changes 99→40 during one drag):

| Metric | Published | Candidate |
| --- | ---: | ---: |
| Committed changes | 60 | 1 |
| Total callback time (including release) | 24.303 ms | 1.393 ms |
| 95th percentile change callback | 0.733 ms | 0.016 ms |
| Audio at 40% before release | −7.959 dB | −7.959 dB |

Individual measurements on fast cloud storage are not a Windows hardware or frame-latency guarantee. The reduction in committed changes from sixty to one is independent of CPU/disk speed. The slider test checks actual pushed mouse events between press/move/release, simulated continuous inputs, immediate non-drag update, disk reload, a deliberately failed write, page-navigation cancellation, independent Effects/Warning Signals, and Background Brightness release. No timing threshold is imposed on CI.

Run `tools/rc7_settings_drag_probe.gd` against the local isolated RC7 pack using the matching editor and a disposable XDG/APPDATA profile. The required Windows gate remains unchanged; the exported-menu verification additionally runs this probe and checks zero failures.

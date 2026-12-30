# RC7 audio cycle 08 — actual campaign score identities and Retry witness

**Status:** test-only proposal; native execution pending.
**Baseline:** exact cycle 07 candidate `fb9a9808cd1721857e44875f76516d7770d80350`, tree `97c87fb1361f74851f9c3308d33d1f99c2c099bc`. The current audio-only Score observer and two-voice director retain their original code, thirteen authored OGG loops and local gains. No music, effects, campaign or other production changes are proposed solely to fill a cycle.

## Evidence leading to this test

The exact C07 native Windows Dummy mixer run [52798863632](https://github.com/mmilja/project-starfall/actions/runs/52798863632), [artifact 18261421388](https://github.com/mmilja/project-starfall/actions/runs/52798863632/artifacts/18261421388), SHA-256 `a8bed003da1cf4b7597badab7fb881f9e631218dd601a3d18fbbf0fae3a74c2d`, independently verified source, new exported candidate and preceding C06 export in the same runner. The three raw structured markers match the report, exact PCK identities were bound to packaging JSON and source/profile assertions were preserved. The candidate fixed the two Foundry warning players' independent routing: actual Master output peak at warning levels 100/0/25 was 0.2441137433 / 0 / 0.0610284358, identical to the source, while the predecessor produced 0.2441137433 at all three settings. All nine actual cases had zero observed clipping and dropped capture frames; no unrelated Master player. The existing original gain and output at 100% were unchanged.

The four-case actual audio mix rerun bound to candidate PCK SHA-256 `7aac6ad5f70fe3d7f31ace9a8a329f8d21eec103d46061841fb70c4388bf6b72` captured 2,789,376 stereo frames (5,578,752 individual samples, 63.251 seconds) with zero observed full-scale samples, discarded frames or raw errors. Its raw rows matched the verification report exactly. Paid secondary cues 2/2/2/1, the three independently compiled source signatures and actual receipt debits 218/670/698 match the previous C05 record.

The three ordinary combat Effects/Music coactive block ratios are −20.40/−20.84/−20.73 dB. The Foundry case now reports 51,907 nonzero warning frames, independent Warning Signals and no active Master player; previous C05 had zero Warning Signals frames and one active Master player. Foundry Effects/Music +0.56 dB and Warning/Music +5.31 dB are coarse coactive block ratios; the actual Master peak −8.885 dBFS is almost the same as the prior −8.899 dBFS. Only 5.68 game seconds occurred over 38.00 wall seconds, not sustained fight evidence. Do not equate these short samples or corrected bus attribution to physical listening, perceived loudness, or a justification for a global gain change.

Current selector/PCM/transition checks load all thirteen tracks, test real two-slot equal-power reversal and menu handoff, and explicitly observe Orbital flagship + Retry. Native actual combat mix has only sampled one flagship. Source review confirms all six distinct score pairs are intended, and only Foundry has its own authored RailWarning, CoilBolt and CoreOpen players outside inherited generic warning cues. The remaining coverage gap is actual native score selection and audible fade transitions across sectors rather than another source-selector unit test.

## Test-only witness

Proposed `tools/rc7_flagship_score_route_probe.gd` (blob `99a63f402db0028a5bbfcc9a11b7a09ea46cbe1e`) uses the real current nonbanking `Lab.mount_current` boss-only admission. No forced terminal, manual simulation ticks, fake cue, forced gain or `score.select` call. Actual native graphical Windows engine with Dummy audio and a 60 FPS cap, isolated profile, actual capture effects on all four named buses.

| Sector | Actual entry rank | Actual Normal flagship |
| --- | ---: | --- |
| Orbital Defense | 3 | Iron Warden |
| Dead Colony | 6 | Foundry Sentinel |
| Crimson Nebula | 8 | Veil Frigate |
| The Hive | 8 | Brood Regent |
| Event Horizon | 9 | Gravity Custodian |
| Final Armada | 9 | Command Bastion |

Each authentic scene has a two-second warning interval before the actual terminal appears. Observe the settled real sector cue, actual named terminal and settled flagship cue, trigger the original Retry, observe reset rank/terminal and real sector cue, then a second actual terminal and settled flagship cue. This yields 24 phase records and six existing musical pairs (the menu already has its separate actual continuity test). Do not assume the post-Retry sector cue was actually heard; if the fixture does not naturally reach the settled cue, preserve and inspect failure evidence rather than calling a presentation method manually.

Record actual route and seed identity, known terminal scene, unchanged real source/receipt facts within each attempt if present, exact nonbanking profile and disk bytes, and legitimate fresh Retry seed. Boss-only practice does not fabricate a campaign packet or certification receipt. Every phase records selected cue, actual OGG stream path, live playing/position/gain and both stream slots; at most two audible score voices, no unrelated audible Music player, 18 actual overlap transitions with summed power within 0.025 of unity and settled −9 dB local gain. Actual mixer frames, nonzero output, peak, RMS, discarded and full-scale samples are retained for all four buses. The 12-second per-phase observation horizon is for the diagnostic only; not a gameplay cap or mandatory full-verification timeout.

Execute on the exact native candidate PCK with fresh isolated APPDATA/LOCALAPPDATA/XDG roots:

```powershell
$script = (Resolve-Path tools/rc7_flagship_score_route_probe.gd).Path
& "$env:GODOT_EXACT" --audio-driver Dummy --main-pack $pack --max-fps 60 --script $script
```

Archive raw log and one `RC7 AUDIO C08 FLAGSHIP SCORE ` JSON marker plus exact commit/tree/PCK identity, check native exit code and raw errors, actual Windows current cyclic scope, no profile changes, zero failures, all six named route rows with four actual phases each. Actual native evidence rather than a green encompassing optional job is authoritative. Existing full tests, 13 original loop provenance, accepted-event bus policies and certified source verification remain mandatory and untouched.

This test may identify an actual defect or confirm current production behavior; no new soundtrack asset, effects gain, source edit or listening-quality claim is warranted in advance. If a distinct defect appears, diagnose and compare the minimal safe change before integrating.

### Initial actual native witness and exact fixture correction

Exact draft `46c02d8b60d6e9799a05ab822f85fc66ee6d20b6`, native run 52804147167 Expert artifact 18263542699. All 24 authentic score phases, 12 distinct correct cues, 18 actual equal-power overlaps, at most two audible score voices/no unrelated Music voice, maximum power error 1.85e-7, no observed clips/discards or raw engine errors; actual source and budget receipt facts and profile unchanged. The diagnostic correctly failed three Orbital identity assertions: the real scene is `res://combat/warden_encounter.tscn`, whose `warden_victory.gd` script extends `iron_warden.gd`, not a standalone iron_warden.tscn. The test-only correction explicitly binds both wrapper resource identities and checks the actual IronWarden runtime type on both real flagship entries. Other five route identities and all prior checks remain. No production score, gameplay or asset changes. Exact corrected rerun required.

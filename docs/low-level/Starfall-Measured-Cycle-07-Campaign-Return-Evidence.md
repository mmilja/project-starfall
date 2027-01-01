# Starfall measurable cycle 7 — Campaign denial and result handoff reliability

**Status:** optional repeatable audits of actual exported campaign menus and result handoff. No new production correction is justified by green observations.

## Exact input and limits

- C6 cumulative unqualified candidate `cd4ebdb2131f147835b5f76fc7245227694b9a7c`; source tree `4491f11faa40c552f8752ff7d9e0fafa97edb090`; unchanged game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh matching-editor exported PCK SHA-256 `d1d35f7eba5e064bb838ed7cddf1e6689e1c1bddf4b0baf58fd8004ffb09a869`; package Build.json confirms exact commit/tree/game, actual isolated export entry/Retry, not native Windows.
- Existing generated-history fixture `tools/fixtures/rc7-l42-historical-progression.zip`, extracted historical-profile.save SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Never the user's existing save.
- Actual headless menu inputs and 100/125/150/175% at 540×720, 1280×720, 1024×768, 1920×1080 with alternating keyboard/controller controls. No hardware screen reader, physical input device, native Windows, pixel or visual aesthetics claim. No new required test/workflow modified.

## 1. Locked campaign and replay inputs cannot progress fresh career

`tools/rc7_actual_campaign_lock_navigation_probe.gd` opens real fresh Campaign, changes real tabs with native input, and checks all 26 locked actions per scale (3 mode starts and 23 replays). Normal start and Orbital replay alone remain available. Locked modes retain a real visible explanation specifying the required campaign clear; locked replays say Locked. Check the actual full caption width, complete focus rectangle in the scroll, then attempt real keyboard Enter and controller A separately. Neither may open a hidden Hangar, change actual career, change live settings bytes, or mutate the route return authority.

| Inventory | Result |
| --- | ---: |
| Real mode/window contexts | 16 |
| Locked actions | 104 |
| Rejected real native accepts | 208 |
| Assertions | 678 |
| Failures | 0 |

The initial diagnostic incorrectly assumed all card styles must disable ellipsis and all prerequisites must be tooltip text. The actual widths admit the complete captions and actual adjacent prerequisite labels are visible. Correcting those test assumptions (not production) and rerunning on the exact pack verified every independent denial condition. Final strict run exit 0, no script/runtime/leak diagnostics; SHA-256 `fb081098d72e39d227a73ba8f77eda65229f1f30d9be0d521b610de75cd30358`; marker `ACTUAL CAMPAIGN LOCK NAVIGATION cases=16 denials=104 checks=678 failures=0`.

## 2. Result Return after actual mode entry and accepted fatal contact

`tools/rc7_actual_result_return_probe.gd` exercises real entry through each of the four modes from the validated historical fixture. After actual initial alive entry, the probe uses the existing controlled fatal-contact boundary (T1, no shield and an actual terminal bolt at the ship). It does not simulate an entire sector, fabricate a victory, reward, source receipt, or unlock; not a balance sample. Confirm the actual loss Results opens, relevant fixed actions are fully visible/captioned and nonoverlapping, default retry focus, and no onward/save action shown. Native navigation then reaches Back to Campaign, accepts it, retires the real sortie, restores the exact original mode and action focus, and changes no career or live settings bytes. The retry button is not activated.

| Inventory | Result |
| --- | ---: |
| Real launched sorties across four modes and scale/window pairs | 16 |
| Actual accepted fatal-boundary Results arrivals | 16 |
| Actual native Return actions | 16 |
| Assertions | 278 |
| Failures | 0 |

An initial diagnostic used an unsupported explicit accessibility-name requirement for an ordinary button and assumed Right-only controller navigation; actual fixed actions wrap vertically at 175%. The corrected diagnostic checks full visible caption, matching tooltip, and the geometric direction to the real target, including Down on wrapped rows. The final strict run had no fallback focus corrections, exit 0, no script/runtime/leak diagnostics; SHA-256 `5752dd7078a679b1401ed7f82d71a4848c7503c63102981104dc7d74b13be48c`; marker `ACTUAL RESULT RETURN cases=16 checks=278 failures=0`.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry. With separate fresh isolated XDG data/config/cache directories for each process, extract the generated historical fixture and use the exact exported PCK (do not substitute an editor-only scene):

```bash
unzip -p tools/fixtures/rc7-l42-historical-progression.zip historical-profile.save > "$OUT/historical-profile.save"
export PERF_FIXTURE="$OUT/historical-profile.save"
"$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_campaign_lock_navigation_probe.gd"
"$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_result_return_probe.gd"
```

These optional checks preserve existing coverage and fixtures. They do not change production, balance, authority, required verification or artifact qualification.

# Starfall measurable cycle 9 — Paused binding focus and isolated Repeat caption

**Status:** two independently reproduced user-visible presentation defects corrected. No changes to fitting, binding acceptance, combat, Retry/Repeat operation, progression, source admission, art or required verification.

## Exact source and limits

- C8 cumulative unqualified candidate `e0b41b96dec5a3dd3d2249fe0d27726391af288e`; source tree `94b751115c4ff494fe9c2a1e690733ed64da6ba9`; game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh exact baseline exported PCK SHA-256 `a040bb35b5ec902e66dacbf43b13349efe7d095598f082d3637681fd59dc37c6`; actual isolated export entry/Retry pass, not native Windows.
- Final combined candidate local commit `7a5171e5950748fc76a1acf3bb2cf5ea6d7fd9d1`; source tree `e85c9543857c0b41b45a88797b1729dbedced738` before this documentation addition; game tree `d9e7211fc23a9e1ba411221d01476455a02081af`. Fresh exact candidate PCK SHA-256 `e1f5359a55c848153abebfea217ae858d4608739bec2fe786ddd1bfaa4f673cc`; actual isolated export entry/Retry pass.
- Existing generated-history fixture `tools/fixtures/rc7-l42-historical-progression.zip`, extracted historical-profile.save SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Fresh generated isolated Lab profile. Never player's existing saved profile.
- Actual headless menu and live-input InputEvents, 100/125/150/175% with window pairs 540×720, 1280×720, 1024×768, 1920×1080. No native Windows, physical device, screen reader, pixel or visual aesthetics implication. Controlled live-contact boundary is not a full-route balance sample.

## 1. Paused Controls loses the restored focused Primary binding below viewport

`tools/rc7_actual_paused_rebind_resume_probe.gd` runs eight genuine mode/scale sorties (Normal and Bullet Hell at 100%, Expert and Expert Bullet Hell at 125%, Bullet Hell and Normal at 150%, Expert Bullet Hell and Expert at 175%). Actual Pause, Settings, Controls, capture; one deliberately invalid isolated save destination demonstrates the real visible failed-save feedback, unchanged profile bytes and live alias. Physical valid retry saves new Primary binding. Real conflict rejection and B cancellation, pointer secondary capture, Pause-key rebind, real pause/resume, previous inputs inactive, actual newly bound Hold and paid secondary inputs verified. Actual pause Back restores original campaign opener and retires the sortie aliases; no progression or unrelated resources changed.

At 150/175%, after a successful Primary capture followed by complete Controls rebuild, focus was technically present, saved key/alias correct, but the row was below the visible scroll. At 150% reproduced independently twice, its logical rect was y956–1016 while body was y323–942 and scroll remained zero. The initial focused-control calculation precedes final layout.

**Correction:** six added lines in `game/ui/navigation.gd` after existing restored Settings focus. For current ceramic Controls only, when restoring a named binding Button, use the existing two-frame guarded reveal. It scrolls the existing body only if the same valid focus remains; cannot steal focus after another navigation. Saved inputs, settings authority, function callbacks, and all other menu pages unchanged. Candidate at 150% scroll=74 and rect y882–942; at 175% scroll=215 and rect y872–942, completely in body. 100/125% stay scroll=0. All real capture, conflict, failed-save, cancel, resumed input and alias retirement checks still pass.

| Actual check inventory | Baseline | Combined candidate |
| --- | ---: | ---: |
| Real mode/window sorties | 8 | 8 |
| Dedicated assertions | 358 | 358 |
| Failed visible focus checks | 4 | 0 |

Baseline strict marker `ACTUAL PAUSED REBIND RESUME cases=8 checks=358 failures=4`, log SHA-256 `bcfde787dfa16d64768fb62baaaebd34b1aef6adb0f21e4e4454e52e7552b279`; targeted original geometry log SHA-256 `cf385f8dcd6ccbeaa17ceaf9f9058ad4a6f9f5d9bdb2084eb97fd744d2866f34`. Final exact combined pack exit 0, no script/runtime/warning diagnostics, marker `ACTUAL PAUSED REBIND RESUME cases=8 checks=358 failures=0`, SHA-256 `d1dfb95b7ea3d5cb4fe81d03faf9b663faabe5ad0ecf5579bf40942efc5cd5ff`.

## 2. Isolated Lab Repeat encounter caption underallocated at 150%

`tools/rc7_actual_lab_repeat_return_probe.gd` opens real Extras/Test Lab, selects actual current Normal Orbital source, valid fitting, types seed 3, loads source and makes native second-packet selection. Real launch and accepted controlled T1 contact triggers actual lost-encounter results. Native Repeat must retire old sortie alias and reproduce exact seed, packet spec, rank and fit; another accepted contact produces results, and physical Back returns the Lab with exact options and actual Launch focus. Native Lab Back returns to intended Extras focus. Both physical keyboard/controller actions are exercised, all profile/settings bytes unchanged. No campaign Restart or result-bank path is used.

At 150% in both actual initial and repeated results, the button assigned only 295 logical pixels, while the actual `Repeat encounter` caption with icon/margins required 306. The existing shared Results layout measured the shorter Retry caption before the isolated label assignment. Other scale/return and source identity checks were already green; the earlier diagnostic lacked a Unicode value on synthetic typed seed input, corrected and rerun before the real defect was isolated.

**Correction:** three added lines in `game/combat/sortie.gd` within `_show_lab_packet_result`, solely after existing Repeat label assignment: remeasure actual caption with existing helper in current cyclic result layout. No changes to operation, session boundary, clearing, rank, banking, seed, safety or source logic. At 150%, candidate button width 315 (required306), adjacent Back width293, both fully within viewport and non-overlapping. Every other scale retains full caption and real navigation.

| Actual check inventory | Baseline | Combined candidate |
| --- | ---: | ---: |
| Real mode/window Lab entries | 4 | 4 |
| Actual Repeat and Return actions | 8 | 8 |
| Dedicated assertions | 237 | 237 |
| Failed Repeat caption width checks | 2 | 0 |

Baseline strict marker `ACTUAL LAB REPEAT RETURN cases=4 checks=237 failures=2`, SHA-256 `12ae3519946fd6439237305700ef3e27f1b340a588fcf53eef922c96327f52ef`; targeted original width log SHA-256 `8a0ca944380fa90704710a80b34f47f841a2994d75b4d09c85ffe9dda02b060d`. Final exact combined pack exit 0, no script/runtime/warning diagnostics, marker `ACTUAL LAB REPEAT RETURN cases=4 checks=237 failures=0`, SHA-256 `e62814dc3c40045b6306451037153a3bd53f1a9edd6358127dbbfa419a720e8d`.

## Combined unchanged verification

- Exactly nine inserted production lines across two files; no other existing file, assertion or gate modified.
- Exact combined game pack matching-editor isolated export Entry/Retry pass.
- Existing unchanged full exported `rc7_campaign_tabs_smoke.gd`: **7,936 checks, zero failures**; log SHA-256 `3a9d31a887dd637811ac08cd605cf7f1f50f905d6cbeab2aeb26c2f3b5630b8a`, exit 0, no script/runtime/leak diagnostics.
- New focused audits: 595/595 checks; two scoped defects corrected, no previously blocked campaign Restart/tracking work included.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry; with separate fresh isolated XDG data/config/cache directories for each process, extract generated history and use exact exported PCK:

```bash
unzip -p tools/fixtures/rc7-l42-historical-progression.zip historical-profile.save > "$OUT/historical-profile.save"
export PERF_FIXTURE="$OUT/historical-profile.save"
for probe in rc7_actual_paused_rebind_resume_probe rc7_actual_lab_repeat_return_probe rc7_campaign_tabs_smoke; do
  XDG_DATA_HOME="$OUT/$probe/data" XDG_CONFIG_HOME="$OUT/$probe/config" XDG_CACHE_HOME="$OUT/$probe/cache" \
    "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/$probe.gd"
done
```

Local matching-editor actual input evidence only; full existing Windows gates still required for qualification.

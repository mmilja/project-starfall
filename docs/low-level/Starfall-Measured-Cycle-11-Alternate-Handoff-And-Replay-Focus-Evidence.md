# Starfall measurable cycle 11 — Alternate-mode handoff and deep replay focus

**Status:** one independently reproduced player-visible focus visibility defect corrected. No fitting, source admission, combat, rank carry, Retry, bank, art or gate changes.

## Exact source and limits

- C10 cumulative unqualified candidate `2e7ac46196b2b6d8ec31f05a1944623778c4a2e0`; source tree `8aaf62f116ee613f1685620932c65e5f786eb5d8`; game tree `d9e7211fc23a9e1ba411221d01476455a02081af`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh exact exported baseline PCK SHA-256 `9b1df90ab10831efda2a7e21e842230440598922a845b30c2d7b0b3baf1ad85d`; actual isolated export entry/Retry pass, not native Windows.
- Candidate local game source commit `ea8f2b3de2ed78ce255a8176dd0f3cbb98c80312` tree `97c32f99d413d7c2dd8c8ce87f7cbb843c1a0222` before expanded optional probe/evidence; game tree `6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`. Fresh exact exported candidate PCK SHA-256 `21823325107fb0f4beb9b33c60f02a8e544df41007df160ab42449c99a1d0cd4`; actual isolated export entry/Retry pass.
- Existing generated-history fixture `tools/fixtures/rc7-l42-historical-progression.zip`, extracted historical-profile.save SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Never the player's saved profile.
- Actual headless menu and live-input InputEvents, 100/125/150/175% with window pairs 540×720, 1280×720, 1024×768, 1920×1080 with keyboard/controller/pointer inputs. No physical input device, screen reader, pixel/native Windows or visual aesthetics implication. Established careful reference-pilot proof does not constitute a human balance qualification.

## 1. Alternate-mode genuine first-stage completion and continuation modal

`tools/rc7_actual_alt_continuation_modal_probe.gd` completes genuine current Expert, Normal Bullet Hell, and Expert Bullet Hell initial sources from a validated generated historical parent. Actual title and Hangar, physical owned item and different secondary path selection, physical launch, then existing deterministic first-attempt setup from the reference harness **before completion** (not an ineligible completed Restart). Existing full current pilot observes actual source, cyclic recurrence and exact paid settlement. The actual first-stage result may offer Continue and explicitly say full run still needs saving; no partial campaign record is banked. Real Continue opens the actual same-session next-sector Hangar over completed Results and suspends the underlay; the original carried fit and carried entry rank are precisely shown. Actual local alternate path edit opens comparison; native Cancel returns exact original Result focus, receipt and return metadata. Reopening offers actual carried fit instead of unsaved local edits; real next launch consumes exact same prior receipt once and admits the same gear/path with new route-specific fit proof, rank carry and same campaign origin. Actual Pause→Back returns correct mode and banks nothing. All profile bytes unchanged.

The initial diagnostic incorrectly compared the entire immutable route-specific fit proof between two distinct routes; the actual next-route proof includes its own route/status fields by design. Corrected the diagnostic to compare against the existing authoritative exact next-route fit proof and reran without game changes. The independent final matrix passed both baseline and candidate, all three logs **byte-identical**.

| Actual mode / scale | Full paid source Q | Simulated seconds | Carried entry to Colony | UI checks | Failures |
| --- | ---: | ---: | ---: | ---: | ---: |
| Expert / 125% | 2283 | 203.467 | 12 | 47 | 0 |
| Bullet Hell / 150% | 2708 | 229.333 | 8 | 47 | 0 |
| Expert Bullet Hell / 175% | 3209 | 242.083 | 12 | 47 | 0 |
| Total | | | | 141 | 0 |

Matched baseline/candidate strict log SHA-256: Expert `6acf409c31c99067ce67ace0d833db39fa8a8ec82c253b916afdfa44461a0511`, Bullet Hell `cff4dc0b15bcadd4112612e5696f6c60240964911e9bee167cf4c195f5fee124`, Expert Bullet Hell `39a04689a7ddf19863473ea4d951e5ea316f9691bf975a01e07611de0c479dde`. All exit 0, no script/runtime/warning diagnostics.

## 2. Deep later replay card focus below viewport on real return at 175%

`tools/rc7_actual_later_replay_return_probe.gd` opens real later-sector stand-alone replay via actual campaign mode tab and card; actual Hangar has authored fixed replay entry rank, not prior earned campaign carry. Physical launch admits exact route/mode/rank/cap and standalone origin. Actual Pause and Back retires sortie and both live input aliases; restores exact original mode tab, focused replay card, visible full focus rectangle, and unchanged profile/settings. Six contexts at 100–150% (Dead Colony, Crimson Nebula and Hive) plus all four modes' actual Final Armada replay at 175%. No synthetic receipt or completion.

Original 8-context baseline had 137 checks, 2 failures: Expert and Expert Bullet Hell Final Armada at175. Independent 175-only reproduction in all four modes showed focused actual route-card rectangle y1136–1234 below body y370–942; scroll=0. Existing focus was correct, but real user could not see the focused card after returning from deep replay. The full title rebuild and pinned campaign reparenting happen before final layout, so the first focus scroll request used stale bounds.

**Correction:** five inserted lines in `game/ui/navigation.gd` after existing restored title focus: only current ceramic Campaign replay card already focused and actually in the body gets the existing two-frame guarded reveal. It never grabs a different focus, or scrolls if focus moved or card/scene is gone. No other menu flow or authority changes.

| Actual check inventory | Baseline | Candidate |
| --- | ---: | ---: |
| Six 100–150% contexts | 6 passed | 6 passed |
| 175% Final Armada contexts | 4 failed visible focus | 4 passed |
| Expanded candidate matrix | | 170 checks, 0 failures |

At175, candidate scroll=292 and actual focused card y844–942 fully inside body y370–942 for every mode. Lower scales remain unscrolled at zero. Baseline first eight-context log SHA-256 `ecaa5d48e19e80bf93a0415cad26cc59efb3d37672151e0fc8a875fddc1099a1`, marker `ACTUAL LATER REPLAY RETURN cases=8 checks=137 failures=2`; independent four-mode 175-only log SHA-256 `b1efa76f2deee4c621f606f2a713fd74e0de2a7df371f0f81a39b47396a093c8`, marker `ACTUAL LATER REPLAY RETURN cases=4 checks=68 failures=4`. Two high-scale contexts were intentionally repeated, not double-counted as separate defects. Final expanded candidate strict exit 0, no script/runtime/warning diagnostics, SHA-256 `eef0ff60f5d4179ad0d056d1e0fcf5f4d1541443c7b9c4d65f5b4a5e621f0c86`, marker `ACTUAL LATER REPLAY RETURN cases=10 checks=170 failures=0`.

## Combined unchanged verification

- Exact candidate game diff: five inserted presentation-only lines in one existing file. No other existing code/assertion/gate changed.
- Exact matching-editor isolated export Entry/Retry pass; existing unchanged full exported `rc7_campaign_tabs_smoke.gd` **7,936 checks, zero failures**; log SHA-256 `01c3166a4c9b42438a2cf2f77b2e62b5adb0b21a677152cc428962e6d419879c`, clean strict exit 0.
- 311 new dedicated UI checks green on exact final game tree; no change to the separately matched physical continuation result/source/rank/durations.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry; with separate fresh isolated XDG data/config/cache directories for each process, extract generated history and use exact exported PCK:

```bash
unzip -p tools/fixtures/rc7-l42-historical-progression.zip historical-profile.save > "$OUT/historical-profile.save"
export PERF_FIXTURE="$OUT/historical-profile.save"
for mode in expert bullet_campaign expert_bullet_campaign; do
  XDG_DATA_HOME="$OUT/$mode/data" XDG_CONFIG_HOME="$OUT/$mode/config" XDG_CACHE_HOME="$OUT/$mode/cache" \
    "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_alt_continuation_modal_probe.gd" -- --mode="$mode"
done
for probe in rc7_actual_later_replay_return_probe rc7_campaign_tabs_smoke; do
  XDG_DATA_HOME="$OUT/$probe/data" XDG_CONFIG_HOME="$OUT/$probe/config" XDG_CACHE_HOME="$OUT/$probe/cache" \
    "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/$probe.gd"
done
```

Local matching-editor actual input evidence only; full existing Windows gates still required for qualification.

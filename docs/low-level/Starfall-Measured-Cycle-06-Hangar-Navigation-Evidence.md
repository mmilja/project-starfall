# Starfall measurable cycle 6 — Hangar navigation reliability

**Status:** optional repeatable audits only. No production correction justified. Prior coverage exercised all 22 recovery rows, disclosure opening and individual fitting-source selections. This cycle extends the actual exported flows to all recovery filters (native popup acceptance, exact subsequent row traversal and real Back) and repeated selection of the same starting source after edits.

## Exact input and limits

- C5 cumulative unqualified candidate `c5bc8e81c72ea89a2525bda41c43650b8aaae6f9`; source tree `005e3b0ccfd25064789be6abe7e515cb80dc252b`; unchanged game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh matching-editor exported PCK SHA-256 `b7c66f6a445231140a28c411cb8880b7c0b1a38a960e7d804b9edcb7c63f6f9c`; package Build.json confirms exact commit/tree/game, actual isolated export entry/Retry, not native Windows.
- Independent generated-history fixture already in repository, `tools/fixtures/rc7-l42-historical-progression.zip`, extracted historical-profile.save SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Fresh Normal uses generated fresh career, never user's existing save.
- Actual headless menu input and physical transform pairs, 100/125/150/175% at 540×720, 1280×720, 1024×768, 1920×1080 with alternating keyboard/controller controls. No hardware screen reader, physical input device, native Windows or visual aesthetics claim. No source launch, retuning, acquisition, bank, or achievement implied. No existing test/workflow modified.

## 1. Native recovery filter traversal, empty states and return focus

`tools/rc7_actual_recovery_filter_navigation_probe.gd` opens real fresh Normal, then real current Normal, Expert, Bullet Hell, Expert Bullet Hell Hangars from validated recorded history. Open lazy roadmap by actual input. For every real filter, open native popup, direct its highlighted item using keyboard/controller direction inputs, accept actual selection, walk every displayed read-only focus row Down then reverse Up, and check filter focus restored. Expected identity/order comes from ownership and actual Normal unlock authority, not the displayed labels. Empty-state explanation is a real focusable row. Actual Back must restore original campaign opener and, in modal modes, real overlay retirement and underlay restored. No fallback signals or direct admission.

| Inventory | Result |
| --- | ---: |
| Real Hangars | 20 |
| Native popup filter choices | 80 |
| Empty-state rows visited | 16 |
| Forward-focused row visits | 896 |
| Assertions | 1,122 |
| Failures | 0 |

Fresh Normal filter row counts (Recoverable/Owned/Sector locked/All): 7/3/12/22 each scale. Historical mode counts: 6/16/0/22 each scale; each zero-sector-locked result exposes one real empty focus row, not a fictional item. Every expected row in exact order, accessible name, complete focus rectangle in the body; reverse traversal returned correctly, changed no gear/entry preview/permanent profile or live settings bytes. Fixed Launch and Back rectangles unchanged. Actual Back restores selected mode's original action, Normal Hangar and modal overlays retired. Strict log on exact pack had exit 0, no script/runtime/leak diagnostics; SHA-256 `d462e817a1342e60401151532eb474413a9d76b29c2e7fdc37c59651e3f0021f`; marker `ACTUAL RECOVERY FILTER NAVIGATION cases=20 filters=80 empty=16 row_visits=896 checks=1122 failures=0`.

## 2. Repeat the same native starting fit after independent edits

`tools/rc7_actual_fit_source_reselection_probe.gd` creates a known valid long-caption preset by duplicating the authenticated historical fixture's equipment/style in memory, verifies the generated profile, and uses the same four modes in all four scale/window pairs. For each of the preset and Equipped gear sources, actually open and accept the native selector; independently change the primary to a different owned item and the secondary direct A button from Stock, then reopen the real source selector and accept the same selected source (including its original highlight). No selection signals emitted by the probe. Exact original gear and paths restored, open comparison regenerated with the canonical representative detailing, preview tier stayed artwork-only, accepted fitting ready again. Original profile/preset ownership/live settings/career bytes and pinned control rectangles unchanged. The optional last-valid draft preference may legitimately track actual selections; it is not treated as career ownership or suppressed. Actual Back restores original campaign opener.

| Inventory | Result |
| --- | ---: |
| Real mode/window Hangars | 16 |
| Actual same-source reset rounds | 32 |
| Actual independent primary and path edits before resets | 64 |
| Assertions | 950 |
| Failures | 0 |

All 32 rounds correctly restored original source and comparison, retained actual rank preview. Initial diagnostic used an incorrect alternate-mode path picker identifier and was rerun on the same pack after correcting the diagnostic to the existing identifiers (`ExpertSecondaryPath`, `ExpertUtilityPath`); not a production failure. Final strict run exit 0, no script/runtime/leak diagnostics; SHA-256 `1c307bcce378d490ea54b548e35b4a0622626b1f75a368232119dbfa514a3196`; marker `ACTUAL FIT SOURCE RESELECTION cases=16 rounds=32 checks=950 failures=0`.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry. With separate fresh isolated XDG data/config/cache directories for each process, extract the generated historical fixture and use the exact exported PCK (do not substitute an editor-only scene):

```bash
unzip -p tools/fixtures/rc7-l42-historical-progression.zip historical-profile.save > "$OUT/historical-profile.save"
export PERF_FIXTURE="$OUT/historical-profile.save"
"$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_recovery_filter_navigation_probe.gd"
"$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_fit_source_reselection_probe.gd"
```

This optional audit preserves existing coverage and fixtures; no new native claim, required gate or production change follows from green observations.

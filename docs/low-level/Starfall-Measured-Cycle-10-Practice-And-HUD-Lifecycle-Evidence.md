# Starfall measurable cycle 10 — Practice pause and actual HUD feedback lifecycles

**Status:** optional repeatable audits. No additional production correction is justified by green observations.

## Exact source and limits

- C9 cumulative unqualified candidate `334c6a0d1e10fd8cab1910d7b96d60da5b978bc8`; source tree `9d7e044e2647fda3c07a532705311cd3ff538641`; game tree `d9e7211fc23a9e1ba411221d01476455a02081af`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh exact exported PCK SHA-256 `4c6d3899d4272751f19c307a63e6482284167fb027ae441f1911a98237d80a0d`; actual isolated export entry/Retry pass, not native Windows.
- Existing generated-history fixture `tools/fixtures/rc7-l42-historical-progression.zip`, extracted historical-profile.save SHA-256 `183aeaf6c3b7c8edd3bbfd0b718fa1324ca622dfab71092e4c4d51277fc5a25b`. Practice uses a fresh generated campaign. Never the player's saved profile.
- Actual headless menu and live-input InputEvents, 100/125/150/175% at 540×720, 1280×720, 1024×768, 1920×1080 with keyboard/controller/pointer inputs. No physical input device, screen reader, pixel/native Windows or visual aesthetics implication; controlled contact boundary is not a full-route balance claim. No required existing test, production or verification change.

## 1. Real practice partial lesson, paused warning-preview independence, and re-entry

`tools/rc7_actual_practice_pause_return_probe.gd` enters actual Extras, Learn to Fly briefing and actual practice through original physical inputs. Real held movement reaches authored marker, advances STEER to AIM, and status and coach rectangles remain distinct from Pause. Actual pause, Settings, Accessibility, saved warning-outline change; first warning preview reflects actual saved values. Real independent sample contrast, outline and slider edits update sample presentation only, never paused live HUD or persisted settings. Actual invalid isolated save destination demonstrates persisted contrast rollback and visible failure message; valid physical retry refreshes the actual paused HUD without overwriting independent sample. Collapse/reopen retains the sample-only snapshot. Actual Settings Back, real B resumes and retires the preview, preserves frozen practice progress/resources/clock. Real Back returns the briefing without marking completion, re-entry starts fresh at STEER, subsequent Back/Skip returns exact original Extras focus with only the intended in-memory skipped status. Profile and career remain unchanged after original settings restored.

| Inventory | Result |
| --- | ---: |
| Actual scale/window practice lifecycles | 4 |
| Actual partial lessons and re-entries | 4 each |
| Actual warning preview/failed-save/retry/resume lifecycles | 4 |
| Dedicated assertions | 171 |
| Failures | 0 |

All actual user-facing controls and transitions passed. Final strict log exit 0, no script/runtime/warning diagnostics, SHA-256 `e935d4b2f763439f60beac9dad5192a29a59ff5e515f3ea630d680cd1dccfc5a`, marker `ACTUAL PRACTICE PAUSE RETURN cases=4 checks=171 failures=0`.

## 2. Live four-mode HUD resource, contact and feedback expiration

`tools/rc7_actual_hud_feedback_lifecycle_probe.gd` opens real current Normal, Expert, Bullet Hell, Expert Bullet Hell Orbital sorties from generated historical fixture across eight mode/scale pairs (two at each scale). Verify actual status strip resources, accessible description, palette, and layout after every controlled physical pickup and contact or real secondary input. Controlled score, ammo and shield pickups exercise existing physical collection and feedback. A normal weapon pickup request is deliberately rejected by the current source's suppression rule: no adaptive recovery is forged, no progression or source acceptance bypassed. Accepted contact consumes shield while preserving rank, contact feedback has priority over pickup; later score pickup retains its own lifetime, visibly appears when contact feedback expires, then expires naturally. Actual unshielded contact explains precise rank loss. Each transition checks all actual visible readout rows and Pause for nonoverlap and viewport containment, exact current status state and at most one feedback fact. Native pause/Back finally returns original mode focus without banking.

An initial diagnostic incorrectly assumed normal authored weapon pickup requests should create current-mode rank upgrades. Current source deliberately suppresses those ordinary drops; the revised audit checks that authority explicitly and exercises allowed score pickups, while still observing actual rank-loss contact. No production/source changes were made to accommodate the test.

| Inventory | Result |
| --- | ---: |
| Real launched mode/window sorties | 8 |
| Real controlled status transitions | 72 |
| Dedicated assertions | 390 |
| Failures | 0 |

All actual accessible resource facts, contact/prioritized pickup disclosure, expiry, palette state and logical viewport layout passed. Final strict log exit 0, no script/runtime/warning diagnostics, SHA-256 `f0df31f40fe59dd6c49a367fddf6180ae536d7bdb5d8e2ccc918874196f416d8`, marker `ACTUAL HUD FEEDBACK LIFECYCLE cases=8 transitions=72 checks=390 failures=0`.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry; with separate fresh isolated XDG data/config/cache directories for each process, extract generated history and use exact exported PCK:

```bash
unzip -p tools/fixtures/rc7-l42-historical-progression.zip historical-profile.save > "$OUT/historical-profile.save"
export PERF_FIXTURE="$OUT/historical-profile.save"
for probe in rc7_actual_practice_pause_return_probe rc7_actual_hud_feedback_lifecycle_probe; do
  XDG_DATA_HOME="$OUT/$probe/data" XDG_CONFIG_HOME="$OUT/$probe/config" XDG_CACHE_HOME="$OUT/$probe/cache" \
    "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/$probe.gd"
done
```

All existing coverage and fixtures remain unchanged. The 561 dedicated green checks do not authorize a new product adjustment, new artifact qualification or required CI change.

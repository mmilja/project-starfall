# Starfall measurable cycle 8 — Actual campaign save and completion handoff

**Status:** optional repeatable audits of genuine complete sources and physical menu inputs. Initial diagnostic assumptions were corrected without changing the game.

## Exact source and limits

- C7 cumulative unqualified candidate `6a341e8b70974b12c8392befec3a07606a1e1c79`; source tree `c04395aee40274bdbcb688a2b894726fc4b133e3`; unchanged game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`.
- Matching official engine `4.7.2.stable.official.ed1daf0bf`. Fresh matching-editor exported PCK SHA-256 `2585f3861b8a62c0318ab4e886cbaab19a5cec9879d4eec6c0d7ee70d0f8d17e`; Build.json confirms exact source and actual isolated export entry/Retry (not native Windows).
- Fresh isolated generated profiles only; never the user's save. Actual authored current cyclic source and existing careful reference-pilot procedure reused without changing the physical progression/receipt/bank authority. A simulated pilot is not human playtest, and this single seeded proof is not a degree-of-difficulty or statistical balance claim.
- Engine headless and native Godot keyboard/controller InputEvent menu actions; no physical input device, screen reader, pixel or native Windows claim. No new required gates or test weakening.

## 1. Real failed bank, Retry Save and same-session Continue across all four scales

`tools/rc7_actual_campaign_save_continue_probe.gd` runs the real first Normal sector from actual title, Hangar, and physical launch. It deliberately directs the already-authorized in-process isolated candidate store to a nonexistent directory before the actual complete result (per existing isolated failure-probe pattern). Actual source/ledger/terminal/receipt checks remain. No fake terminal or bank is inserted. The real result must reflect a failed save, show only Retry Save, retain the exact pending immutable snapshot and frozen run, and show pending (not unlocked) actual reward rows. Real input retries the still-invalid destination; after restoring the original isolated destination, the other input device retries the actual save. The now-saved result must truthfully disclose banked gear, enable Continue and other expected actions, and hold the exact original run state. Real Continue retires the old sortie, transfers the same campaign session to the actual Dead Colony Hangar, which uses its intended default fitting-source focus, visible enabled launch and earned rank. Neither Continue nor reading results may bank additional progress. Original live profile and settings restored.

| Scale | Dedicated UI checks | Failures | Full source |
| --- | ---: | ---: | ---: |
| 100% | 48 | 0 | 2236/2236 quarter-points |
| 125% | 48 | 0 | 2236/2236 quarter-points |
| 150% | 48 | 0 | 2236/2236 quarter-points |
| 175% | 48 | 0 | 2236/2236 quarter-points |
| Total | 192 | 0 | 4 complete real sources |

All four independent actual runs used the existing exact seed `000000000000000000000000000005dd`, T3→T7, 223.317 simulated seconds, 93 attributed kills and 32 actual cyclic repeat witnesses. All four authentic pending receipts subsequently banked only once, then Continue reached Dead Colony T7 with no further unlock or changed profile. Actual result fixed controls and detail viewport fit in all four real pre-entry-scale contexts. Original diagnostic used unsupported direct post-result UI scale mutation and inspected the manual pilot's transition before deferred layout processed, plus assumed Launch rather than the authored fitting-source default focus. Correcting those diagnostic assumptions and rerunning separate pre-entry UI scale instances on the same pack verified every state without production changes.

Final actual process logs (exit 0; no warnings or runtime errors), each marker `ACTUAL CAMPAIGN SAVE CONTINUE scale=<scale> ui_checks=48 failures=0 full_source_q=2236 seconds=223.317 carried_tier=7`:

- 100% SHA-256 `281d955c6412b7a074ea63103898e689cb883505b0b5d041d7ccc382ff941205`.
- 125% SHA-256 `491013e015fb69e12b4d019a1fa850cc71900407703f80a1a0ae690b73e3253f`.
- 150% SHA-256 `c347301a7782865d6c65c1fe849262f272702ba2ad134d3aca4e5c14d6dfb9e3`.
- 175% SHA-256 `75403af392d0b7476aae5c1ee6e8284db10768b4ce3f1de829f536d8137856c7`.

## 2. Genuine complete campaign and physical selection of both next-mode offers

`tools/rc7_actual_completion_offer_input_probe.gd` runs the actual complete Normal campaign from a new isolated profile at the real saved 175% scale. Uses the existing exact seeded reference pilot, admitted route sources, actual rank carry, authentic banked receipts, and actual physical Enter/controller-A actions to launch and Continue all six sectors. No historical completion is forged; the current completion offer function is called exactly as in the established campaign-offer harness (which enters via Route, not the boot listener). Both complete-campaign offers must be present simultaneously, fully readable and non-overlapping with Back. Actual keyboard opens Expert Hangar, controller opens Bullet Hell Hangar. Both share the actual fitting-source default focus and fixed visible launch/Back geometry; opposite-device Back closes each modal, restores the exact original offer focus and leaves profile bytes and return metadata unchanged.

| Real current Normal sector | Elapsed simulated seconds | Paid quarter-points | End tier |
| --- | ---: | ---: | ---: |
| Orbital Defense | 223.317 | 2236 | 7 |
| Dead Colony | 277.033 | 3648 | 9 |
| Crimson Nebula | 381.583 | 4654 | 7 |
| The Hive | 356.000 | 4898 | 7 |
| Event Horizon | 354.833 | 5559 | 12 |
| Final Armada | 341.533 | 6712 | 14 |

All six actual source settlements and contiguous Normal completion banked. Both real mode offers and Back (each 612×77 logical units at scale 175%) fully fit the 720×960 logical viewport: Back at (54,332), Expert at (54,413), Bullet Hell at (54,494). Both modal openings and both actual returns passed. Dedicated UI checks 53/0, in addition to the pre-existing careful reference pilot's source/settlement/recurrence assertions. Final strict process exit 0 with no runtime/warning diagnostics, SHA-256 `be8170d97a23081abab6305ae2133c246180f7a0f445d1accee723e8e20881bc`, marker `ACTUAL COMPLETION OFFER INPUT clears=6 ui_checks=53 failures=0`.

## Reproduce

From exact source checkout, use the existing `tools/package_rc7_l42_cyclic.py --godot <matching official editor> --output-dir <out> --pack-only` entry. With separate fresh isolated XDG data/config/cache directories for each process, use the exact exported PCK (do not substitute an editor-only scene):

```bash
for scale in 100 125 150 175; do
  XDG_DATA_HOME="$OUT/scale-$scale/data" XDG_CONFIG_HOME="$OUT/scale-$scale/config" XDG_CACHE_HOME="$OUT/scale-$scale/cache" \
    "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_campaign_save_continue_probe.gd" -- --scale="$scale"
done
XDG_DATA_HOME="$OUT/complete/data" XDG_CONFIG_HOME="$OUT/complete/config" XDG_CACHE_HOME="$OUT/complete/cache" \
  "$GODOT" --headless --fixed-fps 60 --main-pack "$PACK" --script "$PWD/tools/rc7_actual_completion_offer_input_probe.gd"
```

All existing production/gates remain unchanged. No additional product fix is justified by these 245 green dedicated UI checks.

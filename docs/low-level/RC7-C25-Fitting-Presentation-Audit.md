# Cycle 25 — consolidated current fitting presentation audit

The current L42 cyclic Test Lab and campaign Hangar share the authored fitting descriptions in [CampaignFitView](../../game/rc/campaign_fit_view.gd). The purpose of this final maintenance pass is to confirm that the previous presentation changes describe real equipment differences together, not just in individual fixtures. No new gameplay or balance decision is made. [D-05](../mid-level/Decisions-and-Restrictions.md) remains the governing equipment restriction.

## What the choices mean

Secondary Stock is the stock authored form. A/B show representative independent secondary rank-five profiles, not an immediate unlocked or guaranteed live attack. Distances use logical pixels; rates and times describe the named authored behavior, not DPS. Actual shots, collision eligibility, safe bounds, paid charges, enemy state and earned rank remain authoritative.

| Secondary | Stock | A, representative rank five | B, representative rank five |
| --- | --- | --- | --- |
| Missile Burst (2 charges) | ±6°; center/outer 680 px/s | ±3°; center 800, outer 700 px/s | ±14°; center/outer 720 px/s |
| Sweep Disc (1) | 510 px reach, 740 px/s | 420 px reach, 840 px/s | 570 px reach, 740 px/s |
| Warden Missile Rack (1) | ±90° lock, immediate guidance, 680 px/s, uncapped turn | ±20° lock, immediate guidance, 840 px/s, uncapped turn | ±90° lock, 0.16 s guidance delay, 840 px/s, 360°/s turn cap |
| Relay Pod (2) | 44 px ahead, 0.55 s delay, ±3.2° fan | 22 px ahead, 0.30 s delay, ±2.6° fan | 84 px ahead, 0.70 s delay, ±7.4° fan |
| Rail Capacitor (1) | 680 px/s, no delay | 960 px/s, no delay | 1,080 px/s, 0.12 s delay; firing origin and heading fixed at the paid press |
| Interceptor Pod (1) | 160 px, ±45° cone | 225 px, ±25° cone | 140 px, ±75° cone |
| Signal Dart (2) | 2.0 s mark, 680 px/s | 1.6 s mark, 960 px/s | 2.8 s mark, 660 px/s |
| Anchor Shot (2) | 510 px ahead, 0.30 s arm, 2.10 s active, 152 px authored line | 340 px ahead, 0.16 s arm, 1.60 s active, up to 108 px line | 620 px ahead, 0.45 s arm, 2.50 s active, up to 200 px line |

Interceptor clears at most four eligible hostile bolts, not a guaranteed four. Signal Dart itself deals no damage; the next eligible primary contact on the same marked enemy or boss part gains +3, once. Rail's ordinary pierce and intercept rules are unchanged. Ranked Anchor line endpoints may be clipped or rejected by the arena. Rack guidance starts immediately or after the stated delay only when a valid target exists; it is not guaranteed targeting.

Utilities are six active bodies. Recovered Flux Regulator and Supply Cell are timing parts attached to Standard Rig A/B, not extra equipable bodies. The Lab loans both parts without granting them in the campaign. Its rank-five Rig timing rows therefore show the recovered effect; career display continues to distinguish whether the relevant part is owned.

| Utility | Stock | A, representative rank five | B, representative rank five |
| --- | --- | --- | --- |
| Standard Rig | Neutral; shields from pickups | +8 px weapon reach, +2 px ammo/score reach; recovered Flux makes weapon pickups fall at 140 px/s | +2 px weapon reach, +8 px ammo/score reach; recovered Supply makes ammo fall at 245 px/s |
| Engine Accelerator | Fixed +25% steering | 135% steering in transit and while firing | 145% transit, 110% firing; transit only after firing recovery |
| Focus Lens | Unavailable | 80% pattern-width factor | 115% pattern-width factor |
| Vector Lens | Unavailable | +6° heading at right steering | −6° heading at right steering |
| Shield Carrier Core | Unavailable | Unavailable | +8 px shield pickup reach; cap stays three |
| Induction Coil | Unavailable | 816 px/s; 544 px travel cap | 612 px/s; 736 px travel cap |

Focus width is a bounded authored multiplier, not proof of final equal spread for every projectile. Vector is actual movement-linked bias. Both exclude Threadbeam. Induction only admits Stock Missile Burst, Warden Rack, Rail Capacitor or Signal Dart, never their ranked streams. Its capped travel reference does not imply a corresponding distance limit for ordinary Stock shots. The authoritative [Core Fit contract](../../game/profile/core_fit_contract.gd) still owns every admission or denial; the presentation never grants gear, changes a selected path silently, or overrides a first denial.

Authored profiles and existing independent physical tests: [secondary art preview](../../game/art/vanguard/friendly_secondary_art.gd), [utility progression](../../game/combat/utility_progression.gd), [E01](../../tools/e01_missile_specialization_smoke.gd), [E02](../../tools/e02_sweep_disc_live_smoke.gd), [E03](../../tools/e03_warden_rack_smoke.gd), [E04](../../tools/e04_relay_pod_smoke.gd), [E05](../../tools/e05_rail_specialization_smoke.gd), [E06](../../tools/e06_interceptor_rank_smoke.gd), [E07](../../tools/e07_signal_dart_rank_smoke.gd), [E08](../../tools/e08_anchor_specialization_smoke.gd), [E09](../../tools/e09_utility_progression_smoke.gd), [E10](../../tools/e10_focus_lens_smoke.gd), [E11](../../tools/e11_vector_lens_smoke.gd), [E12](../../tools/e12_shield_carrier_smoke.gd) and [E13](../../tools/e13_induction_coil_smoke.gd).

## Exact actual consolidated witness

The [optional matrix](../../tools/rc7_fitting_preview_matrix.gd) runs real Test Lab controls: open actual gear popups and choose via keyboard, activate the actual direct path buttons, compare independently specified literal selected role/path labels, tooltips and accessibility descriptions, verify full visibility and real fitting admission, and ensure the Lab profile and prepared-source state remain unchanged. It covers all four scales (100%, 125%, 150%, 175%):

- 96 admitted secondary paths (8 modules × 3 choices × 4 scales);
- 52 admitted utility paths (13 choices × 4 scales), and 56 selected gear role rows (14 × 4);
- 20 unavailable utility controls, including the Shield A/Stock prohibition; 32 actual selected-denial transitions, including 12 incompatible pairs (two lenses with Threadbeam and Induction with ranked Burst).

Actual tested local C24 commit `f31474aa878e6cfbeeb3ddbb365af0b299dbebc7`, game tree `98f0910d69106698526e87f49942d8e70e55b188`, same game as durable clean C24 `49b0822532d815e692346825ade8acbe5f7ae2f9`. Exact matching local isolated L42 exported PCK SHA-256 `566a90028fd3ca62ec52a060b2651e781048f488aa898d37a8089dd8fcffb856`, Godot `4.7.2.stable.official.ed1daf0bf`. Actual keyboard/control matrix ran with `--headless --fixed-fps 60` in a fresh isolated profile. Final marker and exit 0:

```text
RC7 FITTING MATRIX secondary=96 utility=52 roles=56 denied=20 incompatible=12 selected_denials=32 checks=1410 failures=0
```

Raw final log SHA-256 `46650cb2639ae9d01f0f62ae0ca56413ef5cfa19883d7cab8333b01ecde32e62`. A disposable negative control changed only expected checks from 1,410 to 1,411: all actual 1,410 assertions still passed, count mismatch was reported, marker failures=1 and exit 1. Raw negative log SHA-256 `bbbb52c1cc795f0ec6b64f475928f5209eb37294c393fe4aca7f5da0505480a8`. Neither run had a script/error marker. No production change was justified by this audit.

Run the optional consolidated witness from the repository root against an exact current exported pack, using a fresh isolated profile. For Bash on Linux:

```bash
profile=$(mktemp -d)
XDG_DATA_HOME="$profile" XDG_CONFIG_HOME="$profile" XDG_CACHE_HOME="$profile" \
  "$GODOT_EXACT" --headless --main-pack "$PACK" --fixed-fps 60 \
  --script "$PWD/tools/rc7_fitting_preview_matrix.gd"
```

This is supplemental evidence, not a replacement for existing mandatory native UI, full Windows, certified entry and paid-launch fixtures. It does not measure human playability, native rendering or physical hardware responsiveness, and it does not qualify balance or a release. No additional required CI job is introduced by this optional audit.

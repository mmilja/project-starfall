# Encounter matrix analyzer (L05–L10)

This standard-library Python tool is descriptive evidence validation, not a simulator or a balance optimizer. It reads actual JSONL from the isolated production-source Lab pilot, optionally matching a second verification cycle, and writes a human-readable Markdown report plus an exact JSON summary. Do not equate scripted clears with fun or whole-campaign success.

## Run

```sh
python tools/encounter_balance_report.py \
  --plan /path/to/encounter-plan.json \
  --baseline /path/to/baseline-shards/*.jsonl \
  --attack-key-space model \
  --markdown docs/design/Encounter-Baseline-Report.md \
  --json /path/to/baseline-report.json
```

For the second matched cycle add `--post /path/to/post-shards/*.jsonl`. For mixed logs with exact line marker use `--row-prefix 'L06 row '` (default: each nonblank line must be a JSON object). If using pure stdout redirected from a game run, select the exact emitted marker. Do not pass duplicate shard files. `--partial` is an explicit exploratory/smoke option, can run without a plan, reports missing/error rows and excludes error rows from aggregate evidence; never a complete result. Unexpected/duplicate/malformed keys or changed controls always fail closed. Exit code 0 is evidence admitted, **not all pilots cleared**; exit 2 is invalid evidence.

```sh
cd tools
python -m unittest -v test_encounter_balance_report.py
```

Tests are synthetic contract fixtures only. No gameplay claims are produced by tests.

## Independent manifest schema

A complete claim requires `--plan` pinned from real source selection before the cycle. The plan describes the exact varying scenarios and controls; there is no predetermined per-sector packet quota or fixed case count. Each selected authentic packet/seed/mode can have its own meaningful bands, fittings and policy subset. Either a list of explicit case objects containing the seven case key fields plus six control fields below, or the compact product:

```json
{
  "expected_models": ["model_id_1", "model_id_2"],
  "expected_families": ["intercept", "escort"],
  "full_sector_only_models": ["reserve_only_model"],
  "projectile_models": ["model_id_1"],
  "situations": [
    {
      "route": "orbital_defense",
      "mode": "Normal",
      "packet": "source_packet_id",
      "seed": 1,
      "family": ["intercept"],
      "target_models": ["model_id_1"],
      "model_composition": {"model_id_1": 2},
      "expected_projectile_models": ["model_id_1"],
      "ranks": {"low": 1, "expected": 3, "high": 6},
      "fits": {
        "A": {"primary":"pulse_cannon","secondary":"missile_burst","utility":"standard_rig","secondary_path":"A","utility_path":"A"},
        "B": {"primary":"plasma_spreader","secondary":"missile_burst","utility":"standard_rig","secondary_path":"B","utility_path":"B"}
      },
      "policies": ["commander","escort","threat","center"],
      "variant": "authored",
      "source_signature": "optional baseline pin",
      "packet_signature": "optional baseline pin",
      "debit_q": 4
    }
  ]
}
```

This illustrative schema is not real selected gameplay evidence. Real `expected_models` should enumerate the intended 24 IDs, including separately proven full-sector-only models. “Complete independently planned matrix” means every plan key exactly once with valid controls/results; actual model/family coverage/gaps are separately quantified. Exact signatures, variant and q in a plan are optional baseline pins (explicit names baseline_source_signature, baseline_packet_signature, baseline_variant and baseline_debit_q are accepted, as are the equivalent unprefixed names; conflicting values are rejected); a deliberate post-source intervention may change those values and is disclosed rather than falsely claimed to preserve geometry. Same numeric seed across different mode namespaces is not evidence of an exact match.

Case keys: `route,mode,packet,seed,band,fit,policy`. Mode labels exactly `Normal,Expert,Bullet Hell,Expert Bullet Hell`; band `low,expected,high`; fit `A,B`; policy `commander,escort,threat,center`. Fit controls are `rank,primary,secondary,utility,secondary_path,utility_path`. Rank bands must be strictly increasing where represented and identical across seeds for each packet/mode, fit labels consistent across policies/ranks/seeds for same route/mode/packet. Route uses stable sector ID (see ROUTES in script). Baseline and post must have identical case keys and actual starting rank/fitting/input policy. If observation_hold_ticks is supplied it must also match. Changes in effective policy/fallback due to source variation are disclosed separately, not silently equated.

Every valid JSONL row needs:

- the seven case keys and six controls;
- `variant,source_signature,debit_q` (nonempty text variant; normalize authored empty receipt variant to `authored`);
- `clear,alive` booleans; `seconds` positive finite elapsed seconds; `visible,kills,exits` integer counts; `first_damage_kill_median` finite nonnegative run-level median or null when no kills; `bolt_commits,peak_bolts` actual physical integer counts; `bolt_occupancy_seconds` finite nonnegative recorded occupancy;
- `unshielded_contacts,shields_spent,pickup_offered,pickup_collected,end_tier` integers, same adaptive ledger for offered/collected;
- `enemy_attack_counts,model_seen_counts` objects mapping actual IDs to nonnegative counts; `warning_count,observed_safe_rail_ticks,rail_contact_ticks` integer observations;
- `error` string empty for valid simulation. Dead or unfinished nonclears are valid outcomes; no clear target is force-credited.
- Optional fields: `packet_signature,family,target_models,model_composition,expected_projectile_models,policy_fallback,effective_policy,capsules_collected,secondary_spent,source_action_counts,source_kind_counts,observation_hold_ticks,model_attack_opportunity_counts,accepted_enemy_hit_events,primary_fire_seconds,primary_volley_events,primary_projectile_damage_events,beam_lock_seconds`. Family may be a string or list (multiple meaningful behavior families); target_models an actual authored ID list and model_composition maps to authored counts. The analyzer can supplement plan family/projectile labels, but actual source/model observations remain in the row.

`enemy_attack_counts` is mapped **physical hostile bolt commits** only, not a proxy for shielding, healing, deploy, rails, warning, demo or other action. `--attack-key-space model` is a declaration that both mappings share real model identifiers (omitted entries mean zero commits). If source IDs or uncertain mapping, pass `source` or `unknown`; absent keys cannot prove model-level missing attacks. A repeatedly seen declared projectile model with zero mapped commits is an exposure-gap observation, not a defect. Stronger review requires actual model-specific attack opportunities observed during intentionally preserved hold windows (both opportunity mapping and hold_ticks) in at least two distinct situations. Nonprojectile actors are not judged by bolt count. Record other source behavior in source_action_counts where independently witnessed and pair with the source audit. Source_kind_counts retains original emitted source codes. The optional real primary fire/volley/accepted-damage and beam-lock counters are grouped by primary/rank and paired where appropriate. Damage-events per volley is explicitly not hit probability (piercing/multiple projectiles can yield several events), and aggregate cross-source weapon summaries are not controlled weapon-only comparisons.

## Interpretation

- No fixed per-sector packet count. Duplicate situation fingerprints disclose exact packet-specific signature + q, or full-manifest signature + stable packet + variant + q if packet signature absent. Even source-identical packets can have different surrounding context. Separately cluster shared tactical family + authored model presence/counts as **potential** structural overlap, never geometry equivalence.
- Per-sector/mode/packet, policy and band/fitting summaries always report denominators, clear/loss/unfinished. Duration among clears and all-run resource/contact/pressure metrics are separated, because survival duration and clear conditions differ. Median run-level kill median is not enemy-weighted.
- Fitting changes are whole-fitting contrasts, matched on packet/mode/seed/rank/policy; no dramatic claims about an individual module. Tier band comparisons match actual gear and policy. Flags use published transparent thresholds in the machine and Markdown output. Top candidates are descriptive review rankings, not significance tests, balance targets or mandatory tuning changes.
- Fixed weapon ladders are not pure damage-percentage progressions. A shot geometry/cadence/growth change may affect counterplay, occupancy, access, hit rate or survival without improving median kill time. Interpret paired outcome, time, pressure, contact, recovery and alternate tactical policies together. Do not tune a number merely to optimize the report.
- Warning count, safe-rail ticks and rail contact ticks characterize observed runtime. They do not prove every warning has a visible physical source, a combined reachable escape corridor, or human reaction time. Those require independent source/geometry/real-action witnesses. Whole-campaign routes, return chains, boss component integrity, mode authorization, save isolation and actual human feel are separate checks.

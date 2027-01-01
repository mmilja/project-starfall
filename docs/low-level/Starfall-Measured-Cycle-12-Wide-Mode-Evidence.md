# Measured cycle 12: wider actual same-policy mode and primary sample

**Status:** Optional diagnostic evidence on the unqualified C11 cumulative candidate. No production, tuning, balancing or required gate changes. Not a Windows release qualification.

## Scope and method

Exact parent `c3709eea1628b20a6716d098387b2dd7263cb8fa`, tree `adf84c1c455e64e19b64ce77ab686fb1fe460d48`, game tree `6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`. Fourteen clean isolated matching Godot 4.7.2 stable official Linux headless private Core Lab full-source route executions; actual revision 20. The fixed comparison matrix uses two fresh numbered roots (Orbital Defense 2201, Dead Colony 2202), each with Normal, regular Bullet Hell and Bullet Hell ×2, and Pulse Cannon and Crossline Cannon initial fits. Every one of its twelve cases uses the same optional geometry-aware pilot policy: +0.3s projectile-flight-time target forecast lead and existing continuous-primary boss request, with full 18-step (300ms at 60Hz) input delay and no secondary activation. The actual authored starting tiers are T3 Orbital and T6 Colony. Standard Shield Stock and Missile Burst Stock remain fitted; no artificial HP, rank, shield, charge, drop, ownership or damage. True route and boss states arise from undisturbed physical flight. Neither Lab nor live profile is banked or changed.

The exact same-mode primary pairs share full source signatures, certificate hashes, numbered roots, actual derived enemy and loot streams and actual Q. Normal source domain is separate from regular BH. For each sector the regular BH and derived stress mode have the exact same root, director, enemy and loot streams (independently computed using the attempt seed hash), but different pressure sources and Q. Actual approach and boss inputs, physical sourced hostile bolts, accepted contact/physical pickup conservation, paid budget progress, boss damage records, phase/exposure, deterministic part recovery and terminal settlement are observed. Actual primary held ticks and volley counts are measured, not divided by noncomparable damage event counts to infer accuracy.

The additional two normal Crossline control runs use the same source, actual entry fit and +0.3s forecast policy. They separately evaluate a visible-body avoidance heuristic after ordinary movement targeting: observe consecutive visible physical body positions, estimate current linear movement, sample at 0.30–0.75 seconds near the player lane, and choose a candidate movement target accounting for the 0.3s application delay and currently observed incoming bolts. It does not expose hidden flight route intent or future randomness; it may mispredict turns, queue state and movement. Changes count requested pre-FIFO targets, not guaranteed final steering or avoided damage. The first twelve cases precede this optional control extension; the final script adds the two control cohorts and only enables the extra body observer/selector for their label. For the original twelve archived rows, the absent body-control fields mean zero/empty; their ordinary input policy is unchanged. No new default benchmark or game pilot policy is selected.

All fourteen process logs exited 0 with no warnings/errors. The 1,200 simulated-second observation ceiling permits an alive censor, never a defeat or real-time process timeout.

## Fixed-policy matrix

| Sector / mode / primary | Start → end T | Outcome | Seconds | Accepted hits / shield absorbed | Settled / total Q |
|---|---|---|---:|---|---:|
| Orbital Normal Pulse | 3 → 9 | clear | 254.350 | 3 / 2 | 2236 / 2236 |
| Orbital Normal Crossline | 3 → 1 | defeat | 139.350 | 4 / 0 | 286 / 2236 |
| Orbital BH Pulse | 3 → 8 | clear | 284.233 | 2 / 2 | 2708 / 2708 |
| Orbital BH Crossline | 3 → 1 | defeat | 473.033 | 7 / 0 | 1281 / 2708 |
| Orbital BH×2 Pulse | 3 → 4 | clear | 284.900 | 8 / 2 | 2909 / 2909 |
| Orbital BH×2 Crossline | 3 → 1 | alive censor | 1200.000 | 12 / 1 | 2909 / 2909 |
| Colony Normal Pulse | 6 → 1 | clear | 481.567 | 6 / 0 | 3648 / 3648 |
| Colony Normal Crossline | 6 → 1 | defeat | 373.217 | 6 / 0 | 954 / 3648 |
| Colony BH Pulse | 6 → 7 | clear | 381.633 | 5 / 0 | 4410 / 4410 |
| Colony BH Crossline | 6 → 1 | defeat | 426.633 | 10 / 0 | 1507 / 4410 |
| Colony BH×2 Pulse | 6 → 1 | defeat | 264.200 | 9 / 0 | 2701 / 4736 |
| Colony BH×2 Crossline | 6 → 1 | defeat | 431.183 | 9 / 0 | 1602 / 4736 |

| Fixed-policy denominator | Clear | Genuine fatal | Alive censor |
|---|---:|---:|---:|
| Normal, both weapons/sectors | 2 | 2 | 0 |
| Regular BH, both weapons/sectors | 2 | 2 | 0 |
| BH×2, both weapons/sectors | 1 | 2 | 1 |
| Pulse, all six cases | 5 | 1 | 0 |
| Crossline, all six cases | 0 | 5 | 1 |
| Pulse BH×2, two cases | 1 | 1 | 0 |
| Crossline BH×2, two cases | 0 | 1 | 1 |

Pulse clears both Normal and regular BH selected fresh sources. Orbital BH×2 Pulse also clears, in contrast to C11's fatal stress at another numbered root using the same +0.3s forecast. Colony BH×2 Pulse genuinely dies. Crossline dies in both Normals and regular BHs under this same diagnostic policy; Orbital BH×2 Crossline reaches an actual boss before censor, so it is **not** another defeat. Settled source Q alone does not establish a clear. Its actual boss entry is T5 at 955.733s. Four accepted direct boss contacts reduce T5 to T1; at 1200s its core has 29/147 HP left, one intact missile mount with 25 HP, no confirmed salvage, and no fatal contact. A physical 85% terminal part recovery is offered at the actual destroyed plasma mount and missed. Two other physical 85% part offers, during Orbital BH×2 Pulse and Colony Normal Pulse, are also missed. All three are natural deterministic offer births, not injected, and no career bank follows.

The extra visible-body controls are a failed comparative heuristic, not a bug fix. Orbital Normal Crossline ordinary forecast dies at 139.350s, four enemy contacts, 286/2236 Q; its visible-body control dies earlier at 53.233s with three enemy contacts and one incoming shot, only 49/2236 Q and 60 revised candidate targets. Colony Normal Crossline ordinary forecast dies at 373.217s, five enemy contacts and one enemy secondary, 954/3648 Q; its control dies at 399.067s with five enemy contacts plus three enemy secondary hits, same 954/3648 Q, two collected weapon pickups, and 217 revised target candidates. Longer survival does not prove a stronger pilot. These runs do not establish that visible-body avoidance is universally bad; this specific finite heuristic did not rescue either normal Crossline against its own source.

Across all fourteen runs (including the two controls): five genuine clears, eight fatal defeats, one alive censor, 93 accepted contacts including seven shields absorbed and four boss-stage contacts, 4,996 sourced hostile bolt records, 61,338 actual primary volley callbacks including 5,392 boss-stage volleys, 159 paid settled packets, 1,118 actual boss HP deltas, 13 non-core component destructions, 12 sourced boss bolt commitments, 11 deterministic component recovery decisions and three physical births, all missed. The regular BH and BH×2 Orbital Pulse clears each preserve exactly the 2-HP missile mount, offer and confirm Warden Missile Rack salvage through the real nonbanking terminal; other clears destroy their relevant components. These are counts of the observed actual runs, not independent samples or ratios of firing accuracy.

The fixed matrix happens to have two fatal defeats among four selected BH×2 cases (one additional censor), but the desired global 50–60% weakest-level failure target is **not established**. There are only two sector roots, two primary identities, and a clearly visible pilot/weapon-control limitation in Normal/BH Crossline. Do not equate the censor to a fatal defeat, average across weapon families to hide regular-mode losses, or use one source's results to justify a blanket or sector-specific health/resource/firing adjustment. Hold/forecast is an optional comparison policy, not silently adopted. Future objective qualification should cover wider roots, all relevant primary identities and actual starting tiers with viable counter-policies and physical source receipts, alongside human playtesting.

## Replay

From repository root, import with the pinned editor and unique isolated HOME/XDG directories per case. Cohorts 0–13:

    godot --headless --path game --script tools/measured_cycle12_wide_mode_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Supply an absolute script path if needed. One actual `WIDE_ROW` and `WIDE_COMPLETE` line and process exit 0 required. Exact process archive SHA-256 `5b695bd974473937ae81159600b2ffa85805b35f57e5e16ed3f97fdeb81a06f9`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle12/Wide-Mode-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle12_wide_mode_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle12_wide_mode_report.py' -v

Three unittest methods cover complete matrix and archive replay, 33 altered receipt controls, and two mismatched paired-cert controls. These are replay checks, not extra engine executions.

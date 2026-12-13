# GF06 | Internal finale earning and boss comparison

## Authored credit budget

Internal `gf06_finale_fixture.tscn` only. Same three authored Final Armada waves, their real threats, terminal, and the original Relay Wall missile refill. The separate `gf06_fixed_bastion_fixture.tscn` starts the real terminal at a chosen comparison tier (default 8), with no earned credits. Both use the GF05 profiles for Pulse and Plasma Spreader. No global maximum change, public route or economy change, profile field or new release.

| Wave | Once-only beat | Visible optional +1 (logical px) | Actual clear | Absolute floor |
| --- | --- | --- | --- | --- |
| Picket Line | Marked Rook killed or ordinary exit | x430, y864 at age 1.0, reveal begins; reachable before a fast kill | +1 | 2 |
| Relay Wall | Coordinator interrupted or first pressure boundary at age 2.5 | x570, y864 at age 2.0, away from linked lanes and the actual x360/y700 missile refill | +1 | 4 |
| Fleet Gate | First rail interval resolved at age 4.4 | x504, y864 at age 4.4, reachable from the center gap before the curve warning | +1 | 6 |

The optional mark is a static visible pickup, collected using actual swept ship contact and expires at the wave transition. Neither it nor a skipped beat is a clear blocker. A skipped valid beat is paid at clear. Credits settle once after the existing damage/ordinary pickup order and before the absolute floor; combined settlement shows actual tier and protected tier. Fatal steps discard queued power. Optional at cap earns the existing pickup score, automatic at cap earns no score. Retry/new sector reset. No change to existing terminal/fatal tie handling.

## Actual natural-entry results

Godot 4.7.2, Classic, actual starter-equivalent Pulse or Spreader and standard other slots, both keyboard and mouse, same offers and authored threats. Twenty complete natural routes (five policies × two primaries × two inputs). Rough runs deliberately take an authored Relay linked contact and a real Fleet curve contact, no injected hits. The all-miss routes use the mirrored Fleet curve instead of touching the optional landing-side pickup. The pilot spends a normal secondary charge at entry and collects the preserved missile refill; all boss entries have two charges and full shield. No shield used to cover those deliberate hits.

| Policy | Picket | Relay | Fleet / actual boss entry | Lives |
| --- | ---: | ---: | ---: | ---: |
| All offers, clean | 4 | 7 | 10 | 3 |
| Miss Relay, clean | 4 | 6 | 9 | 3 |
| Miss Relay, two actual hits | 4 | 5 | 7 | 1 |
| All misses, two hits, protected | 3 | 4 | 6 | 1 |
| All misses, two hits, control | 3 | 4 | 5 | 1 |

Every trace produced the specified clear tiers, three offers, exactly the intended collections and expiry, and six automatic credits. Tier 10 was first reached on the last true clear and retained for the 2.017 s warning before actual boss spawn on all four clean/all-collect traces. The separate early-attack branch cleared Picket in 3.967 s, after the optional offer (collected 1.233), then stopped the coordinator 1.100 s into Relay before its first linked attack. Relay's optional offer still appeared and expired at clear without holding the wave. Controlled same-step tests (separate from natural runs) check an actual Fleet clear with an inserted already-committed contact for surviving and fatal outcomes; prior-pilot damage settlement, cap and duplicate-credit boundaries remain covered.

## Command Bastion at fixed entry power

Sixteen fixed flights: same actual unmodified boss, center start, full three lives, two charges, full shield, matched gear/input; fire only during the exposed core opening, no shield/missile used. Both inputs produce identical results for each row.

| Tier | Pulse: seconds / openings | Spreader: seconds / openings |
| --- | --- | --- |
| 6 | 4.300 / 1 | 21.817 / 4 |
| 7 | 4.317 / 1 | 21.817 / 4 |
| 8 | 4.317 / 1 | 21.783 / 4 |
| 10 | 4.300 / 1 | 21.067 / 4 |

All sixteen fixed flights retained all lives. All twenty natural entries also defeated the boss with their entry lives intact, including four real one-life Tier 7 entries (both weapons and inputs). All-miss protected tier 6 is genuinely reachable, but control tier 5 was viable under this scripted policy too. The Pulse route observes the ambush discharge but can eliminate the core in its first opening at every tested power; higher levels barely change the time. Spreader goes through several openings, and wide incidental hits remove different assemblies depending on rank. All samples use the existing core and openings; there is no hidden HP change. This is a material balance finding, not evidence that the game is already satisfying.

**Decision:** earning and recovery arithmetic are validated technically, but the boss does not yet distinguish high Pulse ranks or balance the narrow/wide weapons adequately. Keep the candidate internal; investigate a boss opening/core-pressure comparison at the Tier 8 target before public rollout. Do not tune the entire campaign or assume typical players reach Tier 10 from clean scripted traces. Human playthroughs are still needed to evaluate fun, readability and actual rank prevalence. This completes the planned GF implementation/evidence sequence, not public progression or release acceptance.

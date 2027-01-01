# Measured cycle 7: authored Colony entry, paid secondary and aim sensitivity

**Status:** Optional measured evidence on the unqualified C5+C6 cumulative candidate. No production, tuning, balancing, or gate changes. This is not a release qualification.

## Scope

Parent `cd4ebdb2131f147835b5f76fc7245227694b9a7c`; exact tree `4491f11faa40c552f8752ff7d9e0fafa97edb090`; game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Six clean isolated actual Godot 4.7.2 stable official Linux headless editor processes, each launching the real Core Lab full-source Dead Colony route, pressure revision 20, root 2002. The ordinary regular Bullet Hell source is the exact previous measured C6 defeat (source and certificate, fit, entry resource state, settled Q, contact totals and outcome all revalidated).

Use the actual authored sector starting tier (T6 for regular Bullet Hell; T11 separately sourced Expert). The geometry-aware `n04_priority` ordinary aim/movement pilot retains 18 ticks (300ms at 60Hz) of decision latency. For paid arms, a separate identical FIFO queues the existing secondary input when an observable vulnerable, visible enemy is within 90 horizontal units, ahead of the ship, with charge available and at least 180 ticks since the last decision. It does not inject charges or target damage. The stock Missile Burst is the same fit in all arms, and the Standard Shield utility remains Stock. Each actually paid command is observed spending exactly one existing charge and creating three actual distinct rays from one muzzle; the report joins queued commands to later physical launch and resource transitions. The test stops at actual boss entry, genuine defeat, or alive censor at 1,200 simulated seconds. No boss clear, campaign bank, or permanent ownership is claimed.

The separate forecast arm adds 0.3 seconds to the existing projectile-flight-time target position prediction. It does **not** shorten, remove, or bypass the 300ms command FIFO; aim is still applied 18 simulation ticks after decision. This distinguishes a delayed pilot's predictive aim from the game balance. It is an optional pilot comparator, not a production change or a proposed universal targeting policy. Crossline and Plasma use their existing geometry-aware aim; they are not presumed equally represented by this pilot.

## Observations

| Source / primary | Paid | Forecast lead | Stage | Seconds | Accepted hits | Entry → end T | Settled / source Q |
|---|---:|---:|---|---:|---:|---|---:|
| BH Pulse Cannon | 0 | 0 | defeat | 312.683 | 11 | 6 → 1 | 3283 / 4410 |
| BH Pulse Cannon | 2 | 0 | defeat | 312.683 | 11 | 6 → 1 | 3283 / 4410 |
| BH Crossline Cannon | 2 | 0 | defeat | 455.667 | 8 | 6 → 1 | 1149 / 4410 |
| BH Plasma Spreader | 2 | 0 | defeat | 743.900 | 9 | 6 → 1 | 1563 / 4410 |
| Expert Pulse Cannon | 2 | 0 | boss entry | 312.500 | 1 | 11 → 12 | 3655 / 3655 |
| BH Pulse Cannon | 3 | 0.3s | boss entry | 346.550 | 3 | 6 → 7 | 4410 / 4410 |

Five BH arms have identical certified source/certificate, source budget, root, entry tier and pressure revision. One independent Expert arm broadens the check but is not a paired difficulty comparison: it has a different authored source and starting tier. The two BH Pulse zero-lead results agree exactly in elapsed time, 106 actual defeated actors, 11 accepted contacts (nine incoming shots, one enemy secondary, one enemy contact), resource gains and fatal outcome, despite two legitimate paid volleys. The forecast counter reaches the actual boss with three accepted contacts (two incoming shots, one enemy secondary), 131 defeated actors, one physical charge pickup supplying the third paid volley, and the full source budget resolved. This is a genuine matched feasibility counterexample to an unavoidable defeat under the ordinary pilot, not a victory or a conclusion about all seeds, modes, primaries or humans. The longer-lived alternate-primary failures resolved considerably less of the route, so longer survival cannot be equated to stronger progression. No individual primary or secondary efficacy ranking is established.

Across the six executions: 590 actual actor entries, 568 defeat events, 1,552 sourced hostile bolt records, 43 accepted contacts, 21 collected primary-tier increments, one accepted charge gain and 11 exact paid charges spawning 33 physical projectiles. No shields were collected/absorbed in these sampled prefixes; this is not evidence that the shield system or drops are wrong. Charge usage, tier degradation, fatal pending-gear cleanup and all resource deltas reconcile. All stages were nonbanking and the separate live profile remained unchanged. No conclusive balance change is justified by any one finite pilot cohort. Future representative checks should distinguish actual goals (survival, settled Q, boss entry, full victory) and predictive aim policy instead of treating raw hit count alone as difficulty.

## Replay

From repository root, use the pinned Godot editor and isolate HOME/XDG directories for each process. Import project resources normally. For each cohort 0–5:

    godot --headless --path game --script tools/measured_cycle07_colony_counter_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Use an absolute script path if launching outside the project. Each actual process must exit 0 and emit one `COUNTER_ROW` and `COUNTER_COMPLETE` line. The report rejects errors, missing rows, invalid source/fit, contradictory outcome, incorrect physical ammunition, timing or resource ledger records, and unmatched source certificates.

Archived exact receipts, SHA-256 `b202b1460e7de926d261812cb469fc2c1964586ce9afdb6dabf40fa379b2311f`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle07/Colony-Counter-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle07_colony_counter_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle07_colony_counter_report.py' -v

Four unittest methods contain exact C6 comparison, complete archive replay, 25 mutated-row controls, and a mismatched BH source-certificate control. These are replay checks, not additional actual engine executions.

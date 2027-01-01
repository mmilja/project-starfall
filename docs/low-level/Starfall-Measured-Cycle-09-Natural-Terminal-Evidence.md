# Measured cycle 9: natural late-sector bosses and recovery counters

**Status:** Optional diagnostic evidence on the unqualified C8 cumulative candidate. No production, tuning, balancing or required gate changes. Not a Windows release qualification.

## Scope and method

Exact parent `e0b41b96dec5a3dd3d2249fe0d27726391af288e`, tree `94b751115c4ff494fe9c2a1e690733ed64da6ba9`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Eight actual isolated matching Godot 4.7.2 stable official Linux headless private Core Lab full-source route executions, pressure revision 20. The existing geometry-aware `n04_priority` pilot uses real authored starting ranks and the existing 18-tick (300ms at 60Hz) input FIFO. Standard Shield Stock and Missile Burst Stock remain fitted; these pilots use primary only. No injected HP, rank, shield, charge, drop, ownership or damage. All approaches and terminal encounter states arise from real fixed-step flight. Neither Lab nor live profile is banked or changed.

Five ordinary cases extend previous natural preboss route observations from C6 and C8; the validator joins their exact source certificates, fit, total/settled Q, observed boss entry time and actual resource state to those earlier receipts. Three separate, explicitly boss-only comparators keep the same exact source and boss entry. Two prioritize a genuinely falling terminal-part recovery when it nears the ship; ordinary bolt/curve avoidance remains applied before the same 18-tick FIFO. Their request counts are pre-FIFO candidate targets, not guaranteed final steering or collection. The third uses the existing continuous-primary boss test policy, still through the identical FIFO, with unchanged aim/movement and approach. The first six logged runs used the initial six-case probe; the final script adds the two subsequent observed-counter cohorts and enables the existing constant-fire option only in its designated seventh-index control. All eight processes exited 0 with no warnings/errors. The 1,200 simulated-second observation ceiling is an alive censor, never a defeat or real-time process timeout.

Record actual boss HP deltas from admitted entry through terminal outcome, unique component destruction, phase/cycle samples and actual exposure transitions, sourced hostile bolt and curve commitments, physical recovery birth and lifecycle, accepted contacts and resource ledger changes, and intact/eligible/confirmed salvage. Sampled exposure time is reconciled with step transitions. Not all boss hazards emit a bolt, and accepted hit count is not a measure of every attack or visible danger.

## Observations

| Source / primary | Boss policy | Actual entry → end tier | Total / boss seconds | All / boss hits | Entry HP → ending HP | Outcome |
|---|---|---|---:|---|---|---|
| Colony Normal Pulse | ordinary | 7 → 7 | 1200 / 865.167 | 4 / 0 | [98,20,20] → [70,0,0] | alive censor |
| Colony Normal Pulse | recovery focus | 7 → 8 | 1200 / 865.167 | 4 / 0 | [98,20,20] → [70,0,0] | alive censor |
| Crimson Normal Plasma | ordinary | 6 → 7 | 1200 / 348.533 | 12 / 0 | [163,26] → [79,0] | alive censor |
| Crimson Normal Plasma | recovery focus | 6 → 7 | 1200 / 348.533 | 12 / 0 | [163,26] → [78,0] | alive censor |
| Horizon Normal Pulse | ordinary | 13 → 13 | 1200 / 809.400 | 0 / 0 | [104,20] → [81,0] | alive censor |
| Horizon Normal Pulse | continuous boss primary | 13 → 13 | 412.633 / 22.033 | 0 / 0 | [104,20] → [0,0] | clear |
| Horizon BH Pulse | ordinary | 8 → 8 | 1200 / 748.167 | 9 / 0 | [104,20] → [83,0] | alive censor |
| Armada Normal Pulse | ordinary | 11 → 11 | 415.367 / 37.100 | 2 / 0 | [228,26,26,26] → [0,0,0,0] | clear |

Two genuine clears, six alive censors, no fatal defeats across the eight executions. This includes three same-source comparators and is not an independent mode-failure rate. Ordinary Armada reaches the Command Bastion at the exact C8 prefix duration and defeats it naturally in 37.100s. All components are destroyed, so there is no intact eligible/confirmed salvage; no career gear banking is claimed. None of the eight sampled boss fights accepted a boss-stage contact. There were 43 accepted approach contacts, 871 actual component damage events, 12 component (non-core) destructions, 196 physical boss bolt commitments, three physical curve objects joined to their corresponding sourced bolt, 10 deterministic part recovery decisions, and four physical recovery births (three collected, one missed). Totals include repeated same-source counter cases. No proof of universally safe boss gameplay or a complete attack coverage census follows.

The strongest result is the Normal Gravity Custodian matched pair. The ordinary open-only primary approach reaches the boss at 390.600s, T13, and leaves 81 of 104 core HP after 809.400s at the 20-minute overall observation boundary. The continuous-fire comparator reaches the **identical actual boss entry** with the same fit, certified source, HP and resource state, retains 300ms input delay, and clears both actual components in 22.033 boss seconds, 412.633 overall. Both record zero accepted boss contacts. This is a material pilot firing-policy artifact before any balance conclusion; the actual boss can be defeated rapidly with the same starting state and physical contact rules. It is not evidence that every boss is properly balanced or that the game's ordinary human fire cadence should change. BH Horizon remains a separately sourced alive-censored ordinary observation, not an unavoidable defeat.

The Foundry Sentinel's actual first support destruction at T7 creates one deterministic 37.5% terminal part recovery offer at the exact lethal source position [251,266] and frame 20397. Its ordinary pilot misses at frame 20610; the boss-only focus comparator requests visible falling-cargo priorities and physically catches that same offer at frame 20569, increasing T7 to T8, with the same final core HP 70. This proves an actual recovery path, not that it necessarily rescues the fight. Both Veil Frigate pilots physically collect the same 84.38% offer after destroying the emitter (frame 53645 birth, 53805 collection, T6→7); the comparator requested 55 visible pickup target changes but changed final core HP by only one. Neither defeats it by cutoff. The BH Gravity Custodian T8 support destruction yields a 56.25% chance rejected by its actual deterministic draw, with no physical offer. The normal high-rank Custodian and Armada part decisions correctly have zero chance, not guaranteed loot. No synthetic grants or offer farming occurred.

No production or balance adjustment is justified from single-seed pilot sensitivity alone. Ordinary prefix and terminal outcomes must be distinguished. The confirmed natural recovery mechanism, existing constant-fire policy and primary-specific aiming behavior should guide future matched qualification and human playtesting rather than increase difficulty or inflate boss health from raw censor counts.

## Replay

From repository root, import with the pinned editor and unique isolated HOME/XDG directories per case. Cohorts 0–7:

    godot --headless --path game --script tools/measured_cycle09_terminal_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Supply an absolute script path if needed. One actual `TERMINAL_ROW` and `TERMINAL_COMPLETE` line and process exit 0 are required. Archived exact process receipts SHA-256 `90cdb6ff390fa451362f8dd4d32061c1d3580312ea248850775e83227c363921`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle09/Natural-Terminal-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle09_terminal_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle09_terminal_report.py' -v

Four unittest methods cover complete archive replay, exact previous natural approaches across five route prefixes, 24 mutated receipt controls and mismatched source rejection; deterministic part chance and physical birth/collection are independently recomputed. These are replay checks, not additional actual engine executions.

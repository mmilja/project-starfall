# Measured cycle 6: physical gear demonstration and recovery

**Status:** Optional measured evidence on the unqualified C5 cumulative candidate. No production edits or balance changes. This does not qualify a Windows release or replace required checks.

## Scope and method

Source parent `c5bc8e81c72ea89a2525bda41c43650b8aaae6f9`, tree `005e3b0ccfd25064789be6abe7e515cb80dc252b`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Actual Godot 4.7.2 stable official Linux headless editor, isolated private Core Lab full-source route launch; pressure revision 20. Six completed process logs with exit code 0 and no errors. An initial run before importing the dependency sidecars emitted asset-load errors and is excluded; five clean reruns reproduced the original ordinary row results exactly, including the later outcomes.

Authored sector starting tiers were used. The existing geometry-aware `n04_priority` full-route pilot submits all aiming and primary decisions through the existing 18-step (300ms at 60Hz) FIFO; it does not activate secondary charges. The paired Colony recovery-focus control enables only the existing optional marked-cargo priority and safe-rail pickup focus, with identical source signature, certificate, fit and latency. It is not a new default pilot. The observer neither inserts enemies nor changes health, charge, rank, pickup, ownership, or gate state. The prefix stops at the actual boss entry (not a victory), genuine defeat or 1,200 simulated seconds (alive censor). All actual pending gear is nonbanking; neither the private Lab profile nor live profile changes.

Every preflight route was certified. Observe actual actor entry and lethal source serials, issued demonstration gate receipts, demonstrator bolt commitments, physical capsule births at exact lethal source positions, collection signals, missed capsules and pending unlocks. Terminal-only modules are introduction witnesses, not salvaged or banked. The validator consumes complete logs, enforces exact source/fit/latency/receipt shape, joins distinct intro and later carrier identities to actual sources, enforces ordered physical commitments and requires a collected capsule before pending ownership; fatal outcome clears pending ownership.

## Observations

| Source (rank / primary) | Policy | Outcome | Seconds | Accepted contacts | Physical gear collected |
|---|---|---|---:|---:|---|
| Colony Normal (6 / Pulse Cannon) | ordinary | boss entry | 334.833 | 4 | Rail Capacitor, Anchor Shot; Sweep Disc missed |
| Colony Normal (6 / Pulse Cannon) | recovery focus | boss entry | 338.067 | 4 | Rail Capacitor, Anchor Shot, Sweep Disc |
| Crimson Normal (8 / Plasma Spreader) | ordinary | boss entry | 851.467 | 12 | Threadbeam |
| Hive Normal (8 / Pulse Cannon) | ordinary | boss entry | 353.117 | 1 | Interceptor Pod, Quick Charge Cell |
| Armada Normal (9 / Crossline Cannon) | ordinary | alive censor | 1200.000 | 4 | Signal Dart |
| Colony Bullet Hell (6 / Pulse Cannon) | ordinary | defeat | 312.683 | 11 | Rail Capacitor, subsequently discarded |

Across six independent executions: 885 entered actor instances, 832 actual defeats, 120 sourced demonstrator bolts, 12 gate commitment records, 9 later gated recoveries, 11 physical capsule births and 10 legitimate catches. This total includes the paired control and must not be interpreted as independent random seed samples. The Normal Colony ordinary and matched recovery-focus control witnessed the exact same three source commitments and three later carrier lethal origins. Only the latter caught the Sweep Disc, at frame 14787 after birth at 14629. The ordinary trace missed it at frame 14827. Both entered the boss and incurred four contacts; the recovery-focused prefix was 3.234 seconds longer. This is a feasible physical collection counterexample, not a balance claim or reason to automatically bank missed cargo.

Crimson's Flare Cannon and Hive's Relay Pod each had a completed source introduction before the terminal, but no terminal salvage is claimed. Hive's Interceptor Pod's single successful source commitment removed four genuine friendly projectiles; its two eligible attempt indices are not two mandatory successful removals. The later distinct carrier death and physical capsule were observed. Armada's Signal Dart committed both ordered indices before later independent carrier destruction and collection, but the route censored alive before the boss. The BH Colony route has no Normal teaching gate installed, and a genuine fatal outcome removed the previously collected Rail Capacitor from pending gear. No mode or cross-sector aggregate balance conclusion follows from those ordinary pilots, particularly as their secondaries are unused. The Armada alive censor is not a defeat or a clear. No thresholds, sector pacing, damage, loot rates, or production pilot behavior were changed.

## Reproduce

From repository root, import the project with the pinned Godot editor and supply isolated HOME/XDG directories for each optional diagnostic invocation. Example for the Colony ordinary row:

    godot --headless --path game --script tools/measured_cycle06_equipment_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Repeat cohort 0 through 4 with ordinary policy; separately run cohort 0 with `--policy=recovery_focus`. The process should exit 0 and print exactly one `EQUIPMENT_ROW` and completion line. The script path may be supplied absolutely when launching outside the project. Preserve exit code in `exit` and full output in `flight.log` per run.

Archived exact receipts, SHA-256 `ca350a6bbd7035db35e89e09066f8ce65722f1dde61f9bf95e6176faa276a4d1`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle06/Equipment-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle06_equipment_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle06_equipment_report.py' -v

Mutation controls exercise source, timing, rank, physical commitment, separate source serial, exact capsule birth, duplicate/invalid collection, fatal cleanup, censor classification and matched-certificate rejection; they do not represent additional engine launches or loosen existing gates.

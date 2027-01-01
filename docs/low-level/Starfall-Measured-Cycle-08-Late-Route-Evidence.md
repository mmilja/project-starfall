# Measured cycle 8: late-route progression, cross-branch aim and tether counter

**Status:** Optional measured evidence on the unqualified C7 cumulative candidate. No production, tuning, balancing or required gate changes. Not a Windows release qualification.

## Scope and method

Exact parent `6a341e8b70974b12c8392befec3a07606a1e1c79`, tree `c04395aee40274bdbcb688a2b894726fc4b133e3`, game tree `9603c620880fcefcf998a6c32e22f8cbf8f869f4`. Six actual isolated Godot 4.7.2 stable official Linux headless private Core Lab full-source route-prefix processes, each pressure revision 20 and authored T9 entry. All main movement/primary decisions retain the existing 18-tick (300ms at 60Hz) FIFO. Standard Shield Stock and Missile Burst Stock remain fitted; these pilots do not activate secondaries. No rank, position, damage, charge, enemy or pickup is injected. Routes stop at actual boss entry (not victory), genuine fatal outcome or an explicit alive censor of 1,200 simulated seconds. Neither Lab nor live profile is banked or changed.

The ordinary Armada Crossline row repeats C6's exact alive censor. The same-source comparisons use (a) Crossline with an optional candidate aiming branch comparator that selects the sole in-bounds alternating lobe instead of the nearer clipped lobe when exactly one is reachable, and (b) Pulse Cannon with ordinary geometry aim. Branch correction counters count candidate evaluations, including candidates the existing pilot may not select, not actual fired hits or selected input commands. Horizon compares Normal and regular Bullet Hell separately, plus the same-source BH voluntary visible warning safe-lane target comparator. It only uses an existing tether's visible geometry during its warning/active window and retains the identical 18-tick delay. Its counter counts requested pre-FIFO target changes, not guaranteed final steering or successful avoidance.

Logs record actual actor entry, defeat and exit identities; live remaining actors at stop; actual shot source commitments and accepted contact receipts; pickup resources and exact reconciled final values; settled wave, Q debit and observed wave sample durations; and physical tether warning/active/overlap observations. Visible samples mean an actual visible enemy ahead of the ship. Danger samples mean visible enemy, sourced bolt present, physical mine present, or current rail at sample time. Neither is a complete human threat or pleasure metric. Accepted damage events and primary volley counters are not an accuracy ratio.

## Observations

| Source and primary | Policy | Stage | Seconds | Accepted hits / shield absorbed | End rank | Packets settled | Settled / source Q |
|---|---|---|---:|---|---:|---:|---:|
| Armada Normal Crossline | ordinary | alive censor | 1200.000 | 4 / 0 | 6 | 16 | 4610 / 6712 |
| Armada Normal Crossline | reachable branch | alive censor | 1200.000 | 7 / 0 | 6 | 19 | 4916 / 6712 |
| Armada Normal Pulse | ordinary | boss entry | 378.267 | 2 / 0 | 11 | 26 | 6712 / 6712 |
| Horizon Normal Pulse | ordinary | boss entry | 390.600 | 0 / 0 | 13 | 30 | 5559 / 5559 |
| Horizon BH Pulse | ordinary | boss entry | 451.833 | 9 / 1 | 8 | 30 | 7339 / 7339 |
| Horizon BH Pulse | tether aware | boss entry | 459.200 | 8 / 1 | 9 | 30 | 7339 / 7339 |

Armada's three rows have the same route root, exact source/certificate, entry tier and total Q. C6's ordinary reference reproduces the same wave gates, hits, resources, settlement, elapsed time and alive censor. At the censor it has one active cyclic Wraith (`r23_2_7_sweep`), health 3, visible 1.0, damageable. The branch comparator recorded 5,779 candidate projection corrections, cleared three additional packets (+306 Q), but still censored with one active cyclic Wraith (`r23_3_6_relief`), the same health/visibility/damageable status and more accepted contacts. A single observed low-edge actor at a censor is not proof of an infinite flight or impossible geometry. Both Crossline runs had many completed lengthy earlier packets, not only a single final delay: ordinary `r23_1_6` 152.217s, `r23_2_5` 152s; branch comparator 122.117s and 136.150s respectively. Same-source ordinary Pulse completed those packets in 25.583s and 28.100s and reached the real boss at 378.267s, with all source Q settled, 184 actual enemy defeats and two accepted contacts. These are pilot/primary-specific differences, not proof one weapon is globally stronger or other weapons need damage buffs.

Normal Horizon and regular BH are separately authored mode sources, not exact matched encounters. BH has 7,339 total Q versus Normal 5,559. Both BH rows use one identical source and reach the boss with full Q; the sole observed actual tether window (`r22_4_4_tether`) overlaps three ship sample ticks and causes one accepted tether hit in the ordinary row. The visible-warning counter requests 119 safe-target changes, observes zero overlap ticks, zero tether contacts and one fewer total accepted hit, at the cost of 7.367 additional simulated seconds. Other contacts differ (ordinary 8 incoming +1 tether; counter 7 incoming +1 enemy contact); the counter is feasible in this seed, not proof of universally safer play. Normal mode's prefix, BH prefixes and Armada Pulse prefix are not full boss clear measurements.

Across six executions: 1,105 actor arrivals, 1,056 actual defeat events, 36 actual exit events, 2,939 sourced hostile bolt records, 30 accepted contacts (two shield absorbed), and 151 settled budget packets. Totals include matched repeated seeds and alternative pilot/primary policies, not independent samples. No ungrounded difficulty, pacing or balance change should follow from these six prefixes alone. Future real playtesting must assess weapon feel, readability, route completion and counter accessibility.

## Replay

From repository root, use the pinned Godot editor and isolate HOME/XDG directories for each process. Import project resources normally. Cohorts 0–5:

    godot --headless --path game --script tools/measured_cycle08_late_route_probe.gd res://rc/private_core_entry.tscn -- --cohort=0

Supply an absolute script path if needed. One actual `LATE_ROW` and `LATE_COMPLETE` line and exit code 0 are required per process. The initial observer implementation retained signal-captured references at shutdown; it is excluded from archived evidence. The optional probe now disconnects every added listener before closing its actual scene; final six reruns reproduced every observed row byte-for-byte, exit 0 and no shutdown warnings/errors.

Archived exact receipts, SHA-256 `4754488ba7149d4fb6c8cab927e0b7157da887f69331684d75fd6cf959fcd532`:

    mkdir -p "$OUT"
    tar -xJf docs/design/evidence/measured-cycle08/Late-Route-Receipts.tar.xz -C "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python tools/measured_cycle08_late_route_report.py --logs "$OUT"
    PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle08_late_route_report.py' -v

Four unittest methods cover complete archive replay, exact C6 alive-censor reproduction, actual receipt mutations, and mismatched paired source rejection. These are replay checks, not additional actual engine executions.

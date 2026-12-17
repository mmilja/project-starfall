# RC4 Q02 — Ordinary enemies: durability only

## Question

Do selected ordinary enemies need enough health to perform more of their authored attacks, or is more health just extra cleanup? This card compares candidates without changing campaign balance. Q03 owns actual Normal ramp values. Q04–Q06 own Expert and Bullet Hell tuning. Boss HP is outside Q02, including the Orbital Expert Plasma Spreader discrepancy identified in Q01.

## Method

The RC3 strategy Lab mounts actual Orbital Defense and Hive manifests in all four modes. Within a matched set, the seed, admitted source signature, paid budget, starting rank, gear, input control and scripted pilot are identical. Use the same roots as Q01. Each of the eight mode–sector combinations runs low/keyboard, expected/keyboard, expected/mouse and high/mouse; each combination repeats at 1×, 1.5× and 2×, for 96 sorties. Rank is matched within, not compared across, a triplet.

Only eligible named Orbital Rooks and Hive escorts/coordinators get the variant. Required carriers, equipment demos, explicit reward enemies and controlled attack sources are excluded. The Lab observer applies the ceiling of base HP × multiplier on actual entry while retaining any authored starting damage. It does not change firing rules, enemy types, ship damage, spawn/path parameters, loot rules, mode/seed logic, or the real campaign catalog. Later rank differences can follow organically from actual pickups and contacts. These are exploratory post-admission variants, not authority to change a certified pressure packet without rebuilding its source and verifying legality.

Record committed Rook muzzle shots and actual linked Hive escort shots (not pending warns or grants of a command). A commander need not emit a projectile itself. A return or a changed branch can change the number of ships that actually enter even when the authored source is the same. Report both counts and shot rates rather than treating unmatched actors as exact pairs. Hit-to-defeat excludes escapes and untouched ships; actor outcome captures returns/withdrawals only for their measured appearance, and an actor still present at the diagnostic end is censored. Full sortie clear, accepted contacts and low-rank actual collections are separate from role-level counts. No Lab run banks progression.

## Reproduce

With Godot 4.7.2, import the source project, then run each matrix case with an isolated user directory. The case is mode index (Normal, Expert, Normal Bullet Hell, Expert Bullet Hell), sector index (0 Orbital, 3 Hive), rank class, and input. For example, from repository root:

```sh
godot --headless --path game --fixed-fps 60 \
  --script "$PWD/tools/q02_ordinary_durability.gd" res://rc/private_core_entry.tscn \
  -- --q02-case=0:3:expected:mouse
```

Supply one complete log per case to `python3 tools/q02_summarize_durability.py LOG ...`. It refuses missing or repeated pairs, unsuccessful probes, mismatched source, rank or gear, and reported HP that disagrees with the variant. This exhaustive diagnostic is opt-in. The required per-PR and batch Windows checks are unchanged.

## Findings

All 96 sorties cleared with zero accepted contacts. All 24 low-rank sorties collected at least one upgrade; worst pre-boss quiet time was 2.983 s. That says this scripted pilot could still progress, not that these settings are fair or engaging for human players. The scope is two sectors, one starting loadout per mode and one root per mode/sector, not a population-wide balance conclusion.

- **Rook:** 140 → 220 → 240 actual muzzle commitments, on 500 → 505 → 507 actual entries, respectively. In Normal, 15 → 26 → 31 shots on the same 84 entries; median first-hit-to-defeat was 0.150 → 0.250 → 0.350 s. The first HP increase buys more actual firing for a smaller added time; 2× buys less across all four modes. Q03 should start with selected 1.5×-equivalent Normal Rooks as a candidate, using authored local HP profiles and fresh source pricing. Do not copy the Lab override into the campaign.
- **Hive:** 0 → 0 → 11 linked escort muzzle commitments across all modes, and **none** in Normal at any multiplier. The coordinator still dies quickly, so adding HP alone does not establish a meaningful opening in the tested Normal formations. Keep stock HP as the Normal default; compare readable ingress/first orders, timing and player response before increasing durability. Count the resulting escort shots as actual commits, not the coordinator's personal shots.
- Q03 should compare stock and revised pressure across all six Normal sectors at low and high carryover, keep the duration and reachable dodge corridor, and reject padded HP or global scaling. Leave bosses and other mode changes to their own cards.

## Actual matrix rollup

| Mode | HP | Clears | Contacts | Low collected | Max quiet |
|---|---:|---:|---:|---:|---:|
| Normal | 1× | 8/8 | 0 | 2/2 | 2.967s |
| Normal | 1.5× | 8/8 | 0 | 2/2 | 2.967s |
| Normal | 2× | 8/8 | 0 | 2/2 | 2.967s |
| Expert | 1× | 8/8 | 0 | 2/2 | 2.950s |
| Expert | 1.5× | 8/8 | 0 | 2/2 | 2.950s |
| Expert | 2× | 8/8 | 0 | 2/2 | 2.950s |
| Bullet Hell | 1× | 8/8 | 0 | 2/2 | 2.967s |
| Bullet Hell | 1.5× | 8/8 | 0 | 2/2 | 2.967s |
| Bullet Hell | 2× | 8/8 | 0 | 2/2 | 2.967s |
| Expert Bullet Hell | 1× | 8/8 | 0 | 2/2 | 2.950s |
| Expert Bullet Hell | 1.5× | 8/8 | 0 | 2/2 | 2.983s |
| Expert Bullet Hell | 2× | 8/8 | 0 | 2/2 | 2.983s |

| Mode | HP | Role | Entered | Defeated | Withdrew/left | Actors firing | Muzzle commits | Median hit→defeat |
|---|---:|---|---:|---:|---:|---:|---:|---:|
| Normal | 1× | rook | 84 | 84 | 0 | 15 | 15 | 0.150s |
| Normal | 1× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.100s |
| Normal | 1× | escort | 184 | 81 | 103 | 0 | 0 | 0.017s |
| Normal | 1.5× | rook | 84 | 84 | 0 | 19 | 26 | 0.250s |
| Normal | 1.5× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.117s |
| Normal | 1.5× | escort | 184 | 89 | 95 | 0 | 0 | 0.033s |
| Normal | 2× | rook | 84 | 83 | 1 | 21 | 31 | 0.350s |
| Normal | 2× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.150s |
| Normal | 2× | escort | 184 | 88 | 96 | 0 | 0 | 0.083s |
| Expert | 1× | rook | 104 | 100 | 4 | 18 | 31 | 0.133s |
| Expert | 1× | coordinator | 96 | 96 | 0 | 0 | 0 | 0.083s |
| Expert | 1× | escort | 192 | 87 | 105 | 0 | 0 | 0.033s |
| Expert | 1.5× | rook | 104 | 100 | 4 | 21 | 35 | 0.233s |
| Expert | 1.5× | coordinator | 96 | 96 | 0 | 0 | 0 | 0.117s |
| Expert | 1.5× | escort | 192 | 100 | 92 | 0 | 0 | 0.067s |
| Expert | 2× | rook | 104 | 100 | 4 | 24 | 40 | 0.317s |
| Expert | 2× | coordinator | 96 | 96 | 0 | 0 | 0 | 0.150s |
| Expert | 2× | escort | 192 | 100 | 92 | 3 | 3 | 0.117s |
| Bullet Hell | 1× | rook | 136 | 126 | 10 | 41 | 44 | 0.133s |
| Bullet Hell | 1× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.100s |
| Bullet Hell | 1× | escort | 184 | 95 | 89 | 0 | 0 | 0.017s |
| Bullet Hell | 1.5× | rook | 138 | 122 | 16 | 58 | 69 | 0.217s |
| Bullet Hell | 1.5× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.117s |
| Bullet Hell | 1.5× | escort | 184 | 102 | 82 | 0 | 0 | 0.050s |
| Bullet Hell | 2× | rook | 139 | 122 | 17 | 62 | 76 | 0.317s |
| Bullet Hell | 2× | coordinator | 92 | 92 | 0 | 0 | 0 | 0.150s |
| Bullet Hell | 2× | escort | 184 | 99 | 85 | 3 | 3 | 0.083s |
| Expert Bullet Hell | 1× | rook | 176 | 151 | 25 | 46 | 50 | 0.150s |
| Expert Bullet Hell | 1× | coordinator | 100 | 100 | 0 | 0 | 0 | 0.100s |
| Expert Bullet Hell | 1× | escort | 200 | 92 | 108 | 0 | 0 | 0.017s |
| Expert Bullet Hell | 1.5× | rook | 179 | 148 | 31 | 71 | 90 | 0.250s |
| Expert Bullet Hell | 1.5× | coordinator | 100 | 100 | 0 | 0 | 0 | 0.133s |
| Expert Bullet Hell | 1.5× | escort | 200 | 94 | 106 | 0 | 0 | 0.067s |
| Expert Bullet Hell | 2× | rook | 179 | 148 | 31 | 74 | 93 | 0.350s |
| Expert Bullet Hell | 2× | coordinator | 100 | 100 | 0 | 0 | 0 | 0.167s |
| Expert Bullet Hell | 2× | escort | 200 | 107 | 93 | 5 | 5 | 0.083s |

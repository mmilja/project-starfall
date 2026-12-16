# RC3 S03 – existing finite combat roles

S03 wires the S02 action engine to explicitly admitted finite actors of the
existing arcade role families. It does not activate new source variants in
the campaign. S09 and later sector cards perform that admission after
movement, support, commander, volatile and compiler work. The currently
unplanned RC2 source follows its original attack/movement/clear rules.

## Existing-role adapters

- Opt in by explicit wave/spawn identity against the actual source catalog
  before the first active actor. Refuse unknown/duplicate slots, required
  carriers, ambushes, linked formations and incompatible/held routes.
  Neither default waves nor authored manifests get new properties or
  altered source receipts. A wave-local registry owns each admitted actor
  and cancels future actions on lethal hit, withdrawal, source exit or
  wave closure.
- Rook, Bastion and Broadside use the actual existing muzzle, existing
  attack clocks and warning lengths. Finite route plans admit each
  original visible scheduled shot; the real emission is permitted only
  in that actor's commit window, and its actual source signal confirms the
  commit. Fractional source clocks admit the adjacent fixed tick, without
  retiming the existing attack. The projectile remains governed by the
  original collision and expiry logic; its finite tail bound is derived
  from the current Classic field and existing projectile speed. It may
  overlap a following action or actor exit, and is never canceled by
  actor removal. Plan admission refuses unsupported timing/visibility.
- Scout/TARGET patrol uses actual authored finite route motion, without
  inventing a shot. Needle keeps the existing dive timing and swept
  contact geometry. Wraith uses a finite authored side-hold before
  its existing sweep; reject sources whose motion before/after the plan
  window could reach the legal Classic player line. No new damage or
  trajectory. Confirm a movement effect only from real movement within
  its active window; the actual current contact test still determines a
  hit. Recovery and exit follow the source route. S04 expands authored
  bounded movement choices; S05 handles existing support/formation
  effects instead of silently treating them as attacks.
- Existing physical warning rendering remains owned by the current
  role. Phase metadata identifies actual source and tell; later
  presentation integrates these without new debug markings.

## Actual verification

Godot 4.7.2, actual WaveDirector/EnemyThreats source fixtures, baseline
and opted-in planner. For historically held Scout/Bastion/Broadside
fixture sources, an isolated finite departure variant retains the
existing actor/effect/cadence and initial held location; this is a
fixture, not an unpriced campaign addition. Identical route trajectories,
muzzle events/times, contacts and real exits between base and planned
variants:

|Role|Actual muzzle commitments|Actual motion commitments|Actual contact (both)|Finite exit (both)|
|---|---:|---:|---:|---:|
|TARGET|0|1|0|1|
|Needle|0|1|1|1|
|Rook|9|0|0|1|
|Bastion|2|0|0|1|
|Broadside|5|0|0|1|
|Wraith|0|1|1|1|

The actual nonbanking current Normal Lab compared the same authored
seed/source and selected finite slots, tiers 3 and 10, each with
keyboard and mouse, in two actual full-sector scenes. Every baseline
and planned scene cleared (16 actual runs), all corresponding duration
pairs matched in this run, no source debit/settled-q or profile changes.
95 actual planned commits, with each muzzle record checked against an
actual attributed in-game projectile; no missed owned commitment,
invalid clock or hidden-source failure. This is measured parity and
not a claim that the campaign has yet changed its tactical pressure.

|Sector|Tier / input|Seconds base / planned|Planned commits|
|---|---|---|---:|
|Orbital Defense|3 / keyboard|140.700 / 140.700|16|
|Orbital Defense|3 / mouse|140.700 / 140.700|16|
|Orbital Defense|10 / keyboard|138.033 / 138.033|12|
|Orbital Defense|10 / mouse|134.850 / 134.850|11|
|Crimson Nebula|3 / keyboard|170.100 / 170.100|10|
|Crimson Nebula|3 / mouse|170.000 / 170.000|10|
|Crimson Nebula|10 / keyboard|166.083 / 166.083|10|
|Crimson Nebula|10 / mouse|166.133 / 166.133|10|

Local full matrix:
```
godot --headless --path game --fixed-fps 60 --script tools/s03_existing_role_smoke.gd res://rc/private_core_entry.tscn
```
Run from repository root with the pinned editor and isolated data.
Native gate sets S03_QUICK=1 for all six real fixture role pairs plus
one actual Lab pair. The existing S02 contract smoke is retained,
including malformed tail bound rejection; tails may extend beyond
a local phase boundary but remain finite. No active gate was removed.

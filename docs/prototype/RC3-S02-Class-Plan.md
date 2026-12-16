# RC3 S02 – finite class-plan contract

This is a dormant, data-backed foundation, not a balance or encounter change.
S03/S05 bind individual existing actor effects after their actual fixture
parity is established. Source pricing, gate, clearance and terminal
authority remain in the existing director until the corresponding later
cards; no additional attack or movement is produced by S02.

## Contract

- A `ClassActionPlan` Resource declares one existing behavior, a stable
  ID and one to eight finite branches. Each branch contains at most sixteen
  ordered actions, bounded to 21,600 ticks. Every action has a named,
  class-compatible effect, named tell, seven positive integer phase lengths
  (enter, orient, ready, telegraph, commit, recover, exit), explicit
  local recipients and a finite tail bound. An authoring object never
  becomes the live runtime record: admission deep-copies and freezes all
  nested fields, rejects missing/extra keys, unknown or duplicate IDs,
  wrong class effects, time bounds, outside/self/duplicate recipients and
  support without declared membership.
- Branch selection hashes the validated attempt root/director plus the
  route, wave, actor and plan IDs in a separate class-action namespace.
  Same attempt and slot select the same authored branch; independently
  regenerated roots can select alternatives. It accepts no player state
  or loot/shield/power input and does not advance either existing stream.
- A per-wave registry admits only an actual authored spawn resource and
  identity, once per actor serial. Closing the wave permanently closes
  the registry and interrupts only unfinished actions. A class-plan
  instance advances one consecutive fixed actor-local tick, rejects
  wrong/repeated/skipped clocks and ends in a finite number of ticks,
  with owner death, withdrawal, visibility and commit checks.
- Phase signals are immutable source-named events. A timer opening a
  commit window is **not** evidence that an effect occurred. The existing
  muzzle witness validates exact live source ID, serial, current step and
  eligible action; the support witness verifies real active Relay
  protection against declared live members, without inventing a weapon
  projectile. Other class effect adapters must implement their own
  accepted effect witness in S03/S05. No hidden-source tell or commit.
  A missing commitment at the end of its finite window fails closed.
- The accepted commit record copies source anchor/time and finite tail
  extent. Interrupting the actor/registry preserves committed records;
  the existing physics owner remains responsible for actual emitted
  effects and their expiry. No gameplay authority, reward, source debit,
  target choice, or save behavior is added by plan records.

## Verification

Run the actual S02 focused smoke with Godot 4.7.2:

```
godot --headless --path game --fixed-fps 60 --script tools/s02_class_plan_smoke.gd
```

The test validates all 15 existing behavior classes, 20 malformed
contracts, deterministic fresh-seed choices, immutable admission/commit
records, invalid actual source kinds/clock/duplicates, finite termination,
hidden and precommit-death cancellation, and a real existing Rook source
signal in the authored opening encounter. The actual existing Relay
protection fixture uses the authored Relay wave and both real protected
members, not a synthetic projectile. One real Rook commitment, one real
registry cancellation and one real support commitment pass. The focused
native gate is additive; existing RC2/S01 checks remain unchanged. No
human difficulty claim is made.

# N04 — Anchor Shot and the Belt Salvager livery

The optional mission is registered for the normal save transaction, but remains hidden and unlaunchable in the public selector until N05. Its own Classic/Wide bests share ownership. First banked Belt victory grants the Belt Salvager livery regardless of intact winch; confirming the intact winch grants Anchor Shot. Neither reward auto-equips, opens a campaign sector or creates an extra save ledger. Failed writes leave the captured recovery and livery pending until Retry Save succeeds. Profile history and original records remain independent.

## Provisional tuning

Anchor Shot uses two stored secondary charges. Each launch spends one to place a **152 px** stationary line **510 px** ahead of the actual muzzle; it arms in **0.30 s**, then remains active for **2.10 s**. It causes **4 damage** to the first eligible crossing and disappears, or expires without refund. Dashed arming and solid ready states differ by shape and label. A body already overlapping at arming must exit and cross again; a stationary body or protected target is not an immediate hit. The continuous capsule/segment entry fraction sorts actual moving bodies and exposed boss parts deterministically; the normal damage path handles kills and recoveries. Relay-protected/closed cores and a Guard with its plate up are ineligible. Mines are not targets. The line remains fixed once placed, does not follow the player, and is cleared by Retry. This is intentionally a prediction sidegrade, not an instant burst upgrade.

All ten shipped hull styles receive original vector launcher, launch cue and small livery emblem within the corresponding established livery footprint. Hangar compare names effect, trade-off and source; locked inspect never changes the active loadout, and locked livery previews cannot Apply. Existing preset and fallback rules remain.

## Local verification, Godot 4.7.2

- Actual intact-winched internal terminal victories: Classic first write fails intentionally; Retry Save banks module/livery/best once. A subsequent Wide clear reports already owned, leaves Classic best intact, and no new campaign unlock. Lower replay cannot replace the best. Cold reopen, original records and actual Hangar equip/apply passed. The optional route remains internal.
- All ten styles × three primary tiers resolved the correct anchor launcher, cue and livery.
- On actual original Orbital Defense in both fields, the first deployed line earns one normal left Needle kill while the second moving Needle remains. One charge spends at launch, no immediate or repeated-held damage, another charge expires in an unused flank, zero-charge launch is refused, Retry clears line/restores charges.
- In the actual moving Veil Frigate opening, the core crossed a placed line and changed from 24 to 20 HP while the emitter remained at 6 HP, in both fields. Geometry tests cover before arm, already-overlapping, continuous crossing, rounded endpoint and expiry. Native captures are gated separately.
- N03 full eight-route starter regression remains unchanged. This is local automated evidence, not human balance or fun validation.

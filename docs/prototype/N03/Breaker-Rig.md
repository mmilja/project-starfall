# N03 — Breaker Rig internal terminal encounter

The final Derelict Belt beat uses the shared terminal outcome, first-contact and frozen salvage contract. The winch is visibly exposed and independently targetable; preserving it leaves the 2.4 s marked tether warning, 0.8 s moving tether and 3 s core opening. The tether alternates direction, with the same drawn and continuous collision geometry in both fields. The announced escape side remains visible without audio. A winch removed before commitment exposes the core; a committed sweep completes even if its winch is destroyed. The next cycle has no tether. This lets a starter pilot choose a faster clear or a longer fight for recovery. No public module is granted in this fixture: N04 owns the fitting and durable reward.

## Local fixed-step observations

Godot 4.7.2, all eight complete starter routes (Classic/Wide × keyboard/mouse × preserve/destroy) reached victory with three lives. Preserving took 13.267–13.283 seconds after the fourth wave, including the terminal announcement; the winch remained at 6 HP and the ordinary salvage offer contained Anchor Shot. Destroying took 6.483 seconds with both parts at zero HP and no offer. These are scripted times, not player success rates.

In each field, two actual missile-stream shots arrived in the same sortie physics step, once with core contact first and once with winch contact first. Both parts reached zero before the shared result snapshot and there was no salvage. A separate committed sweep hit the ship once after the winch was destroyed, then expired; subsequent cycles never committed another sweep. The tests use the shared result transaction, do not persist a fixture reward, and retain N02's four-wave and pacing gate separately.

The extracted Windows gate captures the actual warning band, committed boundary and open core on both fields. This is not a human readability/playtest or release-performance result.

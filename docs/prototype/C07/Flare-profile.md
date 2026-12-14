# C07 — Flare Cannon internal split-profile comparison

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C07 / [proposed primary profile table](../../design/Starfall-Next-Review-Design.md). This is a staged candidate for C06+ review, not validation of C06, current public tuning, gear ownership, or a new launch entry.

C07's internal Core comparison loans Flare only in the dedicated test scene. It resets to rank 3 and retains unchanged rank 1–3 cadence (0.25/0.20/0.15 s), launch speed and 224 px split at ±15°. Ordinary main weapons remain capped at 3; GF05/GF06 keep their existing support list and do not opt in Flare. The temporary fixture rank, ability and loadout never enter a save or public score.

| Rank | Parent cadence | Distance and child angle |
|---|---:|---|
| 4 | 0.150 s | 208 px, ±15° |
| 5 | 0.150 s | 208 px, ±17° |
| 6 | 0.150 s | Odd/even 192/240 px, both ±17° |
| 7 | 0.140 s | Retains rank 6 geometry |
| 8 | 0.140 s | Same alternation; every fourth is 176 px at ±12° |
| 9 | 0.140 s | Same as 8; first parent after a real 0.20 s released interval splits at 160 px; retains that shot's angle |
| 10 | 0.135 s | Odd/even 176/240 px; angles ±12°/±19°; does not override the alternating pattern for re-entry |

One 800 px/s parent becomes at most two non-piercing, one-unit children, with inherited remaining range, contact history and launch rank; children cannot fork again. The existing bounded snapshot stream owns movement/collision; rank changes do not rewrite shots already in flight or accelerate cooldown. The first valid target encountered removes a parent before its split. A shot earns lateral coverage after travel, not a close-range frontal multi-hit or a new broad wave-clear weapon. Range uses the existing 1,800 px profiled outer safety limit and actual combat-field exits; no new projectile art, hitboxes, HP scaling or effects.

Focused check uses Godot 4.7.2 after project import and exercises 1–3 profile/Legacy positional parity, all seven rung patterns, 200 ms true release (including held Toggle-off), payload/speed/range stability across rank change, five-second projectile bounds, actual pre-fork target and post-fork flank contact, fixture guard and no save mutation. A matching CoreV1 C06 Pulse/Spreader baseline is still required before comparing center boss, offset formation and low-rank survivability as playability results. Do not treat authored cadence or automatic checks as balance, physical-input or human evidence. No public cap switch is implied.

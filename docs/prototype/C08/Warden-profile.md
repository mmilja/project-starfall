# C08 — Warden Plasma internal heavy profile

[Playability PR plan](../../design/Starfall-Playability-PR-Plan.md) C08 / [proposed primary profile table](../../design/Starfall-Next-Review-Design.md). This is a staged internal source candidate dependent on verified C06/C07. Not a public rank cap, a Warden unlock, campaign tuning, boss change or a validation of C06.

The dedicated Core comparison uses a loaner that never enters a profile or public launch. At rank 1–3, the cadence remains 0.250 s and the original tight, parallel 1/2/3-shot pattern has its original three-unit payload. Above rank 3, at most three projectiles are launched per cycle with the same speed, payload and maximum five-pixel offset from center. Delayed outside shots alternate left/right to avoid a dominant handed direction. No cone, split, pierce, payload discount/increase, extra projectile, energy refill, or tracking.

| Rank | Cycle | Behavior |
|---|---:|---|
| 4 | 0.250 s | Center and one outer line now; other outer line after 40 ms |
| 5 | 0.235 s | Same volley, shorter cycle |
| 6 | 0.235 s | Tight inner pair then outer after 35 ms |
| 7 | 0.225 s | Same geometry, shorter cycle |
| 8 | 0.225 s | Every fourth is a compact three-shot alignment, not an extra shot |
| 9 | 0.225 s | After a real 0.20 s released interval, next third shot delay is 15 ms |
| 10 | 0.215 s | Faster authored cycle; compact/re-entry behaviors retained |

The shared stream preserves live launch speed, payload, range and tier. Loss/gain cancels only the unlaunched staggered event and does not reset cooldown. Holding an input after Toggle-off does not qualify as a released interval. The older GF05/GF06 supported list and C07 fixture guard remain independent.

## Measured centered comparison: balance hold

Godot 4.7.2, actual unmodified Command Bastion, same stationary launch muzzle, fire only during its observed open window. No missiles, shield, steering or human reaction claims. The existing target handler applies actual projectile payload to exposed parts. The exact test records:

| Loadout | Time from comparison start | Ticks from first opening | Productive openings | Emitted attacks |
|---|---:|---:|---:|---:|
| Legacy Warden 3 | 4.15 s | 63 | 1 | 1 |
| Candidate Warden 4 | 4.15 s | 63 | 1 | 1 |
| Candidate Warden 10 | 4.07 s | 58 | 1 | 1 |
| GF05 Pulse 8 | 4.23 s | 68 | 1 | 1 |
| GF05 Spreader 8 | 20.98 s | 1073 | 4 | 5 |

All shots in the center comparison retained the three assemblies. The top Warden rung changes only five 60 Hz ticks versus its Legacy control in the same profile-favored encounter. Warden did not damage the separately tested off-center target that Spreader hit. That preserves a distinct sidegrade role, not a balance victory: the real unchanged boss already loses in its first window against Legacy Warden and Pulse, while Spreader requires four. **Keep the candidate internal pending B01 exposure/role comparison**, and do not compensate with universal HP, damage or extra projectiles. GF05/GF06/earlier trials retain their historical rules. No human, physical, release or public playability claims.

The focused smoke checks each rung, 1–3 position/payload parity, real re-entry threshold, stale stagger cancellation, in-flight launch snapshot, actual center and offset targets, and Retry/private fixture/profile guards.

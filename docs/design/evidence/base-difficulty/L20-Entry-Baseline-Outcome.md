# L20 sector-entry difficulty baseline

1296 real isolated flights; all six primaries; actual sector entry tier; geometry-aware active threat policy; fixed stock support; independent production seed streams documented. This is diagnostic, not a human loss probability.

| Primary | Mode | Flights | Clear | Genuine losses | Unfinished | Loss rate | Meets ×2 ≥50%? | Median peak bolts | Median end tier |
|---|---|---:|---:|---:|---:|---:|---|---:|---:|
|pulse_cannon|Normal|72|72|0|0|0.0%|—|0.0|8.0|
|pulse_cannon|Bullet Hell|72|72|0|0|0.0%|—|2.0|8.0|
|pulse_cannon|Bullet Hell ×2|72|72|0|0|0.0%|no|3.5|8.0|
|plasma_spreader|Normal|72|72|0|0|0.0%|—|1.0|8.0|
|plasma_spreader|Bullet Hell|72|72|0|0|0.0%|—|2.0|8.0|
|plasma_spreader|Bullet Hell ×2|72|72|0|0|0.0%|no|4.0|8.0|
|warden_plasma_cannon|Normal|72|72|0|0|0.0%|—|0.0|8.0|
|warden_plasma_cannon|Bullet Hell|72|72|0|0|0.0%|—|2.0|8.0|
|warden_plasma_cannon|Bullet Hell ×2|72|72|0|0|0.0%|no|4.0|8.0|
|flare_cannon|Normal|72|72|0|0|0.0%|—|1.0|8.0|
|flare_cannon|Bullet Hell|72|72|0|0|0.0%|—|2.0|8.0|
|flare_cannon|Bullet Hell ×2|72|72|0|0|0.0%|no|4.0|8.0|
|threadbeam|Normal|72|72|0|0|0.0%|—|0.0|8.0|
|threadbeam|Bullet Hell|72|72|0|0|0.0%|—|0.0|8.0|
|threadbeam|Bullet Hell ×2|72|72|0|0|0.0%|no|0.0|8.0|
|crossline_cannon|Normal|72|72|0|0|0.0%|—|2.0|8.0|
|crossline_cannon|Bullet Hell|72|72|0|0|0.0%|—|4.0|8.0|
|crossline_cannon|Bullet Hell ×2|72|72|0|0|0.0%|no|8.0|8.0|

## Coverage

- Normal: 24 observed physical models: barge, bastion, broadside, brood_carrier, bulwark, coordinator, courier, dreadnought, escort, ghostwing, grappler, guard, lens, mender, mine, needle, picket, pylon, rail, relay, rook, scout, wellwright, wraith.
- Bullet Hell: 24 observed physical models: barge, bastion, broadside, brood_carrier, bulwark, coordinator, courier, dreadnought, escort, ghostwing, grappler, guard, lens, mender, mine, needle, picket, pylon, rail, relay, rook, scout, wellwright, wraith.
- Bullet Hell ×2: 24 observed physical models: barge, bastion, broadside, brood_carrier, bulwark, coordinator, courier, dreadnought, escort, ghostwing, grappler, guard, lens, mender, mine, needle, picket, pylon, rail, relay, rook, scout, wellwright, wraith.

The minimum is ≥50% genuine defeats **per weapon**, not averaged. A baseline can legitimately miss the target; report it and calibrate shared base rather than deliberately force damage. Source context signature and receipt prove admission, not human fairness.

## Source-pinned result and what it means

GitHub run 51585559508, exact #451 head 02d308936ac9abecbab1cc88cdf59893b146b21b, 18/18 flight shards and report passed. Artifact 17768183443 was downloaded and its 1,296 rows/216 contexts are preserved here. These are actual isolated runs, not a model or a theoretical DPS score.

| Mode | Median encounter duration | Actual bolt commits | Flights with zero bolt commits | Unshielded contacts | Maximum accepted contacts in a flight |
|---|---:|---:|---:|---:|---:|
| Normal | 6.450s | 656 | 196/432 | 10 | 1 |
| Bullet Hell | 6.183s | 1,393 | 113/432 | 0 | 0 |
| Bullet Hell ×2 | 6.450s | 2,682 | 113/432 | 13 | 1 |

Median first-damage-to-kill is approximately 0.4 seconds. For reference, starting rank 9 needs nine unshielded accepted contacts to be defeated (each accepted hit removes one tier, final hit destroys); normal hit grace is 0.55 seconds. More rays with no longer-lived threat is not enough. The data support improving genuine attack opportunity, role-specific durability and sustained opposing group pressure in the shared base, rather than a mode-only projectile gimmick or simply reducing player rank. Preserve distinct fragile and armored roles and the existing hit grace. This is a calibration failure, not a regression in the test harness. Future trials must use the same starting ranks, source contexts, controls and genuine death outcome, and report unchanged historical packets explicitly rather than hiding them.

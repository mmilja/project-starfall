# GF05 | Internal weapon profile ladder

This prototype is confined to the authored internal Orbital fixture and Pulse Cannon / Plasma Spreader. Tier 1–3 calibration uses the original cadence, offsets and travel, including the original pulse/fan counts. Non-pilot Flare, Threadbeam, all other weapons, secondaries and utilities stay on the original code and the public cap remains three. No saved field, campaign tier economy, Final Armada credit, expert rung or public option is introduced. The fixture HUD shows the actual cap and named feature; fittings use the existing tier-three artwork for prototype ranks above three.

## Authored game profile table

All payloads are one game damage unit. Distances and speeds below are Godot logical gameplay pixels; they describe arcade projectiles, not real equipment. Pulse main range 900; Spreader range 900; the matching original profiles calibrate to viewport exit. Each live projectile stores its launch tier, movement, payload, remaining range, split and pierce properties. A split inherits speed/payload/remaining range, not a second split. A new tier cancels only unlaunched staggered events and resets the volley counter, not cooldown or live projectiles; release/fresh input cancels unlaunched events. Brief release re-arms a single next burst while keeping cooldown.

| Tier | Pulse Cannon (narrow, straight) | Plasma Spreader (offset coverage) |
| --- | --- | --- |
| 1–3 | Original 1/2/3 parallel pulses, .125 s between volleys, speed 800 | Original 3/4/5 angled pulses, .25 s between volleys, speed 480 |
| 4 | Two pairs at 0/.035 s, .115 s volley | Five-shot fan, ±12° inner and ±24° outer; outer fork at 180 px, ±6° children, .245 s volley |
| 5 | Every third volley adds a short center tail at .065 s, range 460 | Every third volley adds staggered ±32° pair at .070 s |
| 6 | Compressed outer pair/inner triplet, 0/.016 s; longer .139 s cycle; tail at .050 s | Inner ±7° while maintaining ±24° outer coverage, .240 s cycle |
| 7 | Separate center lead at 920 px/s, 800 px/s followers at .016/.033 s | Outer speed 400 rather than 480, extending time in outer lanes |
| 8 | Every fourth volley center can pierce one exposed small ordinary non-carrier target | Every fourth volley adds ±15° shallow pair at .035 s, .235 s cycle |
| 9 | After .18 s release, next burst opens with two close center shots | After .18 s release, next burst inner fan narrows to ±4°, outer remains |
| 10 | Every third center tail reaches 980 rather than 460 px | Alternate wide ±30° outer/±12° inner and denser ±24° outer/±6° inner plus ±11° pair, .230 s cycle |

A pierce spends one charge on an actual eligible small body, remembers that target, and still stops on a second contact. Protected, required carrier, mine, plate and boss contacts remain stopping contacts. A close second target is rechecked in the same segment. All ordinary scores, drops, mark and damage rules remain intact.

## Measured output

Godot 4.7.2, 300 fixed steps (five seconds) continuously held, same origin and empty broad simulation bounds, launch trace includes split children. Peak is conservative because this probe uses larger bounds than the actual viewport. Half-width sampled near y=400 from x360/y800. Adjacent profile signatures include periodic/re-entry behaviors; identical sustained output is intentional at tiers whose benefit is a new timed or contact rule.

| Tier | Pulse emitted / peak / half-width | Spreader emitted / peak / half-width |
| --- | --- | --- |
| 4 | 174 / 40 / 15 | 181 / 54 / 239.2 |
| 5 | 188 / 42 / 15 | 193 / 60 / 282.6 |
| 6 | 192 / 44 / 15 | 199 / 60 / 282.6 |
| 7 | 192 / 42 / 15 | 195 / 66 / 282.6 |
| 8 | 192 / 42 / 15 | 214 / 70 / 282.6 |
| 9 | 192 / 42 / 15 | 214 / 70 / 282.6 |
| 10 | 192 / 43 / 15 | 236 / 83 / 298.1 |

Spreader tier 7 creates fewer children inside the fixed measurement window because its outer shots take longer to reach the fork; this is a timing change, not a reduced authored count. Pulse remains a narrow, priority-position weapon, whereas Spreader covers offset enemies; the output counts are not comparative damage or balance results. The actual live fixture tested all seven expanded ranks of both weapons at 175% UI and reduced high-contrast settings. It retained real old-shot travel across a rank decrease and increase, split inheritance, actual hit/award/cap/Retry behavior, mine/carrier/boss/pierce contacts, and public/non-pilot cap three. Existing exact Windows gates cover unchanged Flare/Threadbeam, secondary/shield and campaign behavior.

**Review:** GF05 establishes technical feasibility and differentiated firing trajectories. It does not show how often players will reach high ranks or that a rank is balanced against Final Armada. GF06 is the separate earning and fixed-boss comparison; no rollout or expert rungs are implied.

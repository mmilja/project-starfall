# RC4 Q03c — Hold-fire parity

The old combat path let brief releases erase Warden's advanced earned heavy-shot streak even though they did not qualify as a re-entry pause. At ranks with committed recovery this could avoid the committed recovery interval and outperform continuous fire. The same-position sustained comparison must reward actual aiming or tactical re-entry, not repeated input to skip an earned commitment.

## Reproduction and correction

Use the full Core projectile engine with the same aim, tier, target geometry, and 24-second measurement window after a two-second warm-up. Compare sustained Hold with six repeated input duty cycles across the five projectile primaries and all 30 tiers, for both isolated and multi-ship fixtures. Separately compare the actual Threadbeam aim/ramp resolver over the same six input patterns. These probes are opt-in and measure reproducible examples, not human encounter outcomes.

Before the change, **10 of 1,800 projectile cases** had a tapping advantage: Warden at ranks 20–24, holding nine ticks and releasing three, on each of two target layouts. For example, tier 20 did 1,095 rather than 1,067 damage over the window (2.6% more). None of the 180 actual Threadbeam cases favored tapping.

Preserve earned Warden commitment across releases shorter than the authored physical re-entry requirement; reset it after a genuine sufficiently long release. Explicit fresh input and rank changes still reset the profile as before. No change to held cadence, base damage, timing profiles, sidegrade patterns or projectile physics. A held Toggle-off input cannot qualify as a physical release or erase the earned commitment. X04 covers both sides of the short/long release threshold and existing hold/toggle, bank, and exposure cases.

Run `tools/q03c_projectile_cadence_probe.gd` and `tools/q03c_threadbeam_cadence_probe.gd` with headless Godot and `-- --require-parity` to fail on a reproduced tap advantage. Run the existing `tools/x04_expert_warden_smoke.gd` with the private Core scene for the exact progression/controls lane. Mechanical tier-design work beyond this narrow input correction belongs to Q03d.

On the corrected source the same 1,800 projectile cases produced zero tap wins; the independent Threadbeam control had zero wins in 180 cases (its source is unchanged). The X04 focused suite passed all 5 Expert ranks and 12 controls. These are local results; exact PR CI still applies.

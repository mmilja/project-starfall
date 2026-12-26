# L35 matched hit-variance audit

Read-only audit of all exact L34 and L35 actual matched rows and source
contexts. L35 all 1,296 clear, no repeated accepted contact within a row.
Normal / Bullet Hell / ×2:
- Physical enemy contact: 20 / 11 / 15.
- Incoming shot: 2 / 2 / 2.
- Enemy secondary: 3 / 4 / 3.
- Tether sweep: 2 / 2 / 2.
- Mean simultaneous bolt occupancy: 0.84 / 1.44 / 2.38.
- Ordinary bolt commits: 2,098 / 3,709 / 6,198.

All 432 matched cases retain every underlying physical source/model;
hazard census matches across modes; regular and ×2 retain the same
source roster. No missing Normal-only special attack signatures remain.
396 matched mode triplets have no contact; 11 hit in all three modes,
12 Normal-only (10 collision, 2 secondary), 6 BH+×2 only,
3 ×2-only, 2 Normal+×2, 2 Normal+BH.

L34→L35 ×2: 20 hit rows persisted, six lost and two gained. The six
lost include three physical collisions, two secondary, one bolt.
The two gained are Hive r21_1_1 Pulse both roots (dive:6 tick416).
Normal collision count rose 10→20 while secondary contacts fell 8→3.
The two source roots often produce the same contact outcome despite
different RNG seeds (211/216 Normal, 213/216 BH, 212/216 ×2 root pairs
agree). Sparse hit totals are not independent samples of shot accuracy.
The fixed threat-aware pilot projects downward projectile positions up
to 0.70s, evaluates 15 candidate x positions and prioritizes staying
clear. More shots may redirect it away from enemy-body trajectories.
Examples: Horizon r22_4_2 Threadbeam Normal hit at tick198 with zero
ordinary bolts, BH10 and ×2 16 bolts no hit; Hive r21_2_2 Pulse Normal
hit tick347 with four bolts, BH7 and ×2 11 no hit, for both roots.
This is a plausible mechanism, not proven causality from these counts.

Track direct bullet hits, special hits and body collisions separately
alongside actual time-integrated bolt occupancy. Run targeted opt-in
paired telemetry for aim versus selected dodge target, candidate
projectile threats and actual ship/enemy positions. Do not change
the official pilot, force contacts, or tune isolated hit-count variance.

### Targeted movement replay (verified interim)

All six Hive r21_2_2 Pulse rows (two roots × three modes) exactly
reproduced every official row field using instrumentation that only
records coordinates and selected aim, not pilot decisions. At both
roots Normal collided with count_3 Needle at tick 347 (20.50 px
minimum center distance). BH and ×2 did not collide (81.72 px
minimum distance); bolt-driven steering overrides were 0/41/80
ticks. Dense extra Rook draws aim; the relief Rook survives longer,
so the pilot stays with that target instead of chasing the diver.
No bolts were live immediately around the contact itself, thus
the mechanism is earlier dodge and changed target progression, not
a fresh dodge concurrent with impact. Horizon targeted audit ongoing.

Final replay note: ten of twelve requested outcomes reproduced; nine rows were field-identical, one differed only by transient actor serial. On Horizon r22_4_2 root 240005, N/BH/×2 bolts 0/10/16 and hits 1/0/0; bolt steering overrides 0/93/211. Dense variants were more than 515px from the Needle at the Normal collision tick. Second Normal root reproduced. The final two Horizon dense replays were interrupted by a computer disconnect and are not claimed verified. This supports a movement/target-choice explanation, not a missing attack. No pilot or gameplay changes.

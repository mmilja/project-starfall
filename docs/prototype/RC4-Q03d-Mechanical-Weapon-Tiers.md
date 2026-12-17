# RC4 Q03d: More distinct weapon upgrades

This pass adds noticeable changes in weapon behavior without introducing evolution, a new input, more ranks, or enemy health that follows a player's rank. It retains the Q03c hold-fire fix and the fixed sector hull ladder. Re-evaluate the ladder using measured contact and campaign data rather than treating a launch count as damage.

| Weapon | Upgrade | What the player can do differently |
|---|---|---|
| Pulse Cannon | T9 repositions an existing inner round into a close center pair every fourth actual volley, including held fire. T10 focuses on the established full-field tail instead. | Aim down the same lane for concentrated pressure or lead a crossing target between the two arrivals. Tap speed cannot create a pair ahead of schedule. |
| Plasma Spreader | T9 can bring the inner rays together every sixth actual volley, not only after pausing. | Keep holding to cover the flanks, then use an occasional close fan to hit a narrow lane. No extra rays or payload. |
| Flare Cannon | T7's deeper fork spreads wider; the adjacent shallow fork remains aimed. | Time deeper shots into a formation's outer ships without giving up the narrower close fork. No extra children. |
| Warden Plasma | T9's compact fourth volley ends with a faster heavy bolt. | Time the existing heavy tail for a moving opening. It still stops at the first contact and has the same payload. |
| Crossline | T9 periodically brings both alternating sides in for a close crossing; T11 adds an intermediate crossing on alternating cycles. | Catch paired threats closer to center without making Crossline shoot straight or changing the next-side cue. |
| Threadbeam | T9 retains partial ramp through a two-tick miss on the same live target. Expert can keep a full lock through its existing short windows. | Correct a brief tracking slip without restarting the whole ramp. Released fire, a new target, a mine, and a longer miss still cancel. The gap cannot deal damage or bank fractional damage. |

RC5 should show these with the real projectile silhouettes, cadence, and hit feedback. Keep color secondary to shape and timing. These specific examples are not a claim that every rank needs a new subsystem, or that the higher-rank visual work is complete.

## Verification to retain

- Compare same-duration held and repeated inputs at the same rank, using the same aim, timing, and target geometry. Include the Warden brief-release recurrence, a narrow target and a distributed formation, plus actual Threadbeam contacts. Check terminal behavior and accepted physical release.
- Verify each observed upgrade using real emitted shots or the beam resolver. Test moving openings and source identities through the current Core entry, not by manufacturing ownership. Retain the distinct focused and distributed outcomes in boss-unit fixtures.
- Run the authored Normal, Expert, Bullet Hell, and Expert Bullet Hell routes at matched expected ranks, and keep low-rank recovery and the fixed hull budget checks. Candidate validation is not human playtest evidence.

## Candidate evidence

- Initial emitted projectile comparison: 1,800 matched weapon/rank/layout/press-pattern rows, no tap wins. Recheck of the final Crossline variation: 360 rows, none. Actual Threadbeam resolver: 180 rows, none.
- Focused actor, weapon and boss contact checks pass with the native private entry. The center-only Bastion check distinguishes the narrower Warden and Pulse from the Spreader: the established T10 Spreader pattern reaches lateral parts but still needs three core openings.
- The initial matched expected-rank matrix used Pulse and Spreader across four modes and six sectors: 46/48 clears with two Orbital Spreader timeouts (Expert and Expert Bullet Hell). Both are reproduced at the same seed/rank on the unchanged Q03c tree. Preserve this targeting/core exposure finding for Q08–Q13 and do not compensate with tougher Orbital boss health.

The first native checkpoint found three separate guardrails affected by carrying the new fan/pair into T10. The revised design keeps those two changes at T9 and preserves the established T10/Expert patterns. The original C27r Crimson part-choice proof, R18 Orbital quiet ceiling, and T03 48-projectile engineering ceiling pass locally without relaxed assertions. The exact native checkpoint is rerun before merging.

# RC5 Core engineering candidate: owner playtest

Extract the Windows ZIP into its own folder and start `ProjectStarfall.exe`,
or open `game/project.godot` in Godot 4.7.2 and press F5. The ordinary entry is
Core-only. F6 on the dedicated private Core editor scene remains an isolated
engineering entry; do not confuse its saves with the ordinary Core profile.

## What to test

RC5 tests the restored weapon growth and boss challenge, along with a
clearer Hangar, combat HUD, flight tutorial and results actions. Compare
ordinary versus high-rank power, and check that boss parts remain readable.

1. Title → Campaign/Hangar/Settings/Extras: readability, obvious choices,
   visual ship and gear changes, previewed weapon behavior, comfortable
   display/windowed/borderless modes and input/audio/accessibility settings.
2. Extras → Flight practice and Test Lab: straight responsive mouse and
   keyboard steering, left click/Space primary, right click/X secondary.
   No manual shield or lives. A passive shield pickup absorbs one hit, stacks
   up to three; a hit without a shield loses one rank, fatal at rank one.
   Test Lab allows all four modes/sectors and boss-only drills, does not bank.
3. Normal campaign, all six sectors: Orbital Defense → Dead Colony → Crimson
   Nebula → The Hive → Event Horizon → Final Armada. Look for engaging waves,
   smooth arrivals, evasive Rooks, coordinated formations, volatile death
   attacks, protected deliveries, finite returning reinforcements, and moving
   bosses. Check whether attacking a commander or the immediate threat has
   a meaningful consequence. Look for clear attack sources and dodge lanes,
   useful pressure between waves, physical pickups
   that appear where the enemy actually dies (not on a timer or at the end of
   a wave), visible weapon-rank changes, optional gear capsules and actual
   boss salvage. No mid-wave shield battery or old lives display.
   Check the six different scenic backdrops and the Normal/Expert flagship
   hulls, exposed mounts, shield/rail/curve tells and visible physical sources.
   Inspect the world installations before hazards activate, and make sure
   the source and required safe path stay understandable at reduced effects.
   The compact boss salvage count gives surviving parts; actual part markers
   and the result choices indicate which parts remain.
4. Verify actual contiguous unlock, standalone replay of unlocked sectors,
   pause/resume, fresh variation on Retry, frozen Retry Save on a failed write,
   cold save reopen, no progress from Test Lab, no new unlocks from standalone.
5. Notice enemy equipment signatures before later carriers drop them;
   confirm physical pickup, and inspect gear in Hangar. Expert armor can
   recur and Rooks evade; Bullet modes use more frequent, still source-owned
   projectile commitments.
6. Expert and Bullet Hell unlock independently after full Normal completion;
   Expert Bullet Hell after full Expert completion. Expert has extra waves and
   a distinct boss in every sector. Bullet modes are full six-sector campaigns
   with roughly corresponding durations and greater concurrent pressure, not
   short one-sector challenges. Separate records for all four modes.

All sectors have a 120-second active combat minimum qualification. Normal and
Normal Bullet Hell support weapon tiers 1–20; Expert and Expert Bullet Hell
support tiers 1–30. Expected upper reach remains around 10/15; extraordinary
high tiers are rare and optional, not required for completion. There is no
weapon evolution/reset mechanic in this candidate. Sector-specific starting
rank is the minimum entry baseline. Genuine contiguous campaign transitions keep a higher earned rank; standalone
replay uses the defined entry rank, and shields/secondary charges reset.

The automated proof checks source, duration, safety, progress and package
behavior, not human fun. Please report pacing, weapon alternatives, clarity,
comfortable controls, soundtrack/quiet effects and any reproducible issue,
with the exact `Build.txt` SHA and mode/sector where possible. Physical
reference PC performance, human sessions and asset-rights clearance remain
separate from engineering verification. This is not a public release.

## RC5 visual checks for the owner
- Compare a rank jump and a secondary path in the Hangar with what actually fires. Check that friendly and hostile shots still differ with High Contrast on.
- In Orbit, approach both bosses and see that destroyed mounts darken and that the live warning comes from a real part.
- Try each sector's background motion in Standard, Low, and Background Motion Off. Check that a parallax detail never looks like an arriving threat.
- In the Hive and Event Horizon, distinguish a real shielded actor, a commander/reinforcement, and a background device without reading a paragraph.
- In Learn to Fly, check the new icons, quiet sound balance and real shield-hit location. At 175% UI scale confirm focus, controls, Hangar and results fit.

# C14: optional internal Learn to fly

The internal briefing and practice can be opened by their scene paths; no
public title/sector/trial entry or first-run prompt is added until rollout.
The briefing uses the existing Settings flow and always requires explicit
selection to start. Skip returns to the ordinary title. Returning after
practice stops at the internal briefing; it never auto-launches a live sortie.
Practice offers Pulse Cannon and Missile Burst loaners and uses the existing
input, current tier/charge HUD, and Core contact rules. Normal equipment is
not modified.

- Reach either lane marker with actual flat movement. Primary damage to both
  a stationary and a moving drone counts; shooting the air does not. Spend an
  actual secondary charge. An empty practice dispenser can offer ammo here
  only; it is not a normal reload.
- Collect a falling shield. Choose to send one real practice shot, dodge it,
  try again, or skip. A shield must actually absorb contact to count. The
  unshielded example consumes a rank only on a real accepted hit. It will
  not deliberately fire a fatal teaching shot at an unshielded Tier 1.
- Restore one rank by collecting a real falling weapon pickup. The object is
  guaranteed for teaching only. Encounter pacing and campaign drop rates
  are unchanged. Trigger the real two-second rail warning when ready; move
  to the marked left gap until the live rail closes. An accepted hit or being
  in an unsafe lane during the active warning does not pass.
- Each lesson is optional. No wall-clock gate progresses the instruction,
  no ambient attack occurs while reading, and a missed demonstration does
  not lock the player in. Practice again resets temporary state. A versioned
  completed/skipped flag lives only in the current internal session, never
  on the profile or as an unlock. Entering or leaving early does not mark
  completion. No bank, gear, score record or new mode exposure.

The headless C14 smoke follows the actual briefing, Settings, practice, live
combat events, skip and return. It uses real Godot simulation and scripted
input, not a human instructional-comprehension or physical-display test.
Future public launch handoff and persistent optional seen preferences remain
deliberately inactive until the actual Core route and offer are approved.

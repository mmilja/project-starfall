# C05: independent attempts in the authored Orbital fixture

This fixture is not exposed from any menu. It retains C04's authored Classic
Orbital route, CoreV1 candidate rules and starting rank, and the gear and
appearance chosen on entry. C04's fixed-sample comparison remains available
unchanged. No additional player records, rights claims, or save fields.

- Each ordinary C05 entry or Retry allocates a fresh 128-bit attempt identity.
  Even immediate consecutive retries do not reuse the previous identity.
- Version 1 hashes that identity separately for the attack and recovery streams;
  only the latter is consumed here. The remaining authored encounter sequence
  is identical, not a randomized manifest. A future director can use the
  reserved attack stream without consuming or perturbing adaptive loot.
- The internal replay method accepts only a complete matching versioned seed
  record; it starts over and reconstructs both seeds. It is not a public
  input, menu, or leaderboard action. Identical player events and tuning
  versions are still required to reproduce an entire playthrough.
- Retry resets rank, charges, prior attacks, opportunities, pity, pending
  pickups and salvage. It does not fire a weapon merely because its button
  was held through Retry. If publication of an outcome is pending, normal
  Retry and debug reproduction cannot run. Retry Save retains its original
  captured-victory transaction path; fixture outcomes do not bank.

Smoke: C05 tests fresh and back-to-back Retry, real authored scout kill rolling
from the actual loot stream, fatal contact/Results, reset and input guards,
malformed or altered replay records, exact replay, retained fitting, pending-save
guard, and C04's unchanged default. The separate Legacy L02 smoke validates a
real save failure and Retry Save, followed by the normal handoff.

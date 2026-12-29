# RC7 deferred startup dependencies

## Decision and scope

Target: reach an interactive title in under one second without deferring validation into a frozen menu. The prior optimization report identified the eager startup dependency tree as a major contributor. This change separates construction of the fictional game combat scenes from persisted record validation. It does not change any campaign rule, source price, encounter, boss behavior, unlock, reward or record format. All live stage and recovery implementation files are unchanged.

## Implementation

- Load the original encounter verifiers at their existing proof boundaries rather than importing them at title startup. Keep the same arguments and decisions.
- Move immutable recovery and saved-record identifiers into `recovery_record_facts.gd`. There are no cached validation outcomes. Existing data remains compatible, and any mismatch in the copied constants fails the new mandatory parity test.
- Validate persisted Expert boss proofs directly, with exactly the original required keys, shapes, nonnegative integer values and corresponding live-stage predicate. Expert Bullet Hell shares the same saved proof validation. The live stage still independently validates its actual result. The stage script paths resolve to their original identities, and actual Expert journey admission and assignment retain the original script-instance requirement.
- Separate the scalar price lookup for revision 20 from the runtime bank's source admission. It still uses the original immutable authored bank rows and exact positive, matching, two-or-more-row price rule; the runtime bank's selection and source checks remain unchanged.
- Defer the live mode offers, practice diagnostics and Test Lab construction until their existing action paths. Do not remove any title, Hangar, or gameplay check.

## Verification

The new mandatory Windows test `rc7_expert_saved_proof_parity.gd` exercises every combination of the boundary classes 0, 1, 2 in the required stage proof fields, malformed and missing fields, exact stage identity, every extracted scalar constant, every current bank price and unknown-route/mode rejection. The previous live-stage implementations serve as the reference. All existing full checks remain required.

Local exact Godot 4.7.2 exported headless measurements on the same machine and generated historical fixture (no profile mutation): baseline fresh 2.048s median and populated 2.233s median; initial candidate fresh 0.961s and populated 0.922s median. With the final explicit stage-identity assignment check, fresh median 0.987s (0.873–1.087s), populated median 0.874s (0.871–0.890s). Local parity passed 1,177 checks, the earlier candidate completed 3,423 campaign UI checks, and N05 completed the existing migration, ordered terminal, standalone and Retry Save checks. Individual samples varied. These are diagnostic process-start-to-ready timings rather than Windows graphical hardware qualification. No claim is made that every subsequent cold launch is under one second. Require fresh exact native lifecycle, actual campaign UI and load/save/record verification, reference and certified source parity before merging.

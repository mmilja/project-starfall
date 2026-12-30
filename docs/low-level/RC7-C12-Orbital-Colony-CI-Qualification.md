# C12 CI qualification pair adoption

## Decision and limits

Adopt the measured C25r Orbital / C26r Colony source qualification pair on the existing `windows-normal-core` runner. Both original independent tests are retained, with their original no-scene Godot command, marker and error checks. The C27r–C30r and L10 proofs and all 24 full-checkpoint job names/dependencies are unchanged. The focused selector still expands each test separately and retains each original selected scope. No timeout or package publication is added.

## Actual optional evidence

- Exact tested head: `0bef57c70ea2f281f49c1502c6482f3115d67760`; source tree `896d7d73e5bd9da3575431ec8e5626269b1265fd`; game tree `8a3c077b82c02471f0bee0cd87cea4c50314e81a`.
- Godot `4.7.2.stable.official.ed1daf0bf`, Windows hosted runner, four logical CPUs. Optional artifact 18274125603 contains original evidence only.
- Counterbalanced serial 251.052 / 250.950 s; parallel 139.978 / 143.585 s. Mean 251.001 → 141.782 s, about **43.51%** reduction in combined worker execution, not a forecast of total workflow latency.
- All eight original executions passed. Exact deterministic prefix and aggregate marker bytes matched across repetitions; only the intentionally fresh authenticated live trace rows (C25r line 69; C26r lines 57–58) differed. All 12 unique actual seed roots and original live-source/action predicates were verified. This is semantic parity of the bounded dynamic rows, not full raw-log byte equality.

## Required proof

The required pair runs once, with two independently protected process profiles. The original source tests still establish the live gameplay, exact route authority, Retry, bank, continuation and source witnesses. The added single-run log validation checks both exact original markers/errors/exits, retained raw hashes, expected trace structure and schemas, live predicate values, public hold and three distinct authenticated roots. It does not claim a serial/parallel comparison. The optional two-repeat proof remains unchanged and is the promotion evidence.

Local preflight independently checked all four retained optional batches using the single-run validator (three roots each), the original optional verifier (12 roots), and the required registry/selector mutations. Full actual Windows qualification remains mandatory on the exact candidate before integration.

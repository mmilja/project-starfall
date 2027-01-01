# C20 Results assertion count contract

Cycle 9 added six real controlled pending/banked Result presentation
assertions to the existing 71 reading assertions. The candidate correctly
passed all 77 locally, but the original mandatory menu marker still
expected 71. A first workflow-only correction to 77 exposed the second stale
literal in the focused selector registry. Neither was a gameplay failure.

The scope of this guard is deliberately the actual Results probe, not an
inference about dynamic execution counts in arbitrary GDScript. Declare the
literal expected inventory (77) in the probe, independently fail its actual
execution before reporting success if the number of assertions differs,
and bind that declaration to both the exact required exported-menu marker
and the existing focused-selector registry marker. The probe does not add
a counted check, change any of the original 77 controls, or relax the
required literal 77. A future intentional count change must update all
three explicit values.

The existing fast selector runs the static binding before accepting local
pack registry assertions; its existing self-test exercises six fail-closed
mutations: stale mandatory marker, stale registry marker, stale probe
declaration, reversed actual count guard, relaxed regex, duplicate marker.
The exact actual probe remains mandatory in the separate exported menu
workflow. No existing command, job name, native gate or actual Results
control is deleted, and the static checker is not a substitute for proof
from a real run.

Local exact exported-pack actual verification used committed source
`5c77392717cc6b7fa7da178aef560d1fc7e95cff`, game tree
`b33cbd65c83265a3abb11be853fa1aa2550b2d02`, exact Godot
4.7.2.stable.official.ed1daf0bf; isolated entry verified, pack SHA-256
`2589647f699f43ac48cd510dac072213e642d1342e4853fbac942d3926dcea6b`.
The actual guarded probe exited 0 with exactly `RESULT READING checks=77
failures=0` (raw SHA-256
`3382e8d5a943c7fe12b9099ec5c8b17ddee63b8dc42b2adc83343fb796814f53`).
A disposable probe with only its declaration changed back to 71, run
against the identical exported pack in a fresh profile, still executed
all 77 actual assertions and exited 1, reporting
`RESULT READING FAIL exact assertion inventory expected=71 actual=77`
and `RESULT READING checks=77 failures=1` (raw SHA-256
`2ebabb797c8b5275597d027f7c8c678400def6f949873f86053944bcd343f8b1`).
The runtime guard is therefore independently causal, not merely a static
marker assertion. These are local matching-editor proofs, not native
Windows qualification.

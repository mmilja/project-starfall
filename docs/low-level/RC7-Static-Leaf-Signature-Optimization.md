# RC7 static leaf canonical signature optimization

## Decision and boundary

Retain the existing sorted JSON representation and SHA-256 digest exactly.
Do not cache a resource value, fact dictionary, serialized JSON, signature,
or boolean verification verdict across calls. The certified graph is not a
permission to ignore mutations. Ordinary non-cyclic exports and editor reference verification retain the
generic path; unknown scripts, inherited script instances, and changed
ordered schemas fall back to it. Historical facts and signatures remain
byte-identical even when explicitly exercised in a cyclic export. No combat tuning,
session authority, source bank, receipt, qualification limit, or asset is
changed.

The existing native certified-entry benchmark measures process-to-title,
click-to-playable, and maximum interval between process frames separately.
The original reference result for Final Armada was forced original
same-package fallback, not the public downloadable RC7 build.

## Optimization

The performance investigation of the exact certified candidate found
that repeated canonical signature calculations accounted for 77–85% of
sector preparation for the three measured modes. Graph decode took 90–245 ms
and the initial visual setup 22–26 ms. A fast button acknowledgement did not
mean the game could redraw continuously during the remaining synchronous work.

The chosen change specializes only nine known plain data-resource scripts.
Their exact script identity and complete ordered property schema select a
direct field snapshot; primitive arrays still use the original recursive
snapshot. The current value of each field is read on every invocation, and
the existing default omissions for cadence and firing fields are preserved.
Other resources and all dictionaries/arrays use the original generic
traversal. The existing bounded metadata-schema cache is unchanged.

This is deliberately narrower than caching resource facts within a call:
an unknown dynamic getter in a mixed graph could modify previously observed
objects. No memoization of value snapshots is shipped.

## Local feasibility evidence

Exact Godot 4.7.2, committed code at e545a7b, eight actual Final Armada bank
roots, eight graph/subgraph scopes per root and three repetitions per scope.
The test compares complete canonical JSON bytes, not just hash equality.
These are aggregate serialization durations, not measured title or
click-to-playable times.

| Diagnostic alternative | Reference | Prototype | Improvement |
| --- | ---: | ---: | ---: |
| Per-call resource memoization | 8046 ms | 6314 ms | 21.5% |
| Broad typed resource facts | 7953 ms | 5772 ms | 27.4% |
| Generic scalar dispatch | 7679 ms | 7331 ms | 4.5% |
| Narrow plain leaf snapshots (chosen) | 7660 ms | 6022 ms | 21.4% |

All 192 sampled canonical representations for each alternative matched
exactly. Only the narrow snapshot approach is proposed for production.
Timing variation is possible; actual Windows native qualification remains
the source for end-to-end performance claims.

## Verification

- Preserve the existing 63-case static schema test and add an independent
  199-case direct leaf test: every field mutates independently, default and
  changed representations match the generic path, and aliases and unknown
  dynamic resources remain live and use the correct path.
- During the existing exact native package generation, independently compare
  sorted JSON bytes from original and decoded source graphs for all 48 roots
  under both the generic and optimized snapshot paths. Continue all existing
  generator, topology, digest, raw package and native entry checks.
- Run the full Windows gate, predecessor/layout and reference integrity,
  actual menu checks, and native paired certified/missing/corrupt fallback
  entry verification. Do not remove any previous tests or treat a locally
  improved serialization microbenchmark as sub-second game startup.

### Exact local candidate results

The production snapshot candidate passed the original 63 static schema
checks and all 199 additional direct-leaf checks in Godot 4.7.2. All 48
actual bank roots across six sectors and four directors reproduced their
exact source signatures and receipt quantities: 384 direct graph/subgraph
canonical byte comparisons matched, and all 48 original envelopes decoded
and matched the generic canonical bytes. This is a local parity diagnostic,
not a replacement for the build generator's independent verification.

Twelve historical Normal/Expert sources (six sectors) independently
verified and matched canonical bytes. The actual existing calibrated
Encounter Lab full-entry, isolated-entry, and retry test passed with no
banking; its full and isolated manifests also matched the generic canonical
bytes. Native Windows qualification remains mandatory.

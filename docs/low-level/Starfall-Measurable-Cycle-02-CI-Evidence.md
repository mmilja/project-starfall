# Measurable cycle 2: exact independent topology lookup

**Status:** local candidate measured and ready for integration; hosted Windows qualification and hosted A/B pending. This is not a release certificate.

## Decision and scope

Starting point was the unqualified cumulative cycle 1 commit `c9bbfba273de0a6d246beeffec163c80386bb7d9`, tree `fe4c5caa0bff625b323b970417bddeb89f2c39f1`, game subtree `1e70518d0776b8d5fac5f7d94f263caa7a9589a8`. The last merged #600 qualification showed a 1,021.126s native certification critical path, including 425.293s source generation and 486.514s graphical same-pack verification. These are historical hosted measurements, not today's candidate timings.

Optimize only the independent certificate generator's non-mutating identity traversal. Its original linear identity search checked every previously visited container for every new container. A bucket keyed by `Vector2i(typeof(v),v.size())` cannot separate two references to the same unchanged container. The lookup still calls `is_same` on every possible matching candidate; separately allocated equal-content objects stay distinct. It keeps traversal order, first-seen paths, exact alias and resource identity, external references, type and freeze witnesses, and exact container counts. Both traversals reset their entire state. No game code, graph codec, route source, signature calculation, bank, existing checked/leaf parity, compile, encode/decode/re-encode, catalog verification or workflow has been removed or changed. No changes to required job names, timeouts, worker count, artifact binding or gameplay.

## Evidence

Actual exported same matching C1 base PCK had already passed isolated Entry/Retry proof (`isolated_export_entry_verified=true`; native Windows false). Its SHA-256 is `81d4c942bfd7e02ea8cd72504b3f48c181873d03853925c89cc8c53e557797a4`; engine 4.7.2.stable.official.ed1daf0bf. The same seed bank, pack, game tree, six route shards, four workers and all 48 authenticated roots were used in both complete independent generation runs. Original and candidate generator files were different only in the independently measured lookup above.

| Local observation | Original | Bucketed |
|---|---:|---:|
| Exact topology-only ABBA pair 1, total over 48 roots | 20.883936 s | 6.745626 s |
| Exact topology-only ABBA pair 2, reversed order | 20.863084 s | 6.908042 s |
| Detached combined decoded signature/topology phase, summed shard time | 58.444308 s | 26.526054 s |
| Complete source generation, wall time (one run each, shared Linux host) | 193.412291 s | 185.575606 s |
| Summed whole shard work | 625.159803 s | 594.085669 s |
| Roots and exact payload bytes | 48 / 1,769,608 | 48 / 1,769,608 |

Standalone component counterbalance invokes the actual extracted independent topology functions 192 times on authentic decoded graphs, verifies complete canonical topology bytes against one another and the existing index's SHA, and verifies alias/external counts and repeated reference versus separately allocated equal-content controls. Matched reductions 67.699% and 66.889%; combined real generation phase was 54.613% lower. All 48 complete actual graph payloads and index rows are byte/field identical. The canonical index changes exactly its `generator_sha256`, as required for honest source identity, and therefore its own SHA. Original index `3530befb8727350f9e32ae0c9ff7ca783b33da87df36b7db1a560bf90ec663d3`; candidate index `660a3aeb8721591de588cd08d2006eaa653ab5044bdb50577fa9f2f031379bf9`. The actual complete-run wall result was ~4.05% lower but only one observation per arm on a shared host: it is not a controlled whole-CI speedup, a Windows result or a startup-time claim. The component result is counterbalanced; next native qualification must independently regenerate using the integrated commit/tree and bind its own generator digest.

Numeric evidence (source and graph hashes, per-root facts, timing rows, raw log hashes):

- [Topology ABBA receipt](../prototype/CI-Next/C2-Topology-Bucket-ABBA-Receipt.json), SHA-256 `66a325f6b7603a7d6fc3c59897e5624d046970367c1a16868ce36e98c2a133fa`.
- [Complete generator receipt](../prototype/CI-Next/C2-Topology-Bucket-Exact-Generator-Receipt.json), SHA-256 `49c2f435eef57904f950073da15a50d6628e3dc14304e9bc4a3d7857f8185a7e`.

## Qualification selector correction

An independent direct plan on the original selector showed that changing any one of the nine actual certificate authority/binding files could incorrectly skip early full qualification (`full_required=false`). The exact-path classification now requires full verification for the certificate graph codec, both seed-bank files, release packager, actual independent generator, certificate package builder, native binding probe, certified entry-gate runner, and PCK inventory guard. This remains true even if a caller supplies route-only/additive flags. Optional benchmark and detached timing-report scripts and similarly named non-authority suffixes remain ordinary, rather than broadly matching entire prefixes. Existing risk paths and gates remain unchanged. Actual nine positives, five negatives, 9,538 existing label checks, Results77 and seed7/native9 and Python19 marker checks all pass. Run the selector against the actual integrated diff; it must report `full_required=true`.

## Reproduction and follow-up

Run `python tools/ci_fast_checks.py --self-test` and the five existing/new independent suites `test_benchmark_rc7_cert_topology_buckets.py`, `test_rc7_certified_sources_package.py`, `test_rc7_certified_entry_gate.py`, `test_rc7_cert_phase_report.py`, `test_benchmark_rc7_certified_workers.py` via `python -m unittest discover -s tools -p <filename>`; all 24 unit cases pass. New helper tests verify mechanical lookup-only transform/inverse, anchor failures and malformed/missing/changed actual receipt rows. For a new optional matched run, use `tools/benchmark_rc7_cert_topology_buckets.py --godot <matching Godot> --pack <Entry-verified ProjectStarfall.pck> --graphs <original 48-root graph directory> --proof <original certified-source-proof.json> --output <new directory> --expected-head <exact matching source SHA>`. It must have a checkout matching the supplied pack/graph commit/tree and the original generator proof. The helper is independent of the required workflow. `source_variants()` reconstructs the original lookup from the exact adopted implementation without altering other source. For actual full-generation comparison use `stage_certified_sources` in `tools/rc7_certified_sources_package.py` against the same matching pack with each isolated generator file, separate stage/work/log roots and identical four workers. Compare every graph byte and both canonical indexes, allowing only the required generator SHA change; do not copy this comparison's certificates into an integrated release.

Pending hosted A/B worker scheduling is separate from this change. Preserve the existing optional benchmark label and required native certification; neither the independent topology component nor local wall timing establishes a hosted saving. Compare exact hosted phase timings on the next legitimate qualification, maintaining every required check and artifact/digest binding.

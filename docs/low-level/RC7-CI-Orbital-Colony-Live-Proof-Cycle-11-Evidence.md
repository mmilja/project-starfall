# RC7 optional Orbital/Colony qualification pair: Cycle 11 proof refinement

## Decision and scope

No mandatory Windows job or qualification assertion changes. The original C25r and C26r commands remain unchanged, including no trailing scene argument, fixed FPS, isolated profile roots, exact markers, pinned Godot editor and exit/error checks. The optional benchmark keeps all raw logs, SHA-256 values and elapsed times. Its default strict raw parity criterion remains unchanged; only the separately selected `--orbital-live-proof` experiment allows a bounded independent live-proof comparison. Two counterbalanced repeats are mandatory for that option. No production changes and no performance improvement claim from the rejected first experiment.

## C10 evidence and reason for rejection

Initial exact run 52817341789, job 163494017254, artifact 18267893450, ZIP SHA-256 `1ca0dc159e0d9ef8f6829369c5492465491759bbc8399eca453e42c15e49ca5d`; head `6182f0d32b6334dfb6343dd7acb221c914174afc`. Godot 4.7.2 official, Windows Server 2022, four logical CPUs. Every original script exited zero with exact qualification marker: C25r rows=64 paid_fits=2 failures=0; C26r rows=44 slow=8 alternate=2 failures=0. No warning/error lines. Raw hash parity **failed**, correctly rejecting the initial experiment.

| Order | Serial wall | Concurrent wall |
|---|---:|---:|
| Serial, concurrent | 165.832s | 87.958s |
| Concurrent, serial | 161.385s | 87.038s |

These timings are exploratory, not a validated or integrated gain. Independent byte and JSON inspection of all eight retained logs found exactly one varying C25r row (line 69 of 71) and exactly two varying C26r rows (lines 57–58 of 60). The same differences occur between serial repeats. All remaining bytes, including deterministic trace prefixes, aggregate decisions and final markers, are identical across each script's four logs. All 12 authentic live seed roots differ, as expected from the original authenticated campaign/Retry paths. See `tools/c25r_orbital_qualification_smoke.gd` lines 385–419 and `tools/c26r_colony_qualification_smoke.gd` lines 375–428: original scripts exercise genuine fatal contact, new independent streams, real ownership, frozen entry, failed-save retry, same-origin Continue and unlock restrictions. Those assertions are not changed. Observed live ranks, pickups and times differ legitimately, and are not erased or claimed equal.

## Alternative optional acceptance

* Exact raw-byte matching of all deterministic prefixes and both aggregate/marker suffixes across each script's four executions; raw SHA matching remains recorded.
* Require the observed exact count, location, prefix and complete JSON key set of each live trace; unknown output, extra retry rows, missing or duplicate keys, unexpected schema or missing marker fail closed. No general filtering or normalization of gameplay values.
* Parse and separately validate each of 12 live traces for genuine successful banking/completion, movement, non-diagnostic campaign path, fixed entry/ledger, correct equipment recovery, action/receipt flags, distinct seed roots, sane tier/pickup/timing values, and Colony's verified carrier/five safe crossings/no rail contacts. Every variable gameplay value is retained in the receipt. The original execution marker must still pass: authority facts not printed by the script (fatal contact, independent enemy/loot streams, real progression and same-origin continuity) remain enforced by the unchanged source assertions, not inferred from normalized logs.
* Recalculate all raw hashes from retained bytes; require both original arms to pass. Retain the full original log files and the alternative proof's per-row records plus deterministic-prefix and aggregate/marker hashes. A failed alternative proof is not a successful timing result.
* Unit tests exercise exact boundaries, changed deterministic/aggregate rows, unknown/extra live output, wrong markers, failed authority/receipt, duplicate seeds, schema changes, bool/type errors, impossible pickups, altered raw hash, and missing repeat. Actual C10 artifact reprocessing in memory passed this new bounded comparison: 12 distinct live roots; exact prefix hashes `78ef30d6...969e` and `4fde100a...f64b4`, exact aggregate/marker hashes `fc2311ba...dfe` and `8199b1fc...2f0`. That retrospective result does not qualify promotion.

## Pending

Run the new optional experiment on actual native Windows, two counterbalanced repeats. Independently validate the original raw logs and returned proof, then decide whether mandatory integration merits a separate measured change. Do not remove any original test or permit a mandatory change based on C10 timings alone.


### Observed paired native result (30 December 2026)

[Optional workflow 52827427922](https://github.com/mmilja/project-starfall/actions/runs/52827427922), artifact 18274125603 ZIP SHA-256 `b4a2cda3c1c46743c962aeabb74cb36b367468e5ac9a909a88e695f027976f9a`, exact original C11 head `0bef57c70ea2f281f49c1502c6482f3115d67760`, tree `896d7d73e5bd9da3575431ec8e5626269b1265fd`, game tree `8a3c077b82c02471f0bee0cd87cea4c50314e81a`, 4 CPU Windows Server, official matching Godot 4.7.2. Both counterbalanced repetitions passed: serial 251.052/250.950s; concurrent 139.978/143.585s, mean 251.001→141.782s (109.220s, 43.51% faster pair execution). Independently recomputed all eight retained raw hashes, original exit/marker/error predicates, exact deterministic prefixes and decision/marker bytes, all 12 unique authenticated live roots against full live predicates. Whole raw SHA inequality confined to documented fresh trace rows C25r line69 and C26r lines57/58, even serial↔serial; no normalization of other rows and no claim of raw byte equality. Stored original logs and full semantic receipts. This optional measured proof is retained on original source; the final C11 correction modifies only separate parallax fixture/workflow/doc, not measured game/tool/qualification inputs. The optional label was removed after successful verification to avoid repeating the same lengthy timing experiment; every mandatory exact final gate still runs. Any required pair integration is separately qualified in C12, preserving original tests and live-source credentials.

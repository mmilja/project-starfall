# RC7 sub-second startup and sector entry: certified-source alternative

**Status: nonbanking feasibility evidence and proposed architecture only.** No production admission, runtime authority, difficulty, CI gate, or release changes. Reviewed against exact game tree `7980e5d7ecbf592c441d96e558c23987aa030f5b`, source `04eb349a49da22a2b65947a691413a742311b208` (design-only descendant of #511). The [cooperative preparation plan](RC7-Cooperative-Sector-Preparation-Plan.md) remains the alternative when independent reconstruction must stay on the main thread. The goal is a real usable title and actual sector entry in less than one second, not just a quick spinner. These results do not establish that either goal has been reached.

## Decision required before production implementation

Proposed: **move independent rederivation of the 48 fixed RC7 campaign sources from every player Launch/Retry into mandatory exact-build certification, retain all independent verification at build/release, and validate the resulting immutable source artifact against the actual source/seed/receipt/build identity at runtime.** Missing, corrupt, stale or unsupported artifacts fall back to the existing independently compiled, verified path for that identical attempted seed, or are refused if the actual source cannot be proved. No substitute root, no skipped proof, no changed reward or banking authority. This changes where independent derivation is performed; it requires explicit owner approval, not just a general performance request.

Keeping runtime independent rederivation remains safe but cannot meet the measured sub-second source budget. The legitimate options are: (1) retain proof and cooperatively schedule it for responsive but still multi-second entry; or (2) approve exact-build certification and implement the additional artifact admission contract below. Do not silently substitute the latter for the former.

## Observed startup causes

Unmodified local exported PCK, official Godot `4.7.2.stable.official.ed1daf0bf`, headless and Dummy audio, generated historical profile only. Engine banner appeared 44–123ms after process launch. Real title-ready marker (ms): fresh 3381 / 2863 / 2538; populated 3019 / 2897 / 3415. Cloud timing is not Windows/device qualification.

A local-only phase-instrumented copy (not a production change) recorded the first `LocalProfile._ready` 1.95–2.89s into the Godot clock. Settings/access/display/boot setup following it took 2–7ms; fresh campaign read 0.2–0.3ms, populated 33.5–67ms; title load 124–222ms, instantiate 1–3ms, navigation-to-ready 17–32ms. Headless soundtrack cue selection <0.1ms avoids actual audio decoding, so graphical audio/driver costs still need native measurement.

Fresh-process isolated exported dependency roots (autoloads removed only in diagnostic pack, not a real application boot):

| Eager root | Local load (ms) | Transitive preload script count |
| --- | ---: | ---: |
| LocalProfile | 1894 | 214 |
| NormalCampaign | 1626 | 200 |
| PrivateBoot | 2316 | 222 |
| Navigation | 1975 | 217 |
| CoreOutcome | 22 | 11 |
| Sector catalog | 195 | 16 |
| Fittings | 67 | 28 |
| Trial catalog | 25 | 2 |
| Access | 9 | 4 |
| DisplayRuntime | 6 | 2 |

Static closure counts resolve literal `preload` only; they omit dynamic loads and transitive packed-scene imports. LocalProfile's static closure is 278 files, 214 scripts. NormalCampaign, ExpertFoundation, CoreModeRecords, Dynamic and StrategyRecipe each reach the same 200-script cycle: the record/session and compiler/strategy/Sortie dependencies are not cleanly separated. Removing one eager edge cannot eliminate the whole cycle.

A reversible local lazy-preload prototype removed selected eager compiler/journey/Lab/mode-offer edges and isolated the seed-bank scalar price from its proof dependencies. Counterbalanced baseline/lazy actual title+first Campaign+Hangar actions showed no displaced multi-second menu wait but no reliable sub-second improvement. Fresh baseline 3180 / 2480ms vs lazy 2584 / 2756ms; populated baseline 2889 / 2686ms vs lazy 2342 / 2571ms. First Campaign 26–42ms, Hangar 73–114ms. Do not ship this variant on these noisy, incomplete results.

Engine-supported `ResourceLoader.load_threaded_request` was tried on isolated script resources, never on a running scene/session. Single LocalProfile ready in 2117ms without subthreads /1801ms with; max delivered process-frame gaps 12.6/13.3ms. Concurrent LocalProfile+PrivateBoot+Navigation took 2326/2494ms, max gaps 15.9/31.8ms. Retrieval <0.05ms after completion. Diagnostic exit emitted 57–58 ObjectDB leaked-instance warnings; investigate before any production use. Threaded loading improves availability of an already lightweight UI loop but does not make the required scripts ready within one second. It must not be used to fake a usable title or delay necessary validation until Campaign is clicked.

### Proposed true startup work

1. Extract lightweight record constants and profile schema/validation interfaces from Normal/Expert/FullBullet session implementation; retain exact validation, typed bank entry and authority checks in the loaded implementation. Keep a single source of constants, no manually duplicated values. The `LocalProfile` type annotations currently force imports even if only used by typed bank methods; any delegate/facade must enforce the same exact type and identity before invoking current banking behavior. Do not replace checked sessions with unchecked Variant.
2. Separate catalog metadata/fit descriptions from encounter resources and historical proof implementations. Only load actual resource graphs for chosen entries, while preserving present profile validation and unavailable-mode decisions. Audit which source metadata is needed for saved records; generate or extract immutable exact fields, not guessed constants. Retain all six sector IDs/display names, existing fit and recovery behavior.
3. Break compiler-to-Sortie cycles: extract actual shared immutable role/geometry constants or interfaces without changing behavior or removing independent source proofs. Current compiler and strategy modules preload `sortie.gd` in several locations; Sortie preloads the compiler itself. Isolate static supporting facts, not runtime session authority.
4. Split private boot diagnostic helpers and optional Lab/offer paths from ordinary startup where they are not needed. Keep actual first-menu and Launch readiness tested, not just an earlier marker. Only consider engine-managed asynchronous script loading after resolving leak warnings, and only if actual paired time-to-usable-title and immediate next actions improve.
5. Measure a cold end-to-end exported Windows launch: executable start → usable title (real settings/campaign validation complete) → actual Campaign click → Hangar ready → source ready → first combat frame. Match both fresh and populated generated fixtures and all four modes. Require the same stable source, menu and profile evidence; neither a spinner nor a blank shell is title-ready. No timing gate until acceptance is agreed.

## Sector artifact feasibility

The existing source bank covers 6 sectors × 4 modes × 2 admitted roots = 48. Real compilation currently reconstructs source, independent base/Density and grammar proofs, and performs runtime admission. [Frame baseline](../design/evidence/RC7-Cooperative-Preparation-Frame-Baseline.md) found 6–18s main-thread stalls on Final Armada even with repeated roots.

We built two isolated alternatives, neither admitted or used in gameplay:

- Naive compressed ResourceSaver metadata of the full manifest: Normal/Expert BH load 13/25ms with whole-manifest and catalog/source/receipt checks completing roughly 327/356ms. Byte size 75,897/88,269. All visible content/source/receipt signatures and q matched, but 129/263 alias witnesses differed, 26 external resource paths differed in each and 78/133 frozen flags were lost. **Rejected:** signature equality is insufficient to preserve source authority and runtime object behavior.
- Graph-aware experimental codec: assign explicit node IDs to each Resource and Dictionary/Array identity, preserve typed key/value/element descriptors, frozen flags, and map actual authored resources and their shared containers back to canonical `res://` owners/property paths. Allocate all internal resource shells/containers first, populate container references, then attach resource properties and restore freezes. It preserves graph aliases rather than relying on Godot's Variant/Resource serialization to preserve shared arrays and dictionaries. The [temporary-profile diagnostic runner](../../tools/run_rc7_source_graph_probe.py) builds fresh from actual source and invokes the unchanged independent verifier again on the decoded graph; no stage, session or save is admitted. It reads only its own generated file, confirms its local digest, and deletes the temporary graph after the run. This codec is **not** a hardened untrusted-file parser or a shipping format.

Representative Final Armada first root per mode, exact local export, fresh decoder process then warm decoder process (ms). Fast path includes resource file load, graph decode, entire manifest signature, complete catalog validation and source/receipt digests; independent verification is measured separately and remains mandatory in the diagnostic.

| Mode | Compressed bytes | Alias witnesses | Authored external witnesses | Fast path cold/warm | Independent verify cold/warm |
| --- | ---: | ---: | ---: | ---: | ---: |
| Normal | 230,895 | 3,417 | 33 | 410 / 324 | 1860 / 1864 |
| Bullet Hell | 296,611 | 4,531 | 37 | 385 / 433 | 4584 / 4864 |
| Expert Bullet Hell | 324,762 | 4,913 | 36 | 346 / 355 | 5690 / 5706 |

These are the final temporary-runner results; earlier isolated repetitions had fast-path totals 360–523ms. [Raw timing and root evidence](../design/evidence/rc7-source-graph-feasibility.json) preserves the final results. All three representative graphs reproduce the whole manifest/source/receipt signatures, q and Catalog validity, zero mismatches in observed resource/container alias topology, external reference paths, typed descriptors and frozen state. The unchanged `Recipe.verify` succeeds on every decoded graph, with live full verification performed and timed separately. This establishes technical feasibility of faithful serialization in these examples, not proof for all roots, security, or actual end-to-end launch. Source signature does not by itself establish identity; the diagnostic compares the exact first occurrence path of every graph object/container, canonical external path and type/freeze metadata independently.

The three late-source sizes average 284kB; ×48 is a rough 13.6MB additional compressed payload (not measured across all 48; actual early sources may be smaller). Current local packed game 14.8MB; avoid loading all graphs into memory, load only the selected entry. Before releasing the decoder's temporary wire references, static-memory monitor deltas were roughly 10–14MB. After release monitor deltas varied about −0.5 to +3.3MB (including resource/cache effects), not a reliable memory peak estimate. Native peak RSS and retained memory need measurement. Packaging can optimize graph schemas and paths after exact proof. Do not sacrifice typed/alias/freeze identity for size.

## Proposed build-time and runtime contract (not implemented)

### Exact mandatory build certification

- Per exact reviewed game tree, official engine version/build, feature flags, codec/schema version and actual bank row, independently derive **every** source and complete all Dynamic/Density/Strategy/geometry/return/cyclic proof and original verification. Compile and independently verify the materialized artifact after decode; do not generate a "passed" Boolean without actual verification. Verify exact mode/route/recipe, root and seed streams, manifest/base/source signatures, ordered complete receipts, q, alias/type/freeze topology, canonical external binding, expected authored dependency fingerprints and source proof data. Match existing full qualification results, including the actual 48 bank roots and existing native/serial release gates. Build failures stop release. Legacy and Lab variants retain the existing independent compile path.
- Generate the reviewed artifacts in the existing exact source-certification process (parallel per route/root where appropriate). CI fast checks and five-PR/full release proof cadence remain unchanged; integrate artifact proof into full build qualification rather than replacing it with a cheaper test. Compare independently generated artifacts/reconstructed graphs from distinct clean processes, verify mutation rejection and actual exported game use.
- Pin a deterministic artifact index keyed by domain+route+root+engine+feature+source revision with explicit byte size, file hash, source fingerprint and full proof/receipt/alias metadata. Bind the index to the exact export; a PCK cannot contain its own final hash, so use a separate detached reviewed build receipt linking final PCK SHA, artifact-index digest, executable/package fingerprint and source tree. Runtime must know the expected index and trusted build identity without trusting user-supplied sidecars; if authenticity against hostile modifications is required, use a detached signed build receipt with a separately trusted verification key. Define this trust boundary in review; a mutable co-located hash alone is not independent authority. Preserve the existing package/source/provenance checks, not just the artifact hash.

### Bounded runtime admission

1. Scope fast path to current revision-20 integrated campaign and known root; exact immutable selection and seed preview from the session, without altering RNG/seed choice. At actual admission rerun existing session/scene/fit/route/revision identity checks, validate current root and receipt binding. Preserve Retry alternation, origin and banking. Do not permit a user-selected arbitrary artifact or decoder path.
2. Check exact trusted index/pack/build identity once at validated startup (measure actual cost) and selected artifact byte digest/size bounds **before decoding**. Require known graph schema and whitelisted engine/script/resource IDs and authored paths. Bound node count, depths, arrays, scalar types, strings, working set and decoded size. Never use unrestricted `allow_objects` on untrusted input. Current experimental ResourceSaver helper is local self-produced only; shipping format needs strict decoder or trusted authenticated pack with explicit checks and threat model.
3. Construct fresh per-attempt graph objects with original aliases, types, freezes and canonical external bindings. No mutable instance shared across attempts, no cached boolean proof, no resource/property mutation from a worker. Validate exact manifest/source/receipt hashes, complete ordered ledger, source bank identity and actual catalogs. Recheck all current lightweight runtime invariants (including actual cyclic actor membership/period data, returned source/recovery boundaries, phase-safe director authority and current gear/progression). The backend fast path may use the independently certified derivation result only if the owner approves that authority shift. Existing director install/terminal banking must retain exact session+scene identity and receipt checks. A valid artifact does not authorize an arbitrary session.
4. Missing/corrupt/wrong-domain/wrong-seed/mutated artifact: attempt the current full independent derivation **of that same actual root**, with same proof and checks, or fail closed with accurate reason. A fallback can be slower and cooperative; it must not be represented as fast-path success. No silently different root or unchecked source. Retry after failed preparation preserves old attempt/progression according to the existing session contract.
5. Measure real end-to-end Windows Launch/Retry for all 48 bank roots, not just file decode; source fast path here is 0.32–0.52s, leaving at most 0.48–0.68s for scene/session/recovery/cyclic setup, graphics and first combat frame. No proof this budget holds until actual exported runs. Include cold/warm memory and package size, exact mode/route, real frame delivery, and the same generated profile. Any phase over budget is separately profiled. Keep human-facing performance judgment separate from machine-only qualification.

## Implementation order if approved

A. Preserve this prototype as nonbanking evidence. Implement a hardened versioned graph format, full 48-root generator, strict equivalence matrix (complete aliases incl authored bindings, typed dictionaries/arrays, frozen state), and adversarial mutations of artifacts/index/receipt/signatures/domain/seed/recipe/owner paths/size/ordering. Verify all real independent proofs and exact decoded manifests offline; reject any mismatch.

B. Define and review build certificate trust, exact pack binding, immutable index and runtime bounded validation. Separate runtime source authorization from expensive rederivation without weakening session, catalog, budget, return and cyclic contracts. No commit to production before this review and owner approval. Add safe exact-root fallback.

C. Implement real entry with the certified artifacts on an isolated candidate; run all modes/roots, Launch/Retry/return, invalid/missing artifact fallback and unchanged profile; test cold and warm exact native export, compare full independent runtime control. Preserve the original independent source qualification and all runtime authority. Then measure total startup/sector readiness. Report both work eliminated and actual latency; if still >1s, profile remaining phases rather than weakening checks.

D. In parallel, undertake the true startup dependency separation described above, with full progression/fit/record authority and native validation. Do not entangle this with the artifact transport change if isolation is possible.

No new source artifacts, candidate PCK or playable build are part of this proposal or diagnostic commit. Only code and measurement evidence belong in the repository. No authority change has been applied.

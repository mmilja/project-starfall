# RC7 optional Orbital/Colony qualification pair benchmark

Status: test-only candidate. Actual Windows timing pending; all mandatory gates unchanged.

## Evidence

Exact corrected C08 full run [52807027729](https://github.com/mmilja/project-starfall/actions/runs/52807027729) passed 24 jobs in 18m37s. Its critical windows-normal-core job waited 466s and executed 641s; Orbital C25r took 124s and Colony C26r took 125s (249s serial). During C07 the same two steps took 95s and 96s. The next underlying C08 completion was 161s earlier, making this pair a plausible path optimization rather than speculative concurrency. Maximum theoretical saving is 124s before contention; no speed claim until independently measured. The larger L10 24-receipt proof remains untouched.

Both original steps run headless on the same imported game source but with separate APPDATA roots; their user-profile names are also distinct. **Neither original command supplies the trailing private entry scene argument**. The previously measured required pairs do supply it and must keep it.

## Decision and restrictions

Add one optional workflow with own-repo label `rc7-headless-orbital-colony` or manual dispatch. Two counterbalanced serial/concurrent repetitions use the existing isolated APPDATA/LOCALAPPDATA/XDG roots, exact source and Godot 4.7.2, exact original scripts/argv (no trailing scene), original markers and error checks. Save all eight raw logs and timing JSON, require exact hash parity across each arm and repeat. Any mismatch rejects the optional proof with logs retained. The required `PAIRS` dictionary, every existing required argv, mandatory workflow, proof and qualification remain unchanged.

## Exact candidate

Based on C09 initial integration head `11b4321f6ed6f7b288b03b9e664fdec430370de0`:

- `.github/workflows/rc7-orbital-colony-qualification-benchmark.yml`: `1274e99c53ad99224b77c2bfd02895a034007fa3`
- `tools/benchmark_rc7_headless_pairs.py`: `06a9137a8653b19e8564395320626d13c029f71e`
- `tools/test_benchmark_rc7_headless_pairs.py`: `64d17488939cf94c46fb17a760453b028415fe56`

Seven focused local tests passed in an isolated temporary directory using real subprocess/profile paths, including synthetic failure isolation, exact original mandatory and no-scene optional argv/markers, label selection, and hash parity. PyYAML six-step parse passed. Actual Windows optional benchmark remains pending. Promote only after reproducible measured speed gains and exact raw proof parity, never by dropping a required check.

### Actual first optional experiment: do not promote

Exact draft `6182f0d32b6334dfb6343dd7acb221c914174afc`, optional Windows run52817341789, artifact18267893450 SHA-256 `1ca0dc159e0d9ef8f6829369c5492465491759bbc8399eca453e42c15e49ca5d`. All original qualification markers and exits passed; counterbalanced trial times serial165.832→parallel87.958s and161.385→87.038s, average163.609→87.498s, apparent76.111s /46.52% savings. **Exact raw parity failed**, so no verified CI optimization is claimed or promoted. Independent raw inspection found C25r deterministic lines1–68 byte identical in all four logs, only authentic live line69 varied, aggregate/marker70/71 exact; C26r deterministic lines1–56 identical, only actual S1/S2 live lines57/58 varied, aggregate/marker59/60 exact. All12 fresh seed roots distinct even serial↔serial; actual authored source intentionally tests independent fresh campaign/Retry outcomes. All real required qualification/authority predicates passed and zero error/warning lines; aggregate/public_hold exact. Repeat only through a separate optional experiment with strict deterministic prefix and aggregate/marker raw equality and explicit independent parsing/validation of exactly the intended fresh live traces, unique seed roots and actual route/receipt/authority predicates. Archive raw logs and original exact argv; do not strip arbitrary rows or weaken existing required assertions. No mandatory change.

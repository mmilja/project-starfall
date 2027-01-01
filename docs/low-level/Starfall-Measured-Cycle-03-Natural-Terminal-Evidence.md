# Measured cycle 03 — natural terminal settlement and aim sensitivity

## Scope and decision

Optional diagnostic evidence, not a balance change or a new release gate. Exact cumulative **unqualified** C2 candidate `52d522953c04faf5e25a423bda962cd91b6ce0ea`, tree `5151130fa6457436a8cf8567d708e3d5139a2ca1`, game tree `5826961014e4581aa51a78e8446dd16284524cac`. Matching Godot 4.7.2 stable official `ed1daf0bf`, Linux headless private Core Lab source path; not a native Windows/export qualification. Existing full-route certificate, actual fitting, geometry-aware reference (`roster_geometry_aim`), private no-save profile and actual cyclic pressure revision 20. No precredited HP, tier, shield, recovery, secondary or career reward. The complete simulated route uses the existing 18-tick (300 ms) decision FIFO. The ordinary pilot uses primary only, not a claim that the loadout's secondary is ineffective. The 1,200 simulated-second observation ceiling is the approved design-duration boundary, not a damage timer or a defeat.

## Natural observations

| Mode/route; source root; primary; policy | Initial → boss entry → end tier | Total / boss seconds | All / boss contacts | Natural final component HP | Result / confirmed salvage |
|---|---|---:|---:|---|---|
| Normal Orbital 1701 Pulse priority | 3 → 10 → 10 | 306.967 / 44.717 | 3 / 0 | [0,0,26,0] | Clear / Warden Missile Rack |
| Normal Orbital 1701 Pulse core-focused | 3 → 10 → 10 | 366.850 / 106.933 | 3 / 0 | [0,26,26,26] | Clear / Warden Plasma Cannon |
| Normal Hive 1702 Pulse priority | 8 → 9 → 9 | 428.733 / 65.917 | 1 / 0 | [0,0,0] | Clear / no intact salvage |
| Expert Orbital 1703 Crossline priority | 8 → 6 → 6 | 1200.000 / 298.917 | 16 / 0 | [130,0,0] | Censored alive / no salvage |

Four ordinary cases, 3 clears, 0 defeats, 1 censor (repeated with final script: all four ordinary JSON rows identical apart from explicit policy label). The Orbital pair has identical source signature, certificate and 18 certified packet keys; 44.717 versus 106.933 boss seconds illustrates a real component-versus-salvage tradeoff, not a claim of equal approach trajectory (priority also influences the approach). Hive has 24 certified packets; Expert Orbital 20. All four settled every source budget Q (2236/2236 both Orbital, 4898/4898 Hive, 2283/2283 Expert); settled ordinary wave budget alone does not establish a boss clear. HP delta chains reconstruct all final component stocks (199/147/247/32 accepted damage records); unique component destruction is separate from intact eligible salvage. The ledger observes committed physical terminal bolts (2 Hive, 120 Expert), not all direct boss rails/contacts or warning indicators. Zero boss contacts does not imply zero danger, and source identity does not prove a particular contact avoidable. The natural sample had no accepted boss contact; contact reconciliation is conditional, not a new successful contact case.

Two Orbital parts and two Hive parts produced four at/above-target rejected recovery decisions (chance zero). Expert's first support destruction at T6 vs expected T11 yielded an 85% deterministic component offer. One physical temporary weapon-tier pickup born at [210,315], exact destroyed support center and token, emitted once and missed (198 simulation ticks from first observed offer to removal). The second support cannot mint a duplicate offer. No injected collection or career bank. The ordinary reference focuses on the boss, not its temporary pickup; the observation does not establish unavoidable pickup loss or game failure. Existing Q07 controlled tests remain the direct physical collection/cleanup qualification; this evidence adds naturally generated offers.

## Matched expert diagnosis (separate counter denominator)

Expert Orbital reached the boss at 901.083s, with both supports intact and core HP 130, at T6. The open-only firing reference hit both supports but did no damage to core during 92.55s of summed exposure. Two other policies use the **same** source, actual starting fit, same approach state and 300ms timing:

| Diagnostic policy | Core HP after 1200s | Total / boss contacts | Outcome |
|---|---:|---:|---|
| Reference, fire only when open | 130 | 16 / 0 | Censored |
| Continuous boss primary (existing explicit pilot option) | 129 | 16 / 0 | Censored |
| Continuous boss primary with persistent geometry-aware aim through closed core, once both supports naturally destroyed | 6 | 16 / 0 | Censored |

The `r16_core_balance_baseline.gd` reference applies lateral primary geometry when its open-only decision allows firing, but the hold override is later in the decision path. Closed phases otherwise target the core center instead of a Crossline branch. The separate persistent-aim counter retains the same branch aim through closed phases after both supports are gone. It deals 124 of 130 core HP versus one with hold-only, despite unchanged 93.6s open time. This is a material pilot-policy sensitivity, not proof Expert balance is correct or incorrect. All three are still censored, never recorded as defeats or successes; the 20-minute target is not met in this example. The selected approach consumed 901 simulated seconds before the boss; future manual/automated investigation should compare counter-equipment and actual pickup-aware boss policy rather than weaken the boss or global balance. The two counters are excluded from ordinary counts. No production pilot, difficulty parameter, source/recovery rules or verification gate changed.

## Replay and limitations

Import with the matching engine in a clean checkout, then use a unique isolated HOME and XDG directories per case. From repository root (absolute engine path), for each `i=0..3`:

```sh
"$GODOT" --headless --editor --path game --import --quit
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle03_natural_terminal_probe.gd" res://rc/private_core_entry.tscn -- "--cohort=$i"
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle03_natural_terminal_probe.gd" res://rc/private_core_entry.tscn -- --cohort=3 --boss-fire=hold
"$GODOT" --headless --path game --script "$PWD/tools/measured_cycle03_terminal_aim_counter.gd" res://rc/private_core_entry.tscn -- --cohort=3 --boss-fire=hold
```

Archived receipt set `docs/design/evidence/measured-cycle03/Natural-Terminal-Receipts.tar.gz` SHA-256 `428d324b20b6235cf1eaa696802e6a01ecc4376a5598ae2c06dcfb5408e66907`. Contains first ordinary `run-0..3`, explicit-label repeated ordinary `final-0..3`, `counter-3` and `aim-3` logs/exit status only; all 10 actual processes succeeded and emitted completed rows. First ordinary lacks explicit `boss_fire` label because open-only was the fixed default; final script differs only by adding policy switch/label. Replays compared exact ordinary JSON after removing added label. Initial mistaken editor launch invocations did not enter the test and are not sample rows.

```sh
mkdir -p "$OUT"
tar -xzf docs/design/evidence/measured-cycle03/Natural-Terminal-Receipts.tar.gz -C "$OUT"
python tools/measured_cycle03_natural_terminal_report.py --logs "$OUT"
PYTHONDONTWRITEBYTECODE=1 python -m unittest discover -s tools -p 'test_measured_cycle03_natural_terminal_report.py' -v
```

13 unit tests passed, including 11 negative controls for invalid observed evidence (HP, fabricated damage, intact salvage, false loss/clear, missing recovery/origin/chance, launch anchor, command lag and mismatched source). Deterministic reward arithmetic independently recomputes 32-bit hash selection and chance from trace rank, seed and token. Full route source admission is real Lab compilation and certificate; no native public campaign input, career progression bank, timing/performance or sensory quality claim. Sample chosen for mechanics diversity and an exact diagnostic comparison rather than statistical balance thresholds. No change to code under `game/`, no mandatory CI schedule change, and no retry of unrelated denied fixes.

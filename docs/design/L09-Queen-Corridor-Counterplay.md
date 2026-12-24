# L09 — Queen's Corridor counterplay diagnosis (no game change)

The full baseline flags this single formation as all 72 targeted B-fitting unresolved. All survive to the cap, not a harness fault. B is Flare Cannon, Sweep Disc, Reflection Lens, while A uses Threadbeam/Anchor/Engine. The frozen pilot predicts target x as if a straight projectile, and abandons a Bastion whenever its armor closes. Flare deliberately divides into two rays at range; alignment to the center of the target does not necessarily land either ray. Direct targeting across armor windows also wastes travel time.

We re-ran actual production source with the same B fitting, seeds, rank bands and threat priority, changing input heuristics only in separate diagnostic scripts. The first experiment adds fixed aiming offsets; second additionally keeps aim commitment to a visible Bastion with no active protecting Relay during the temporary armor closure and uses a distance-based fork offset when requested. This never bypasses protection, modifies damage or forces settlement. The frozen matched matrix pilot and manifest are unchanged. The separate diagnostic is not a matched-path result and is not mixed into the post matrix.

| Input policy, both Normal expected-rank seeds | Actual clears | Kills per flight | Accepted primary damage events | Time |
|---|---:|---|---|---|
| Original direct aim | 0/2 | 2 | 3 | 90s censored |
| Fixed offset 70 px | 0/2 | 4 | 9 | 90s censored |
| Fixed offset 100 px | 0/2 | 1 | 3 | 90s censored |
| Fixed offset 130 px | 0/2 | 2 | 7 | 90s censored |
| Commit through armor window + fixed 70 px | 0/2 | 3 | 5 | 90s censored |
| Commit + fixed 100 px | 0/2 | 1 | 3 | 90s censored |
| Commit + distance-aware aim | 2/2 | 5 | 13 | 3.983 s |

Then run the distance-aware commitment input on **all four modes × 2 seeds × 3 rank bands = 24 actual cases**, same B fitting and threat priority. Both independent process completion markers report 12 cases and zero harness failures each; **24/24 clear, zero accepted unshielded contacts**. Normal and Bullet Hell 3.983–5.050s, Expert and Expert Bullet Hell 3.717–4.817s. Every actual source signature, variant, paid debit and profile isolation is checked via the same original admission logic. The later route no-hit results do not prove the formation is fun or hard for people. This experiment proves a viable actual input counterexample to the original B-fit stall, not that B is universally optimal. It does not isolate a single fitting component's main effect. **Do not buff Flare, remove Queen's Corridor, or tune its health from the stalled pilot.** A weapon/fork aiming lesson may be worthwhile after human usability testing; do not broaden the current correction scope.

Evidence: L09-flare-diagnostic-rows.jsonl.gz, two exact derived diagnostic plans, two standalone GDScript variants. For the all-mode controlled input:
```sh
Godot --headless --path game --fixed-fps 60 --script ../tools/l07_flare_commit_diagnostic.gd res://rc/private_core_entry.tscn -- --plan=<L09-flare-all-modes-plan.json> --flare-offset=-1 --shards=2 --shard=0
# repeat --shard=1 with an isolated profile
```
The true post cycle retains the original frozen input, so it may still show B stalls; that is expected and must be reported, not silently counted as a clear.

# L06 — RC7 visible danger and attack demonstration audit

Baseline: `b67285a208be35f257313de4e47ded4735a99925` (#439 docs-only atop qualified RC7 gameplay). This is an automated diagnostic, not human playtest evidence. No gameplay changes were made.

## What / how / why

- Select exactly the six existing sector manifests in each of Normal, Expert, Bullet Hell, Expert Bullet Hell, using numeric diagnostic roots `19001 + 100*mode_index + chain_index` and `45001 + 100*mode_index + chain_index`. The mode index is Normal=0, Expert=1, Bullet Hell=2, Expert Bullet Hell=3. The actual independent seed domains and `Recipe.compile` are shared production logic, not reconstructed content.
- Run `Grammar.verify` and actual Catalog validation on each production manifest. Export receipt order, variant, exact paid budget, source signature, packet resource signature, strategy rule, actor model/behavior/interval/Expert defenses/Bullet cadence, coordination, escort/control/release relationships, and return endpoints. The scenario selector can compare actual model/role/group coverage, not arbitrary sector quotas. Reject return endpoints for self-contained packet exercises unless the entire antecedent/follow-up relationship is supplied. Group membership and special mode variants matter independently of hull coverage.
- For every authored rail/tether, compute conservative local gap geometry using same Classic steering boundaries, 400px/s motion, ship radius 12px, static quantization margin 8px, plus 1px strict clearance, and 0.25s reaction allowance. The tether uses its whole swept hazard band. This establishes whether an isolated gap exists and whether the authored escape is clear. It does **not** solve arbitrary simultaneous hazards, prior position, control latency, or player reaction; the exact compiler's conservative route witnesses are a separate real proof.
- Mount actual current nonbanking Lab with the exact source seed and assert receipt/source parity; fly using existing S19 careful controller, alternating mouse and keyboard, actual expected entry rank, and observe true enemy entries, commits, named source identity/muzzle anchors, actual projector position, tether sources, mines, curves, equipment witnesses, paid budget and no save. Sample actual direct-warning draw predicates at fixed ticks, not invented warnings; group clocks are excluded from direct-local warning lead because their lead lives in a separate production cue. This is eligibility to draw, not framebuffer visibility or human recognition. The gameplay simulation is a finite diagnostic flight, not a timeout for full verification.
- Compare model coverage and actual demonstration witnesses. A direct attack not committed before a scripted player killed the source is a *sample gap*, not missing behavior. Require targeted, hold-fire-until-commit exercises for uncovered mechanisms. A launched demonstration is not synonymous with a successful production equipment receipt (interception must remove a real player projectile).

## Source evidence

48/48 scans passed, 1,248 packet instances; 172 distinct route/packet IDs; all 24 enemy model keys, 200 authored group instances. 148 rails and 16 tethers all have a conservative clear designated lane. 316 curve instances; physical/linked curve sources exist in the exact wave. 24 authored demo specs (12 Normal across each pinned seed) have physical owners. No source failures. 8 advisory negative arbitrary-position margins all belong to **the same gantry rail**; all other observed source margins are at least +0.303s.

### Narrow, source-backed improvement candidate: controller-owned gantry rail width preview

`r19_gantry_rail` repeats in all four modes and both seeds. Depending on mirror, exact band is `[290,720]` or `[0,430]`. Classic legal steering centers are x 72..648. For the most distant legal x, reaching nearest safe x outside the conservative expanded band takes 379px / 400px/s = 0.9475s; plus 0.25s allowance = 1.1975s. Existing precise edge warning starts at 2.4s; active begins 3.15s, so .75s warning is -0.4475s in this conservative isolated arbitrary-start check. The designated x110/610 escape clearance is 160px after padding: the gap exists. Production full-route witness independently validates. This does **not** prove an unavoidable hit.

The controller already charges at 1.6s, so actual physical owner→projector dashed link is available 1.55s before active time (`WaveDirector._begin_wave`, `resolve_controllers`; `Sortie._draw`). But `current_rail()` only returns the rail after owner-backed commit and `warning_at`; existing charging presentation marks the center/projector, not the exact band. A precise width cue from the existing charge start improves the calculated arbitrary-position lead to 1.55s and spare to +0.3525s, without changing enemy health, timing, budget, hitboxes, owner cancellation, or rail lifetime. Latest safe start under this model is about 1.9525s. Recommendation: where actual controller-owned charging exposes the exact eventual `[left,right]`, add restrained pre-commit dashed edges with the existing high contrast/reduced flash rules, while retaining the source link; clear pending preview on source loss/cancel; no active fill before actual commit. Reuse existing lane art, avoid new labels, keep no ambiguity between dashed warning and active solid edge. Validate both mirrors/modes and cancellation, and capture actual renderer/native visuals separately. This proposal is evidence-led but not a claim that longer earlier warning will feel right to people.

## Reproduction

Run from repository root with pinned Godot 4.7.2 after project import:

```sh
Godot --headless --path game --fixed-fps 60 --script ../tools/l06_danger_source_audit.gd res://rc/private_core_entry.tscn -- --l06-static-only
Godot --headless --path game --fixed-fps 60 --script ../tools/l06_danger_source_audit.gd res://rc/private_core_entry.tscn -- --l06-seed=0
# add --l06-route=N or --l06-mode=N for isolated route/mode shards; --l06-seed=1 for matched second seed
python summarize_l06.py source-all.log live-all.log
```

Source corpus `source-rows.jsonl` captures two pinned seeds; `catalog-first-seed.jsonl` and `catalog-second-seed.jsonl` contain expanded exact receipts and actor configuration. `live-all.log` captures matched first-seed flights. Raw `L06 source`/`L06 live` lines are JSON. Check final failure counts and absence of script errors; do not treat intermediate output as completed verification.

## Completed actual Lab evidence

- All 24 matched first-seed flights cleared with paid receipt and nonbanking profile checks, 1 accepted hit across all, 166.683–259.183s. Script final `source=24 live=24 failures=0`; no script errors.
- 2163 actual actor entries, 2104 seen fully visible in field, 24 models; 1194 actual bolt provenance checks. 406 de-duplicated sampled direct warning commits, 0 below .25s. All emitted enemy-muzzle owners had visible-in-field history. This does not certify group cue or every actor's exact pixels at launch.
- 70 current rail instances sampled with exact projector binding; 141 unique per-flight curve warning origin/packet pairs sampled; 0 tethers and 0 mines observed (source exists but destroyed/avoided before warning in these flights). Zero live gantry-wide rail warnings observed under the careful controller; dedicated targeted baseline essential before evaluating the earlier edge cue.
- All 12 authored demo sources visibly entered and launched; 11/12 have actual committed equipment gate receipt. Hive Interceptor Pod activated twice with no receipt. Production gate requires actual removed projectile, and rejects empty cone; targeted stock-cone exercise should examine actual removals rather than fabricate witness or claim missing source.
- Direct owners that never committed are coverage gaps: Picket 0/8, Ghostwing 0/12, Dreadnought 2/12. Targeted hold-fire exercises should preserve the actor's real timing and avoid killing it early. See raw actor exit records and model aggregate.
- Mode-specific and group coverage: across both expanded catalogs, 547 common (mode,route,packet id) nonterminal/non-return-endpoint candidates; 311 have same exact packet signature; all 24 common model keys. Preserve actual paid packet selection and include grouped, defense cycle, and Bullet cadence variants.

No human reaction/readability/fairness, graphics, frame timing, full control reachability under simultaneous hazards, or same-second-seed full live run is proven by this diagnostic. Use the actual packet lab to address missing observed tactical mechanisms, then matched first/second-seed checks after attributable improvements, keeping release verification separate.

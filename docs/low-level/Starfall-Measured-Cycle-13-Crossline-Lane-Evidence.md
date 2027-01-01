# Measured cycle 13: Crossline visible-geometry controls

**Decision: evidence only; reject both candidate steering policies.** Do not adopt a benchmark policy or retune an actual weapon from these selected deaths. The C12 imbalance between selected Pulse and Crossline flights remains unresolved. The source, live game, pressure, tier ladder, required verification and prior pilot are unchanged.

## Why and how

The previous full-route pilot picked whichever nominal angled branch looked nearer after clamping it to ship travel bounds (72–648). That can favor a nominal target plane that cannot be reached at its intended position. Crossline fires differently at different tiers: the low-rank angle is 6 + 3 × tier degrees (15° at T3), and representative deep geometry is 17° for T4–10. Its emitted offset is 6 units and nominal speed 800, with actual alternation/pair cadence and additional rank variations. The controls estimate the target-plane lane, not the exact next shot or a promise of collision. Production contacts use swept moving-hull circle/plate tests; this metric is a nominal horizontal footprint rather than a full swept-contact proof.

For example, one actual visible T3 actor, radius 13, projected target plane x434/y0.625 with muzzle y841, yields x202.822 and x665.178. At ship x494.131, the nearer clamped request is x648 (17.178 units from the nominal branch, outside the 13-unit horizontal footprint). The alternate x202.822 is within travel bounds. The feasible control selected the alternate in an actual actor candidate evaluation; this does not prove that the candidate became the final ship command. The original source-authoring forecast can be more accurate than a simple visible estimate; this experiment deliberately does not use a future route pose for the ordinary Crossline target aim.

Two explicitly diagnostic strategies use observed on-screen actor positions plus a linear velocity estimated from the immediately preceding sample (jump discontinuities rejected). They use the representative angle and .3s + nominal vertical flight time adjusted by cos(angle), and bound the projected coordinates. **Visible clamped** chooses the nearer clamped representative lane. **Visible feasible** chooses the alternate lane only when the nearer lane is beyond the nominal target horizontal footprint and the alternate is within that footprint. Both have the identical 18-tick movement/fire FIFO. Ordinary target priority and existing safety/pickup/boss behavior remain based on R16; the comparison isolates the new geometry decision, not a fully human-vision pilot. In particular, existing priority metadata and warning control remain shared, and the Wraith side choice uses current displayed x in both. The existing constant boss-primary control and stock equipment fit are retained; there is no secondary use or injected state. No global policy is changed.

Exact parent: `968e0434d7f7119382a25b935c6224fcd18ac724`, tree `836e01f9cdc7eb394ad8792d4437ee04d0c8c3ac`, game tree `6b8a0050a444ef72ce1ba5ff594ef84d48f50d89`. Actual pinned Godot 4.7.2 stable official Linux headless private Core Lab full-source route runs, independently derived seeds, pressure revision 20, paired exact source signature/full certificate SHA256, certified packet identity set, Q and starting tier. C12 archive is reused for matching, not resimulated. Stock Standard Shield, Missile Burst; both unmodified. Root 2201 Orbital T3, 2202 Colony T6.

## Measured results

All 12 actual flights ended with a genuine fatal T1 contact. None entered the boss; none were censors. Six pairs below are selected full-route controls, not a broad mode calibration. Q means actually settled source budget (not percent enemy health or probability).

| Route | Mode | Clamped | Feasible | Settled Q (both) | Hits (both) | Corrected candidate evaluations |
|---|---|---:|---:|---:|---:|---:|
| Orbital | Normal | 31.500s | 31.500s | 49 / 2236 | 4 | 593 |
| Orbital | BH | 69.767s | 84.017s | 266 / 2708 | 4 | 351 |
| Orbital | BH×2 | 76.817s | 91.067s | 283 / 2909 | 4 | 283 |
| Colony | Normal | 57.917s | 57.917s | 60 / 3648 | 6 | 391 |
| Colony | BH | 70.017s | 57.900s | 60 / 4410 | 6 | 570 |
| Colony | BH×2 | 70.017s | 57.900s | 69 / 4736 | 6 | 570 |

This change prolongs two Orbital flights, shortens two Colony flights, and leaves two identical timings; not one improves actual settled budget or avoids defeat. Across 12 runs there were 143,882 actor aim candidate evaluations, 19,021 clamped requests, 13,410 nominal target-footprint exclusions, and 2,758 corrected candidate evaluations in the feasible variant. These are **evaluations for candidate actors**, not actual chosen ship commands, projectile contacts, or a shot-hit percentage. 60 accepted player contacts, 1,423 actual sourced hostile bolts, 1,456 authored enemy damage callbacks across 16 settled packets. Existing actual contact/resource/source checks and full FIFO reconciled. The same-source C12 authored forecast yielded later pressure progression for many Crossline cases, including an alive Orbital BH×2 boss censor. The visible policy is not a suitable replacement. The evidence supports a nominal pilot geometry weakness, not a production collision bug or a balance change. It also suggests visible linear extrapolation alone misses substantial authored/curved behavior. Future work should investigate actual target persistence, readable motion forecasting, recovery and alternate ordinary play rather than increase damage or infer a global weakness from this pilot.

No profile banking; no direct gameplay modifications, no gated test disabled. No external wall-clock timeout or release claim. Twelve exact fresh processes each completed with zero reported failures. The receipts and optional replay validator preserve raw events and reject malformed control geometry, source/certificate, FIFO and receipt mismatches.

## Replay

From repository root, extract the two exact archived log sets, then validate them:

```sh
mkdir -p "$OUT/c13" "$OUT/c12"
tar -xJf docs/design/evidence/measured-cycle13/Crossline-Lane-Receipts.tar.xz -C "$OUT/c13"
tar -xJf docs/design/evidence/measured-cycle12/Wide-Mode-Receipts.tar.xz -C "$OUT/c12"
python tools/measured_cycle13_crossline_lane_report.py --logs "$OUT/c13" --prior "$OUT/c12"
python -m unittest discover -s tools -p 'test_measured_cycle13_crossline_lane_report.py' -v
```

Actual process invocation (isolated HOME/XDG directories for each cohort 0–11):

```sh
"$GODOT" --headless --path "$PWD/game" --script "$PWD/tools/measured_cycle13_crossline_lane_probe.gd" res://rc/private_core_entry.tscn -- --cohort=0
```

This is an optional diagnostic, not CI or release qualification. Neither the 50–60% BH×2 target nor required Normal/BH success is established by these selected controls. The 300ms agreed baseline is unchanged.

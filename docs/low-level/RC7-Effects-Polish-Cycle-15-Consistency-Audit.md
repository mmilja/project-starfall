# RC7 Effects Polish Cycle 15 — consistency audit

## Decision and restrictions

This is an audit-only closeout of the current effects work, not a new
production adjustment. Retain the original approved game artwork, core
visual geometry, actual authored sources and warning timings, accessibility
variants, profile/progression authority and the narrow C10 Standard
arrival brightness improvement. Keep the opaque player resource strip.
Do not add speculative brightness, transparency, effects, redraws or
labels. No game source or media asset is changed by this audit.

The underlying measurements below are actual native Windows software
rendering and exact candidate-pack evidence, not physical GPU timing or
human perception/recognition qualification. All cited captures use genuine
game-route admission and source/receipt/profile checks except where a
separate artwork-only gallery is explicitly identified.

## Consistency checklist

| Area | Actual observation and decision |
| --- | --- |
| Dense combat, friendly versus hostile | C06 actual dense windows: Normal 42 friendly + 6 hostile projectiles, Bullet Hell 37 + 6; no unowned hostile source. Four canonical semantic states and all decoded full-frame hashes matched, with strict same-frame restore. Run-local allocator serial differences were validated by actual source bijection, not by discarding gameplay evidence. A C07 actual close pairing showed the slender friendly pulse and hollow hostile ring remain distinguishable. Retain existing projectile rendering. |
| Accepted feedback and concealment | Repeated native actual feedback evidence covers real enemy defeat, accepted pickup and blocked shield impact, including localized shield glints in Standard/High Contrast but not Low/Reduced. Latest retained C12 raw VFX has 12 restore checks, five actual receipts and three source records; all four concealed-ambush styles retain zero former-fog pixels and exactly 290 marker pixels, hash `31a876090f17e6942dacf7d05978266a310e4ee0caddbf7f05c2c39bea78d523`. No reward, collision or concealment change. |
| HUD and overlap | C09 actual broad backing comparison covered six sectors × two scales × two palettes. Candidate 60% backing failed three of 24 actual contrast samples (Crimson Standard 3.056, Hive Standard 2.394 and High Contrast 3.319). Real enemy shield imagery showed through the player's shield pips. Reject transparency; keep opaque. |
| Actual arrival warnings | C10 narrow Standard floor .20→.42 only. Actual Orbital minima improved 1.609→2.427, 2.049→2.647, 2.647→2.809; Final Armada 1.502→2.361, 2.053→2.647, 2.647→2.815. Six Standard frames changed only actual arrow pixels; zero outside the authored cue envelopes. All 18 nonstandard rows remained exact. The independently changed actual Pause button was isolated and restored separately on both packs, not masked out of the arrow comparison. Keep the new floor; no further increase. |
| Physical and accepted pickups | C10 four real routes/2,811 live sampled physical pickup exposures, actual three ordinary falling types (tier, shield, charge), tier 2→3 and shield 0→1 with real feedback, capped charge 2→2 with no feedback. No native physical score/capsule was seen in this fixture; four capsule traces were owned/pending suppressed. Artwork-only actual renderer gallery covers four ordinary sprites and 22 unique 16px gear glyphs in four styles (924 pairwise mask checks independently recomputed). Actual accepted tier/shield feedback median changed-pixel luminance ratio 5.49/5.03 Standard, 6.63/5.90 Reduced/Low; clear original latch feedback. Retain shapes, category colors and restrained effects. |
| Original parallax and foreground | C11 corrected native all six routes × six actual visual variants; every phase's original background and detail, clocks, density and two independent decorative offsets exact. All player ship metrics invariant (4.703–8.125). Actual visible enemy ROI in Hive/Horizon was unchanged (2.957 and 9.308); remaining four lacked such a witness. Final Armada alone had a modest Standard arrow change at the extra decorative phase 2.361→2.296, visible in the actual montage; Low remains 2.657. Original movement is evident, cue remains readable and C10 already improved the original 1.502 ratio. Keep original backdrops and subtle two-depth parallax. |
| Real rail warning and active beam | C12 two genuine complete warning→same current active rail pairs: Colony x140–340 gap480/projector x240 at 4.0→7.5→8.3s; Horizon x0–430 gap610/projector x215 at 119.0167→120.5167→121.1667s. Four real phases × five styles, exact source/geometry/schedule/projector/restore. Raw sparse edge ratios of 1.0 reflect intentional dashed gaps, not faint warning ink. Independent actual lit-dash sample rows show median 13.047 Standard/15.816 High Contrast Colony, 13.306/16.155 Horizon; active edges >4.2. Visual warning is dashed; actual live width has solid edges/centerline and empty gap. No extra text or brightness is needed. A Horizon actor was genuinely visible inside the field; no hostile projectile inside rail lane was observed. |
| Guard visual semantics | C14 audit of actual C09 Final Armada Screen Guard at (300,52.375): High Contrast retained a long armor line and curved opening in distinguishable original colors. Exact crop has 148 armor pixels and 44 opening pixels with sampled minimum contrast 10.13 and 16.10 against local dark backing. Retain both shape and useful color semantics; whitening does not have evidence of a benefit. |

## Exact independently inspected native evidence

* C06 final corrected run [52792829213](https://github.com/mmilja/project-starfall/actions/runs/52792829213), artifact 18258363275, ZIP SHA-256 `c19642cb33404c12b3f368d9d40f31538ed37a0bc7f76c7d5328a934155594f6`. Four semantic state and 16 pixel pair checks retained; exact full state and native restores.
* C07 final run [52800480461](https://github.com/mmilja/project-starfall/actions/runs/52800480461), Bullet artifact 18261779199, ZIP SHA-256 `8a513bbfbfa710443955f63b4328d1b694880462bf609699ace9ddf83b527287`. Actual dense and single actor ROI opaque/alternative comparison; no backing production change.
* C08 final run [52807027877](https://github.com/mmilja/project-starfall/actions/runs/52807027877), Bullet artifact 18263818865, ZIP SHA-256 `c74d9b90b2b1d44078e4fa758fa27f38c43e5f40ea5c6c835b4bc3a125c3ad7a`. Actual High Contrast palette selection and .60/.70/.82 opacity sweep; broader C09 rejected .60.
* C09 final run [52813517134](https://github.com/mmilja/project-starfall/actions/runs/52813517134), broad HUD artifact 18267062001 SHA-256 `461babbcbd67d8e2954820e4a8b56e88653596bca142ea70dcc379ac7727c73e`, arrival artifact 18267067561 SHA-256 `2c8d89c0ba6a766f623d5373392806e173f62fac680be1f97b0979d6f1e28fd5`. Twelve actual broad cases and two full early/mid/late arrival sweeps.
* C10 final run [52823954076](https://github.com/mmilja/project-starfall/actions/runs/52823954076), Normal artifact 18271249889 SHA-256 `2ba87c970e25eb3057876117a79242d6725fa6f6dca6927d379f8e2b10e7416d`, Bullet artifact 18270574227 SHA-256 `7557cf3d542d68f6bbb5857ae6c96518a27b43f249d2a363dde1f45cb8f614c1`. Independent actual 96 arrival full/ROI hashes, 576 RGB points, 12 separate Pause A/B/A, 36 restored PNG pairs. Pickup and previous effects raw/pixel evidence independently verified.
* C11 corrected run [52830921235](https://github.com/mmilja/project-starfall/actions/runs/52830921235), Normal artifact 18275205407 SHA-256 `d53ea686993887b71e525e48d7e2dc0743e823cefa074ba549b1356929d0b705`, 84 decoded full/ROI hashes and 1,968 actual raw RGB points exact, 338,309 summed movement pixels, six exact static control PNGs. Initial C11 fixture had an actual TextureRect cast error and no raster evidence; this is the corrected real native result, not the initial green enclosing job.
* C12 run [52834398920](https://github.com/mmilja/project-starfall/actions/runs/52834398920), Normal artifact 18276306885 SHA-256 `1f69b466c7e91b87e9ed011ded036518e09403c6ddb0cca9560520172101eaba`, Bullet artifact 18276586209 SHA-256 `204b4deedeace489b324fa16e5da826b6aed7b6068fd3b1deb29fa314923913e`. Four actual rail phases, 70 full/ROI hashes, 1,980 raw RGB points, 20 style restores and four exact control PNG pairs. All prior VFX PNG/raw exact to C11.
* C13 current exact native run [52837718846](https://github.com/mmilja/project-starfall/actions/runs/52837718846), head `7621571059730b758585337bff3fb9a8c33b04ca`, Bullet artifact 18276028853 SHA-256 `d5a61a054ff180eea9b6ff663843f8048d9b463b23d4521948c53bcf2a18ce5f`. All 35 actual prior-effects PNGs byte-identical to C12, both feedback/ambush JSONs identical, 12 restores/5 receipts/3 sources, all four ambush styles exact and profile unchanged, zero errors. Final C14 exact retained VFX evidence is below; final C15 exact integrated native evidence remains to be attached after completion.
* C14 run [52841218547](https://github.com/mmilja/project-starfall/actions/runs/52841218547), head `2c0e9298c2cbcdbec9068e1d8ddc5d68dd30c029`, Bullet artifact 18278373161 ZIP SHA-256 `3c1f2c29e90cfae58a169430b3f40d1abf53753692408645c86b3ddf6eaa72b7`. All 35 actual previous-effects PNGs byte-identical to C13; both feedback/ambush JSONs identical, 12 restores/5 receipts/3 sources, all four ambush styles exact and profile unchanged, zero errors.

## Honest limits and next human check

The dedicated native evidence does not individually cover every genuine
linked-formation connector, retreat/reinforcement cue, boss component
effect, utility/special secondary cue, physical score drop or physical
gear capsule in a live route. No actual defect in these remaining
categories has been established by the available source and raster review.
Do not claim exhaustive human readability or add another change simply to
fill a cycle. The next playtest should prioritize whether a player can
recognize the true source, next action, safe gap and accepted outcome
under late-sector pressure, without distracting from readable threats.

All present findings are visual/evidence decisions only, preserve previous
approved gameplay and authority, and do not release or publish a new
candidate by themselves.

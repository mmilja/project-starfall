# RC7 effects polish cycle 10 — restrained Standard arrival-marker floor

**Status:** scoped presentation candidate; integrated native Windows comparison pending.

## Verified finding

The C09 actual two-route arrival lead sweep (candidate `11b4321f6ed6f7b288b03b9e664fdec430370de0`, [native run 52811164976](https://github.com/mmilja/project-starfall/actions/runs/52811164976), Normal job 163472993800, artifact 18266438264, ZIP SHA-256 `313cfcbd8893371e01bc846f8fb5f299bb3b38c5d46caa09407530d06194e0d8`) reproduced both complete genuine cues in candidate and predecessor. Independent inspection verified both raw JSON documents, all 42 paired screenshots byte-identical, 24 actual full/ROI hashes and 96 shaft/backing RGB sample groups per pack, 18 Standard restored screenshots per pack, unchanged source, wave, cue identity, scheduled time, origin, anchor, direction, concealment, receipts, and profile.

| Actual cue | Lead early/mid/late | Standard sampled minimum contrast early/mid/late | Reduced/Low | High Contrast |
|---|---|---|---:|---:|
| Orbital first_right (top) | .583/.350/.117s | 1.609/2.049/2.647 | 2.651 | 5.382 |
| Final Armada signal_wing (side) | .650/.350/.117s | 1.502/2.053/2.647 | 2.657 | 5.397 |

Actual visual crops show the earliest Standard arrow is faint against the original Armada moving-fleet backdrop. Late Standard and Reduced/Low remain more visible; High Contrast is bright. These are native pixel observations, not human-recognition or accessibility qualification. Marko wants clear but restrained danger guidance, especially side arrivals, not expanded geometry and persistent path diagrams.

## Scoped design decision

Change only the Standard arrival strength interpolation floor from .20 to .42, retaining the existing .53 peak and .65-second lead. This preserves a small ramp and restraint while moving the weak earliest phase nearer the existing late cue. Leave static Reduced/Low .48 and High Contrast .68 unchanged. Do not change marker geometry, anchor, clamping, cue eligibility, authored source, concealed ambush treatment, draw paths, warning timing, hit geometry, enemy behavior, difficulty, progression or controls.

Candidate `game/combat/enemy_presentation.gd` blob `5edf16942d343470661f0155853187bbf8c2979b`: exactly one expression changes:

`return lerpf(.20,.53,1.0-clampf(lead/ARRIVAL_LEAD,0.0,1.0))`

to

`return lerpf(.42,.53,1.0-clampf(lead/ARRIVAL_LEAD,0.0,1.0))`

Inverse replacement reproduced the original entire helper byte-for-byte. This candidate is not a change to the separately denied combat tracking-indicator scope.

## Exact native comparison

The existing probe `tools/rc7_arrival_lead_readability_probe.gd` gains only actual active-cue tail/arrow/anchor and tight pixel-envelope reporting (blob `4632ebd5dd3c5317bd660bb6419b062bedac695c`). All earlier actual source, timing, paired lead, profile, receipt, geometry, raw screenshot contrast and full-frame restore assertions remain. Each scope is derived from the helper's actual clamped points with a small antialias margin; no cue is drawn or fabricated by the test.

The additional `tools/rc7_arrival_pixel_scope_check.py` (blob `129cd7b35b47996a96e651a45a69a5541bf9b0d5`) verifies candidate/predecessor actual native images using a standard-library PNG decoder for changed Standard frames. Its scope/parser unit self-test passed. Its decoder was independently checked against all 42 C09 native PNGs, with decoded RGBA bytes matching Pillow exactly. Unchanged styles use exact PNG-byte and raw style-metadata equality, avoiding redundant decode.

The native comparison must:

- Bind exact candidate and predecessor source; allow either identical arrival authoring or the single approved Standard floor expression replacement, not other source changes.
- Require both genuine full lead sweeps when testing the floor change; exact active cue IDs, authored source, wave, scheduled time, direction, origin, clamped anchor, cue geometry, receipts/profile, and absence of concealed ambush cue.
- Check actual rendered interpolation against the expected predecessor .20→.53 and candidate .42→.53. Early and mid conservative shaft contrast must improve; late contrast must not decline. Changed pixels must be present in the selected cue and confined to the actual active-arrow envelopes. No full-frame equivalence assertion is falsely applied to the intended Standard color change.
- Require unchanged full PNG bytes and every reported style/sample field for Low, Reduced and High Contrast; unchanged geometry/restore/source/receipt tests across all styles. Existing accepted feedback, original ambush concealment/no-fog/marker parity and other native VFX assertions are independent and unchanged.
- Report actual sampled contrast and local pixel scope only, not a human-recognition or safety qualification.

Initial combined C10 workflow blob `789189208f4c62f20ed1035a250250ec586851a1` extends the exact audio/pickup workflow `39938bd2425f24a836983541daf7b3e221628f95`. Both versions parse successfully with PyYAML, with identical outer/job configuration and 25 step positions. Only the existing arrival lead diagnostic step changes; the other 24 are byte/parsed exact. In addition to its prior paired arrival schema, native execution creates `verified-arrival-pixel-scope.json` with exact source and geometry parity, actual pixel-change scope and contrast results. Integration must use the exact merged C09 predecessor, and preserve any final independent selector/documentation corrections.

The C09 six-sector broad HUD diagnostic is separate: its 0.60 backing candidate failed three actual sampled contrast cases, including real shield ring/pip interference at Hive 175% High Contrast. Keep the production HUD opaque; the present candidate affects arrival-marker brightness only.

Actual new helper/probe parser, matched Windows native execution, independent artifact verification and all integrated required gates remain pending. A real failure in an optional diagnostic is not a successful check merely because its parent job passes.

### Initial native preflight correction

Exact draft `6182f0d32b6334dfb6343dd7acb221c914174afc`, native run 52817339097, Normal job163494010995. Actual corrected menu and practice/salvage checks passed; the new isolated arrival comparison stopped before any rendered witness because the exact predecessor commit was not available in the shallow candidate checkout. The workflow already independently checked out and built `lifecycle-baseline-source`. Read the pinned predecessor presentation source from that exact checkout (verify HEAD and blob identity); keep the exact one-expression scope comparison, all physical/pixel/contrast/restore checks and production source unchanged. No native arrival improvement is claimed until the corrected actual comparison passes.

### Actual independent Pause control isolation

Exact corrected `a6144622fd5b9343535a865a2603b1673d056fdd`, native run52820280068 Normal artifact18270596906. Both real arrival sweeps produced failure-free raw markers and matched source/geometry/lead/receipt/profile. The strict full-frame pixel verifier correctly rejected an independently changed UI region: in every six Standard frames exactly5,009 pixels outside the cue, bounded x573–695 y70–113. Source and independently reviewed native UI show this is the intentional larger Pause control owned by Navigation.opener (90×44 target). Actual arrow-local changes112–242 pixels; sampled conservative ratios improve Orbital1.609→2.427/2.049→2.647/2.647→2.809 and Armada1.502→2.361/2.053→2.647/2.647→2.815. No final arrow-scope qualification yet. Test-only correction verifies the actual single enabled visible Pause Button parent/caption/layout/input/focus/action policy, temporarily suppresses only visual alpha on both packs while preserving layout, visibility and input; separately captures visible/isolated/visible-restored A/B/A and exact local control-region delta/hash/restore. Original full-frame isolated arrow comparator, old exact envelope and nonstandard/raw metadata remain unchanged; no widened arrow mask or altered game/UI behavior. Actual official 4.7.2 Linux check-only and verifier self-test passed. Exact native rerun required.

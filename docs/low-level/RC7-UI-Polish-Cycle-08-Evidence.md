# RC7 UI polish — cycle 08 evidence

Status: candidate prepared from C07 corrected integration head `a0216c0fddef860314a09145b0165fede03d6e63`; verification pending. No new gameplay or difficulty tuning.

## Observed issue

The actual C06 native Windows Test Lab screenshots at 175% expose a terminology mismatch: the visible toggle reads **L42 finite test**, but the disabled Boss only control tells the player to turn off **calibrated encounters**. The ready footer uses a third expression, **L42 finite comparison · full warnings**. These refer to the same toggle and selected pressure revision. This makes the reason for the disabled choice unnecessarily difficult to map to the actual control.

Evidence: [C06 final native lifecycle run](https://github.com/mmilja/project-starfall/actions/runs/52792829213), Normal artifact 18258809166, independently verified ZIP SHA-256 `28fbb2044928ff592906309588452c9f92a96fa61f82bc7692111442880d2d47`. Actual `native-ui/test-lab-175.png`, `test-lab-isolated-ready-175.png`, `test-lab-loaded-encounter-175.png` and `test-lab-direct-paths-175.png` were reviewed. Baseline native run: 6,053 checks / 0 failures.

## Decision and restrictions

Use **Calibrated encounters** on the current L42 toggle, matching the existing boss restriction wording. Ready text says **Calibrated L42 · full warnings**; the stress-mode version also says **double eligible shots**. Keep exact L42 (finite comparison) identity and practice-only/full warning details in the existing tooltip and new accessible description. Stress-mode detail retains the real slower-companion-shot explanation.

Current route/seed metadata, revision 20 versus revision 0, boss-only exclusion, packet preparation, selected draft, launch gate, practice rewards and campaign authority stay unchanged. Legacy presentation remains unchanged outside the current cyclic UI. No assets, audio, combat source, warning mechanics or gameplay changes. The screenshot audit also found raw duplicate encounter IDs and quarter-point shorthand on the result screen; that particular formatter resides in the previously excluded combat file and is not changed here.

## Implementation and verification contract

Exact prepared Git blobs:
- `game/rc/test_lab_menu.gd`: `688e058fcebbb2207f99d2635251178d33a42ee3`
- `tools/rc7_campaign_tabs_smoke.gd`: `d81c0091f6d698559bf96f9cd1eb7356b9c37b04`

Existing actual Test Lab route tests retain the previous behavioral assertions and update exact expected display text. They now also check:
- ordinary calibrated toggle label and disabled boss help match; accessible label and tooltip preserve L42 finite comparison identity; selected revision stays 20;
- ordinary readiness retains full warnings/readable calibrated L42 wording and accessible revision detail;
- real focused toggle stays within viewport at every existing UI scale; native screenshots at 100% and 175% (`lab-calibration-caption-{100,175}.png`);
- calibrated stress readiness retains double eligible shots, full warnings, exact revision and slower companion description;
- disabling calibration in ordinary mode retains revision zero and enables boss-only; previous stress restrictions, fixed actions, no source preparation before explicit Load, seed validation and profile invariants remain.

## Limits

Candidate source and test are prepared; actual new native/exported execution is pending. C07 corrected test was independently fetched and verified identical to blob `d003709e50c2994ca0a9c6e5a91fa62e4fc37fec`. Its one exact float-slider fixture correction was applied to the existing C08 test candidate with a byte-identical inverse check, preserving both changes and the C07 5,911 / 0 exported-menu proof. The C08 production blob is unchanged. No verification or subjective playtest claim until exact integrated gates and actual native images pass.

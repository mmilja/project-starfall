# RC7 UI polish — cycle 11 evidence

Status: exact candidate passed local official Godot 4.7.2 package-only and actual exported headless menu smoke; exact integrated Windows verification pending.

## Observed issue

The current Campaign and Hangar primary actions are visibly inconsistent across modes. In actual final C09 screenshots, Normal starts with the existing campaign glyph and wording “Start campaign”; the Expert, Bullet Hell and Expert Bullet Hell starts have no glyph and use their difficulty names. The Normal Hangar “Launch sortie” button lacks the forward glyph shown in the other three Hangars. These are the same categories of action, not different controls.

Evidence: [C09 final native lifecycle run](https://github.com/mmilja/project-starfall/actions/runs/52813517134), exact candidate `629b89999c40f55b744bfd4a5893e15383eca4bc`, Normal native artifact 18267067561, independently decoded ZIP SHA-256 `2c8d89c0ba6a766f623d5373392806e173f62fac680be1f97b0979d6f1e28fd5`. Actual `campaign-replay-status-{normal,expert,bullet_campaign,expert_bullet_campaign}-{100,175}.png` and corresponding `hangar-*-entry-{100,175}.png` images are the reference. Final C09 reported 6,405 checks / 0 failures, all 84 native captures retained.

## Decision and restrictions

Use the existing campaign glyph for all four current mode starts; concise visible text is **Start Normal**, **Start Expert**, **Start Bullet Hell**, **Start Expert Bullet Hell**. Each has explicit accessible “Start [mode] campaign” wording, and all reserve the complete visible caption. Normal Launch sortie uses the same existing forward glyph as alternate Hangars, including reserved “Preparing sector…” caption width.

This is a current-Ceramic presentation-only repair inside Navigation, not a new icon pack. Existing stable node IDs, callback, mode/title/route selection, unlock authority, fit validation, launch pending guard, retry and profile rules remain untouched. Legacy wording and glyph lookup remain unchanged. No combat file, asset, audio or gameplay change.

## Exact candidate and test

Based on C10 integration head `6182f0d32b6334dfb6343dd7acb221c914174afc`:
- `game/ui/navigation.gd`: `73c90d94fc655db14a368c7eab0bb2433448d798`
- `tools/rc7_campaign_tabs_smoke.gd`: `f01d41c07707d69c8d10736bf60a8826b2c7aac2`

The actual campaign smoke checks identical campaign glyph, exact current visible/accessibility labels and unclipped selected caption across fresh and populated profiles, all four modes and all four supported scales. Actual Normal and alternate Hangars check same existing forward glyph and full Launch sortie caption, alongside original fixed-navigation, fit, eligibility, profile, source and launch assertions. Existing native 100/175 captures demonstrate the change without fabricated fixtures.

Independent temporary checkout exact candidate blob hashes matched; local synthetic commit `e4ddde1`. Existing 45 focus unit tests passed (including 14 pair tests), CI label trigger self-test 2,426 comparisons / 0 failures, fast selector self-test and plan `full_required=true`, 14 focused checks. Unchanged matching-editor pack-only verifier passed with official Godot 4.7.2.stable.official.ed1daf0bf; actual historical fixture archive and extracted profile SHA-256 verified. Fresh isolated profile actual exported `rc7_campaign_tabs_smoke.gd` completed 6,437 checks / 0 failures, both fresh/populated four scales, 16 alternate and 16 beam comparisons, no disallowed errors.

## Limits

Local Linux headless evidence supports actual exported action behavior and geometry, not native Windows visual/physical GPU performance. Exact integrated Windows UI, full and certification gates remain required before reporting completion. Rebase test insertion only if C10 final changes the corresponding source. No release or gameplay claim.

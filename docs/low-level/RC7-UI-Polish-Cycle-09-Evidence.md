# RC7 UI polish — cycle 09 evidence

Status: candidate prepared from current C08 integration head `46c02d8b60d6e9799a05ab822f85fc66ee6d20b6`; native/exported verification pending.

## Observed issue

The actual C07 Windows Campaign replay panels at 175% show inconsistent guidance. Normal alone displays “Replays do not unlock sectors.” Expert, Bullet Hell and Expert Bullet Hell show only “Sector replay” despite the identical standalone progression restriction. A player switching modes does not receive the same information. The restriction is meaningful even when all sectors are cleared: a replay is not a new progression route.

Evidence: [C07 native lifecycle run](https://github.com/mmilja/project-starfall/actions/runs/52800480461), exact candidate `a0216c0fddef860314a09145b0165fede03d6e63`, Normal native artifact 18262945156, independently decoded ZIP SHA-256 `7fd853b8dcae36a25a80b721bc0098546c2387a1e33f0d441ca83c80ca1c0e50`. Reviewed actual `campaign-replay-status-{normal,expert,bullet_campaign,expert_bullet_campaign}-175.png` screenshots. Baseline native run reported 6,083 checks / 0 failures, with all 82 UI captures and four actual salvage offers / zero failures.

## Decision and restrictions

Use one compact heading, **Replay · no sector unlocks**, in all four current campaign modes. The current Normal two-line heading becomes one concise label; no new visible explanatory paragraph is added. An accessible name “Sector replay” and description “Standalone replays do not unlock later campaign sectors.” preserve exact meaning without implying that equipment recovery is blocked.

Existing locked-mode reasons remain (“Clear Expert…” / “Clear this campaign…”). Legacy presentation keeps its old heading and existing Normal disclaimer. No campaign eligibility, mode unlock, replay routing, equipment recovery, ranks, receipt, gameplay controls, audio or combat changes.

## Implementation and verification contract

Exact prepared Git blobs:
- `game/ui/navigation.gd`: `ca53f7051bcd43d4a1d78651690456411c75e0c0`
- `tools/rc7_campaign_tabs_smoke.gd`: `1962941bb3b0d76f67cb4d44461c71acaa9860eb`

The shared current-only heading uses existing label styling and mode section tagging. Actual campaign smoke visits all four modes at each 100/125/150/175% scale with both fresh and populated profiles. New checks require the same concise caption and exact accessible meaning in every mode, exactly one corresponding heading visible with the selected mode and the selected heading fully within the current scroll body. Existing start/replay eligibility, status, focus, fixed navigation, source/profile and previous tests remain intact. Existing native captures at 100% and 175% should document the actual compact heading in each mode, not fabricated UI fixtures.

## Limits

Candidate source/test prepared, exact execution pending. If C08 changes its test file during verification, rebase the small C09 test insertion while preserving C08 assertions. No release or gameplay claim before exact integrated native/menu and required gate verification.
